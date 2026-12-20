extends Node

# Realism+ 内置乘员 + 组件损伤子系统（v2.3.0；乘员移植自 Crew Refinement v1.0.1）
# 由 realism_plus/main.gd 在 _mod_ready 中创建并调用 setup(host, api)。
# 功能：乘员状态机(4 岗位/3-4 人/昏迷-受伤-死亡/换岗)、穿透命中状态映射、殉爆/坠机全死结算、
#       入射角+分区装甲厚度跳弹/穿深几何（统一单次判定）、组件独立 HP 与位置盒、
#       底部正中点击选中面板（车体/组件/乘员合并为同一面板；两列网格、紧凑尺寸）。
# 门控：仅单机启用（非联机 MP、非 SoloSplit 分窗、single_process_sp=true、版本匹配、
#       难度非“原版”、Realism+ 设置 crew_refinement=true）；联机/未知版本/原版难度/关闭时完全退回原版行为。
# 旧独立模组冲突：若 mods/crew_refinement 仍存在则自动停用本子系统并记录警告，避免两套乘员逻辑同时注入。

const MOD_VERSION := "2.10.2"
const CREW_SRC_VERSION := "1.0.1"
const EXPECTED_GAME_VERSION := "0.1.250"   # 最近完整自测版本；运行时接受同 major.minor 的构建
const EXPECTED_ENGINE := "4.7.1"

const ROLE_IDS := {"DRIVER": 0, "GUNNER": 1, "COMMANDER": 2, "LOADER": 3}
const ROLE_ZH := {"DRIVER": "驾驶员", "GUNNER": "炮手", "COMMANDER": "车长", "LOADER": "装填手"}
const STATE_NORMAL := 0
const STATE_STUNNED := 1
const STATE_INJURED := 2
const STATE_DEAD := 3

const UI_WIDTH := 590.0
const UI_BOTTOM_SAFE := 96.0
const UI_SCAN_INTERVAL := 0.10
const GATE_POLL_S := 0.5   # v2.3.4：恢复 0.5s 门控兜底（设置变化仍走 setting_changed 事件立即触发）

var api = null
var host_node = null
var mod_dir := ""
var gate_ready := false
var legacy_present := false
var _legacy_checked := false
var _legacy_logged := false
var _t_online := -1
var _t_solo := -1
var allow_headless_ui := false
var _hit_seq := 0
var hit_ring: Array = []

# 门控状态
var active := false
var reason := "init"
# v2.5.0：联机客户端 puppet 模式——只注入乘员脚本用于显示/查询房主同步状态，不执行任何结算
var puppet_active := false
# v2.9.0：弹药子系统注入门控（独立于 crew_refinement；仅单机/联机房主启用，客户端只读快照不注入）
var ammo_active := false
var mp_role := 0
var mp_client_on := false
var mp_host_on := false
var enabled_cfg := true
var infantry_refill_cfg := false
var sp_single := true
var online_mp := false
var solo_split := false
var engine_ok := false
var version_ok := false
var version_last_tested := true
var game_version := "?"
var engine_string := "?"
var _untested_logged_version := ""

# 数据
var crew_entries := {}      # kind(int) -> entry dict
var armor_entries := {}     # "kind" -> {front,side,rear,turret,class,source}
var armor_k := 1.0
var armor_through_per_mm := 1.0
var armor_table_version := "?"
var armor_source_policy := ""
var comp_entries := {}      # "kind" -> {class,hull,tyres,heli,components}
var comp_rules := {}        # 规则常量（弹药架延迟/盒优先顺序/直升机分区映射等）
var comp_names := {}        # id -> 中文名
var comp_display: Array = []  # 面板显示顺序
var _pending_shot := {}     # 单次命中判定结果缓存：{vid, t, res}

# 原版脚本 & 注入脚本
var orig_crew_script: GDScript = null
var orig_vehicle_script: GDScript = null
var orig_shell_script: GDScript = null
var orig_rocket_script: GDScript = null
var crew_refined_script: GDScript = null
var vehicle_refined_script: GDScript = null
var shell_refined_script: GDScript = null
var rocket_refined_script: GDScript = null
var inject_ok := false
var injected := {"vehicle": 0, "crew": 0, "shell": 0, "rocket": 0}

# 日志环
var log_ring: Array = []
var armor_log_ring: Array = []
var gate_check_t := 0.0
var _watcher_bound := false

# UI
var ui_layer: CanvasLayer = null
var ui_panel: PanelContainer = null
var ui_title: Label = null
var ui_over: Label = null
var ui_hull: Label = null
var ui_hint: Label = null
var ui_rows_box: VBoxContainer = null
var ui_row_labels: Array = []
var ui_comp_box: GridContainer = null
var ui_comp_labels: Array = []
var ui_font: Font = null
var ui_scan_t := 0.0
var ui_hover_node: Node = null  # 兼容占位：v2.3.1 起不再读取悬停；面板只跟官方单位选中
var ui_last_vid := 0
var ui_sel_override = null      # 仅自测注入选中数组；正常路径读 Game.command.selected_vehicles
var ui_last_key := ""
var ui_sig := ""                # v2.3.3：状态签名；未变化且面板已显示时跳过重建

# v2.3.3 性能诊断（默认关闭；REALISM_PERF_LOG=1 时由 main.gd 每 5 秒汇总）
var _perf_on := false
var _pf := {}


func setup(p_host, p_api) -> void:
	host_node = p_host
	api = p_api
	_perf_on = OS.get_environment("REALISM_PERF_LOG") == "1"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_in_group("cr_crew_subsystem"):
		add_to_group("cr_crew_subsystem")
	_load_tables()
	_bind_scripts()
	_check_gate(true)
	if not _watcher_bound:
		_watcher_bound = true
		api.on("node_added", _on_node_added)
		# v2.3.3：设置变化（crew_refinement / infantry_refill / difficulty）立即重查门控，
		# v2.3.4：轮询兜底恢复 0.5s（设置变化仍即时触发）
		api.on("setting_changed", _on_setting_changed)
	api.log_info("[crew] 内置乘员子系统已装载（v%s / 源 Crew v%s）: active=%s reason=%s legacy=%s" % [
		MOD_VERSION, CREW_SRC_VERSION, str(active), reason, str(legacy_present)])
	_build_ui()
	if legacy_present:
		api.log_warn("[crew] 冲突保护：检测到旧独立模组 mods/crew_refinement 仍存在；为避免两套乘员逻辑重复注入，Realism+ 内置乘员子系统保持停用，模块判定沿用 v2.1.5 掉血推断。请删除或停用 mods\\crew_refinement 后重启游戏。")


func _on_setting_changed(arg) -> void:
	# 只关心本模组自己的设置；difficulty/crew_refinement/infantry_refill 都会改变门控结果
	var d := {}
	if arg is Dictionary:
		d = arg
	var mid := String(d.get("mod_id", ""))
	if mid != "" and mid != "realism_plus":
		return
	var k := String(d.get("key", ""))
	if k == "crew_refinement" or k == "infantry_refill" or k == "difficulty" \
	or k == "ammo_system" or k == "ammo_auto_ai" or k == "ammo_auto_player":
		force_check()


func force_check() -> void:
	if api != null:
		_check_gate(false)


# ---------------------------------------------------------------------------
# Gate 节点接口（供 inject/*.gd 调用）
# ---------------------------------------------------------------------------

func cr_is_active() -> bool:
	return active


## v2.5.0：联机客户端 puppet 模式（只显示房主同步的乘员状态）
func cr_is_puppet() -> bool:
	return puppet_active


## v2.9.0：弹药注入门控（crew_refinement 关闭时仍可单独启用弹药）
func ammo_is_active() -> bool:
	return ammo_active


func _ammo_node():
	if host_node != null and is_instance_valid(host_node):
		var a = host_node.get("_ammo")
		if a != null and is_instance_valid(a):
			return a
	return null


## v2.9.0：供 inject/*.gd 转发的弹药钩子（房主/单机；客户端 ammo_active=false 直接回空）
func ammo_fire_shell(v) -> Dictionary:
	if not ammo_active:
		return {}
	var a = _ammo_node()
	if a == null or not a.has_method("fire_shell"):
		return {}
	var r = a.call("fire_shell", v)
	return r if r is Dictionary else {}


func ammo_fire_tow(v) -> Dictionary:
	if not ammo_active:
		return {}
	var a = _ammo_node()
	if a == null or not a.has_method("fire_tow"):
		return {}
	var r = a.call("fire_tow", v)
	return r if r is Dictionary else {}


func ammo_set_pending_shell(v, spec: Dictionary) -> void:
	if not ammo_active:
		return
	var a = _ammo_node()
	if a != null and a.has_method("set_pending_shell"):
		a.call("set_pending_shell", v, spec)


func ammo_set_pending_tow(v, spec: Dictionary) -> void:
	if not ammo_active:
		return
	var a = _ammo_node()
	if a != null and a.has_method("set_pending_tow"):
		a.call("set_pending_tow", v, spec)


func ammo_reload_for(v, spec: Dictionary, cr_mult: float) -> float:
	if not ammo_active:
		return -1.0
	var a = _ammo_node()
	if a == null or not a.has_method("reload_for"):
		return -1.0
	return float(a.call("reload_for", v, spec, cr_mult))


func ammo_on_shell_launch(shell, by) -> Dictionary:
	if not ammo_active:
		return {}
	var a = _ammo_node()
	if a == null or not a.has_method("on_shell_launch"):
		return {}
	var r = a.call("on_shell_launch", shell, by)
	return r if r is Dictionary else {}


func ammo_on_rocket_launch(rocket, by) -> Dictionary:
	if not ammo_active:
		return {}
	var a = _ammo_node()
	if a == null or not a.has_method("on_rocket_launch"):
		return {}
	var r = a.call("on_rocket_launch", rocket, by)
	return r if r is Dictionary else {}


## 设置读取：联机客户端返回房主快照，其余返回本端 SE 设置
func _cfg(key: String, def_value):
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_setting"):
		return host_node.call("realism_setting", key, def_value)
	return api.get_setting(key, def_value) if api != null else def_value

func cr_infantry_refill_allowed() -> bool:
	return infantry_refill_cfg and active

func cr_crew_script() -> GDScript:
	return crew_refined_script

func cr_log(src: String, msg: String) -> void:
	var line := "[%s] %s" % [src, msg]
	log_ring.append(line)
	if log_ring.size() > 200:
		log_ring.pop_front()
	if api != null:
		api.log_info(line)
	else:
		print("[crew_refinement] " + line)

func cr_crew_count(kind: int) -> int:
	var e = crew_entries.get(str(kind), null)
	if e == null:
		return 0
	return int(e.get("crew_count", 0))

func cr_roles_for(kind: int) -> Array:
	var out: Array = []
	var e = crew_entries.get(str(kind), null)
	if e == null:
		return out
	for rn in e.get("roles", []):
		out.append(int(ROLE_IDS.get(str(rn), 0)))
	return out

# ---------------------------------------------------------------------------
# 数据加载
# ---------------------------------------------------------------------------

func _load_tables() -> void:
	var crew_data = api.load_json("crew/data/crew_table.json", {})
	crew_entries = {}
	if crew_data is Dictionary:
		for e in crew_data.get("entries", []):
			if e is Dictionary:
				crew_entries[str(int(e.get("kind", -1)))] = e
	var armor_data = api.load_json("crew/data/armor_table.json", {})
	armor_entries = {}
	if armor_data is Dictionary:
		armor_k = float(armor_data.get("armor_k", 1.0))
		armor_through_per_mm = float(armor_data.get("through_per_mm", 1.0))
		armor_table_version = str(armor_data.get("version", "?"))
		armor_source_policy = str(armor_data.get("source_policy", ""))
		var es = armor_data.get("entries", {})
		if es is Dictionary:
			for k in es.keys():
				armor_entries[str(int(str(k)))] = es[k]
	var cdata = api.load_json("crew/data/component_table.json", {})
	comp_entries = {}
	comp_rules = {}
	comp_names = {}
	comp_display = []
	if cdata is Dictionary:
		comp_entries = cdata.get("entries", {}) if cdata.get("entries", {}) is Dictionary else {}
		comp_rules = cdata.get("rules", {}) if cdata.get("rules", {}) is Dictionary else {}
		comp_names = cdata.get("names_zh", {}) if cdata.get("names_zh", {}) is Dictionary else {}
		comp_display = cdata.get("display_order", []) if cdata.get("display_order", []) is Array else []
	api.log_info("[data] crew_entries=%d armor_entries=%d armor_k=%.3f armor_ver=%s through_per_mm=%.2f component_entries=%d" % [crew_entries.size(), armor_entries.size(), armor_k, armor_table_version, armor_through_per_mm, comp_entries.size()])

func _bind_scripts() -> void:
	orig_crew_script = load("res://scripts/vehicles/vehicle_crew.gd")
	orig_vehicle_script = load("res://scripts/vehicles/vehicle.gd")
	orig_shell_script = load("res://scripts/weapons/shell.gd")
	orig_rocket_script = load("res://scripts/weapons/rocket.gd")

func _compile_inject() -> bool:
	crew_refined_script = api.load_script("crew/inject/vehicle_crew_refined.gd")
	vehicle_refined_script = api.load_script("crew/inject/vehicle_refined.gd")
	shell_refined_script = api.load_script("crew/inject/shell_refined.gd")
	rocket_refined_script = api.load_script("crew/inject/rocket_refined.gd")
	var ok := crew_refined_script != null and vehicle_refined_script != null \
		and shell_refined_script != null and rocket_refined_script != null
	api.log_info("[inject] compile crew=%s vehicle=%s shell=%s rocket=%s" % [
		str(crew_refined_script != null), str(vehicle_refined_script != null),
		str(shell_refined_script != null), str(rocket_refined_script != null)])
	inject_ok = ok
	return ok

# ---------------------------------------------------------------------------
# 门控 + 注入
# ---------------------------------------------------------------------------

func _probe_version() -> Dictionary:
	var vs = api.load_script("crew/inject/version_probe.gd")
	if vs == null:
		return {"ok": false, "label": "?", "version": "?"}
	var info = vs.call("info")
	return info if info is Dictionary else {"ok": false, "label": "?", "version": "?"}


func _version_compatible(v: String) -> bool:
	# 小版本免门控：同一 major.minor（如 0.1.x）视为兼容；接口大改仍由 major/minor 拦住。
	var want := EXPECTED_GAME_VERSION.split(".")
	var got := v.split(".")
	if want.size() < 3 or got.size() < 3:
		return false
	return got[0] == want[0] and got[1] == want[1]

func _online_now() -> bool:
	if _t_online >= 0:
		return _t_online == 1
	if api != null and api.has_method("is_online_mp"):
		return bool(api.is_online_mp())
	return false


func _solo_now() -> bool:
	if _t_solo >= 0:
		return _t_solo == 1
	if api != null and api.has_method("is_solo_split_active"):
		return bool(api.is_solo_split_active())
	return false


func _detect_legacy_once() -> void:
	if _legacy_checked:
		return
	_legacy_checked = true
	var paths: Array = []
	var exe_dir := OS.get_executable_path().get_base_dir()
	paths.append(exe_dir.path_join("mods/crew_refinement/mod.json"))
	paths.append(OS.get_user_data_dir().path_join("mods/crew_refinement/mod.json"))
	for p in paths:
		if FileAccess.file_exists(str(p)):
			legacy_present = true
			_legacy_path = str(p)
			return
	# 也检查 SE 已加载的模组登记（防止目录被临时移动但仍已载入）
	if api != null and api.has_method("get_se"):
		var se = api.get_se()
		if se != null and se.get("mods") is Dictionary:
			var m: Dictionary = se.get("mods")
			if m.has("crew_refinement"):
				var rec = m["crew_refinement"]
				var st := str(rec.get("status", "")) if rec is Dictionary else ""
				if st == "loaded" or st == "pending":
					legacy_present = true
					_legacy_path = "se_mods:crew_refinement"
					return

var _legacy_path := ""

func cr_legacy_present() -> bool:
	_detect_legacy_once()
	return legacy_present

func cr_legacy_info() -> Dictionary:
	_detect_legacy_once()
	return {"present": legacy_present, "path": _legacy_path}

func cr_crew_source_version() -> String:
	return CREW_SRC_VERSION

func _check_gate(initial := false) -> void:
	if api == null:
		return
	_detect_legacy_once()
	var vi: Dictionary = Engine.get_version_info()
	engine_string = str(vi.get("string", "?"))
	engine_ok = engine_string.find(EXPECTED_ENGINE) >= 0 and engine_string.find("defilade") >= 0
	if initial or not engine_ok:
		var vinfo := _probe_version()
		game_version = str(vinfo.get("label", "?"))
		var vver := str(vinfo.get("version", ""))
		version_ok = bool(vinfo.get("ok", false)) and _version_compatible(vver) and str(vinfo.get("label", "")).find("v" + vver) >= 0
		version_last_tested = vver == EXPECTED_GAME_VERSION
		if version_ok and not version_last_tested and _untested_logged_version != vver:
			_untested_logged_version = vver
			api.log_warn("[crew-gate] untested game build=%s (last tested=%s); accepting same major.minor" % [vver, EXPECTED_GAME_VERSION])
	enabled_cfg = bool(_cfg("crew_refinement", true))
	infantry_refill_cfg = bool(_cfg("infantry_refill", false))
	var ammo_cfg := bool(_cfg("ammo_system", true))
	var diff_now := str(_cfg("difficulty", "平衡"))
	var vanilla_diff: bool = diff_now == "原版"
	var se = api.get_se() if api.has_method("get_se") else null
	var se_cfg = se.get("config") if se != null else null
	sp_single = bool((se_cfg as Dictionary).get("single_process_sp", true)) if se_cfg is Dictionary else true
	online_mp = _online_now()
	solo_split = _solo_now()
	# v2.5.0：联机门控——单机照旧；联机房主在握手/设置通道就绪后启用完整逻辑；
	# 联机客户端只有握手成功后才启用 puppet（只显示房主同步状态，不结算）。
	mp_role = 0
	mp_host_on = false
	mp_client_on = false
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_mp_gate"):
		var gg = host_node.call("realism_mp_gate")
		if gg is Dictionary:
			mp_role = int((gg as Dictionary).get("role", 0))
			mp_host_on = bool((gg as Dictionary).get("host_on", false))
			mp_client_on = bool((gg as Dictionary).get("client_on", false))
	var online_full_ok: bool = not online_mp or (mp_role == 1 and mp_host_on)
	var want := enabled_cfg and engine_ok and version_ok and sp_single and online_full_ok and not solo_split and not legacy_present and not vanilla_diff
	var want_puppet := enabled_cfg and engine_ok and version_ok and online_mp and mp_role == 2 and mp_client_on and not solo_split and not legacy_present and not vanilla_diff
	# v2.9.0：弹药独立门控——不依赖 crew_refinement 与 legacy 乘员冲突保护；联机客户端不注入（只读快照）
	var want_ammo := ammo_cfg and engine_ok and version_ok and sp_single and online_full_ok and not solo_split and not vanilla_diff
	var why := "ok"
	if legacy_present:
		why = "legacy_crew_mod_present"
	elif not enabled_cfg:
		why = "disabled_by_setting"
	elif vanilla_diff:
		why = "difficulty_vanilla"
	elif not engine_ok:
		why = "engine_mismatch:" + engine_string
	elif not version_ok:
		why = "game_version_mismatch:" + game_version
	elif not sp_single:
		why = "single_process_sp_off"
	elif online_mp and not online_full_ok:
		why = "online_mp"
	elif solo_split:
		why = "solo_split_child"
	if want and not inject_ok:
		if not _compile_inject():
			want = false
			why = "inject_compile_failed"
	if want_puppet and not inject_ok:
		if not _compile_inject():
			want_puppet = false
	if want_ammo and not inject_ok:
		if not _compile_inject():
			want_ammo = false
			if want:
				want = false
				why = "inject_compile_failed"
	if want_puppet:
		why = "mp_client_puppet"
	if want != active or want_puppet != puppet_active or want_ammo != ammo_active or why != reason or initial:
		var was_puppet: bool = puppet_active
		var was_ammo: bool = ammo_active
		active = want
		puppet_active = want_puppet
		ammo_active = want_ammo
		reason = why
		api.log_info("[crew-gate] active=%s puppet=%s ammo=%s reason=%s engine=%s build=%s online_mp=%s mp_role=%d solo_split=%s single_process_sp=%s crew_setting=%s ammo_setting=%s legacy=%s difficulty=%s" % [
			str(active), str(puppet_active), str(ammo_active), reason, engine_string, game_version, str(online_mp), mp_role, str(solo_split), str(sp_single), str(enabled_cfg), str(ammo_cfg), str(legacy_present), diff_now])
		if active or ammo_active or (puppet_active and not was_puppet) or (was_ammo and not ammo_active and not active):
			_scan_existing()


func _on_node_added(node: Node) -> void:
	if (not active and not puppet_active and not ammo_active) or node == null or not is_instance_valid(node):
		return
	_inject_node(node)

func _inject_node(node: Node) -> bool:
	if (not active and not puppet_active and not ammo_active) or node == null or not is_instance_valid(node):
		return false
	var s = node.get_script()
	if s == null:
		return false
	if (active or puppet_active) and orig_crew_script != null and s == orig_crew_script and crew_refined_script != null:
		node.set_script(crew_refined_script)
		if puppet_active and not active:
			# v2.5.0 联机客户端：给已存在的乘员节点重新按 puppet 模式初始化（不生成真实乘员）
			if node.has_method("cr_net_puppet_setup"):
				var par = node.get_parent()
				var gm = api.get_game() if api != null and api.has_method("get_game") else null
				node.call("cr_net_puppet_setup", par if par is Vehicle else null, gm)
		injected["crew"] += 1
		return true
	if not active and not ammo_active:
		return false
	if orig_shell_script != null and s == orig_shell_script and shell_refined_script != null:
		node.set_script(shell_refined_script)
		injected["shell"] += 1
		return true
	if orig_rocket_script != null and s == orig_rocket_script and rocket_refined_script != null:
		node.set_script(rocket_refined_script)
		injected["rocket"] += 1
		return true
	if orig_vehicle_script != null and s == orig_vehicle_script and vehicle_refined_script != null:
		node.set_script(vehicle_refined_script)
		injected["vehicle"] += 1
		return true
	return false

func _scan_existing() -> void:
	if not is_inside_tree():
		return
	var t := get_tree()
	if t == null:
		return
	_scan_walk(t.root)

func _scan_walk(n: Node) -> void:
	_inject_node(n)
	for c in n.get_children():
		_scan_walk(c)

# ---------------------------------------------------------------------------
# T4 装甲/跳弹模型
# ---------------------------------------------------------------------------

func _armor_chance(proj: String, mm: float, ang_deg: float, pen: float) -> float:
	var units: float = mm * armor_k
	var cos_a: float = maxf(cos(deg_to_rad(ang_deg)), 0.0)
	if proj == "HE":
		return 0.0
	if proj == "HEAT":
		if pen <= 0.0:
			return 0.0
		var eff_h: float = units / maxf(cos_a, 0.5)
		if pen < eff_h:
			var ch := clampf((1.0 - pen / eff_h) * 0.6, 0.0, 0.5)
			if ang_deg >= 75.0:
				ch = clampf(ch + 0.15, 0.0, 0.65)
			return ch
		return 0.0
	# AP（默认/装甲穿透型）
	if ang_deg >= 70.0:
		return 1.0
	var eff: float = units / maxf(cos_a, 0.2)
	if pen < eff:
		return clampf(1.0 - pen / eff, 0.25, 0.90)
	if ang_deg > 60.0:
		return clampf((ang_deg - 60.0) / 10.0 * 0.2, 0.0, 0.2)
	return 0.0

func _zone_from_normal(hull, hit_normal: Vector3) -> String:
	var n_loc: Vector3 = hull.global_transform.basis.inverse() * hit_normal
	if n_loc.length_squared() < 1e-8:
		return "front"
	n_loc = n_loc.normalized()
	if absf(n_loc.y) > 0.75:
		return "turret"
	if absf(n_loc.x) > absf(n_loc.z):
		return "side"
	return "front" if n_loc.z < 0.0 else "rear"

func cr_resolve_armor(hull, incoming: Vector3, hit_normal: Vector3, penetration: float, proj_kind: String, at: Vector3) -> Dictionary:
	var res := {"ricochet": false, "chance": 0.0, "zone": "front", "angle": 0.0, "armor_mm": 0.0,
		"effective": 0.0, "penetration": penetration, "kind": proj_kind, "rolled": 0.0, "reason": ""}
	if hull == null or not is_instance_valid(hull):
		res["reason"] = "bad_hull"
		return res
	var kind_i: int = int(hull.get("kind"))
	var ent = armor_entries.get(str(kind_i), null)
	if not (ent is Dictionary):
		res["reason"] = "no_armor_entry"
		return res
	if hit_normal.length_squared() < 1e-8 or incoming.length_squared() < 1e-8:
		res["reason"] = "bad_normal"
		return res
	var n: Vector3 = hit_normal.normalized()
	var inc: Vector3 = incoming.normalized()
	var cos_a: float = clampf(-inc.dot(n), 0.0, 1.0)
	var ang_deg: float = rad_to_deg(acos(cos_a))
	var zone := _zone_from_normal(hull, n)
	var mm: float = float(ent.get(zone, 0.0))
	var chance := _armor_chance(proj_kind, mm, ang_deg, penetration)
	var eff: float = (mm * armor_k) / maxf(cos_a, 0.2 if proj_kind == "AP" else 0.5)
	var rolled := randf()
	var bounced := rolled < chance
	res["ricochet"] = bounced
	res["chance"] = chance
	res["zone"] = zone
	res["angle"] = ang_deg
	res["armor_mm"] = mm
	res["effective"] = eff
	res["rolled"] = rolled
	res["reason"] = "bounce" if bounced else "no_bounce"
	var line := "resolve kind=%d zone=%s ang=%.1f pen=%.1f armor=%.0fmm eff=%.1f chance=%.3f roll=%.3f -> %s (%s)" % [
		kind_i, zone, ang_deg, penetration, mm, eff, chance, rolled, "RICOCHET" if bounced else "PEN/HIT", proj_kind]
	_armor_log(line)
	return res

func _armor_log(line: String) -> void:
	armor_log_ring.append(line)
	if armor_log_ring.size() > 200:
		armor_log_ring.pop_front()
	if api != null:
		api.log_info("[armor] " + line)

func cr_estimate_chance(hull, dir: Vector3, penetration: float, proj_kind: String) -> Dictionary:
	if hull == null or not is_instance_valid(hull):
		return {"chance": 0.0, "zone": "front"}
	var ent = armor_entries.get(str(int(hull.get("kind"))), null)
	if not (ent is Dictionary):
		return {"chance": 0.0, "zone": "front"}
	var nose: Vector3 = -hull.global_transform.basis.z
	nose.y = 0.0
	var to := -dir
	to.y = 0.0
	if nose.length_squared() < 1e-6:
		nose = Vector3.FORWARD
	if to.length_squared() < 1e-6:
		to = nose
	nose = nose.normalized()
	to = to.normalized()
	var ang: float = rad_to_deg(acos(clampf(nose.dot(to), -1.0, 1.0)))
	var zone := "front"
	if ang > 135.0:
		zone = "rear"
	elif ang > 45.0:
		zone = "side"
	var mm: float = float(ent.get(zone, 0.0))
	# 入射角估算：把水平方位差当作入射角（朝车头为 0°，侧面 90°，车尾 180°），不再恒传 0°
	var inc_deg: float = ang if ang <= 90.0 else 180.0 - ang
	return {"chance": _armor_chance(proj_kind, mm, inc_deg, penetration), "zone": zone, "armor_mm": mm, "angle": inc_deg}

func cr_chance_for(proj: String, kind: int, zone: String, ang_deg: float, pen: float) -> float:
	var ent = armor_entries.get(str(kind), null)
	if not (ent is Dictionary):
		return 0.0
	return _armor_chance(proj, float(ent.get(zone, 0.0)), ang_deg, pen)

# ---------------------------------------------------------------------------
# 每帧
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if api == null:
		return
	gate_check_t += delta
	if gate_check_t >= GATE_POLL_S:
		gate_check_t = 0.0
		if _perf_on:
			var gt := Time.get_ticks_usec()
			_check_gate(false)
			_pf_acc("gate", gt)
		else:
			_check_gate(false)
	if ui_layer != null:
		if _perf_on:
			var ut := Time.get_ticks_usec()
			_tick_ui(delta)
			_pf_acc("tick_ui", ut)
		else:
			_tick_ui(delta)


func _pf_acc(name: String, t0: int) -> void:
	var dt: int = Time.get_ticks_usec() - t0
	var e: Array = _pf.get(name, [0, 0, 0])
	e[0] = int(e[0]) + 1
	e[1] = int(e[1]) + dt
	if dt > int(e[2]):
		e[2] = dt
	_pf[name] = e


func cr_perf_drain() -> Dictionary:
	var out := _pf.duplicate()
	_pf.clear()
	return out

# ---------------------------------------------------------------------------
# T6 底部正中悬停面板
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	if DisplayServer.get_name() == "headless" and not allow_headless_ui:
		return
	# 中文字体（游戏内置 Noto Sans SC；失败则退回默认字体）
	var f = load("res://Assets/UI/fonts/NotoSansSC-Defilade.woff2")
	if f is Font:
		ui_font = f
	ui_layer = CanvasLayer.new()
	ui_layer.name = "CR_CrewPanelLayer"
	ui_layer.layer = 90
	add_child(ui_layer)
	ui_panel = PanelContainer.new()
	ui_panel.name = "CR_CrewPanel"
	ui_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.075, 0.88)
	sb.border_color = Color(0.78, 0.74, 0.6, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	ui_panel.add_theme_stylebox_override("panel", sb)
	ui_panel.visible = false
	ui_layer.add_child(ui_panel)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 1)
	ui_panel.add_child(vb)
	ui_title = _mk_label(vb, 13, Color(0.96, 0.93, 0.82))
	ui_over = _mk_label(vb, 11, Color(0.82, 0.86, 0.9))
	ui_hull = _mk_label(vb, 11, Color(0.95, 0.9, 0.78))
	ui_hull.visible = false
	var cols := HBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 12)
	vb.add_child(cols)
	ui_comp_box = GridContainer.new()
	ui_comp_box.columns = 2
	ui_comp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_comp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui_comp_box.add_theme_constant_override("h_separation", 10)
	ui_comp_box.add_theme_constant_override("v_separation", 0)
	cols.add_child(ui_comp_box)
	var n_comp: int = max(1, comp_display.size())
	for i in n_comp:
		var cl := _mk_label(ui_comp_box, 11, Color(0.9, 0.94, 0.9))
		cl.visible = false
		ui_comp_labels.append(cl)
	ui_rows_box = VBoxContainer.new()
	ui_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui_rows_box.add_theme_constant_override("separation", 0)
	cols.add_child(ui_rows_box)
	for i in 4:
		var l := _mk_label(ui_rows_box, 11, Color(0.9, 0.94, 0.9))
		ui_row_labels.append(l)
	ui_hint = _mk_label(vb, 10, Color(1.0, 0.82, 0.45))
	ui_hint.visible = false

func _mk_label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if ui_font != null:
		l.add_theme_font_override("font", ui_font)
	parent.add_child(l)
	return l

# v2.3.1：面板目标 = 官方 CommandLayer.selected_vehicles 恰好 1 辆有效载具；
# 不读 HoverPlate._target，不改 HoverPlate，不接管鼠标点击。
func cr_selected_vehicle():
	var sv = null
	if ui_sel_override != null:
		sv = ui_sel_override
	else:
		if api == null:
			return null
		var g = null
		if api.has_method("get_game"):
			g = api.get_game()
		if g == null:
			return null
		var cmd = g.get("command")
		if cmd == null:
			return null
		sv = cmd.get("selected_vehicles")
	if sv == null or not (sv is Array):
		return null
	var arr: Array = sv
	if arr.size() != 1:
		return null
	var v = arr[0]
	if v == null or not is_instance_valid(v):
		return null
	if not (v is Vehicle):
		return null
	if bool(v.get("dead")):
		return null
	if bool(v.get("net_puppet")) and not puppet_active:
		return null
	return v

func _tick_ui(delta: float) -> void:
	ui_scan_t += delta
	if ui_scan_t < UI_SCAN_INTERVAL:
		return
	ui_scan_t = 0.0
	if ui_panel == null:
		return
	if not active and not puppet_active:
		# SoloSplit/单进程关闭时给提示；联机/设置关闭/原版难度/版本不符不显示
		var show_hint := enabled_cfg and version_ok and engine_ok and not legacy_present and not online_mp and (reason == "single_process_sp_off" or reason == "solo_split_child")
		if show_hint:
			_set_panel_text("载具乘员细化", "", ["需要单机单进程模式（single_process_sp=true）才能显示乘员状态"], [Color(1.0, 0.82, 0.45)], true)
		else:
			ui_panel.visible = false
		ui_sig = ""
		return
	var target = cr_selected_vehicle()
	if target == null:
		ui_panel.visible = false
		ui_sig = ""
		return
	var vid: int = target.get_instance_id()
	if vid != ui_last_vid:
		ui_last_vid = vid
		ui_last_key = ""
		ui_comp_key = ""
		ui_sig = ""
	# v2.3.3：先用便宜的状态签名判断显示内容是否变化；未变且面板已显示 → 跳过整段重建
	var sig := _ui_state_sig(target)
	if sig == ui_sig and ui_panel.visible:
		return
	ui_sig = sig
	var kind: int = int(target.get("kind"))
	var ent = crew_entries.get(str(kind), null)
	var zh := str(ent.get("name_zh", "")) if ent is Dictionary else ""
	var nm := str(target.get("name"))
	var title := zh if zh != "" else nm
	var overview := ""
	var texts: Array = []
	var colors: Array = []
	var crew = target.get("crew")
	if crew != null and is_instance_valid(crew) and crew.has_method("cr_status_rows"):
		var rows: Array = crew.call("cr_status_rows")
		var living: int = int(crew.call("cr_total_living"))
		var total: int = int(crew.call("seats"))
		overview = "乘员 %d/%d" % [living, total]
		for r in rows:
			var role_zh := str(ROLE_ZH.get(str(r.get("role_tag", "")), str(r.get("role_zh", "?"))))
			texts.append("%s　%s" % [role_zh, str(r.get("label", ""))])
			var st: int = int(r.get("state", STATE_DEAD))
			var col := Color(0.9, 0.94, 0.9)
			if str(r.get("state_name", "")) == "SWAPPING":
				col = Color(0.55, 0.85, 1.0)
			elif st == STATE_STUNNED:
				col = Color(1.0, 0.86, 0.35)
			elif st == STATE_INJURED:
				col = Color(1.0, 0.62, 0.28)
			elif st == STATE_DEAD:
				col = Color(1.0, 0.38, 0.35)
			colors.append(col)
	var comp_rows: Array = []
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_comp_rows_for_ui"):
		comp_rows = host_node.call("realism_comp_rows_for_ui", target)
	_set_comp_rows(comp_rows)
	_set_panel_text(title, overview, texts, colors, false)

var ui_comp_key := ""

func _set_comp_rows(rows: Array) -> void:
	if ui_comp_labels.is_empty() and ui_hull == null:
		return
	var key := str(rows)
	if key == ui_comp_key:
		return
	ui_comp_key = key
	ui_last_key = ""
	var normal := Color(0.9, 0.94, 0.9)
	if ui_hull != null:
		if rows.size() > 0 and rows[0] is Dictionary:
			ui_hull.text = str(rows[0].get("text", ""))
			var hc = rows[0].get("color", normal)
			ui_hull.add_theme_color_override("font_color", hc if hc is Color else normal)
			ui_hull.visible = true
		else:
			ui_hull.visible = false
	for i in ui_comp_labels.size():
		var l: Label = ui_comp_labels[i]
		if i + 1 < rows.size() and rows[i + 1] is Dictionary:
			var r: Dictionary = rows[i + 1]
			l.visible = true
			l.text = str(r.get("text", ""))
			var c = r.get("color", normal)
			l.add_theme_color_override("font_color", c if c is Color else normal)
		else:
			l.visible = false

# 供自测读取当前组件行文本
func cr_ui_comp_texts() -> Array:
	var out: Array = []
	if ui_hull != null and ui_hull.visible:
		out.append(ui_hull.text)
	for l in ui_comp_labels:
		if l.visible:
			out.append(l.text)
	return out


# v2.3.3：面板状态签名（乘员状态/计时 + 组件 HP），显示内容未变时避免重建字符串/数组
func _ui_state_sig(target) -> String:
	var crew = target.get("crew")
	var s := str(target.get_instance_id())
	if crew != null and is_instance_valid(crew) and crew.has_method("cr_status_sig"):
		s += "|" + str(crew.call("cr_status_sig"))
	else:
		s += "|v"
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_comp_sig"):
		s += "|" + str(host_node.call("realism_comp_sig", target))
	return s

# 车体+组件行的绘制颜色规则（供自测核对状态色）
func cr_comp_color_for(hp: float, mx: float, dead: bool) -> Color:
	if dead or hp <= 0.0:
		return Color(1.0, 0.38, 0.35)
	if mx > 0.0 and hp < mx:
		return Color(1.0, 0.62, 0.28)
	return Color(0.9, 0.94, 0.9)

func _set_panel_text(title: String, overview: String, texts: Array, colors: Array, plain_mode: bool) -> void:
	if ui_panel == null:
		return
	var key := title + "|" + overview + "|" + str(texts) + "|" + str(colors) + "|" + str(plain_mode)
	if key == ui_last_key:
		if not ui_panel.visible:
			ui_panel.visible = true
		return
	ui_last_key = key
	ui_title.text = title
	ui_over.text = overview
	ui_over.visible = overview != ""
	var normal_col := Color(0.9, 0.94, 0.9)
	for i in ui_row_labels.size():
		var l: Label = ui_row_labels[i]
		if i < texts.size():
			l.visible = true
			l.text = str(texts[i])
			var c = colors[i] if i < colors.size() else normal_col
			if c is Color:
				l.add_theme_color_override("font_color", c)
		else:
			l.visible = false
	ui_hint.visible = plain_mode
	ui_panel.visible = true
	_place_panel()

func _place_panel() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var size := vp.get_visible_rect().size
	var w: float = minf(UI_WIDTH, maxf(280.0, size.x - 40.0))
	ui_panel.custom_minimum_size = Vector2(w, 0.0)
	ui_panel.size = Vector2(w, 0.0)
	var min_sz: Vector2 = ui_panel.get_combined_minimum_size()
	ui_panel.size = Vector2(w, min_sz.y)
	var y: float = size.y - UI_BOTTOM_SAFE - ui_panel.size.y
	ui_panel.position = Vector2((size.x - w) * 0.5, maxf(8.0, y))


# ---------------------------------------------------------------------------
# Realism+ 模块联动：真实命中事件（地面 _hit_at / 直升机 take_blast）
# ---------------------------------------------------------------------------

static func _cr_zone_to_armor(zone: int) -> String:
	if zone == Vehicle.Zone.FRONT:
		return "front"
	if zone == Vehicle.Zone.REAR:
		return "rear"
	if zone == Vehicle.Zone.TURRET:
		return "turret"
	return "side"

func _cr_armor_mm(kind_i: int, armor_zone: String) -> float:
	var ent = armor_entries.get(str(kind_i), null)
	if ent is Dictionary:
		return float(ent.get(armor_zone, 0.0))
	return 0.0

# 复刻原版 Vehicle._hit_at 的 zone/表面法线判定，得到穿深几何：
# {vehicle, zone(Vehicle.Zone), through, angle, armor_mm, penetrated, damage, armor_zone, raw, effective}
func cr_hit_geometry(hull, at: Vector3, through: float, m: float) -> Dictionary:
	var res := {"zone": -1, "through": through, "angle": 0.0, "armor_mm": 0.0,
		"penetrated": false, "damage": through, "armor_zone": "front", "raw": through, "effective": 0.0}
	if hull == null or not is_instance_valid(hull):
		return res
	var kind_i: int = int(hull.get("kind"))
	if kind_i < 0 or kind_i >= Vehicle.HULL.size():
		return res
	var box: Vector3 = Vehicle.HULL[kind_i]
	var half: Vector3 = box * 0.5
	var xf: Transform3D = hull.global_transform if hull.is_inside_tree() else hull.transform
	var local: Vector3 = xf.affine_inverse() * at
	var surf: Vector3 = Vector3(clampf(local.x, - half.x, half.x),
		clampf(local.y, 0.0, box.y), clampf(local.z, - half.z, half.z))
	var dx: float = half.x - absf(surf.x)
	var dz: float = half.z - absf(surf.z)
	var dy: float = box.y - surf.y
	var zone: int = Vehicle.Zone.FLANK
	var n_local := Vector3.UP
	var tur = hull.get("_turret")
	var turreted: bool = (tur != null and not bool(hull.get("_turret_flying")))
	if not turreted and hull.has_method("is_ifv"):
		turreted = bool(hull.call("is_ifv"))
	if not turreted and hull.has_method("is_apc"):
		turreted = bool(hull.call("is_apc"))
	if turreted and surf.y > box.y * 0.66 and dy <= minf(dx, dz) + 0.05:
		zone = Vehicle.Zone.TURRET
		# 炮塔分区法线：来自顶部的攻击用 UP，否则用水平主方向
		var dl: Vector3 = local - Vector3(0.0, box.y * 0.5, 0.0)
		if absf(dl.y) > 0.75 * maxf(dl.length(), 0.01):
			n_local = Vector3.UP
		else:
			n_local = Vector3(0.0, 0.0, signf(dl.z) if absf(dl.z) > 0.01 else - 1.0)
	elif dx <= dz:
		n_local = Vector3(signf(surf.x) if absf(surf.x) > 0.01 else 1.0, 0.0, 0.0)
		surf.x = n_local.x * half.x
		if surf.y < box.y * 0.4:
			zone = Vehicle.Zone.GEAR_L if surf.x < 0.0 else Vehicle.Zone.GEAR_R
	else:
		n_local = Vector3(0.0, 0.0, signf(surf.z) if absf(surf.z) > 0.01 else - 1.0)
		surf.z = n_local.z * half.z
		zone = Vehicle.Zone.FRONT if surf.z < 0.0 else Vehicle.Zone.REAR
	var world_surf: Vector3 = xf * surf
	var out_n: Vector3 = (xf.basis * n_local).normalized()
	var incoming: Vector3 = world_surf - at
	if incoming.length_squared() < 1e-6:
		incoming = - out_n
	incoming = incoming.normalized()
	var cos_a: float = clampf(- incoming.dot(out_n), 0.0, 1.0)
	var ang_deg: float = rad_to_deg(acos(cos_a))
	var az: String = _cr_zone_to_armor(zone)
	var mm: float = _cr_armor_mm(kind_i, az)
	var raw: float = through / m if m > 0.001 else through
	var eff: float = (mm * armor_k) / maxf(cos_a, 0.2)
	var penetrated: bool = raw > 0.0 and ang_deg < 70.0 and raw >= eff
	res["zone"] = zone
	res["through"] = through
	res["angle"] = ang_deg
	res["armor_mm"] = mm
	res["armor_zone"] = az
	res["raw"] = raw
	res["effective"] = eff
	res["penetrated"] = penetrated
	res["damage"] = through
	res["surf_local"] = surf
	res["normal_local"] = n_local
	var is_heli_kind: bool = bool((comp_entries.get(str(kind_i), {}) as Dictionary).get("heli", false))
	if is_heli_kind:
		res["comp"] = _cr_heli_comp_for_zone(zone)
	else:
		res["comp"] = cr_comp_pick(kind_i, surf, n_local)
	return res

func cr_heli_geometry(hull, from: Vector3, amount: float) -> Dictionary:
	if hull == null or not is_instance_valid(hull):
		return {"penetrated": false, "through": 0.0, "damage": 0.0, "comp": ""}
	var m: float = 1.0
	if hull.has_method("armour_multiplier"):
		m = float(hull.call("armour_multiplier", from))
	elif hull.has_method("armor_multiplier"):
		m = float(hull.call("armor_multiplier", from))
	var through: float = amount * m
	var g: Dictionary = cr_hit_geometry(hull, from, through, m)
	g["heli"] = true
	if not g.has("comp") or str(g.get("comp", "")) == "":
		var kind_h: int = int(hull.get("kind"))
		if bool((comp_entries.get(str(kind_h), {}) as Dictionary).get("heli", false)):
			g["comp"] = _cr_heli_comp_for_zone(int(g.get("zone", -1)))
	return g

# 直升机不做位置盒：按命中分区映射到 4 个简化组件
func _cr_heli_comp_for_zone(zone: int) -> String:
	var zmap: Dictionary = comp_rules.get("heli_zone_map", {})
	var key := "flank"
	if zone == Vehicle.Zone.FRONT:
		key = "front"
	elif zone == Vehicle.Zone.REAR:
		key = "rear"
	elif zone == Vehicle.Zone.TURRET:
		key = "turret"
	elif zone == Vehicle.Zone.GEAR_L or zone == Vehicle.Zone.GEAR_R:
		key = "gear"
	return str(zmap.get(key, "transmission"))

# ---------------------------------------------------------------------------
# 组件表 / 位置盒 / 统一穿深判定
# ---------------------------------------------------------------------------

func cr_comp_entry(kind: int):
	return comp_entries.get(str(kind), null)

func cr_comp_rules() -> Dictionary:
	return comp_rules

func cr_comp_display() -> Array:
	return comp_display.duplicate()

func cr_comp_display_name(kind: int, cid: String) -> String:
	var base := str(comp_names.get(cid, cid))
	if cid == "track_l" or cid == "track_r":
		var e = comp_entries.get(str(kind), null)
		if e is Dictionary and int(e.get("tyres", 0)) > 0:
			return "左行走机构" if cid == "track_l" else "右行走机构"
	return base

# 表面点沿法线向内的短射线求第一个命中的组件盒（单盒优先，盒按优先序打破平局）
func cr_comp_pick(kind: int, surf_local: Vector3, n_local: Vector3) -> String:
	var e = comp_entries.get(str(kind), null)
	if not (e is Dictionary):
		return ""
	var comps: Dictionary = e.get("components", {})
	var hullv: Array = e.get("hull", [1.0, 1.0, 1.0])
	var min_dim: float = minf(minf(float(hullv[0]), float(hullv[1])), float(hullv[2]))
	var depth: float = maxf(0.25, float(comp_rules.get("box_ray_depth_frac", 0.5)) * min_dim)
	var prio: Array = comp_rules.get("box_priority", comp_display)
	var dir: Vector3 = - n_local.normalized() if n_local.length_squared() > 1e-8 else Vector3(0.0, - 1.0, 0.0)
	var origin: Vector3 = surf_local - dir * 0.02
	var best_id := ""
	var best_t := 1e9
	var best_p := 99999
	for idx in prio.size():
		var cid := str(prio[idx])
		var c = comps.get(cid, null)
		if not (c is Dictionary) or not bool(c.get("present", false)):
			continue
		for bv in c.get("boxes", []):
			if not (bv is Dictionary):
				continue
			var cc: Array = bv.get("c", [0.0, 0.0, 0.0])
			var ss: Array = bv.get("s", [0.0, 0.0, 0.0])
			var t: float = _cr_ray_aabb(origin, dir,
				Vector3(float(cc[0]), float(cc[1]), float(cc[2])),
				Vector3(float(ss[0]), float(ss[1]), float(ss[2])))
			if t < 0.0 or t > depth + 0.05:
				continue
			if t < best_t - 0.03 or (absf(t - best_t) <= 0.03 and idx < best_p):
				best_t = t
				best_p = idx
				best_id = cid
	return best_id

func _cr_ray_aabb(o: Vector3, d: Vector3, c: Vector3, s: Vector3) -> float:
	var mn := c - s * 0.5
	var mx := c + s * 0.5
	var tmin := - 1e9
	var tmax := 1e9
	for ax in 3:
		var oo: float = o[ax]
		var dd: float = d[ax]
		if absf(dd) < 1e-6:
			if oo < mn[ax] or oo > mx[ax]:
				return - 1.0
		else:
			var t1: float = (mn[ax] - oo) / dd
			var t2: float = (mx[ax] - oo) / dd
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return - 1.0
	if tmax < 0.0:
		return - 1.0
	return maxf(tmin, 0.0)

# 统一单次穿深/跳弹判定：供 shell/rocket._deflect 调用；结果由 _hit_at 通过 cr_take_shot 复用
func cr_resolve_shot(hull, hit_position: Vector3, hit_normal: Vector3, incoming: Vector3, penetration: float, proj_kind: String) -> Dictionary:
	var res := {"ricochet": true, "penetrated": false, "zone": - 1, "angle": 0.0, "armor_mm": 0.0,
		"armor_zone": "front", "effective": 0.0, "penetration": penetration, "raw": penetration,
		"kind": proj_kind, "chance": 0.0, "rolled": 0.0, "reason": "",
		"surf_local": Vector3.ZERO, "normal_local": Vector3.UP, "comp": "",
		"through": penetration, "damage": penetration}
	if hull == null or not is_instance_valid(hull):
		res["reason"] = "bad_hull"
		return res
	var kind_i: int = int(hull.get("kind"))
	var ent = armor_entries.get(str(kind_i), null)
	if not (ent is Dictionary):
		res["reason"] = "no_armor_entry"
		return res
	if kind_i < 0 or kind_i >= Vehicle.HULL.size():
		res["reason"] = "bad_kind"
		return res
	var box: Vector3 = Vehicle.HULL[kind_i]
	var half: Vector3 = box * 0.5
	var xf: Transform3D = hull.global_transform if hull.is_inside_tree() else hull.transform
	var local: Vector3 = xf.affine_inverse() * hit_position
	var surf: Vector3 = Vector3(clampf(local.x, - half.x, half.x),
		clampf(local.y, 0.0, box.y), clampf(local.z, - half.z, half.z))
	var nrm_w: Vector3 = hit_normal.normalized() if hit_normal.length_squared() > 1e-8 else Vector3.UP
	var n_local: Vector3 = (xf.basis.inverse() * nrm_w).normalized()
	return cr_shoot_geometry(hull, surf, n_local, nrm_w, incoming, penetration, proj_kind)

# 已知表面局部点与法线的统一判定（cr_resolve_shot / 测试共用）
func cr_shoot_geometry(hull, surf: Vector3, n_local: Vector3, n_world: Vector3, incoming: Vector3, penetration: float, proj_kind: String) -> Dictionary:
	var res := {"ricochet": true, "penetrated": false, "zone": - 1, "angle": 0.0, "armor_mm": 0.0,
		"armor_zone": "front", "effective": 0.0, "penetration": penetration, "raw": penetration,
		"kind": proj_kind, "chance": 0.0, "rolled": 0.0, "reason": "",
		"surf_local": surf, "normal_local": n_local, "comp": "",
		"through": penetration, "damage": penetration}
	var kind_i: int = int(hull.get("kind"))
	var ent = armor_entries.get(str(kind_i), null)
	if not (ent is Dictionary):
		res["reason"] = "no_armor_entry"
		return res
	var box: Vector3 = Vehicle.HULL[kind_i]
	var half: Vector3 = box * 0.5
	var dx: float = half.x - absf(surf.x)
	var dz: float = half.z - absf(surf.z)
	var dy: float = box.y - surf.y
	var zone: int = Vehicle.Zone.FLANK
	var tur = hull.get("_turret")
	var turreted: bool = (tur != null and not bool(hull.get("_turret_flying")))
	if not turreted and hull.has_method("is_ifv"):
		turreted = bool(hull.call("is_ifv"))
	if not turreted and hull.has_method("is_apc"):
		turreted = bool(hull.call("is_apc"))
	if turreted and surf.y > box.y * 0.66 and dy <= minf(dx, dz) + 0.05:
		zone = Vehicle.Zone.TURRET
	elif dx <= dz:
		if surf.y < box.y * 0.4:
			zone = Vehicle.Zone.GEAR_L if surf.x < 0.0 else Vehicle.Zone.GEAR_R
		else:
			zone = Vehicle.Zone.FLANK
	else:
		zone = Vehicle.Zone.FRONT if surf.z < 0.0 else Vehicle.Zone.REAR
	var inc: Vector3 = incoming.normalized() if incoming.length_squared() > 1e-8 else - n_world.normalized()
	var cos_a: float = clampf( - inc.dot(n_world.normalized()), 0.0, 1.0)
	var ang_deg: float = rad_to_deg(acos(cos_a))
	var az: String = _cr_zone_to_armor(zone)
	var mm: float = _cr_armor_mm(kind_i, az)
	var floor_cos: float = 0.5 if proj_kind == "HEAT" else 0.2
	var eff: float = (mm * armor_k) / maxf(cos_a, floor_cos)
	var ang_limit: float = 82.0 if proj_kind == "HEAT" else 70.0
	var pen_ok: bool = penetration > 0.0 and ang_deg < ang_limit and penetration >= eff
	res["zone"] = zone
	res["angle"] = ang_deg
	res["armor_mm"] = mm
	res["armor_zone"] = az
	res["effective"] = eff
	res["raw"] = penetration
	res["penetrated"] = pen_ok
	res["ricochet"] = not pen_ok
	res["reason"] = "penetrated" if pen_ok else ("high_angle" if ang_deg >= ang_limit else "insufficient_pen")
	res["normal_local"] = n_local
	res["surf_local"] = surf
	var is_heli_kind: bool = bool((comp_entries.get(str(kind_i), {}) as Dictionary).get("heli", false))
	res["comp"] = _cr_heli_comp_for_zone(zone) if is_heli_kind else cr_comp_pick(kind_i, surf, n_local)
	_armor_log("shot kind=%d zone=%s ang=%.1f pen=%.1f armor=%.0fmm eff=%.1f -> %s (%s) comp=%s" % [
		kind_i, az, ang_deg, penetration, mm, eff, "PEN" if pen_ok else "BOUNCE", proj_kind, str(res["comp"])])
	return res

func cr_store_shot(hull, res: Dictionary) -> void:
	if hull == null or not is_instance_valid(hull) or res.is_empty():
		return
	_pending_shot = {"vid": hull.get_instance_id(), "t": Time.get_ticks_msec(), "res": res.duplicate(true)}

func cr_take_shot(hull, at: Vector3, through: float, m: float) -> Dictionary:
	var ev := {}
	if not _pending_shot.is_empty():
		var p: Dictionary = _pending_shot
		_pending_shot = {}
		if hull != null and int(p.get("vid", 0)) == hull.get_instance_id() and Time.get_ticks_msec() - int(p.get("t", 0)) <= 800:
			ev = (p.get("res", {}) as Dictionary).duplicate(true)
			ev["through"] = through
			ev["damage"] = through
			ev["raw"] = through / m if m > 0.001 else through
			ev["m"] = m
			return ev
	return cr_hit_geometry(hull, at, through, m)

func cr_pending_shot_clear() -> void:
	_pending_shot = {}

func cr_comp_dead(hull, cid: String) -> bool:
	if not active or hull == null or not is_instance_valid(hull):
		return false
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_comp_dead"):
		return bool(host_node.call("realism_comp_dead", hull, cid))
	return false

func cr_speed_factor(hull) -> float:
	if not active or hull == null or not is_instance_valid(hull):
		return 1.0
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_comp_speed_factor"):
		return float(host_node.call("realism_comp_speed_factor", hull))
	return 1.0

func cr_engine_stopped(hull) -> bool:
	# v2.4.5：只读查询发动机是否停机（新组件 system 发动机归零 或 旧模块 engine 标志）。
	# 不要求 active：乘员关闭但注入脚本仍在场景中时也能沿用同一停机判定。
	if hull == null or not is_instance_valid(hull):
		return false
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_engine_stopped"):
		return bool(host_node.call("realism_engine_stopped", hull))
	return false

func cr_barrel_scatter(hull) -> float:
	if not cr_comp_dead(hull, "barrel"):
		return 0.0
	return float(comp_rules.get("barrel_scatter_rad", 0.07))

# 注入子类调用：把一次真实命中事件交给 Realism+ 模块层（只入队，不在此判定）
func cr_emit_hit(ev: Dictionary) -> void:
	if not active:
		return
	if ev.is_empty():
		return
	_hit_seq += 1
	ev["seq"] = _hit_seq
	ev["t_ms"] = Time.get_ticks_msec()
	var rec := {"seq": _hit_seq, "vid": (ev.get("vehicle").get_instance_id() if ev.get("vehicle") != null and is_instance_valid(ev.get("vehicle")) else 0),
		"zone": int(ev.get("zone", -1)), "through": float(ev.get("through", 0.0)), "angle": float(ev.get("angle", 0.0)),
		"armor_mm": float(ev.get("armor_mm", 0.0)), "penetrated": bool(ev.get("penetrated", false)),
		"damage": float(ev.get("damage", 0.0)), "heli": bool(ev.get("heli", false)),
		"comp": str(ev.get("comp", ""))}
	hit_ring.append(rec)
	if hit_ring.size() > 80:
		hit_ring.pop_front()
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_on_crew_hit"):
		host_node.call("_on_crew_hit", ev)

func cr_hit_ring() -> Array:
	return hit_ring.duplicate(true)
