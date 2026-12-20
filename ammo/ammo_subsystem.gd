extends Node
## Realism+ 弹药模块（载具分弹种 · v2.9.0）
## 功能：分弹种弹药池（挂钩 Shell / Rocket 发射，按 hull_ammo 总量最大余数法分配）+ 玩家手动切弹（Alt+V / 面板）
##      + AI 按目标自动选弹 + 按 War Thunder 基准的装填时间（reload_s × 装填模式乘员因素）+ 联机房主权威/客户端只读。
## 依赖：Crew 子系统注入 shell_refined/rocket_refined/vehicle_refined（crew_refinement 关闭时仍可为弹药单独注入）。
## 门控：ammo_system 开启 且 难度≠原版；单机/联机房主完整启用；联机客户端只读房主快照（不本地扣弹/不本地自动选弹）。
## 数据：ammo/ammo_table.json（相对 mod 目录，经 api.load_json 读取）。
## v2.10.1 弹种平衡（协议保持 4，不改 net/）：
##   穿深统一换算：game_pen = through × consts.pen_scale(0.315)；壳弹 shell_armour_k = game_pen / shell_armour(150)，
##   火箭/ATGM rocket_armour = game_pen，均在 _make_spec() 运行时写入 spec（表内只存 WT 原始 pen_mm/through）。
##   AI 选弹：MBT/重甲→最高穿深 APFSDS/AP；轻甲/软皮→默认 AP 优先（用尽或无法有效击穿再回退高档 AP）；
##   步兵→HE/HEI 优先，其次 HEAT/ATGM，再到 AP（M1028 Canister 不主动选）；空中→仅实际载具目标为空中单位时套用，
##   不再用 _mg_air 强行切弹，无匹配弹种时显式保持当前可用弹种；无目标显式保持当前可用弹种。
##   手动覆盖：即使 ammo_auto_player=true，玩家手动选弹（Alt+V/点击/select_index_local）后下一发以手动选择为准，
##   发射一次后清除覆盖恢复自动；ammo_auto_player=false 时全程手动。
## v2.10.0 增补（1A，版本号不变，协议保持 4）：
##   1A.2 get_rows() 增加 reload_eff（最终装填秒数，与实际开火同一公式）；联机客户端取房主 KIND_AMMO 快照携带的权威值；
##   1A.3 Realism+ 专用老兵装填系数 VET_RELOAD_MUL（最高档 10/13≈0.76923，参考 WT 王牌车组），不改游戏本体 Veterancy.GUN_RELOAD_MUL。

const TABLE_REL := "ammo/ammo_table.json"
const ARMOR_TABLE_REL := "crew/data/armor_table.json"
const SLOT_KEYS := ["shell", "tow"]
const SLOT_ID := {"shell": 0, "tow": 1}
# 目标载具类别（与 main.gd 的 CLASS_* 同源）
# v2.10.1：MBT/重甲（用最高穿深 AP）与轻甲（IFV/APC/Stryker 等，默认 AP 优先）分开
const CLASS_HEAVY := [0, 7, 12, 27, 29, 30]
const CLASS_LIGHT_ARMOR := [1, 8, 9, 17, 19, 20]
const CLASS_SOFT := [2, 3, 4, 5, 10, 11, 13, 14, 18, 21, 22, 23, 24, 25, 26, 28]
const CLASS_AIR := [6, 15, 16, 31]
const AP_CLASSES := ["APFSDS", "APDS", "AP"]
const PEN_SCALE_DEFAULT := 0.315
const SHELL_ARMOUR_DEFAULT := 150.0
# v2.10.0（1A.3）：Realism+ 专用老兵装填系数（下标=车组等级 0..4，人工装填专用；自动装填不吃此系数）。
# 最高档 10/13≈0.76923：WT 基础→王牌比例（Leopard 2A7V 7.8→6.0、M1A2 6.5→5.0、M2A3 TOW 13→10 均≈0.769）；
# 低等级从 1.0 单调递进到该值；与 Realism+ 乘员倍率各乘一次，满员最高老兵最终≈0.769×基础（不叠到 0.75 以下）。
const VET_RELOAD_MUL := [1.0, 0.945, 0.89, 0.83, 0.76923]

var api = null
var host_node = null
var table: Dictionary = {}
var ammo_defs: Dictionary = {}
var veh_defs: Dictionary = {}
var _def_keys: Array = []
var _enabled := false
var _states: Dictionary = {}
var _pending_shell: Dictionary = {}
var _pending_tow: Dictionary = {}
var _t := 0.0
var _pen_scale := PEN_SCALE_DEFAULT
var _shell_armour := SHELL_ARMOUR_DEFAULT
var _armor_front: Dictionary = {}     # kind(str) -> 车体正面基础名义装甲（游戏单位；仅用于“默认 AP 是否有效击穿”判断）
var _diag := {"shots": 0, "tow": 0, "fallbacks": 0, "empty": 0, "sync_resets": 0,
	"auto": 0, "manual": 0, "client_apply": 0, "blocked": 0}

# 测试/自测用
var gate_override := -1        # -1=按门控；0=强制关；1=强制开
var cfg_override: Dictionary = {}
var role_override := -1        # -1=按宿主；0=单机；1=联机房主；2=联机客户端
var armor_front_override: Dictionary = {}   # 仅测试：kind(str) -> front，覆盖装甲表正面值
var _local_defaults := {"ammo_system": true, "difficulty": "平衡",
	"ammo_auto_ai": true, "ammo_auto_player": false}


func setup(p_host, p_api) -> void:
	host_node = p_host
	api = p_api
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_in_group("rp_ammo_subsystem"):
		add_to_group("rp_ammo_subsystem")
	var data := {}
	if api != null and api.has_method("load_json"):
		data = api.load_json(TABLE_REL, {})
	init_runtime(data)
	if api != null and api.has_method("load_json"):
		load_armor_table(api.load_json(ARMOR_TABLE_REL, {}))
	if api != null and api.has_method("log_info"):
		api.log_info("[ammo] ammo_table loaded: schema=%s ver=%s ammo=%d vehicles=%d active=%s role=%d pen_scale=%.3f armor_entries=%d" % [
			str(table.get("schema", "?")), str(table.get("version", "?")),
			ammo_defs.size(), veh_defs.size(), str(is_active()), _mp_role(), _pen_scale, _armor_front.size()])
	set_process(true)


func init_runtime(data) -> void:
	table = data if data is Dictionary else {}
	ammo_defs = table.get("ammo", {}) if table.get("ammo", null) is Dictionary else {}
	veh_defs = table.get("vehicles", {}) if table.get("vehicles", null) is Dictionary else {}
	var consts = table.get("consts", {})
	if consts is Dictionary:
		_pen_scale = float((consts as Dictionary).get("pen_scale", PEN_SCALE_DEFAULT))
		_shell_armour = maxf(1.0, float((consts as Dictionary).get("shell_armour", SHELL_ARMOUR_DEFAULT)))
	else:
		_pen_scale = PEN_SCALE_DEFAULT
		_shell_armour = SHELL_ARMOUR_DEFAULT
	if _pen_scale <= 0.0:
		_pen_scale = PEN_SCALE_DEFAULT
	_def_keys = ammo_defs.keys()
	_enabled = not ammo_defs.is_empty() and not veh_defs.is_empty()
	_states.clear()
	_pending_shell.clear()
	_pending_tow.clear()
	if not _enabled and api != null and api.has_method("log_warn"):
		api.log_warn("[ammo] ammo_table.json 缺失或为空，弹药模块停用")


## v2.10.1：读取装甲表车体正面基础名义装甲（游戏单位；只读 front，不读 armor_k/armor_scale）
func load_armor_table(data) -> void:
	_armor_front.clear()
	if not (data is Dictionary):
		return
	var ent = (data as Dictionary).get("entries", {})
	if not (ent is Dictionary):
		return
	for k in (ent as Dictionary).keys():
		var e = (ent as Dictionary)[k]
		if e is Dictionary and (e as Dictionary).has("front"):
			_armor_front[str(k)] = float((e as Dictionary).get("front", 0.0))


func pen_scale() -> float:
	return _pen_scale


func shell_armour_ref() -> float:
	return _shell_armour


func _log(msg: String) -> void:
	if api != null and api.has_method("log_info"):
		api.log_info("[ammo] " + msg)


func _cfg(key: String, def_value):
	if cfg_override.has(key):
		return cfg_override[key]
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_setting"):
		return host_node.call("realism_setting", key, def_value)
	if api != null and api.has_method("get_setting"):
		return api.get_setting(key, def_value)
	return _local_defaults.get(key, def_value)


func _mp_role() -> int:
	if role_override >= 0:
		return role_override
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_role"):
		return int(host_node.call("_mp_role"))
	if api != null and api.has_method("is_online_mp") and bool(api.is_online_mp()):
		return 1
	return 0


## 联机客户端：只读房主快照；不本地扣弹、不本地自动选弹、不本地结算装填
func is_client() -> bool:
	return _mp_role() == 2


func is_client_readonly() -> bool:
	return is_client()


func is_active() -> bool:
	if not _enabled:
		return false
	if gate_override >= 0:
		return gate_override == 1
	if not bool(_cfg("ammo_system", true)):
		return false
	if str(_cfg("difficulty", "平衡")) == "原版":
		return false
	if api != null and api.has_method("is_solo_split_active") and bool(api.is_solo_split_active()):
		return false
	# 联机客户端需已完成 Realism+ 握手（房主设置快照已镜像）
	if is_client() and host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_client_on"):
		if not bool(host_node.call("_mp_client_on")):
			return false
	return true


func _selected_vehicles() -> Array:
	if api == null or not api.has_method("get_game"):
		return []
	var g = api.get_game()
	if g == null or not is_instance_valid(g):
		return []
	var cmd = g.get("command")
	if cmd == null or not is_instance_valid(cmd):
		return []
	var sv = cmd.get("selected_vehicles")
	if sv is Array:
		return sv
	return []


# ------------------------------------------------------------------ pools
static func distribute(total: int, weights: Array) -> Array:
	var n: int = weights.size()
	var out: Array = []
	if n <= 0:
		return out
	for i in range(n):
		out.append(0)
	if total <= 0:
		return out
	var sumw := 0.0
	for w in weights:
		sumw += maxf(0.0, float(w))
	if sumw <= 0.0:
		out[0] = total
		return out
	var used := 0
	var fracs: Array = []
	for i in range(n):
		var exact: float = float(total) * maxf(0.0, float(weights[i])) / sumw
		var fl: int = int(floor(exact))
		out[i] = fl
		used += fl
		fracs.append([exact - float(fl), i])
	var rem: int = total - used
	if rem > 0:
		# 断小数位相同时取更小的下标（稳定）
		fracs.sort_custom(func(a, b):
			if absf(float(a[0]) - float(b[0])) > 1e-9:
				return float(a[0]) > float(b[0])
			return int(a[1]) < int(b[1]))
		for k in range(rem):
			out[int(fracs[k % n][1])] += 1
	return out


static func _pget(obj, name: String, defv = null):
	if obj == null or not is_instance_valid(obj):
		return defv
	var val = obj.get(name)
	if val == null:
		return defv
	return val


func _hull_ammo(v):
	var ha = v.get("hull_ammo")
	if ha != null and is_instance_valid(ha):
		return ha
	return null


func _slot_totals(v, slot_name: String) -> Array:
	# 返回 [total, max]；无 hull_ammo 时返回 [-1, -1]（由调用方用表基准）
	var ha = _hull_ammo(v)
	if ha == null:
		return [-1, -1]
	if slot_name == "shell":
		return [int(ha.get("shells")), int(ha.get("shells_max"))]
	if slot_name == "tow":
		return [int(ha.get("tows")), int(ha.get("tows_max"))]
	return [-1, -1]


# ------------------------------------------------------------------ reload / kinds
static func reload_time(spec: Dictionary, vet_mul: float, cr_mult: float) -> float:
	# 返回应用乘员因素后的装填秒数；无 reload_s 返回 -1（调用方回退旧常量）
	var rs := float(spec.get("reload_s", 0.0))
	if rs <= 0.0:
		return -1.0
	var mode := str(spec.get("reload_mode", "manual"))
	if mode == "auto" or mode == "autoloader" or mode == "自动" or mode == "机械":
		return rs
	return rs * vet_mul * cr_mult


static func proj_kind_of(spec: Dictionary) -> String:
	# AP/APFSDS/HE → "AP"；HEAT/ATGM → "HEAT"
	var cls := str(spec.get("class", ""))
	if cls == "HEAT" or cls == "ATGM" or cls == "HEATFS":
		return "HEAT"
	if cls == "AP" or cls == "APDS" or cls == "APFSDS" or cls == "HE" or cls == "HEI" or cls == "Canister":
		return "AP"
	return "HEAT" if str(spec.get("proj_kind", "")) == "HEAT" else "AP"


## 当前车组等级对应的 Realism+ 老兵装填系数（0..4 档；不改游戏本体 Veterancy.GUN_RELOAD_MUL）
func _vet_mul(v) -> float:
	var g := 0
	if v != null and is_instance_valid(v):
		var cg = v.get("crew_grade")
		if cg != null:
			g = int(cg)
	return float(VET_RELOAD_MUL[clampi(g, 0, 4)])


## 当前弹种的实际装填时间；无 reload_s 返回 -1（调用方保留旧 RELOAD/TOW_RELOAD 行为）
func reload_for(v, spec: Dictionary, cr_mult: float) -> float:
	return reload_time(spec, _vet_mul(v), cr_mult)


func def_index_of(id: String) -> int:
	return _def_keys.find(id)


func def_id_at(idx: int) -> String:
	if idx < 0 or idx >= _def_keys.size():
		return ""
	return str(_def_keys[idx])


func _reload_meta(kind: int, slot_name: String, aid: String) -> Array:
	# 返回 [reload_s, reload_mode, reload_source]（ammo 条目可覆盖槽位值）
	var vd = veh_defs.get(str(kind), null)
	if not (vd is Dictionary):
		return [0.0, "manual", ""]
	var slots = (vd as Dictionary).get("slots", {})
	if not (slots is Dictionary) or not (slots as Dictionary).has(slot_name):
		return [0.0, "manual", ""]
	var sd = (slots as Dictionary)[slot_name]
	if not (sd is Dictionary):
		return [0.0, "manual", ""]
	var rs := float(sd.get("reload_s", 0.0))
	var mode := str(sd.get("reload_mode", "manual"))
	var src := str(sd.get("reload_source", ""))
	for a in sd.get("ammo", []):
		if a is Dictionary and str(a.get("id", "")) == aid:
			if float(a.get("reload_s", 0.0)) > 0.0:
				rs = float(a.get("reload_s", 0.0))
			if str(a.get("reload_mode", "")) != "":
				mode = str(a.get("reload_mode", ""))
			if str(a.get("reload_source", "")) != "":
				src = str(a.get("reload_source", ""))
			break
	return [rs, mode, src]


func ensure_state(v) -> Dictionary:
	if v == null or not is_instance_valid(v):
		return {}
	var id: int = v.get_instance_id()
	var st0 = _states.get(id, null)
	if st0 is Dictionary:
		st0["player"] = bool(v.get("player"))
		return st0
	var kind: int = int(_pget(v, "kind", -1))
	var vd = veh_defs.get(str(kind), null)
	if not (vd is Dictionary):
		_states[id] = {"kind": kind, "slots": {}, "player": bool(v.get("player")), "empty_def": true, "synced": not is_client()}
		return _states[id]
	var slots_in = vd.get("slots", {})
	var st := {"kind": kind, "slots": {}, "player": bool(v.get("player")), "empty_def": false, "synced": not is_client()}
	if slots_in is Dictionary:
		for slot_name in slots_in.keys():
			var sd = slots_in[slot_name]
			if not (sd is Dictionary):
				continue
			if not bool(sd.get("supported", false)):
				continue
			var hook := str(sd.get("hook", ""))
			if not (hook in ["shell", "rocket"]):
				continue
			var ids: Array = []
			var weights: Array = []
			var reloads: Array = []
			var modes: Array = []
			var srcs: Array = []
			for a in sd.get("ammo", []):
				if a is Dictionary:
					var aid_i := str(a.get("id", ""))
					ids.append(aid_i)
					weights.append(int(a.get("count", 0)))
					var rmeta := _reload_meta(kind, slot_name, aid_i)
					reloads.append(float(rmeta[0]))
					modes.append(str(rmeta[1]))
					srcs.append(str(rmeta[2]))
			if ids.is_empty():
				continue
			var basis: int = int(sd.get("basis", 0))
			var weights_sum := 0
			for w in weights:
				weights_sum += int(w)
			if basis <= 0:
				basis = weights_sum
			var tt := _slot_totals(v, slot_name)
			var total: int = int(tt[0]) if int(tt[0]) >= 0 else basis
			var mx: int = int(tt[1]) if int(tt[1]) >= 0 else basis
			var dflt := str(sd.get("default", ""))
			var sl := {"hook": hook, "ids": ids, "weights": weights, "basis": basis,
				"counts": distribute(total, weights), "maxes": distribute(mx, weights), "selected": 0,
				"default_id": dflt, "manual_override": false,
				"reload_s": reloads, "reload_mode": modes, "reload_source": srcs,
				"shots": 0, "ver": 0}
			sl["selected"] = ids.find(dflt) if dflt != "" else 0
			if int(sl["selected"]) < 0:
				sl["selected"] = 0
			st["slots"][slot_name] = sl
	_states[id] = st
	return st


func _sync_vehicle(v, st: Dictionary) -> void:
	if is_client():
		return
	if not (st.get("slots", null) is Dictionary) or (st["slots"] as Dictionary).is_empty():
		return
	for slot_name in (st["slots"] as Dictionary).keys():
		var sl: Dictionary = st["slots"][slot_name]
		var tt := _slot_totals(v, slot_name)
		if int(tt[0]) < 0:
			continue
		var total: int = int(tt[0])
		var mx: int = int(tt[1])
		var sum := 0
		for c in sl["counts"]:
			sum += int(c)
		if sum != total:
			sl["counts"] = distribute(total, sl["weights"])
			sl["ver"] = int(sl.get("ver", 0)) + 1
			_diag["sync_resets"] = int(_diag["sync_resets"]) + 1
		var msum := 0
		for c in sl["maxes"]:
			msum += int(c)
		if msum != mx:
			sl["maxes"] = distribute(mx, sl["weights"])


func _tick_scan() -> void:
	if not is_active():
		return
	var client := is_client()
	var dead_ids: Array = []
	for id in _states.keys():
		var obj = instance_from_id(int(id))
		if obj == null or not is_instance_valid(obj):
			dead_ids.append(id)
			continue
		if client:
			continue
		var st = _states[id]
		if st is Dictionary:
			_sync_vehicle(obj, st)
			st["player"] = bool(obj.get("player"))
	for id in dead_ids:
		_states.erase(id)
	if client:
		return
	# 新载具懒登记（有表项的才建状态；空表的也会建空状态，避免反复查）
	if api != null and api.has_method("get_vehicles"):
		var va = api.get_vehicles()
		if va is Array:
			for v in va:
				if v != null and is_instance_valid(v) and not _states.has(v.get_instance_id()):
					ensure_state(v)


func _process(delta: float) -> void:
	_t = _t + delta
	if _t >= 0.25:
		_t = 0.0
		_tick_scan()


# ------------------------------------------------------------------ selection / auto
func _class_of(id: String) -> String:
	var a = ammo_defs.get(id, null)
	if a is Dictionary:
		return str(a.get("class", ""))
	return ""


func _through_of(id: String) -> float:
	var a = ammo_defs.get(id, null)
	if a is Dictionary:
		return float(a.get("through", 0.0))
	return 0.0


## v2.10.1：游戏内统一穿深 = WT 原始 through × pen_scale（单一换算常量）
func _game_pen_of(id: String) -> float:
	return _through_of(id) * _pen_scale


func game_pen_of(id: String) -> float:
	return _game_pen_of(id)


func _first_valid(arr: Array):
	for x in arr:
		if x != null and is_instance_valid(x):
			return x
	return null


func _pick_classes(sl: Dictionary, classes: Array) -> String:
	var ids: Array = sl["ids"]
	var counts: Array = sl["counts"]
	for cls in classes:
		for i in range(ids.size()):
			if int(counts[i]) > 0 and _class_of(str(ids[i])) == str(cls):
				return str(ids[i])
	return ""


func _pick_armored(sl: Dictionary) -> String:
	# MBT/重甲目标：最高穿深的 APFSDS/APDS/AP（按 game_pen 比较）；同穿深取表中靠前者；无则按表顺序回退 HEAT/ATGM/HE
	var ids: Array = sl["ids"]
	var counts: Array = sl["counts"]
	var best := -1
	var best_thr := -1.0
	for i in range(ids.size()):
		if int(counts[i]) <= 0:
			continue
		if not (str(_class_of(str(ids[i]))) in AP_CLASSES):
			continue
		var thr := _game_pen_of(str(ids[i]))
		if thr > best_thr + 1e-6:
			best = i
			best_thr = thr
	if best >= 0:
		return str(ids[best])
	return _pick_classes(sl, ["HEAT", "ATGM", "HEATFS", "HE"])


## v2.10.1：当前可用弹种（当前所选仍有余量则取之，否则按表顺序取第一个有余量的）；全空返回 ""
func _current_valid(sl: Dictionary) -> String:
	var ids: Array = sl["ids"]
	var counts: Array = sl["counts"]
	var sel: int = int(sl.get("selected", 0))
	if sel >= 0 and sel < ids.size() and int(counts[sel]) > 0:
		return str(ids[sel])
	for i in range(ids.size()):
		if int(counts[i]) > 0:
			return str(ids[i])
	return ""


## v2.10.1：默认 AP 是否“能有效击穿”目标（0° 对目标车体正面基础名义装甲；无装甲数据时按可击穿处理）
func _ap_effective_for(aid: String, tgt) -> bool:
	if tgt == null or not is_instance_valid(tgt):
		return true
	var k := str(int(_pget(tgt, "kind", -1)))
	var front := 0.0
	if armor_front_override.has(k):
		front = float(armor_front_override[k])
	elif _armor_front.has(k):
		front = float(_armor_front[k])
	if front <= 0.0:
		return true
	return _game_pen_of(aid) >= front


## v2.10.1：轻甲（IFV/APC/Stryker 等）/软皮目标——优先该槽默认 AP，不遇轻甲就消耗顶级弹；
## 默认 AP 用尽或无法有效击穿时再回退高档 AP（最高穿深），无 AP 时按 _pick_armored 的回退顺序。
func _pick_light(sl: Dictionary, tgt) -> String:
	var ids: Array = sl["ids"]
	var counts: Array = sl["counts"]
	var dflt := str(sl.get("default_id", ""))
	if dflt != "" and (str(_class_of(dflt)) in AP_CLASSES):
		var di: int = ids.find(dflt)
		if di >= 0 and int(counts[di]) > 0 and _ap_effective_for(dflt, tgt):
			return dflt
	var hi := _pick_armored(sl)
	if hi != "":
		return hi
	return _current_valid(sl)


func _auto_choice(v, sl: Dictionary) -> String:
	# v2.10.1：返回目标对应的可用弹种 id；槽全空返回 ""。无目标/无匹配弹种时显式返回当前可用弹种（保持当前弹种），
	# 不再用 "" 让调用方沿用旧弹；只有实际载具目标 kind ∈ CLASS_AIR 才套对空规则（不再看 _mg_air）。
	var tgt_veh = _first_valid([v.get("attack_hull"), v.get("_ifv_hull"), v.get("_auto_hull")])
	var tgt_man = _first_valid([v.get("attack_man"), v.get("_target"), v.get("_mg_target")])
	if tgt_veh != null:
		var k: int = int(_pget(tgt_veh, "kind", -1))
		if k in CLASS_AIR:
			# 空中目标：优先专用防空弹/高爆；无匹配弹种显式保持当前可用弹种
			var aa := _pick_classes(sl, ["SAM", "AA", "HEI", "HE"])
			return aa if aa != "" else _current_valid(sl)
		if k in CLASS_HEAVY:
			return _pick_armored(sl)
		# 轻甲/软皮：默认 AP 优先，用尽或无法有效击穿再回退高档
		return _pick_light(sl, tgt_veh)
	if tgt_man != null:
		# 步兵：HE 优先，其次 HEI，再到 HEAT/ATGM，最后 AP（M1028 Canister 不在列表内，不强迫 AI 使用）
		var inf := _pick_classes(sl, ["HE", "HEI", "HEAT", "HEATFS", "ATGM", "APFSDS", "APDS", "AP"])
		return inf if inf != "" else _current_valid(sl)
	return _current_valid(sl)


func _choose_for_shot(v, sl: Dictionary) -> int:
	var ids: Array = sl["ids"]
	var counts: Array = sl["counts"]
	if ids.is_empty():
		return -1
	var is_player: bool = bool(v.get("player"))
	var use_auto: bool = bool(_cfg("ammo_auto_player", false)) if is_player else bool(_cfg("ammo_auto_ai", true))
	if use_auto and bool(sl.get("manual_override", false)):
		# v2.10.1：玩家手动选弹覆盖——下一发必须以手动选择为准（不立即被 AI 规则改回），发射一次后清除覆盖
		sl["manual_override"] = false
		var sel0: int = int(sl.get("selected", 0))
		if sel0 >= 0 and sel0 < ids.size() and int(counts[sel0]) > 0:
			_diag["manual"] = int(_diag["manual"]) + 1
			_log("玩家手动覆盖 -> %s（本发后恢复自动）" % str(ids[sel0]))
			return sel0
	if not use_auto:
		# 全程手动：清除历史覆盖标记，避免之后开启自动选弹时残留
		sl["manual_override"] = false
	if use_auto:
		var want := _auto_choice(v, sl)
		if want != "":
			var wi := ids.find(want)
			if wi >= 0 and int(counts[wi]) > 0:
				if int(sl.get("selected", 0)) != wi:
					sl["selected"] = wi
					sl["ver"] = int(sl.get("ver", 0)) + 1
					_log("AI 自动选弹 -> %s" % str(ids[wi]))
				_diag["auto"] = int(_diag["auto"]) + 1
				return wi
			_diag["fallbacks"] = int(_diag["fallbacks"]) + 1
	var sel: int = int(sl.get("selected", 0))
	if sel >= 0 and sel < ids.size() and int(counts[sel]) > 0:
		return sel
	for i in range(ids.size()):
		if int(counts[i]) > 0:
			return i
	return -1


func _make_spec(sl: Dictionary, idx: int, slot_name: String, state: String) -> Dictionary:
	var aid: String = str(sl["ids"][idx])
	var raw = ammo_defs.get(aid, {})
	var spec: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	spec["id"] = aid
	spec["slot"] = slot_name
	spec["state"] = state
	spec["reload_s"] = float((sl.get("reload_s", []) as Array)[idx]) if idx < (sl.get("reload_s", []) as Array).size() else 0.0
	spec["reload_mode"] = str((sl.get("reload_mode", []) as Array)[idx]) if idx < (sl.get("reload_mode", []) as Array).size() else "manual"
	spec["reload_source"] = str((sl.get("reload_source", []) as Array)[idx]) if idx < (sl.get("reload_source", []) as Array).size() else ""
	# v2.10.1：统一穿深换算（运行时唯一来源）——表内 pen_mm/through 为 WT 原始数据，不改写；
	# 游戏内穿深 game_pen = through × pen_scale；壳弹 shell_armour_k = game_pen / shell_armour(150)；
	# 火箭/ATGM rocket_armour = game_pen。HE/HEI/Canister 同样走该路径（HE 爆炸定位主要靠 blast_k）。
	var gp: float = _through_of(aid) * _pen_scale
	spec["game_pen"] = gp
	spec["shell_armour_k"] = gp / _shell_armour
	spec["rocket_armour"] = gp
	return spec


func _take_slot(v, slot_name: String, counter: String) -> Dictionary:
	if not is_active():
		return {"state": "off"}
	if v == null or not is_instance_valid(v):
		return {"state": "off"}
	if is_client():
		return {"state": "client"}
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return {"state": "unsupported"}
	var slots: Dictionary = st.get("slots", {})
	if not slots.has(slot_name):
		return {"state": "unsupported"}
	var sl: Dictionary = slots[slot_name]
	var idx: int = _choose_for_shot(v, sl)
	if idx < 0:
		_diag["empty"] = int(_diag["empty"]) + 1
		_log("empty slot=%s kind=%s -> 不发射空弹" % [slot_name, str(_pget(v, "kind", -1))])
		return {"state": "empty", "slot": slot_name}
	sl["counts"][idx] = int(sl["counts"][idx]) - 1
	sl["shots"] = int(sl.get("shots", 0)) + 1
	sl["ver"] = int(sl.get("ver", 0)) + 1
	_diag[counter] = int(_diag[counter]) + 1
	var spec_out := _make_spec(sl, idx, slot_name, "ok")
	_log("fire slot=%s id=%s left=%d/%d ver=%d" % [slot_name, str(spec_out.get("id", "")),
		int(sl["counts"][idx]), int(sl["maxes"][idx]), int(sl["ver"])])
	return spec_out


## 主炮发射：扣池并返回本次弹种 spec（state: off/unsupported/client/empty/ok）
func fire_shell(v) -> Dictionary:
	return _take_slot(v, "shell", "shots")


## TOW/炮射导弹发射：扣池并返回 spec
func fire_tow(v) -> Dictionary:
	return _take_slot(v, "tow", "tow")


func take_shell_spec(v) -> Dictionary:
	var r: Dictionary = fire_shell(v)
	return r if str(r.get("state", "")) == "ok" else {}


func take_tow_spec(v) -> Dictionary:
	var r: Dictionary = fire_tow(v)
	return r if str(r.get("state", "")) == "ok" else {}


## 只读预览当前选择（不扣池）
func peek_spec(v, slot_name: String) -> Dictionary:
	if v == null or not is_instance_valid(v):
		return {}
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return {}
	var slots: Dictionary = st.get("slots", {})
	if not slots.has(slot_name):
		return {}
	var sl: Dictionary = slots[slot_name]
	var idx := int(sl.get("selected", 0))
	if idx < 0 or idx >= (sl["ids"] as Array).size():
		return {}
	return _make_spec(sl, idx, slot_name, "peek")


func set_pending_shell(v, spec: Dictionary) -> void:
	if v == null or not is_instance_valid(v):
		return
	_pending_shell[v.get_instance_id()] = spec


func set_pending_tow(v, spec: Dictionary) -> void:
	if v == null or not is_instance_valid(v):
		return
	_pending_tow[v.get_instance_id()] = spec


func _cr_mult_of(v) -> float:
	if v != null and is_instance_valid(v) and v.has_method("_cr_reload_mult"):
		return float(v.call("_cr_reload_mult"))
	return 1.0


func _apply_main_reload_snapshot(v, rt: float) -> void:
	if v == null or not is_instance_valid(v) or rt < 0.0:
		return
	var bg = v.get("bmp_guns")
	if bg != null and is_instance_valid(bg) and bg.get("_main_t") != null:
		bg.set("_main_t", rt)
	else:
		v.set("_reload_t", rt)


func _kind_supported_hook(kind: int, hook: String) -> bool:
	var vd = veh_defs.get(str(kind), null)
	if not (vd is Dictionary):
		return false
	var slots = (vd as Dictionary).get("slots", {})
	if not (slots is Dictionary):
		return false
	for sn in (slots as Dictionary).keys():
		var sd = (slots as Dictionary)[sn]
		if sd is Dictionary and bool((sd as Dictionary).get("supported", false)) and str((sd as Dictionary).get("hook", "")) == hook:
			return true
	return false


## Shell.launch 回调：返回 spec（由 shell_refined 写入 armour_k/blast_k/proj_kind）；
## {"block": true} 表示池全空不发射空弹；{} 表示不走弹药（原版）。
func on_shell_launch(_shell, by) -> Dictionary:
	if not is_active() or is_client():
		return {}
	if by == null or not is_instance_valid(by):
		return {}
	if not _kind_supported_hook(int(_pget(by, "kind", -1)), "shell"):
		return {}
	var vid: int = by.get_instance_id()
	var spec: Dictionary = {}
	if _pending_shell.has(vid):
		spec = _pending_shell[vid]
		_pending_shell.erase(vid)
	else:
		# BMP-3 100mm 主炮走 bmp3_guns._fire_main（不经过 vehicle_refined._fire）：在此扣池并覆盖 _main_t
		spec = fire_shell(by)
		if str(spec.get("state", "")) == "empty":
			_diag["blocked"] = int(_diag["blocked"]) + 1
			return {"block": true}
		if str(spec.get("state", "")) != "ok":
			return {}
		var rt: float = reload_for(by, spec, _cr_mult_of(by))
		_apply_main_reload_snapshot(by, rt)
		if rt >= 0.0:
			_log("BMP-3 main gun reload=%.2f (%s mode=%s)" % [rt, str(spec.get("id", "")), str(spec.get("reload_mode", ""))])
	var stt := str(spec.get("state", ""))
	if stt == "empty":
		_diag["blocked"] = int(_diag["blocked"]) + 1
		return {"block": true}
	if stt != "ok":
		return {}
	return spec


## Rocket.launch 回调：返回 spec（由 rocket_refined 写入 armour/proj_kind）；{"block": true} 不发射。
func on_rocket_launch(_rocket, by) -> Dictionary:
	if not is_active() or is_client():
		return {}
	if by == null or not is_instance_valid(by):
		return {}
	if not _kind_supported_hook(int(_pget(by, "kind", -1)), "rocket"):
		return {}
	var vid: int = by.get_instance_id()
	var spec: Dictionary = {}
	if _pending_tow.has(vid):
		spec = _pending_tow[vid]
		_pending_tow.erase(vid)
	else:
		spec = fire_tow(by)
		if str(spec.get("state", "")) == "empty":
			_diag["blocked"] = int(_diag["blocked"]) + 1
			return {"block": true}
		if str(spec.get("state", "")) != "ok":
			return {}
		var rt: float = reload_for(by, spec, _cr_mult_of(by))
		if rt >= 0.0:
			by.set("_tow_t", rt)
	var stt := str(spec.get("state", ""))
	if stt == "empty":
		_diag["blocked"] = int(_diag["blocked"]) + 1
		return {"block": true}
	if stt != "ok":
		return {}
	return spec


## 本地（单机/房主）选择指定槽位索引；空弹种不可选。返回是否改变/有效
func select_index_local(v, slot_name: String, idx: int) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return false
	var slots: Dictionary = st.get("slots", {})
	if not slots.has(slot_name):
		return false
	var sl: Dictionary = slots[slot_name]
	var ids: Array = sl["ids"]
	if idx < 0 or idx >= ids.size():
		return false
	if int(sl["counts"][idx]) <= 0:
		return false
	if int(sl["selected"]) != idx:
		sl["selected"] = idx
		sl["ver"] = int(sl.get("ver", 0)) + 1
	# v2.10.1：手动选弹标记——即使 ammo_auto_player=true，下一发也以本次手动选择为准（发射一次后清除）
	sl["manual_override"] = true
	return true


## 房主权威选弹（供 MSG_RP t=3 请求经校验后调用）
func host_select(v, slot_name: String, idx: int) -> bool:
	if is_client():
		return false
	if not is_active():
		return false
	return select_index_local(v, slot_name, idx)


## 玩家/UI 请求切弹：客户端只发请求给房主（等房主快照），单机/房主本地生效
func request_select(v, slot_name: String, idx: int) -> bool:
	if not is_active() or v == null or not is_instance_valid(v):
		return false
	if is_client():
		if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_ammo_request"):
			return bool(host_node.call("_mp_ammo_request", v, slot_name, idx))
		return false
	return select_index_local(v, slot_name, idx)


func select_ammo(v, slot_name: String, ammo_id: String) -> void:
	if v == null or not is_instance_valid(v):
		return
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return
	var slots: Dictionary = st.get("slots", {})
	if not slots.has(slot_name):
		return
	var i: int = (slots[slot_name]["ids"] as Array).find(ammo_id)
	if i >= 0:
		if is_client():
			request_select(v, slot_name, i)
		else:
			select_index_local(v, slot_name, i)


func cycle_selected(dir: int = 1) -> void:
	if not is_active():
		return
	for v in _selected_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		var st: Dictionary = ensure_state(v)
		if st.is_empty() or st.get("empty_def", false) or bool(st.get("empty_def", false)):
			continue
		if not bool(st.get("synced", true)):
			continue
		var slots: Dictionary = st.get("slots", {})
		for slot_name in SLOT_KEYS:
			if not slots.has(slot_name):
				continue
			var sl: Dictionary = slots[slot_name]
			var n: int = (sl["ids"] as Array).size()
			if n < 2:
				continue
			var idx: int = int(sl["selected"])
			for k in range(1, n + 1):
				var j: int = ((idx + dir * k) % n + n) % n
				if int(sl["counts"][j]) > 0:
					if j != idx:
						request_select(v, slot_name, j)
					break


func get_rows(v) -> Array:
	var out: Array = []
	if v == null or not is_instance_valid(v):
		return out
	var client := is_client()
	if client:
		var stc = _states.get(v.get_instance_id(), null)
		if not (stc is Dictionary) or not bool((stc as Dictionary).get("synced", false)):
			return out
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return out
	if client and not bool(st.get("synced", false)):
		return out
	var slots: Dictionary = st.get("slots", {})
	var cr_mult: float = 1.0 if client else _cr_mult_of(v)
	for slot_name in SLOT_KEYS:
		if not slots.has(slot_name):
			continue
		var sl: Dictionary = slots[slot_name]
		var rows: Array = []
		var re_arr = sl.get("reload_eff", null)
		for i in range((sl["ids"] as Array).size()):
			var aid: String = str(sl["ids"][i])
			var a = ammo_defs.get(aid, {})
			# v2.10.0（1A.2）：最终装填秒数——本机用与实际开火相同的 reload_time(spec, _vet_mul(v), _cr_mult_of(v))；
			# 联机客户端只取房主快照携带的权威值（不本地推断）。
			var reff := 0.0
			if client:
				if re_arr is Array and i < (re_arr as Array).size():
					reff = float((re_arr as Array)[i])
			else:
				reff = reload_for(v, _make_spec(sl, i, slot_name, "peek"), cr_mult)
			rows.append({"id": aid, "name": str(a.get("name_zh", aid)) if a is Dictionary else aid,
				"class": _class_of(aid), "count": int(sl["counts"][i]), "max": int(sl["maxes"][i]),
				"reload_s": float((sl.get("reload_s", []) as Array)[i]) if i < (sl.get("reload_s", []) as Array).size() else 0.0,
				"reload_eff": reff})
		out.append({"slot": slot_name, "hook": str(sl.get("hook", "")),
			"selected": int(sl.get("selected", 0)), "rows": rows})
	return out


# ------------------------------------------------------------------ net snapshots
func _main_reload_of(v) -> float:
	var bg = v.get("bmp_guns") if v != null and is_instance_valid(v) else null
	if bg != null and is_instance_valid(bg) and bg.get("_main_t") != null:
		return maxf(0.0, float(bg.get("_main_t")))
	var rt = v.get("_reload_t") if v != null and is_instance_valid(v) else 0.0
	return maxf(0.0, float(rt)) if rt != null else 0.0


func _tow_reload_of(v) -> float:
	var tt = v.get("_tow_t") if v != null and is_instance_valid(v) else 0.0
	return maxf(0.0, float(tt)) if tt != null else 0.0


## 房主：打包一辆车的弹药快照（供 KIND_AMMO / SUB_AMMO_FULL）。无支持槽位返回 {}。
func net_vehicle_snapshot(v) -> Dictionary:
	if not is_active() or is_client():
		return {}
	if v == null or not is_instance_valid(v):
		return {}
	var st: Dictionary = ensure_state(v)
	if st.is_empty() or st.get("empty_def", false):
		return {}
	var slots: Dictionary = st.get("slots", {})
	if slots.is_empty():
		return {}
	var out_slots: Array = []
	var sig_parts: Array = []
	var main_t: float = _main_reload_of(v)
	var tow_t: float = _tow_reload_of(v)
	for slot_name in SLOT_KEYS:
		if not slots.has(slot_name):
			continue
		var sl: Dictionary = slots[slot_name]
		var entries: Array = []
		var reffs: Array = []
		for i in range((sl["ids"] as Array).size()):
			entries.append([def_index_of(str(sl["ids"][i])), int(sl["counts"][i]), int(sl["maxes"][i])])
			# v2.10.0（1A.2）：房主权威最终装填值随快照下发（客户端 UI 只读此值，不本地推断）
			reffs.append(reload_for(v, _make_spec(sl, i, slot_name, "peek"), _cr_mult_of(v)))
		var rec := {"slot": int(SLOT_ID.get(slot_name, 0)), "selected": int(sl.get("selected", 0)),
			"entries": entries, "reload_eff": reffs,
			"reload_t": main_t if slot_name == "shell" else 0.0,
			"tow_t": tow_t if slot_name == "tow" else 0.0,
			"shots": int(sl.get("shots", 0)), "ver": int(sl.get("ver", 0)),
			"flags": (1 if bool(st.get("player", false)) else 0) | 2}
		out_slots.append(rec)
		sig_parts.append("%d:%d:%s:%d:%d:%d:%s" % [int(rec["slot"]), int(rec["selected"]), str(entries),
			int(rec["shots"]), int(rec["ver"]), int(rec["flags"]), str(reffs)])
	return {"slots": out_slots, "sig": "|".join(sig_parts)}


## 客户端：应用房主快照（只写显示/快照状态，不本地扣弹/不自动选弹）
func net_apply_vehicle(v, d: Dictionary, _full: bool = false) -> void:
	if v == null or not is_instance_valid(v) or d.is_empty():
		return
	if not is_active():
		return
	var st: Dictionary = ensure_state(v)
	if st.is_empty():
		return
	st["synced"] = true
	st["empty_def"] = false if not st.get("slots", {}).is_empty() else st.get("empty_def", false)
	var by_slot: Dictionary = {}
	for rec in d.get("slots", []):
		if rec is Dictionary:
			var sn := "shell" if int((rec as Dictionary).get("slot", 0)) == 0 else "tow"
			by_slot[sn] = rec
	for slot_name in (st.get("slots", {}) as Dictionary).keys():
		if not by_slot.has(slot_name):
			continue
		var sl: Dictionary = st["slots"][slot_name]
		var rec: Dictionary = by_slot[slot_name]
		var ids: Array = []
		var counts: Array = []
		var maxes: Array = []
		var reloads: Array = []
		var modes: Array = []
		var srcs: Array = []
		var reffs: Array = []
		var src_re = rec.get("reload_eff", null)
		for e in rec.get("entries", []):
			if not (e is Array) or (e as Array).size() < 3:
				continue
			var aid: String = def_id_at(int(e[0]))
			if aid == "":
				continue
			ids.append(aid)
			counts.append(int(e[1]))
			maxes.append(int(e[2]))
			var rmeta := _reload_meta(int(st.get("kind", -1)), slot_name, aid)
			reloads.append(float(rmeta[0]))
			modes.append(str(rmeta[1]))
			srcs.append(str(rmeta[2]))
			# v2.10.0（1A.2）：房主权威最终装填值（缺省 0 表示未提供，不本地推断）
			if src_re is Array and reffs.size() < (src_re as Array).size():
				reffs.append(float((src_re as Array)[reffs.size()]))
			else:
				reffs.append(0.0)
		if ids.is_empty():
			continue
		sl["ids"] = ids
		sl["counts"] = counts
		sl["maxes"] = maxes
		sl["reload_s"] = reloads
		sl["reload_mode"] = modes
		sl["reload_source"] = srcs
		sl["reload_eff"] = reffs
		sl["selected"] = clampi(int(rec.get("selected", 0)), 0, ids.size() - 1)
		sl["manual_override"] = false
		sl["shots"] = int(rec.get("shots", 0))
		sl["ver"] = int(rec.get("ver", 0))
		st["player"] = (int(rec.get("flags", 0)) & 1) != 0
		if slot_name == "shell":
			_apply_main_reload_snapshot(v, float(rec.get("reload_t", 0.0)))
		elif slot_name == "tow":
			v.set("_tow_t", maxf(0.0, float(rec.get("tow_t", 0.0))))
	_diag["client_apply"] = int(_diag["client_apply"]) + 1


func diag() -> Dictionary:
	return _diag.duplicate(true)


func reset_all() -> void:
	_states.clear()
	_pending_shell.clear()
	_pending_tow.clear()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.alt_pressed \
	and not event.ctrl_pressed and not event.shift_pressed and not event.meta_pressed \
	and event.keycode == KEY_V:
		cycle_selected(1)
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ selftest hook（--ammo-selftest）
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--ammo-selftest" in args:
		call_deferred("_run_selftest")


func _run_selftest() -> void:
	var scr = null
	if api != null and api.has_method("load_script"):
		scr = api.load_script("ammo/ammo_selftest.gd")
	if scr == null:
		print("[ammo] selftest script missing")
		if get_tree() != null:
			get_tree().quit(1)
		return
	var r = scr.new()
	var res: Dictionary = r.call("run", self)
	print("[ammo] selftest pass=%d fail=%d" % [int(res.get("pass", 0)), int(res.get("fail", 0))])
	for ln in res.get("failed", []):
		print("[ammo] selftest FAIL: " + str(ln))
	if api != null and api.has_method("log_info"):
		api.log_info("[ammo] selftest pass=%d fail=%d" % [int(res.get("pass", 0)), int(res.get("fail", 0))])
	if get_tree() != null:
		get_tree().quit(0 if int(res.get("fail", 0)) == 0 else 1)
