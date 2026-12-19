extends RefCounted
## Realism+ v2.9.0 联机适配 · 会话管理器（协议 4：弹药分弹种 KIND_AMMO/SUB_AMMO_FULL + 切弹请求 MSG_RP t=3）
## 职责：
##  1) 识别联机角色（房主 / 客户端）并挂接 NetPart 与自定义控制消息（Net.Msg 29）；
##  2) 版本 + 协议握手：房主下发 HELLO（含设置快照），客户端校验后回 ACK/NACK；
##     房主超时未收到 ACK（未装 Realism+）或版本/协议不一致 → 拒绝该客户端；拒绝接口不可用时回退关闭联机 Realism+；
##     v2.5.1：超时从 LIVE 起不再立刻只给 4 秒——HELLO 是在客户端 LIVE 后的 STATE/catch-up 阶段下发，
##     因此要等 catch-up 完成（clients[id].catchup_t 被清除）后再给 HELLO_GRACE_S 秒；
##     catch-up 进行中只受 CATCHUP_HARD_CAP_S 绝对上限约束；读不到 catch-up 状态时按 LIVE_HARD_TIMEOUT_S 保守等待；
##     任何时刻已收到 ACK 的客户端都不会被后续计时误拒。
##  3) 房主收集 Realism+ 状态交给 NetPart 发送；客户端收到后写回 main.gd 的显示/状态镜像；
##  4) 设置变更由房主广播（客户端 F8 只读）；
##  5) v2.9.0：房主权威弹药池/选弹/装填快照（KIND_AMMO 255 + SUB_AMMO_FULL）；客户端切弹只发请求
##     （MSG_RP t=3，u32 net_id + u16 slot + u16 ammo_index），房主校验队伍归属与拥有/可指挥后 host_select。
## 纯逻辑判定放在 rp_protocol.gd，可被无头单测直接调用。

const KIND_SETTINGS := 251
const KIND_VEH := 252
const KIND_CREW := 253
const KIND_INF := 254
const KIND_AMMO := 255
const EV_RP := 252
const SUB_HELLO := 1
const SUB_SETTINGS := 2
const SUB_DISABLE := 3
const SUB_AMMO_FULL := 7
const MSG_RP := 29

const PROTO := 4
const MOD_VERSION := "2.10.0"
const HELLO_GRACE_S := 6.0
const LIVE_HARD_TIMEOUT_S := 30.0
const CATCHUP_HARD_CAP_S := 120.0
const SETTINGS_CHECK_S := 0.25
const STAGE_LIVE := 4

var host_node = null
var api = null
var proto = null
var codec = null
var part = null
var ng = null
var _att_t := 0.0
var _now := 0.0
# 仅无头单测注入用：替代 Net.session（需提供 clients 字典与可选 _reject 方法）；正式运行保持 null
var _session_override = null
# 仅无头单测注入用：替代 NetGame.obj(net_id) 查询（net_id -> 对象）；正式运行保持空
var _obj_override: Dictionary = {}

# 0 未启用 / 1 客户端等待握手 / 2 客户端已启用 / 3 客户端已停用（不匹配或房主关闭）
var _state := 0
var role_override := -1

var _host_rp_on := true
var _settings_seq := 0
var _settings_hash := -1
var _settings_check_t := 0.0
var _settings_init := false
var _host_clients := {}

# 测试/诊断
var stats := {"hello_tx": 0, "ack_tx": 0, "ack_rx": 0, "reject": 0, "disable_tx": 0,
	"veh_rx": 0, "crew_rx": 0, "inf_rx": 0, "ammo_rx": 0, "ammo_req": 0, "ammo_accept": 0,
	"ammo_reject": 0, "settings_tx": 0, "settings_rx": 0}


func setup(p_host, p_api) -> void:
	host_node = p_host
	api = p_api
	proto = api.load_script("net/rp_protocol.gd")
	codec = api.load_script("net/rp_codec.gd")
	if proto == null or codec == null:
		_log_warn("net/rp_protocol.gd 或 net/rp_codec.gd 加载失败，联机适配停用")
		return


func _log_info(msg: String) -> void:
	if api != null and api.has_method("log_info"):
		api.log_info("[mp] " + msg)
	else:
		print("[realism][mp] " + msg)


func _log_warn(msg: String) -> void:
	if api != null and api.has_method("log_warn"):
		api.log_warn("[mp] " + msg)
	else:
		print("[realism][mp][WARN] " + msg)


func role() -> int:
	if role_override >= 0:
		return role_override
	if Net.is_host():
		return 1
	if Net.is_client():
		return 2
	return 0


func _game():
	if api == null:
		return null
	return api.get_game()


func _net_game():
	var g = _game()
	if g == null or not is_instance_valid(g):
		return null
	var n = g.get("net_game")
	if n == null or not is_instance_valid(n):
		return null
	return n


func ensure_attached() -> void:
	if proto == null or codec == null:
		return
	if role() == 0:
		return
	var n = _net_game()
	if n == null:
		return
	if part == null or ng != n:
		var pscr = api.load_script("net/rp_net_part.gd")
		if pscr == null:
			_log_warn("net/rp_net_part.gd 加载失败，联机适配停用")
			return
		ng = n
		part = pscr.new()
		part.setup(n)
		part.mgr = self
		part.codec = codec
		if not (n.parts as Array).has(part):
			n.parts.append(part)
		var km = n.get("_kind_part")
		if km is Dictionary:
			for k in part.kinds():
				(km as Dictionary)[int(k)] = part
		_log_info("NetPart 已挂接（kind 251-255, event 252）")
	var s = Net.session
	if s != null:
		var h = s.handlers.get(MSG_RP, Callable())
		if not h.is_valid():
			s.handlers[MSG_RP] = Callable(self, "_on_msg")


func tick(delta: float) -> void:
	_now += delta
	_att_t -= delta
	if _att_t <= 0.0:
		_att_t = 0.25
		ensure_attached()
	var r := role()
	if r == 1:
		_host_tick(delta)
	elif r == 2:
		if _state == 0:
			_state = 1
		_client_tick(delta)
	else:
		if _state != 0:
			_state = 0
			if host_node != null and host_node.has_method("_mp_clear_mirror"):
				host_node.call("_mp_clear_mirror")


func on_match_started() -> void:
	_host_clients.clear()
	_host_rp_on = true
	_settings_seq = 0
	_settings_hash = -1
	_settings_init = false
	_settings_check_t = 0.0
	var r := role()
	_state = 1 if r == 2 else 0
	_log_info("match started, role=%d" % r)


func on_match_ended() -> void:
	_host_clients.clear()
	_host_rp_on = true
	_settings_seq = 0
	_settings_hash = -1
	_settings_init = false
	_state = 0


# ---------------------------------------------------------------------------
# 门控查询（main.gd / crew_subsystem.gd 调用）
# ---------------------------------------------------------------------------

func gate_info() -> Dictionary:
	var r := role()
	var active := host_node != null and is_instance_valid(host_node) and bool(host_node.get("_active"))
	return {"role": r,
		"host_on": r == 1 and _host_rp_on and active,
		"client_on": r == 2 and _state == 2,
		"client_pending": r == 2 and _state != 2,
		"client_state": _state,
		"host_rp_on": _host_rp_on}


func mp_host_active() -> bool:
	if role() != 1 or not _host_rp_on:
		return false
	if host_node == null or not is_instance_valid(host_node) or not bool(host_node.get("_active")):
		return false
	if host_node.has_method("_rp_enabled"):
		return bool(host_node.call("_rp_enabled"))
	return true


# ---------------------------------------------------------------------------
# 房主：设置快照 / 心跳 / 客户端握手跟踪
# ---------------------------------------------------------------------------

func _settings_dict() -> Dictionary:
	if host_node == null or not host_node.has_method("realism_mp_settings_dict"):
		return {}
	return host_node.call("realism_mp_settings_dict")


func mp_settings_dict() -> Dictionary:
	if role() != 1 or proto == null:
		return {}
	var d := _settings_dict()
	if d.is_empty():
		return {}
	var h: int = int(proto.call("settings_hash", d))
	return {"proto": PROTO, "version": MOD_VERSION, "seq": _settings_seq,
		"rp_on": mp_host_active(), "hash": h, "json": JSON.stringify(d)}


func _host_tick(delta: float) -> void:
	if host_node == null or not bool(host_node.get("_active")):
		return
	# 设置变更检测与广播
	_settings_check_t -= delta
	if _settings_check_t <= 0.0:
		_settings_check_t = SETTINGS_CHECK_S
		var d := _settings_dict()
		if not d.is_empty():
			var h: int = int(proto.call("settings_hash", d))
			if not _settings_init:
				_settings_init = true
				_settings_hash = h
			elif h != _settings_hash:
				_settings_hash = h
				_settings_seq += 1
				stats["settings_tx"] = int(stats.get("settings_tx", 0)) + 1
				if ng != null and ng.has_method("rec") and bool(ng.is_live()):
					ng.rec([EV_RP, SUB_SETTINGS, mp_settings_dict()])
				_log_info("设置已变更，广播给客户端（seq=%d）" % _settings_seq)
	# 客户端握手跟踪（v2.5.1：catch-up 感知，不再 LIVE 即 4 秒）
	var s = _session()
	var cl: Dictionary = {}
	if s != null and s.get("clients") is Dictionary:
		cl = s.get("clients")
	if s != null:
		for id in cl.keys():
			var c = cl[id]
			if not (c is Dictionary):
				continue
			if int(c.get("stage", 0)) != STAGE_LIVE:
				continue
			var in_cu := _client_in_catchup(c)
			if not _host_clients.has(id):
				_host_clients[id] = {"ack": false, "rejected": false, "hash_ok": true,
					"live_t": _now, "catchup_seen": in_cu, "caught": false, "caught_t": -1.0,
					"deadline": _now + LIVE_HARD_TIMEOUT_S}
				_log_info("客户端 %s 已 LIVE（catch-up %s），等待 Realism+ 握手" % [
					str(c.get("name", "?")), "进行中" if in_cu else "状态不可见"])
			else:
				var e1: Dictionary = _host_clients[id]
				if not bool(e1.get("ack", false)) and not bool(e1.get("rejected", false)):
					if in_cu:
						e1["catchup_seen"] = true
						e1["caught"] = false
					elif bool(e1.get("catchup_seen", false)) and not bool(e1.get("caught", false)):
						e1["caught"] = true
						e1["caught_t"] = _now
	for id in _host_clients.keys():
		if s != null and not cl.has(id):
			_host_clients.erase(id)
			continue
		var e: Dictionary = _host_clients[id]
		if bool(e.get("ack", false)) or bool(e.get("rejected", false)):
			continue
		var dl := _handshake_deadline(e)
		e["deadline"] = dl
		if _now > dl:
			_reject_client(id, "未检测到 Realism+ v%s（协议 %d）。联机需要所有玩家安装相同版本的 Realism+。" % [MOD_VERSION, PROTO])


func _session():
	if _session_override != null:
		return _session_override
	return Net.session


## 客户端是否仍在 catch-up：游戏在 Net._on_ready（LIVE）时写入 clients[id].catchup_t，
## 在 _on_caught_up（收到 CAUGHT_UP）时 erase。读不到该键按“状态不可见”处理。
func _client_in_catchup(c) -> bool:
	var ct = c.get("catchup_t", -1)
	if ct == null:
		return false
	return int(ct) >= 0


## 握手截止时刻（_now 秒）：
##  - catch-up 已观察到且已完成 → 完成时刻 + HELLO_GRACE_S（不超过 LIVE 起 LIVE_HARD_TIMEOUT_S）
##  - catch-up 进行中 → LIVE 起 CATCHUP_HARD_CAP_S（慢机保护；未装 Realism+ 的客户端最终仍会被拒）
##  - 读不到 catch-up 状态 → LIVE 起 LIVE_HARD_TIMEOUT_S（保守等待，绝不退回 4 秒）
func _handshake_deadline(e: Dictionary) -> float:
	var live_t := float(e.get("live_t", 0.0))
	if bool(e.get("catchup_seen", false)):
		if bool(e.get("caught", false)):
			var ct := float(e.get("caught_t", live_t))
			return min(live_t + LIVE_HARD_TIMEOUT_S, ct + HELLO_GRACE_S)
		return live_t + CATCHUP_HARD_CAP_S
	return live_t + LIVE_HARD_TIMEOUT_S


func _reject_client(id, reason: String) -> void:
	var e = _host_clients.get(id, null)
	if e is Dictionary:
		if bool(e.get("rejected", false)):
			return
		e["rejected"] = true
		e["ack"] = true
	stats["reject"] = int(stats.get("reject", 0)) + 1
	var s = _session()
	if s != null and s.has_method("_reject"):
		_log_warn("拒绝客户端 %s：%s" % [str(id), reason])
		s._reject(id, reason)
		return
	# 拒绝接口不可用：至少让 Realism+ 在联机中整体回退关闭
	_log_warn("拒绝接口不可用（%s），Realism+ 联机整体回退关闭" % reason)
	_fallback_disable(reason)


func _fallback_disable(reason: String) -> void:
	if not _host_rp_on:
		return
	_host_rp_on = false
	_host_clients.clear()
	stats["disable_tx"] = int(stats.get("disable_tx", 0)) + 1
	if ng != null and ng.has_method("rec") and bool(ng.is_live()):
		ng.rec([EV_RP, SUB_DISABLE, reason])
	if host_node != null and host_node.has_method("_mp_force_gate"):
		host_node.call("_mp_force_gate")


func _on_msg(from: int, b: StreamPeerBuffer) -> void:
	if role() != 1:
		return
	if b.get_available_bytes() < 1:
		return
	var t := b.get_u8()
	if t == 1:
		if b.get_available_bytes() < 7:
			return
		var cp := b.get_u16()
		var cv := b.get_utf8_string()
		if b.get_available_bytes() < 5:
			return
		var ch := b.get_u32()
		var sm := b.get_u8()
		# v2.6.0：ACK 附带客户端 koh1 握手字段（协议 2 起必带；读不到按未启用处理）
		var kh: Dictionary = {}
		if b.get_available_bytes() >= 2:
			var kp := b.get_u8() != 0
			var ka := b.get_u8() != 0
			var kv := b.get_utf8_string()
			var kap := 0
			var knf := false
			if b.get_available_bytes() >= 1:
				kap = b.get_u8()
			if b.get_available_bytes() >= 1:
				knf = b.get_u8() != 0
			kh = {"koh1_present": kp, "koh1_active": ka, "koh1_version": kv, "koh1_api": kap, "koh1_net_full": knf}
		var chk: Dictionary = proto.call("host_check_ack", PROTO, MOD_VERSION, cp, cv)
		if not bool(chk.get("ok", false)):
			_reject_client(from, str(chk.get("reason", "版本不一致")))
			return
		if not kh.is_empty():
			var kc: Dictionary = proto.call("koh1_compat", _local_koh_info(), kh)
			if not bool(kc.get("ok", false)):
				_reject_client(from, str(kc.get("reason", "koh1 不一致")))
				return
		stats["ack_rx"] = int(stats.get("ack_rx", 0)) + 1
		if not _host_clients.has(from):
			# 客户端在房主首次 tick 看到 LIVE 之前就回了 ACK：直接记为已通过，后续计时不再拒绝
			_host_clients[from] = {"ack": true, "rejected": false, "hash_ok": true,
				"live_t": _now, "catchup_seen": false, "caught": true, "caught_t": _now,
				"deadline": _now + LIVE_HARD_TIMEOUT_S}
		var e: Dictionary = _host_clients[from]
		if bool(e.get("rejected", false)):
			return
		e["ack"] = true
		e["caught"] = true
		if not e.has("caught_t"):
			e["caught_t"] = _now
		e["hash_ok"] = sm != 0
		e["peer_hash"] = ch
		if sm == 0:
			_log_info("客户端 %d 的本地设置与房主不同，已按房主设置同步" % from)
		else:
			_log_info("客户端 %d 握手通过（v%s 协议 %d）" % [from, cv, cp])
	elif t == 2:
		var why := b.get_utf8_string()
		_reject_client(from, "客户端拒绝 Realism+ 握手：%s" % why)
	elif t == 3:
		# v2.9.0：客户端切弹请求（u32 net_id, u16 slot, u16 ammo_index）；仅房主处理，房主权威校验并结算
		_handle_ammo_request(from, b)


## 客户端所在队伍（房主视角）：优先 Net.session 的 peer→team 映射（team_of Callable 或 clients[id].team）；
## 读不到时按 host_versus 默认映射（房主 0，其余 1）。
func _peer_team(from: int) -> int:
	var s = _session()
	if s != null:
		var tm = s.get("team_of")
		if tm is Callable and (tm as Callable).is_valid():
			var r = (tm as Callable).call(from)
			if r is int or r is float:
				return int(r)
		var cl = s.get("clients")
		if cl is Dictionary and (cl as Dictionary).has(from):
			var c = (cl as Dictionary)[from]
			if c is Dictionary and (c as Dictionary).get("team", null) != null:
				return int((c as Dictionary)["team"])
		var hv = s.get("host_versus")
		if hv is bool and bool(hv):
			return 1 if from != 1 else 0
	return 0


func _resolve_net_obj(net_id: int):
	if not _obj_override.is_empty():
		return _obj_override.get(net_id, null)
	var ng2 = _net_game()
	if ng2 != null and ng2.has_method("obj"):
		return ng2.call("obj", net_id)
	return null


func _handle_ammo_request(from: int, b: StreamPeerBuffer) -> void:
	if b.get_available_bytes() < 8:
		stats["ammo_reject"] = int(stats.get("ammo_reject", 0)) + 1
		_log_warn("[ammo] 客户端 %d 切弹请求载荷不足，拒绝" % from)
		return
	var net_id := b.get_u32()
	var slot := b.get_u16()
	var aidx := b.get_u16()
	stats["ammo_req"] = int(stats.get("ammo_req", 0)) + 1
	var ammo = host_node.get("_ammo") if host_node != null and is_instance_valid(host_node) else null
	var v = _resolve_net_obj(net_id)
	var why := ""
	if ammo == null or not is_instance_valid(ammo):
		why = "弹药子系统不可用"
	elif v == null or not is_instance_valid(v):
		why = "未知载具 net_id=%d" % net_id
	elif bool(v.get("dead")):
		why = "载具已毁"
	elif slot != 0 and slot != 1:
		why = "非法槽位 %d" % slot
	else:
		var pteam := _peer_team(from)
		var vteam_v = v.get("team")
		if vteam_v == null:
			why = "非载具对象"
		elif int(vteam_v) != pteam:
			why = "队伍不匹配（客户端队伍 %d，载具队伍 %d）" % [pteam, int(vteam_v)]
	if why != "":
		stats["ammo_reject"] = int(stats.get("ammo_reject", 0)) + 1
		_log_warn("[ammo] 拒绝客户端 %d 切弹请求 net_id=%d slot=%d idx=%d：%s（保持旧状态）" % [
			from, net_id, slot, aidx, why])
		return
	var slot_name := "shell" if slot == 0 else "tow"
	var accepted: bool = bool(ammo.call("host_select", v, slot_name, int(aidx)))
	if accepted:
		stats["ammo_accept"] = int(stats.get("ammo_accept", 0)) + 1
		_log_info("[ammo] 接受客户端 %d 切弹请求 net_id=%d slot=%s idx=%d" % [from, net_id, slot_name, aidx])
	else:
		stats["ammo_reject"] = int(stats.get("ammo_reject", 0)) + 1
		_log_warn("[ammo] 拒绝客户端 %d 切弹请求 net_id=%d slot=%s idx=%d：弹种不可选或弹种为空（保持旧状态）" % [
			from, net_id, slot_name, aidx])


# ---------------------------------------------------------------------------
# 客户端：握手 / 设置应用 / 状态落地
# ---------------------------------------------------------------------------

func _client_tick(_delta: float) -> void:
	pass


func _local_koh_info() -> Dictionary:
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_koh_handshake_info"):
		var kh = host_node.call("realism_koh_handshake_info")
		if kh is Dictionary:
			return kh
	return {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}


func _send_ack(settings_ok: bool) -> void:
	var s = Net.session
	if s == null:
		return
	var b = Net.packet(MSG_RP)
	b.put_u8(1)
	b.put_u16(PROTO)
	b.put_utf8_string(MOD_VERSION)
	var lh := 0
	if host_node != null and host_node.has_method("realism_mp_local_hash"):
		lh = int(host_node.call("realism_mp_local_hash"))
	b.put_u32(lh & 0xFFFFFFFF)
	b.put_u8(1 if settings_ok else 0)
	# v2.6.0：ACK 附带本端 koh1 握手字段
	var kh: Dictionary = _local_koh_info()
	b.put_u8(1 if bool(kh.get("koh1_present", false)) else 0)
	b.put_u8(1 if bool(kh.get("koh1_active", false)) else 0)
	b.put_utf8_string(str(kh.get("koh1_version", "")))
	b.put_u8(clampi(int(kh.get("koh1_api", 0)), 0, 255))
	b.put_u8(1 if bool(kh.get("koh1_net_full", false)) else 0)
	s.send(b, 1)
	stats["ack_tx"] = int(stats.get("ack_tx", 0)) + 1


func _send_nack(why: String) -> void:
	var s = Net.session
	if s == null:
		return
	var b = Net.packet(MSG_RP)
	b.put_u8(2)
	b.put_utf8_string("%s / %s" % [MOD_VERSION, why])
	s.send(b, 1)


func _client_mismatch(reason: String) -> void:
	_state = 3
	_log_warn("握手失败，联机 Realism+ 已停用：" + reason)
	if host_node != null:
		host_node.call("_mp_apply_host_settings", {}, false)
		if host_node.has_method("_mp_toast"):
			host_node.call("_mp_toast", "Realism+ 联机已停用：" + reason)
	_send_nack(reason)


func mp_client_hello(sd: Dictionary) -> void:
	if role() != 2 or sd.is_empty():
		return
	stats["hello_tx"] = int(stats.get("hello_tx", 0)) + 1
	_client_accept(sd, true)


func mp_client_settings(sd: Dictionary) -> void:
	if role() != 2 or sd.is_empty():
		return
	var seq := int(sd.get("seq", 0))
	if seq < _settings_seq:
		return
	if _state == 3 and seq == _settings_seq:
		return
	stats["settings_rx"] = int(stats.get("settings_rx", 0)) + 1
	_client_accept(sd, false)


func _client_accept(sd: Dictionary, is_hello: bool) -> void:
	var hp := int(sd.get("proto", 0))
	var hv := str(sd.get("version", ""))
	var hh := int(sd.get("hash", 0))
	var rp_on := bool(sd.get("rp_on", true))
	var lh := 0
	if host_node != null and host_node.has_method("realism_mp_local_hash"):
		lh = int(host_node.call("realism_mp_local_hash"))
	var chk: Dictionary = proto.call("client_check_hello", PROTO, MOD_VERSION, hp, hv, hh, lh)
	if not bool(chk.get("ok", false)):
		_client_mismatch(str(chk.get("reason", "版本不一致")))
		return
	var parsed = JSON.parse_string(str(sd.get("json", "{}")))
	var d: Dictionary = parsed if parsed is Dictionary else {}
	# v2.6.0：koh1 启用状态/版本/API 必须与房主一致，否则停用并回 NACK
	var kc: Dictionary = proto.call("koh1_compat", d, _local_koh_info())
	if not bool(kc.get("ok", false)):
		_client_mismatch(str(kc.get("reason", "koh1 不一致")))
		return
	_settings_seq = int(sd.get("seq", 0))
	if not rp_on:
		_state = 3
		if host_node != null:
			host_node.call("_mp_apply_host_settings", d, false)
		_log_info("房主未启用 Realism+（原版难度或关闭步兵设置），客户端保持关闭")
		if is_hello:
			_send_ack(bool(chk.get("settings_ok", false)))
		return
	_state = 2
	if host_node != null:
		host_node.call("_mp_apply_host_settings", d, true)
	_log_info("已接受房主 Realism+ 设置（v%s 协议 %d%s）" % [hv, hp,
		"" if bool(chk.get("settings_ok", true)) else "；本端设置与房主不同，以房主为准"])
	if is_hello:
		_send_ack(bool(chk.get("settings_ok", false)))


func mp_client_disable(reason: String) -> void:
	_state = 3
	_log_warn("房主停用了联机 Realism+：%s" % reason)
	if host_node != null:
		host_node.call("_mp_apply_host_settings", {}, false)
		if host_node.has_method("_mp_toast"):
			host_node.call("_mp_toast", "Realism+ 联机已停用：" + reason)


func mp_client_veh(id: int, d: Dictionary, _full: bool = false) -> void:
	stats["veh_rx"] = int(stats.get("veh_rx", 0)) + 1
	if host_node != null:
		host_node.call("_mp_apply_veh", id, d)


func mp_client_crew(id: int, d: Dictionary, _full: bool = false) -> void:
	stats["crew_rx"] = int(stats.get("crew_rx", 0)) + 1
	if host_node != null:
		host_node.call("_mp_apply_crew", id, d)


func mp_client_inf(id: int, d: Dictionary, _full: bool = false) -> void:
	stats["inf_rx"] = int(stats.get("inf_rx", 0)) + 1
	if host_node != null:
		host_node.call("_mp_apply_inf", id, d)


## v2.9.0：客户端收到房主弹药快照（只读显示/写回剩余装填时间，不本地扣弹/不本地自动选弹）
func mp_client_ammo(id: int, d: Dictionary, full: bool = false) -> void:
	stats["ammo_rx"] = int(stats.get("ammo_rx", 0)) + 1
	if host_node != null and is_instance_valid(host_node) and host_node.has_method("_mp_apply_ammo"):
		host_node.call("_mp_apply_ammo", id, d, full)


# ---------------------------------------------------------------------------
# 房主：状态收集（给 NetPart.host_pack / host_join_events）
# ---------------------------------------------------------------------------

func mp_collect_vehicles() -> Array:
	var out: Array = []
	if not mp_host_active() or ng == null:
		return out
	var g = _game()
	if g == null:
		return out
	var veh_st = host_node.get("_veh")
	if not (veh_st is Dictionary):
		return out
	var arr = g.get("vehicles")
	if not (arr is Array):
		return out
	for v in arr:
		if v == null or not is_instance_valid(v):
			continue
		var st = (veh_st as Dictionary).get(v.get_instance_id(), null)
		if not (st is Dictionary):
			continue
		var id: int = int(ng.id_of(v))
		if id <= 0:
			continue
		out.append([id, _veh_dict(v, st)])
	return out


func _veh_dict(v, st: Dictionary) -> Dictionary:
	var flags := 0
	if bool(st.get("engine", false)):
		flags |= 1
	if bool(st.get("lay", false)):
		flags |= 2
	if bool(st.get("fire_on", false)):
		flags |= 4
	if bool(st.get("ammo_blown", false)):
		flags |= 8
	if bool(st.get("fuel_on", false)):
		flags |= 16
	if bool(st.get("comp_on", false)):
		flags |= 32
	if bool(st.get("eng_lock", false)):
		flags |= 64
	if bool(v.get("dead")):
		flags |= 128
	var hf := 0
	if bool(st.get("rotor", false)):
		hf |= 1
	if bool(st.get("rack", false)):
		hf |= 2
	if bool(st.get("laser", false)):
		hf |= 4
	var comps: Array = []
	if bool(st.get("comp_on", false)):
		var comps_d = st.get("comp", {})
		if comps_d is Dictionary:
			var order: Array = []
			var crew = host_node.get("_crew")
			if crew != null and is_instance_valid(crew) and crew.has_method("cr_comp_display"):
				order = crew.call("cr_comp_display")
			for i in order.size():
				var c = (comps_d as Dictionary).get(str(order[i]), null)
				if not (c is Dictionary):
					continue
				comps.append({"i": i, "hp": float(c.get("hp", 0.0)), "dead": bool(c.get("dead", false)),
					"present": bool(c.get("present", false)), "charges": int(c.get("charges", 0)),
					"max_charges": int(c.get("max_charges", 0))})
	return {"kind": int(st.get("kind", int(v.get("kind")))),
		"hp": float(v.get("hp")),
		"cap": float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0)),
		"flags": flags,
		"fire_t": float(st.get("fire_t", 0.0)),
		"optics_t": float(st.get("optics_t", 0.0)),
		"lay_yaw": float(st.get("lay_yaw", 0.0)),
		"era": int(st.get("era", 0)),
		"ammo_fuse": float(st.get("ammo_fuse", -1.0)),
		"tail": float(st.get("tail", 0.0)),
		"fire": float(st.get("fire", 0.0)),
		"heli_flags": hf,
		"comps": comps}


func mp_collect_crew() -> Array:
	var out: Array = []
	if not mp_host_active() or ng == null:
		return out
	var g = _game()
	if g == null:
		return out
	var arr = g.get("vehicles")
	if not (arr is Array):
		return out
	for v in arr:
		if v == null or not is_instance_valid(v):
			continue
		var crew = v.get("crew")
		if crew == null or not is_instance_valid(crew):
			continue
		if not crew.has_method("cr_net_snapshot"):
			continue
		if crew.has_method("cr_is_net_puppet") and bool(crew.call("cr_is_net_puppet")):
			continue
		if crew.has_method("cr_is_net_active") and not bool(crew.call("cr_is_net_active")):
			continue
		var id: int = int(ng.id_of(v))
		if id <= 0:
			continue
		out.append([id, crew.call("cr_net_snapshot")])
	return out


func mp_collect_inf() -> Array:
	var out: Array = []
	if not mp_host_active() or ng == null:
		return out
	var g = _game()
	if g == null:
		return out
	var rp = host_node.get("_rp")
	var sp = host_node.get("_sol_p")
	if not (rp is Dictionary):
		return out
	var arr = g.get("soldiers")
	if not (arr is Array):
		return out
	var sol_p: Dictionary = sp if sp is Dictionary else {}
	for s in arr:
		if s == null or not is_instance_valid(s):
			continue
		if bool(s.get("retired")):
			continue
		var iid: int = s.get_instance_id()
		var r = (rp as Dictionary).get(iid, null)
		if not (r is Dictionary):
			continue
		var id: int = int(ng.id_of(s))
		if id <= 0:
			continue
		var p: Dictionary = sol_p.get(iid, {}) if sol_p.get(iid, null) is Dictionary else {}
		var fl := 0
		if bool(r.get("downed", false)):
			fl |= 1
		if bool(r.get("stabilized", false)):
			fl |= 2
		if bool(r.get("selfstab_used", false)):
			fl |= 4
		if bool(r.get("faked_prone", false)):
			fl |= 8
		if bool(r.get("surrendered", false)):
			fl |= 16
		if bool(r.get("death_done", false)):
			fl |= 32
		fl |= 64
		var rec := {"wound": [float(p.get("bleed", 0.0)), float(p.get("leg", 0.0)),
				float(p.get("arm", 0.0)), float(p.get("head", 0.0))],
			"stress": float(r.get("stress", 0.0)), "xp": float(r.get("xp", 0.0)),
			"aid_t": float(r.get("aid_t", 0.0)), "stab_t": float(r.get("stab_t", 0.0)),
			"faked": float(r.get("faked", 0.0)), "exec_t": float(r.get("exec_t", 0.0)),
			"scav_t": float(r.get("scav_t", 0.0)), "flags": fl,
			"cause": int(proto.call("cause_code", str(r.get("death_cause", ""))))}
		# v2.7.0：追加创伤/士气/通信/最后抵抗字段（由 main.gd 组装，房主权威）
		if host_node != null and is_instance_valid(host_node) and host_node.has_method("realism_mp_inf_extra"):
			var ex = host_node.call("realism_mp_inf_extra", s, r, p)
			if ex is Dictionary:
				for ek in (ex as Dictionary).keys():
					rec[ek] = (ex as Dictionary)[ek]
		out.append([id, rec])
	return out


## v2.9.0：房主收集每个受支持载具的弹药快照 [net_id, {slots, sig}]（KIND_AMMO / SUB_AMMO_FULL）
func mp_collect_ammo() -> Array:
	var out: Array = []
	if not mp_host_active() or ng == null:
		return out
	if host_node == null or not is_instance_valid(host_node):
		return out
	var ammo = host_node.get("_ammo")
	if ammo == null or not is_instance_valid(ammo):
		return out
	var g = _game()
	if g == null:
		return out
	var arr = g.get("vehicles")
	if not (arr is Array):
		return out
	for v in arr:
		if v == null or not is_instance_valid(v):
			continue
		var d = ammo.call("net_vehicle_snapshot", v)
		if not (d is Dictionary) or (d as Dictionary).is_empty():
			continue
		var id: int = int(ng.id_of(v))
		if id <= 0:
			continue
		out.append([id, d])
	return out
