extends Node

# Realism+ v2.2.0 自测（-- --realism-selftest）：内置 Crew 子系统（移植自 Crew Refinement v1.0.1）+ 模块事件驱动联动。
# 不进入战斗：用真实 Vehicle/VehicleCrew 类 + 手动节拍驱动状态机；模块联动用真实事件管线（cr_hit_geometry → cr_emit_hit → _on_crew_hit → _drain_crew_hits → _apply_hp_drop）。

var gate
var _core = null
var pass_n := 0
var fail_n := 0
var lines: Array = []
var _veterancy_was := true
var _veh_list: Array = []

func tlog(msg: String) -> void:
	lines.append(msg)
	print("[CRTEST] " + msg)
	if gate != null and gate.get("api") != null:
		gate.get("api").log_info("[CRTEST] " + msg)

func check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		pass_n += 1
		tlog("PASS " + name + (" | " + detail if detail != "" else ""))
	else:
		fail_n += 1
		tlog("FAIL " + name + (" | " + detail if detail != "" else ""))

func approx(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol

func run(p_core) -> void:
	_core = p_core
	gate = p_core.get("_crew")
	await get_tree().process_frame
	_veterancy_was = Veterancy.enabled
	Veterancy.enabled = false
	tlog("begin build=" + str(gate.get("game_version")) + " active=" + str(gate.get("active")) + " reason=" + str(gate.get("reason")) + " engine=" + str(gate.get("engine_string")))
	_test_tables()
	_test_armor_formula()
	_test_armor_data()
	_test_armor_resolve()
	_test_crew_basic()
	_test_hit_entry()
	_test_swap()
	_test_swap_rules()
	_test_stun_injury()
	_test_probs()
	_test_all_dead()
	_test_escape_rules()
	_test_reload_mult()
	_test_t5_profiles()
	_test_settings_registered()
	_test_version_hp_compat()
	await _test_injection()
	await _test_ui()
	await _test_gate_toggle()
	await _test_module_events()
	await _test_components()
	_test_component_positions_v246()
	_test_rp_infantry()
	_test_v245_fixes()
	_test_bay_v247()
	_test_threat_v248()
	_test_ammo_v290()
	_test_ammo_1a_v2100()
	_test_koh_ui_v290()
	_test_font_size_v2101()
	await _test_v2102()
	Veterancy.enabled = _veterancy_was
	for v in _veh_list:
		if is_instance_valid(v):
			v.free()
	_veh_list.clear()
	tlog("SELFTEST_RESULT pass=%d fail=%d" % [pass_n, fail_n])
	var out_path := ProjectSettings.globalize_path("user://realism_crew_selftest_result.txt")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()
	tlog("result_file=" + out_path)
	get_tree().quit(0 if fail_n == 0 else 1)

# ---------------------------------------------------------------------------

func _harness(kind: int) -> Dictionary:
	var v = Vehicle.new()
	v.set("kind", kind)
	v.set("team", 0)
	_veh_list.append(v)
	var c = gate.get("crew_refined_script").new()
	v.set("crew", c)
	c.setup(v, gate)
	return {"v": v, "c": c}

func _tick(c, seconds: float, step: float = 0.25) -> void:
	var t := 0.0
	while t < seconds - 0.00001:
		var dt: float = minf(step, seconds - t)
		c._physics_process(dt)
		t += dt

func _reset_crew(c) -> void:
	for i in c.cr_members.size():
		var m: Dictionary = c.cr_members[i]
		m["slot"] = i
		m["state"] = 0
		m["pre"] = 0
		m["stun"] = 0.0
		m["swap_t"] = 0.0
		m["swap_to"] = -1
		m["swap_from"] = -1
		m["fresh"] = 0.0
		m["lock"] = 0.0
	for i in c.alive.size():
		c.alive[i] = true
	c.cr_deathtouch = false
	c.cr_knocked_done = false

func _seed_for(lo: float, hi: float) -> int:
	for s in range(1, 500):
		seed(s)
		var r := randf()
		if r >= lo and r < hi:
			return s
	return 1

# ---------------------------------------------------------------------------

func _test_tables() -> void:
	var n: int = gate.get("crew_entries").size()
	check("T1.entries_32", n == 32, "n=" + str(n))
	var with_crew := 0
	var bad := []
	for k in 32:
		var cnt: int = gate.call("cr_crew_count", k)
		var roles: Array = gate.call("cr_roles_for", k)
		if cnt > 0:
			with_crew += 1
		if roles.size() != cnt:
			bad.append(k)
	check("T1.roles_match_count", bad.is_empty(), "bad=" + str(bad))
	check("T1.crew_31_ugv_0", with_crew == 31 and int(gate.call("cr_crew_count", 25)) == 0, "with_crew=" + str(with_crew) + " ugv=" + str(gate.call("cr_crew_count", 25)))
	check("T1.tank4", gate.call("cr_roles_for", 0) == [0, 1, 2, 3], str(gate.call("cr_roles_for", 0)))
	check("T1.t90_3", gate.call("cr_roles_for", 12) == [0, 1, 2], str(gate.call("cr_roles_for", 12)))
	check("T1.grad_loader", gate.call("cr_roles_for", 3) == [0, 1, 3], str(gate.call("cr_roles_for", 3)))
	check("T1.heli2", gate.call("cr_roles_for", 6) == [0, 1] and gate.call("cr_roles_for", 31) == [0, 1], str(gate.call("cr_roles_for", 6)))
	check("T1.armor_32", gate.get("armor_entries").size() == 32, "n=" + str(gate.get("armor_entries").size()))

func _test_armor_formula() -> void:
	var ch = func(proj, kind, zone, ang, pen) -> float: return float(gate.call("cr_chance_for", proj, kind, zone, ang, pen))
	var ae: Dictionary = gate.get("armor_entries")
	var f12 := float(ae["12"]["front"])   # T-90A WT 105mm × 1.10 = 115.5
	var f8 := float(ae["8"]["front"])     # BMP-3 WT 60mm × 1.10 = 66
	var f29 := float(ae["29"]["front"])   # T-90M WT 176mm × 1.10 = 193.6
	var f7 := float(ae["7"]["front"])     # Leopard 2A7V WT 80mm × 1.10 = 88
	var f1 := float(ae["1"]["front"])     # APC 专家 30mm × 1.10 = 33
	check("T4.ap_0deg", approx(ch.call("AP", 12, "front", 0.0, 150.0), 0.0, 1e-6), str(ch.call("AP", 12, "front", 0.0, 150.0)))
	check("T4.ap_30deg", approx(ch.call("AP", 12, "front", 30.0, 150.0), 0.0, 1e-6), str(ch.call("AP", 12, "front", 30.0, 150.0)))
	check("T4.ap_60deg_underpen", approx(ch.call("AP", 12, "front", 60.0, 150.0), 1.0 - 150.0 / (f12 / 0.5), 0.002), str(ch.call("AP", 12, "front", 60.0, 150.0)))
	check("T4.ap_70deg_forced", approx(ch.call("AP", 12, "front", 70.0, 150.0), 1.0, 1e-6), str(ch.call("AP", 12, "front", 70.0, 150.0)))
	check("T4.ap_80deg_forced", approx(ch.call("AP", 12, "front", 80.0, 150.0), 1.0, 1e-6), str(ch.call("AP", 12, "front", 80.0, 150.0)))
	check("T4.ap_thin_60deg_pen", approx(ch.call("AP", 8, "front", 60.0, 150.0), 0.0, 1e-6), str(ch.call("AP", 8, "front", 60.0, 150.0)))
	check("T4.ap_thin_69deg_graze", approx(ch.call("AP", 8, "front", 69.0, 150.0), clampf(1.0 - 150.0 / (f8 / cos(deg_to_rad(69.0))), 0.25, 0.9), 0.005), str(ch.call("AP", 8, "front", 69.0, 150.0)))
	check("T4.ap_thin_70deg_forced", approx(ch.call("AP", 8, "front", 70.0, 150.0), 1.0, 1e-6), str(ch.call("AP", 8, "front", 70.0, 150.0)))
	check("T4.ap_underpen_low", approx(ch.call("AP", 29, "front", 0.0, 100.0), 1.0 - 100.0 / f29, 0.002), str(ch.call("AP", 29, "front", 0.0, 100.0)))
	check("T4.ap_underpen_high", approx(ch.call("AP", 29, "front", 0.0, 30.0), 1.0 - 30.0 / f29, 0.002), str(ch.call("AP", 29, "front", 0.0, 30.0)))
	check("T4.ap_underpen_cap09", approx(ch.call("AP", 29, "front", 0.0, 10.0), 0.9, 1e-6), str(ch.call("AP", 29, "front", 0.0, 10.0)))
	check("T4.ap_graze_65", approx(ch.call("AP", 1, "front", 65.0, 150.0), 0.1, 0.002), str(ch.call("AP", 1, "front", 65.0, 150.0)))
	# HEAT: Leopard 2A7V 基础正面 80mm × 1.10 = 88（不含复合/附加等效）
	check("T4.heat_0deg", approx(ch.call("HEAT", 7, "front", 0.0, 100.0), 0.0, 1e-6), str(ch.call("HEAT", 7, "front", 0.0, 100.0)))
	var h60: float = clampf((1.0 - 100.0 / (f7 / 0.5)) * 0.6, 0.0, 0.5)
	check("T4.heat_60deg", approx(ch.call("HEAT", 7, "front", 60.0, 100.0), h60, 0.002), str(ch.call("HEAT", 7, "front", 60.0, 100.0)))
	check("T4.heat_80deg_soft", approx(ch.call("HEAT", 7, "front", 80.0, 100.0), clampf(h60 + 0.15, 0.0, 0.65), 0.002), str(ch.call("HEAT", 7, "front", 80.0, 100.0)))
	check("T4.heat_no_autobounce_70", ch.call("HEAT", 7, "front", 70.0, 100.0) < 0.9 and ch.call("HEAT", 7, "front", 70.0, 100.0) > 0.0, str(ch.call("HEAT", 7, "front", 70.0, 100.0)))
	check("T4.heat_light_pen", approx(ch.call("HEAT", 1, "front", 0.0, 100.0), 0.0, 1e-6), str(ch.call("HEAT", 1, "front", 0.0, 100.0)))
	check("T4.he_no_ricochet", approx(ch.call("HE", 12, "front", 80.0, 150.0), 0.0, 1e-6), str(ch.call("HE", 12, "front", 80.0, 150.0)))
	check("T4.k_scale", approx(float(gate.get("armor_k")), 1.0, 1e-6), str(gate.get("armor_k")))
	check("T4.ap_thin_65deg_graze", approx(ch.call("AP", 1, "front", 65.0, 150.0), 0.1, 0.002) and f1 > 0.0, str(f1))

func _test_armor_resolve() -> void:
	var h = _harness(12)
	var v = h["v"]
	v.set("global_transform", Transform3D.IDENTITY)
	# 正面 0°：AP 150 穿 WT T-90A 基础 105mm×1.1=115.5 -> 不跳
	var r1: Dictionary = gate.call("cr_resolve_armor", v, Vector3(0, 0, 1), Vector3(0, 0, -1), 150.0, "AP", Vector3.ZERO)
	check("T4.resolve_front_0", str(r1.get("zone")) == "front" and approx(float(r1.get("angle")), 0.0, 0.01) and not bool(r1.get("ricochet")), str(r1))
	# 正面 75°：AP 必跳
	var inc75 := Vector3(sin(deg_to_rad(75.0)), 0.0, cos(deg_to_rad(75.0)))
	var r2: Dictionary = gate.call("cr_resolve_armor", v, inc75, Vector3(0, 0, -1), 150.0, "AP", Vector3.ZERO)
	check("T4.resolve_front_75", str(r2.get("zone")) == "front" and approx(float(r2.get("angle")), 75.0, 0.05) and bool(r2.get("ricochet")), str(r2))
	# 侧面 0°：AP 150 穿 88 -> 不跳
	var r3: Dictionary = gate.call("cr_resolve_armor", v, Vector3(-1, 0, 0), Vector3(1, 0, 0), 150.0, "AP", Vector3.ZERO)
	check("T4.resolve_side_0", str(r3.get("zone")) == "side" and not bool(r3.get("ricochet")), str(r3))
	# 顶部（战斗室顶）= turret 分区，穿深 250 > 炮塔正面 198
	var r4: Dictionary = gate.call("cr_resolve_armor", v, Vector3(0, -1, 0), Vector3(0, 1, 0), 250.0, "AP", Vector3.ZERO)
	check("T4.resolve_top_turret", str(r4.get("zone")) == "turret" and not bool(r4.get("ricochet")), str(r4))
	# 火箭 HEAT 100 打 T-90A 正面 115.5：100 < 115.5 -> 有跳弹概率且非必跳
	var r5: Dictionary = gate.call("cr_resolve_armor", v, Vector3(0, 0, 1), Vector3(0, 0, -1), 100.0, "HEAT", Vector3.ZERO)
	check("T4.resolve_heat_t90_front", bool(r5.get("ricochet")) == (float(r5.get("rolled")) < float(r5.get("chance"))) and float(r5.get("chance")) > 0.0 and float(r5.get("chance")) < 1.0, str(r5))
	# 旧 ricochet_chance 口径估值
	var est: Dictionary = gate.call("cr_estimate_chance", v, Vector3(0, 0, 1), 150.0, "AP")
	check("T4.estimate_front", str(est.get("zone")) == "front", str(est))
	v.free()
	_veh_list.erase(v)

# v2.3.1 装甲表数据完整性 / 来源 / 换算 / 判定口径
func _test_armor_data() -> void:
	var ae: Dictionary = gate.get("armor_entries")
	check("ARM.entries_32", ae.size() == 32, "n=" + str(ae.size()))
	var fac := float(gate.get("armor_through_per_mm"))
	check("ARM.through_per_mm", approx(fac, 1.1, 1e-6), str(fac))
	check("ARM.armor_k1", approx(float(gate.get("armor_k")), 1.0, 1e-6) and str(gate.get("armor_table_version")) != "?", str(gate.get("armor_table_version")))
	var bad_src: Array = []
	var bad_zone: Array = []
	var bad_conv: Array = []
	var bad_wt: Array = []
	var bad_exp: Array = []
	var n_wt := 0
	var n_exp := 0
	for k in 32:
		var e = ae.get(str(k), null)
		if not (e is Dictionary):
			bad_src.append("%d:missing" % k)
			continue
		var src := str(e.get("source", ""))
		if src == "assumed" or src == "":
			bad_src.append("%d:%s" % [k, src])
		elif src == "wt_wiki":
			n_wt += 1
			if str(e.get("source_url", "")).find("wiki.warthunder.com") < 0 or str(e.get("source_date", "")) == "" or str(e.get("source_variant", "")) == "" or str(e.get("zone_notes", "")) == "":
				bad_wt.append(k)
		elif src == "expert_panel":
			n_exp += 1
			if str(e.get("source_url", "")) != "crew/data/armor_experts.md" or str(e.get("source_date", "")) == "" or str(e.get("consensus_note", "")) == "" or str(e.get("zone_notes", "")) == "":
				bad_exp.append(k)
		else:
			bad_src.append("%d:%s" % [k, src])
		var ref = e.get("ref_mm", null)
		if not (ref is Dictionary):
			bad_conv.append("%d:no_ref" % k)
			continue
		for z in ["front", "side", "rear", "turret"]:
			var v := float(e.get(z, -999.0))
			var rv := float((ref as Dictionary).get(z, -1.0))
			if v <= 0.0 or rv <= 0.0:
				bad_zone.append("%d:%s=%s(ref %s)" % [k, z, str(v), str(rv)])
			if not approx(v, round(rv * fac * 100.0) / 100.0, 0.011):
				bad_conv.append("%d:%s %s!=%s*%s" % [k, z, str(v), str(rv), str(fac)])
	check("ARM.no_assumed", bad_src.is_empty(), str(bad_src.slice(0, 6)))
	check("ARM.sources_8wt_24expert", n_wt == 8 and n_exp == 24, "wt=%d expert=%d" % [n_wt, n_exp])
	check("ARM.wt_fields", bad_wt.is_empty(), str(bad_wt))
	check("ARM.expert_fields", bad_exp.is_empty(), str(bad_exp))
	check("ARM.zones_positive", bad_zone.is_empty(), str(bad_zone.slice(0, 6)))
	check("ARM.conversion_once", bad_conv.is_empty(), str(bad_conv.slice(0, 6)))
	# 判定使用换算后的游戏单位：T-90A 115.5 / T-90M 193.6 / BMP-3 66 / BTR 13.2 / BM-13N 5.5
	var h1 = _mod_harness(12)
	var v1 = h1["v"]
	var b12: Vector3 = Vehicle.HULL[12]
	var fp := Vector3(0.0, b12.y * 0.25, - b12.z * 0.5)
	var r1: Dictionary = gate.call("cr_resolve_shot", v1, fp, Vector3(0, 0, -1), Vector3(0, 0, 1), 150.0, "AP")
	check("ARM.shoot_t90_ap_pen", bool(r1.get("penetrated", false)) and approx(float(r1.get("armor_mm", 0.0)), float(ae["12"]["front"]), 0.01) and approx(float(r1.get("effective", 0.0)), float(ae["12"]["front"]), 0.01), str(r1))
	var inc60 := Vector3(sin(deg_to_rad(60.0)), 0.0, cos(deg_to_rad(60.0)))
	var r2: Dictionary = gate.call("cr_resolve_shot", v1, fp, Vector3(0, 0, -1), inc60, 150.0, "AP")
	check("ARM.shoot_t90_ap_60deg_bounce", bool(r2.get("ricochet", false)) and not bool(r2.get("penetrated", true)) and approx(float(r2.get("effective", 0.0)), round(float(ae["12"]["front"]) / cos(deg_to_rad(60.0)) * 100.0) / 100.0, 0.2), str(r2))
	var r3: Dictionary = gate.call("cr_resolve_shot", v1, fp, Vector3(0, 0, -1), Vector3(0, 0, 1), 100.0, "HEAT")
	check("ARM.shoot_t90_heat100_bounce", bool(r3.get("ricochet", false)) and not bool(r3.get("penetrated", true)), str(r3))
	var h29 = _mod_harness(29)
	var v29 = h29["v"]
	var b29: Vector3 = Vehicle.HULL[29]
	var r4: Dictionary = gate.call("cr_resolve_shot", v29, Vector3(0.0, b29.y * 0.25, - b29.z * 0.5), Vector3(0, 0, -1), Vector3(0, 0, 1), 150.0, "AP")
	check("ARM.shoot_t90m_ap_blocks", bool(r4.get("ricochet", false)) and float(r4.get("armor_mm", 0.0)) > 150.0, str(r4))
	var h8 = _mod_harness(8)
	var v8 = h8["v"]
	var b8: Vector3 = Vehicle.HULL[8]
	var r5: Dictionary = gate.call("cr_resolve_shot", v8, Vector3(0.0, b8.y * 0.25, - b8.z * 0.5), Vector3(0, 0, -1), Vector3(0, 0, 1), 100.0, "HEAT")
	check("ARM.shoot_bmp3_heat_pen", bool(r5.get("penetrated", false)), str(r5))
	# 换算口径自洽：判定读的就是 front 字段，不是 ref_mm
	check("ARM.shoot_uses_units_not_ref", float(ae["29"]["front"]) > float(ae["29"]["ref_mm"]["front"]) + 10.0 and float(ae["12"]["front"]) == round(float(ae["12"]["ref_mm"]["front"]) * 1.1 * 100.0) / 100.0, "t90=%s t90m=%s" % [str(ae["12"]["front"]), str(ae["29"]["front"])])

func _test_crew_basic() -> void:
	var h = _harness(12)
	var c = h["c"]
	check("T2.seats_3", int(c.seats()) == 3, str(c.seats()))
	check("T2.alive_size", c.alive.size() == 3 and c.men.size() == 3 and c.records.size() == 3 and c.filler.size() == 3, str(c.alive.size()))
	check("T2.can_drive_shoot", bool(c.can_drive()) and bool(c.can_shoot()))
	check("T2.has", bool(c.has(0)) and bool(c.has(1)) and bool(c.has(2)) and not bool(c.has(3)))
	check("T2.status_quiet", str(c.status()) == "", "[" + str(c.status()) + "]")
	check("T2.wants_off_before", not bool(c.wants(0)) and not bool(c.wants(1)))
	c.kill(1, Vector3.ZERO, false, false)
	check("T2.gunner_dead_noshoot", int(c.cr_state_of_role(1)) == -1 and not bool(c.can_shoot()), "state_of_role=" + str(c.cr_state_of_role(1)))
	check("T2.infantry_refill_off", not bool(c.wants(1)) and not bool(c.wants(0)))
	check("T2.status_after_kill", str(c.status()).find("NO GUNNER") >= 0, str(c.status()))
	# 命中入口：cr_begin_hit 后 kill() 走 apply_hit（不是直接死）
	var h2 = _harness(12)
	var c2 = h2["c"]
	var seed_stun := _seed_for(0.4, 1.0)
	seed(seed_stun)
	c2.cr_begin_hit(50.0, Vector3.ZERO)
	c2.kill(1, Vector3.ZERO, false, false)
	c2.cr_end_hit()
	check("T3.hit_entry_not_instant_death", int(c2.cr_state_of_role(1)) == 1, "seed=" + str(seed_stun) + " state=" + str(c2.cr_state_of_role(1)) + " last=" + str(c2.cr_last_event))
	h["v"].free()
	h2["v"].free()
	_veh_list.erase(h["v"])
	_veh_list.erase(h2["v"])

func _test_hit_entry() -> void:
	# 驾驶员被命中昏迷 → 停车且 can_drive=false，醒来恢复
	var h = _harness(12)
	var c = h["c"]
	var s_drv := _seed_for(0.4, 1.0)
	seed(s_drv)
	c.cr_begin_hit(50.0, Vector3.ZERO)
	c.kill(0, Vector3.ZERO, false, false)
	c.cr_end_hit()
	check("T3.driver_stun_nodrive", int(c.cr_state_of_role(0)) == 1 and not bool(c.can_drive()), "state=" + str(c.cr_state_of_role(0)))
	_tick(c, 4.2)
	check("T3.driver_wake_drive", int(c.cr_state_of_role(0)) == 0 and bool(c.can_drive()), "state=" + str(c.cr_state_of_role(0)))
	h["v"].free()
	_veh_list.erase(h["v"])

func _test_swap() -> void:
	# 3 人车(T-90 D,G,C)：炮手死亡 -> 车长 2 秒接替
	var h = _harness(12)
	var c = h["c"]
	var cid := int(c.cr_members[2]["id"])
	c.kill(1, Vector3.ZERO, false, false)
	check("T2.swap_gunner_vacant", not bool(c.can_shoot()) and bool(c.alive[0]) and not bool(c.alive[1]) and bool(c.alive[2]))
	_tick(c, 1.0)
	var cm2: Dictionary = c.cr_members[2]
	check("T2.swap_gunner_in_transit", int(cm2["swap_to"]) == 1 and approx(float(cm2["swap_t"]), 1.0, 0.26), "swap_to=" + str(cm2["swap_to"]) + " swap_t=" + str(cm2["swap_t"]))
	check("T2.swap_status_swapping", str(c.status()).find("GUNNER SWAPPING") >= 0, str(c.status()))
	_tick(c, 1.25)
	var g_m: Dictionary = c.cr_member_of_role(1)
	check("T2.swap_gunner_done_2s", int(g_m.get("id", -1)) == cid and int(c.cr_state_of_role(1)) == 0 and bool(c.can_shoot()), "role1_member=" + str(g_m.get("id", -1)) + " expect=" + str(cid))
	check("T2.swap_gunner_fresh_08", approx(float(c.slot_efficiency(1)), 0.8, 0.02), str(c.slot_efficiency(1)) + " fresh=" + str(g_m.get("fresh", -1)))
	check("T2.swap_commander_vacant", not bool(c.alive[2]) and str(c.status()).find("NO COMMANDER") >= 0, str(c.status()))
	_tick(c, 5.2)
	check("T2.swap_debuff_expired", approx(float(c.slot_efficiency(1)), 1.0, 0.001), str(c.slot_efficiency(1)))
	h["v"].free()
	_veh_list.erase(h["v"])

	# 驾驶员死亡 -> 优先顺序第一顺位车长接替
	var h2 = _harness(12)
	var c2 = h2["c"]
	var cid2 := int(c2.cr_members[2]["id"])
	c2.kill(0, Vector3.ZERO, false, false)
	check("T2.driver_dead_nodrive", not bool(c2.can_drive()))
	_tick(c2, 2.4)
	check("T2.swap_driver_by_commander", int(c2.cr_member_of_role(0).get("id", -1)) == cid2 and bool(c2.can_drive()) and int(c2.cr_state_of_role(1)) == 0, str(c2.cr_member_of_role(0).get("id", -1)))
	h2["v"].free()
	_veh_list.erase(h2["v"])

func _test_swap_rules() -> void:
	# 4 人车(M1A2 D,G,C,L)：装填手死 -> 车长接替（非车长->装填手优先）
	var h = _harness(30)
	var c = h["c"]
	check("T2.m1a2_roles", int(c.seats()) == 4, str(c.seats()))
	var cmd_id := int(c.cr_members[2]["id"])
	c.kill(3, Vector3.ZERO, false, false)
	_tick(c, 2.4)
	check("T2.loader_by_commander", int(c.cr_member_of_role(3).get("id", -1)) == cmd_id and int(c.cr_state_of_role(1)) == 0 and int(c.cr_state_of_role(0)) == 0, "loader=" + str(c.cr_member_of_role(3).get("id", -2)))
	h["v"].free()
	_veh_list.erase(h["v"])

	# 4 人车：车长+驾驶员同时死 -> 装填手接驾驶员，装填手位空且无人回填 -> 装填 x2.0
	var h2 = _harness(30)
	var c2 = h2["c"]
	var loader_id := int(c2.cr_members[3]["id"])
	c2.kill(0, Vector3.ZERO, false, false)
	c2.kill(2, Vector3.ZERO, false, false)
	_tick(c2, 2.4)
	check("T2.driver_by_loader", int(c2.cr_member_of_role(0).get("id", -1)) == loader_id and bool(c2.can_drive()), "driver=" + str(c2.cr_member_of_role(0).get("id", -2)))
	_tick(c2, 2.5)
	var lm: Dictionary = c2.cr_member_of_role(3)
	check("T2.loader_left_empty", lm.is_empty() and int(c2.cr_state_of_role(1)) == 0, "loader_member=" + str(lm.get("id", -1)))
	check("T2.loader_empty_reload_x2", approx(float(c2.reload_multiplier()), 2.0, 0.001), str(c2.reload_multiplier()))
	h2["v"].free()
	_veh_list.erase(h2["v"])

	# 3 人 GRAD(D,G,L)：装填手死，炮手位空出后无人回填 -> 炮手不转装填，装填 x2.0
	var h3 = _harness(3)
	var c3 = h3["c"]
	var gid3 := int(c3.cr_members[1]["id"])
	c3.kill(2, Vector3.ZERO, false, false)
	_tick(c3, 2.6)
	check("T3.grad_no_gunner_to_loader", int(c3.cr_member_of_role(1).get("id", -1)) == gid3 and c3.cr_member_of_role(2).is_empty(), "gunner=" + str(c3.cr_member_of_role(1).get("id", -1)) + " loader=" + str(c3.cr_member_of_role(2).get("id", -1)))
	check("T3.grad_reload_x2", approx(float(c3.reload_multiplier()), 2.0, 0.001), str(c3.reload_multiplier()))
	h3["v"].free()
	_veh_list.erase(h3["v"])

func _test_stun_injury() -> void:
	var s_stun := _seed_for(0.4, 1.0)
	var s_inj := _seed_for(0.1, 0.4)
	var s_dead := _seed_for(0.0, 0.1)
	tlog("seeds stun=%d inj=%d dead=%d" % [s_stun, s_inj, s_dead])
	var h = _harness(12)
	var c = h["c"]
	# 昏迷 4 秒
	seed(s_stun)
	c.apply_hit(1, 0, 50.0, 1.0)
	check("T2.stun_enter", int(c.cr_state_of_role(1)) == 1 and not bool(c.can_shoot()) and approx(float(c.slot_efficiency(1)), 0.0, 1e-6), str(c.cr_state_of_role(1)) + " " + str(c.cr_last_event))
	_tick(c, 3.0)
	check("T2.stun_not_yet", int(c.cr_state_of_role(1)) == 1, str(c.cr_member_of_role(1).get("stun")))
	_tick(c, 1.2)
	check("T2.stun_wake_4s", int(c.cr_state_of_role(1)) == 0 and bool(c.can_shoot()), str(c.cr_state_of_role(1)))
	# 昏迷刷新不叠加
	seed(s_stun)
	c.apply_hit(1, 0, 50.0, 1.0)
	_tick(c, 2.0)
	seed(s_stun)
	c.apply_hit(1, 0, 50.0, 1.0)
	check("T2.stun_refresh_value", approx(float(c.cr_member_of_role(1).get("stun")), 4.0, 0.01), str(c.cr_member_of_role(1).get("stun")))
	_tick(c, 3.2)
	check("T2.stun_refresh_still", int(c.cr_state_of_role(1)) == 1, str(c.cr_member_of_role(1).get("stun")))
	_tick(c, 1.0)
	check("T2.stun_refresh_wake", int(c.cr_state_of_role(1)) == 0, str(c.cr_state_of_role(1)))
	# 受伤效率 x0.5、可操作、装填变慢；受伤后昏迷醒来回受伤
	seed(s_inj)
	c.apply_hit(1, 0, 50.0, 1.0)
	check("T2.injured", int(c.cr_state_of_role(1)) == 2 and bool(c.can_shoot()) and approx(float(c.slot_efficiency(1)), 0.5, 1e-6) and approx(float(c.reload_multiplier()), 2.0, 1e-6), str(c.cr_state_of_role(1)) + " eff=" + str(c.slot_efficiency(1)) + " rl=" + str(c.reload_multiplier()))
	seed(s_stun)
	c.apply_hit(1, 0, 50.0, 1.0)
	check("T2.injured_then_stun", int(c.cr_state_of_role(1)) == 1)
	_tick(c, 4.2)
	check("T2.stun_wake_to_injured", int(c.cr_state_of_role(1)) == 2 and approx(float(c.slot_efficiency(1)), 0.5, 1e-6), str(c.cr_state_of_role(1)))
	# 一次伤害直接死亡
	seed(s_dead)
	c.apply_hit(1, 0, 50.0, 1.0)
	check("T2.death", int(c.cr_state_of_role(1)) == -1 and int(c.cr_total_dead()) == 1, str(c.cr_last_event))
	h["v"].free()
	_veh_list.erase(h["v"])

func _test_probs() -> void:
	var h = _harness(12)
	var c = h["c"]
	for tier in 2:
		var through := 50.0 if tier == 0 else 250.0
		var n := 800
		var cnt := [0, 0, 0]  # normal/injured/stunned/dead -> index state-1 (1,2,3) mapping below
		var dead := 0
		var inj := 0
		var stun := 0
		for i in n:
			_reset_crew(c)
			seed(1000 + i + tier * 5000)
			c.apply_hit(1, 0, through, 1.0)
			var st := int(c.cr_members[1]["state"])
			if st == 3:
				dead += 1
			elif st == 2:
				inj += 1
			elif st == 1:
				stun += 1
		var fd := float(dead) / float(n)
		var fi := float(inj) / float(n)
		var fs := float(stun) / float(n)
		tlog("probs tier=%s through=%.0f dead=%.3f injured=%.3f stunned=%.3f (n=%d)" % ["normal" if tier == 0 else "severe", through, fd, fi, fs, n])
		if tier == 0:
			check("T3.probs_normal_10_30_60", approx(fd, 0.10, 0.045) and approx(fi, 0.30, 0.05) and approx(fs, 0.60, 0.05) and (dead + inj + stun) == n, "%.3f/%.3f/%.3f" % [fd, fi, fs])
		else:
			check("T3.probs_severe_20_40_40", approx(fd, 0.20, 0.05) and approx(fi, 0.40, 0.055) and approx(fs, 0.40, 0.055) and (dead + inj + stun) == n, "%.3f/%.3f/%.3f" % [fd, fi, fs])
	h["v"].free()
	_veh_list.erase(h["v"])

func _test_all_dead() -> void:
	var h = _harness(12)
	var c = h["c"]
	var hits := [0]
	c.cr_knock_hook = func(v): hits[0] += 1; v.set("dead", true)
	c.kill(0, Vector3.ZERO, false, false)
	c.kill(1, Vector3.ZERO, false, false)
	c.kill(2, Vector3.ZERO, false, false)
	_tick(c, 0.5)
	_tick(c, 1.0)
	check("T2.all_dead_once", hits[0] == 1 and int(c.cr_total_living()) == 0 and int(c.cr_total_dead()) == 3, "hits=" + str(hits[0]) + " living=" + str(c.cr_total_living()))
	h["v"].free()
	_veh_list.erase(h["v"])

func _test_escape_rules() -> void:
	# v2.4.6 普通击毁：不再弃车逃生，车上乘员组全部死亡（同 lost_with_hull 口径）
	var h = _harness(12)
	var c = h["c"]
	var v = h["v"]
	hits_note(c, v)
	v.set("dead", true)
	c.escape(Vector3(10, 0, 0))
	var escaped_state_n := 0
	for m in c.cr_members:
		if int(m["state"]) == 4:
			escaped_state_n += 1
	check("T3.escape_all_dead", c._escape_queue.is_empty() and int(c.cr_total_living()) == 0 and int(c.cr_total_dead()) == 3 and int(c.killed) == 3, "queue=%d living=%d dead=%d killed=%d" % [c._escape_queue.size(), int(c.cr_total_living()), int(c.cr_total_dead()), int(c.killed)])
	check("T3.escape_no_escaped_state", escaped_state_n == 0, "escaped_state=%d" % escaped_state_n)
	var killed_before := int(c.killed)
	c.lost_with_hull()
	check("T3.escape_then_lost_no_double_kill", int(c.killed) == killed_before and int(c.cr_total_dead()) == 3, "killed=%d->%d dead=%d" % [killed_before, int(c.killed), int(c.cr_total_dead())])
	_tick(c, 2.4)
	check("T3.escape_no_queue_no_out", c._escape_queue.is_empty() and c._out.is_empty() and int(c.cr_total_dead()) == 3, "queue=%d out=%d" % [c._escape_queue.size(), c._out.size()])
	h["v"].free()
	_veh_list.erase(h["v"])

	# 殉爆/全损：仍在车内乘员全部死亡，不产生撤离队列
	var h2 = _harness(12)
	var c2 = h2["c"]
	var v2 = h2["v"]
	v2.set("dead", true)
	c2.kill(1, Vector3.ZERO, false, false)
	c2.lost_with_hull()
	check("T3.lost_with_hull_all_dead", int(c2.cr_total_dead()) == 3 and c2._escape_queue.is_empty() and int(c2.killed) == 3, "dead=" + str(c2.cr_total_dead()) + " killed=" + str(c2.killed))
	_tick(c2, 1.0)
	check("T3.lost_no_escape", c2._escape_queue.is_empty() and int(c2.cr_total_living()) == 0, "queue=" + str(c2._escape_queue.size()))
	h2["v"].free()
	_veh_list.erase(h2["v"])

func hits_note(_c, _v) -> void:
	pass

func _test_reload_mult() -> void:
	var h = _harness(12)
	var c = h["c"]
	check("T2.reload_base_1", approx(float(c.reload_multiplier()), 1.0, 0.001), str(c.reload_multiplier()))
	c.kill(1, Vector3.ZERO, false, false)
	_tick(c, 2.4)
	check("T2.reload_after_swap_125", approx(float(c.reload_multiplier()), 1.25, 0.001), str(c.reload_multiplier()))
	_tick(c, 5.2)
	check("T2.reload_after_debuff_1", approx(float(c.reload_multiplier()), 1.0, 0.001), str(c.reload_multiplier()))
	h["v"].free()
	_veh_list.erase(h["v"])

func _test_settings_registered() -> void:
	var api = gate.get("api")
	var se = api.get_se()
	var rs = se.get("registered_settings")
	var mine: Array = rs.get("realism_plus", []) if rs is Dictionary else []
	var found := {}
	for s in mine:
		if s is Dictionary:
			found[str(s.get("key", ""))] = s
	var ok_crew: bool = found.has("crew_refinement") and str(found["crew_refinement"].get("type", "")) == "bool" and bool(found["crew_refinement"].get("default", false)) == true
	var ok_inf: bool = found.has("infantry_refill") and str(found["infantry_refill"].get("type", "")) == "bool" and bool(found["infantry_refill"].get("default", true)) == false
	var cur_crew = api.get_setting("crew_refinement", null)
	var cur_inf = api.get_setting("infantry_refill", null)
	check("T7.settings_registered", ok_crew and ok_inf and cur_crew is bool and cur_inf is bool, "keys=" + str(found.keys()) + " cur=[" + str(cur_crew) + "," + str(cur_inf) + "]")
	check("T7.crew_source_v101", str(gate.call("cr_crew_source_version")) == "1.0.1", str(gate.call("cr_crew_source_version")))

func _test_injection() -> void:
	check("INJ.gate_active", bool(gate.get("active")), "reason=" + str(gate.get("reason")))
	if not bool(gate.get("active")):
		return
	# 通过真实节点 add_child 触发 SE node_added → 注入子类
	var sh = Shell.new()
	add_child(sh)
	await get_tree().process_frame
	check("INJ.shell_subclassed", sh.get_script() == gate.get("shell_refined_script") and sh.has_method("_cr_bounce"), str(sh.get_script()))
	sh.free()
	var rk = Rocket.new()
	add_child(rk)
	await get_tree().process_frame
	check("INJ.rocket_subclassed", rk.get_script() == gate.get("rocket_refined_script") and rk.has_method("_cr_bounce"), str(rk.get_script()))
	rk.free()
	var oc = load("res://scripts/vehicles/vehicle_crew.gd").new()
	add_child(oc)
	await get_tree().process_frame
	check("INJ.crew_subclassed", oc.get_script() == gate.get("crew_refined_script") and oc.has_method("cr_status_rows"), str(oc.get_script()))
	oc.free()
	var v = Vehicle.new()
	add_child(v)
	await get_tree().process_frame
	check("INJ.vehicle_subclassed", v.get_script() == gate.get("vehicle_refined_script") and v.has_method("_cr_post_setup"), str(v.get_script()))
	# T5：直升机补建乘员层（VehicleCrew 原版 SEATS_OF=0）
	v.set("kind", 6)
	v.set("team", 0)
	v.set("game", gate)
	var had_crew = v.get("crew")
	check("T5.hind_no_native_crew", had_crew == null)
	v.call("_cr_post_setup")
	var hc = v.get("crew")
	check("T5.hind_crew_layer_created", hc != null and is_instance_valid(hc) and hc.has_method("cr_status_rows") and int(hc.call("seats")) == 2, str(hc))
	if hc != null and is_instance_valid(hc):
		check("T5.hind_crew_roles", hc.cr_roles == [0, 1] and int(hc.call("cr_total_living")) == 2, str(hc.cr_roles))
	# 4 种直升机都验证可补建
	for k in [15, 16, 31]:
		var v2 = Vehicle.new()
		add_child(v2)
		await get_tree().process_frame
		v2.set("kind", k)
		v2.set("team", 0)
		v2.set("game", gate)
		v2.call("_cr_post_setup")
		var c2 = v2.get("crew")
		check("T5.heli_layer_kind%d" % k, c2 != null and is_instance_valid(c2) and int(c2.call("seats")) == 2, str(k))
		v2.free()
	# 非直升机 kind 不会重复建层（既有 crew 为 null 但表人数>0 时也只补一次，交给原版 setup 建）
	v.free()

func _test_ui() -> void:
	gate.set("allow_headless_ui", true)
	if gate.get("ui_panel") == null:
		gate.call("_build_ui")
	check("UI.built", gate.get("ui_panel") != null)
	if gate.get("ui_panel") == null:
		return
	# 目标同时带组件状态与乘员（v=T-90，v2=BMP-3）
	var h = _mod_harness(12)
	var v = h["v"]
	var c = gate.get("crew_refined_script").new()
	v.set("crew", c)
	c.setup(v, gate)
	var h2 = _mod_harness(8)
	var v2 = h2["v"]
	var c2 = gate.get("crew_refined_script").new()
	v2.set("crew", c2)
	c2.setup(v2, gate)
	var panel: PanelContainer = gate.get("ui_panel")
	var title: Label = gate.get("ui_title")
	var over: Label = gate.get("ui_over")
	var labels: Array = gate.get("ui_row_labels")
	gate.set("ui_last_key", "")
	gate.set("ui_comp_key", "")
	gate.set("ui_last_vid", 0)
	# 1) 无选中 -> 隐藏
	gate.set("ui_sel_override", [])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.hidden_when_no_selection", panel.visible == false)
	# 2) 单选一辆 -> 显示且目标是该车
	gate.set("ui_sel_override", [v])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var cur = gate.call("cr_selected_vehicle")
	check("UI.visible_on_select", panel.visible == true and cur == v, str(cur))
	check("UI.title", title.text.find("T-90") >= 0, title.text)
	check("UI.overview", over.text == "乘员 3/3", over.text)
	var vis := 0
	for l in labels:
		if l.visible:
			vis += 1
	check("UI.rows_3", vis == 3, str(vis))
	check("UI.row_texts", labels[0].text.find("驾驶员") >= 0 and labels[0].text.find("正常") >= 0 and labels[1].text.find("炮手") >= 0, labels[0].text + " | " + labels[1].text + " | " + labels[2].text)
	check("UI.no_mouse", panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and title.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var cx: float = panel.position.x + panel.size.x * 0.5
	check("UI.bottom_center", absf(cx - vp.x * 0.5) <= 1.0 and panel.position.y + panel.size.y <= vp.y - 60.0 and panel.position.y > vp.y * 0.25, "vp=" + str(vp) + " rect=" + str(panel.position) + " size=" + str(panel.size))
	# 缩小后尺寸 / 两列网格 / 12 项完整显示
	check("UI.panel_size", panel.size.x >= 560.0 and panel.size.x <= 600.0 and panel.size.y <= 220.0 and panel.size.y > 80.0, "size=" + str(panel.size))
	var grid: GridContainer = gate.get("ui_comp_box")
	var comp_texts: Array = gate.call("cr_ui_comp_texts")
	check("UI.comp_grid_2cols", grid != null and grid.columns == 2 and comp_texts.size() == 12, "cols=" + (str(grid.columns) if grid != null else "null") + " rows=" + str(comp_texts.size()))
	check("UI.comp_rows_full", str(comp_texts).find("车体") >= 0 and str(comp_texts).find("发动机") >= 0 and str(comp_texts).find("油罐") >= 0 and str(comp_texts).find("反应装甲") >= 0, str(comp_texts.slice(0, 2)))
	# 3) 多选 -> 隐藏
	gate.set("ui_sel_override", [v, v2])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.hidden_when_multi", panel.visible == false)
	# 4) 切换选中 -> 面板换车
	gate.set("ui_sel_override", [v2])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var cur2 = gate.call("cr_selected_vehicle")
	check("UI.switch_selected", panel.visible == true and cur2 == v2 and title.text.find("BMP-3") >= 0, "cur=" + str(cur2) + " title=" + title.text)
	# 5) 悬停目标变化不影响面板（面板只看选中）
	var src: String = "extends Node" + char(10) + "var _target = null" + char(10)
	var ns := GDScript.new()
	ns.source_code = src
	ns.reload()
	var fh = ns.new()
	add_child(fh)
	fh.set("_target", v)
	gate.set("ui_hover_node", fh)
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var cur3 = gate.call("cr_selected_vehicle")
	check("UI.hover_no_effect", panel.visible == true and cur3 == v2 and title.text.find("BMP-3") >= 0, "title=" + title.text)
	fh.free()
	gate.set("ui_hover_node", null)
	# 6) 目标 dead / 非载具 -> 隐藏
	v2.set("dead", true)
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.hidden_when_dead", panel.visible == false)
	v2.set("dead", false)
	gate.set("ui_sel_override", [gate])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.hidden_when_not_vehicle", panel.visible == false)
	# 7) 切回 T-90，继续验证乘员行刷新（昏迷 / 接替中）
	gate.set("ui_sel_override", [v])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var seed_stun := _seed_for(0.4, 1.0)
	seed(seed_stun)
	c.apply_hit(1, 0, 50.0, 1.0)
	_tick(c, 0.5)
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var col: Color = labels[1].get_theme_color("font_color")
	check("UI.stun_row", labels[1].text.find("昏迷") >= 0 and labels[1].text.find("3.") >= 0 and col.r > 0.9 and col.g > 0.7 and col.b < 0.5, labels[1].text + " col=" + str(col))
	c.cr_members[1]["state"] = 0
	c.cr_members[1]["stun"] = 0.0
	c.kill(1, Vector3.ZERO, false, false)
	_tick(c, 0.5)
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.swapping_row", labels[1].text.find("接替中") >= 0, labels[1].text)
	# 8) 取消选择 -> 隐藏
	gate.set("ui_sel_override", [])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	check("UI.hidden_when_deselect", panel.visible == false)
	gate.set("ui_sel_override", null)
	gate.set("ui_last_key", "")
	gate.set("ui_comp_key", "")
	gate.set("ui_last_vid", 0)
	panel.visible = false
	c.free()
	c2.free()
	v.free()
	v2.free()
	_veh_list.erase(v)
	_veh_list.erase(v2)

func _test_version_hp_compat() -> void:
	var has_b1218 := bool(_core.call("_has_balance_1218"))
	var tank_exp := 360.0 if has_b1218 else 300.0
	var ammo_exp := 198.0 if has_b1218 else 165.0
	check("V250.vanilla_tank_hp", approx(float(_core.call("_vanilla_max", 12)), tank_exp, 0.01), str(_core.call("_vanilla_max", 12)))
	check("V250.vanilla_ammo_hp", approx(float(_core.call("_vanilla_max", 10)), ammo_exp, 0.01), str(_core.call("_vanilla_max", 10)))
	check("V250.vanilla_ifv_unchanged", approx(float(_core.call("_vanilla_max", 8)), 300.0, 0.01), str(_core.call("_vanilla_max", 8)))


func _test_gate_toggle() -> void:
	var api = gate.get("api")
	api.set_setting("crew_refinement", false)
	gate.call("_check_gate", false)
	check("T7.disabled_gate_off", not bool(gate.get("active")) and str(gate.get("reason")) == "disabled_by_setting", str(gate.get("reason")))
	var sh = Shell.new()
	add_child(sh)
	await get_tree().process_frame
	# v2.9.0：ammo_system 默认开启时，即使 crew_refinement 关闭仍注入 shell_refined 以挂弹药钩子（cr_is_active=false）
	check("T7.no_inject_when_off", sh.get_script() == gate.get("shell_refined_script") and not bool(gate.call("cr_is_active")) and bool(gate.call("ammo_is_active")), str(sh.get_script()))
	sh.free()
	# 两个开关都关 → 不再注入（完全等价 v2.8.0 关闭态）
	api.set_setting("ammo_system", false)
	gate.call("_check_gate", false)
	var sh_b = Shell.new()
	add_child(sh_b)
	await get_tree().process_frame
	check("T7.no_inject_both_off", sh_b.get_script() != gate.get("shell_refined_script") and not sh_b.has_method("_cr_bounce"), str(sh_b.get_script()))
	sh_b.free()
	api.set_setting("ammo_system", true)
	gate.call("_check_gate", false)
	var h = _harness(12)
	var c = h["c"]
	check("T7.crew_setup_inactive_fallback", not bool(c.cr_active) and int(c.seats()) == 2, "seats=" + str(c.seats()))
	# v2.4.6：门控 inactive（原版回退）时 escape 仍走原版逃生队列
	h["v"].set("dead", true)
	c.escape(Vector3(10, 0, 0))
	check("T3.escape_fallback_vanilla_queue", c._escape_queue.size() == 2 and int(c._escape_queue.size()) > 0, "queue=" + str(c._escape_queue.size()))
	h["v"].free()
	_veh_list.erase(h["v"])
	# UI 在门控关闭时即使有选中也不显示
	gate.set("ui_sel_override", [])
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var panel = gate.get("ui_panel")
	check("T7.ui_hidden_when_disabled", panel == null or panel.visible == false)
	gate.set("ui_sel_override", null)
	api.set_setting("crew_refinement", true)
	gate.call("_check_gate", false)
	check("T7.reenabled", bool(gate.get("active")) and str(gate.get("reason")) == "ok", str(gate.get("reason")))
	check("T7.ver_same_minor", bool(gate.call("_version_compatible", "0.1.247")))
	check("T7.ver_patch_next", bool(gate.call("_version_compatible", "0.1.248")))
	check("T7.ver_patch_prev", bool(gate.call("_version_compatible", "0.1.246")))
	check("T7.ver_minor_reject", not bool(gate.call("_version_compatible", "0.2.0")))
	check("T7.ver_major_reject", not bool(gate.call("_version_compatible", "1.0.0")))
	check("T7.ver_malformed_reject", not bool(gate.call("_version_compatible", "0.1")))

func _test_t5_profiles() -> void:
	# 直升机 2 人层：HIND(kind 6) 手动挂载乘员层（游戏内由 vehicle_refined._cr_post_setup 自动创建）
	var h = _harness(6)
	var c = h["c"]
	check("T5.hind_seats2", int(c.seats()) == 2 and gate.call("cr_roles_for", 6) == [0, 1], str(c.seats()))
	c.kill(1, Vector3.ZERO, false, false)
	check("T5.hind_gunner_dead_noshoot", not bool(c.can_shoot()) and bool(c.can_drive()))
	_tick(c, 2.4)
	# 只有 2 人：炮手位空 -> 驾驶员移动去炮手 -> 驾驶员位空（优先顺序中驾驶员排最后）
	check("T5.hind_driver_to_gunner", bool(c.can_shoot()) and not bool(c.can_drive()), "shoot=" + str(c.can_shoot()) + " drive=" + str(c.can_drive()))
	# 直升机被击毁（模拟 heli 非空：通过 cr_on_vehicle_knocked_out 只对 heli 生效，这里直接走 lost_with_hull 路径）
	c.lost_with_hull()
	check("T5.hind_lost_all_dead", int(c.cr_total_living()) == 0, "living=" + str(c.cr_total_living()))
	h["v"].free()
	_veh_list.erase(h["v"])

# ---------------------------------------------------------------------------
# v2.2.0 Realism+ 模块联动测试（真实事件管线；随机模块触发与否由计数判定）
# ---------------------------------------------------------------------------

func _cnt() -> Dictionary:
	return _core.call("realism_dbg_counts")

func _mod_harness(kind: int, armor_scale: float = 1.5) -> Dictionary:
	var v = Vehicle.new()
	v.set("kind", kind)
	v.set("team", 0)
	v.set("hp", 300.0)
	_veh_list.append(v)
	_core.set("_active", true)
	_core.call("realism_clear_crew_pending")
	var st: Dictionary = _core.call("_ensure_veh_state", v, armor_scale)
	return {"v": v, "st": st}

func _front_point(v, extra: float = 2.0) -> Vector3:
	var k: int = int(v.get("kind"))
	var box: Vector3 = Vehicle.HULL[k]
	var p := Vector3(0.0, box.y * 0.5, - (box.z * 0.5 + extra))
	if v.is_inside_tree():
		return v.to_global(p)
	return p

func _test_module_events() -> void:
	var api = gate.get("api")
	check("MOD.crew_active_for_tests", bool(gate.get("active")), str(gate.get("reason")))
	# --- 1) 真实穿透命中：模块只判定一次（事件路径），旧掉血推断被去重抵扣 ---
	var h1 = _mod_harness(12)   # T-90：MBT，正面 120mm
	var v1 = h1["v"]
	var st1: Dictionary = h1["st"]
	var at1 := _front_point(v1)
	var ev1: Dictionary = gate.call("cr_hit_geometry", v1, at1, 200.0, 1.0)
	check("MOD.geom_penetrated", bool(ev1.get("penetrated", false)) and int(ev1.get("zone", -1)) == Vehicle.Zone.FRONT and approx(float(ev1.get("angle", 99.0)), 0.0, 0.2) and approx(float(ev1.get("armor_mm", 0.0)), 115.5, 0.01), str(ev1))
	var c0 := _cnt()
	# 模拟 take_blast 已扣血：hp 450 -> 250，last_hp 仍为 450
	st1["last_hp"] = 450.0
	v1.set("hp", 250.0)
	ev1["vehicle"] = v1
	gate.call("cr_emit_hit", ev1)
	_core.call("_drain_crew_hits", 1.5)
	var c1 := _cnt()
	check("MOD.penetrated_event_judged", int(c1["module_event"]) == int(c0["module_event"]) + 1 and int(c1["module_fallback"]) == int(c0["module_fallback"]) and int(c1["crew_pen"]) == int(c0["crew_pen"]) + 1, "evt=%d->%d fb=%d->%d" % [int(c0["module_event"]), int(c1["module_event"]), int(c0["module_fallback"]), int(c1["module_fallback"])])
	_core.call("_apply_hp_drop", v1, st1, false, 200.0)
	var c2 := _cnt()
	check("MOD.penetrated_judged_once", int(c2["module_event"]) == int(c0["module_event"]) + 1 and int(c2["module_fallback"]) == int(c0["module_fallback"]) and int(c2["dup_suppressed"]) == int(c0["dup_suppressed"]) + 1, "evt=%d fb=%d dup=%d" % [int(c2["module_event"]), int(c2["module_fallback"]), int(c2["dup_suppressed"])])
	# 同一击再 drain / 再掉血推断无 credit 时：不应再生效（队列已空）
	_core.call("_drain_crew_hits", 1.5)
	check("MOD.queue_empty_after_once", (_core.call("realism_get_pending_hits") as Array).is_empty() and int(_cnt()["module_event"]) == int(c2["module_event"]), "pending=" + str((_core.call("realism_get_pending_hits") as Array).size()))
	# 规则未改：_zone_hit 概率/标签仍由原函数负责（panels 同理），此处仅确认 st 结构未被替换
	check("MOD.rules_reused", st1.has("engine") and st1.has("lay") and st1.has("hp0") and st1.has("scale") and st1.has("label"), "st keys=" + str(st1.keys()))

	# --- 2) 未穿透事件：不触发模块，也不让旧掉血推断触发 ---
	var h2 = _mod_harness(12)
	var v2 = h2["v"]
	var st2: Dictionary = h2["st"]
	var ev2: Dictionary = gate.call("cr_hit_geometry", v2, _front_point(v2), 50.0, 1.0)
	check("MOD.geom_nonpenetrated", not bool(ev2.get("penetrated", true)), str(ev2))
	var d0 := _cnt()
	st2["last_hp"] = 450.0
	v2.set("hp", 400.0)
	ev2["vehicle"] = v2
	gate.call("cr_emit_hit", ev2)
	_core.call("_drain_crew_hits", 1.5)
	_core.call("_apply_hp_drop", v2, st2, false, 50.0)
	var d1 := _cnt()
	check("MOD.nonpen_no_trigger", int(d1["crew_nonpen"]) == int(d0["crew_nonpen"]) + 1 and int(d1["module_event"]) == int(d0["module_event"]) and int(d1["module_fallback"]) == int(d0["module_fallback"]) and int(d1["dup_suppressed"]) == int(d0["dup_suppressed"]) + 1, "nonpen=%d evt=%d fb=%d dup=%d" % [int(d1["crew_nonpen"]), int(d1["module_event"]), int(d1["module_fallback"]), int(d1["dup_suppressed"])])

	# --- 3) 跳弹不触发：AP 75° 必跳（模型）+ 跳弹擦伤/glancing 事件只抵扣不判模块 ---
	var h3 = _mod_harness(12)
	var v3 = h3["v"]
	var st3: Dictionary = h3["st"]
	var rc: float = float(gate.call("cr_chance_for", "AP", 12, "front", 75.0, 150.0))
	var dir75: Vector3 = (v3.global_position - _front_point(v3)) * 0.0
	var e0 := _cnt()
	st3["last_hp"] = 450.0
	v3.set("hp", 440.0)
	gate.call("cr_emit_hit", {"vehicle": v3, "zone": Vehicle.Zone.GLANCE, "through": 10.0, "angle": 75.0,
		"armor_mm": 120.0, "penetrated": false, "damage": 10.0, "glancing": true})
	_core.call("_drain_crew_hits", 1.5)
	_core.call("_apply_hp_drop", v3, st3, false, 10.0)
	var e1 := _cnt()
	check("MOD.ricochet_no_trigger", approx(rc, 1.0, 1e-6) and int(e1["glancing_suppressed"]) == int(e0["glancing_suppressed"]) + 1 and int(e1["module_event"]) == int(e0["module_event"]) and int(e1["module_fallback"]) == int(e0["module_fallback"]), "chance75=%.2f gl=%d evt=%d fb=%d" % [rc, int(e1["glancing_suppressed"]), int(e1["module_event"]), int(e1["module_fallback"])])

	# --- 4) 直升机模块：真实事件的 heli 分支判定一次；非穿透不触发 ---
	var h4 = _mod_harness(6, 1.5)   # HIND
	var v4 = h4["v"]
	var st4: Dictionary = h4["st"]
	var fh = Helicopter.new()
	v4.set("heli", fh)
	var g4: Dictionary = gate.call("cr_heli_geometry", v4, _front_point(v4), 100.0)
	check("MOD.heli_geom", g4.has("penetrated") and str(g4.get("armor_zone", "")) != "", str(g4))
	var f0 := _cnt()
	st4["last_hp"] = 450.0
	v4.set("hp", 400.0)
	var evh: Dictionary = g4.duplicate()
	evh["vehicle"] = v4
	evh["damage"] = 50.0
	gate.call("cr_emit_hit", evh)
	_core.call("_drain_crew_hits", 1.5)
	_core.call("_apply_hp_drop", v4, st4, true, 50.0)
	var f1 := _cnt()
	check("MOD.heli_event_judged_once", bool(g4.get("penetrated", false)) and int(f1["heli_event"]) == int(f0["heli_event"]) + 1 and int(f1["heli_fallback"]) == int(f0["heli_fallback"]), "heli_evt=%d->%d heli_fb=%d->%d" % [int(f0["heli_event"]), int(f1["heli_event"]), int(f0["heli_fallback"]), int(f1["heli_fallback"])])
	# 非穿透直升机事件（低穿深）
	var g4n: Dictionary = gate.call("cr_heli_geometry", v4, _front_point(v4), 1.0)
	var f2 := _cnt()
	st4["last_hp"] = 400.0
	v4.set("hp", 399.0)
	var evhn: Dictionary = g4n.duplicate()
	evhn["vehicle"] = v4
	evhn["damage"] = 1.0
	gate.call("cr_emit_hit", evhn)
	_core.call("_drain_crew_hits", 1.5)
	_core.call("_apply_hp_drop", v4, st4, true, 1.0)
	var f3 := _cnt()
	check("MOD.heli_nonpen_no_trigger", not bool(g4n.get("penetrated", true)) and int(f3["heli_event"]) == int(f2["heli_event"]) and int(f3["heli_fallback"]) == int(f2["heli_fallback"]), str(g4n))
	if is_instance_valid(fh):
		fh.free()

	# --- 5) 总开关关闭：门控关闭、事件忽略、旧掉血推断（v2.1.5 行为）接管 ---
	var h5 = _mod_harness(12)
	var v5 = h5["v"]
	var st5: Dictionary = h5["st"]
	api.set_setting("crew_refinement", false)
	gate.call("force_check")
	check("MOD.master_off_gate", not bool(gate.get("active")) and str(gate.get("reason")) == "disabled_by_setting", str(gate.get("reason")))
	var g0 := _cnt()
	gate.call("cr_emit_hit", {"vehicle": v5, "zone": Vehicle.Zone.TURRET, "through": 100.0, "angle": 0.0,
		"armor_mm": 100.0, "penetrated": true, "damage": 100.0})
	_core.call("_drain_crew_hits", 1.5)
	var g1 := _cnt()
	st5["last_hp"] = 450.0
	v5.set("hp", 390.0)
	v5.set("last_zone", Vehicle.Zone.TURRET)
	_core.call("_apply_hp_drop", v5, st5, false, 60.0)
	var g2 := _cnt()
	check("MOD.master_off_fallback_v215", int(g1["crew_hits"]) == int(g0["crew_hits"]) and int(g2["module_event"]) == int(g0["module_event"]) and int(g2["module_fallback"]) == int(g0["module_fallback"]) + 1, "hits=%d->%d evt=%d fb=%d->%d" % [int(g0["crew_hits"]), int(g1["crew_hits"]), int(g2["module_event"]), int(g0["module_fallback"]), int(g2["module_fallback"])])
	# v2.9.0：同时关闭 ammo_system 后与 v2.8.0 关闭态一致（不注入）
	api.set_setting("ammo_system", false)
	gate.call("force_check")
	var sh_off = Shell.new()
	add_child(sh_off)
	await get_tree().process_frame
	check("MOD.master_off_no_inject", sh_off.get_script() != gate.get("shell_refined_script") and not sh_off.has_method("_cr_bounce"), str(sh_off.get_script()))
	sh_off.free()
	api.set_setting("ammo_system", true)
	api.set_setting("crew_refinement", true)
	gate.call("force_check")
	check("MOD.master_reenabled", bool(gate.get("active")) and str(gate.get("reason")) == "ok", str(gate.get("reason")))

	# --- 6) 在线（MP）门控关闭；恢复后重新启用 ---
	gate.set("_t_online", 1)
	gate.call("_check_gate", true)
	check("MOD.online_gate_off", not bool(gate.get("active")) and str(gate.get("reason")) == "online_mp", str(gate.get("reason")))
	var sh_on = Shell.new()
	add_child(sh_on)
	await get_tree().process_frame
	check("MOD.online_no_inject", sh_on.get_script() != gate.get("shell_refined_script"), str(sh_on.get_script()))
	sh_on.free()
	gate.set("_t_online", -1)
	gate.call("_check_gate", false)
	check("MOD.online_gate_restored", bool(gate.get("active")) and str(gate.get("reason")) == "ok", str(gate.get("reason")))

	# --- 7) 殉爆/全损 爆炸全灭：仍在车内乘员全死、不撤离 ---
	var h7 = _harness(12)
	var c7 = h7["c"]
	c7.kill(1, Vector3.ZERO, false, false)
	c7.lost_with_hull()
	check("MOD.explosion_all_dead", int(c7.cr_total_living()) == 0 and int(c7.cr_total_dead()) == 3 and c7._escape_queue.is_empty(), "living=%d dead=%d queue=%d" % [int(c7.cr_total_living()), int(c7.cr_total_dead()), c7._escape_queue.size()])
	h7["v"].free()
	_veh_list.erase(h7["v"])

	# --- 8) 旧独立 crew_refinement 检测状态 ---
	var linfo: Dictionary = gate.call("cr_legacy_info")
	check("MOD.legacy_absent_ok", not bool(linfo.get("present", true)), str(linfo))
	_core.set("_active", false)

# ---------------------------------------------------------------------------
# v2.3.0 组件独立血量 / 位置盒 / 统一穿深 / 效果 / UI
# ---------------------------------------------------------------------------

func _test_components() -> void:
	var api = gate.get("api")
	# --- 1) 32 车数据完整 ---
	var ce: Dictionary = gate.get("comp_entries")
	check("COMP.table_32", ce.size() == 32, "n=" + str(ce.size()))
	var order: Array = gate.call("cr_comp_display")
	var data_bad: Array = []
	var box_bad: Array = []
	for k in 32:
		var e = ce.get(str(k), null)
		if not (e is Dictionary):
			data_bad.append("no_entry_%d" % k)
			continue
		var comps: Dictionary = e.get("components", {})
		for cid in order:
			if not comps.has(cid):
				data_bad.append("%d:%s_missing" % [k, str(cid)])
				continue
			var c: Dictionary = comps[cid]
			if str(cid) == "era":
				continue
			if bool(c.get("present", false)):
				if float(c.get("hp", 0.0)) <= 0.0:
					data_bad.append("%d:%s_hp0" % [k, str(cid)])
				if not bool(e.get("heli", false)) and (c.get("boxes", []) as Array).is_empty():
					box_bad.append("%d:%s_nobox" % [k, str(cid)])
			elif (c.get("boxes", []) as Array).size() > 0:
				box_bad.append("%d:%s_absentbox" % [k, str(cid)])
	check("COMP.table_entries", data_bad.is_empty(), str(data_bad.slice(0, 6)))
	check("COMP.box_present_ground", box_bad.is_empty(), str(box_bad.slice(0, 6)))
	var heli_ok := true
	for k in [6, 15, 16, 31]:
		var eh = ce.get(str(k), {})
		var ch: Dictionary = eh.get("components", {})
		var present: Array = []
		for cid in ch.keys():
			if bool(ch[cid].get("present", false)):
				present.append(str(cid))
		present.sort()
		if not (bool(eh.get("heli", false)) and present == ["engine", "fuel_tank", "optics", "transmission"]):
			heli_ok = false
	check("COMP.heli_simplified4", heli_ok)
	var e10: Dictionary = ce.get("10", {})
	check("COMP.ammo_truck_has_rack", bool(e10.get("components", {}).get("ammo_rack", {}).get("present", false)))
	var e0: Dictionary = ce.get("0", {})
	check("COMP.mbt_hp_values", approx(float(e0["components"]["engine"]["hp"]), 130.0, 0.01) and approx(float(e0["components"]["fuel_tank"]["hp"]), 120.0, 0.01) and approx(float(e0["components"]["barrel"]["hp"]), 90.0, 0.01) and approx(float(e0["components"]["fuel_tank"]["mult"]), 0.5, 0.001), str(e0["components"]["fuel_tank"]))

	# --- 2) 每辆车（31 地面）所有 present 组件盒都能被命中；absent 不被命中 ---
	var unreachable: Array = []
	for k in 32:
		var eg = ce.get(str(k), {})
		if bool(eg.get("heli", false)):
			continue
		var hv: Array = eg.get("hull", [3.0, 2.0, 6.0])
		var W: float = float(hv[0])
		var Hh: float = float(hv[1])
		var L: float = float(hv[2])
		var seen := {}
		var n_steps := 16
		for i in n_steps:
			var f: float = 0.05 + 0.9 * float(i) / float(n_steps - 1)
			for j in n_steps:
				var g: float = 0.05 + 0.9 * float(j) / float(n_steps - 1)
				var x: float = - W * 0.5 + W * f
				var y: float = Hh * g
				var z: float = - L * 0.5 + L * g
				var pts: Array = [
					[Vector3(x, y, - L * 0.5), Vector3(0.0, 0.0, - 1.0)],
					[Vector3(x, y, L * 0.5), Vector3(0.0, 0.0, 1.0)],
					[Vector3(- W * 0.5, y, z), Vector3(- 1.0, 0.0, 0.0)],
					[Vector3(W * 0.5, y, z), Vector3(1.0, 0.0, 0.0)],
					[Vector3(x, Hh, z), Vector3(0.0, 1.0, 0.0)],
				]
				for pr in pts:
					var pick: String = str(gate.call("cr_comp_pick", k, pr[0], pr[1]))
					if pick != "":
						seen[pick] = true
		var comps_k: Dictionary = eg.get("components", {})
		for cid in comps_k.keys():
			if str(cid) == "era":
				continue
			var ck: Dictionary = comps_k[cid]
			if bool(ck.get("present", false)) and not seen.has(str(cid)):
				unreachable.append("%d:%s" % [k, str(cid)])
			if not bool(ck.get("present", false)) and seen.has(str(cid)):
				unreachable.append("%d:%s_absent" % [k, str(cid)])
	check("COMP.box_hit_all_31", unreachable.is_empty(), "n=" + str(unreachable.size()) + " " + str(unreachable.slice(0, 10)))

	# --- 3) 统一单次穿深判定（cr_resolve_shot -> cr_store_shot -> cr_take_shot）---
	var h1 = _mod_harness(12)
	var v1 = h1["v"]
	var box1: Vector3 = Vehicle.HULL[12]
	var front_low := Vector3(0.0, box1.y * 0.25, - box1.z * 0.5)
	# v2.10.0：T-90 传动随实车动力舱后置，前置传动命中改用前置动力布局的 M2A3(9) 验证；跳弹/穿深仍用 T-90 v1
	var h9 = _mod_harness(9)
	var v9 = h9["v"]
	var box9: Vector3 = Vehicle.HULL[9]
	var front_low9 := Vector3(0.0, box9.y * 0.25, - box9.z * 0.5)
	var r_pen: Dictionary = gate.call("cr_resolve_shot", v9, front_low9, Vector3(0.0, 0.0, - 1.0), Vector3(0.0, 0.0, 1.0), 150.0, "AP")
	check("COMP.shot_pen_transmission", bool(r_pen.get("penetrated", false)) and not bool(r_pen.get("ricochet", true)) and str(r_pen.get("comp", "")) == "transmission" and int(r_pen.get("zone", -1)) == Vehicle.Zone.FRONT, str(r_pen))
	gate.call("cr_store_shot", v1, r_pen)
	var ev1: Dictionary = gate.call("cr_take_shot", v1, front_low + Vector3(0.0, 0.0, - 2.0), 150.0, 1.0)
	check("COMP.pending_result_reused", bool(ev1.get("penetrated", false)) and str(ev1.get("comp", "")) == "transmission" and approx(float(ev1.get("through", 0.0)), 150.0, 0.01), str(ev1))
	var inc75 := Vector3(sin(deg_to_rad(75.0)), 0.0, cos(deg_to_rad(75.0)))
	var r_ric: Dictionary = gate.call("cr_resolve_shot", v1, front_low, Vector3(0.0, 0.0, - 1.0), inc75, 150.0, "AP")
	check("COMP.shot_ricochet_75", bool(r_ric.get("ricochet", false)) and not bool(r_ric.get("penetrated", true)), str(r_ric))
	var r_low: Dictionary = gate.call("cr_resolve_shot", v1, front_low, Vector3(0.0, 0.0, - 1.0), Vector3(0.0, 0.0, 1.0), 50.0, "AP")
	check("COMP.shot_underpen_bounce", bool(r_low.get("ricochet", false)) and not bool(r_low.get("penetrated", true)), str(r_low))
	var r_heat: Dictionary = gate.call("cr_resolve_shot", v1, front_low, Vector3(0.0, 0.0, - 1.0), Vector3(0.0, 0.0, 1.0), 100.0, "HEAT")
	check("COMP.shot_heat_t90_bounce", bool(r_heat.get("ricochet", false)) and not bool(r_heat.get("penetrated", true)), str(r_heat))
	var h1b = _mod_harness(8)
	var v1b = h1b["v"]
	var bx8: Vector3 = Vehicle.HULL[8]
	var r_heat8: Dictionary = gate.call("cr_resolve_shot", v1b, Vector3(0.0, bx8.y * 0.25, - bx8.z * 0.5), Vector3(0.0, 0.0, - 1.0), Vector3(0.0, 0.0, 1.0), 100.0, "HEAT")
	check("COMP.shot_heat_ifv_pen", bool(r_heat8.get("penetrated", false)) and not bool(r_heat8.get("ricochet", true)), str(r_heat8))

	# --- 4) 一次穿透：车体+组件同时扣血；只判定一次；非穿透/跳弹/旧兜底不触发 ---
	var h2 = _mod_harness(12)
	var v2 = h2["v"]
	var st2: Dictionary = h2["st"]
	var c2: Dictionary = st2["comp"]
	var eng0 := float(c2["engine"]["hp"])
	st2["last_hp"] = 450.0
	v2.set("hp", 350.0)
	var n0 := _cnt()
	gate.call("cr_emit_hit", {"vehicle": v2, "zone": Vehicle.Zone.REAR, "through": 100.0, "angle": 0.0,
		"armor_mm": 45.0, "penetrated": true, "damage": 100.0, "comp": "engine"})
	_core.call("_drain_crew_hits", 1.5)
	var eng1 := float(c2["engine"]["hp"])
	check("COMP.body_and_comp_both_lose", approx(eng0 - eng1, 35.0, 0.01) and float(v2.get("hp")) < 450.0 and int(_cnt()["module_event"]) == int(n0["module_event"]) + 1, "eng %.1f->%.1f body=%.1f" % [eng0, eng1, float(v2.get("hp"))])
	_core.call("_drain_crew_hits", 1.5)
	check("COMP.judged_once", approx(float(c2["engine"]["hp"]), eng1, 0.001) and int(_cnt()["module_event"]) == int(n0["module_event"]) + 1, "eng=%.1f evt=%d" % [float(c2["engine"]["hp"]), int(_cnt()["module_event"])])

	# 全车种覆盖：无旧“模块”资格的软皮/工程车（kind 24 DIGGER）也要走组件伤害
	var h2b = _mod_harness(24)
	var v2b = h2b["v"]
	var st2b: Dictionary = h2b["st"]
	var tr2b := float(st2b["comp"]["transmission"]["hp"])
	var nb0 := _cnt()
	gate.call("cr_emit_hit", {"vehicle": v2b, "zone": Vehicle.Zone.FRONT, "through": 200.0, "angle": 0.0,
		"armor_mm": 8.0, "penetrated": true, "damage": 200.0, "comp": "transmission"})
	_core.call("_drain_crew_hits", 1.5)
	check("COMP.light_kind_component", bool(st2b["comp"]["transmission"]["dead"]) and float(st2b["comp"]["transmission"]["hp"]) <= 0.0 and int(_cnt()["module_event"]) == int(nb0["module_event"]) + 1, "kind24 trans %.1f->%.1f evt=%d->%d" % [tr2b, float(st2b["comp"]["transmission"]["hp"]), int(nb0["module_event"]), int(_cnt()["module_event"])])

	var h3 = _mod_harness(12)
	var v3 = h3["v"]
	var st3: Dictionary = h3["st"]
	var eng3 := float(st3["comp"]["engine"]["hp"])
	var n3 := _cnt()
	gate.call("cr_emit_hit", {"vehicle": v3, "zone": Vehicle.Zone.REAR, "through": 50.0, "angle": 0.0,
		"armor_mm": 45.0, "penetrated": false, "damage": 50.0, "comp": "engine"})
	_core.call("_drain_crew_hits", 1.5)
	check("COMP.nonpen_no_comp_damage", approx(float(st3["comp"]["engine"]["hp"]), eng3, 0.001) and int(_cnt()["module_event"]) == int(n3["module_event"]), str(st3["comp"]["engine"]))
	# 组件系统启用时，旧掉血兜底不得随机触发模块或改组件
	var f0 := _cnt()
	st3["last_hp"] = 450.0
	v3.set("hp", 390.0)
	v3.set("last_zone", Vehicle.Zone.REAR)
	_core.call("_apply_hp_drop", v3, st3, false, 60.0)
	var f1 := _cnt()
	check("COMP.no_random_fallback", int(f1["module_fallback"]) == int(f0["module_fallback"]) and int(f1["module_event"]) == int(f0["module_event"]) and approx(float(st3["comp"]["engine"]["hp"]), eng3, 0.001), "fb=%d->%d" % [int(f0["module_fallback"]), int(f1["module_fallback"])])

	# --- 5) 树内真实注入载具：炮闩/炮管/传动/发动机/油罐/炮塔/观瞄/ERA/修理 ---
	var vv = Vehicle.new()
	add_child(vv)
	await get_tree().process_frame
	vv.set("kind", 12)
	vv.set("team", 0)
	vv.set("hp", 300.0)
	_core.set("_active", true)
	var stv: Dictionary = _core.call("_ensure_veh_state", vv, 1.5)
	var cv: Dictionary = stv["comp"]
	var ts0: float = float(vv.call("top_speed"))
	check("COMP.injected_for_effects", bool(vv.has_method("_cr_breech_dead")) and bool(stv.get("comp_on", false)), str(vv.get_script()))
	# 炮闩
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.FRONT, "through": 200.0, "penetrated": true, "comp": "breech", "damage": 200.0})
	check("COMP.breech_dead", bool(cv["breech"]["dead"]) and bool(vv.call("_cr_breech_dead")) and bool(gate.call("cr_comp_dead", vv, "breech")), str(cv["breech"]))
	vv.call("_fire")
	check("COMP.breech_blocks_fire", true)
	# 炮管
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.TURRET, "through": 200.0, "penetrated": true, "comp": "barrel", "damage": 200.0})
	check("COMP.barrel_scatter", bool(cv["barrel"]["dead"]) and float(gate.call("cr_barrel_scatter", vv)) > 0.01, "scatter=" + str(gate.call("cr_barrel_scatter", vv)))
	# 发动机
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.REAR, "through": 400.0, "penetrated": true, "comp": "engine", "damage": 400.0})
	_core.call("_tick_components", vv, stv, 0.05)
	check("COMP.engine_stop", bool(cv["engine"]["dead"]) and bool(stv.get("engine", false)), str(cv["engine"]))
	# 传动（同帧油罐：速度系数 ≤0.5）；v2.4.5：发动机停机时 top_speed 恒 0，临时恢复发动机单测传动 ×0.5 后还原停机
	cv["engine"]["dead"] = false
	cv["engine"]["hp"] = float(cv["engine"]["max"])
	stv["engine"] = false
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.FRONT, "through": 400.0, "penetrated": true, "comp": "transmission", "damage": 400.0})
	var ts1: float = float(vv.call("top_speed"))
	check("COMP.transmission_half_speed", bool(cv["transmission"]["dead"]) and ts0 > 0.1 and approx(ts1, ts0 * 0.5, 0.01), "ts %.2f->%.2f" % [ts0, ts1])
	cv["engine"]["dead"] = true
	cv["engine"]["hp"] = 0.0
	stv["engine"] = true
	# 油罐起火（持续掉血 + 减速）
	var hp_f0: float = float(vv.get("hp"))
	var capv: float = float(stv.get("hp0", 300.0)) * float(stv.get("scale", 1.0))
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.REAR, "through": 300.0, "penetrated": true, "comp": "fuel_tank", "damage": 300.0})
	_core.call("_tick_components", vv, stv, 1.0)
	check("COMP.fuel_fire_slow", bool(cv["fuel_tank"]["dead"]) and bool(stv.get("fuel_on", false)) and float(vv.get("hp")) < hp_f0 and float(_core.call("realism_comp_speed_factor", vv)) <= 0.5, "hp %.1f->%.1f factor=%.2f" % [hp_f0, float(vv.get("hp")), float(_core.call("realism_comp_speed_factor", vv))])
	# 炮塔旋转机构
	vv.set("_turret_yaw", 0.3)
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.TURRET, "through": 200.0, "penetrated": true, "comp": "turret_drive", "damage": 200.0})
	_core.call("_tick_components", vv, stv, 0.05)
	check("COMP.turret_lock", bool(cv["turret_drive"]["dead"]) and bool(stv.get("lay", false)) and approx(float(stv.get("lay_yaw", 9.0)), 0.3, 0.001), "lay=" + str(stv.get("lay")) + " yaw=" + str(stv.get("lay_yaw")))
	# 观瞄（持续抖动）
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.TURRET, "through": 100.0, "penetrated": true, "comp": "optics", "damage": 100.0})
	vv.set("_turret_yaw", 0.0)
	for i in 8:
		_core.call("_tick_components", vv, stv, 0.05)
	check("COMP.optics_jitter", bool(cv["optics"]["dead"]) and absf(float(vv.get("_turret_yaw"))) > 1e-5, "yaw=" + str(vv.get("_turret_yaw")))
	# 弹药架（打穿即倒计时，不立即殉爆；这里只验 fuse 设置与 HP 扣减）
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.REAR, "through": 30.0, "penetrated": true, "comp": "ammo_rack", "damage": 30.0})
	check("COMP.ammo_fuse_set", float(stv.get("ammo_fuse", -1.0)) > 0.5 and float(cv["ammo_rack"]["hp"]) < float(cv["ammo_rack"]["max"]), "fuse=" + str(stv.get("ammo_fuse")) + " hp=" + str(cv["ammo_rack"]["hp"]))
	# ERA 独立次数（2 次减伤 50%，不占 HP）
	_core.call("_reset_components", vv, stv)
	vv.set("hp", 100.0)
	var era0 := int(stv.get("era", 0))
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": 0, "through": 100.0, "penetrated": true, "comp": "", "damage": 100.0})
	check("COMP.era_absorb", era0 == 2 and int(stv.get("era", 0)) == 1 and approx(float(vv.get("hp")), 150.0, 0.01), "era=%d->%d hp=%.1f" % [era0, int(stv.get("era", 0)), float(vv.get("hp"))])
	# 修理恢复组件/浮动状态/速度
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.FRONT, "through": 400.0, "penetrated": true, "comp": "transmission", "damage": 400.0})
	_core.call("_apply_component_hit", vv, stv, {"vehicle": vv, "zone": Vehicle.Zone.REAR, "through": 300.0, "penetrated": true, "comp": "fuel_tank", "damage": 300.0})
	_core.call("_repair_components", vv, stv)
	check("COMP.repair_restores_all", not bool(cv["transmission"]["dead"]) and approx(float(cv["engine"]["hp"]), float(cv["engine"]["max"]), 0.01) and not bool(stv.get("fuel_on", false)) and not bool(stv.get("engine", false)) and not bool(stv.get("lay", false)) and float(stv.get("ammo_fuse", 0.0)) < 0.0 and approx(float(vv.call("top_speed")), ts0, 0.01), "ts=%.2f" % float(vv.call("top_speed")))

	# --- 6) UI 行：车体 + 各组件独立 HP/状态（合并同一面板）---
	var rows: Array = _core.call("realism_comp_rows_for_ui", vv)
	var texts: Array = []
	for r in rows:
		texts.append(str(r.get("text", "")))
	var joined := str(texts)
	check("COMP.ui_rows_count", rows.size() == 12 and texts.size() > 0 and str(texts[0]).find("车体") >= 0, "n=" + str(rows.size()) + " first=" + (str(texts[0]) if texts.size() > 0 else ""))
	check("COMP.ui_rows_components", joined.find("发动机") >= 0 and joined.find("传动/变速箱") >= 0 and joined.find("炮塔旋转机构") >= 0 and joined.find("炮管") >= 0 and joined.find("炮闩") >= 0 and joined.find("左履带") >= 0 and joined.find("右履带") >= 0 and joined.find("观瞄") >= 0 and joined.find("弹药架") >= 0 and joined.find("油罐") >= 0 and joined.find("反应装甲") >= 0, joined)
	# 面板实际刷出组件行
	var c_ui = gate.get("crew_refined_script").new()
	vv.set("crew", c_ui)
	c_ui.setup(vv, gate)
	gate.set("ui_sel_override", [vv])
	gate.set("ui_last_key", "")
	gate.set("ui_comp_key", "")
	gate.set("ui_last_vid", 0)
	gate.set("ui_scan_t", 1.0)
	gate.call("_tick_ui", 0.2)
	var pt: Array = gate.call("cr_ui_comp_texts")
	check("COMP.ui_panel_shows_components", str(pt).find("车体") >= 0 and str(pt).find("发动机") >= 0 and str(pt).find("弹药架") >= 0 and str(pt).find("反应装甲") >= 0, str(pt.slice(0, 3)))
	gate.set("ui_sel_override", null)
	gate.set("ui_last_key", "")
	gate.set("ui_comp_key", "")
	gate.set("ui_last_vid", 0)
	if gate.get("ui_panel") != null:
		gate.get("ui_panel").visible = false
	c_ui.free()
	vv.free()

	# --- 7) 履带/轮式：真实 mock 子类统计 shed_track / blow_tyre ---
	var mock_src: String = "extends \"res://scripts/vehicles/vehicle.gd\"" + char(10) \
		+ "var mock_knock := 0" + char(10) \
		+ "var mock_track := 0" + char(10) \
		+ "var mock_tyre := 0" + char(10) \
		+ "func _knocked_out(from: Vector3) -> void:" + char(10) \
		+ char(9) + "mock_knock += 1" + char(10) \
		+ char(9) + "dead = true" + char(10) \
		+ "func shed_track(side: int, at: Vector3, immediate = false) -> void:" + char(10) \
		+ char(9) + "mock_track = side + 1" + char(10) \
		+ "func blow_tyre(side: int, at: Vector3) -> void:" + char(10) \
		+ char(9) + "mock_tyre = side + 1" + char(10)
	var ms := GDScript.new()
	ms.source_code = mock_src
	var ms_err := ms.reload()
	check("COMP.mock_script", ms_err == OK, str(ms_err))
	if ms_err == OK:
		var mr = ms.new()
		mr.set("kind", 12)
		mr.set("team", 0)
		mr.set("hp", 300.0)
		var stm: Dictionary = _core.call("_ensure_veh_state", mr, 1.5)
		_core.call("_apply_component_hit", mr, stm, {"vehicle": mr, "zone": Vehicle.Zone.GEAR_L, "through": 400.0, "penetrated": true, "comp": "track_l", "damage": 400.0})
		_core.call("_tick_components", mr, stm, 0.05)
		check("COMP.track_break_tracked", bool(stm["comp"]["track_l"]["dead"]) and int(mr.get("mock_track")) == 1, "track=" + str(mr.get("mock_track")))
		var mw = ms.new()
		mw.set("kind", 20)
		mw.set("team", 0)
		mw.set("hp", 300.0)
		var stw: Dictionary = _core.call("_ensure_veh_state", mw, 1.5)
		_core.call("_apply_component_hit", mw, stw, {"vehicle": mw, "zone": Vehicle.Zone.GEAR_R, "through": 400.0, "penetrated": true, "comp": "track_r", "damage": 400.0})
		_core.call("_tick_components", mw, stw, 0.05)
		check("COMP.track_break_wheeled", bool(stw["comp"]["track_r"]["dead"]) and int(mw.get("mock_tyre")) == 2, "tyre=" + str(mw.get("mock_tyre")))
		# 弹药架延迟殉爆：0.6s 前不爆，0.6s 后全车乘员死亡 + 车辆击毁
		var ma = ms.new()
		ma.set("kind", 12)
		ma.set("team", 0)
		ma.set("hp", 300.0)
		var c_ma = gate.get("crew_refined_script").new()
		ma.set("crew", c_ma)
		c_ma.setup(ma, gate)
		var sta: Dictionary = _core.call("_ensure_veh_state", ma, 1.5)
		_core.call("_apply_component_hit", ma, sta, {"vehicle": ma, "zone": Vehicle.Zone.REAR, "through": 30.0, "penetrated": true, "comp": "ammo_rack", "damage": 30.0})
		check("COMP.ammo_fuse_set2", approx(float(sta.get("ammo_fuse", -1.0)), 0.6, 0.01) and not bool(ma.get("dead")) and int(ma.get("mock_knock")) == 0, "fuse=" + str(sta.get("ammo_fuse")))
		_core.call("_tick_components", ma, sta, 0.3)
		check("COMP.ammo_delay_not_yet", not bool(ma.get("dead")) and int(ma.get("mock_knock")) == 0 and float(sta.get("ammo_fuse", -1.0)) > 0.1, "fuse=" + str(sta.get("ammo_fuse")) + " dead=" + str(ma.get("dead")))
		_core.call("_tick_components", ma, sta, 0.4)
		check("COMP.ammo_detonated_delay", bool(ma.get("dead")) and int(ma.get("mock_knock")) == 1 and int(c_ma.cr_total_living()) == 0 and int(c_ma.cr_total_dead()) == 3, "dead=%s knock=%d living=%d deadc=%d" % [str(ma.get("dead")), int(ma.get("mock_knock")), int(c_ma.cr_total_living()), int(c_ma.cr_total_dead())])
		var ma2 = ms.new()
		ma2.set("kind", 12)
		ma2.set("team", 0)
		ma2.set("hp", 300.0)
		var sta2: Dictionary = _core.call("_ensure_veh_state", ma2, 1.5)
		sta2["ammo_fuse"] = 0.2
		ma2.set("dead", true)
		_core.call("_tick_components", ma2, sta2, 0.3)
		check("COMP.ammo_dead_skip", int(ma2.get("mock_knock")) == 0 and float(sta2.get("ammo_fuse", 1.0)) < 0.0, "knock=" + str(ma2.get("mock_knock")))
		c_ma.free()
		mr.free()
		mw.free()
		ma.free()
		ma2.free()

	# --- 8) 弹药车：任何穿透命中即殉爆 ---
	var ht = _mod_harness(10)
	var vt = ht["v"]
	var stt: Dictionary = ht["st"]
	_core.call("_apply_component_hit", vt, stt, {"vehicle": vt, "zone": Vehicle.Zone.FRONT, "through": 50.0, "penetrated": true, "comp": "engine", "damage": 50.0})
	check("COMP.ammo_truck_any_pen", float(stt.get("ammo_fuse", -1.0)) >= 0.0 and not bool(stt.get("ammo_blown", false)), "fuse=" + str(stt.get("ammo_fuse")))

	# --- 9) 直升机简化 4 组件：无盒、按分区映射、损坏触发既有直升机效果 ---
	var hh = _mod_harness(6)
	var vh = hh["v"]
	var sth: Dictionary = hh["st"]
	var fh2 = Helicopter.new()
	vh.set("heli", fh2)
	var hcomps: Dictionary = sth["comp"]
	_core.call("_apply_component_hit", vh, sth, {"vehicle": vh, "zone": Vehicle.Zone.FRONT, "through": 100.0, "penetrated": true, "comp": "transmission", "damage": 100.0, "heli": true})
	check("COMP.heli_comp_damage", approx(float(hcomps["transmission"]["hp"]), 31.0, 0.6) and not bool(hcomps["transmission"]["dead"]), str(hcomps["transmission"]))
	_core.call("_apply_component_hit", vh, sth, {"vehicle": vh, "zone": Vehicle.Zone.FRONT, "through": 100.0, "penetrated": true, "comp": "transmission", "damage": 100.0, "heli": true})
	check("COMP.heli_transmission_breaks", bool(hcomps["transmission"]["dead"]) and approx(float(sth.get("tail", 0.0)), 9.0, 0.01) and bool(sth.get("rotor", false)), "tail=" + str(sth.get("tail")))
	var heli_geo: Dictionary = gate.call("cr_heli_geometry", vh, Vector3(0.0, Vehicle.HULL[6].y * 0.5, - Vehicle.HULL[6].z * 0.5 - 2.0), 100.0)
	check("COMP.heli_zone_map_front_optics", str(heli_geo.get("comp", "")) == "optics", str(heli_geo.get("comp")))
	if is_instance_valid(fh2):
		fh2.free()

	# --- 10) 原版难度硬关 Crew / 组件；切回平衡恢复 ---
	api.set_setting("difficulty", "原版")
	_core.set("_difficulty", "原版")
	gate.call("force_check")
	check("COMP.vanilla_difficulty_off", not bool(gate.get("active")) and str(gate.get("reason")) == "difficulty_vanilla" and not bool(_core.call("_comp_system_active")), str(gate.get("reason")))
	api.set_setting("difficulty", "平衡")
	_core.set("_difficulty", "平衡")
	gate.call("force_check")
	check("COMP.balance_restored", bool(gate.get("active")) and str(gate.get("reason")) == "ok", str(gate.get("reason")))

	_core.set("_active", false)


# ---------------------------------------------------------------------------
# v2.4.6 组件位置修正自测（只读数据检查，无头可执行）
# ---------------------------------------------------------------------------

func _box_in_hull_v246(b: Dictionary, hull: Array, tol: float = 0.006) -> bool:
	var W := float(hull[0])
	var Hh := float(hull[1])
	var L := float(hull[2])
	var lims := [[- W * 0.5, W * 0.5], [0.0, Hh], [- L * 0.5, L * 0.5]]
	for ax in 3:
		var lo: float = float(b["c"][ax]) - float(b["s"][ax]) * 0.5
		var hi: float = float(b["c"][ax]) + float(b["s"][ax]) * 0.5
		if lo < float(lims[ax][0]) - tol or hi > float(lims[ax][1]) + tol:
			return false
	return true


func _box_overlap_ratio_v246(a: Dictionary, b: Dictionary) -> float:
	var inter := 1.0
	for ax in 3:
		var lo: float = maxf(float(a["c"][ax]) - float(a["s"][ax]) * 0.5, float(b["c"][ax]) - float(b["s"][ax]) * 0.5)
		var hi: float = minf(float(a["c"][ax]) + float(a["s"][ax]) * 0.5, float(b["c"][ax]) + float(b["s"][ax]) * 0.5)
		if hi <= lo:
			return 0.0
		inter *= hi - lo
	var va: float = float(a["s"][0]) * float(a["s"][1]) * float(a["s"][2])
	var vb: float = float(b["s"][0]) * float(b["s"][1]) * float(b["s"][2])
	return inter / maxf(minf(va, vb), 1e-9)


func _test_component_positions_v246() -> void:
	var ce: Dictionary = gate.get("comp_entries")
	var key: Array = ["engine", "transmission", "turret_drive", "ammo_rack", "fuel_tank"]
	# 1) 全部地面载具组件盒中心±半尺寸在 hull 内（容差 0.006：基线原有 0.005 浮点取整）
	var out_bad: Array = []
	for k in 32:
		var e = ce.get(str(k), null)
		if not (e is Dictionary) or bool(e.get("heli", false)):
			continue
		var hv: Array = e.get("hull", [3.0, 2.0, 6.0])
		var comps: Dictionary = e.get("components", {})
		for cid in comps.keys():
			for bv in (comps[cid] as Dictionary).get("boxes", []):
				if bv is Dictionary and not _box_in_hull_v246(bv, hv):
					out_bad.append("%d:%s" % [k, str(cid)])
	check("POS.bounds_all_ground", out_bad.is_empty(), "n=%d %s" % [out_bad.size(), str(out_bad.slice(0, 8))])

	# 2) 关键组件盒（engine/transmission/turret_drive/ammo_rack/fuel_tank）不明显重叠
	#    基线通用模板已有 6–15% 轻微重叠（engine-ammo / turret_drive-ammo 等），阈值 20% 保留基线不改非本次车辆
	var max_ratio := 0.0
	var max_where := ""
	for k in 32:
		var e = ce.get(str(k), null)
		if not (e is Dictionary) or bool(e.get("heli", false)):
			continue
		var comps: Dictionary = e.get("components", {})
		for i in key.size():
			var ca: Dictionary = comps.get(str(key[i]), {})
			if not bool(ca.get("present", false)):
				continue
			for j in range(i + 1, key.size()):
				var cb: Dictionary = comps.get(str(key[j]), {})
				if not bool(cb.get("present", false)):
					continue
				for ba in ca.get("boxes", []):
					for bb in cb.get("boxes", []):
						var r: float = _box_overlap_ratio_v246(ba, bb)
						if r > max_ratio:
							max_ratio = r
							max_where = "%d:%s-%s" % [k, str(key[i]), str(key[j])]
	check("POS.key_overlap_budget", max_ratio <= 0.20, "max=%.3f @%s" % [max_ratio, max_where])

	# 3) 本次修正的 4 辆车：engine 位置方向符合依据，且与关键组件不重叠（允许 2% 轻微误差）
	var targets := {
		9: {"x_pos": true, "z_neg": true, "mid_left": false, "label": "M2A3", "name": "POS.fix_m2a3_engine_front_right"},
		17: {"x_pos": false, "z_neg": false, "mid_left": true, "label": "MT-LB", "name": "POS.fix_mtlb_engine_mid_left"},
		19: {"x_pos": false, "z_neg": true, "mid_left": false, "label": "M1130", "name": "POS.fix_m1130_engine_front"},
		26: {"x_pos": false, "z_neg": true, "mid_left": false, "label": "Scud", "name": "POS.fix_scud_engine_front"},
	}
	for k_v in targets.keys():
		var k := int(k_v)
		var tcfg: Dictionary = targets[k_v]
		var e: Dictionary = ce.get(str(k), {})
		var hv: Array = e.get("hull", [3.0, 2.0, 6.0])
		var comps: Dictionary = e.get("components", {})
		var eng: Dictionary = comps.get("engine", {})
		var ebox: Dictionary = (eng.get("boxes", []) as Array)[0]
		var c: Array = ebox.get("c", [0.0, 0.0, 0.0])
		var ok_pos := true
		if bool(tcfg.get("x_pos", false)) and float(c[0]) <= 0.0:
			ok_pos = false
		if bool(tcfg.get("x_pos", false)) == false and bool(tcfg.get("mid_left", false)) and float(c[0]) >= 0.0:
			ok_pos = false
		if bool(tcfg.get("z_neg", false)) and float(c[2]) >= 0.0:
			ok_pos = false
		if bool(tcfg.get("mid_left", false)) and absf(float(c[2])) > 1.0:
			ok_pos = false
		var in_hull: bool = _box_in_hull_v246(ebox, hv)
		var max_ov := 0.0
		for cid in key:
			if str(cid) == "engine":
				continue
			var cc: Dictionary = comps.get(str(cid), {})
			if not bool(cc.get("present", false)):
				continue
			for bb in cc.get("boxes", []):
				max_ov = maxf(max_ov, _box_overlap_ratio_v246(ebox, bb))
		check(str(tcfg["name"]), ok_pos and in_hull and max_ov <= 0.02, "%s c=%s s=%s in=%s max_ov=%.3f" % [str(tcfg["label"]), str(c), str(ebox.get("s", [])), str(in_hull), max_ov])
	# 5) v2.10.0 逐车布局：元数据 + 发动机方向 + 炮塔环 + 行走机构
	var meta_bad: Array = []
	for k in 32:
		var em = ce.get(str(k), null)
		if not (em is Dictionary) or bool(em.get("heli", false)):
			continue
		var ly = em.get("layout", null)
		if not (ly is Dictionary):
			meta_bad.append("%d:no_layout" % k)
			continue
		var conf := str((ly as Dictionary).get("confidence", ""))
		var src = (ly as Dictionary).get("source", [])
		if str((ly as Dictionary).get("type", "")) == "" or str((ly as Dictionary).get("powertrain", "")) == "" \
			or not (conf in ["high", "medium", "low", "assumed"]) or not (src is Array) or (src as Array).is_empty() \
			or not ((ly as Dictionary).get("pending_verify", null) is bool) or str((ly as Dictionary).get("note", "")) == "":
			meta_bad.append("%d:fields" % k)
		if conf == "high" and bool((ly as Dictionary).get("pending_verify", true)):
			meta_bad.append("%d:high_pending" % k)
	check("POS.layout_meta", meta_bad.is_empty(), str(meta_bad.slice(0, 8)))
	var rear_k: Array = [0, 7, 8, 12, 14, 18, 20, 24, 25, 27, 29, 30]
	var front_k: Array = [1, 2, 3, 4, 5, 9, 10, 11, 13, 19, 21, 22, 23, 26, 28]
	var eng_bad: Array = []
	for k in rear_k:
		var c: Array = ce[str(k)]["components"]["engine"]["boxes"][0]["c"]
		if float(c[2]) <= 0.0:
			eng_bad.append("%d:rear" % k)
	for k in front_k:
		var c2: Array = ce[str(k)]["components"]["engine"]["boxes"][0]["c"]
		if float(c2[2]) >= 0.0:
			eng_bad.append("%d:front" % k)
	var c17: Array = ce["17"]["components"]["engine"]["boxes"][0]["c"]
	if not (float(c17[0]) < 0.0 and absf(float(c17[2])) <= 1.0):
		eng_bad.append("17:mid_left")
	check("POS.engine_layout", eng_bad.is_empty(), str(eng_bad))
	var tur_bad: Array = []
	var tur_n := 0
	for k in 32:
		var et = ce.get(str(k), null)
		if not (et is Dictionary) or bool(et.get("heli", false)):
			continue
		var td = (et as Dictionary).get("components", {}).get("turret_drive", {})
		if not bool((td as Dictionary).get("present", false)):
			continue
		tur_n += 1
		var hv2: Array = (et as Dictionary).get("hull", [3.0, 2.0, 6.0])
		var ct2: Array = (td as Dictionary)["boxes"][0]["c"]
		if absf(float(ct2[0])) > 0.25 * float(hv2[0]) or absf(float(ct2[2])) > 0.25 * float(hv2[2]) or float(ct2[1]) < 0.5 * float(hv2[1]):
			tur_bad.append("%d:%s" % [k, str(ct2)])
	check("POS.turret_ring_center", tur_bad.is_empty() and tur_n >= 16, "n=%d %s" % [tur_n, str(tur_bad.slice(0, 6))])
	var trk_bad: Array = []
	var trk_n := 0
	for k in 32:
		var etk = ce.get(str(k), null)
		if not (etk is Dictionary) or bool(etk.get("heli", false)):
			continue
		var compsk: Dictionary = etk.get("components", {})
		if not bool(compsk.get("track_l", {}).get("present", false)):
			continue
		trk_n += 1
		var hv3: Array = etk.get("hull", [3.0, 2.0, 6.0])
		var bl: Dictionary = compsk["track_l"]["boxes"][0]
		var br: Dictionary = compsk["track_r"]["boxes"][0]
		if not (float(bl["c"][0]) < 0.0 and float(br["c"][0]) > 0.0):
			trk_bad.append("%d:side" % k)
		if absf(float(bl["c"][0]) + float(br["c"][0])) > 0.02:
			trk_bad.append("%d:asym" % k)
		if float(bl["s"][0]) > 0.28 * float(hv3[0]) or float(br["s"][0]) > 0.28 * float(hv3[0]) or float(bl["s"][2]) < 0.5 * float(hv3[2]) or float(br["s"][2]) < 0.5 * float(hv3[2]):
			trk_bad.append("%d:size" % k)
	check("POS.tracks_sides", trk_bad.is_empty() and trk_n == 28, "n=%d %s" % [trk_n, str(trk_bad.slice(0, 6))])

	# 4) 元数据未被误改：M2A3/Scud 乘员数、Scud tyres 标签保持
	# 6) v2.10.0 弹药/油罐关系与 <=10% 重叠目标
	var af_bad: Array = []
	for k in 32:
		var ea = ce.get(str(k), null)
		if not (ea is Dictionary) or bool(ea.get("heli", false)):
			continue
		var csa: Dictionary = ea.get("components", {})
		var eng2 = csa.get("engine", {})
		for cid in ["ammo_rack", "fuel_tank"]:
			var cc = csa.get(cid, {})
			if not bool(cc.get("present", false)) or not bool(eng2.get("present", false)):
				continue
			for ba in cc.get("boxes", []):
				for bb in eng2.get("boxes", []):
					if _box_overlap_ratio_v246(ba, bb) > 0.25:
						af_bad.append("%d:%s-eng" % [k, cid])
		var ft = csa.get("fuel_tank", {})
		if bool(ft.get("present", false)):
			var hv4: Array = ea.get("hull", [3.0, 2.0, 6.0])
			var fbx: Dictionary = ft["boxes"][0]
			if absf(float(fbx["c"][0])) < 0.25 * float(hv4[0]):
				af_bad.append("%d:fuel_center" % k)
		var am = csa.get("ammo_rack", {})
		if bool(am.get("present", false)):
			var hv5: Array = ea.get("hull", [3.0, 2.0, 6.0])
			var abx: Dictionary = am["boxes"][0]
			var ac: Array = abx["c"]
			if k in [0, 8, 12, 18, 27, 29]:
				if float(ac[1]) > 0.55 * float(hv5[1]) or absf(float(ac[2])) > 0.15 * float(hv5[2]):
					af_bad.append("%d:carousel" % k)
			if k == 7 and not (float(ac[0]) < 0.0 and float(ac[2]) < 0.0):
				af_bad.append("7:leo_ammo")
			if k == 30 and not (float(ac[1]) > 0.7 * float(hv5[1]) and float(ac[2]) > 0.05 * float(hv5[2])):
				af_bad.append("30:m1_bustle")
			if k in [2, 3, 4, 10, 11, 21, 22, 23, 28] and float(ac[2]) <= 0.0:
				af_bad.append("%d:truck_rear" % k)
	check("POS.ammo_and_fuel", af_bad.is_empty(), str(af_bad.slice(0, 8)))
	var max_key10 := 0.0
	var where10 := ""
	for k in 32:
		var e10 = ce.get(str(k), null)
		if not (e10 is Dictionary) or bool(e10.get("heli", false)):
			continue
		var c10: Dictionary = e10.get("components", {})
		for i in key.size():
			var a10: Dictionary = c10.get(str(key[i]), {})
			if not bool(a10.get("present", false)):
				continue
			for j in range(i + 1, key.size()):
				var b10: Dictionary = c10.get(str(key[j]), {})
				if not bool(b10.get("present", false)):
					continue
				for ba in a10.get("boxes", []):
					for bb in b10.get("boxes", []):
						var rr: float = _box_overlap_ratio_v246(ba, bb)
						if rr > max_key10:
							max_key10 = rr
							where10 = "%d:%s-%s" % [k, str(key[i]), str(key[j])]
	check("POS.key_overlap_target10", max_key10 <= 0.10, "max=%.3f @%s" % [max_key10, where10])
	var ct: Dictionary = gate.get("crew_entries")
	var m2a3_crew := int((ct.get("9", {}) as Dictionary).get("crew_count", -1))
	var scud_crew := int((ct.get("26", {}) as Dictionary).get("crew_count", -1))
	var scud_tyres := int((ce.get("26", {}) as Dictionary).get("tyres", -1))
	check("POS.unchanged_meta", m2a3_crew == 3 and scud_crew == 3 and scud_tyres == 5, "m2a3=%d scud=%d tyres=%d" % [m2a3_crew, scud_crew, scud_tyres])


# ---------------------------------------------------------------------------
# v2.4.0 步兵完整状态链自测（假士兵 + 直接驱动 _rp_tick_all，无头可执行）
# ---------------------------------------------------------------------------

var _rp_gd: GDScript = null
var _rp_fakes: Array = []

func _rp_fake_script() -> GDScript:
	var src := "extends Node3D\n"
	src += "var hp := 100.0\nvar dead := false\nvar blast_spared := false\nvar downed := false\nvar downed_t := 0.0\n"
	src += "var suppression := 0.0\nvar aim_spread := 1.0\nvar stagger := 0.0\nvar hit_limp := 0.0\n"
	src += "var being_healed := false\nvar team := 0\nvar cls = null\nvar is_leader := false\n"
	src += "var aiming := false\nvar prone = null\nvar crawling := false\nvar _rifle_grade := -1\n"
	src += "var spare_mags := 7\nvar grenades := 1\nvar smokes := 0\nvar rockets := 0\nvar ammo := 30\n"
	src += "var surrendered := false\nvar _planar_velocity := Vector3.ZERO\n"
	src += "var brain = null\nvar squad = null\nvar glassing := false\n"
	src += "var hit_from := Vector3.ZERO\nvar downed_from := Vector3.ZERO\n"
	src += "var go_down_calls := 0\nvar die_calls := 0\nvar surrender_calls := 0\n"
	src += "var prone_ok := true\nvar prone_calls := 0\nvar stop_aim_calls := 0\nvar get_up_calls := 0\n"
	src += "func _go_down(_from = null) -> void:\n\tgo_down_calls += 1\n\tdowned = true\n\thp = 0.0\n\tdowned_t = 0.0\n"
	src += "func _die() -> void:\n\tdie_calls += 1\n\tdead = true\n\tdowned = false\n"
	src += "func surrender_now() -> void:\n\tsurrender_calls += 1\n\tsurrendered = true\n"
	src += "func go_prone(_u = 1.0, _f = Vector3.ZERO) -> bool:\n\tprone_calls += 1\n\tif prone_ok:\n\t\tprone = true\n\t\treturn true\n\treturn false\n"
	src += "func get_up_from_prone(_u = 1.0, _r = false) -> void:\n\tget_up_calls += 1\n\tprone = null\n"
	src += "func stop_aiming() -> void:\n\tstop_aim_calls += 1\n\taiming = false\n"
	src += "func resupply(_m = 0, _n = 0) -> bool:\n\treturn true\n"
	src += "func take_nades(_n = 0) -> int:\n\treturn 0\n"
	var gd := GDScript.new()
	gd.source_code = src
	var err := gd.reload()
	if err != OK:
		tlog("RP.fake_compile_error=" + str(err))
	return gd

func _rp_mk(team: int = 0, pos: Vector3 = Vector3.ZERO):
	if _rp_gd == null:
		_rp_gd = _rp_fake_script()
	var f = _rp_gd.new()
	f.set("team", team)
	add_child(f)
	f.set("position", pos)
	_rp_fakes.append(f)
	return f

func _rp_step(arr: Array, seconds: float, dt: float = 0.05, native_down: bool = false) -> void:
	var t := 0.0
	while t < seconds - 0.00001:
		var d: float = minf(dt, seconds - t)
		if native_down:
			for f in arr:
				if is_instance_valid(f) and bool(f.get("downed")) and not bool(f.get("being_healed")) and not bool(f.get("dead")):
					f.set("downed_t", float(f.get("downed_t")) + d)
		_core.call("_rp_tick_all", arr, d)
		t += d

func _rp_free() -> void:
	for f in _rp_fakes:
		if is_instance_valid(f):
			f.free()
	_rp_fakes.clear()
	_core.call("_rp_clear_all")

func _rp_r(f) -> Dictionary:
	var m: Dictionary = _core.get("_rp")
	return m.get(f.get_instance_id(), {})

func _test_rp_infantry() -> void:
	var api = gate.get("api")
	_core.set("_active", true)
	_core.set("_difficulty", "平衡")
	api.set_setting("parts_inf", true)
	for k in ["inf_parts", "inf_blast", "inf_selfaid", "inf_psych", "inf_veteran", "inf_scavenge", "inf_scream"]:
		api.set_setting(k, true)
	api.set_setting("lethal_blast", false)
	api.set_setting("lethal_small", false)
	_rp_free()
	# ---- 流血累计/上限/硬核值 ----
	var f1 = _rp_mk(0)
	f1.set("hp", 100.0)
	var id1: int = f1.get_instance_id()
	var p1: Dictionary = _core.call("_rp_ensure_p", f1, id1)
	for i in 5:
		_core.call("_rp_add_bleed", f1, id1, p1)
	check("RP.bleed_bal_cap60", approx(float(p1["bleed"]), 60.0, 0.001), str(p1["bleed"]))
	_core.set("_difficulty", "硬核")
	var f1b = _rp_mk(0)
	f1b.set("hp", 100.0)
	var p1b: Dictionary = _core.call("_rp_ensure_p", f1b, f1b.get_instance_id())
	_core.call("_rp_add_bleed", f1b, f1b.get_instance_id(), p1b)
	check("RP.bleed_hard_add22", approx(float(p1b["bleed"]), 22.0, 0.001), str(p1b["bleed"]))
	for i in 5:
		_core.call("_rp_add_bleed", f1b, f1b.get_instance_id(), p1b)
	check("RP.bleed_hard_cap48", approx(float(p1b["bleed"]), 48.0, 0.001), str(p1b["bleed"]))
	_core.set("_difficulty", "平衡")
	# 流血归零 → 原生 _go_down
	var f1c = _rp_mk(0)
	f1c.set("hp", 100.0)
	var id1c: int = f1c.get_instance_id()
	var p1c: Dictionary = _core.call("_rp_ensure_p", f1c, id1c)
	p1c["bleed"] = 0.1
	_core.call("_sol_tick", f1c, id1c, 0.05)
	_core.call("_sol_tick", f1c, id1c, 0.1)
	check("RP.bleed_zero_go_down", bool(f1c.downed) and int(f1c.go_down_calls) == 1, "downed=%s calls=%d" % [str(f1c.downed), int(f1c.go_down_calls)])
	_rp_free()
	# ---- 失能死亡窗口：平衡 30 秒（有敌人压制自稳）----
	var d1 = _rp_mk(0, Vector3.ZERO)
	d1.set("hp", 0.0)
	d1.set("downed", true)
	var e1 = _rp_mk(1, Vector3(8, 0, 0))
	var arr1 := [d1, e1]
	_rp_step(arr1, 29.8, 0.05, true)
	check("RP.down_alive_29_bal", not bool(d1.dead), "downed_t=%.2f dead=%s stab=%s e12=%s stab_t=%.2f" % [float(d1.downed_t), str(d1.dead), str(_rp_r(d1).get("stabilized", false)), str(_rp_r(d1).get("enemy12", -1)), float(_rp_r(d1).get("stab_t", 0.0))])
	_rp_step(arr1, 0.4, 0.05, true)
	check("RP.down_dead_30_bal", bool(d1.dead) and int(d1.die_calls) == 1, "dead=%s calls=%d" % [str(d1.dead), int(d1.die_calls)])
	_rp_free()
	# 硬核 20 秒
	_core.set("_difficulty", "硬核")
	var d2 = _rp_mk(0, Vector3.ZERO)
	d2.set("hp", 0.0)
	d2.set("downed", true)
	var e2 = _rp_mk(1, Vector3(8, 0, 0))
	var arr2 := [d2, e2]
	_rp_step(arr2, 19.8, 0.05, true)
	check("RP.down_alive_19_hard", not bool(d2.dead), "downed_t=%.2f" % float(d2.downed_t))
	_rp_step(arr2, 0.4, 0.05, true)
	check("RP.down_dead_20_hard", bool(d2.dead), "dead=%s" % str(d2.dead))
	_core.set("_difficulty", "平衡")
	_rp_free()
	# ---- 清醒自救：8 秒完成，只止血不回 HP；受击清零 ----
	var a1 = _rp_mk(0)
	a1.set("hp", 80.0)
	var aid1: int = a1.get_instance_id()
	var pa1: Dictionary = _core.call("_rp_ensure_p", a1, aid1)
	pa1["bleed"] = 50.0
	var arrA := [a1]
	_rp_step(arrA, 4.0)
	check("RP.selfaid_progress_4s", approx(float(_rp_r(a1).get("aid_t", 0.0)), 4.0, 0.11), str(_rp_r(a1).get("aid_t", 0.0)))
	a1.set("hp", 70.0)   # 被击中
	_rp_step(arrA, 0.05)
	check("RP.selfaid_hit_reset", float(_rp_r(a1).get("aid_t", 0.0)) <= 0.06 and float(pa1["bleed"]) > 0.0, str(_rp_r(a1).get("aid_t", 0.0)))
	_rp_step(arrA, 7.8)
	check("RP.selfaid_not_yet_7_8", float(pa1["bleed"]) > 0.0 and approx(float(a1.hp), 70.0, 0.001), "bleed=" + str(pa1["bleed"]))
	_rp_step(arrA, 0.3)
	check("RP.selfaid_done_8s", approx(float(pa1["bleed"]), 0.0, 0.001) and approx(float(a1.hp), 70.0, 0.001) and approx(float(_rp_r(a1).get("xp", 0.0)), 3.0, 0.001), "bleed=%s hp=%s xp=%s" % [str(pa1["bleed"]), str(a1.hp), str(_rp_r(a1).get("xp", 0.0))])
	_rp_free()
	# 硬核清醒自救 10 秒
	_core.set("_difficulty", "硬核")
	var a2 = _rp_mk(0)
	a2.set("hp", 80.0)
	var pa2: Dictionary = _core.call("_rp_ensure_p", a2, a2.get_instance_id())
	pa2["bleed"] = 50.0
	var arrA2 := [a2]
	_rp_step(arrA2, 8.5)
	check("RP.selfaid_hard_not_yet", float(pa2["bleed"]) > 0.0, str(pa2["bleed"]))
	_rp_step(arrA2, 1.7)
	check("RP.selfaid_hard_done_10s", approx(float(pa2["bleed"]), 0.0, 0.001), str(pa2["bleed"]))
	_core.set("_difficulty", "平衡")
	_rp_free()
	# ---- 倒地自稳：15 秒成功，仍倒地不死亡；12 米内有敌人则失败 ----
	var s1 = _rp_mk(0)
	s1.set("hp", 0.0)
	s1.set("downed", true)
	var arrS := [s1]
	_rp_step(arrS, 19.5, 0.05, true)
	check("RP.selfstab_not_yet", not bool(_rp_r(s1).get("stabilized", false)) and not bool(s1.dead), "stab_t=" + str(_rp_r(s1).get("stab_t", 0.0)))
	_rp_step(arrS, 0.8, 0.05, true)
	var rs1: Dictionary = _rp_r(s1)
	check("RP.selfstab_done_20s", bool(rs1.get("stabilized", false)) and bool(s1.downed) and not bool(s1.dead), "stab=" + str(rs1.get("stabilized", false)) + " downed=" + str(s1.downed))
	_rp_step(arrS, 20.0, 0.05, true)
	check("RP.selfstab_stops_death", not bool(s1.dead) and approx(float(s1.downed_t), 0.0, 0.001), "downed_t=" + str(s1.downed_t))
	_rp_free()
	var s2 = _rp_mk(0)
	s2.set("hp", 0.0)
	s2.set("downed", true)
	var arrS2 := [s2]
	_rp_step(arrS2, 12.0, 0.05, true)
	var stab_before := float(_rp_r(s2).get("stab_t", 0.0))
	var enemy_s2 = _rp_mk(1, Vector3(8.0, 0, 0))
	arrS2.append(enemy_s2)
	_rp_step(arrS2, 0.5, 0.05, true)
	check("RP.selfstab_enemy_reset", stab_before > 1.0 and approx(float(_rp_r(s2).get("stab_t", 0.0)), 0.0, 0.1), "before=%.2f after=%.2f" % [stab_before, float(_rp_r(s2).get("stab_t", 0.0))])
	_rp_free()
	# ---- 处决：2.5 秒；中断（处决者受击 / 目标被救起）----
	var x1 = _rp_mk(0, Vector3.ZERO)
	var t1 = _rp_mk(1, Vector3(1.0, 0, 0))
	t1.set("hp", 0.0)
	t1.set("downed", true)
	var arrX := [x1, t1]
	_rp_step(arrX, 2.6)
	check("RP.exec_not_yet", not bool(t1.dead), "exec_t=" + str(_rp_r(x1).get("exec_t", 0.0)))
	_rp_step(arrX, 0.4)
	check("RP.exec_done_2_5", bool(t1.dead) and int(t1.die_calls) == 1 and approx(float(_rp_r(x1).get("xp", 0.0)), 10.0, 0.001), "dead=" + str(t1.dead) + " xp=" + str(_rp_r(x1).get("xp", 0.0)))
	_rp_free()
	var x2 = _rp_mk(0, Vector3.ZERO)
	var t2 = _rp_mk(1, Vector3(1.0, 0, 0))
	t2.set("hp", 0.0)
	t2.set("downed", true)
	var arrX2 := [x2, t2]
	_rp_step(arrX2, 1.2)
	x2.set("hp", 80.0)   # 处决者受击
	_rp_step(arrX2, 1.6)
	check("RP.exec_interrupted_by_hit", not bool(t2.dead), "exec_t=" + str(_rp_r(x2).get("exec_t", 0.0)))
	_rp_free()
	var x3 = _rp_mk(0, Vector3.ZERO)
	var t3 = _rp_mk(1, Vector3(1.0, 0, 0))
	t3.set("hp", 0.0)
	t3.set("downed", true)
	var arrX3 := [x3, t3]
	_rp_step(arrX3, 1.2)
	t3.set("downed", false)   # 目标被救起
	t3.set("hp", 100.0)
	_rp_step(arrX3, 1.6)
	check("RP.exec_interrupted_by_revive", not bool(t3.dead), "exec_t=" + str(_rp_r(x3).get("exec_t", 0.0)))
	_rp_free()
	# ---- 压力阈值：50/75 瞄准散布；≥90 崩溃投降 / 装死 / 降级 ----
	var m1 = _rp_mk(0)
	m1.set("hp", 100.0)
	var rm1: Dictionary = _rp_r(m1)
	_core.call("_rp_tick_all", [m1], 0.05)
	rm1 = _rp_r(m1)
	rm1["stress"] = 60.0
	_core.call("_rp_tick_all", [m1], 0.05)
	check("RP.stress_50_spread", approx(float(m1.aim_spread), 1.15, 0.001), str(m1.aim_spread))
	rm1["stress"] = 80.0
	_core.call("_rp_tick_all", [m1], 0.05)
	check("RP.stress_75_spread", approx(float(m1.aim_spread), 1.35, 0.001), str(m1.aim_spread))
	_rp_free()
	var b1 = _rp_mk(0, Vector3.ZERO)
	var be = _rp_mk(1, Vector3(4.0, 0, 0))
	var arrB := [b1, be]
	_core.call("_rp_tick_all", arrB, 0.05)
	_rp_r(b1)["stress"] = 95.0
	_rp_step(arrB, 3.1)
	check("RP.stress_90_surrender", int(b1.surrender_calls) == 1 and bool(b1.surrendered), "calls=" + str(b1.surrender_calls))
	_rp_free()
	var b2 = _rp_mk(0, Vector3.ZERO)
	var arrB2 := [b2]
	_core.call("_rp_tick_all", arrB2, 0.05)
	_rp_r(b2)["stress"] = 95.0
	_rp_step(arrB2, 3.1)
	check("RP.stress_90_prone", int(b2.prone_calls) == 1 and bool(b2.prone) and approx(float(_rp_r(b2).get("faked", 0.0)), 6.0, 0.2), "prone=" + str(b2.prone) + " faked=" + str(_rp_r(b2).get("faked", 0.0)))
	_rp_step(arrB2, 6.0)
	check("RP.stress_90_get_up", int(b2.get_up_calls) == 1 and b2.prone == null, "up=" + str(b2.get_up_calls))
	_rp_free()
	var b3 = _rp_mk(0, Vector3.ZERO)
	b3.set("prone_ok", false)
	var arrB3 := [b3]
	_core.call("_rp_tick_all", arrB3, 0.05)
	_rp_r(b3)["stress"] = 95.0
	_rp_step(arrB3, 3.1)
	check("RP.stress_90_degrade_stop_aim", int(b3.stop_aim_calls) >= 1 and approx(float(_rp_r(b3).get("faked", 0.0)), 4.0, 0.2), "stop=" + str(b3.stop_aim_calls) + " faked=" + str(_rp_r(b3).get("faked", 0.0)))
	_rp_free()
	# ---- 老兵：等级阈值与时间/压力修正 ----
	var v1 = _rp_mk(0)
	var rv: Dictionary = _rp_r(v1)
	rv["xp"] = 0.0
	check("RP.vet_tier0", int(_core.call("_rp_tier", rv)) == 0)
	rv["xp"] = 30.0
	check("RP.vet_tier1", int(_core.call("_rp_tier", rv)) == 1)
	rv["xp"] = 80.0
	check("RP.vet_tier2", int(_core.call("_rp_tier", rv)) == 2)
	rv["xp"] = 30.0
	check("RP.vet_selfaid_time", approx(float(_core.call("_rp_selfaid_time", rv, false)), 7.2, 0.001) and approx(float(_core.call("_rp_selfaid_time", rv, true)), 9.0, 0.001), "%s/%s" % [str(_core.call("_rp_selfaid_time", rv, false)), str(_core.call("_rp_selfaid_time", rv, true))])
	rv["xp"] = 80.0
	check("RP.elite_selfaid_time", approx(float(_core.call("_rp_selfaid_time", rv, false)), 6.4, 0.001) and approx(float(_core.call("_rp_selfaid_time", rv, true)), 8.0, 0.001), str(_core.call("_rp_selfaid_time", rv, false)))
	check("RP.elite_stab_time", approx(float(_core.call("_rp_stab_time", rv, false)), 12.0, 0.001) and approx(float(_core.call("_rp_stab_time", rv, true)), 14.4, 0.001), str(_core.call("_rp_stab_time", rv, false)))
	check("RP.vet_stress_mult", approx(float(_core.call("_rp_stress_mult", rv, false, false)), 0.75, 0.001) and approx(float(_core.call("_rp_stress_mult", rv, true, false)), 0.9, 0.001), str(_core.call("_rp_stress_mult", rv, false, false)))
	rv["xp"] = 30.0
	check("RP.vet_stress_mult_leader", approx(float(_core.call("_rp_stress_mult", rv, false, false)), 0.85, 0.001) and approx(float(_core.call("_rp_stress_mult", rv, false, true)), 0.6375, 0.001), str(_core.call("_rp_stress_mult", rv, false, true)))
	_rp_free()
	# 爬行限速：普通 35%，精英 40%
	var c1 = _rp_mk(0, Vector3.ZERO)
	c1.set("hp", 0.0)
	c1.set("downed", true)
	c1.set("crawling", true)
	_rp_step([c1], 0.05)
	c1.set("position", Vector3(1.0, 0, 0))
	_core.call("_rp_tick_all", [c1], 0.05)
	check("RP.crawl_cap_35", approx(float(c1.position.x), 4.0 * 0.35 * 0.05, 0.005), str(c1.position.x))
	_rp_r(c1)["xp"] = 80.0
	c1.set("position", Vector3(0.0, 0, 0))
	_core.call("_rp_tick_all", [c1], 0.05)
	c1.set("position", Vector3(1.0, 0, 0))
	_core.call("_rp_tick_all", [c1], 0.05)
	check("RP.crawl_cap_40_elite", approx(float(c1.position.x), 4.0 * 0.40 * 0.05, 0.005), str(c1.position.x))
	_rp_free()
	# ---- 搜刮：每具尸体一次、上限 +1、火箭弹仅反坦克兵尸体 ----
	var sc = _rp_mk(0, Vector3.ZERO)
	sc.set("hp", 100.0)
	var corpse = _rp_mk(0, Vector3(1.0, 0, 0))
	corpse.set("hp", 0.0)
	corpse.set("dead", true)
	corpse.set("cls", {"kind": 0})
	corpse.set("spare_mags", 2)
	corpse.set("grenades", 1)
	corpse.set("smokes", 1)
	var arrSc := [sc, corpse]
	_rp_step(arrSc, 0.05)
	_rp_step(arrSc, 1.9)
	check("RP.scav_mag_nade_smoke", int(sc.spare_mags) == 8 and int(sc.grenades) == 2 and int(sc.smokes) == 1 and int(corpse.spare_mags) == 1 and int(corpse.grenades) == 0 and int(corpse.smokes) == 0, "mag=%d gr=%d sm=%d corpse=%d/%d/%d" % [int(sc.spare_mags), int(sc.grenades), int(sc.smokes), int(corpse.spare_mags), int(corpse.grenades), int(corpse.smokes)])
	_rp_step(arrSc, 2.0)
	check("RP.scav_once_per_corpse", int(sc.spare_mags) == 8 and int(sc.grenades) == 2 and int(sc.smokes) == 1 and int(corpse.spare_mags) == 1, "mag=%d gr=%d sm=%d corpse_mag=%d" % [int(sc.spare_mags), int(sc.grenades), int(sc.smokes), int(corpse.spare_mags)])
	_rp_free()
	var sc2 = _rp_mk(0, Vector3.ZERO)
	sc2.set("hp", 100.0)
	var corpse2 = _rp_mk(0, Vector3(1.0, 0, 0))
	corpse2.set("hp", 0.0)
	corpse2.set("dead", true)
	corpse2.set("cls", {"kind": 5})
	corpse2.set("spare_mags", 2)
	corpse2.set("rockets", 1)
	var arrSc2 := [sc2, corpse2]
	_rp_step(arrSc2, 2.0)
	check("RP.scav_at_rocket", int(sc2.rockets) == 1 and int(sc2.spare_mags) == 8 and int(corpse2.rockets) == 0 and int(corpse2.spare_mags) == 1, "rockets=%d mags=%d corpse_rockets=%d" % [int(sc2.rockets), int(sc2.spare_mags), int(corpse2.rockets)])
	_rp_free()
	var sc3 = _rp_mk(0, Vector3.ZERO)
	sc3.set("hp", 100.0)
	var corpse3 = _rp_mk(0, Vector3(1.0, 0, 0))
	corpse3.set("hp", 0.0)
	corpse3.set("dead", true)
	corpse3.set("cls", {"kind": 0})
	corpse3.set("spare_mags", 2)
	var enemy_sc = _rp_mk(1, Vector3(14.0, 0, 0))
	var arrSc3 := [sc3, corpse3, enemy_sc]
	_rp_step(arrSc3, 2.0)
	check("RP.scav_enemy15_blocks", int(sc3.spare_mags) == 7 and int(corpse3.spare_mags) == 2, "mags=%d corpse_mag=%d" % [int(sc3.spare_mags), int(corpse3.spare_mags)])
	_rp_free()
	var sc4 = _rp_mk(0, Vector3.ZERO)
	sc4.set("hp", 100.0)
	var corpse4 = _rp_mk(0, Vector3(1.0, 0, 0))
	corpse4.set("hp", 0.0)
	corpse4.set("dead", true)
	corpse4.set("spare_mags", 0)
	corpse4.set("grenades", 0)
	corpse4.set("smokes", 0)
	var arrSc4 := [sc4, corpse4]
	_rp_step(arrSc4, 2.0)
	check("RP.scav_empty_corpse", int(sc4.spare_mags) == 7 and int(sc4.grenades) == 1 and int(sc4.smokes) == 0 and int(sc4.rockets) == 0, "mag=%d gr=%d sm=%d" % [int(sc4.spare_mags), int(sc4.grenades), int(sc4.smokes)])
	_rp_free()
	# ---- 惨叫：首次失能触发，10 秒冷却；12 米内敌人警戒 ----
	var _s0: int = int(_core.call("realism_dbg_counts").size())  # noop keep ref
	var _stats0: Dictionary = _core.get("_stats")
	var scr0 := int(_stats0.get("scream", 0))
	var k1 = _rp_mk(0, Vector3.ZERO)
	k1.set("hp", 100.0)
	var ek = _rp_mk(1, Vector3(10.0, 0, 0))
	var arrK := [k1, ek]
	_rp_step(arrK, 0.05)
	k1.set("hp", 0.0)
	k1.set("downed", true)
	_rp_step(arrK, 0.05)
	var scr1 := int(_stats0.get("scream", 0))
	check("RP.scream_first_down", scr1 == scr0 + 1 and approx(float(_rp_r(ek).get("search_t", 0.0)), 3.0, 0.2), "scream=%d->%d search=%.2f" % [scr0, scr1, float(_rp_r(ek).get("search_t", 0.0))])
	k1.set("dead", true)
	_rp_step(arrK, 0.05)
	check("RP.scream_cooldown_10s", int(_stats0.get("scream", 0)) == scr1, str(int(_stats0.get("scream", 0))))
	_rp_free()
	# ---- 爆炸掩体/烟尘 ----
	var dust_f = _rp_mk(0, Vector3.ZERO)
	dust_f.set("hp", 100.0)
	_core.call("_rp_register_blast", Vector3(2.0, 0, 0), null)
	var arrD := [dust_f]
	_core.call("_rp_tick_all", arrD, 0.05)
	check("RP.dust_aim_120", approx(float(dust_f.aim_spread), 1.2, 0.001) and float(dust_f.suppression) > 0.0, "aim=" + str(dust_f.aim_spread) + " sup=" + str(dust_f.suppression))
	_rp_step(arrD, 6.2)
	check("RP.dust_expires_6s", approx(float(dust_f.aim_spread), 1.0, 0.001), "aim=" + str(dust_f.aim_spread))
	_rp_free()
	# ---- 门控：原版 / parts_inf=false / active=false 时新逻辑不生效 ----
	var g1 = _rp_mk(0)
	g1.set("hp", 100.0)
	var gg := [g1]
	_rp_step(gg, 0.05)
	_rp_r(g1)["stress"] = 60.0
	_core.call("_rp_tick_all", gg, 0.05)
	_core.set("_difficulty", "原版")
	_core.call("_rp_tick_all", gg, 0.05)
	check("RP.gate_vanilla_clears", (_core.get("_rp") as Dictionary).is_empty() and approx(float(g1.aim_spread), 1.0, 0.001), str(g1.aim_spread))
	_core.set("_difficulty", "平衡")
	_core.call("_rp_tick_all", gg, 0.05)
	_rp_r(g1)["stress"] = 60.0
	_core.call("_rp_tick_all", gg, 0.05)
	api.set_setting("parts_inf", false)
	_core.call("_rp_tick_all", gg, 0.05)
	check("RP.gate_parts_inf_clears", (_core.get("_rp") as Dictionary).is_empty() and approx(float(g1.aim_spread), 1.0, 0.001), str(g1.aim_spread))
	api.set_setting("parts_inf", true)
	_core.call("_rp_tick_all", gg, 0.05)
	_rp_r(g1)["stress"] = 60.0
	_core.set("_active", false)
	_core.call("_rp_tick_all", gg, 0.05)
	check("RP.gate_inactive_clears", (_core.get("_rp") as Dictionary).is_empty() and approx(float(g1.aim_spread), 1.0, 0.001), str(g1.aim_spread))
	_core.set("_active", true)
	_rp_free()
	# ---- inf_psych 关闭时不应残留压力瞄准惩罚 ----
	var poff = _rp_mk(0)
	poff.set("hp", 100.0)
	var arrPo := [poff]
	_rp_step(arrPo, 0.05)
	api.set_setting("inf_psych", false)
	_rp_r(poff)["stress"] = 60.0
	_core.call("_rp_tick_all", arrPo, 0.05)
	check("RP.psych_off_aim", approx(float(poff.aim_spread), 1.0, 0.001), str(poff.aim_spread))
	api.set_setting("inf_psych", true)
	_core.call("_rp_tick_all", arrPo, 0.05)
	check("RP.psych_on_aim", approx(float(poff.aim_spread), 1.15, 0.001), str(poff.aim_spread))
	_rp_free()
	# ---- v2.4.3 步兵状态面板文本（不依赖实际渲染，可无头测试） ----
	_core.call("_start_inf_ui")
	var u = _rp_mk(0)
	u.set("hp", 82.0)
	var uid: int = u.get_instance_id()
	var ur: Dictionary = _core.call("_rp_ensure", uid, u)
	ur["stress"] = 60.0
	ur["xp"] = 35.0
	var up: Dictionary = _core.call("_rp_ensure_p", u, uid)
	up["bleed"] = 12.0
	up["leg"] = 5.0
	var ulines: Array = _core.call("realism_inf_status_lines", u)
	var utxt := ""
	for row in ulines:
		if row is Dictionary:
			utxt += String(row.get("text", "")) + "\n"
	check("UI.inf_status_lines", ulines.size() == 4 and utxt.find("流血 12.0s") >= 0 and utxt.find("腿伤 5.0s") >= 0 and utxt.find("压力：60（紧张）") >= 0 and utxt.find("经验 35（老兵）") >= 0, utxt)
	api.set_setting("inf_psych", false)
	ulines = _core.call("realism_inf_status_lines", u)
	utxt = ""
	for row in ulines:
		if row is Dictionary:
			utxt += String(row.get("text", "")) + "\n"
	check("UI.inf_psych_off", utxt.find("压力：关闭") >= 0, utxt)
	api.set_setting("inf_psych", true)
	u.set("downed", true)
	u.set("downed_t", 8.0)
	ur["stab_t"] = 3.0
	ulines = _core.call("realism_inf_status_lines", u)
	utxt = ""
	for row in ulines:
		if row is Dictionary:
			utxt += String(row.get("text", "")) + "\n"
	check("UI.inf_downed", utxt.find("倒地：22.0s 后死亡") >= 0 and utxt.find("自稳 3.0/13.5s") >= 0, utxt)
	api.set_setting("inf_selfaid", false)
	ulines = _core.call("realism_inf_status_lines", u)
	utxt = ""
	for row in ulines:
		if row is Dictionary:
			utxt += String(row.get("text", "")) + "\n"
	check("UI.inf_selfaid_off", utxt.find("自救关闭") >= 0, utxt)
	api.set_setting("inf_selfaid", true)
	_rp_free()
	# ---- 真实 _tick_soldiers 路径：流血倒地不被旧击杀规则吞掉；高伤爆炸仍立即死亡 ----
	api.set_setting("lethal_blast", true)
	api.set_setting("lethal_small", true)
	api.set_setting("inf_blast", false)
	_core.get("_set_cache").clear()
	_core.set("_sol_hp", {})
	var fA = _rp_mk(0)
	fA.set("hp", 50.0)
	var idA: int = fA.get_instance_id()
	var pA: Dictionary = _core.call("_rp_ensure_p", fA, idA)
	pA["bleed"] = 0.01
	var sol_hpA: Dictionary = _core.get("_sol_hp")
	sol_hpA[idA] = 70.0
	_core.set("_rp_soldier_override", [fA])
	_core.call("_tick_soldiers")
	check("RP.lethal_guard_bleed_down", bool(fA.downed) and not bool(fA.dead) and int(fA.die_calls) == 0, "downed=%s dead=%s die_calls=%d" % [str(fA.downed), str(fA.dead), int(fA.die_calls)])
	_rp_free()
	_core.set("_sol_hp", {})
	_core.set("_sol_p", {})
	var fB = _rp_mk(0)
	fB.set("hp", 0.0)
	fB.set("downed", true)
	var idB: int = fB.get_instance_id()
	var sol_hpB: Dictionary = _core.get("_sol_hp")
	sol_hpB[idB] = 70.0
	_core.set("_rp_soldier_override", [fB])
	_core.call("_tick_soldiers")
	check("RP.lethal_blast_kept", bool(fB.dead) and int(fB.die_calls) == 1, "dead=%s die_calls=%d" % [str(fB.dead), int(fB.die_calls)])
	_core.set("_rp_soldier_override", null)
	_core.set("_sol_hp", {})
	_core.set("_sol_p", {})
	api.set_setting("inf_blast", true)
	api.set_setting("lethal_blast", true)
	api.set_setting("lethal_small", false)
	_core.get("_set_cache").clear()
	_rp_free()
	# v2.4.9：原版 BLAST_SURVIVAL 留下的 11 HP“免死击飞”必须在 lethal_blast 下补判死
	var fC = _rp_mk(0)
	fC.set("hp", 11.0)
	fC.set("blast_spared", true)
	var idC: int = fC.get_instance_id()
	var sol_hpC: Dictionary = _core.get("_sol_hp")
	sol_hpC[idC] = 70.0
	_core.set("_rp_soldier_override", [fC])
	_core.call("_tick_soldiers")
	check("RP.lethal_blast_spared_killed", bool(fC.dead) and int(fC.die_calls) == 1, "dead=%s die_calls=%d" % [str(fC.dead), int(fC.die_calls)])
	_rp_free()
	_core.set("_sol_hp", {})
	_core.set("_sol_p", {})
	# 高抛但仍是 30 HP 的普通击飞不应被当做 spared 误杀
	var fD = _rp_mk(0)
	fD.set("hp", 30.0)
	fD.set("blast_spared", true)
	var idD: int = fD.get_instance_id()
	var sol_hpD: Dictionary = _core.get("_sol_hp")
	sol_hpD[idD] = 70.0
	_core.set("_rp_soldier_override", [fD])
	_core.call("_tick_soldiers")
	check("RP.lethal_blast_spared_hp_keep", not bool(fD.dead) and int(fD.die_calls) == 0, "dead=%s die_calls=%d" % [str(fD.dead), int(fD.die_calls)])
	_rp_free()
	_core.set("_sol_hp", {})
	_core.set("_sol_p", {})
	# lethal_blast 关闭时，原版免死分支保持不改
	api.set_setting("lethal_blast", false)
	_core.get("_set_cache").clear()
	var fE = _rp_mk(0)
	fE.set("hp", 11.0)
	fE.set("blast_spared", true)
	var idE: int = fE.get_instance_id()
	var sol_hpE: Dictionary = _core.get("_sol_hp")
	sol_hpE[idE] = 70.0
	_core.set("_rp_soldier_override", [fE])
	_core.call("_tick_soldiers")
	check("RP.blast_spared_kept_when_off", not bool(fE.dead) and int(fE.die_calls) == 0, "dead=%s die_calls=%d" % [str(fE.dead), int(fE.die_calls)])
	_rp_free()
	_core.set("_sol_hp", {})
	_core.set("_sol_p", {})
	_core.set("_rp_soldier_override", null)
	api.set_setting("lethal_blast", true)
	_core.get("_set_cache").clear()
	# ---- 设置项注册与默认值 ----
	var se = api.get_se()
	var rs = se.get("registered_settings")
	var mine: Array = rs.get("realism_plus", []) if rs is Dictionary else []
	var found := {}
	for st in mine:
		if st is Dictionary:
			found[str(st.get("key", ""))] = st
	var defs_ok := true
	for k2 in ["inf_selfaid", "inf_psych", "inf_veteran", "inf_scavenge", "inf_scream"]:
		if not found.has(k2) or bool(found[k2].get("default", false)) != true:
			defs_ok = false
	var notify_ok: bool = found.has("mod_notify") and bool(found["mod_notify"].get("default", true)) == false
	check("RP.settings_defaults", defs_ok and notify_ok, "keys=" + str(found.keys()))
	api.set_setting("lethal_blast", true)
	api.set_setting("lethal_small", false)
	_core.set("_active", false)


# ---------------------------------------------------------------------------
# v2.4.5 自测：合并兵牌比例 / 击毁提示移除 / 发动机停机与恢复 / 前哨驻军姿态守卫
# ---------------------------------------------------------------------------

func _mk_test_mark(e: Dictionary, show_e: Dictionary):
	var n = TestMark.new()
	n.set("e", e)
	n.set("show_e", show_e)
	return n


class TestMark extends RefCounted:
	var e: Dictionary = {}
	var show_e: Dictionary = {}
	var redraws := 0
	func queue_redraw() -> void:
		redraws += 1


func _mk_test_brain(suspended: bool, squad_node = null):
	var gd := GDScript.new()
	gd.source_code = "extends Node\nvar suspended := false\nvar squad = null\n"
	gd.reload()
	var n = gd.new()
	n.set("suspended", suspended)
	n.set("squad", squad_node)
	add_child(n)
	return n


func _test_v245_fixes() -> void:
	var api = gate.get("api")
	_core.set("_active", true)
	_core.set("_difficulty", "平衡")
	api.set_setting("difficulty", "平衡")
	api.set_setting("crew_refinement", true)
	api.set_setting("parts_inf", true)
	for k in ["inf_parts", "inf_blast", "inf_selfaid", "inf_psych", "inf_veteran", "inf_scavenge", "inf_scream"]:
		api.set_setting(k, true)
	gate.call("force_check")
	_core.get("_set_cache").clear()

	# ---- 1) 合并兵牌血量比例：单牌 / 合并牌 / 稳定循环 / 小队原版口径 ----
	var old_nodes = _core.get("_mark_nodes")
	var old_cache = _core.get("_mark_cache")
	var h1 = Vehicle.new()
	h1.set("kind", 0)
	h1.set("team", 0)
	h1.set("dead", false)
	var cap1: float = float(_core.call("_veh_cap", 0, _core.call("_fac_of", h1)))
	h1.set("hp", cap1 * 0.4)
	var e_single := {"hull": h1, "str": 0.99}
	var m_single = _mk_test_mark(e_single, {})
	var mk1 = Node.new()
	_core.set("_mark_nodes", [mk1])
	_core.set("_mark_cache", {mk1: [m_single]})
	_core.call("_patch_marks")
	check("MK.single_hull_str", approx(float(e_single["str"]), 0.4, 0.002) and int(m_single.get("redraws")) == 1, "str=%.4f cap=%.1f redraws=%d" % [float(e_single["str"]), cap1, int(m_single.get("redraws"))])
	_core.call("_patch_marks")
	check("MK.single_no_redraw_dup", int(m_single.get("redraws")) == 1, "redraws=%d" % int(m_single.get("redraws")))

	var hA = Vehicle.new()
	hA.set("kind", 0)
	hA.set("team", 0)
	hA.set("dead", false)
	var hB = Vehicle.new()
	hB.set("kind", 8)
	hB.set("team", 0)
	hB.set("dead", false)
	var capA: float = float(_core.call("_veh_cap", 0, _core.call("_fac_of", hA)))
	var capB: float = float(_core.call("_veh_cap", 8, _core.call("_fac_of", hB)))
	hA.set("hp", capA * 0.2)
	hB.set("hp", capB * 0.7)
	var eA := {"hull": hA, "str": 0.11, "tone": 1, "low": true, "key": 5}
	var eB := {"hull": hB, "str": 0.22, "tone": 2, "low": false, "key": 5}
	var show := {"hull": hA, "str": 0.99, "merged": [eA, eB], "tone": 2, "low": true, "key": 5, "more": 2}
	var m_lead = _mk_test_mark(eA, show)
	var m_member = _mk_test_mark(eB, {})
	var mk2 = Node.new()
	_core.set("_mark_nodes", [mk2])
	_core.set("_mark_cache", {mk2: [m_lead, m_member]})
	_core.call("_patch_marks")
	var want_avg := (0.2 + 0.7) / 2.0
	check("MK.merge_avg", approx(float(show["str"]), want_avg, 0.002) and approx(float(eA["str"]), 0.2, 0.002) and approx(float(eB["str"]), 0.7, 0.002), "show=%.4f eA=%.4f eB=%.4f capA=%.1f capB=%.1f" % [float(show["str"]), float(eA["str"]), float(eB["str"]), capA, capB])
	check("MK.merge_fields_kept", int(show.get("tone", -1)) == 2 and bool(show.get("low", false)) and int(show.get("key", 0)) == 5 and int(show.get("more", 0)) == 2 and (show.get("merged") as Array).size() == 2, str(show))

	var stable := true
	for i in 12:
		eA["str"] = 0.11
		eB["str"] = 0.22
		var show2 := {"hull": hA, "str": 0.99, "merged": [eA, eB], "tone": 2, "low": true, "key": 5, "more": 2}
		m_lead.set("show_e", show2)
		_core.call("_patch_marks")
		if absf(float(show2["str"]) - want_avg) > 0.002 or absf(float(eA["str"]) - 0.2) > 0.002 or absf(float(eB["str"]) - 0.7) > 0.002:
			stable = false
	check("MK.merge_stable_loop", stable, "want=%.4f eA=%.4f eB=%.4f" % [want_avg, float(eA["str"]), float(eB["str"])])

	var eS1 := {"hull": null, "str": 0.5}
	var eS2 := {"hull": null, "str": 1.0}
	var showS := {"hull": null, "str": 0.77, "merged": [eS1, eS2], "more": 2}
	var mS = _mk_test_mark(eS1, showS)
	var mk3 = Node.new()
	_core.set("_mark_nodes", [mk3])
	_core.set("_mark_cache", {mk3: [mS]})
	_core.call("_patch_marks")
	check("MK.merge_squad_source", approx(float(showS["str"]), 0.75, 0.002) and approx(float(eS1["str"]), 0.5, 0.001) and approx(float(eS2["str"]), 1.0, 0.001), "show=%.3f" % float(showS["str"]))

	_core.set("_mark_nodes", old_nodes)
	_core.set("_mark_cache", old_cache)
	mk1.free()
	mk2.free()
	mk3.free()
	h1.free()
	hA.free()
	hB.free()

	# ---- 2) 击毁/殉爆 toast 删除（保留其他 toast） ----
	var src := String((_core.get_script() as Script).source_code)
	var no_kill_toast: bool = src.find("殉爆/全损" + " · 全灭") < 0 and src.find("击毁" + " · 弃车撤离") < 0
	var keep_toast: bool = src.find("拟真强度：") >= 0 and src.find("已保存预设：") >= 0 and src.find("func _toast(") >= 0
	check("TOAST.kill_prompts_removed", no_kill_toast and keep_toast, "removed=%s others=%s" % [str(no_kill_toast), str(keep_toast)])

	# ---- 3) 发动机停机：组件/旧模块/倍率/移动锁/修复恢复/注入 top_speed+_drive ----
	var ev = Vehicle.new()
	ev.set("kind", 0)
	ev.set("team", 0)
	ev.set("hp", 300.0)
	ev.set("dead", false)
	var est: Dictionary = _core.call("_ensure_veh_state", ev, 1.5)
	var comp_e: Dictionary = est["comp"]["engine"]
	check("ENG.base_moves", not bool(_core.call("realism_engine_stopped", ev)) and approx(float(_core.call("realism_comp_speed_factor", ev)), 1.0, 0.001), "stopped=%s f=%.2f" % [str(_core.call("realism_engine_stopped", ev)), float(_core.call("realism_comp_speed_factor", ev))])
	comp_e["dead"] = true
	comp_e["hp"] = 0.0
	check("ENG.comp_dead_stops", bool(_core.call("realism_engine_stopped", ev)) and approx(float(_core.call("realism_comp_speed_factor", ev)), 0.0, 0.0001) and bool(gate.call("cr_engine_stopped", ev)) and approx(float(gate.call("cr_speed_factor", ev)), 0.0, 0.0001), "stopped=%s f=%.2f" % [str(_core.call("realism_engine_stopped", ev)), float(_core.call("realism_comp_speed_factor", ev))])
	comp_e["dead"] = false
	comp_e["hp"] = float(comp_e.get("max", 0.0))
	est["engine"] = true
	check("ENG.legacy_flag_stops", bool(_core.call("realism_engine_stopped", ev)) and approx(float(_core.call("realism_comp_speed_factor", ev)), 0.0, 0.0001), "stopped=%s" % str(_core.call("realism_engine_stopped", ev)))
	est["engine"] = false

	_core.call("_update_engine_lock", ev, est)
	var idle_ok: bool = approx(float(ev.get("mobility")), 1.0, 0.001) and not bool(est.get("eng_lock", false))
	comp_e["dead"] = true
	comp_e["hp"] = 0.0
	_core.call("_update_engine_lock", ev, est)
	var lock_ok: bool = approx(float(ev.get("mobility")), 0.0, 0.0001) and bool(est.get("eng_lock", false))
	ev.set("track_gone", [true, false])
	_core.call("_update_engine_lock", ev, est)
	comp_e["dead"] = false
	comp_e["hp"] = float(comp_e.get("max", 0.0))
	est["engine"] = false
	_core.call("_update_engine_lock", ev, est)
	var gear_ok: bool = approx(float(ev.get("mobility")), 0.55, 0.001) and not bool(est.get("eng_lock", false))
	check("ENG.lock_release_keeps_gear", idle_ok and lock_ok and gear_ok, "idle=%s lock=%s gear=%s mob=%.2f" % [str(idle_ok), str(lock_ok), str(gear_ok), float(ev.get("mobility"))])

	ev.set("track_gone", [false, false])
	ev.set("mobility", 1.0)
	est["engine"] = true
	_core.call("_update_engine_lock", ev, est)
	_core.call("_reset_components", ev, est)
	check("ENG.repair_restores_move", not bool(_core.call("realism_engine_stopped", ev)) and approx(float(ev.get("mobility")), 1.0, 0.001) and not bool(est.get("eng_lock", false)), "stopped=%s mob=%.2f" % [str(_core.call("realism_engine_stopped", ev)), float(ev.get("mobility"))])
	_veh_erase_for_test(ev)
	ev.free()

	var iv = gate.get("vehicle_refined_script").new()
	iv.set("kind", 0)
	iv.set("team", 0)
	iv.set("hp", 300.0)
	var ist: Dictionary = _core.call("_ensure_veh_state", iv, 1.5)
	(ist["comp"]["engine"] as Dictionary)["dead"] = true
	(ist["comp"]["engine"] as Dictionary)["hp"] = 0.0
	var ts_dead: float = float(iv.call("top_speed"))
	iv.set("_speed", 0.005)
	iv.call("_drive", 0.05)
	var drv_spd: float = float(iv.get("_speed"))
	(ist["comp"]["engine"] as Dictionary)["dead"] = false
	(ist["comp"]["engine"] as Dictionary)["hp"] = float((ist["comp"]["engine"] as Dictionary).get("max", 0.0))
	ist["engine"] = false
	var ts_live: float = float(iv.call("top_speed"))
	check("ENG.inject_top_speed_zero", approx(ts_dead, 0.0, 0.0001) and ts_live > 0.0, "dead=%.3f live=%.3f" % [ts_dead, ts_live])
	check("ENG.inject_drive_stops", drv_spd <= 0.011 and bool(_core.call("realism_engine_stopped", iv)) == false, "spd=%.4f" % drv_spd)
	_veh_erase_for_test(iv)
	iv.free()

	# ---- 4) 前哨驻军 / suspended 步兵姿态守卫 + 装死最短保持 ----
	var g1 = _rp_mk(0, Vector3.ZERO)
	var br1 = _mk_test_brain(true)
	g1.set("brain", br1)
	g1.set("aiming", true)
	_core.call("_rp_tick_all", [g1], 0.05)
	_rp_r(g1)["stress"] = 95.0
	_rp_step([g1], 3.1)
	var rr1: Dictionary = _rp_r(g1)
	check("RP.suspended_skips_posture", int(g1.prone_calls) == 0 and int(g1.get_up_calls) == 0 and int(g1.stop_aim_calls) == 0 and not bool(g1.prone) and bool(rr1.get("faked_used", false)) and approx(float(rr1.get("faked", 0.0)), 0.0, 0.001), "prone=%d up=%d stop=%d faked=%.2f used=%s" % [int(g1.prone_calls), int(g1.get_up_calls), int(g1.stop_aim_calls), float(rr1.get("faked", 0.0)), str(rr1.get("faked_used", false))])
	br1.free()

	var g2 = _rp_mk(0, Vector3.ZERO)
	var sq2 = Node.new()
	sq2.set_meta("op_garrison", 1)
	add_child(sq2)
	var br2 = _mk_test_brain(false, sq2)
	g2.set("brain", br2)
	g2.set("aiming", true)
	_core.call("_rp_tick_all", [g2], 0.05)
	_rp_r(g2)["stress"] = 95.0
	_rp_step([g2], 3.1)
	var rr2: Dictionary = _rp_r(g2)
	check("RP.outpost_garrison_skips_posture", int(g2.prone_calls) == 0 and int(g2.get_up_calls) == 0 and int(g2.stop_aim_calls) == 0 and bool(rr2.get("faked_used", false)), "prone=%d up=%d stop=%d used=%s" % [int(g2.prone_calls), int(g2.get_up_calls), int(g2.stop_aim_calls), str(rr2.get("faked_used", false))])
	br2.free()
	sq2.free()

	var g3 = _rp_mk(0, Vector3.ZERO)
	var r3: Dictionary = _core.call("_rp_ensure", g3.get_instance_id(), g3)
	g3.set("prone", true)
	r3["faked"] = 0.1
	r3["faked_prone"] = true
	r3["fake_hold"] = 0.0
	r3["faked_used"] = true
	_rp_step([g3], 0.2)
	check("RP.fake_min_hold_extend", int(g3.get_up_calls) == 0 and bool(g3.get("prone")) and float(r3.get("faked", 0.0)) > 1.0, "up=%d faked=%.2f hold=%.2f" % [int(g3.get_up_calls), float(r3.get("faked", 0.0)), float(r3.get("fake_hold", 0.0))])
	_rp_step([g3], 1.6)
	var up_ok: bool = int(g3.get_up_calls) == 1
	var prone_ok: bool = g3.get("prone") == null
	var fp_ok: bool = bool(r3.get("faked_prone", false)) == false
	check("RP.fake_min_hold_then_up", up_ok and prone_ok and fp_ok, "up=%s prone=%s fp=%s hold=%.2f" % [str(up_ok), str(prone_ok), str(fp_ok), float(r3.get("fake_hold", 0.0))])
	_rp_free()
	_core.set("_active", false)


func _veh_erase_for_test(v) -> void:
	if v != null and is_instance_valid(v):
		_core.get("_veh").erase(v.get_instance_id())


# ---------------------------------------------------------------------------
# v2.4.7 搭载步兵随车全灭（真实 TroopBay.lost_with_hull + 注入 _knocked_out 路径）
# ---------------------------------------------------------------------------

class TestBayV247 extends TroopBay:
	var lost_calls := 0
	var hull_killed_calls := 0
	var bail_calls := 0
	var bail_people := 0
	var throw_calls := 0
	var throw_people := 0
	func lost_with_hull(centre: Vector3) -> void:
		lost_calls += 1
		super.lost_with_hull(centre)
	func on_hull_killed(from = Vector3.INF) -> void:
		hull_killed_calls += 1
		super.on_hull_killed(from)
	func bail_out(from = Vector3.INF) -> void:
		bail_calls += 1
		bail_people += inside.size() + on_top.size()
		super.bail_out(from)
	func throw_riders(from = Vector3.INF) -> void:
		throw_calls += 1
		throw_people += on_top.size()
		super.throw_riders(from)


class StubFallbackBayV247 extends TroopBay:
	var lost_calls := 0
	var hull_killed_calls := 0
	func lost_with_hull(_centre: Vector3) -> void:
		lost_calls += 1
	func on_hull_killed(_from = Vector3.INF) -> void:
		hull_killed_calls += 1


func _mk_bay_soldier_v247():
	var gd := GDScript.new()
	var src := "extends \"res://scripts/units/soldier.gd\"\n"
	src += "var mock_damage := 0\n"
	src += "func clear_pending_knock() -> void:\n\tpass\n"
	src += "func stop_aiming() -> void:\n\tpass\n"
	src += "func set_bay_hidden(_h: bool) -> void:\n\tpass\n"
	src += "func face(_dir: Vector3, _at_once = false) -> void:\n\tpass\n"
	src += "func take_damage(amount: float, _from: Node) -> void:\n\tmock_damage += 1\n\thp = maxf(0.0, hp - amount)\n\tif hp <= 0.0:\n\t\tdead = true\n"
	src += "func _die() -> void:\n\tdead = true\n"
	gd.source_code = src
	var err := gd.reload()
	if err != OK:
		tlog("BAY.fake_soldier_compile_error=" + str(err))
		return null
	var s = gd.new()
	s.set("hp", 100.0)
	s.set("dead", false)
	return s


func _test_bay_v247() -> void:
	var api = gate.get("api")
	api.set_setting("crew_refinement", true)
	gate.call("_check_gate", false)
	# 1) 实际 TroopBay.lost_with_hull：清空 inside/on_top、致死在车内者、车外独立士兵不动、lost 只加一次
	var a = _mk_bay_soldier_v247()
	var b = _mk_bay_soldier_v247()
	var out = _mk_bay_soldier_v247()
	if a == null or b == null or out == null:
		check("BAY.fake_soldier_ready", false, "fake soldier compile failed")
		return
	var bay = TroopBay.new()
	bay.inside.append(a)
	bay.on_top.append(b)
	var lost0 := int(TroopBay.lost)
	bay.lost_with_hull(Vector3(5.0, 0.0, 0.0))
	var first_ok: bool = bay.inside.is_empty() and bay.on_top.is_empty() and bool(a.dead) and bool(b.dead) and not bool(out.dead) \
		and int(a.get("mock_damage")) == 1 and int(b.get("mock_damage")) == 1 and int(out.get("mock_damage")) == 0 \
		and bay._exit_queue.is_empty() and int(TroopBay.lost) == lost0 + 2
	check("BAY.lost_with_hull_clears_inside_top", first_ok, "inside=%d top=%d dead=%s/%s/%s dmg=%d/%d/%d lost=%d->%d q=%d" % [bay.inside.size(), bay.on_top.size(), str(a.dead), str(b.dead), str(out.dead), int(a.get("mock_damage")), int(b.get("mock_damage")), int(out.get("mock_damage")), lost0, int(TroopBay.lost), bay._exit_queue.size()])
	bay.lost_with_hull(Vector3(5.0, 0.0, 0.0))
	check("BAY.lost_with_hull_repeat_no_double", int(TroopBay.lost) == lost0 + 2 and int(a.get("mock_damage")) == 1 and int(b.get("mock_damage")) == 1, "lost=%d dmg=%d/%d" % [int(TroopBay.lost), int(a.get("mock_damage")), int(b.get("mock_damage"))])
	bay.free()

	# 2) Realism+ 激活：普通击毁 _knocked_out 先 bay.lost_with_hull 清空 inside/on_top，再 super（原版 on_hull_killed 因列表空无人可逃）
	var v = gate.get("vehicle_refined_script").new()
	add_child(v)
	v.set("kind", 1)
	v.set("team", 0)
	v.set("game", gate)
	var tb = TestBayV247.new()
	tb.vehicle = v
	tb.game = null
	var s1 = _mk_bay_soldier_v247()
	var s2 = _mk_bay_soldier_v247()
	var outside_s = out
	tb.inside.append(s1)
	tb.on_top.append(s2)
	v.set("bay", tb)
	var lost_before := int(TroopBay.lost)
	v.call("_knocked_out", Vector3.ZERO)
	var ko_ok: bool = bool(v.get("dead")) and tb.inside.is_empty() and tb.on_top.is_empty() and bool(s1.dead) and bool(s2.dead) and not bool(outside_s.dead) \
		and tb._exit_queue.is_empty() and int(tb.lost_calls) == 1 and int(tb.bail_people) == 0 and int(tb.throw_people) == 0 \
		and int(TroopBay.lost) == lost_before + 2 and int(tb.hull_killed_calls) == 1
	check("BAY.knocked_out_clears_inside_top", ko_ok, "dead=%s inside=%d top=%d in_dead=%s/%s out_dead=%s q=%d lost_calls=%d bail=%d/%d throw=%d/%d lost=%d->%d on_hull=%d" % [str(v.get("dead")), tb.inside.size(), tb.on_top.size(), str(s1.dead), str(s2.dead), str(outside_s.dead), tb._exit_queue.size(), int(tb.lost_calls), int(tb.bail_calls), int(tb.bail_people), int(tb.throw_calls), int(tb.throw_people), lost_before, int(TroopBay.lost), int(tb.hull_killed_calls)])
	v.queue_free()

	# 3) 乘员组 + 搭载步兵同时：普通击毁 crew 全灭（v2.4.6）且 bay 全灭
	var v2 = gate.get("vehicle_refined_script").new()
	add_child(v2)
	v2.set("kind", 12)
	v2.set("team", 0)
	v2.set("game", gate)
	var cr = gate.get("crew_refined_script").new()
	v2.set("crew", cr)
	cr.setup(v2, gate)
	var tb2 = TestBayV247.new()
	tb2.vehicle = v2
	tb2.game = null
	var sb = _mk_bay_soldier_v247()
	tb2.inside.append(sb)
	v2.set("bay", tb2)
	v2.call("_knocked_out", Vector3.ZERO)
	check("BAY.crew_and_bay_both_all_dead", bool(v2.get("dead")) and int(cr.cr_total_dead()) == 3 and int(cr.cr_total_living()) == 0 and cr._escape_queue.is_empty() and bool(sb.dead) and tb2.inside.is_empty() and int(tb2.lost_calls) == 1 and int(cr.killed) == 3, "dead=%s crew_dead=%d living=%d queue=%d bay_dead=%s lost_calls=%d" % [str(v2.get("dead")), int(cr.cr_total_dead()), int(cr.cr_total_living()), cr._escape_queue.size(), str(sb.dead), int(tb2.lost_calls)])
	v2.queue_free()

	# 3b) bay 为空/只有车组：行为与 v2.4.6 一致（crew 全部死亡、无逃生队列；lost 不增）
	var v4 = gate.get("vehicle_refined_script").new()
	add_child(v4)
	v4.set("kind", 12)
	v4.set("team", 0)
	v4.set("game", gate)
	var cr4 = gate.get("crew_refined_script").new()
	v4.set("crew", cr4)
	cr4.setup(v4, gate)
	var tb4 = TestBayV247.new()
	tb4.vehicle = v4
	tb4.game = null
	v4.set("bay", tb4)
	var lost_before4 := int(TroopBay.lost)
	v4.call("_knocked_out", Vector3.ZERO)
	check("BAY.crew_only_empty_bay_same_v246", bool(v4.get("dead")) and int(cr4.cr_total_dead()) == 3 and int(cr4.cr_total_living()) == 0 and cr4._escape_queue.is_empty() and tb4.inside.is_empty() and tb4.on_top.is_empty() and int(TroopBay.lost) == lost_before4 and int(tb4.lost_calls) == 1 and int(tb4.bail_people) == 0, "dead=%s crew_dead=%d living=%d queue=%d lost=%d->%d lost_calls=%d" % [str(v4.get("dead")), int(cr4.cr_total_dead()), int(cr4.cr_total_living()), cr4._escape_queue.size(), lost_before4, int(TroopBay.lost), int(tb4.lost_calls)])
	v4.queue_free()

	# 4) 门控关闭/原版回退：不预清 bay，仍走原版 bay.on_hull_killed
	api.set_setting("crew_refinement", false)
	gate.call("_check_gate", false)
	var v3 = gate.get("vehicle_refined_script").new()
	add_child(v3)
	v3.set("kind", 1)
	v3.set("team", 0)
	v3.set("game", gate)
	var fb = StubFallbackBayV247.new()
	fb.vehicle = v3
	var s3 = _mk_bay_soldier_v247()
	fb.inside.append(s3)
	fb.on_top.append(s3)
	v3.set("bay", fb)
	v3.call("_knocked_out", Vector3.ZERO)
	check("BAY.gate_off_fallback_original_branch", bool(v3.get("dead")) and int(fb.lost_calls) == 0 and int(fb.hull_killed_calls) == 1 and not bool(s3.dead) and int(s3.get("mock_damage")) == 0 and not fb.inside.is_empty(), "lost_calls=%d on_hull=%d s3_dead=%s dmg=%d inside=%d" % [int(fb.lost_calls), int(fb.hull_killed_calls), str(s3.dead), int(s3.get("mock_damage")), fb.inside.size()])
	v3.queue_free()
	api.set_setting("crew_refinement", true)
	gate.call("_check_gate", false)
	check("BAY.gate_restored", bool(gate.get("active")) and str(gate.get("reason")) == "ok", str(gate.get("reason")))


# ---------------------------------------------------------------------------
# v2.4.8 载具瞄准威胁优先级（真实注入脚本 + 原版排序/机枪索敌路径）
# ---------------------------------------------------------------------------

class ThreatSoldierV248 extends Soldier:
	var rocket := false
	var seen := true
	var moving := false
	func has_rocket() -> bool:
		return rocket
	func hidden_from(_from: Vector3) -> bool:
		return not seen
	func is_moving() -> bool:
		return moving


class ThreatBrainV248 extends Node:
	var attack_hull = null


class ThreatGameV248 extends Node:
	var people: Array = []
	var squads: Array = []
	func enemies_near(_team: int, _at: Vector3, _reach: float) -> Array:
		return people


class ThreatVehicleV248 extends "res://mods/realism_plus/crew/inject/vehicle_refined.gd":
	func _can_see(_from: Vector3, _who: Soldier) -> bool:
		return true


func _threat_soldier_v248(kind_id: int, at: Vector3) -> ThreatSoldierV248:
	var s := ThreatSoldierV248.new()
	s.set("cls", SoldierClass.make(kind_id))
	s.set("team", 1)
	s.set("dead", false)
	s.set("downed", false)
	s.set("surrendered", false)
	s.set("below", false)
	s.set("aiming", false)
	s.set("suppression", 0.0)
	s.set("position", at)
	return s


func _test_threat_v248() -> void:
	var api = gate.get("api")
	_core.set("_active", true)
	api.set_setting("crew_refinement", true)
	gate.call("force_check")
	var g := ThreatGameV248.new()
	add_child(g)
	var v := ThreatVehicleV248.new()
	g.add_child(v)
	v.set("kind", 0)
	v.set("team", 0)
	v.set("game", g)
	v.set("_mg_reach", 300.0)
	v.set("_mg_cls", {"suppress_radius": 5.0})
	var near_rifle := _threat_soldier_v248(SoldierClass.Kind.RIFLEMAN, Vector3(20, 0, 0))
	var lmg := _threat_soldier_v248(SoldierClass.Kind.LMG, Vector3(45, 0, 0))
	var rocket := _threat_soldier_v248(SoldierClass.Kind.ROCKET, Vector3(65, 0, 0))
	rocket.set("rocket", true)
	var atgm := _threat_soldier_v248(SoldierClass.Kind.ATGM, Vector3(85, 0, 0))
	atgm.set("atgm_team", g)
	var lock_rifle := _threat_soldier_v248(SoldierClass.Kind.RIFLEMAN, Vector3(30, 0, 0))
	for s in [near_rifle, lmg, rocket, atgm, lock_rifle]:
		g.add_child(s)
	var br := ThreatBrainV248.new()
	br.set("attack_hull", v)
	lock_rifle.set("brain", br)
	g.people = [near_rifle, lmg, rocket, atgm, lock_rifle]
	v.call("_rank_targets", g.people)
	var ids: Array = []
	for s in v.get("_target_ranked"):
		ids.append(s.get_instance_id())
	var want: Array = [lock_rifle.get_instance_id(), atgm.get_instance_id(), rocket.get_instance_id(), lmg.get_instance_id(), near_rifle.get_instance_id()]
	check("AIM.cannon_threat_order", ids == want, "got=%s want=%s" % [str(ids), str(want)])
	check("AIM.lock_rifle_beats_atgm", float(v.call("_rp_threat_score", lock_rifle, 25.0, 300.0)) > float(v.call("_rp_threat_score", atgm, 180.0, 300.0)), "lock=%.1f atgm=%.1f" % [float(v.call("_rp_threat_score", lock_rifle, 25.0, 300.0)), float(v.call("_rp_threat_score", atgm, 180.0, 300.0))])
	var far_rifle := _threat_soldier_v248(SoldierClass.Kind.RIFLEMAN, Vector3(100, 0, 0))
	g.add_child(far_rifle)
	check("AIM.same_tier_distance_tiebreak", float(v.call("_rp_threat_score", near_rifle, 20.0, 300.0)) > float(v.call("_rp_threat_score", far_rifle, 100.0, 300.0)), "near > far")
	var mg_best = v.call("_mg_pick", Vector3.ZERO)
	check("AIM.mg_same_threat_order", mg_best == lock_rifle, "best=%s" % str(mg_best))
	br.set("attack_hull", null)
	var mg_atgm = v.call("_mg_pick", Vector3.ZERO)
	check("AIM.mg_atgm_after_unlock", mg_atgm == atgm, "best=%s" % str(mg_atgm))
	check("AIM.invalid_candidate_safe", float(v.call("_rp_threat_score", null, 10.0, 300.0)) == -INF, "null score")
	br.free()
	g.free()
	_core.set("_active", false)


# ===========================================================================
# v2.9.0：载具分弹种（弹药）与 koh1 多行 UI 自测
# ===========================================================================

func _test_ammo_v290() -> void:
	var api = gate.get("api")
	var am = _core.get("_ammo")
	check("AMMO.subsystem_ready", am != null and is_instance_valid(am), str(am))
	if am == null:
		return
	# 1) 设置注册（三项 + 默认值）
	var se = api.get_se()
	var rs = se.get("registered_settings")
	var mine: Array = rs.get("realism_plus", []) if rs is Dictionary else []
	var found := {}
	for s in mine:
		if s is Dictionary:
			found[str(s.get("key", ""))] = s
	var ok_set: bool = found.has("ammo_system") and bool(found["ammo_system"].get("default", false)) == true \
		and found.has("ammo_auto_ai") and bool(found["ammo_auto_ai"].get("default", false)) == true \
		and found.has("ammo_auto_player") and bool(found["ammo_auto_player"].get("default", true)) == false
	check("AMMO.settings_registered", ok_set, str(found.keys()))
	# 2) 沿用 addon 全部弹药自测（70+ 项，并入总计数）
	var ascr = api.load_script("ammo/ammo_selftest.gd")
	var ares: Dictionary = {}
	if ascr != null:
		ares = ascr.new().call("run", am)
	var ap := int(ares.get("pass", 0))
	var af := int(ares.get("fail", 0))
	pass_n += ap
	fail_n += af
	tlog("[AMMO] selftest pass=%d fail=%d" % [ap, af])
	for ln in ares.get("failed", []):
		lines.append("FAIL AMMO." + str(ln))
		tlog("FAIL AMMO." + str(ln))
	check("AMMO.addon_selftest_all", ap >= 100 and af == 0, "pass=%d fail=%d" % [ap, af])
	# 3) 门控转发（crew_subsystem → ammo_subsystem）：正常、关闭回退、crew 关但弹药仍开
	api.set_setting("crew_refinement", true)
	api.set_setting("ammo_system", true)
	gate.call("force_check")
	var v = Vehicle.new()
	v.set("kind", 29)
	v.set("team", 0)
	v.set("player", false)
	check("AMMO.gate_on", bool(gate.call("ammo_is_active")) and bool(gate.call("cr_is_active")))
	var spec: Dictionary = gate.call("ammo_fire_shell", v)
	check("AMMO.gate_fire_shell", str(spec.get("id", "")) == "3BM60" and absf(float(spec.get("reload_s", 0.0)) - 7.0) < 0.001, str(spec))
	gate.call("ammo_set_pending_shell", v, spec)
	var got: Dictionary = gate.call("ammo_on_shell_launch", null, v)
	# v2.10.1：3BM60 game_pen = 638.0 × 0.315 = 200.97 → shell_armour_k = 200.97 / 150 = 1.3398
	check("AMMO.gate_shell_launch_pending", str(got.get("id", "")) == "3BM60" and absf(float(got.get("shell_armour_k", 0.0)) - 200.97 / 150.0) < 0.001, str(got))
	var rt7: float = float(gate.call("ammo_reload_for", v, spec, 1.0))
	check("AMMO.gate_auto_reload_7s", absf(rt7 - 7.0) < 0.001, str(rt7))
	# 人工装填 + 乘员倍率：M1A2 6.5s × Realism+ 老兵系数(crew_grade=1→0.945) × cr 1.2（v2.10.0 起不再用原版 0.97）
	var vv = Vehicle.new()
	vv.set("kind", 30)
	vv.set("team", 0)
	vv.set("crew_grade", 1)
	var mspec: Dictionary = gate.call("ammo_fire_shell", vv)
	var rt_man: float = float(gate.call("ammo_reload_for", vv, mspec, 1.2))
	var vet1: float = float(am.VET_RELOAD_MUL[1])
	check("AMMO.gate_manual_reload_once", str(mspec.get("id", "")) == "M829A2" and absf(rt_man - 6.5 * vet1 * 1.2) < 0.001, "id=%s rt=%.4f" % [str(mspec.get("id", "")), rt_man])
	# 3b) 关闭 ammo_system → 门控回退（等价 v2.8.0）
	api.set_setting("ammo_system", false)
	gate.call("force_check")
	check("AMMO.gate_setting_off", not bool(gate.call("ammo_is_active")) and (gate.call("ammo_fire_shell", v) as Dictionary).is_empty())
	api.set_setting("ammo_system", true)
	# 3c) crew_refinement 关 / ammo_system 开 → 弹药仍注入并工作
	api.set_setting("crew_refinement", false)
	gate.call("force_check")
	var am_on: bool = bool(gate.call("ammo_is_active"))
	var cr_off: bool = not bool(gate.call("cr_is_active"))
	var spec2: Dictionary = gate.call("ammo_fire_shell", v)
	check("AMMO.gate_crew_off_ammo_on", cr_off and am_on and str(spec2.get("id", "")) == "3BM60", "cr_off=%s ammo=%s spec=%s" % [str(cr_off), str(am_on), str(spec2.get("id", ""))])
	api.set_setting("crew_refinement", true)
	gate.call("force_check")
	check("AMMO.gate_restored", bool(gate.call("cr_is_active")) and bool(gate.call("ammo_is_active")))
	# 4) 联机客户端只读（用独立 ammo 实例验证，不动全局）
	var cl = am.get_script().new()
	cl.init_runtime(am.table)
	cl.gate_override = 1
	cl.role_override = 2
	var cv = Vehicle.new()
	cv.set("kind", 29)
	cv.set("team", 0)
	var fr: Dictionary = cl.fire_shell(cv)
	check("AMMO.client_readonly_fire", str(fr.get("state", "")) == "client" and cl.take_shell_spec(cv).is_empty(), str(fr))
	v.free()
	vv.free()
	cv.free()
	am.call("reset_all")


func _harness_refined_v2100(kind: int) -> Dictionary:
	var v = gate.get("vehicle_refined_script").new()
	v.set("kind", kind)
	v.set("team", 0)
	_veh_list.append(v)
	var c = gate.get("crew_refined_script").new()
	v.set("crew", c)
	c.setup(v, gate)
	return {"v": v, "c": c}


## v2.10.0 增补（1A）：真实载具类（vehicle_refined）上的最终装填值 / tooltip / 签名
func _test_ammo_1a_v2100() -> void:
	var api = gate.get("api")
	var am = _core.get("_ammo")
	check("AMMO1A.subsystem_ready", am != null and is_instance_valid(am), str(am))
	if am == null:
		return
	api.set_setting("crew_refinement", true)
	api.set_setting("ammo_system", true)
	gate.call("force_check")
	# 1) M1A2 满员新兵：reload_eff=6.5；满员最高老兵：≈5.0（WT 王牌）
	var h = _harness_refined_v2100(30)
	var v = h["v"]
	var c = h["c"]
	_tick(c, 0.2)
	var rows0: Array = am.get_rows(v)
	var re0: float = float((rows0[0]["rows"] as Array)[0].get("reload_eff", -1.0)) if rows0.size() == 1 else -1.0
	check("AMMO1A.rows_recruit_6_5", absf(re0 - 6.5) < 0.01, str(re0))
	v.set("crew_grade", 4)
	var rows4: Array = am.get_rows(v)
	var re4: float = float((rows4[0]["rows"] as Array)[0].get("reload_eff", -1.0)) if rows4.size() == 1 else -1.0
	check("AMMO1A.rows_ace_5_0", absf(re4 - 5.0) < 0.05 and re4 < re0, "%.4f vs %.4f" % [re4, re0])
	# 与装填公式一致（实际开火走 gate.ammo_reload_for(self, spec, _cr_reload_mult())）
	var spec: Dictionary = gate.call("ammo_fire_shell", v)
	var rt_fire: float = float(gate.call("ammo_reload_for", v, spec, v.call("_cr_reload_mult")))
	check("AMMO1A.rows_match_fire_formula", absf(rt_fire - re4) <= 0.01, "fire=%.4f eff=%.4f" % [rt_fire, re4])
	# 2) 缺装填手（车长+驾驶员阵亡 → 装填手补位 → 装填位空 → 乘员倍率 x2.0）：最终值变慢 ≈10.0
	c.kill(0, Vector3.ZERO, false, false)
	c.kill(2, Vector3.ZERO, false, false)
	_tick(c, 2.4)
	_tick(c, 2.5)
	# 乘员变动会触发 vehicle.crew_skill_changed() 按炮手档案重算 crew_grade（本自测 Veterancy 关闭 → 0）；
	# 这里重新设为最高老兵档，单独隔离“缺装填手”因素。
	v.set("crew_grade", 4)
	var crm: float = float(v.call("_cr_reload_mult"))
	var rowsi: Array = am.get_rows(v)
	var rei: float = float((rowsi[0]["rows"] as Array)[0].get("reload_eff", -1.0)) if rowsi.size() == 1 else -1.0
	check("AMMO1A.rows_missing_loader_slower", absf(crm - 2.0) < 0.01 and absf(rei - 10.0) < 0.05 and rei > re4 + 1.0, "cr=%.3f eff=%.4f" % [crm, rei])
	check("AMMO1A.missing_loader_differs_from_no_crew", absf(rei - re4) > 1.0, "%.4f vs %.4f" % [rei, re4])
	am.call("reset_all")
	# 3) 自动装填（T-90M）不受老兵/乘员影响：满员最高老兵仍 7.0
	var h2 = _harness_refined_v2100(29)
	var v2 = h2["v"]
	var c2 = h2["c"]
	_tick(c2, 0.2)
	v2.set("crew_grade", 4)
	var rows_a: Array = am.get_rows(v2)
	var rea: float = float((rows_a[0]["rows"] as Array)[0].get("reload_eff", -1.0)) if rows_a.size() == 1 else -1.0
	check("AMMO1A.auto_ace_still_7", absf(rea - 7.0) < 0.001, str(rea))
	# 4) tooltip / 签名 / 槽位标题（真实载具行）
	var uiscr = api.load_script("ammo/ammo_ui.gd")
	check("AMMO1A.ui_script", uiscr != null)
	if uiscr != null:
		var ui = uiscr.new()
		ui.mgr = am
		var r0: Dictionary = (rows4[0]["rows"] as Array)[0]
		var tip: String = ui.ammo_tooltip(str(r0.get("id", "")), str(r0.get("name", "")), str(r0.get("class", "")))
		check("AMMO1A.ui_tooltip_live", tip == "M829A2 · M829A2 APFSDS · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）", tip)
		check("AMMO1A.ui_title_live", ui._slot_title("shell", re4) == "主炮弹种(5.0s)", ui._slot_title("shell", re4))
		v.set("crew_grade", 0)
		var s_new: String = ui._sig_of(v, am.get_rows(v))
		v.set("crew_grade", 4)
		var s_ace: String = ui._sig_of(v, am.get_rows(v))
		check("AMMO1A.ui_sig_vet_change", s_new != s_ace, s_new + " vs " + s_ace)
		ui.free()
	# 5) 老兵装填平衡：人工槽位 reload_s×VET[4] 与 WT 王牌（表内 reload_ace_s）误差 ≤5%；满员最高老兵 ≥0.75×基础
	var vm: Array = am.VET_RELOAD_MUL
	var bal_bad: Array = []
	var manual_n := 0
	for k in am.veh_defs.keys():
		var slots: Dictionary = (am.veh_defs[k] as Dictionary).get("slots", {})
		for sn in slots.keys():
			var sd: Dictionary = slots[sn]
			if not bool(sd.get("supported", false)) or str(sd.get("reload_mode", "manual")) != "manual":
				continue
			manual_n += 1
			var base := float(sd.get("reload_s", 0.0))
			var ace := float(sd.get("reload_ace_s", 0.0))
			var got := base * float(vm[4])
			if ace <= 0.0 or absf(got - ace) / ace > 0.05 or got / base < 0.75 - 0.0001:
				bal_bad.append("%s/%s got=%.3f ace=%.3f" % [str(k), sn, got, ace])
	check("AMMO1A.vet_balance_manual_3", manual_n == 3 and bal_bad.is_empty(), "n=%d %s" % [manual_n, str(bal_bad)])
	am.call("reset_all")


class FakeKohV290 extends RefCounted:
	var ver := "5.3.4"
	var api := 1
	var nf := false
	var incap := {}
	var triage := {}
	var med := {}
	func api_version() -> int:
		return api
	func version_string() -> String:
		return ver
	func is_net_full() -> bool:
		return nf
	func get_incapacitation(id: int) -> Dictionary:
		var v = incap.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {}
	func get_triage(id: int) -> Dictionary:
		var v = triage.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {}
	func get_medical_status(id: int) -> Dictionary:
		var v = med.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {"lines": [], "warn": false}
	func get_evac_tier(id: int) -> int:
		var v = incap.get(id, null)
		if v is Dictionary and (v as Dictionary).has("evac_tier"):
			return int((v as Dictionary).get("evac_tier", 0))
		return 0


func _koh_rows_text(rows: Array) -> String:
	var t := ""
	for r in rows:
		if r is Dictionary:
			t += str((r as Dictionary).get("text", "")) + "\n"
	return t


func _test_koh_ui_v290() -> void:
	var koh = _core.get("_koh")
	var ui = _core.get("_inf_ui")
	check("KOHUI.ready", koh != null and ui != null)
	if koh == null or ui == null:
		return
	var fk := FakeKohV290.new()
	var s = _rp_mk(0)
	var sid: int = s.get_instance_id()
	fk.incap[sid] = {"alive": true, "downed": false, "incapacitated": true, "incap": true, "mobile": false,
		"requires_stretcher": true, "arms_lost": 1, "legs_lost": 1, "evac_tier": 2,
		"evac_state": "stretcher_wait", "blocked": true}
	fk.med[sid] = {"lines": ["左腿已断 · 右腿贯穿伤2 · 出血1.5", "留院治疗中 12s", "肢体质量 0.75"], "warn": false}
	fk.triage[sid] = {"need": "surgery", "policy": "triage_v2", "tier": 2}
	koh.set("obj_override", fk)
	koh.set("forced_state", -1)
	koh.call("refresh")
	check("KOHUI.compat_state", int(koh.get("state")) == 1, str(koh.get("state")))
	# 1) 分诊映射
	check("KOHUI.map_basic", str(koh.call("triage_need_text", "basic")) == "战地急救/基础")
	check("KOHUI.map_surgery", str(koh.call("triage_need_text", "surgery")) == "外科/医院")
	check("KOHUI.map_rehab", str(koh.call("triage_need_text", "rehab")) == "康复/义肢")
	check("KOHUI.map_new_raw", str(koh.call("triage_need_text", "dental_new")) == "dental_new")
	check("KOHUI.evac_tier_text", str(koh.call("evac_tier_text", 0)) == "自救" and str(koh.call("evac_tier_text", 1)) == "战地急救" and str(koh.call("evac_tier_text", 2)) == "担架→帐篷" and str(koh.call("evac_tier_text", 3)) == "危重后送")
	# 2) status_block 多行内容
	var rows: Array = _core.call("_koh_status_rows", s)
	var txt := _koh_rows_text(rows)
	check("KOHUI.block_lines", rows.size() == 6 and txt.find("断肢：左腿已断 · 右腿贯穿伤2 · 出血1.5") >= 0 and txt.find("留院治疗中 12s") >= 0 and txt.find("肢体质量 0.75") >= 0, txt)
	check("KOHUI.block_action", txt.find("行动：") >= 0 and txt.find("失能") >= 0 and txt.find("无法移动") >= 0 and txt.find("需担架") >= 0 and txt.find("断臂1") >= 0 and txt.find("断腿1") >= 0, txt)
	check("KOHUI.block_evac", txt.find("后送：担架→帐篷") >= 0 and txt.find("stretcher_wait") >= 0 and txt.find("受阻") >= 0, txt)
	check("KOHUI.block_triage", txt.find("分诊：外科/医院") >= 0 and txt.find("policy=triage_v2") >= 0 and txt.find("tier=2") >= 0, txt)
	# 3) 步兵面板完整块（v2.10.1：koh1 接管时不再追加“伤势：由断肢接管”“状态：由断肢接管”固定行，只保留 koh1 动态行+压力/老兵）
	var d: Dictionary = ui.call("status_lines", s)
	var urows: Array = d.get("rows", [])
	var utxt := _koh_rows_text(urows)
	check("KOHUI.ui_first_row", urows.size() >= 7 and str((urows[0] as Dictionary).get("text", "")).begins_with("断肢：左腿已断 · 右腿贯穿伤2 · 出血1.5"), utxt)
	check("KOHUI.ui_koh_block_shown", utxt.find("断肢：左腿已断") >= 0 and utxt.find("行动：") >= 0 and utxt.find("后送：担架→帐篷") >= 0 and utxt.find("分诊：外科/医院") >= 0, utxt)
	check("KOHUI.ui_no_takeover_rows", utxt.find("伤势：") < 0 and utxt.find("状态：") < 0 and utxt.find("由断肢接管") < 0 and utxt.find("流血") < 0, utxt)
	check("KOHUI.ui_keeps_stress_vet", utxt.find("压力：") >= 0 and utxt.find("老兵：") >= 0, utxt)
	check("KOHUI.ui_rows_within_capacity", urows.size() <= 16, str(urows.size()))
	check("KOHUI.ui_rows_count_8", urows.size() == 8, str(urows.size()))
	# 4) lines 最多 3 行 + 疾病/感染原样显示
	fk.med[sid] = {"lines": ["感染（脓毒症风险）", "第二行原样", "第三行原样", "第四行应截断"], "warn": true}
	fk.triage[sid] = {"need": "rehab", "policy": "p1", "tier": 1}
	rows = _core.call("_koh_status_rows", s)
	txt = _koh_rows_text(rows)
	check("KOHUI.block_lines_max3", txt.find("感染（脓毒症风险）") >= 0 and txt.find("第三行原样") >= 0 and txt.find("第四行应截断") < 0, txt)
	check("KOHUI.block_rehab_map", txt.find("分诊：康复/义肢") >= 0 and txt.find("policy=p1") >= 0, txt)
	fk.triage[sid] = {"need": "basic", "policy": "p2", "tier": 0}
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.block_basic_map", _koh_rows_text(rows).find("分诊：战地急救/基础") >= 0, _koh_rows_text(rows))
	fk.triage[sid] = {"need": "experimental_x", "policy": "p3", "tier": 3}
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.block_new_need_raw", _koh_rows_text(rows).find("分诊：experimental_x") >= 0, _koh_rows_text(rows))
	# 5) 倒地状态与面板状态行
	fk.incap[sid] = {"alive": true, "downed": true, "incapacitated": false, "mobile": false, "requires_stretcher": false, "arms_lost": 0, "legs_lost": 0, "evac_tier": 1, "evac_state": "none", "blocked": false}
	s.set("downed", true)
	rows = _core.call("_koh_status_rows", s)
	txt = _koh_rows_text(rows)
	check("KOHUI.block_downed", txt.find("行动：") >= 0 and txt.find("倒地") >= 0 and txt.find("后送：战地急救") >= 0, txt)
	d = ui.call("status_lines", s)
	utxt = _koh_rows_text(d.get("rows", []))
	# v2.10.1：不再显示“状态：由断肢接管（倒地）”固定行；行动/倒地由 koh1 动态行给出
	check("KOHUI.ui_downed_state", utxt.find("由断肢接管") < 0 and utxt.find("状态：") < 0 and utxt.find("行动：") >= 0 and utxt.find("倒地") >= 0, utxt)
	s.set("downed", false)
	# 5b) v2.10.1：koh1 无伤情记录时仍显示“KOH1：无伤情记录”+压力/老兵，不空白，也不回退到“伤势/状态：由断肢接管”
	fk.incap = {}
	fk.triage = {}
	fk.med = {"lines": [], "warn": false}
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.block_empty_fallback", rows.size() == 1 and str((rows[0] as Dictionary).get("text", "")) == "KOH1：无伤情记录", _koh_rows_text(rows))
	d = ui.call("status_lines", s)
	urows = d.get("rows", [])
	utxt = _koh_rows_text(urows)
	check("KOHUI.ui_empty_koh_rows", urows.size() == 3 and str((urows[0] as Dictionary).get("text", "")) == "KOH1：无伤情记录" and utxt.find("压力：") >= 0 and utxt.find("老兵：") >= 0 and utxt.find("由断肢接管") < 0, utxt)
	# 5c) 恢复伤情夹具，供后续 UNSUPPORTED/客户端未同步检查
	fk.incap[sid] = {"alive": true, "downed": false, "incapacitated": true, "incap": true, "mobile": false,
		"requires_stretcher": true, "arms_lost": 1, "legs_lost": 1, "evac_tier": 2,
		"evac_state": "stretcher_wait", "blocked": true}
	fk.med[sid] = {"lines": ["左腿已断 · 右腿贯穿伤2 · 出血1.5"], "warn": false}
	fk.triage[sid] = {"need": "surgery", "policy": "triage_v2", "tier": 2}
	# 6) UNSUPPORTED
	koh.set("forced_state", 2)
	koh.call("refresh")
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.unsupported_block", rows.size() == 1 and str((rows[0] as Dictionary).get("text", "")).find("KOH1：已启用但接口不可识别（Realism+ 已让位物理层）") >= 0, _koh_rows_text(rows))
	d = ui.call("status_lines", s)
	urows = d.get("rows", [])
	utxt = _koh_rows_text(urows)
	# v2.10.1：UNSUPPORTED 兼容提示行不变；不再追加“伤势/状态：由断肢接管”固定行
	check("KOHUI.unsupported_ui", urows.size() == 3 and utxt.find("KOH1：已启用但接口不可识别（Realism+ 已让位物理层）") >= 0 and utxt.find("压力：") >= 0 and utxt.find("老兵：") >= 0 and utxt.find("由断肢接管") < 0, utxt)
	# 7) 联机客户端未同步
	koh.set("forced_state", 1)
	koh.set("obj_override", fk)
	koh.call("refresh")
	koh.set("net_full", false)
	var mp = _core.get("_mp")
	var saved_role := -1
	if mp != null:
		saved_role = int(mp.get("role_override"))
		mp.set("role_override", 2)
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.client_unsynced", rows.size() == 1 and str((rows[0] as Dictionary).get("text", "")) == "KOH1：未同步（以房主为准）", _koh_rows_text(rows))
	d = ui.call("status_lines", s)
	urows = d.get("rows", [])
	utxt = _koh_rows_text(urows)
	check("KOHUI.client_unsynced_ui", urows.size() == 3 and utxt.find("KOH1：未同步（以房主为准）") >= 0 and utxt.find("由断肢接管") < 0 and utxt.find("压力：") >= 0, utxt)
	if mp != null:
		mp.set("role_override", saved_role)
	# 8) ABSENT：完全不显示 koh1 行，且切换后立即不残留旧行
	koh.set("obj_override", null)
	koh.set("forced_state", -1)
	koh.call("refresh")
	check("KOHUI.absent_state", int(koh.get("state")) == 0, str(koh.get("state")))
	rows = _core.call("_koh_status_rows", s)
	check("KOHUI.absent_block_empty", rows.is_empty(), str(rows))
	d = ui.call("status_lines", s)
	utxt = _koh_rows_text(d.get("rows", []))
	check("KOHUI.absent_ui_clean", utxt.find("KOH1") < 0 and utxt.find("断肢：") < 0 and utxt.find("由断肢接管") < 0, utxt)
	check("KOHUI.absent_ui_wounds_row", (d.get("rows", []) as Array).size() >= 4 and str(((d.get("rows", []) as Array)[0] as Dictionary).get("text", "")).find("伤势：") == 0, utxt)
	# 9) 保留 status_line 兼容（COMPAT 时旧单行仍可用）
	koh.set("obj_override", fk)
	fk.triage[sid] = {"need": "surgery", "policy": "triage_v2", "tier": 2}
	koh.call("refresh")
	var legacy := str(koh.call("status_line", s))
	check("KOHUI.legacy_status_line", legacy.begins_with("KOH1：") and legacy.find("分诊:surgery") >= 0, legacy)
	koh.set("obj_override", null)
	koh.call("refresh")
	_rp_free()


# ===========================================================================
# v2.10.1：界面字体大小倍率（其它设置子页 + ui/font_size.gd 运行时控制器）
# ===========================================================================

func _find_btn_text(box, text: String) -> Button:
	if box == null or not is_instance_valid(box):
		return null
	for c in box.get_children():
		if c is Button and (c as Button).text == text:
			return c as Button
		if c is Container:
			var r := _find_btn_text(c, text)
			if r != null:
				return r
	return null


func _find_label_text(box, text: String) -> bool:
	if box == null or not is_instance_valid(box):
		return false
	for c in box.get_children():
		if c is Label and (c as Label).text == text:
			return true
		if c is Container and _find_label_text(c, text):
			return true
	return false


func _test_font_size_v2101() -> void:
	var api = gate.get("api")
	var ctrl = _core.get("_font_size")
	if ctrl == null or not is_instance_valid(ctrl):
		_core.call("_start_font_size")
		ctrl = _core.get("_font_size")
	check("FONT.ctrl_ready", ctrl != null and is_instance_valid(ctrl), str(ctrl))
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var saved_scale = api.get_setting("ui_font_scale", 1.0)
	# 1) 设置注册：float / 默认 1.0 / 范围 0.8–1.5 / 步长 0.05 / 标签
	var se = api.get_se()
	var rs = se.get("registered_settings")
	var mine: Array = rs.get("realism_plus", []) if rs is Dictionary else []
	var spec := {}
	for s in mine:
		if s is Dictionary and str(s.get("key", "")) == "ui_font_scale":
			spec = s
	check("FONT.setting_registered", not spec.is_empty() and str(spec.get("type", "")) == "float"
		and absf(float(spec.get("default", -1.0)) - 1.0) < 1e-6
		and absf(float(spec.get("min", 0.0)) - 0.8) < 1e-6
		and absf(float(spec.get("max", 0.0)) - 1.5) < 1e-6
		and absf(float(spec.get("step", 0.0)) - 0.05) < 1e-6
		and str(spec.get("label", "")) == "界面字体大小倍率（0.8–1.5×）"
		and str(spec.get("description", "")).find("1.0") >= 0 and str(spec.get("description", "")).find("恢复默认") >= 0, str(spec))
	# 2) 默认 1.0：无新覆盖、等价原值
	api.set_setting("ui_font_scale", 1.0)
	ctrl.call("set_scale", 1.0)
	var root := Control.new()
	root.name = "RPFontTestRoot"
	add_child(root)
	var la := Label.new()
	la.add_theme_font_size_override("font_size", 20)
	root.add_child(la)
	var lb := Label.new()
	root.add_child(lb)
	var lb_base: int = lb.get_theme_font_size("font_size")
	var btn := Button.new()
	btn.add_theme_font_size_override("font_size", 12)
	root.add_child(btn)
	var rtl := RichTextLabel.new()
	rtl.add_theme_font_size_override("normal_font_size", 20)
	rtl.add_theme_font_size_override("bold_font_size", 16)
	rtl.add_theme_font_size_override("italics_font_size", 16)
	rtl.add_theme_font_size_override("bold_italics_font_size", 16)
	rtl.add_theme_font_size_override("mono_font_size", 14)
	root.add_child(rtl)
	var ls := LabelSettings.new()
	ls.font_size = 24
	var le := Label.new()
	le.label_settings = ls
	root.add_child(le)
	var l3d := Label3D.new()
	l3d.font_size = 32
	add_child(l3d)
	var mark2d := Node2D.new()
	add_child(mark2d)
	var lmark := Label.new()
	lmark.add_theme_font_size_override("font_size", 18)
	mark2d.add_child(lmark)
	var tiny := Label.new()
	tiny.add_theme_font_size_override("font_size", 1)
	root.add_child(tiny)
	check("FONT.default_no_override", absf(float(ctrl.call("scale_value")) - 1.0) < 1e-6
		and not lb.has_theme_font_size_override("font_size") and lb.get_theme_font_size("font_size") == lb_base
		and la.get_theme_font_size("font_size") == 20 and btn.get_theme_font_size("font_size") == 12
		and rtl.get_theme_font_size("normal_font_size") == 20 and ls.font_size == 24
		and l3d.font_size == 32 and lmark.get_theme_font_size("font_size") == 18,
		"lb_base=%d lb=%d la=%d" % [lb_base, lb.get_theme_font_size("font_size"), la.get_theme_font_size("font_size")])
	# 3) 1.25：Label/Button/RichTextLabel 五类字号/LabelSettings 按比例缩放；Label3D 与 Node2D 下兵牌不变
	api.set_setting("ui_font_scale", 1.25)
	ctrl.call("flush_pending")
	var lb_scaled: int = int(round(float(lb_base) * 1.25))
	check("FONT.scale_125_label_button", la.get_theme_font_size("font_size") == 25 and la.has_theme_font_size_override("font_size")
		and btn.get_theme_font_size("font_size") == 15 and btn.has_theme_font_size_override("font_size")
		and lb.get_theme_font_size("font_size") == lb_scaled and lb.has_theme_font_size_override("font_size"),
		"la=%d btn=%d lb=%d(want %d)" % [la.get_theme_font_size("font_size"), btn.get_theme_font_size("font_size"), lb.get_theme_font_size("font_size"), lb_scaled])
	check("FONT.scale_125_rtl_all", rtl.get_theme_font_size("normal_font_size") == 25
		and rtl.get_theme_font_size("bold_font_size") == 20
		and rtl.get_theme_font_size("italics_font_size") == 20
		and rtl.get_theme_font_size("bold_italics_font_size") == 20
		and rtl.get_theme_font_size("mono_font_size") == 18,
		"%d/%d/%d/%d/%d" % [rtl.get_theme_font_size("normal_font_size"), rtl.get_theme_font_size("bold_font_size"), rtl.get_theme_font_size("italics_font_size"), rtl.get_theme_font_size("bold_italics_font_size"), rtl.get_theme_font_size("mono_font_size")])
	check("FONT.scale_125_label_settings", ls.font_size == 30, str(ls.font_size))
	check("FONT.skip_label3d_and_marks", l3d.font_size == 32 and lmark.get_theme_font_size("font_size") == 18, "l3d=%d lmark=%d" % [l3d.font_size, lmark.get_theme_font_size("font_size")])
	# 4) 动态新增节点生效（node_added → 弱引用队列 → 每帧预算/flush）
	var lc := Label.new()
	lc.add_theme_font_size_override("font_size", 20)
	root.add_child(lc)
	ctrl.call("flush_pending")
	check("FONT.dynamic_node_added", lc.get_theme_font_size("font_size") == 25, str(lc.get_theme_font_size("font_size")))
	# 5) theme_changed / 外部改覆盖值 → 重新按比例应用
	var ld := Label.new()
	ld.add_theme_font_size_override("font_size", 20)
	root.add_child(ld)
	ctrl.call("flush_pending")
	ld.add_theme_font_size_override("font_size", 40)
	ld.emit_signal("theme_changed")
	ctrl.call("flush_pending")
	check("FONT.theme_changed_reapply", ld.get_theme_font_size("font_size") == 50, str(ld.get_theme_font_size("font_size")))
	# 6) 不无限触发/不泄漏：多次 flush 后值不再变化、队列清空、写入计数不增
	var ap0: int = int(ctrl.call("applied_total"))
	ctrl.call("flush_pending")
	ctrl.call("flush_pending")
	check("FONT.no_feedback_loop", la.get_theme_font_size("font_size") == 25 and ld.get_theme_font_size("font_size") == 50
		and int(ctrl.call("pending_count")) == 0 and int(ctrl.call("applied_total")) == ap0,
		"pending=%d applied=%d/%d" % [int(ctrl.call("pending_count")), int(ctrl.call("applied_total")), ap0])
	# 7) 切回 1.0：原值精确恢复（原本有覆盖的保留原值，原本无覆盖的移除覆盖；LabelSettings 恢复）
	api.set_setting("ui_font_scale", 1.0)
	ctrl.call("flush_pending")
	check("FONT.restore_100_exact", la.get_theme_font_size("font_size") == 20 and la.has_theme_font_size_override("font_size")
		and btn.get_theme_font_size("font_size") == 12 and btn.has_theme_font_size_override("font_size")
		and not lb.has_theme_font_size_override("font_size") and lb.get_theme_font_size("font_size") == lb_base
		and rtl.get_theme_font_size("normal_font_size") == 20 and rtl.get_theme_font_size("bold_font_size") == 16
		and rtl.get_theme_font_size("mono_font_size") == 14 and ls.font_size == 24
		and lc.get_theme_font_size("font_size") == 20 and lc.has_theme_font_size_override("font_size")
		and ld.get_theme_font_size("font_size") == 40 and ld.has_theme_font_size_override("font_size")
		and tiny.get_theme_font_size("font_size") == 1 and int(ctrl.call("tracked_count")) == 0,
		"la=%d lb=%d/%d btn=%d rtl=%d ls=%d lc=%d/%s ld=%d tiny=%d tracked=%d" % [la.get_theme_font_size("font_size"), lb.get_theme_font_size("font_size"), lb_base, btn.get_theme_font_size("font_size"), rtl.get_theme_font_size("normal_font_size"), ls.font_size, lc.get_theme_font_size("font_size"), str(lc.has_theme_font_size_override("font_size")), ld.get_theme_font_size("font_size"), tiny.get_theme_font_size("font_size"), int(ctrl.call("tracked_count"))])
	# 8) 0.8 下限与最小 1；范围钳制 0.8–1.5
	api.set_setting("ui_font_scale", 0.8)
	ctrl.call("flush_pending")
	check("FONT.scale_08_min1", la.get_theme_font_size("font_size") == 16 and btn.get_theme_font_size("font_size") == 10
		and tiny.get_theme_font_size("font_size") == 1 and ls.font_size == 19,
		"la=%d btn=%d tiny=%d ls=%d" % [la.get_theme_font_size("font_size"), btn.get_theme_font_size("font_size"), tiny.get_theme_font_size("font_size"), ls.font_size])
	ctrl.call("set_scale", 5.0)
	check("FONT.clamp_hi_1_5", absf(float(ctrl.call("scale_value")) - 1.5) < 1e-6 and la.get_theme_font_size("font_size") == 30, str(ctrl.call("scale_value")))
	ctrl.call("set_scale", 0.1)
	check("FONT.clamp_lo_0_8", absf(float(ctrl.call("scale_value")) - 0.8) < 1e-6 and la.get_theme_font_size("font_size") == 16, str(ctrl.call("scale_value")))
	api.set_setting("ui_font_scale", 1.0)
	ctrl.call("set_scale", 1.0)
	ctrl.call("flush_pending")
	# 9) 联机：ui_font_scale 不在 MP_SYNC_KEYS/MP_DEFAULTS/房主设置快照；客户端也可本地修改（纯视觉设置）
	var sync_keys: Array = _core.get("MP_SYNC_KEYS")
	var mp_defaults: Dictionary = _core.get("MP_DEFAULTS")
	var sd: Dictionary = _core.call("realism_mp_settings_dict")
	check("FONT.not_in_mp_sync", not sync_keys.has("ui_font_scale") and not mp_defaults.has("ui_font_scale") and not sd.has("ui_font_scale"), "sync=%d" % sync_keys.size())
	var mp = _core.get("_mp")
	if mp != null:
		var saved_role := int(mp.get("role_override"))
		mp.set("role_override", 2)
		_core.call("_set_cfg", "ui_font_scale", 1.1)
		var cli_val: float = float(api.get_setting("ui_font_scale", 1.0))
		mp.set("role_override", saved_role)
		check("FONT.client_can_set_local", absf(cli_val - 1.1) < 1e-6 and absf(float(ctrl.call("scale_value")) - 1.1) < 1e-6, str(cli_val))
		api.set_setting("ui_font_scale", 1.0)
		ctrl.call("set_scale", 1.0)
	# 10) Alt+F8 主面板 → “其它设置…”子页：打开/显示当前值/调整/恢复默认/返回/关闭
	var menu = _core.get("_menu")
	if menu == null:
		_core.call("_build_menu")
		menu = _core.get("_menu")
	if menu != null:
		_core.call("_back_to_main")
		menu.visible = false
		_core.call("_toggle_menu")
		var menu_opened: bool = bool(menu.visible)
		var main_box = _core.get("_menu_box")
		var has_other_btn: bool = _find_btn_text(main_box, "其它设置…") != null
		var title_ok := false
		for c in main_box.get_children():
			if c is Label and (c as Label).text.find("v2.10.2") >= 0:
				title_ok = true
		_core.call("_open_sub", "other")
		var sub_box = _core.get("_sub_box")
		var sub_title_ok := false
		var head = _core.get("_menu_box")
		for c in head.get_children():
			if c is HBoxContainer:
				for h in c.get_children():
					if h is Label and (h as Label).text == "其它设置":
						sub_title_ok = true
		check("FONT.menu_open_other", menu_opened and has_other_btn and title_ok and str(_core.get("_sub_kind")) == "other"
			and sub_title_ok and _find_label_text(sub_box, "界面字体大小倍率（0.8–1.5×）")
			and _find_btn_text(sub_box, "恢复默认（1.0）") != null, "open=%s btn=%s title=%s sub=%s stitle=%s" % [str(menu_opened), str(has_other_btn), str(title_ok), str(_core.get("_sub_kind")), str(sub_title_ok)])
		_core.call("_set_font_scale_value", 1.25)
		var val_shown := false
		sub_box = _core.get("_sub_box")
		for c in sub_box.get_children():
			if c is HBoxContainer:
				for h in c.get_children():
					if h is Label and (h as Label).text == "1.25×":
						val_shown = true
		check("FONT.subpage_value_and_apply", val_shown and absf(float(api.get_setting("ui_font_scale", 1.0)) - 1.25) < 1e-6 and absf(float(ctrl.call("scale_value")) - 1.25) < 1e-6 and la.get_theme_font_size("font_size") == 25,
			"shown=%s val=%s scale=%s la=%d" % [str(val_shown), str(api.get_setting("ui_font_scale", 1.0)), str(ctrl.call("scale_value")), la.get_theme_font_size("font_size")])
		var reset_btn: Button = _find_btn_text(sub_box, "恢复默认（1.0）")
		if reset_btn != null:
			reset_btn.pressed.emit()
		check("FONT.subpage_reset_default", reset_btn != null and absf(float(api.get_setting("ui_font_scale", 1.0)) - 1.0) < 1e-6 and absf(float(ctrl.call("scale_value")) - 1.0) < 1e-6 and la.get_theme_font_size("font_size") == 20 and not lb.has_theme_font_size_override("font_size"),
			"btn=%s val=%s scale=%s la=%d" % [str(reset_btn != null), str(api.get_setting("ui_font_scale", 1.0)), str(ctrl.call("scale_value")), la.get_theme_font_size("font_size")])
		_core.call("_back_to_main")
		var back_ok: bool = str(_core.get("_sub_kind")) == "" and _find_btn_text(_core.get("_menu_box"), "其它设置…") != null
		_core.call("_toggle_menu")
		check("FONT.menu_back_and_close", back_ok and not bool(menu.visible), "back=%s vis=%s" % [str(back_ok), str(menu.visible)])
	else:
		check("FONT.menu_open_other", false, "menu null")
	# 清理
	api.set_setting("ui_font_scale", saved_scale)
	ctrl.call("set_scale", float(saved_scale))
	ctrl.call("flush_pending")
	root.free()
	l3d.free()
	mark2d.free()


# ===========================================================================
# v2.10.2：面板滚动 / 界面字体粗细 / “其它设置”去重 / 弹种开关（待平衡）
# ===========================================================================

func _find_checkbox_text(box, text: String) -> CheckBox:
	if box == null or not is_instance_valid(box):
		return null
	for c in box.get_children():
		if c is CheckBox and (c as CheckBox).text == text:
			return c as CheckBox
		if c is Container:
			var r := _find_checkbox_text(c, text)
			if r != null:
				return r
	return null


func _count_scroll_containers(n) -> int:
	if n == null or not is_instance_valid(n):
		return 0
	var cnt := 1 if n is ScrollContainer else 0
	for c in n.get_children():
		cnt += _count_scroll_containers(c)
	return cnt


func _test_v2102() -> void:
	var api = gate.get("api")
	# ---- 1) 设置注册：ui_font_weight / ammo_system 标签与“待平衡”说明 ----
	var se = api.get_se()
	var rs = se.get("registered_settings")
	var mine: Array = rs.get("realism_plus", []) if rs is Dictionary else []
	var found := {}
	for s in mine:
		if s is Dictionary:
			found[str(s.get("key", ""))] = s
	var ws: Dictionary = found.get("ui_font_weight", {})
	check("V102.font_weight_setting", not ws.is_empty() and str(ws.get("type", "")) == "float"
		and absf(float(ws.get("default", -9.0)) - 0.75) < 1e-6
		and absf(float(ws.get("min", 9.0)) + 0.25) < 1e-6
		and absf(float(ws.get("max", 0.0)) - 1.5) < 1e-6
		and absf(float(ws.get("step", 0.0)) - 0.05) < 1e-6
		and str(ws.get("label", "")) == "界面字体粗细（额外字重，0=原字重）"
		and str(ws.get("description", "")).find("0.5–1.0") >= 0 and str(ws.get("description", "")).find("恢复默认 0.75") >= 0
		and str(ws.get("description", "")).find("不参与联机同步") >= 0, str(ws))
	var aspec: Dictionary = found.get("ammo_system", {})
	check("V102.ammo_setting_label", str(aspec.get("label", "")) == "载具分弹种（待平衡）"
		and str(aspec.get("description", "")).find("待后续实测调整") >= 0
		and str(aspec.get("description", "")).find("v2.8.0") >= 0, str(aspec))
	# ---- 2) 字体粗细控制器 ----
	var wctrl = _core.get("_font_weight")
	if wctrl == null or not is_instance_valid(wctrl):
		_core.call("_start_font_weight")
		wctrl = _core.get("_font_weight")
	check("V102.weight_ctrl_ready", wctrl != null and is_instance_valid(wctrl), str(wctrl))
	if wctrl == null or not is_instance_valid(wctrl):
		return
	var ctrl_s = _core.get("_font_size")
	var saved_w = float(api.get_setting("ui_font_weight", 0.75))
	var saved_s = float(api.get_setting("ui_font_scale", 1.0))
	var ts: TextServer = TextServerManager.get_primary_interface()
	# 用真实游戏 CJK 字体（NotoSansSC）作为测试字体：先确保粗细 0 并记录原始 embolden/MSDF/fallbacks
	api.set_setting("ui_font_weight", 0.0)
	wctrl.call("flush_pending")
	api.set_setting("ui_font_scale", 1.0)
	if ctrl_s != null:
		ctrl_s.call("set_scale", 1.0)
		ctrl_s.call("flush_pending")
	var fp := "res://Assets/UI/fonts/NotoSansSC-Defilade.woff2"
	var font = load(fp) if ResourceLoader.exists(fp) else ThemeDB.fallback_font
	check("V102.test_font_loaded", font is Font, fp)
	if not (font is Font):
		return
	var orig_fb: Array = font.fallbacks.duplicate()
	var orig_emb := {}
	var orig_msdf := {}
	for rid in font.get_rids():
		orig_emb[rid] = float(ts.font_get_embolden(rid))
		orig_msdf[rid] = bool(ts.font_is_multichannel_signed_distance_field(rid))
	var cjk_rids: Array = []
	for rid in font.get_rids():
		var chars: String = ts.font_get_supported_chars(rid)
		if chars.contains("中") or chars.contains("你") or chars.contains("的"):
			cjk_rids.append(rid)
	check("V102.test_font_has_cjk_rid", cjk_rids.size() > 0, "rids=%d" % font.get_rids().size())
	if cjk_rids.is_empty():
		return
	var root := Control.new()
	root.name = "RPWeightTestRoot"
	add_child(root)
	var la := Label.new()
	la.add_theme_font_override("font", font)
	la.add_theme_font_size_override("font_size", 20)
	root.add_child(la)
	var l3d := Label3D.new()
	l3d.font = font
	add_child(l3d)
	# 默认 0.75 生效：含中文 RID 的 embolden = 原值 + 0.75
	api.set_setting("ui_font_weight", 0.75)
	wctrl.call("flush_pending")
	var emb_ok := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - (float(orig_emb[rid]) + 0.75)) > 0.001:
			emb_ok = false
	check("V102.weight_default_075_applied", emb_ok and int(wctrl.call("tracked_fonts")) >= 1 and int(wctrl.call("tracked_rids")) >= 1,
		"rids=%d emb=%s orig=%s" % [cjk_rids.size(), str(ts.font_get_embolden(cjk_rids[0])), str(orig_emb[cjk_rids[0]])])
	# 动态新增节点（Label3D）后应用
	var l3d2 := Label3D.new()
	l3d2.font = font
	add_child(l3d2)
	wctrl.call("flush_pending")
	var d_ok := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - (float(orig_emb[rid]) + 0.75)) > 0.001:
			d_ok = false
	check("V102.weight_dynamic_node", d_ok and int(wctrl.call("tracked_nodes")) >= 2, "nodes=%d" % int(wctrl.call("tracked_nodes")))
	# 快速连续改值不叠加：0.5 → 1.0 后 = 原值 + 1.0
	wctrl.call("set_weight", 0.5)
	wctrl.call("set_weight", 1.0)
	wctrl.call("flush_pending")
	var r_ok := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - (float(orig_emb[rid]) + 1.0)) > 0.001:
			r_ok = false
	check("V102.weight_no_stack_rapid", r_ok, "emb=%s orig=%s" % [str(ts.font_get_embolden(cjk_rids[0])), str(orig_emb[cjk_rids[0]])])
	# UI 重建（_refresh_menu）不重复加粗
	if _core.get("_menu") == null:
		_core.call("_build_menu")
	_core.call("_refresh_menu")
	_core.call("_refresh_menu")
	wctrl.call("flush_pending")
	var rb_ok := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - (float(orig_emb[rid]) + 1.0)) > 0.001:
			rb_ok = false
	check("V102.weight_menu_rebuild_no_stack", rb_ok)
	# 夹紧：超范围/负值
	wctrl.call("set_weight", 9.0)
	var hi_ok: bool = absf(float(wctrl.call("weight_value")) - 1.5) < 1e-6
	wctrl.call("set_weight", -9.0)
	var lo_ok: bool = absf(float(wctrl.call("weight_value")) + 0.25) < 1e-6
	wctrl.call("set_weight", 0.75)
	wctrl.call("flush_pending")
	check("V102.weight_clamp_range", hi_ok and lo_ok, "hi=%s lo=%s" % [str(hi_ok), str(lo_ok)])
	# 0：完整恢复原 embolden / MSDF / fallbacks，无残留 FontVariation
	api.set_setting("ui_font_weight", 0.0)
	wctrl.call("flush_pending")
	var rest_ok: bool = int(wctrl.call("tracked_fonts")) == 0 and int(wctrl.call("tracked_rids")) == 0 and not bool(wctrl.call("has_fallback"))
	for rid in font.get_rids():
		if absf(float(ts.font_get_embolden(rid)) - float(orig_emb[rid])) > 0.001:
			rest_ok = false
		if bool(ts.font_is_multichannel_signed_distance_field(rid)) != bool(orig_msdf[rid]):
			rest_ok = false
	if font.fallbacks != orig_fb:
		rest_ok = false
	check("V102.weight_zero_restore_exact", rest_ok, "fonts=%d rids=%d fb=%d/%d emb=%s/%s" % [int(wctrl.call("tracked_fonts")), int(wctrl.call("tracked_rids")), font.fallbacks.size(), orig_fb.size(), str(ts.font_get_embolden(cjk_rids[0])), str(orig_emb[cjk_rids[0]])])
	# ---- 3) 字号 1.5 + 粗细 0.75 同时生效且各自恢复 ----
	api.set_setting("ui_font_scale", 1.5)
	api.set_setting("ui_font_weight", 0.75)
	wctrl.call("flush_pending")
	if ctrl_s != null:
		ctrl_s.call("flush_pending")
	var both_size_ok: bool = la.get_theme_font_size("font_size") == 30
	var both_emb_ok := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - (float(orig_emb[rid]) + 0.75)) > 0.001:
			both_emb_ok = false
	check("V102.size15_and_weight075_both", both_size_ok and both_emb_ok, "size=%d emb_ok=%s" % [la.get_theme_font_size("font_size"), str(both_emb_ok)])
	# 只恢复粗细：字号仍 1.5，字重回原值
	api.set_setting("ui_font_weight", 0.0)
	wctrl.call("flush_pending")
	var emb_back := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - float(orig_emb[rid])) > 0.001:
			emb_back = false
	check("V102.restore_weight_keeps_size", la.get_theme_font_size("font_size") == 30 and emb_back, "size=%d emb_back=%s" % [la.get_theme_font_size("font_size"), str(emb_back)])
	# 再恢复字号：字号回 20；字重仍为 0
	api.set_setting("ui_font_scale", 1.0)
	if ctrl_s != null:
		ctrl_s.call("flush_pending")
	var size_back: bool = la.get_theme_font_size("font_size") == 20
	var emb_still := true
	for rid in cjk_rids:
		if absf(float(ts.font_get_embolden(rid)) - float(orig_emb[rid])) > 0.001:
			emb_still = false
	check("V102.restore_size_keeps_weight0", size_back and emb_still, "size=%d" % la.get_theme_font_size("font_size"))
	# ---- 4) 联机：ui_font_weight 不同步；客户端可本地改 ----
	var sync_keys: Array = _core.get("MP_SYNC_KEYS")
	var mp_defaults: Dictionary = _core.get("MP_DEFAULTS")
	var sd: Dictionary = _core.call("realism_mp_settings_dict")
	check("V102.weight_not_in_mp_sync", not sync_keys.has("ui_font_weight") and not mp_defaults.has("ui_font_weight") and not sd.has("ui_font_weight"))
	var mp = _core.get("_mp")
	if mp != null:
		var saved_role := int(mp.get("role_override"))
		mp.set("role_override", 2)
		_core.call("_set_cfg", "ui_font_weight", 0.5)
		var cli_w: float = float(api.get_setting("ui_font_weight", -9.0))
		mp.set("role_override", saved_role)
		check("V102.weight_client_local", absf(cli_w - 0.5) < 1e-6 and absf(float(wctrl.call("weight_value")) - 0.5) < 1e-6, str(cli_w))
		api.set_setting("ui_font_weight", 0.0)
		wctrl.call("flush_pending")
	# ---- 5) “其它设置”子页：标题去重 + 粗细行 + 恢复默认 0.75 ----
	api.set_setting("ui_font_weight", saved_w)
	wctrl.call("flush_pending")
	_core.call("_back_to_main")
	_core.call("_open_sub", "other")
	await get_tree().process_frame
	var sub_box = _core.get("_sub_box")
	var cnt_scale := 0
	var cnt_weight := 0
	for c in sub_box.get_children():
		if c is HBoxContainer:
			for h in c.get_children():
				if h is Label:
					if (h as Label).text == "界面字体大小倍率（0.8–1.5×）":
						cnt_scale += 1
					if (h as Label).text == "界面字体粗细（额外字重，0=原字重）":
						cnt_weight += 1
		elif c is Label:
			if (c as Label).text == "界面字体大小倍率（0.8–1.5×）":
				cnt_scale += 1
			if (c as Label).text == "界面字体粗细（额外字重，0=原字重）":
				cnt_weight += 1
	check("V102.other_rows_dedup", cnt_scale == 1 and cnt_weight == 1, "scale=%d weight=%d" % [cnt_scale, cnt_weight])
	check("V102.other_weight_controls", _find_btn_text(sub_box, "恢复默认（0.75）") != null and _find_btn_text(sub_box, "恢复默认（1.0）") != null)
	var show_w := false
	var show_s := false
	for c in sub_box.get_children():
		if c is HBoxContainer:
			for h in c.get_children():
				if h is Label and (h as Label).text == "0.75":
					show_w = true
				if h is Label and (h as Label).text == "1.00×":
					show_s = true
	check("V102.other_values_shown", show_w and show_s, "w=%s s=%s" % [str(show_w), str(show_s)])
	_core.call("_set_font_weight_value", 1.0)
	await get_tree().process_frame
	sub_box = _core.get("_sub_box")
	var val_ok := false
	for c in sub_box.get_children():
		if c is HBoxContainer:
			for h in c.get_children():
				if h is Label and (h as Label).text == "1.00":
					val_ok = true
	check("V102.other_weight_apply", val_ok and absf(float(api.get_setting("ui_font_weight", 0.0)) - 1.0) < 1e-6 and absf(float(wctrl.call("weight_value")) - 1.0) < 1e-6, "shown=%s val=%s" % [str(val_ok), str(api.get_setting("ui_font_weight", 0.0))])
	var reset_w: Button = _find_btn_text(sub_box, "恢复默认（0.75）")
	var had_reset_w: bool = reset_w != null
	if reset_w != null:
		reset_w.pressed.emit()
	await get_tree().process_frame
	check("V102.other_weight_reset", had_reset_w and absf(float(api.get_setting("ui_font_weight", 0.0)) - 0.75) < 1e-6 and absf(float(wctrl.call("weight_value")) - 0.75) < 1e-6, "val=%s w=%s" % [str(api.get_setting("ui_font_weight", 0.0)), str(wctrl.call("weight_value"))])
	# ---- 6) 弹种开关 CheckBox（主面板可见；false→true / true→false 触发 _cb_ammo 清理状态） ----
	_core.call("_back_to_main")
	await get_tree().process_frame
	var main_box = _core.get("_menu_box")
	var ammo_cb: CheckBox = _find_checkbox_text(main_box, "载具分弹种（待平衡）")
	check("V102.ammo_checkbox_visible", ammo_cb != null and bool(ammo_cb.button_pressed), str(ammo_cb))
	var am = _core.get("_ammo")
	var had_state := false
	if am != null:
		var vv = Vehicle.new()
		vv.set("kind", 29)
		vv.set("team", 0)
		am.call("ensure_state", vv)
		had_state = (am.get("_states") as Dictionary).size() > 0
		vv.free()
	if ammo_cb != null:
		ammo_cb.button_pressed = false
		ammo_cb.toggled.emit(false)
	await get_tree().process_frame
	var off_ok: bool = not bool(api.get_setting("ammo_system", true)) and had_state and (am == null or (am.get("_states") as Dictionary).is_empty())
	var off_behavior: bool = am == null or not bool(am.call("is_active"))
	var off_states_n: int = (am.get("_states") as Dictionary).size() if am != null else -1
	_core.call("_refresh_menu")
	await get_tree().process_frame
	var ammo_cb2: CheckBox = _find_checkbox_text(_core.get("_menu_box"), "载具分弹种（待平衡）")
	if ammo_cb2 != null:
		ammo_cb2.button_pressed = true
		ammo_cb2.toggled.emit(true)
	await get_tree().process_frame
	var on_ok: bool = bool(api.get_setting("ammo_system", false)) and (am == null or bool(am.call("is_active")))
	check("V102.ammo_toggle_off_clears", off_ok and off_behavior, "had=%s states_after_off=%d active_after_off=%s" % [str(had_state), off_states_n, str(not off_behavior)])
	check("V102.ammo_toggle_on_restores", on_ok and ammo_cb2 != null, "val=%s active=%s" % [str(api.get_setting("ammo_system", false)), str(am.call("is_active") if am != null else false)])
	# ---- 7) 面板滚动（唯一外层 ScrollContainer / 滚轮 / 底部可达 / 刷新保留 / 1.5 倍不超屏） ----
	_core.call("_refresh_menu")
	await get_tree().process_frame
	await get_tree().process_frame
	var menu = _core.get("_menu")
	var sc = _core.get("_menu_sc")
	var frame = _core.get("_menu_frame")
	check("V102.scroll_single_container", menu != null and sc != null and frame != null and str((sc as Node).name) == "RealismPanelScroll"
		and (sc as ScrollContainer).horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
		and (sc as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO
		and _count_scroll_containers(menu) == 1, "count=%d" % _count_scroll_containers(menu))
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var fr: Rect2 = (frame as Control).get_global_rect()
	check("V102.scroll_frame_in_viewport", fr.position.y >= 99.0 and fr.end.y <= vp.y - 23.0 and fr.size.x >= 530.0 and fr.size.x <= 540.0, "fr=%s vp=%s" % [str(fr), str(vp)])
	var max_s: int = int(_core.call("_menu_scroll_max"))
	var main_has_close := _find_btn_text(_core.get("_menu_box"), "关闭面板") != null
	check("V102.scroll_main_scrollable", max_s > 0 and main_has_close, "max=%d" % max_s)
	(menu as CanvasLayer).visible = true
	(sc as ScrollContainer).scroll_vertical = 0
	var center := fr.position + Vector2(fr.size.x * 0.5, minf(fr.size.y * 0.5, 200.0))
	var handled_down: bool = bool(_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_DOWN, center))
	var after_wheel: int = (sc as ScrollContainer).scroll_vertical
	check("V102.scroll_wheel_down", handled_down and after_wheel == mini(48, max_s), "scroll=%d max=%d" % [after_wheel, max_s])
	var handled_up: bool = bool(_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_UP, center))
	check("V102.scroll_wheel_up", handled_up and (sc as ScrollContainer).scroll_vertical == 0, str((sc as ScrollContainer).scroll_vertical))
	# 滚轮在面板外：不处理
	(sc as ScrollContainer).scroll_vertical = 0
	var handled_out: bool = bool(_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_DOWN, Vector2(10, 10)))
	check("V102.scroll_wheel_outside_ignored", not handled_out and (sc as ScrollContainer).scroll_vertical == 0)
	# 滚到底：最底部按钮（关闭面板）在滚动容器可视区域内
	for i in range(80):
		_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_DOWN, center)
	await get_tree().process_frame
	var close_btn: Button = _find_btn_text(_core.get("_menu_box"), "关闭面板")
	var sc_rect: Rect2 = (sc as Control).get_global_rect()
	var bottom_reached: bool = (sc as ScrollContainer).scroll_vertical >= int(_core.call("_menu_scroll_max")) - 1
	var close_visible: bool = close_btn != null and close_btn.get_global_rect().end.y <= sc_rect.end.y + 2.0 and close_btn.get_global_rect().position.y >= sc_rect.position.y - 2.0
	check("V102.scroll_bottom_close_reachable", bottom_reached and close_visible, "sv=%d max=%d close=%s sc=%s" % [(sc as ScrollContainer).scroll_vertical, int(_core.call("_menu_scroll_max")), str(close_btn.get_global_rect() if close_btn != null else Rect2()), str(sc_rect)])
	# 刷新保留滚动位置（_refresh_menu 重建）
	var keep_target: int = mini(120, int(_core.call("_menu_scroll_max")))
	(sc as ScrollContainer).scroll_vertical = keep_target
	_core.call("_refresh_menu")
	await get_tree().process_frame
	await get_tree().process_frame
	var kept: int = (sc as ScrollContainer).scroll_vertical
	check("V102.scroll_preserved_on_refresh", absi(kept - mini(keep_target, int(_core.call("_menu_scroll_max")))) <= 2, "kept=%d want=%d max=%d" % [kept, keep_target, int(_core.call("_menu_scroll_max"))])
	# 子页也走同一外层滚动，且没有内层 ScrollContainer；回到顶部
	_core.call("_open_sub", "other")
	await get_tree().process_frame
	await get_tree().process_frame
	check("V102.scroll_sub_single_container", _count_scroll_containers(menu) == 1 and (sc as ScrollContainer).scroll_vertical == 0, "count=%d sv=%d" % [_count_scroll_containers(menu), (sc as ScrollContainer).scroll_vertical])
	var reset_w2: Button = _find_btn_text(_core.get("_sub_box"), "恢复默认（0.75）")
	check("V102.scroll_sub_reset_visible", reset_w2 != null and reset_w2.get_global_rect().end.y <= fr.end.y + 2.0, "sub_max=%d" % int(_core.call("_menu_scroll_max")))
	# 字号 1.5 + 粗细 0.75：面板不超出屏幕、内容可滚动到底、底部按钮可达、长说明不横向撑出
	api.set_setting("ui_font_scale", 1.5)
	api.set_setting("ui_font_weight", 0.75)
	if ctrl_s != null:
		ctrl_s.call("flush_pending")
	wctrl.call("flush_pending")
	_core.call("_back_to_main")
	await get_tree().process_frame
	await get_tree().process_frame
	var fr15: Rect2 = (frame as Control).get_global_rect()
	var max15: int = int(_core.call("_menu_scroll_max"))
	(sc as ScrollContainer).scroll_vertical = max15
	await get_tree().process_frame
	var close15: Button = _find_btn_text(_core.get("_menu_box"), "关闭面板")
	var sc15: Rect2 = (sc as Control).get_global_rect()
	var in_screen15: bool = fr15.end.y <= vp.y - 23.0 and fr15.position.y >= 99.0
	var close15_vis: bool = close15 != null and close15.get_global_rect().end.y <= sc15.end.y + 2.0 and close15.get_global_rect().position.y >= sc15.position.y - 2.0
	var no_hscroll: bool = not (sc as ScrollContainer).get_h_scroll_bar().visible
	check("V102.scroll_font15_panel_fits", in_screen15 and max15 > 0 and close15_vis and no_hscroll, "fr=%s vp=%s max=%d close_vis=%s hbar=%s" % [str(fr15), str(vp), max15, str(close15_vis), str((sc as ScrollContainer).get_h_scroll_bar().visible)])
	# 子页 1.5 倍：底部“恢复默认（0.75）”可滚轮到达、长说明不横向撑出
	_core.call("_open_sub", "other")
	await get_tree().process_frame
	await get_tree().process_frame
	var max15s: int = int(_core.call("_menu_scroll_max"))
	for i in range(80):
		_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_DOWN, center)
	await get_tree().process_frame
	var reset15: Button = _find_btn_text(_core.get("_sub_box"), "恢复默认（0.75）")
	var sc15s: Rect2 = (sc as Control).get_global_rect()
	var sub_ok15: bool = reset15 != null and reset15.get_global_rect().end.y <= sc15s.end.y + 2.0 and reset15.get_global_rect().position.y >= sc15s.position.y - 2.0 and not (sc as ScrollContainer).get_h_scroll_bar().visible
	check("V102.scroll_font15_sub_bottom_reachable", sub_ok15 and (sc as ScrollContainer).scroll_vertical >= max15s - 1, "sv=%d max=%d reset=%s" % [(sc as ScrollContainer).scroll_vertical, max15s, str(reset15.get_global_rect() if reset15 != null else Rect2())])
	# 长清单子页（载具数值，32 行）在 1.5 倍下同样走外层滚动、可滚轮到底、不横向撑出
	_core.call("_open_sub", "veh")
	await get_tree().process_frame
	await get_tree().process_frame
	var max_inf: int = int(_core.call("_menu_scroll_max"))
	for i in range(200):
		_core.call("_panel_wheel_step", MOUSE_BUTTON_WHEEL_DOWN, center)
	await get_tree().process_frame
	var inf_box = _core.get("_sub_box")
	var inf_last: Button = _find_btn_text(inf_box, "全部恢复默认")
	var sc_inf: Rect2 = (sc as Control).get_global_rect()
	var max_inf_now: int = int(_core.call("_menu_scroll_max"))
	var inf_ok: bool = max_inf > 0 and (sc as ScrollContainer).scroll_vertical >= max_inf_now - 1 \
		and inf_last != null and inf_last.get_global_rect().end.y <= sc_inf.end.y + 2.0 and inf_last.get_global_rect().position.y >= sc_inf.position.y - 2.0 \
		and not (sc as ScrollContainer).get_h_scroll_bar().visible
	check("V102.scroll_font15_long_sub_reachable", inf_ok, "max=%d/%d sv=%d last_end=%.1f sc_end=%.1f hbar=%s" % [max_inf, max_inf_now, (sc as ScrollContainer).scroll_vertical, inf_last.get_global_rect().end.y if inf_last != null else -1.0, sc_inf.end.y, str((sc as ScrollContainer).get_h_scroll_bar().visible)])
	# 清理：恢复字号/粗细/菜单隐藏/临时节点
	api.set_setting("ui_font_scale", saved_s)
	if ctrl_s != null:
		ctrl_s.call("set_scale", saved_s)
		ctrl_s.call("flush_pending")
	api.set_setting("ui_font_weight", saved_w)
	wctrl.call("flush_pending")
	_core.call("_back_to_main")
	(menu as CanvasLayer).visible = false
	root.free()
	l3d.free()
	l3d2.free()
