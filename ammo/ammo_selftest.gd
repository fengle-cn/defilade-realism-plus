extends RefCounted
## Realism+ 弹药模块无头自测（--ammo-selftest）
## 由 ammo_subsystem.gd 调用 run(mgr)，也可独立在测试工程里 new() 后调用 run(mgr)。
## 只依赖 ammo_subsystem.gd 的纯逻辑 + Fake 对象，不需要真实游戏场景。

class FVeh extends RefCounted:
	var kind := 29
	var player := false
	var team := 0
	var dead := false
	var crew_grade := 0
	var cr_mult := 1.0
	var _reload_t := 0.0
	var _tow_t := 0.0
	var _turret = null
	var _turret_flying := false
	var bmp_guns = null
	var hull_ammo = null
	var attack_hull = null
	var _ifv_hull = null
	var _auto_hull = null
	var _mg_air = null
	var attack_man = null
	var _target = null
	var _mg_target = null
	func _cr_reload_mult() -> float:
		return cr_mult

class FHull extends RefCounted:
	var shells := 24
	var shells_max := 24
	var tows := 0
	var tows_max := 0

class FSold extends RefCounted:
	pass

class FApi extends RefCounted:
	var mp := false
	var solo := false
	var game = null
	func is_online_mp() -> bool:
		return mp
	func is_solo_split_active() -> bool:
		return solo
	func get_setting(_k: String, d):
		return d
	func get_game():
		return game

class FGame extends RefCounted:
	var command = null

class FCmd extends RefCounted:
	var selected_vehicles: Array = []

class FHost extends RefCounted:
	var reqs: Array = []
	func _mp_ammo_request(v, slot_name: String, idx: int) -> bool:
		reqs.append([v, slot_name, idx])
		return true


var _p := 0
var _f := 0
var _failed: Array = []


func _check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		_p += 1
	else:
		_f += 1
		_failed.append(name + (" :: " + detail if detail != "" else ""))


func _mk_veh(kind: int, shells: int = 24, tows: int = 0, player: bool = false) -> FVeh:
	var v := FVeh.new()
	v.kind = kind
	v.player = player
	var h := FHull.new()
	h.shells = shells
	h.shells_max = shells
	h.tows = tows
	h.tows_max = tows
	v.hull_ammo = h
	return v


func _sum(arr: Array) -> int:
	var s := 0
	for x in arr:
		s += int(x)
	return s


func run(mgr) -> Dictionary:
	_p = 0
	_f = 0
	_failed.clear()
	var m = mgr.get_script().new()
	m.init_runtime(mgr.table)
	m.gate_override = 1
	_test_table(m)
	_test_math(m)
	_test_t90m(m)
	_test_auto(m)
	_test_manual_player(m)
	_test_empty_fallback(m)
	_test_tow(m)
	_test_sync(m)
	_test_gate(mgr)
	_test_tolerance(m)
	# v2.9.0 新增
	_test_reload_table(m)
	_test_reload_math(m)
	_test_launch_hooks(m)
	_test_client_net(m)
	# v2.10.0 增补（1A）
	_test_tooltip_v2100(mgr, m)
	_test_reload_eff_v2100(m)
	_test_vet_balance_v2100(m)
	_test_ui_sig_v2100(mgr, m)
	# v2.10.1 弹种平衡
	_test_v2101_data(m)
	_test_v2101_conversion(m)
	_test_v2101_pools(m)
	_test_v2101_ai(m)
	_test_v2101_manual_override(m)
	_test_v2101_calibration(mgr, m)
	return {"pass": _p, "fail": _f, "failed": _failed}


func _test_table(m) -> void:
	_check("table.ammo_nonempty", not m.ammo_defs.is_empty())
	_check("table.vehicles_nonempty", not m.veh_defs.is_empty())
	var bad_sum: Array = []
	var bad_id: Array = []
	var bad_field: Array = []
	for k in m.veh_defs.keys():
		var vd: Dictionary = m.veh_defs[k]
		var slots = vd.get("slots", {})
		if not (slots is Dictionary):
			continue
		for sn in slots.keys():
			var sd = slots[sn]
			if not (sd is Dictionary):
				continue
			var ids: Array = []
			var csum := 0
			for a in sd.get("ammo", []):
				var aid := str(a.get("id", ""))
				ids.append(aid)
				csum += int(a.get("count", 0))
				if not m.ammo_defs.has(aid):
					bad_id.append(k + "/" + sn + "/" + aid)
				else:
					var ad: Dictionary = m.ammo_defs[aid]
					if not ad.has("through") or not ad.has("class"):
						bad_field.append(aid)
			if bool(sd.get("supported", false)):
				if not (str(sd.get("hook", "")) in ["shell", "rocket"]):
					bad_field.append("hook:" + str(k))
				if int(sd.get("basis", 0)) > 0 and csum != int(sd.get("basis", 0)):
					bad_sum.append("%s/%s %d!=%d" % [str(k), sn, csum, int(sd.get("basis", 0))])
				var dflt := str(sd.get("default", ""))
				if dflt != "" and not (dflt in ids):
					bad_field.append("default:" + str(k))
	_check("table.ids_exist", bad_id.is_empty(), str(bad_id))
	_check("table.supported_counts_sum_to_basis", bad_sum.is_empty(), str(bad_sum))
	_check("table.required_fields", bad_field.is_empty(), str(bad_field))
	# 换算：through = pen_mm*1.1（WT 原始数据，不改）；v2.10.1 起表内不再保存派生 shell_armour_k/rocket_armour，
	# 运行时由 ammo_subsystem._make_spec 统一计算 game_pen = through * pen_scale。
	var bad_conv: Array = []
	for aid in m.ammo_defs.keys():
		var ad: Dictionary = m.ammo_defs[aid]
		if ad.has("pen_mm") and ad.has("through") and ad.get("pen_mm", null) != null:
			var pm := float(ad["pen_mm"])
			if pm > 0.0 and absf(float(ad["through"]) - pm * 1.1) > 0.06:
				bad_conv.append(aid + ":through")
		if ad.has("shell_armour_k") or ad.has("rocket_armour"):
			bad_conv.append(aid + ":stale_derived")
		if absf(m.game_pen_of(aid) - float(ad.get("through", 0.0)) * m.pen_scale()) > 0.0001:
			bad_conv.append(aid + ":game_pen")
	_check("table.conversion_math", bad_conv.is_empty(), str(bad_conv))


func _test_math(m) -> void:
	var d1: Array = m.distribute(24, [10, 4, 4, 6])
	_check("dist.24", d1 == [10, 4, 4, 6], str(d1))
	var d2: Array = m.distribute(14, [10, 4, 4, 6])
	_check("dist.14_sum", _sum(d2) == 14, str(d2))
	_check("dist.14_exact", d2 == [6, 2, 2, 4], str(d2))
	var d3: Array = m.distribute(20, [10, 4, 4, 6])
	_check("dist.20_sum", _sum(d3) == 20, str(d3))
	_check("dist.20_exact", d3 == [9, 3, 3, 5], str(d3))
	var d4: Array = m.distribute(0, [10, 4, 4, 6])
	_check("dist.0", d4 == [0, 0, 0, 0], str(d4))
	var d5: Array = m.distribute(5, [0, 0])
	_check("dist.zero_weights", _sum(d5) == 5, str(d5))
	# 黄金检查：14 分配每项不超过 max
	var mx: Array = m.distribute(24, [10, 4, 4, 6])
	var ok := true
	for i in range(mx.size()):
		if int(d2[i]) > int(mx[i]):
			ok = false
	_check("dist.14_within_max", ok, str(d2) + " vs " + str(mx))


func _test_t90m(m) -> void:
	var v := _mk_veh(29, 24, 0, false)
	var st: Dictionary = m.ensure_state(v)
	_check("t90m.state_created", not st.is_empty() and not st.get("empty_def", false))
	var sl: Dictionary = st["slots"].get("shell", {})
	_check("t90m.shell_ids", sl.get("ids", []) == ["3BM60", "3BM42-2", "3BK18M", "3OF26"], str(sl.get("ids", [])))
	_check("t90m.shell_counts", sl.get("counts", []) == [10, 4, 4, 6], str(sl.get("counts", [])))
	_check("t90m.default_selected_3bm60", int(sl.get("selected", -1)) == 0)
	var spec: Dictionary = m.take_shell_spec(v)
	_check("t90m.take_id", str(spec.get("id", "")) == "3BM60", str(spec))
	# v2.10.1：game_pen = 638.0 * 0.315 = 200.97；shell_armour_k = 200.97 / 150 = 1.3398
	_check("t90m.take_game_pen", absf(float(spec.get("game_pen", 0.0)) - 200.97) < 0.01, str(spec.get("game_pen", null)))
	_check("t90m.take_armour_k", absf(float(spec.get("shell_armour_k", 0.0)) - 200.97 / 150.0) < 0.001, str(spec))
	_check("t90m.take_blast_k", absf(float(spec.get("blast_k", 0.0)) - 0.40) < 0.001, str(spec))
	_check("t90m.take_proj_AP", str(spec.get("proj_kind", "")) == "AP")
	_check("t90m.count_decremented", int(sl["counts"][0]) == 9, str(sl["counts"]))
	# 玩家手动选 HEAT 弹
	m.select_ammo(v, "shell", "3BK18M")
	sl["counts"][2] = 1
	var s2: Dictionary = m.take_shell_spec(v)
	_check("t90m.heat_selected", str(s2.get("id", "")) == "3BK18M", str(s2))
	_check("t90m.heat_proj", str(s2.get("proj_kind", "")) == "HEAT", str(s2))
	# 3BK18M：through 605.0 → game_pen 190.575；shell_armour_k = 190.575 / 150 = 1.2705
	_check("t90m.heat_armour_k", absf(float(s2.get("shell_armour_k", 0.0)) - 190.575 / 150.0) < 0.001, str(s2))
	# 该弹种打空后回退
	var s3: Dictionary = m.take_shell_spec(v)
	_check("t90m.empty_type_fallback", str(s3.get("id", "")) != "3BK18M" and not s3.is_empty(), str(s3))
	var rows: Array = m.get_rows(v)
	_check("t90m.rows", rows.size() == 1 and (rows[0].get("rows", []) as Array).size() == 4, str(rows))


func _test_auto(m) -> void:
	var v := _mk_veh(29, 24, 0, false)
	var tgt := _mk_veh(30, 0, 0, false)  # 敌方 MBT
	v.attack_hull = tgt
	var s1: Dictionary = m.take_shell_spec(v)
	_check("auto.mbt_APFSDS", str(s1.get("id", "")) == "3BM60", str(s1))
	var light := _mk_veh(2, 0, 0, false)  # 卡车 → 轻甲/软皮：v2.10.1 默认 AP 优先（T-90M 默认 3BM60）
	v.attack_hull = light
	var s2: Dictionary = m.take_shell_spec(v)
	_check("auto.light_default_AP", str(s2.get("id", "")) == "3BM60", str(s2))
	v.attack_hull = null
	v._target = FSold.new()
	var s3: Dictionary = m.take_shell_spec(v)
	_check("auto.infantry_HE", str(s3.get("id", "")) == "3OF26", str(s3))
	# 载具目标优先于步兵目标（主炮打载具时 _target 可能仍有步兵）
	v.attack_hull = tgt
	v._target = FSold.new()
	var s4: Dictionary = m.take_shell_spec(v)
	_check("auto.vehicle_priority", str(s4.get("id", "")) == "3BM60", str(s4))
	# 空池：把当前可用弹种清空后回退（v2.10.1：T-90M 池 index1 为 3BM42-2）
	var st: Dictionary = m.ensure_state(v)
	var sl: Dictionary = st["slots"]["shell"]
	for i in range((sl["counts"] as Array).size()):
		sl["counts"][i] = 0
	sl["counts"][1] = 2
	var s5: Dictionary = m.take_shell_spec(v)
	_check("auto.fallback_to_available", str(s5.get("id", "")) == "3BM42-2", str(s5))
	for i in range((sl["counts"] as Array).size()):
		sl["counts"][i] = 0
	var s6: Dictionary = m.take_shell_spec(v)
	_check("auto.all_empty_returns_empty", s6.is_empty(), str(s6))
	# v2.9.0：空中目标 → 高爆（无专用防空弹时）；无目标保持当前弹种不随机切换
	var v2 := _mk_veh(29, 24, 0, false)
	v2.attack_hull = _mk_veh(6, 0, 0, false)   # HIND
	var s7: Dictionary = m.take_shell_spec(v2)
	_check("auto.air_HE", str(s7.get("id", "")) == "3OF26", str(s7))
	v2.attack_hull = null
	v2._target = null
	v2.attack_man = null
	var st2: Dictionary = m.ensure_state(v2)
	st2["slots"]["shell"]["selected"] = 0
	var s8: Dictionary = m.take_shell_spec(v2)
	_check("auto.no_target_keep", str(s8.get("id", "")) == "3BM60", str(s8))
	# 玩家手动选择在无目标时同样保持
	var pl := _mk_veh(29, 24, 0, true)
	m.select_ammo(pl, "shell", "3BK18M")
	var s9: Dictionary = m.take_shell_spec(pl)
	_check("auto.player_manual_keep", str(s9.get("id", "")) == "3BK18M", str(s9))


func _test_manual_player(m) -> void:
	var p := _mk_veh(29, 24, 0, true)
	p.attack_hull = _mk_veh(30, 0, 0, false)  # 有装甲目标，但玩家手动选 HE，不应被自动覆盖
	m.select_ammo(p, "shell", "3OF26")
	var s1: Dictionary = m.take_shell_spec(p)
	_check("player.manual_HE", str(s1.get("id", "")) == "3OF26", str(s1))
	var s2: Dictionary = m.take_shell_spec(p)
	_check("player.manual_sticky", str(s2.get("id", "")) == "3OF26", str(s2))
	# ammo_auto_player=true 时玩家车也自动选弹
	m.cfg_override["ammo_auto_player"] = true
	var s3: Dictionary = m.take_shell_spec(p)
	_check("player.auto_player_on", str(s3.get("id", "")) == "3BM60", str(s3))
	m.cfg_override.erase("ammo_auto_player")
	# cycle 选中（用 command.selected_vehicles 的 fake api 太重；直接验证 select_ammo 与 state）
	m.select_ammo(p, "shell", "3BK18M")
	var st: Dictionary = m.ensure_state(p)
	_check("player.select_ammo", str(st["slots"]["shell"]["ids"][int(st["slots"]["shell"]["selected"])]) == "3BK18M")


func _test_empty_fallback(m) -> void:
	var v := _mk_veh(12, 24, 0, false)
	var st: Dictionary = m.ensure_state(v)
	var sl: Dictionary = st["slots"]["shell"]
	sl["counts"][0] = 0
	sl["selected"] = 0
	var s: Dictionary = m.take_shell_spec(v)
	_check("fallback.selected_empty", str(s.get("id", "")) == "3BM60", str(s))
	# 连续打到空
	for i in range(40):
		m.take_shell_spec(v)
	var s2: Dictionary = m.take_shell_spec(v)
	_check("fallback.exhausted", s2.is_empty(), str(s2))
	# 无表项载具（M113 之类）
	var un := _mk_veh(2, 0, 0, false)
	var su: Dictionary = m.take_shell_spec(un)
	_check("fallback.unarmed_empty", su.is_empty())


func _test_tow(m) -> void:
	var bmp := _mk_veh(8, 12, 4, false)
	var st: Dictionary = m.ensure_state(bmp)
	_check("bmp.has_shell_slot", st["slots"].has("shell"))
	_check("bmp.has_tow_slot", st["slots"].has("tow"))
	var sp: Dictionary = m.take_shell_spec(bmp)
	# v2.10.1：BMP-3 shell 改 3OF70（100mm HE-Frag，pen 36 → through 39.6 → game_pen 12.474 → armour_k 0.08316）
	_check("bmp.shell_3of70", str(sp.get("id", "")) == "3OF70" and absf(float(sp.get("game_pen", 0.0)) - 12.474) < 0.01 and absf(float(sp.get("shell_armour_k", 0.0)) - 12.474 / 150.0) < 0.001, str(sp))
	var tw: Dictionary = m.take_tow_spec(bmp)
	# 9M117M1：through 825.0 → game_pen 259.875（不再用原始 825）
	_check("bmp.tow_9m117m1", str(tw.get("id", "")) == "9M117M1" and absf(float(tw.get("rocket_armour", 0.0)) - 259.875) < 0.01 and absf(float(tw.get("game_pen", 0.0)) - 259.875) < 0.01, str(tw))
	_check("bmp.tow_count", int(st["slots"]["tow"]["counts"][0]) == 3, str(st["slots"]["tow"]["counts"]))
	var br := _mk_veh(9, 0, 4, false)
	var st2: Dictionary = m.ensure_state(br)
	_check("bradley.no_shell_slot", not st2["slots"].has("shell"))
	var tw2: Dictionary = m.take_tow_spec(br)
	# v2.10.1：M2A3 默认/池 TOW2A（through 880 → game_pen 277.2）；TOW2B 不进受支持池
	_check("bradley.tow_tow2a", str(tw2.get("id", "")) == "TOW2A" and absf(float(tw2.get("rocket_armour", 0.0)) - 277.2) < 0.01, str(tw2))
	_check("bradley.tow_count", int(st2["slots"]["tow"]["counts"][0]) == 3)
	# 非 ATGM 载具无 tow 槽
	var t90 := _mk_veh(29, 24, 0, false)
	var no_tow: Dictionary = m.take_tow_spec(t90)
	_check("tow.only_bmp_bradley", no_tow.is_empty())


func _test_sync(m) -> void:
	var v := _mk_veh(29, 24, 0, false)
	var st: Dictionary = m.ensure_state(v)
	var ha: FHull = v.hull_ammo
	ha.shells = 20
	m._sync_vehicle(v, st)
	var c: Array = st["slots"]["shell"]["counts"]
	_check("sync.20_sum", _sum(c) == 20, str(c))
	_check("sync.20_exact", c == [9, 3, 3, 5], str(c))
	ha.shells = 24
	m._sync_vehicle(v, st)
	var c2: Array = st["slots"]["shell"]["counts"]
	_check("sync.refill_full", c2 == [10, 4, 4, 6], str(c2))
	# 开火后再 sync 不应被重置成满额
	m.take_shell_spec(v)  # counts 10→9
	ha.shells = 23           # 游戏侧 has spent_main 后总数 23（同步）
	m._sync_vehicle(v, st)
	var c3: Array = st["slots"]["shell"]["counts"]
	_check("sync.no_double_reset", _sum(c3) == 23 and int(c3[0]) == 9, str(c3))
	# BMP tows 同步
	var bmp := _mk_veh(8, 12, 4, false)
	var sb: Dictionary = m.ensure_state(bmp)
	m.take_tow_spec(bmp)
	var hab: FHull = bmp.hull_ammo
	hab.tows = 3
	m._sync_vehicle(bmp, sb)
	_check("sync.bmp_tow_sum", _sum(sb["slots"]["tow"]["counts"]) == 3, str(sb["slots"]["tow"]["counts"]))
	hab.tows = 4
	m._sync_vehicle(bmp, sb)
	_check("sync.bmp_tow_refill", _sum(sb["slots"]["tow"]["counts"]) == 4)


func _test_gate(mgr) -> void:
	var m = mgr.get_script().new()
	m.init_runtime(mgr.table)
	# 默认（单机平衡、开关全开）应为 active
	var v := _mk_veh(29, 24, 0, false)
	_check("gate.default_on", m.is_active())
	m.cfg_override["ammo_system"] = false
	_check("gate.ammo_system_off", not m.is_active())
	_check("gate.off_take_empty", m.take_shell_spec(v).is_empty())
	m.cfg_override["ammo_system"] = true
	# v2.9.0：crew_refinement 关/开不影响弹药本身
	m.cfg_override["crew_refinement"] = false
	_check("gate.crew_refinement_off_still_on", m.is_active())
	m.cfg_override["crew_refinement"] = true
	m.cfg_override["difficulty"] = "原版"
	_check("gate.vanilla_diff_off", not m.is_active())
	m.cfg_override.erase("difficulty")
	# 联机：房主/单机启用；客户端只读（is_active 用于快照/UI，但 fire_shell 返回 client 不扣池）
	var api := FApi.new()
	m.api = api
	_check("gate.sp_api_on", m.is_active())
	api.mp = true
	_check("gate.mp_host_on", m.is_active() and m._mp_role() == 1)
	m.role_override = 2
	_check("gate.mp_client_readonly", m.is_client() and str(m.fire_shell(v).get("state", "")) == "client")
	m.role_override = -1
	api.mp = false
	api.solo = true
	_check("gate.solo_split_off", not m.is_active())
	api.solo = false
	# table 缺失/空
	var m3 = mgr.get_script().new()
	m3.init_runtime({})
	_check("gate.empty_table_off", not m3.is_active())


func _test_tolerance(m) -> void:
	# 无 hull_ammo：用表基准，不崩
	var v := FVeh.new()
	v.kind = 29
	v.hull_ammo = null
	var st: Dictionary = m.ensure_state(v)
	_check("tol.no_hull_ammo_state", not st.is_empty() and st["slots"]["shell"]["counts"] == [10, 4, 4, 6], str(st))
	var sp: Dictionary = m.take_shell_spec(v)
	_check("tol.no_hull_ammo_take", str(sp.get("id", "")) == "3BM60", str(sp))
	m._sync_vehicle(v, st)
	_check("tol.no_hull_ammo_sync_noop", true)
	# 未知 kind
	var u := _mk_veh(999, 0, 0, false)
	var su: Dictionary = m.ensure_state(u)
	_check("tol.unknown_kind_empty_def", su.get("empty_def", false) == true)
	_check("tol.unknown_kind_take_empty", m.take_shell_spec(u).is_empty())


# ---------------------------------------------------------------------------
# v2.9.0 新增测试：装填字段/公式/发射钩子/联机快照与只读
# ---------------------------------------------------------------------------

func _test_reload_table(m) -> void:
	var exp := {"0": ["shell"], "7": ["shell"], "8": ["shell", "tow"], "9": ["tow"],
		"12": ["shell"], "27": ["shell"], "29": ["shell"], "30": ["shell"]}
	var got_slots := 0
	var missing: Array = []
	var bad_mode: Array = []
	var bad_src: Array = []
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			var sd: Dictionary = slots[sn]
			if not bool(sd.get("supported", false)):
				continue
			got_slots += 1
			if not exp.has(str(k)) or not (sn in exp[str(k)]):
				missing.append("%s/%s" % [str(k), sn])
				continue
			if float(sd.get("reload_s", 0.0)) <= 0.0:
				missing.append("reload_s:%s/%s" % [str(k), sn])
			if not (str(sd.get("reload_mode", "")) in ["auto", "manual"]):
				bad_mode.append("%s/%s=%s" % [str(k), sn, str(sd.get("reload_mode", ""))])
			var src := str(sd.get("reload_source", ""))
			if not src.begins_with("http") and not src.begins_with("现实"):
				bad_src.append("%s/%s=%s" % [str(k), sn, src])
			if str(sd.get("reload_note", "")) == "":
				missing.append("note:%s/%s" % [str(k), sn])
	_check("reload.supported_slots_9", got_slots == 9 and missing.is_empty(), "n=%d %s" % [got_slots, str(missing)])
	_check("reload.mode_valid", bad_mode.is_empty(), str(bad_mode))
	_check("reload.source_valid", bad_src.is_empty(), str(bad_src))
	var vals := {"0": 7.0, "7": 7.8, "8": 4.0, "9": 13.0, "12": 7.0, "27": 7.0, "29": 7.0, "30": 6.5}
	var bad_val: Array = []
	for k in vals.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			if not bool((slots[sn] as Dictionary).get("supported", false)):
				continue
			if absf(float((slots[sn] as Dictionary).get("reload_s", 0.0)) - float(vals[k])) > 0.001:
				bad_val.append("%s/%s" % [k, sn])
	_check("reload.wt_values", bad_val.is_empty(), str(bad_val))
	var modes := {"0": "auto", "7": "manual", "8": "auto", "9": "manual", "12": "auto", "27": "auto", "29": "auto", "30": "manual"}
	var bad_m: Array = []
	for k in modes.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			if not bool((slots[sn] as Dictionary).get("supported", false)):
				continue
			if str((slots[sn] as Dictionary).get("reload_mode", "")) != str(modes[k]):
				bad_m.append("%s/%s" % [k, sn])
	_check("reload.auto_manual_split", bad_m.is_empty(), str(bad_m))


func _test_reload_math(m) -> void:
	_check("rmath.auto_ignores_crew", absf(m.reload_time({"reload_s": 7.0, "reload_mode": "auto"}, 0.85, 1.5) - 7.0) < 0.0001)
	var man: float = m.reload_time({"reload_s": 6.5, "reload_mode": "manual"}, 0.93, 1.2)
	_check("rmath.manual_vet_cr", absf(man - 6.5 * 0.93 * 1.2) < 0.001, str(man))
	_check("rmath.no_reload_s_minus1", m.reload_time({}, 1.0, 1.0) < 0.0)
	var v := _mk_veh(30, 24, 0, false)
	v.crew_grade = 4
	var spec := {"reload_s": 6.5, "reload_mode": "manual"}
	_check("rmath.vet_mul_ace", absf(m.reload_for(v, spec, 1.0) - 6.5 * 0.76923) < 0.001, str(m.reload_for(v, spec, 1.0)))
	var v2 := _mk_veh(29, 24, 0, false)
	v2.crew_grade = 4
	var spec2 := {"reload_s": 7.0, "reload_mode": "auto"}
	_check("rmath.auto_ace_still_7", absf(m.reload_for(v2, spec2, 1.5) - 7.0) < 0.001, str(m.reload_for(v2, spec2, 1.5)))
	# 投影类型：AP/APFSDS/HE → AP；HEAT/ATGM → HEAT
	_check("rkind.apfsds", m.proj_kind_of({"class": "APFSDS"}) == "AP")
	_check("rkind.he", m.proj_kind_of({"class": "HE"}) == "AP")
	_check("rkind.heat", m.proj_kind_of({"class": "HEAT"}) == "HEAT")
	_check("rkind.atgm", m.proj_kind_of({"class": "ATGM"}) == "HEAT")
	_check("rkind.heatfs", m.proj_kind_of({"class": "HEATFS"}) == "HEAT")
	# ammo 条目级 reload_s 覆盖（克隆表，避免污染共享表）
	var mm = m.get_script().new()
	mm.init_runtime(m.table.duplicate(true))
	mm.gate_override = 1
	var ammo0: Dictionary = mm.veh_defs["29"]["slots"]["shell"]["ammo"][0]
	ammo0["reload_s"] = 5.5
	ammo0["reload_mode"] = "manual"
	var meta: Array = mm._reload_meta(29, "shell", "3BM60")
	_check("rov.entry_overrides_slot", absf(float(meta[0]) - 5.5) < 0.001 and str(meta[1]) == "manual", str(meta))
	var v3 := _mk_veh(29, 24, 0, true)
	mm.select_ammo(v3, "shell", "3BM60")
	var sl: Dictionary = mm.ensure_state(v3)["slots"]["shell"]
	_check("rov.state_reload_per_ammo", absf(float(sl["reload_s"][0]) - 5.5) < 0.001 and absf(float(sl["reload_s"][1]) - 7.0) < 0.001, str(sl["reload_s"]))
	var s_ov: Dictionary = mm.fire_shell(v3)
	_check("rov.manual_rt", absf(mm.reload_for(v3, s_ov, 1.0) - 5.5) < 0.001, str(mm.reload_for(v3, s_ov, 1.0)))


func _test_launch_hooks(m) -> void:
	# pending 主炮弹种：on_shell_launch 取 pending、不二次扣池
	var v := _mk_veh(29, 24, 0, false)
	var spec: Dictionary = m.fire_shell(v)   # 3BM60，counts 10→9
	m.set_pending_shell(v, spec)
	var got: Dictionary = m.on_shell_launch(null, v)
	var st: Dictionary = m.ensure_state(v)
	_check("hook.pending_consumed", str(got.get("id", "")) == "3BM60" and str(got.get("state", "")) == "ok" and int(st["slots"]["shell"]["counts"][0]) == 9, str(got))
	_check("hook.pending_armour_k", absf(float(got.get("shell_armour_k", 0.0)) - 200.97 / 150.0) < 0.001 and absf(float(got.get("blast_k", 0.0)) - 0.40) < 0.001)
	# BMP-3 主炮路径（bmp3_guns._fire_main 不经 vehicle_refined._fire）：无 pending → 自行扣池并覆盖 _reload_t
	var bmp := _mk_veh(8, 12, 4, false)
	var r1: Dictionary = m.on_shell_launch(null, bmp)
	var sb: Dictionary = m.ensure_state(bmp)
	_check("hook.bmp_main_auto", str(r1.get("id", "")) == "3OF70" and int(sb["slots"]["shell"]["counts"][0]) == 11, str(r1))
	_check("hook.bmp_reload_4s", absf(bmp._reload_t - 4.0) < 0.001, str(bmp._reload_t))
	_check("hook.bmp_tow_untouched", absf(bmp._tow_t) < 0.001)
	# BMP-3 TOW 路径：无 pending → 扣池并写 _tow_t，不影响主炮 _reload_t
	var r2: Dictionary = m.on_rocket_launch(null, bmp)
	_check("hook.bmp_tow_id", str(r2.get("id", "")) == "9M117M1" and int(sb["slots"]["tow"]["counts"][0]) == 3, str(r2))
	_check("hook.bmp_tow_reload_4s", absf(bmp._tow_t - 4.0) < 0.001)
	_check("hook.no_cross_slot", absf(bmp._reload_t - 4.0) < 0.001, str(bmp._reload_t))
	# 空池：返回 block（不发射空弹）
	var ve := _mk_veh(29, 24, 0, false)
	var se: Dictionary = m.ensure_state(ve)
	for i in range((se["slots"]["shell"]["counts"] as Array).size()):
		se["slots"]["shell"]["counts"][i] = 0
	var rb: Dictionary = m.on_shell_launch(null, ve)
	_check("hook.empty_blocks", bool(rb.get("block", false)), str(rb))
	# 无 pending 的 TOW 手动：M2A3（13.0s 人工）→ _tow_t 写入 = 13×Realism+老兵系数(等级1)×cr
	var br := _mk_veh(9, 0, 4, false)
	br.crew_grade = 1
	var r3: Dictionary = m.on_rocket_launch(null, br)
	var exp_tow: float = 13.0 * float(m.VET_RELOAD_MUL[1]) * 1.0
	_check("hook.bradley_tow_manual", str(r3.get("id", "")) == "TOW2A" and absf(br._tow_t - exp_tow) < 0.001, "%s %.4f" % [str(r3.get("id", "")), br._tow_t])
	# 非受支持载具 / 非载具对象：不走弹药、不登记状态
	var truck := _mk_veh(2, 0, 0, false)
	_check("hook.unsupported_no_state", m.on_shell_launch(null, truck).is_empty() and not m._states.has(truck.get_instance_id()))
	var man := FSold.new()
	_check("hook.nonvehicle_ignored", m.on_rocket_launch(null, man).is_empty())
	# 主炮/TOW 装填不串用：T-90M 主炮 7.0 自动，TOW 槽不存在
	var no_tow: Dictionary = m.on_rocket_launch(null, _mk_veh(29, 24, 0, false))
	_check("hook.no_tow_slot_ignored", no_tow.is_empty())


func _test_client_net(m) -> void:
	var host = m.get_script().new()
	host.init_runtime(m.table)
	host.gate_override = 1
	host.role_override = 1
	var v := _mk_veh(29, 24, 0, false)
	var s0: Dictionary = host.ensure_state(v)
	host.fire_shell(v)   # 3BM60 counts 10→9
	v._reload_t = 3.45
	var snap: Dictionary = host.net_vehicle_snapshot(v)
	var srec: Dictionary = {}
	if (snap.get("slots", []) as Array).size() == 1:
		srec = snap["slots"][0]
	_check("net.snapshot_made", not snap.is_empty() and str(snap.get("sig", "")) != "" and not srec.is_empty(), str(snap.keys()))
	_check("net.snapshot_fields", int(srec.get("selected", -1)) == 0 and (srec.get("entries", []) as Array).size() == 4
		and absf(float(srec.get("reload_t", 0.0)) - 3.45) < 0.01 and int(srec.get("shots", 0)) == 1, str(srec))
	var re_s: Array = srec.get("reload_eff", [])
	_check("net.snapshot_reload_eff", re_s.size() == 4 and absf(float(re_s[0]) - 7.0) < 0.01, str(re_s))

	var cl = m.get_script().new()
	cl.init_runtime(m.table)
	cl.gate_override = 1
	cl.role_override = 2
	cl.api = FApi.new()
	cl.role_override = 2
	var cv := _mk_veh(29, 24, 0, true)
	_check("net.client_before_sync", cl.is_client() and cl.get_rows(cv).is_empty())
	cl.net_apply_vehicle(cv, snap, true)
	var fgame := FGame.new()
	var fcmd := FCmd.new()
	fcmd.selected_vehicles = [cv]
	fgame.command = fcmd
	(cl.api as FApi).game = fgame
	var rows: Array = cl.get_rows(cv)
	var counts: Array = []
	if rows.size() == 1:
		for rr in rows[0]["rows"]:
			counts.append(int(rr.get("count", 0)))
	_check("net.client_rows_synced", rows.size() == 1 and counts == [9, 4, 4, 6], str(counts))
	_check("net.client_reload_applied", absf(cv._reload_t - 3.45) < 0.01, str(cv._reload_t))
	_check("net.client_server_snapshot_empty", cl.net_vehicle_snapshot(cv).is_empty())
	# 客户端只读：不本地扣弹、不本地自动选弹
	var fr: Dictionary = cl.fire_shell(cv)
	_check("net.client_fire_state", str(fr.get("state", "")) == "client", str(fr))
	_check("net.client_take_empty", cl.take_shell_spec(cv).is_empty() and cl.take_tow_spec(cv).is_empty())
	_check("net.client_host_select_false", not cl.host_select(cv, "shell", 3))
	_check("net.client_no_local_auto", cl.on_shell_launch(null, cv).is_empty() and cl.on_rocket_launch(null, cv).is_empty())
	var rows2: Array = cl.get_rows(cv)
	var counts2: Array = []
	if rows2.size() == 1:
		for rr in rows2[0]["rows"]:
			counts2.append(int(rr.get("count", 0)))
	_check("net.client_counts_unchanged", counts2 == [9, 4, 4, 6] and int(cl.diag().get("shots", 0)) == 0, str(counts2))
	# 客户端切弹：经 host_node._mp_ammo_request 转发（不本地改选）
	var fh := FHost.new()
	cl.host_node = fh
	cl.select_ammo(cv, "shell", "3OF26")
	_check("net.client_select_requests", fh.reqs.size() == 1 and str(fh.reqs[0][1]) == "shell" and int(fh.reqs[0][2]) == 3, str(fh.reqs))
	_check("net.client_selected_unchanged", int(rows2[0].get("selected", -1)) == 0)
	cl.cycle_selected(1)
	_check("net.client_cycle_requests", fh.reqs.size() == 2 and int(fh.reqs[1][2]) == 1, str(fh.reqs))
	# 房主拒绝空弹种
	var st: Dictionary = host.ensure_state(v)
	st["slots"]["shell"]["counts"][3] = 0
	_check("net.host_reject_empty_type", not host.select_index_local(v, "shell", 3))
	_check("net.host_accept_valid", host.select_index_local(v, "shell", 1))
	# 设置关闭：完全回退原版
	var off = m.get_script().new()
	off.init_runtime(m.table)
	off.cfg_override["ammo_system"] = false
	_check("net.off_inactive", not off.is_active() and str(off.fire_shell(v).get("state", "")) == "off")


# ---------------------------------------------------------------------------
# v2.10.0 增补（1A）：弹种 tooltip / 最终装填值 / 老兵装填平衡 / UI 签名与重建
# ---------------------------------------------------------------------------

func _ui_script(mgr):
	if mgr != null and mgr.api != null and mgr.api.has_method("load_script"):
		return mgr.api.load_script("ammo/ammo_ui.gd")
	return null


func _test_tooltip_v2100(mgr, m) -> void:
	var uscr = _ui_script(mgr)
	_check("tip.ui_script", uscr != null)
	if uscr == null:
		return
	var ui = uscr.new()
	# 提示词给定样例必须逐字匹配
	var t1: String = ui.ammo_tooltip("3BM42", "3BM42 Mango", "APFSDS")
	_check("tip.example_3bm42", t1 == "3BM42 · 3BM42 Mango · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）", t1)
	var t2: String = ui.ammo_tooltip("3BK18M", "3BK18M HEAT-FS", "HEAT")
	_check("tip.example_3bk18m", t2 == "3BK18M · 3BK18M HEAT-FS · 弹种：HEAT（破甲弹/空心装药破甲弹）", t2)
	var t3: String = ui.ammo_tooltip("3OF26", "3OF26 HE-Frag", "HE")
	_check("tip.example_3of26", t3 == "3OF26 · 3OF26 HE-Frag · 弹种：HE（高爆弹）", t3)
	# 16 种 class 中文映射齐全
	var want := {"APFSDS": "尾翼稳定脱壳穿甲弹", "APDS": "脱壳穿甲弹", "AP": "穿甲弹",
		"HEAT": "破甲弹/空心装药破甲弹", "HE": "高爆弹", "HEI": "高爆燃烧弹",
		"API": "穿甲燃烧弹", "HEIAP": "高爆穿甲燃烧弹", "Canister": "霰弹",
		"ATGM": "反坦克导弹", "Rocket": "火箭弹", "Smoke": "烟雾弹",
		"SAM": "防空导弹", "Artillery": "火炮", "MLRS": "多管火箭", "Missile": "导弹"}
	var miss: Array = []
	for k in want.keys():
		if ui.class_zh(str(k)) != str(want[k]):
			miss.append(str(k))
	_check("tip.class_map_16", miss.is_empty(), str(miss))
	# 未知 class 原样显示、不猜（无中文括号）
	var tu: String = ui.ammo_tooltip("XYZ1", "测试弹", "FooBar")
	_check("tip.unknown_class_raw", tu == "XYZ1 · 测试弹 · 弹种：FooBar", tu)
	var te: String = ui.ammo_tooltip("XYZ2", "", "AP")
	_check("tip.empty_name_fallback", te == "XYZ2 · XYZ2 · 弹种：AP（穿甲弹）", te)
	# 数据表里每个受支持弹种（含余量 0）都能生成包含 ID 与 class 的 tooltip
	var bad: Array = []
	var n_rows := 0
	for k in m.veh_defs.keys():
		var vv := _mk_veh(int(str(k)), 24, 4, false)
		for r in m.get_rows(vv):
			for row in r.get("rows", []):
				n_rows += 1
				var tip: String = ui.ammo_tooltip(str(row.get("id", "")), str(row.get("name", "")), str(row.get("class", "")))
				if tip == "" or not tip.contains(str(row.get("id", ""))) or not tip.contains(str(row.get("class", ""))) or not tip.begins_with(str(row.get("id", "")) + " · "):
					bad.append(str(row.get("id", "")))
	_check("tip.rows_all_valid", bad.is_empty() and n_rows >= 17, "n=%d %s" % [n_rows, str(bad)])
	# 余量 0 的弹种行仍生成 tooltip（按钮层 disabled 由 _rebuild 处理）
	var vz := _mk_veh(30, 24, 0, false)
	var stz: Dictionary = m.ensure_state(vz)
	stz["slots"]["shell"]["counts"][3] = 0
	var rz: Array = m.get_rows(vz)
	var r3: Dictionary = (rz[0]["rows"] as Array)[3]
	_check("tip.zero_count_row", int(r3.get("count", -1)) == 0 and ui.ammo_tooltip(str(r3.get("id", "")), str(r3.get("name", "")), str(r3.get("class", ""))) == "M1028 · M1028 Canister · 弹种：Canister（霰弹）",
		ui.ammo_tooltip(str(r3.get("id", "")), str(r3.get("name", "")), str(r3.get("class", ""))))
	ui.free()


func _test_reload_eff_v2100(m) -> void:
	# M1A2 人工装填：新兵满员 → reload_eff == 基础 6.5；开火后 _reload_t 与 reload_eff 一致（误差≤0.01）
	var v := _mk_veh(30, 24, 0, false)
	var rows: Array = m.get_rows(v)
	var re0: float = float(rows[0]["rows"][0].get("reload_eff", -1.0))
	_check("reff.m1a2_recruit_6_5", absf(re0 - 6.5) < 0.001, str(re0))
	m.on_shell_launch(null, v)
	_check("reff.m1a2_fire_matches", absf(v._reload_t - re0) <= 0.01, "t=%.4f eff=%.4f" % [v._reload_t, re0])
	# 老兵晋级（0→4）：最终值变快，且与开火后的 _reload_t 一致
	var v4 := _mk_veh(30, 24, 0, false)
	v4.crew_grade = 4
	var re4: float = float(m.get_rows(v4)[0]["rows"][0].get("reload_eff", -1.0))
	_check("reff.m1a2_ace_5_0", absf(re4 - 5.0) < 0.01, str(re4))
	_check("reff.vet_faster", re4 < re0 - 0.5, "%.3f vs %.3f" % [re4, re0])
	m.on_shell_launch(null, v4)
	_check("reff.m1a2_ace_fire_matches", absf(v4._reload_t - re4) <= 0.01, "t=%.4f eff=%.4f" % [v4._reload_t, re4])
	# 受伤/缺装填手（乘员倍率 2.0）：最终值变慢，且与开火后一致
	var vi := _mk_veh(30, 24, 0, false)
	vi.crew_grade = 4
	vi.cr_mult = 2.0
	var rei: float = float(m.get_rows(vi)[0]["rows"][0].get("reload_eff", -1.0))
	_check("reff.loader_missing_slower", rei > re4 + 1.0 and absf(rei - 10.0) < 0.01, "%.3f vs %.3f" % [rei, re4])
	m.on_shell_launch(null, vi)
	_check("reff.loader_missing_fire_matches", absf(vi._reload_t - rei) <= 0.01, "t=%.4f eff=%.4f" % [vi._reload_t, rei])
	# 老兵逐级单调（等级 1–3 不得比等级 4 更快；等级 0 最慢/相等）
	var prev := 999.0
	var mono_ok := true
	var vals: Array = []
	for g in range(5):
		var vg := _mk_veh(30, 24, 0, false)
		vg.crew_grade = g
		var rg: float = float(m.get_rows(vg)[0]["rows"][0].get("reload_eff", -1.0))
		vals.append(snappedf(rg, 0.001))
		if rg > prev + 1e-6:
			mono_ok = false
		prev = rg
	_check("reff.vet_monotonic", mono_ok and float(vals[0]) >= float(vals[1]) and float(vals[1]) >= float(vals[2]) and float(vals[2]) >= float(vals[3]) and float(vals[3]) >= float(vals[4]), str(vals))
	# 自动装填不受老兵/乘员影响：T-90M/TANK/T-90/T-72 主炮 7.0、BMP-3 主炮与导弹 4.0 各档完全不变
	var auto_bad: Array = []
	for spec in [[29, "shell", 7.0], [8, "shell", 4.0], [8, "tow", 4.0], [0, "shell", 7.0], [12, "shell", 7.0], [27, "shell", 7.0]]:
		for g in [0, 4]:
			for cm in [1.0, 2.0]:
				var va := _mk_veh(int(spec[0]), 24, 4, false)
				va.crew_grade = g
				va.cr_mult = cm
				var got := -1.0
				for r in m.get_rows(va):
					if str(r.get("slot", "")) == str(spec[1]):
						got = float((r["rows"] as Array)[0].get("reload_eff", -1.0))
				if absf(got - float(spec[2])) > 0.0001:
					auto_bad.append("%s/%s g=%d cm=%.1f -> %.4f" % [str(spec[0]), str(spec[1]), g, cm, got])
	_check("reff.auto_ignores_vet_crew", auto_bad.is_empty(), str(auto_bad))
	# TOW 人工（M2A3）：等级 4 满员 = 10.0，与 on_rocket_launch 写入的 _tow_t 一致
	var br := _mk_veh(9, 0, 4, false)
	br.crew_grade = 4
	var rbr: Array = m.get_rows(br)
	var reb: float = float((rbr[0]["rows"] as Array)[0].get("reload_eff", -1.0))
	_check("reff.bradley_ace_10_0", absf(reb - 10.0) < 0.01, str(reb))
	m.on_rocket_launch(null, br)
	_check("reff.bradley_fire_matches", absf(br._tow_t - reb) <= 0.01, "t=%.4f eff=%.4f" % [br._tow_t, reb])
	# 联机客户端显示房主权威最终值：房主 M1A2 最高老兵 5.0；客户端本地车新兵（本地算会得 6.5）仍必须显示 5.0
	var host = m.get_script().new()
	host.init_runtime(m.table)
	host.gate_override = 1
	host.role_override = 1
	var hv := _mk_veh(30, 24, 0, false)
	hv.crew_grade = 4
	var snap: Dictionary = host.net_vehicle_snapshot(hv)
	var srec: Dictionary = snap["slots"][0] if (snap.get("slots", []) as Array).size() == 1 else {}
	var hre: Array = srec.get("reload_eff", [])
	_check("reff.host_snapshot_has_eff", hre.size() == 4 and absf(float(hre[0]) - 5.0) < 0.01, str(hre))
	var cl = m.get_script().new()
	cl.init_runtime(m.table)
	cl.gate_override = 1
	cl.role_override = 2
	cl.api = FApi.new()
	var cv := _mk_veh(30, 24, 0, true)
	cv.crew_grade = 0
	cv.cr_mult = 1.0
	cl.net_apply_vehicle(cv, snap, true)
	var crows: Array = cl.get_rows(cv)
	var cre: float = float((crows[0]["rows"] as Array)[0].get("reload_eff", -1.0)) if crows.size() == 1 else -1.0
	_check("reff.client_uses_host_authority", absf(cre - 5.0) < 0.01 and absf(cre - 6.5) > 1.0, str(cre))
	# 房主快照签名随最终装填变化（老兵晋级 → sig 改变，触发重发）
	var snap0: Dictionary = host.net_vehicle_snapshot(_mk_veh(30, 24, 0, false))
	_check("reff.snapshot_sig_tracks_eff", str(snap.get("sig", "")) != str(snap0.get("sig", "")), "%s vs %s" % [str(snap.get("sig", "")), str(snap0.get("sig", ""))])


func _test_vet_balance_v2100(m) -> void:
	var vm: Array = m.VET_RELOAD_MUL
	_check("vet.table_len_5", vm.size() == 5 and absf(float(vm[0]) - 1.0) < 1e-6 and absf(float(vm[4]) - 0.76923) < 0.0005, str(vm))
	var ok_mono := true
	for i in range(1, 5):
		if float(vm[i]) > float(vm[i - 1]) + 1e-9:
			ok_mono = false
		if i >= 1 and i <= 3 and float(vm[i]) < float(vm[4]) - 1e-9:
			ok_mono = false
	_check("vet.monotonic_no_faster_than_ace", ok_mono, str(vm))
	# 表内人工装填槽位必须带 reload_ace_s，且 reload_s×VET[4] 与 WT 王牌误差 ≤5%；自动装填不得带 ace
	var bad: Array = []
	var missing: Array = []
	var auto_bad: Array = []
	var manual_n := 0
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			var sd: Dictionary = slots[sn]
			if not bool(sd.get("supported", false)):
				continue
			var mode := str(sd.get("reload_mode", "manual"))
			if mode == "auto":
				if sd.has("reload_ace_s"):
					auto_bad.append("%s/%s" % [str(k), sn])
				continue
			manual_n += 1
			if not sd.has("reload_ace_s"):
				missing.append("%s/%s" % [str(k), sn])
				continue
			var base := float(sd.get("reload_s", 0.0))
			var ace := float(sd.get("reload_ace_s", 0.0))
			var got := base * float(vm[4])
			if absf(got - ace) / maxf(ace, 0.001) > 0.05:
				bad.append("%s/%s %.3f vs %.3f" % [str(k), sn, got, ace])
	_check("vet.manual_slots_have_ace", manual_n == 3 and missing.is_empty(), "n=%d %s" % [manual_n, str(missing)])
	_check("vet.auto_no_ace", auto_bad.is_empty(), str(auto_bad))
	_check("vet.ace_within_5pct", bad.is_empty(), str(bad))
	# 四列平衡验收（基础 / 满员新兵 / 满员最高老兵 / 缺装填手），逐槽位用子系统实际计算
	var col_bad: Array = []
	var table: Array = []
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			if not bool((slots[sn] as Dictionary).get("supported", false)):
				continue
			var sd: Dictionary = slots[sn]
			var base := float(sd.get("reload_s", 0.0))
			var cols: Array = []
			for cfg in [[0, 1.0], [4, 1.0], [4, 2.0]]:
				var vv := _mk_veh(int(str(k)), 24, 4, false)
				vv.crew_grade = int(cfg[0])
				vv.cr_mult = float(cfg[1])
				var got := -1.0
				for r in m.get_rows(vv):
					if str(r.get("slot", "")) == str(sn):
						got = float((r["rows"] as Array)[0].get("reload_eff", -1.0))
				cols.append(got)
			var mode := str(sd.get("reload_mode", "manual"))
			table.append("%s/%s %s base=%.2f new=%.2f ace=%.2f noLoader=%.2f" % [str(k), sn, mode, base, float(cols[0]), float(cols[1]), float(cols[2])])
			if mode == "auto":
				if absf(float(cols[0]) - base) > 0.0001 or absf(float(cols[1]) - base) > 0.0001 or absf(float(cols[2]) - base) > 0.0001:
					col_bad.append("auto:" + str(k) + "/" + str(sn))
			else:
				if absf(float(cols[0]) - base) > 0.0001:
					col_bad.append("newbie:" + str(k) + "/" + str(sn))
				if float(cols[1]) > base + 0.0001 or float(cols[1]) / base < 0.75 - 0.0001 or float(cols[1]) / base < 0.65:
					col_bad.append("ace:" + str(k) + "/" + str(sn) + "=%.3f" % (float(cols[1]) / base))
				if absf(float(cols[2]) - float(cols[1]) * 2.0) > 0.01 or float(cols[2]) <= float(cols[1]):
					col_bad.append("noLoader:" + str(k) + "/" + str(sn))
	_check("vet.balance_four_cols", col_bad.is_empty() and table.size() == 9, "n=%d %s | %s" % [table.size(), str(col_bad), " ; ".join(table)])


func _test_ui_sig_v2100(mgr, m) -> void:
	var uscr = _ui_script(mgr)
	_check("uisig.ui_script", uscr != null)
	if uscr == null:
		return
	var ui = uscr.new()
	ui.mgr = m
	var v := _mk_veh(30, 24, 0, false)
	var rows0: Array = m.get_rows(v)
	var s0: String = ui._sig_of(v, rows0)
	_check("uisig.title_shell", ui._slot_title("shell", float(rows0[0]["rows"][0].get("reload_eff", 0.0))) == "主炮弹种(6.5s)", ui._slot_title("shell", float(rows0[0]["rows"][0].get("reload_eff", 0.0))))
	_check("uisig.title_tow", ui._slot_title("tow", 10.0) == "反坦克导弹(10.0s)", ui._slot_title("tow", 10.0))
	_check("uisig.title_none", ui._slot_title("shell", 0.0) == "主炮弹种", ui._slot_title("shell", 0.0))
	# 老兵晋级 → 最终值变化 → 签名变化；同状态签名稳定
	v.crew_grade = 4
	var rows1: Array = m.get_rows(v)
	var s1: String = ui._sig_of(v, rows1)
	_check("uisig.sig_changes_on_vet", s0 != s1, s0 + " vs " + s1)
	_check("uisig.sig_stable_same_state", s1 == ui._sig_of(v, m.get_rows(v)))
	_check("uisig.title_ace_5_0", ui._slot_title("shell", float(rows1[0]["rows"][0].get("reload_eff", 0.0))) == "主炮弹种(5.0s)", ui._slot_title("shell", float(rows1[0]["rows"][0].get("reload_eff", 0.0))))
	# 受伤/缺装填手 → 最终值变化 → 签名变化
	v.cr_mult = 2.0
	var rows2: Array = m.get_rows(v)
	var s2: String = ui._sig_of(v, rows2)
	_check("uisig.sig_changes_on_crew", s2 != s1, s1 + " vs " + s2)
	# 重建面板：标题显示最终值、每个按钮与包装节点都有 tooltip、余量 0 的按钮 disabled 且由包装节点接悬停
	var box := VBoxContainer.new()
	ui._box = box
	ui._rebuild(v, rows2)
	var labels: Array = []
	var wraps: Array = []
	for c in box.get_children():
		if c is Label:
			labels.append((c as Label).text)
		elif c is HBoxContainer:
			for h in c.get_children():
				if h is Label:
					labels.append((h as Label).text)
				elif h is MarginContainer:
					wraps.append(h)
	_check("uisig.rebuild_title_final", "主炮弹种(10.0s)" in labels, str(labels))
	_check("uisig.rebuild_wraps_4", wraps.size() == 4, str(wraps.size()))
	var tip_ok := true
	var tip0 := ""
	for w in wraps:
		var ww: MarginContainer = w
		if ww.tooltip_text == "" or ww.mouse_filter != Control.MOUSE_FILTER_STOP:
			tip_ok = false
		for bc in ww.get_children():
			if bc is Button:
				var bb: Button = bc
				if bb.tooltip_text != ww.tooltip_text or bb.tooltip_text == "":
					tip_ok = false
				if tip0 == "":
					tip0 = ww.tooltip_text
	_check("uisig.tooltip_set_all", tip_ok and tip0 == "M829A2 · M829A2 APFSDS · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）", tip0)
	# 余量 0 的按钮（M1028）：disabled 且 mouse_filter=IGNORE，包装节点仍持 tooltip（悬停可弹出）
	v.cr_mult = 1.0
	var vz := _mk_veh(30, 24, 0, false)
	var stz: Dictionary = m.ensure_state(vz)
	stz["slots"]["shell"]["counts"][3] = 0
	var rz: Array = m.get_rows(vz)
	ui._rebuild(vz, rz)
	var wraps2: Array = []
	for c in box.get_children():
		if c is HBoxContainer:
			for h in c.get_children():
				if h is MarginContainer:
					wraps2.append(h)
	var z_ok := false
	var z_tip := ""
	if wraps2.size() == 4:
		var w3: MarginContainer = wraps2[3]
		var b3: Button = null
		for bc in w3.get_children():
			if bc is Button:
				b3 = bc
		if b3 != null:
			z_ok = b3.disabled and b3.mouse_filter == Control.MOUSE_FILTER_IGNORE and w3.tooltip_text == "M1028 · M1028 Canister · 弹种：Canister（霰弹）" and w3.mouse_filter == Control.MOUSE_FILTER_STOP
			z_tip = w3.tooltip_text
	_check("uisig.zero_count_disabled_hover_wrapper", z_ok, z_tip)
	# 可点击按钮（余量>0）保持 STOP，仍可点击
	var c_ok := false
	if wraps2.size() == 4:
		for bc in (wraps2[0] as MarginContainer).get_children():
			if bc is Button:
				c_ok = not (bc as Button).disabled and (bc as Button).mouse_filter == Control.MOUSE_FILTER_STOP
	_check("uisig.enabled_button_clickable", c_ok)
	box.free()
	ui.free()


# ---------------------------------------------------------------------------
# v2.10.1：弹种平衡（pen_scale / WT 10m 数据 / 池 / AI / 手动覆盖 / 穿深校准）
# ---------------------------------------------------------------------------

func _test_v2101_data(m) -> void:
	# 单一换算常量（consts 里只允许一个 scale 常量，且为 pen_scale=0.315）
	var consts: Dictionary = m.table.get("consts", {})
	var scale_keys: Array = []
	for k in consts.keys():
		if str(k).to_lower().contains("scale"):
			scale_keys.append(str(k))
	_check("v101.pen_scale_single", scale_keys == ["pen_scale"] and absf(float(consts.get("pen_scale", 0.0)) - 0.315) < 1e-9, str(consts))
	_check("v101.through_per_mm_kept", absf(float(consts.get("through_per_mm", 0.0)) - 1.1) < 1e-9 and absf(m.pen_scale() - 0.315) < 1e-9, str(consts))
	# WT 10m 数据表值
	var want := {
		"3BM22": 425, "3BM42": 457, "3BM46": 532, "3OF26": 42, "3BK18M": 550, "3BM60": 580,
		"DM53A1": 653, "DM63A1": 653, "DM12A1": 480, "DM11": 37, "M829A2": 629, "M829A3": 633,
		"M830A1": 350, "M1028": 30, "3OF70": 36, "9M117M1": 750, "TOW2A": 800, "TOW2B": 100, "3BM42-2": 544,
	}
	var bad_val: Array = []
	for aid in want.keys():
		if not m.ammo_defs.has(aid):
			bad_val.append(aid + ":missing")
		elif absf(float((m.ammo_defs[aid] as Dictionary).get("pen_mm", -1.0)) - float(want[aid])) > 0.001:
			bad_val.append("%s=%s" % [aid, str((m.ammo_defs[aid] as Dictionary).get("pen_mm", null))])
	_check("v101.wt_values", bad_val.is_empty(), str(bad_val))
	_check("v101.3uof19_removed", not m.ammo_defs.has("3UOF19"))
	# approx / 备注 / 来源
	var d_tow2b: Dictionary = m.ammo_defs.get("TOW2B", {})
	var d_dm63: Dictionary = m.ammo_defs.get("DM63A1", {})
	var d_m1028: Dictionary = m.ammo_defs.get("M1028", {})
	var d_m829a3: Dictionary = m.ammo_defs.get("M829A3", {})
	var d_tow2a: Dictionary = m.ammo_defs.get("TOW2A", {})
	_check("v101.tow2b_approx_100", absf(float(d_tow2b.get("pen_mm", 0.0)) - 100.0) < 0.001 and bool(d_tow2b.get("approx", false)) and str(d_tow2b.get("notes", "")).find("顶攻") >= 0, str(d_tow2b))
	_check("v101.dm63_approx_653", absf(float(d_dm63.get("pen_mm", 0.0)) - 653.0) < 0.001 and bool(d_dm63.get("approx", false)), str(d_dm63))
	_check("v101.m829a3_approx", absf(float(d_m829a3.get("pen_mm", 0.0)) - 633.0) < 0.001 and bool(d_m829a3.get("approx", false)), str(d_m829a3))
	_check("v101.m1028_blast_1_6", absf(float(d_m1028.get("blast_k", 0.0)) - 1.60) < 0.001 and bool(d_m1028.get("approx", false)), str(d_m1028))
	_check("v101.tow2a_800", absf(float(d_tow2a.get("pen_mm", 0.0)) - 800.0) < 0.001 and not bool(d_tow2a.get("approx", true)), str(d_tow2a))
	# 修正/新增条目都记录 pen_source URL
	var no_src: Array = []
	for aid in ["3BM22", "3BM42", "3BM46", "3OF26", "DM53A1", "DM63A1", "DM11", "M829A3", "M830A1", "M1028", "3OF70", "TOW2A", "TOW2B", "3BM42-2"]:
		if not str((m.ammo_defs.get(aid, {}) as Dictionary).get("pen_source", "")).begins_with("http"):
			no_src.append(aid)
	_check("v101.pen_sources", no_src.is_empty(), str(no_src))
	# HE 的 blast_k 未被削弱（3OF26 1.80 / DM11 2.00 / 3OF70 1.00）
	_check("v101.he_blast_kept", absf(float((m.ammo_defs["3OF26"] as Dictionary).get("blast_k", 0.0)) - 1.80) < 0.001 and absf(float((m.ammo_defs["DM11"] as Dictionary).get("blast_k", 0.0)) - 2.00) < 0.001 and absf(float((m.ammo_defs["3OF70"] as Dictionary).get("blast_k", 0.0)) - 1.00) < 0.001)
	# TOW2B 不进入任何受支持槽位池
	var tow2b_in: Array = []
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			var sd: Dictionary = slots[sn]
			if not bool(sd.get("supported", false)):
				continue
			if str(sd.get("default", "")) == "TOW2B":
				tow2b_in.append("%s/%s:default" % [str(k), sn])
			for a in sd.get("ammo", []):
				if str((a as Dictionary).get("id", "")) == "TOW2B":
					tow2b_in.append("%s/%s" % [str(k), sn])
	_check("v101.tow2b_not_in_pools", tow2b_in.is_empty(), str(tow2b_in))


func _test_v2101_conversion(m) -> void:
	# 所有受支持槽位的每个弹种：通过 _make_spec 真实换算，game_pen = through*0.315；
	# shell_armour_k = game_pen/150；rocket_armour = game_pen；HE/HEI/Canister 同样走该路径
	var bad: Array = []
	var n := 0
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			var sd: Dictionary = slots[sn]
			if not bool(sd.get("supported", false)):
				continue
			var v := _mk_veh(int(str(k)), 24, 4, false)
			var st: Dictionary = m.ensure_state(v)
			var sl: Dictionary = st["slots"].get(sn, {})
			for i in range((sl.get("ids", []) as Array).size()):
				var spec: Dictionary = m._make_spec(sl, i, sn, "test")
				var aid := str(spec.get("id", ""))
				var gp: float = float(spec.get("through", 0.0)) * 0.315
				n += 1
				if absf(float(spec.get("game_pen", -1.0)) - gp) > 0.001:
					bad.append(aid + ":gp")
				if absf(float(spec.get("shell_armour_k", -1.0)) - gp / 150.0) > 0.0001:
					bad.append(aid + ":k")
				if absf(float(spec.get("rocket_armour", -1.0)) - gp) > 0.001:
					bad.append(aid + ":r")
	_check("v101.spec_conversion_all", bad.is_empty() and n >= 26, "n=%d %s" % [n, str(bad)])
	# 关键数值（WT 原始 through 保留，不被改写为游戏值）
	var sp60: Dictionary = _calib_spec_for(m, "3BM60", "shell")
	_check("v101.raw_through_kept", absf(float(sp60.get("through", 0.0)) - 638.0) < 0.001 and absf(float(sp60.get("pen_mm", 0.0)) - 580.0) < 0.001, str(sp60))
	_check("v101.3bm60_game_pen_201", absf(float(sp60.get("game_pen", 0.0)) - 200.97) < 0.01 and absf(float(sp60.get("shell_armour_k", 0.0)) - 200.97 / 150.0) < 0.001, str(sp60))
	_check("v101.not_raw_through_as_k", absf(float(sp60.get("shell_armour_k", 0.0)) - 4.25) > 1.0 and absf(float(sp60.get("shell_armour_k", 0.0)) - 638.0 / 150.0) > 1.0, str(sp60.get("shell_armour_k", null)))
	# HE：3OF26 through 46.2 → game_pen 14.553，blast_k 仍 1.80（不削弱爆炸定位参数）
	var sphe: Dictionary = _calib_spec_for(m, "3OF26", "shell")
	_check("v101.he_same_path", absf(float(sphe.get("game_pen", 0.0)) - 14.553) < 0.01 and absf(float(sphe.get("shell_armour_k", 0.0)) - 14.553 / 150.0) < 0.001 and absf(float(sphe.get("blast_k", 0.0)) - 1.80) < 0.001, str(sphe))
	# HEI（3UOF8 不在受支持池，按同一公式验证 _make_spec 路径）与 Canister M1028
	var sphei: Dictionary = _calib_spec_for(m, "3UOF8", "shell")
	_check("v101.hei_same_path", absf(float(sphei.get("game_pen", 0.0)) - 16.5 * 0.315) < 0.01, str(sphei))
	var spcan: Dictionary = _calib_spec_for(m, "M1028", "shell")
	_check("v101.canister_same_path", absf(float(spcan.get("game_pen", 0.0)) - 33.0 * 0.315) < 0.01 and absf(float(spcan.get("shell_armour_k", 0.0)) - 33.0 * 0.315 / 150.0) < 0.001 and absf(float(spcan.get("blast_k", 0.0)) - 1.60) < 0.001, str(spcan))
	# 火箭/ATGM：rocket_armour = game_pen（不再是 825/990 原始值）
	var sp9m: Dictionary = _calib_spec_for(m, "9M117M1", "tow")
	_check("v101.atgm_9m117m1_260", absf(float(sp9m.get("rocket_armour", 0.0)) - 259.875) < 0.01 and absf(float(sp9m.get("rocket_armour", 0.0)) - 825.0) > 100.0, str(sp9m))
	var sptow: Dictionary = _calib_spec_for(m, "TOW2A", "tow")
	_check("v101.atgm_tow2a_277", absf(float(sptow.get("rocket_armour", 0.0)) - 277.2) < 0.01, str(sptow))
	var sptowb: Dictionary = _calib_spec_for(m, "TOW2B", "tow")
	_check("v101.atgm_tow2b_35", absf(float(sptowb.get("rocket_armour", 0.0)) - 34.65) < 0.01, str(sptowb))


func _test_v2101_pools(m) -> void:
	var exp := {
		0: {"ids": ["3BM42", "3BM60", "3BK18M", "3OF26"], "counts": [10, 4, 4, 6], "default": "3BM42"},
		12: {"ids": ["3BM42", "3BM60", "3BK18M", "3OF26"], "counts": [10, 4, 4, 6], "default": "3BM42"},
		29: {"ids": ["3BM60", "3BM42-2", "3BK18M", "3OF26"], "counts": [10, 4, 4, 6], "default": "3BM60"},
		27: {"ids": ["3BM22", "3BM42", "3BK18M", "3OF26"], "counts": [8, 6, 4, 6], "default": "3BM22"},
		7: {"ids": ["DM53A1", "DM63A1", "DM12A1", "DM11"], "counts": [10, 4, 4, 6], "default": "DM53A1"},
		30: {"ids": ["M829A2", "M829A3", "M830A1", "M1028"], "counts": [12, 4, 6, 2], "default": "M829A2"},
	}
	var bad: Array = []
	for k in exp.keys():
		var v := _mk_veh(int(k), 24, 0, false)
		var st: Dictionary = m.ensure_state(v)
		var sl: Dictionary = st["slots"].get("shell", {})
		var e: Dictionary = exp[k]
		if sl.get("ids", []) != e["ids"]:
			bad.append("%d:ids=%s" % [int(k), str(sl.get("ids", []))])
		if sl.get("counts", []) != e["counts"]:
			bad.append("%d:counts=%s" % [int(k), str(sl.get("counts", []))])
		if str(sl.get("default_id", "")) != str(e["default"]):
			bad.append("%d:default=%s" % [int(k), str(sl.get("default_id", ""))])
		if int(sl.get("selected", -1)) != (sl.get("ids", []) as Array).find(str(e["default"])):
			bad.append("%d:selected" % int(k))
		if _sum(sl.get("counts", [])) != 24:
			bad.append("%d:sum" % int(k))
	_check("v101.pools_shell", bad.is_empty(), str(bad))
	# BMP-3：shell 3OF70×12 默认 3OF70；tow 9M117M1×4
	var bmp := _mk_veh(8, 12, 4, false)
	var sb: Dictionary = m.ensure_state(bmp)
	var bsh: Dictionary = sb["slots"]["shell"]
	var btw: Dictionary = sb["slots"]["tow"]
	_check("v101.pool_bmp3_3of70", bsh.get("ids", []) == ["3OF70"] and bsh.get("counts", []) == [12] and str(bsh.get("default_id", "")) == "3OF70" and int(bsh.get("selected", -1)) == 0 and btw.get("ids", []) == ["9M117M1"] and btw.get("counts", []) == [4], "%s %s" % [str(bsh), str(btw)])
	# M2A3：tow TOW2A×4 默认 TOW2A
	var br := _mk_veh(9, 0, 4, false)
	var sbr: Dictionary = m.ensure_state(br)
	var btow: Dictionary = sbr["slots"]["tow"]
	_check("v101.pool_m2a3_tow2a", btow.get("ids", []) == ["TOW2A"] and btow.get("counts", []) == [4] and str(btow.get("default_id", "")) == "TOW2A" and int(btow.get("selected", -1)) == 0, str(btow))
	# 3BM42-2 在 T-90M 池；3OF70 是 BMP-3 默认；3BM46 已不在任何池
	var has_42_2 := false
	for a in m.veh_defs["29"]["slots"]["shell"]["ammo"]:
		if str((a as Dictionary).get("id", "")) == "3BM42-2":
			has_42_2 = true
	var has_3bm46 := false
	for k in m.veh_defs.keys():
		var slots: Dictionary = (m.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			for a in (slots[sn] as Dictionary).get("ammo", []):
				if str((a as Dictionary).get("id", "")) == "3BM46":
					has_3bm46 = true
	_check("v101.3bm42_2_in_t90m", has_42_2 and not has_3bm46, str(m.veh_defs["29"]["slots"]["shell"]["ammo"]))


func _test_v2101_ai(m) -> void:
	# 1) MBT/重甲：T-90A 默认 3BM42，但遇重甲用最高穿深 APFSDS 3BM60
	var t90a := _mk_veh(12, 24, 0, false)
	t90a.attack_hull = _mk_veh(29, 0, 0, false)
	var s1: Dictionary = m.take_shell_spec(t90a)
	_check("v101.ai_heavy_top_ap", str(s1.get("id", "")) == "3BM60", str(s1))
	# 2) 轻甲：T-90A 遇 BMP-3(8) → 默认 AP 3BM42，不消耗顶级 3BM60
	var t90a2 := _mk_veh(12, 24, 0, false)
	t90a2.attack_hull = _mk_veh(8, 0, 0, false)
	var s2: Dictionary = m.take_shell_spec(t90a2)
	_check("v101.ai_light_default_ap", str(s2.get("id", "")) == "3BM42", str(s2))
	# 3) 轻甲（IFV/APC/Stryker/软皮）同样默认 AP
	var t90a3 := _mk_veh(12, 24, 0, false)
	var light_bad: Array = []
	for lk in [1, 8, 9, 17, 19, 20, 2, 3, 23]:
		var lh := _mk_veh(int(lk), 0, 0, false)
		var got: String = m._pick_light(m.ensure_state(t90a3)["slots"]["shell"], lh)
		if got != "3BM42":
			light_bad.append("%d=%s" % [int(lk), got])
	_check("v101.ai_light_classes_default", light_bad.is_empty(), str(light_bad))
	# 4) 默认 AP 用尽 → 回退高档 3BM60
	var t90a4 := _mk_veh(12, 24, 0, false)
	var sl4: Dictionary = m.ensure_state(t90a4)["slots"]["shell"]
	sl4["counts"][0] = 0
	t90a4.attack_hull = _mk_veh(8, 0, 0, false)
	var s4: Dictionary = m.take_shell_spec(t90a4)
	_check("v101.ai_light_default_empty_top", str(s4.get("id", "")) == "3BM60", str(s4))
	# 5) 默认 AP 无法有效击穿（装甲正面值高于默认 AP 穿深）→ 回退高档
	var t90a5 := _mk_veh(12, 24, 0, false)
	m.armor_front_override["8"] = 170.0   # 3BM42 game_pen 158.35 < 170；3BM60 200.97 >= 170
	t90a5.attack_hull = _mk_veh(8, 0, 0, false)
	var s5: Dictionary = m.take_shell_spec(t90a5)
	m.armor_front_override.clear()
	_check("v101.ai_light_default_cant_pen_top", str(s5.get("id", "")) == "3BM60", str(s5))
	# 6) 步兵：HE → HEAT → AP；M1028 Canister 不主动选
	var v6 := _mk_veh(29, 24, 0, false)
	v6._target = FSold.new()
	var s6: Dictionary = m.take_shell_spec(v6)
	_check("v101.ai_infantry_he", str(s6.get("id", "")) == "3OF26", str(s6))
	var sl6: Dictionary = m.ensure_state(v6)["slots"]["shell"]
	sl6["counts"][3] = 0
	var s6b: Dictionary = m.take_shell_spec(v6)
	_check("v101.ai_infantry_heat", str(s6b.get("id", "")) == "3BK18M", str(s6b))
	sl6["counts"][2] = 0
	var s6c: Dictionary = m.take_shell_spec(v6)
	_check("v101.ai_infantry_ap", str(s6c.get("id", "")) == "3BM60", str(s6c))
	# M1A2 步兵目标：HE/HEAT/AP 用尽只剩 M1028 时才作为最后可用弹（不强迫优先使用）
	var v6d := _mk_veh(30, 24, 0, false)
	var sl6d: Dictionary = m.ensure_state(v6d)["slots"]["shell"]
	for i in range(3):
		sl6d["counts"][i] = 0
	sl6d["selected"] = 3
	v6d._target = FSold.new()
	var s6d: Dictionary = m.take_shell_spec(v6d)
	_check("v101.ai_m1028_not_forced", str(s6d.get("id", "")) == "M1028", str(s6d))
	var v6e := _mk_veh(30, 24, 0, false)
	v6e._target = FSold.new()
	var sl6e: Dictionary = m.ensure_state(v6e)["slots"]["shell"]
	var pick6e: String = m._auto_choice(v6e, sl6e)
	_check("v101.ai_m1028_skipped_when_heat", pick6e == "M830A1", pick6e)
	# 7) 空中目标：实际 attack_hull 为 HIND → 对空规则（HE 3OF26）
	var v7 := _mk_veh(29, 24, 0, false)
	v7.attack_hull = _mk_veh(6, 0, 0, false)
	var s7: Dictionary = m.take_shell_spec(v7)
	_check("v101.ai_air_actual_target_he", str(s7.get("id", "")) == "3OF26", str(s7))
	# 8) 只有 _mg_air 不为空、实际目标是重甲 → 不强行切对空弹（仍 APFSDS）
	var v8 := _mk_veh(29, 24, 0, false)
	v8._mg_air = _mk_veh(6, 0, 0, false)
	v8.attack_hull = _mk_veh(30, 0, 0, false)
	var s8: Dictionary = m.take_shell_spec(v8)
	_check("v101.ai_mg_air_not_forcing", str(s8.get("id", "")) == "3BM60", str(s8))
	# 9) 只有 _mg_air、无任何实际目标 → 保持当前弹种（不切 HE）
	var v9 := _mk_veh(29, 24, 0, false)
	v9._mg_air = _mk_veh(6, 0, 0, false)
	var s9: Dictionary = m.take_shell_spec(v9)
	_check("v101.ai_mg_air_only_keep_current", str(s9.get("id", "")) == "3BM60", str(s9))
	# 10) 空中目标无匹配弹种（M1A2 池无 HE/HEI/SAM/AA）→ 显式保持当前弹种、_auto_choice 不返回空串
	var v10 := _mk_veh(30, 24, 0, false)
	v10.attack_hull = _mk_veh(6, 0, 0, false)
	var sl10: Dictionary = m.ensure_state(v10)["slots"]["shell"]
	var want10: String = m._auto_choice(v10, sl10)
	_check("v101.ai_air_no_match_nonempty", want10 == "M829A2", want10)
	var s10: Dictionary = m.take_shell_spec(v10)
	_check("v101.ai_air_no_match_keep", str(s10.get("id", "")) == "M829A2", str(s10))
	# 11) 无目标：_auto_choice 显式返回当前可用弹种（非空）
	var v11 := _mk_veh(29, 24, 0, false)
	var sl11: Dictionary = m.ensure_state(v11)["slots"]["shell"]
	sl11["selected"] = 2
	var want11: String = m._auto_choice(v11, sl11)
	_check("v101.ai_no_target_nonempty", want11 == "3BK18M", want11)
	# 12) M2A3 TOW：AI 自动 → TOW2A（TOW2B 不在池）
	var br := _mk_veh(9, 0, 4, false)
	br.attack_hull = _mk_veh(29, 0, 0, false)
	var stw: Dictionary = m.take_tow_spec(br)
	_check("v101.ai_tow2a", str(stw.get("id", "")) == "TOW2A", str(stw))


func _test_v2101_manual_override(m) -> void:
	m.cfg_override["ammo_auto_player"] = true
	# 手动选 HE → 下一发必须 HE（覆盖自动），一发后恢复自动 3BM60
	var p := _mk_veh(29, 24, 0, true)
	p.attack_hull = _mk_veh(30, 0, 0, false)
	m.select_ammo(p, "shell", "3OF26")
	var s1: Dictionary = m.take_shell_spec(p)
	_check("v101.manual_override_next_shot", str(s1.get("id", "")) == "3OF26", str(s1))
	var s2: Dictionary = m.take_shell_spec(p)
	_check("v101.manual_override_one_shot_only", str(s2.get("id", "")) == "3BM60", str(s2))
	# Alt+V / 点击路径（request_select → select_index_local）同样生效
	var p2 := _mk_veh(29, 24, 0, true)
	p2.attack_hull = _mk_veh(30, 0, 0, false)
	m.request_select(p2, "shell", 2)   # 3BK18M
	var s3: Dictionary = m.take_shell_spec(p2)
	_check("v101.manual_override_request_select", str(s3.get("id", "")) == "3BK18M", str(s3))
	var s4: Dictionary = m.take_shell_spec(p2)
	_check("v101.manual_override_request_then_auto", str(s4.get("id", "")) == "3BM60", str(s4))
	# 重新选择同一弹种也标记手动覆盖
	var p3 := _mk_veh(29, 24, 0, true)
	p3.attack_hull = _mk_veh(30, 0, 0, false)
	m.select_ammo(p3, "shell", "3BM60")
	var sl3: Dictionary = m.ensure_state(p3)["slots"]["shell"]
	_check("v101.manual_override_same_idx_flag", bool(sl3.get("manual_override", false)), str(sl3.get("manual_override", null)))
	# ammo_auto_player=false：全程手动，多发射击保持手动选择，且不残留覆盖标记
	m.cfg_override["ammo_auto_player"] = false
	var p4 := _mk_veh(29, 24, 0, true)
	p4.attack_hull = _mk_veh(30, 0, 0, false)
	m.select_ammo(p4, "shell", "3BK18M")
	var s5: Dictionary = m.take_shell_spec(p4)
	var s6: Dictionary = m.take_shell_spec(p4)
	_check("v101.manual_sticky_when_auto_off", str(s5.get("id", "")) == "3BK18M" and str(s6.get("id", "")) == "3BK18M", "%s %s" % [str(s5.get("id", "")), str(s6.get("id", ""))])
	_check("v101.manual_flag_cleared_auto_off", not bool((m.ensure_state(p4)["slots"]["shell"] as Dictionary).get("manual_override", false)))
	m.cfg_override.erase("ammo_auto_player")


func _calib_gate():
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	for g in t.get_nodes_in_group("cr_crew_subsystem"):
		if g != null and is_instance_valid(g) and g.has_method("cr_shoot_geometry"):
			return g
	return null


func _calib_spec_for(m, aid: String, slot_name: String) -> Dictionary:
	# 用真实 _make_spec 换算路径构造单弹种槽位 spec（不依赖池中是否仍有该弹）
	var sl := {"ids": [aid], "counts": [1], "reload_s": [0.0], "reload_mode": ["manual"], "reload_source": [""]}
	return m._make_spec(sl, 0, slot_name, "calib")


func _calib_pen_for(m, aid: String, slot_name: String) -> Dictionary:
	var sp: Dictionary = _calib_spec_for(m, aid, slot_name)
	if slot_name == "tow":
		return {"pen": float(sp.get("rocket_armour", 0.0)), "game_pen": float(sp.get("game_pen", 0.0)), "proj_kind": str(sp.get("proj_kind", "HEAT")), "spec": sp}
	# 壳弹：实际判定用 Vehicle.SHELL_ARMOUR(150) * shell_armour_k
	return {"pen": 150.0 * float(sp.get("shell_armour_k", 0.0)), "game_pen": float(sp.get("game_pen", 0.0)), "proj_kind": str(sp.get("proj_kind", "AP")), "spec": sp}


func _calib_shot(gate, hull: FVeh, zone: String, pen: float, proj_kind: String) -> Dictionary:
	var box: Vector3 = Vehicle.HULL[hull.kind]
	var half: Vector3 = box * 0.5
	var surf: Vector3
	var n: Vector3
	if zone == "turret":
		surf = Vector3(0.0, box.y * 0.85, 0.0)
		n = Vector3(0, 1, 0)
	else:
		surf = Vector3(0.0, box.y * 0.3, -half.z)
		n = Vector3(0, 0, 1)
	# 0° 入射（incoming = -n），调用真实 cr_shoot_geometry；armor_k 来自装甲表（=1.0），不把 armor_scale 当装甲厚度
	return gate.call("cr_shoot_geometry", hull, surf, n, n, -n, pen, proj_kind)


func _test_v2101_calibration(mgr, m) -> void:
	var gate = _calib_gate()
	_check("v101.calib_gate", gate != null and absf(float(gate.get("armor_k")) - 1.0) < 1e-6, str(gate))
	if gate == null:
		return
	var ae: Dictionary = gate.get("armor_entries")
	_check("v101.calib_armor_refs",
		absf(float((ae["29"] as Dictionary).get("front", 0.0)) - 193.6) < 0.01
		and absf(float((ae["12"] as Dictionary).get("turret", 0.0)) - 198.0) < 0.01
		and absf(float((ae["29"] as Dictionary).get("turret", 0.0)) - 258.5) < 0.01,
		"T-90M front=%s T-90A turret=%s T-90M turret=%s" % [str(ae["29"].get("front")), str(ae["12"].get("turret")), str(ae["29"].get("turret"))])
	var t90m := _mk_veh(29, 0, 0, false)
	t90m._turret = "stub"
	var t90a := _mk_veh(12, 0, 0, false)
	t90a._turret = "stub"
	# 穿深门槛数值（经 _make_spec 真实换算）
	var p60: Dictionary = _calib_pen_for(m, "3BM60", "shell")
	var p42: Dictionary = _calib_pen_for(m, "3BM42", "shell")
	var p46: Dictionary = _calib_pen_for(m, "3BM46", "shell")
	var phe: Dictionary = _calib_pen_for(m, "3BK18M", "shell")
	var ptow2a: Dictionary = _calib_pen_for(m, "TOW2A", "tow")
	var p9m: Dictionary = _calib_pen_for(m, "9M117M1", "tow")
	_check("v101.calib_pen_values",
		absf(float(p60["pen"]) - 201.0) < 0.6 and absf(float(p42["pen"]) - 158.0) < 0.6 and absf(float(p46["pen"]) - 184.0) < 0.6
		and absf(float(phe["pen"]) - 191.0) < 0.6 and absf(float(ptow2a["pen"]) - 277.0) < 0.6 and absf(float(p9m["pen"]) - 260.0) < 0.6,
		"3BM60=%.2f 3BM42=%.2f 3BM46=%.2f 3BK18M=%.2f TOW2A=%.2f 9M117M1=%.2f" % [float(p60["pen"]), float(p42["pen"]), float(p46["pen"]), float(phe["pen"]), float(ptow2a["pen"]), float(p9m["pen"])])
	# T-90M 车体正面 193.6
	var r1: Dictionary = _calib_shot(gate, t90m, "front", float(p60["pen"]), str(p60["proj_kind"]))
	_check("v101.calib_t90m_front_3bm60_pen", bool(r1.get("penetrated", false)) and absf(float(r1.get("armor_mm", 0.0)) - 193.6) < 0.01 and int(r1.get("zone", -1)) == Vehicle.Zone.FRONT, "pen=%.2f armor=%s eff=%s zone=%s" % [float(p60["pen"]), str(r1.get("armor_mm")), str(r1.get("effective")), str(r1.get("zone"))])
	for pair in [["3bm42", p42], ["3bm46", p46], ["3bk18m", phe]]:
		var rr: Dictionary = _calib_shot(gate, t90m, "front", float(pair[1]["pen"]), str(pair[1]["proj_kind"]))
		_check("v101.calib_t90m_front_%s_no" % str(pair[0]), not bool(rr.get("penetrated", true)) and bool(rr.get("ricochet", false)) and absf(float(rr.get("armor_mm", 0.0)) - 193.6) < 0.01, "pen=%.2f eff=%s reason=%s" % [float(pair[1]["pen"]), str(rr.get("effective")), str(rr.get("reason"))])
	# T-90A 炮塔 198.0
	var r2: Dictionary = _calib_shot(gate, t90a, "turret", float(p60["pen"]), str(p60["proj_kind"]))
	_check("v101.calib_t90a_turret_3bm60_pen", bool(r2.get("penetrated", false)) and absf(float(r2.get("armor_mm", 0.0)) - 198.0) < 0.01 and int(r2.get("zone", -1)) == Vehicle.Zone.TURRET, "pen=%.2f armor=%s zone=%s" % [float(p60["pen"]), str(r2.get("armor_mm")), str(r2.get("zone"))])
	for pair in [["3bm42", p42], ["3bk18m", phe]]:
		var rr2: Dictionary = _calib_shot(gate, t90a, "turret", float(pair[1]["pen"]), str(pair[1]["proj_kind"]))
		_check("v101.calib_t90a_turret_%s_no" % str(pair[0]), not bool(rr2.get("penetrated", true)) and absf(float(rr2.get("armor_mm", 0.0)) - 198.0) < 0.01, "pen=%.2f eff=%s" % [float(pair[1]["pen"]), str(rr2.get("effective"))])
	# T-90M 炮塔 258.5：本轮允许 top APFSDS 不击穿（限制）；TOW-2A / 9M117M1 可击穿
	var r3: Dictionary = _calib_shot(gate, t90m, "turret", float(p60["pen"]), str(p60["proj_kind"]))
	_check("v101.calib_t90m_turret_3bm60_no", not bool(r3.get("penetrated", true)) and absf(float(r3.get("armor_mm", 0.0)) - 258.5) < 0.01 and int(r3.get("zone", -1)) == Vehicle.Zone.TURRET, "pen=%.2f armor=%s" % [float(p60["pen"]), str(r3.get("armor_mm"))])
	var r4: Dictionary = _calib_shot(gate, t90m, "turret", float(ptow2a["pen"]), str(ptow2a["proj_kind"]))
	_check("v101.calib_t90m_turret_tow2a_pen", bool(r4.get("penetrated", false)) and absf(float(r4.get("armor_mm", 0.0)) - 258.5) < 0.01, "pen=%.2f eff=%s" % [float(ptow2a["pen"]), str(r4.get("effective"))])
	var r5: Dictionary = _calib_shot(gate, t90m, "turret", float(p9m["pen"]), str(p9m["proj_kind"]))
	_check("v101.calib_t90m_turret_9m117m1_pen", bool(r5.get("penetrated", false)) and absf(float(r5.get("armor_mm", 0.0)) - 258.5) < 0.01, "pen=%.2f eff=%s" % [float(p9m["pen"]), str(r5.get("effective"))])
	# 池内真实取值一致性：T-90M 池 3BM60 / T-90A 池 3BM42 / T-90M 池 3BK18M / M2A3 池 TOW2A / BMP-3 池 9M117M1
	var v29 := _mk_veh(29, 24, 0, false)
	var sl29: Dictionary = m.ensure_state(v29)["slots"]["shell"]
	var sp_pool60: Dictionary = m._make_spec(sl29, (sl29["ids"] as Array).find("3BM60"), "shell", "calib")
	var v12 := _mk_veh(12, 24, 0, false)
	var sl12: Dictionary = m.ensure_state(v12)["slots"]["shell"]
	var sp_pool42: Dictionary = m._make_spec(sl12, (sl12["ids"] as Array).find("3BM42"), "shell", "calib")
	var v8 := _mk_veh(8, 0, 4, false)
	var sl8: Dictionary = m.ensure_state(v8)["slots"]["tow"]
	var sp_pool9m: Dictionary = m._make_spec(sl8, 0, "tow", "calib")
	var v9 := _mk_veh(9, 0, 4, false)
	var sl9: Dictionary = m.ensure_state(v9)["slots"]["tow"]
	var sp_pooltow: Dictionary = m._make_spec(sl9, 0, "tow", "calib")
	_check("v101.calib_pool_specs_match",
		absf(150.0 * float(sp_pool60.get("shell_armour_k", 0.0)) - 200.97) < 0.01
		and absf(150.0 * float(sp_pool42.get("shell_armour_k", 0.0)) - 158.351) < 0.01
		and absf(float(sp_pool9m.get("rocket_armour", 0.0)) - 259.875) < 0.01
		and absf(float(sp_pooltow.get("rocket_armour", 0.0)) - 277.2) < 0.01,
		"pool60=%.3f pool42=%.3f pool9m=%.3f pooltow=%.3f" % [150.0 * float(sp_pool60.get("shell_armour_k", 0.0)), 150.0 * float(sp_pool42.get("shell_armour_k", 0.0)), float(sp_pool9m.get("rocket_armour", 0.0)), float(sp_pooltow.get("rocket_armour", 0.0))])
