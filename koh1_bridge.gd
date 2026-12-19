extends RefCounted
## Realism+ v2.7.0 · koh1（断肢模组）检测与只读联动桥
## 约束：不修改 koh1 任何文件/属性/通道；只读其公开 API（root.meta["koh1"]，由 koh1 core 的 gore.gd 注册）。
## 已核对 koh1 v5.2.3 与 v5.3.4：API_VER=1、VERSION_STR=5.3.4、NET_SNAPSHOT_VERSION=5.2.0，
## get_incapacitation/get_triage/get_medical_status/is_net_full 等接口与 v5.2.3 相同；v5.3.4 新增 0.1.250 native profile（v250，18 parts）。
## 三态：
##   ST_ABSENT      无 koh1 或 koh1 未启用（enabled=false）→ Realism+ 全功能
##   ST_COMPAT      koh1 启用且 API 可用（API_VER == 1 且版本 >= 5.2.3；更高版本同 API 也按兼容处理并记录）
##   ST_UNSUPPORTED koh1 启用但 API 缺失/版本不识别 → Realism+ 保守关闭重叠物理层（不写共享属性），保留不重叠功能
## 纯逻辑 + 只读查询，可被无头单测直接驱动（obj_override / forced_state / force_absent 仅测试用）。

const ST_ABSENT := 0
const ST_COMPAT := 1
const ST_UNSUPPORTED := 2

const MIN_API := 1
const MIN_VERSION := "5.2.3"
const POLL_S := 0.25
const CORE_NODE_NAME := "Mod_koh1_core"

# 伤情→压力（每秒；叠加到现有压力来源，沿用 0.25s 压力节流与老兵/领导/硬核倍率）
const STRESS_TIER := [0.0, 0.5, 1.0, 1.5]   # evac_tier 0/1/2/3
const STRESS_LIMB_ADD := 0.5                # arms_lost + legs_lost > 0，上限 = evac_tier 档 + 0.5
const STRESS_TRIAGE_SURGERY := 0.5
const STRESS_TRIAGE_REHAB := 0.2
const EVAC_STOP_STATES := ["admitted", "evac", "native_pickup"]
const EVAC_FLOW_STATES := ["admitted", "evac", "native_pickup", "stretcher_wait", "claimed", "busy"]

var host_node = null
var api = null

var state := ST_ABSENT
var present := false
var enabled := true
var api_ver := 0
var version := ""
var net_full := false
var net_full_version := ""
var profile := "none"
var obj = null

var transitions := 0
var last_reason := ""

# 仅无头单测注入用；正式运行保持 null / -1 / false
var obj_override = null
var forced_state := -1
var force_absent := false

var _poll_t := 0.0
var _sig := ""
var _seen_states := []
var _ui_sig := ""


func setup(p_host, p_api) -> void:
	host_node = p_host
	api = p_api
	_seen_states = []


func _log_info(msg: String) -> void:
	if api != null and api.has_method("log_info"):
		api.log_info("[koh1] " + msg)
	else:
		print("[realism][koh1] " + msg)


func _log_warn(msg: String) -> void:
	if api != null and api.has_method("log_warn"):
		api.log_warn("[koh1] " + msg)
	else:
		print("[realism][koh1][WARN] " + msg)


func _tree_root():
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("get_tree"):
		var t = host_node.call("get_tree")
		if t != null:
			return t.root
	return null


func _is_koh1_obj(o) -> bool:
	if o == null or not (o is Object) or not is_instance_valid(o):
		return false
	return (o as Object).has_method("api_version") and (o as Object).has_method("version_string")


## 查找 koh1 core：优先 root.meta["koh1"]，其次 /root/Mod_koh1_core（koh1 main.gd 挂载名）
func _find_koh1():
	if obj_override != null:
		return obj_override if _is_koh1_obj(obj_override) else null
	if force_absent:
		return null
	var root = _tree_root()
	if root == null:
		return null
	if root.has_meta(&"koh1"):
		var o = root.get_meta(&"koh1", null)
		if _is_koh1_obj(o):
			return o
	var n = root.get_node_or_null(NodePath(CORE_NODE_NAME))
	if _is_koh1_obj(n):
		return n
	return null


static func parse_version(v: String) -> Array:
	var out: Array = []
	for p in v.split("."):
		var digits := ""
		for ch in p:
			if ch >= "0" and ch <= "9":
				digits += ch
			else:
				break
		out.append(int(digits) if digits != "" else 0)
	while out.size() < 3:
		out.append(0)
	return out


static func version_ge(a: String, b: String) -> bool:
	var pa := parse_version(a)
	var pb := parse_version(b)
	for i in 3:
		if int(pa[i]) != int(pb[i]):
			return int(pa[i]) > int(pb[i])
	return true


func _read_bool_prop(o, key: String, dflt: bool) -> bool:
	var v = o.get(key)
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	return dflt


func _read_meta_bool(key: String) -> bool:
	var root = _tree_root()
	if root != null and root.has_meta(StringName(key)):
		return bool(root.get_meta(StringName(key), false))
	return false


func _read_meta_str(key: String) -> String:
	var root = _tree_root()
	if root != null and root.has_meta(StringName(key)):
		return str(root.get_meta(StringName(key), ""))
	return ""


## 轮询检测（≤0.5 秒延迟）；状态变化时触发 host 钩子并返回 true
func refresh() -> bool:
	_poll_t = POLL_S
	var o = _find_koh1()
	var new_state := ST_ABSENT
	var new_present := false
	var new_enabled := true
	var new_api := 0
	var new_ver := ""
	var new_profile := "none"
	if o != null:
		new_present = true
		new_enabled = _read_bool_prop(o, "enabled", true)
		var av = o.call("api_version")
		if av is int or av is float:
			new_api = int(av)
		var vv = o.call("version_string")
		new_ver = str(vv) if vv != null else ""
		if o.has_method("get_overlay_profile"):
			var pv = o.call("get_overlay_profile")
			if pv != null:
				new_profile = str(pv)
		if new_enabled:
			if new_api == MIN_API and new_ver != "" and version_ge(new_ver, MIN_VERSION):
				new_state = ST_COMPAT
			else:
				new_state = ST_UNSUPPORTED
	var nf := false
	var nfv := ""
	if new_state != ST_ABSENT:
		if o != null and o.has_method("is_net_full"):
			var r = o.call("is_net_full")
			nf = bool(r) if r != null else false
		else:
			nf = _read_meta_bool("koh1_net_full")
		nfv = _read_meta_str("koh1_net_full_version")
	if forced_state >= 0:
		new_state = forced_state
	obj = o
	present = new_present
	enabled = new_enabled
	api_ver = new_api
	version = new_ver
	profile = new_profile
	net_full = nf
	net_full_version = nfv
	var prev := state
	var sig := "%d|%s|%s|%s|%d|%s" % [new_state, str(new_present), str(new_enabled), new_ver, new_api, new_profile]
	if sig == _sig and prev == new_state:
		return false
	_sig = sig
	state = new_state
	transitions += 1
	_seen_states.append(new_state)
	match state:
		ST_ABSENT:
			last_reason = "koh1 未启用或未加载：Realism+ 全功能"
			_log_info("状态=ABSENT（%s）" % last_reason)
		ST_COMPAT:
			last_reason = "koh1 v%s API %d 兼容：物理层让位，只读联动" % [version, api_ver]
			_log_info("状态=COMPAT（%s，overlay=%s，net_full=%s）" % [last_reason, profile, str(net_full)])
		ST_UNSUPPORTED:
			last_reason = "koh1 已启用但 API/版本不可识别（v%s API %d）：保守关闭 Realism+ 重叠物理层" % [version, api_ver]
			_log_warn("状态=UNSUPPORTED（%s）" % last_reason)
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_koh_on_state_changed"):
		host_node.call("_koh_on_state_changed", prev, state)
	return true


func tick(delta: float) -> void:
	_poll_t -= delta
	if _poll_t <= 0.0:
		refresh()


# ---------------------------------------------------------------------------
# 状态查询
# ---------------------------------------------------------------------------

func state_name() -> String:
	match state:
		ST_COMPAT:
			return "KOH1_COMPAT"
		ST_UNSUPPORTED:
			return "KOH1_UNSUPPORTED"
	return "KOH1_ABSENT"


## koh1 启用且在运行（present 且 enabled，无论 API 是否识别）
func active() -> bool:
	return state != ST_ABSENT


## Realism+ 重叠物理层是否让位（COMPAT 或 UNSUPPORTED 都让位）
func overlap_off() -> bool:
	return state != ST_ABSENT


func compat() -> bool:
	return state == ST_COMPAT


## 是否允许读取 koh1 伤情做压力联动：仅 COMPAT；联机客户端不计算压力（只显示房主同步值）
func injury_link_enabled() -> bool:
	if state != ST_COMPAT:
		return false
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_is_client"):
		if bool(host_node.call("_mp_is_client")):
			return false
	return true


## 握手字段（写入 Realism+ 设置快照；房主权威）
func handshake_info() -> Dictionary:
	var act := active()
	return {"koh1_present": present,
		"koh1_active": act,
		"koh1_version": version if act else "",
		"koh1_api": api_ver if act else 0,
		"koh1_net_full": net_full if act else false}


# ---------------------------------------------------------------------------
# 只读 API 访问（方法不存在/返回异常时安全降级为空）
# ---------------------------------------------------------------------------

func _call(method: String, args: Array = []):
	if obj == null or not is_instance_valid(obj) or not obj.has_method(method):
		return null
	return obj.callv(method, args)


func get_incap(id: int) -> Dictionary:
	if state != ST_COMPAT:
		return {}
	var r = _call("get_incapacitation", [id])
	return r if r is Dictionary else {}


func get_triage(id: int) -> Dictionary:
	if state != ST_COMPAT:
		return {}
	var r = _call("get_triage", [id])
	return r if r is Dictionary else {}


func get_med_status(id: int) -> Dictionary:
	if state != ST_COMPAT:
		return {}
	var r = _call("get_medical_status", [id])
	return r if r is Dictionary else {}


func get_evac_tier(id: int) -> int:
	if state != ST_COMPAT:
		return 0
	var r = _call("get_evac_tier", [id])
	if r is int or r is float:
		return clampi(int(r), 0, 3)
	return clampi(int(get_incap(id).get("evac_tier", 0)), 0, 3)


func is_net_full() -> bool:
	return net_full


## 伤情是否处于“正在医疗/后送/已收治”→ 伤情持续压力停止
func in_med_flow(s, id: int) -> bool:
	if state != ST_COMPAT:
		return false
	if s != null and is_instance_valid(s):
		for k in ["being_healed", "being_dragged", "being_carried"]:
			if bool(s.get(k)):
				return true
	var cap: Dictionary = get_incap(id)
	if cap.is_empty():
		return false
	var es := str(cap.get("evac_state", ""))
	if EVAC_FLOW_STATES.has(es):
		return true
	var ms: Dictionary = get_med_status(id)
	var ls = ms.get("lines", [])
	if ls is Array:
		for l in ls:
			var t := str(l)
			if t.contains("治疗") or t.contains("后送") or t.contains("入院") or t.contains("前往") or t.contains("担架"):
				return true
	return false


## koh1 是否已接管该单位（失能/倒地/医疗后送）——Realism+ 不再用投降/装死抢控制
func taken_over(s, id: int) -> bool:
	if state != ST_COMPAT:
		return false
	if in_med_flow(s, id):
		return true
	var cap: Dictionary = get_incap(id)
	if cap.is_empty():
		return false
	return bool(cap.get("downed", false)) or bool(cap.get("incapacitated", false)) or bool(cap.get("incap", false))


## 伤情→压力（每秒，0 = 不加）。规则见 KOH1-兼容与联动-说明-v2.6.0.md
func injury_stress_rate(s, id: int) -> float:
	if not injury_link_enabled():
		return 0.0
	if s == null or not is_instance_valid(s):
		return 0.0
	if in_med_flow(s, id):
		return 0.0
	var cap: Dictionary = get_incap(id)
	if cap.is_empty():
		return 0.0
	var tier := clampi(int(cap.get("evac_tier", 0)), 0, 3)
	var base: float = float(STRESS_TIER[tier])
	var rate := base
	var limbs := int(cap.get("arms_lost", 0)) + int(cap.get("legs_lost", 0))
	if limbs > 0:
		# 额外 +0.5/s，上限不超过 evac_tier 那档 +0.5
		rate = clampf(base + STRESS_LIMB_ADD, 0.0, base + STRESS_LIMB_ADD)
	var tri := str(get_triage(id).get("need", ""))
	if tri == "surgery":
		rate += STRESS_TRIAGE_SURGERY
	elif tri == "rehab":
		rate += STRESS_TRIAGE_REHAB
	return maxf(0.0, rate)


## UI 用一行摘要（无 koh1 时返回空串；由 infantry_ui.gd 决定是否显示）
func status_line(s) -> String:
	if state == ST_ABSENT:
		return ""
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_is_client") and bool(host_node.call("_mp_is_client")):
		if not net_full:
			return "KOH1：未同步（以房主为准）"
	if state == ST_UNSUPPORTED:
		return "KOH1：已启用但接口不可识别（Realism+ 已让位物理层）"
	if s == null or not is_instance_valid(s):
		return "KOH1：无数据"
	var id: int = s.get_instance_id()
	var cap: Dictionary = get_incap(id)
	var tri: Dictionary = get_triage(id)
	var ms: Dictionary = get_med_status(id)
	var parts: Array = []
	if not cap.is_empty():
		var tier := clampi(int(cap.get("evac_tier", 0)), 0, 3)
		if tier > 0:
			parts.append("后送 T%d" % tier)
		if bool(cap.get("requires_stretcher", false)):
			parts.append("需担架")
		if bool(cap.get("downed", false)):
			parts.append("倒地")
		elif bool(cap.get("incapacitated", false)) or bool(cap.get("incap", false)):
			parts.append("失能")
		var al := int(cap.get("arms_lost", 0))
		var ll := int(cap.get("legs_lost", 0))
		if al + ll > 0:
			parts.append("断肢 %d" % (al + ll))
		var es := str(cap.get("evac_state", ""))
		if es != "" and es != "none":
			parts.append("后送:" + es)
	if not tri.is_empty():
		var need := str(tri.get("need", ""))
		if need != "":
			parts.append("分诊:" + need)
	var ls = ms.get("lines", [])
	if ls is Array:
		for l in ls:
			var t := str(l)
			if t != "":
				parts.append(t)
	if parts.is_empty():
		return "KOH1：无伤情记录"
	return "KOH1：" + " ｜ ".join(parts)


# ---------------------------------------------------------------------------
# v2.9.0：多行只读状态块（供 infantry_ui.gd 显示；只读 koh1 公开 API）
# 返回 [{text}]；状态：ABSENT→[]；客户端未同步/UNSUPPORTED→提示行；COMPAT→
#   断肢伤势（get_medical_status.lines 全部行，最多 3 行原样）
#   行动/失能（downed / incapacitated|incap / mobile / requires_stretcher / arms_lost / legs_lost）
#   后送（evac_tier 0 自救 / 1 战地急救 / 2 担架→帐篷 / 3 危重后送 + evac_state + blocked）
#   分诊（get_triage().need：basic→战地急救/基础、surgery→外科/医院、rehab→康复/义肢，新值原样；policy/tier）
# ---------------------------------------------------------------------------

const EVAC_TIER_ZH := ["自救", "战地急救", "担架→帐篷", "危重后送"]
const TRIAGE_NEED_ZH := {"basic": "战地急救/基础", "surgery": "外科/医院", "rehab": "康复/义肢"}


func triage_need_text(need: String) -> String:
	var k := need.strip_edges()
	if k == "":
		return "无"
	if TRIAGE_NEED_ZH.has(k):
		return str(TRIAGE_NEED_ZH[k])
	# 未知新值按原值显示（不丢弃）
	return k


func evac_tier_text(tier: int) -> String:
	return str(EVAC_TIER_ZH[clampi(tier, 0, 3)])


func _is_client_now() -> bool:
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_is_client"):
		return bool(host_node.call("_mp_is_client"))
	return false


func _ui_log_rows(rows: Array) -> Array:
	# 仅当 UI 行集合变化时输出 [realism][koh1] UI ...（避免 10Hz 刷屏）
	var s := ""
	for r in rows:
		if r is Dictionary:
			s += str((r as Dictionary).get("text", "")) + "|"
	if s != _ui_sig:
		_ui_sig = s
		var line := "[realism][koh1] UI rows=%d %s" % [rows.size(), s]
		if api != null and api.has_method("log_info"):
			api.log_info(line)
		else:
			print(line)
	return rows


func status_block(s) -> Array:
	var rows: Array = []
	if state == ST_ABSENT:
		return _ui_log_rows(rows)
	if _is_client_now() and not net_full:
		rows.append({"text": "KOH1：未同步（以房主为准）"})
		return _ui_log_rows(rows)
	if state == ST_UNSUPPORTED:
		rows.append({"text": "KOH1：已启用但接口不可识别（Realism+ 已让位物理层）"})
		return _ui_log_rows(rows)
	if s == null or not is_instance_valid(s):
		rows.append({"text": "KOH1：无数据"})
		return _ui_log_rows(rows)
	var id: int = s.get_instance_id()
	var cap: Dictionary = get_incap(id)
	var tri: Dictionary = get_triage(id)
	var ms: Dictionary = get_med_status(id)
	var tier: int = get_evac_tier(id)
	# 1) 断肢伤势：get_medical_status(id).lines 全部行原样（最多 3 行；疾病/感染等行同样原样显示）
	var ls = ms.get("lines", [])
	if ls is Array:
		var n := 0
		for l in ls:
			if n >= 3:
				break
			var t := str(l)
			if t == "":
				continue
			if n == 0:
				rows.append({"text": "断肢：" + t})
			else:
				rows.append({"text": "　" + t})
			n += 1
	# 2) 行动/失能
	if not cap.is_empty():
		var act: Array = []
		if cap.has("alive") and not bool(cap.get("alive", true)):
			act.append("阵亡")
		if bool(cap.get("downed", false)):
			act.append("倒地")
		if bool(cap.get("incapacitated", false)) or bool(cap.get("incap", false)):
			act.append("失能")
		if cap.has("mobile") and not bool(cap.get("mobile", true)):
			act.append("无法移动")
		if bool(cap.get("requires_stretcher", false)):
			act.append("需担架")
		var al := int(cap.get("arms_lost", 0))
		var ll := int(cap.get("legs_lost", 0))
		if al > 0:
			act.append("断臂%d" % al)
		if ll > 0:
			act.append("断腿%d" % ll)
		if act.is_empty() and cap.has("mobile") and bool(cap.get("mobile", true)):
			act.append("可行动")
		rows.append({"text": "行动：" + (" ｜ ".join(act) if not act.is_empty() else "无异常")})
	# 3) 后送
	if not cap.is_empty() or not tri.is_empty() or tier > 0:
		var ev := "后送：" + evac_tier_text(tier)
		var es := str(cap.get("evac_state", ""))
		if es != "" and es != "none":
			ev += " ｜ " + es
		if bool(cap.get("blocked", false)):
			ev += " ｜ 受阻"
		rows.append({"text": ev})
	# 4) 分诊
	if not tri.is_empty():
		var need_raw := str(tri.get("need", ""))
		var tr := "分诊：" + triage_need_text(need_raw)
		var extras: Array = []
		if tri.has("policy") and str(tri.get("policy", "")) != "":
			extras.append("policy=" + str(tri.get("policy", "")))
		if tri.has("tier") and str(tri.get("tier", "")) != "":
			extras.append("tier=" + str(tri.get("tier", "")))
		if not extras.is_empty():
			tr += "（" + " ".join(extras) + "）"
		rows.append({"text": tr})
	if rows.is_empty():
		rows.append({"text": "KOH1：无伤情记录"})
	return _ui_log_rows(rows)
