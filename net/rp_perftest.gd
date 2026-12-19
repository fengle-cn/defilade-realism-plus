extends Node
## Realism+ v2.8.0 · 无头性能 / 等价测试（--rp-perftest）
## 160 个合成士兵（密集城区 / 稀疏两种分布，固定种子）对比：
##   - 旧暴力 _rp_spatial_reference vs 新网格 _rp_spatial：字段逐项等价、pair checks、耗时
##   - 旧战友协助全量扫描 vs 新网格同轮 buddy：pair checks
## 输出 [RPPERF] 行与 RPPERF_RESULT pass=x fail=y；不打印到正式运行（只在 --rp-perftest 时加载）。

const SEED := 20261219
const N_LIST := [64, 160]
const TIMING_N := 160
const TIMING_PASSES := 40
const SNAP_FIELDS := ["leader10", "leader8", "friend10", "enemy8", "enemy12", "enemy15", "enemy30", "exec_cand", "scav_cand", "buddy"]


class PSold extends Node3D:
	var hp := 100.0
	var downed := false
	var dead := false
	var surrendered := false
	var aiming := false
	var suppression := 0.0
	var team := 0
	var hit_limp := 0.0
	var aim_spread := 1.0
	var hit_limp_leg := -1
	var stagger := 0.0
	var stagger_t := 0.0
	var crawling := false
	var is_leader := false
	var retired := false
	var glassing := false
	var brain = null
	var squad = null
	var being_healed := false
	var being_dragged := false
	var being_carried := false
	var _planar_velocity := Vector3.ZERO


var host = null
var api = null
var passed := 0
var failed := 0
var _rng := RandomNumberGenerator.new()
var _ids: Array = []
var _looted_ids: Array = []


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	var line := "[RPPERF] %s %s%s" % ["PASS" if ok else "FAIL", name, (" | " + detail) if detail != "" else ""]
	print(line)
	if api != null:
		api.log_info(line)


func run(p_host) -> void:
	host = p_host
	api = host.get("api")
	var bridge = host.get("_koh")
	var mp = host.get("_mp")
	var saved_active = host.get("_active")
	var saved_diff = host.get("_difficulty")
	var saved_role = -1
	if mp != null:
		saved_role = int(mp.get("role_override"))
		mp.set("role_override", -1)
	if bridge != null:
		bridge.set("obj_override", null)
		bridge.set("force_absent", true)
		bridge.call("refresh")
	host.set("_active", true)
	host.set("_difficulty", "平衡")
	api.set_setting("inf_psych", true)
	api.set_setting("inf_aidchain", true)
	api.set_setting("inf_trauma", true)
	api.set_setting("inf_trauma_real", false)
	api.set_setting("inf_morale", true)
	api.set_setting("inf_command", true)
	for n in N_LIST:
		for dist in ["dense", "sparse"]:
			_run_case(n, dist, false)
	_run_case(TIMING_N, "dense", true)
	_run_case(TIMING_N, "sparse", true)
	_clear_all()
	if bridge != null:
		bridge.set("force_absent", false)
		bridge.set("obj_override", null)
		bridge.call("refresh")
	if mp != null:
		mp.set("role_override", saved_role)
	host.set("_active", saved_active)
	host.set("_difficulty", saved_diff)
	print("[RPPERF] RPPERF_RESULT pass=%d fail=%d total=%d" % [passed, failed, passed + failed])
	if api != null:
		api.log_info("[RPPERF] RPPERF_RESULT pass=%d fail=%d total=%d" % [passed, failed, passed + failed])
	get_tree().quit(0 if failed == 0 else 1)


func _clear_all() -> void:
	for id in _ids:
		host.get("_rp").erase(id)
		host.get("_rp_prev").erase(id)
		host.get("_sol_p").erase(id)
		var n = instance_from_id(int(id))
		if n != null and is_instance_valid(n):
			n.queue_free()
	for cid in _looted_ids:
		host.get("_rp_looted").erase(cid)
	_ids.clear()
	_looted_ids.clear()
	host.call("_rp_reset_extra")


func _build_world(n: int, dist: String) -> Dictionary:
	_clear_all()
	_rng.seed = SEED + n * 131 + (1 if dist == "dense" else 7)
	var soldiers: Array = []
	for i in n:
		var s = PSold.new()
		add_child(s)
		var pos := Vector3.ZERO
		if dist == "dense":
			if i < n / 2:
				# 一半人在 30m 半径的密集城区
				var a := _rng.randf() * TAU
				var rr := sqrt(_rng.randf()) * 30.0
				pos = Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			else:
				var a2 := _rng.randf() * TAU
				var r2 := 30.0 + _rng.randf() * 90.0
				pos = Vector3(cos(a2) * r2, 0.0, sin(a2) * r2)
		else:
			pos = Vector3(_rng.randf_range(-150.0, 150.0), 0.0, _rng.randf_range(-150.0, 150.0))
		s.global_position = pos
		s.team = i % 2
		s.is_leader = _rng.randf() < 0.15
		s.downed = _rng.randf() < 0.12
		s.surrendered = _rng.randf() < 0.04
		s.aiming = _rng.randf() < 0.35
		s.suppression = _rng.randf() * 0.5
		var id: int = s.get_instance_id()
		soldiers.append(s)
		var r: Dictionary = host.call("_rp_ensure", id, s)
		r["team"] = s.team
		r["pos"] = pos
		r["last_pos"] = pos
		r["leader"] = s.is_leader
		r["downed"] = s.downed
		r["aiming"] = s.aiming
		r["moved"] = _rng.randf() < 0.3
		r["stress"] = 0.0
		r["squad"] = 0
		r["xp"] = 0.0
		r["calm_t"] = 0.0
		r["death_t"] = 99.0
		r["faked_used"] = false
		_ids.append(id)
	var corpses: Array = []
	for j in 40:
		var cid := 900000 + n * 1000 + j
		var cpos := Vector3.ZERO
		if dist == "dense":
			var a3 := _rng.randf() * TAU
			var r3 := sqrt(_rng.randf()) * 40.0
			cpos = Vector3(cos(a3) * r3, 0.0, sin(a3) * r3)
		else:
			cpos = Vector3(_rng.randf_range(-150.0, 150.0), 0.0, _rng.randf_range(-150.0, 150.0))
		corpses.append({"id": cid, "team": j % 2, "pos": cpos})
		if j % 3 == 0:
			host.get("_rp_looted")[cid] = true
			_looted_ids.append(cid)
	return {"soldiers": soldiers, "corpses": corpses}


func _reset_state(soldiers: Array) -> void:
	for s in soldiers:
		var r: Dictionary = host.get("_rp")[s.get_instance_id()]
		r["stress"] = 0.0
		r["calm_t"] = 0.0
		r["death_t"] = 99.0
		r["faked_used"] = false
		for k in SNAP_FIELDS:
			if k == "buddy":
				r["buddy"] = false
			else:
				r[k] = 0
	for s in soldiers:
		var id: int = s.get_instance_id()
		var p = host.get("_sol_p").get(id, null)
		if p is Dictionary:
			(p as Dictionary)["buddy"] = false


func _snapshot(soldiers: Array) -> Dictionary:
	var out := {}
	for s in soldiers:
		var id: int = s.get_instance_id()
		var r: Dictionary = host.get("_rp")[id]
		var d := {}
		for k in SNAP_FIELDS:
			d[k] = r.get(k, null)
		out[id] = d
	return out


func _run_case(n: int, dist: String, timing: bool) -> void:
	var w := _build_world(n, dist)
	var soldiers: Array = w["soldiers"]
	var corpses: Array = w["corpses"]
	# ---- 等价：参考（暴力）vs 网格 ----
	host.call("rp_perf_reset")
	host.call("_rp_spatial_reference", soldiers, corpses, 0.25, false)
	var snap_ref := _snapshot(soldiers)
	var sref1: Dictionary = host.call("rp_perf_stats")
	var ref_pair: int = int(sref1.get("spatial_pair_checks", 0))
	var ref_buddy: int = int(sref1.get("buddy_pair_checks", 0))
	_reset_state(soldiers)
	host.call("rp_perf_reset")
	host.call("_rp_spatial", soldiers, corpses, 0.25, false)
	var snap_grid := _snapshot(soldiers)
	var sg1: Dictionary = host.call("rp_perf_stats")
	var grid_pair: int = int(sg1.get("spatial_pair_checks", 0))
	var grid_buddy: int = int(sg1.get("buddy_pair_checks", 0))
	var eq := true
	var first_diff := ""
	for id in snap_ref:
		for k in SNAP_FIELDS:
			if str(snap_ref[id][k]) != str(snap_grid[id][k]):
				eq = false
				if first_diff == "":
					first_diff = "id=%d %s ref=%s grid=%s" % [id, k, str(snap_ref[id][k]), str(snap_grid[id][k])]
	_check("PERF.%s_%d.equiv" % [dist, n], eq, first_diff)
	var red1_sp := 1.0 - float(grid_pair) / maxf(float(ref_pair), 1.0)
	var red1_bd := 1.0 - float(grid_buddy) / maxf(float(ref_buddy), 1.0)
	var l1 := "[RPPERF] CASE %s n=%d one_pass spatial_pairs old=%d new=%d reduction=%.1f%% buddy_pairs old=%d new=%d reduction=%.1f%% grid_cells=%d" % [
		dist, n, ref_pair, grid_pair, red1_sp * 100.0, ref_buddy, grid_buddy, red1_bd * 100.0, int(sg1.get("grid_cells", 0))]
	print(l1)
	if api != null:
		api.log_info(l1)
	if not timing:
		return
	# ---- 计时（TIMING_PASSES 轮）----
	_reset_state(soldiers)
	host.call("rp_perf_reset")
	var t0 := Time.get_ticks_usec()
	for k in TIMING_PASSES:
		host.call("_rp_spatial_reference", soldiers, corpses, 0.25, false)
	var ref_us := Time.get_ticks_usec() - t0
	var sref: Dictionary = host.call("rp_perf_stats")
	var ref_pair_k: int = int(sref.get("spatial_pair_checks", 0))
	var ref_buddy_k: int = int(sref.get("buddy_pair_checks", 0))
	_reset_state(soldiers)
	host.call("rp_perf_reset")
	var t1 := Time.get_ticks_usec()
	for k2 in TIMING_PASSES:
		host.call("_rp_spatial", soldiers, corpses, 0.25, false)
	var grid_us := Time.get_ticks_usec() - t1
	var sg: Dictionary = host.call("rp_perf_stats")
	var grid_pair_k: int = int(sg.get("spatial_pair_checks", 0))
	var grid_buddy_k: int = int(sg.get("buddy_pair_checks", 0))
	var red_sp := 1.0 - float(grid_pair_k) / maxf(float(ref_pair_k), 1.0)
	var red_bd := 1.0 - float(grid_buddy_k) / maxf(float(ref_buddy_k), 1.0)
	var line := "[RPPERF] TIME %s n=%d passes=%d spatial_pairs old=%d new=%d reduction=%.1f%% buddy_pairs old=%d new=%d reduction=%.1f%% old_usec=%d new_usec=%d speedup=%.2fx" % [
		dist, n, TIMING_PASSES, ref_pair_k, grid_pair_k, red_sp * 100.0, ref_buddy_k, grid_buddy_k, red_bd * 100.0, ref_us, grid_us, float(ref_us) / maxf(float(grid_us), 1.0)]
	print(line)
	if api != null:
		api.log_info(line)
	_check("PERF.%s_%d.buddy_reduction90" % [dist, n], red_bd >= 0.90, "reduction=%.1f%%" % (red_bd * 100.0))
	if dist == "sparse":
		_check("PERF.%s_%d.spatial_reduction90" % [dist, n], red_sp >= 0.90, "reduction=%.1f%%" % (red_sp * 100.0))
	else:
		# 密集城区：一半人在 30m 半径内，30m 查询在几何上必须检查这些邻居；按实测记录不要求 90%
		_check("PERF.%s_%d.spatial_measured" % [dist, n], red_sp > 0.0, "reduction=%.1f%%" % (red_sp * 100.0))
