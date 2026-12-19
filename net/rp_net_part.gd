extends NetPart
## Realism+ v2.9.0 联机适配 · NetPart
## 只负责「线上传输」：快照里的变化量（KIND_*）与事件（EV_RP 子类型）。
## 数据收集与落地都交给 mgr（net/rp_net.gd）；本类不直接改游戏对象，便于无头单测用假 mgr 驱动。
## kind: 251 设置 / 252 载具+组件 / 253 乘员 / 254 步兵 / 255 弹药分弹种；event: 252。

const KIND_SETTINGS := 251
const KIND_VEH := 252
const KIND_CREW := 253
const KIND_INF := 254
const KIND_AMMO := 255
const EV_RP := 252

const SUB_HELLO := 1
const SUB_SETTINGS := 2
const SUB_DISABLE := 3
const SUB_VEH_FULL := 4
const SUB_CREW_FULL := 5
const SUB_INF_FULL := 6
const SUB_AMMO_FULL := 7

const HB := 1.0
const AMMO_HB := 1.0
const INF_GAP := 0.2
const MIN_GAP := 0.045

var mgr = null
var codec = null
var _t := 0.0
var _in_veh := {}
var _in_crew := {}
var _in_inf := {}
var _in_ammo := {}
var _in_set = null
var _sent_veh := {}
var _sent_crew := {}
var _sent_inf := {}
var _sent_ammo := {}
var _sent_set_sig := ""
var _sent_set_t := -10.0

# 测试/诊断计数
var tx_veh := 0
var tx_crew := 0
var tx_inf := 0
var tx_ammo := 0
var tx_set := 0
var rx_veh := 0
var rx_crew := 0
var rx_inf := 0
var rx_ammo := 0
var rx_set := 0


func kinds() -> Array[int]:
	return [KIND_SETTINGS, KIND_VEH, KIND_CREW, KIND_INF, KIND_AMMO]


func event_range() -> Vector2i:
	return Vector2i(EV_RP, EV_RP)


func is_world(_code: int) -> bool:
	return false


func reset_host() -> void:
	_t = 0.0
	_sent_veh.clear()
	_sent_crew.clear()
	_sent_inf.clear()
	_sent_ammo.clear()
	_sent_set_sig = ""
	_sent_set_t = -10.0


func reset_client() -> void:
	_in_veh.clear()
	_in_crew.clear()
	_in_inf.clear()
	_in_ammo.clear()
	_in_set = null


func host_physics(delta: float) -> void:
	_t += delta


func host_pack(b: StreamPeerBuffer) -> int:
	if mgr == null or codec == null:
		return 0
	var n := 0
	var now := _t
	# ---- 设置心跳 / 变更重发 ----
	var sd: Dictionary = mgr.mp_settings_dict()
	if not sd.is_empty():
		var sig := "%d|%d|%d" % [int(sd.get("seq", 0)), int(sd.get("hash", 0)), 1 if bool(sd.get("rp_on", true)) else 0]
		if sig != _sent_set_sig or now - _sent_set_t >= HB:
			b.put_u32(0)
			b.put_u8(KIND_SETTINGS)
			codec.call("pack_settings", b, sd)
			_sent_set_sig = sig
			_sent_set_t = now
			tx_set += 1
			n += 1
	# ---- 载具 / 组件 ----
	for pair in mgr.mp_collect_vehicles():
		var id: int = int(pair[0])
		var d: Dictionary = pair[1]
		var sig2 := str(d)
		var last = _sent_veh.get(id, null)
		if last != null:
			if sig2 == str(last["sig"]) and now - float(last["t"]) < HB:
				continue
			if sig2 != str(last["sig"]) and now - float(last["t"]) < MIN_GAP:
				continue
		b.put_u32(id)
		b.put_u8(KIND_VEH)
		codec.call("pack_veh", b, d)
		_sent_veh[id] = {"sig": sig2, "t": now}
		tx_veh += 1
		n += 1
	# ---- 乘员 ----
	for pair in mgr.mp_collect_crew():
		var cid: int = int(pair[0])
		var cd: Dictionary = pair[1]
		var csig := str(cd)
		var clast = _sent_crew.get(cid, null)
		if clast != null:
			if csig == str(clast["sig"]) and now - float(clast["t"]) < HB:
				continue
			if csig != str(clast["sig"]) and now - float(clast["t"]) < MIN_GAP:
				continue
		b.put_u32(cid)
		b.put_u8(KIND_CREW)
		codec.call("pack_crew", b, cd)
		_sent_crew[cid] = {"sig": csig, "t": now}
		tx_crew += 1
		n += 1
	# ---- 步兵 RP 状态（限频：状态位变化立即发，其余最多 5Hz；心跳 1Hz）----
	for pair in mgr.mp_collect_inf():
		var iid: int = int(pair[0])
		var idata: Dictionary = pair[1]
		var isig := str(idata)
		var iflags: int = int(idata.get("flags", 0))
		var ilast = _sent_inf.get(iid, null)
		if ilast != null:
			var dt := now - float(ilast["t"])
			var fl_changed: bool = iflags != int(ilast["flags"])
			var changed := isig != str(ilast["sig"])
			if not fl_changed:
				if not changed and dt < HB:
					continue
				if changed and dt < INF_GAP:
					continue
		b.put_u32(iid)
		b.put_u8(KIND_INF)
		codec.call("pack_inf", b, idata)
		_sent_inf[iid] = {"sig": isig, "t": now, "flags": iflags}
		tx_inf += 1
		n += 1
	# ---- v2.9.0 弹药分弹种（KIND_AMMO 255）：签名变化立即发（限频），无变化 1Hz 心跳 ----
	for pair in mgr.mp_collect_ammo():
		var aid_id: int = int(pair[0])
		var adata: Dictionary = pair[1]
		var asig := str(adata.get("sig", str(adata)))
		var alast = _sent_ammo.get(aid_id, null)
		if alast != null:
			if asig == str(alast["sig"]) and now - float(alast["t"]) < AMMO_HB:
				continue
			if asig != str(alast["sig"]) and now - float(alast["t"]) < MIN_GAP:
				continue
		b.put_u32(aid_id)
		b.put_u8(KIND_AMMO)
		codec.call("pack_ammo", b, adata)
		_sent_ammo[aid_id] = {"sig": asig, "t": now}
		tx_ammo += 1
		n += 1
	return n


func client_unpack(kind: int, id: int, _t_us: int, b: StreamPeerBuffer) -> void:
	if codec == null:
		return
	match kind:
		KIND_SETTINGS:
			var sd: Dictionary = codec.call("unpack_settings", b)
			if not sd.is_empty():
				_in_set = sd
				rx_set += 1
		KIND_VEH:
			var vd: Dictionary = codec.call("unpack_veh", b)
			if not vd.is_empty():
				_in_veh[id] = vd
				rx_veh += 1
		KIND_CREW:
			var cd: Dictionary = codec.call("unpack_crew", b)
			if not cd.is_empty():
				_in_crew[id] = cd
				rx_crew += 1
		KIND_INF:
			var idata: Dictionary = codec.call("unpack_inf", b)
			if not idata.is_empty():
				_in_inf[id] = idata
				rx_inf += 1
		KIND_AMMO:
			var adata: Dictionary = codec.call("unpack_ammo", b)
			if not adata.is_empty():
				_in_ammo[id] = adata
				rx_ammo += 1


func client_physics(_rt: int) -> void:
	if mgr == null:
		return
	if _in_set != null:
		var sd: Dictionary = _in_set
		_in_set = null
		mgr.mp_client_settings(sd)
	if not _in_veh.is_empty():
		var vd := _in_veh
		_in_veh = {}
		for id in vd:
			mgr.mp_client_veh(int(id), vd[id])
	if not _in_crew.is_empty():
		var cd := _in_crew
		_in_crew = {}
		for id in cd:
			mgr.mp_client_crew(int(id), cd[id])
	if not _in_inf.is_empty():
		var idata := _in_inf
		_in_inf = {}
		for id in idata:
			mgr.mp_client_inf(int(id), idata[id])
	if not _in_ammo.is_empty():
		var adata := _in_ammo
		_in_ammo = {}
		for id in adata:
			mgr.mp_client_ammo(int(id), adata[id])


func host_join_events() -> Array:
	var out: Array = []
	if mgr == null:
		return out
	var sd: Dictionary = mgr.mp_settings_dict()
	out.append([EV_RP, SUB_HELLO, sd])
	if not bool(mgr.mp_host_active()):
		return out
	for pair in mgr.mp_collect_vehicles():
		out.append([EV_RP, SUB_VEH_FULL, int(pair[0]), pair[1]])
	for pair in mgr.mp_collect_crew():
		out.append([EV_RP, SUB_CREW_FULL, int(pair[0]), pair[1]])
	for pair in mgr.mp_collect_inf():
		out.append([EV_RP, SUB_INF_FULL, int(pair[0]), pair[1]])
	for pair in mgr.mp_collect_ammo():
		out.append([EV_RP, SUB_AMMO_FULL, int(pair[0]), pair[1]])
	return out


func apply_event(ev: Array) -> void:
	if mgr == null or ev.size() < 2:
		return
	var sub: int = int(ev[1])
	match sub:
		SUB_HELLO:
			if ev.size() > 2:
				mgr.mp_client_hello(ev[2])
		SUB_SETTINGS:
			if ev.size() > 2:
				mgr.mp_client_settings(ev[2])
		SUB_DISABLE:
			mgr.mp_client_disable(str(ev[2]) if ev.size() > 2 else "")
		SUB_VEH_FULL:
			if ev.size() > 3:
				mgr.mp_client_veh(int(ev[2]), ev[3], true)
		SUB_CREW_FULL:
			if ev.size() > 3:
				mgr.mp_client_crew(int(ev[2]), ev[3], true)
		SUB_INF_FULL:
			if ev.size() > 3:
				mgr.mp_client_inf(int(ev[2]), ev[3], true)
		SUB_AMMO_FULL:
			if ev.size() > 3:
				mgr.mp_client_ammo(int(ev[2]), ev[3], true)


func put_event(b: StreamPeerBuffer, ev: Array) -> void:
	var sub: int = int(ev[1])
	b.put_u8(sub)
	match sub:
		SUB_HELLO, SUB_SETTINGS:
			codec.call("pack_settings", b, ev[2] if ev.size() > 2 and ev[2] is Dictionary else {})
		SUB_DISABLE:
			b.put_utf8_string(str(ev[2]) if ev.size() > 2 else "")
		SUB_VEH_FULL:
			b.put_u32(int(ev[2]))
			codec.call("pack_veh", b, ev[3])
		SUB_CREW_FULL:
			b.put_u32(int(ev[2]))
			codec.call("pack_crew", b, ev[3])
		SUB_INF_FULL:
			b.put_u32(int(ev[2]))
			codec.call("pack_inf", b, ev[3])
		SUB_AMMO_FULL:
			b.put_u32(int(ev[2]))
			codec.call("pack_ammo", b, ev[3])


func get_event(code: int, b: StreamPeerBuffer) -> Array:
	if code != EV_RP:
		return []
	var sub := b.get_u8()
	match sub:
		SUB_HELLO, SUB_SETTINGS:
			var sd: Dictionary = codec.call("unpack_settings", b)
			if sd.is_empty():
				return []
			return [EV_RP, sub, sd]
		SUB_DISABLE:
			return [EV_RP, sub, b.get_utf8_string()]
		SUB_VEH_FULL:
			var vid := b.get_u32()
			var vd: Dictionary = codec.call("unpack_veh", b)
			if vd.is_empty():
				return []
			return [EV_RP, sub, vid, vd]
		SUB_CREW_FULL:
			var cid := b.get_u32()
			var cd: Dictionary = codec.call("unpack_crew", b)
			if cd.is_empty():
				return []
			return [EV_RP, sub, cid, cd]
		SUB_INF_FULL:
			var iid := b.get_u32()
			var idata: Dictionary = codec.call("unpack_inf", b)
			if idata.is_empty():
				return []
			return [EV_RP, sub, iid, idata]
		SUB_AMMO_FULL:
			var amid := b.get_u32()
			var adata: Dictionary = codec.call("unpack_ammo", b)
			if adata.is_empty():
				return []
			return [EV_RP, sub, amid, adata]
	return []
