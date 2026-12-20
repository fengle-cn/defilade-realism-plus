extends Node
## Realism+ v2.5.1 联机适配 · 无头单元测试（--rp-netselftest）
## 用真实 NetPart 子类 + 假 mgr 驱动序列化/事件/晚加入/限频；用假 host 驱动握手/拒绝/设置广播；
## 用真实乘员脚本的 puppet 模式验证客户端不结算。全部同步执行，不依赖真实联机。

var host = null
var api = null
var codec = null
var proto = null
var passed := 0
var failed := 0
var lines: Array = []


class FakeMgr extends RefCounted:
	var veh: Array = []
	var crew: Array = []
	var inf: Array = []
	var ammo: Array = []
	var settings: Dictionary = {}
	var host_active := true
	var got: Array = []
	var set_got: Array = []
	var hello_got: Array = []
	var disabled: Array = []

	func mp_settings_dict() -> Dictionary:
		return settings

	func mp_host_active() -> bool:
		return host_active

	func mp_collect_vehicles() -> Array:
		return veh

	func mp_collect_crew() -> Array:
		return crew

	func mp_collect_inf() -> Array:
		return inf

	func mp_collect_ammo() -> Array:
		return ammo

	func mp_client_veh(id: int, d: Dictionary, full: bool = false) -> void:
		got.append(["veh", id, d, full])

	func mp_client_crew(id: int, d: Dictionary, full: bool = false) -> void:
		got.append(["crew", id, d, full])

	func mp_client_inf(id: int, d: Dictionary, full: bool = false) -> void:
		got.append(["inf", id, d, full])

	func mp_client_ammo(id: int, d: Dictionary, full: bool = false) -> void:
		got.append(["ammo", id, d, full])

	func mp_client_settings(sd: Dictionary) -> void:
		set_got.append(sd)

	func mp_client_hello(sd: Dictionary) -> void:
		hello_got.append(sd)

	func mp_client_disable(r: String) -> void:
		disabled.append(r)


class FakeHost extends RefCounted:
	var _active := true
	var applied: Array = []
	var toasts: Array = []
	var gate_calls := 0
	var hash_v := 0
	var settings_v: Dictionary = {"difficulty": "平衡", "armor_scale": 1.6}
	var koh_info: Dictionary = {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}
	var mp_client := false
	var _ammo = null
	var ammo_applied: Array = []

	func realism_mp_local_hash() -> int:
		return hash_v

	func realism_koh_handshake_info() -> Dictionary:
		return koh_info

	func _mp_is_client() -> bool:
		return mp_client

	func _mp_apply_host_settings(d, rp_on) -> void:
		applied.append([d, rp_on])

	func _mp_toast(t: String) -> void:
		toasts.append(t)

	func realism_mp_settings_dict() -> Dictionary:
		return settings_v

	func _rp_enabled() -> bool:
		return true

	func _mp_force_gate() -> void:
		gate_calls += 1

	func _mp_apply_ammo(id: int, d: Dictionary, full: bool = false) -> void:
		ammo_applied.append([id, d, full])


class FakeAmmoNet extends RefCounted:
	var accept := true
	var calls: Array = []
	func host_select(v, slot_name: String, idx: int) -> bool:
		calls.append([v, slot_name, idx])
		return accept


class FakeVehNet extends RefCounted:
	var dead := false
	var team := 0
	var kind := 29


class FakeSession extends RefCounted:
	var clients: Dictionary = {}
	var rejected: Array = []

	func _reject(id: int, reason: String) -> void:
		rejected.append([id, reason])


class FakeKoh1 extends RefCounted:
	const API_VER := 1
	const VERSION_STR := "5.2.3"
	var enabled := true
	var api := 1
	var ver := "5.2.3"
	var net_full := false
	var profile := "none"
	var incap: Dictionary = {}
	var triage: Dictionary = {}
	var med: Dictionary = {}
	var net_full_set := false

	func api_version() -> int:
		return api

	func version_string() -> String:
		return ver

	func get_overlay_profile() -> String:
		return profile

	func is_net_full() -> bool:
		return net_full if not net_full_set else net_full

	func get_incapacitation(id: int) -> Dictionary:
		var v = incap.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {}

	func get_triage(id: int) -> Dictionary:
		var v = triage.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {}

	func get_medical_status(id: int) -> Dictionary:
		var v = med.get(id, null)
		return (v as Dictionary).duplicate(true) if v is Dictionary else {"lines": [], "warn": false}


class FakeSoldier extends Node3D:
	var hp := 88.0
	var downed := false
	var downed_t := 0.0
	var team := 0
	var cls = null
	var aiming := false
	var surrendered := false
	var being_healed := false
	var being_dragged := false
	var being_carried := false
	var aim_spread := 1.0
	var hit_limp := 0.0
	var hit_limp_leg := -1
	var stagger := 0.0
	var stagger_t := 0.0
	var suppression := 0.0
	var crawling := false
	var is_leader := false
	var dead := false
	var retired := false
	var glassing := false
	var brain = null
	var squad = null
	var die_calls := 0
	var surrender_calls := 0
	var godown_calls := 0
	var stop_aim_calls := 0
	var prone := false
	var record := {"xp": 7, "grade": 1}

	func _die() -> void:
		die_calls += 1
		dead = true

	func _go_down(_by = null) -> void:
		godown_calls += 1
		downed = true

	func surrender_now() -> void:
		surrender_calls += 1
		surrendered = true

	func stop_aiming() -> void:
		stop_aim_calls += 1
		aiming = false

	func is_prone() -> bool:
		return prone


class FakeBrain extends RefCounted:
	var squad = null
	var body = null
	var discipline := 0.6
	var patience := 1.0


class FakeSquad extends RefCounted:
	var members: Array = []
	var leader = null
	var chosen_leader = null
	var team := 0
	var focus = null
	var coh := 1
	var callsign := 1

	func cohesion_level() -> int:
		return coh


class FakeHullCard extends Control:
	var vm: Dictionary = {}
	var _face: Control = null
	var _y: Dictionary = {"stats": 126.0}
	var _lift_v := 0.0

	func _init() -> void:
		_face = Control.new()
		_face.name = "Face"
		add_child(_face)
		size = Vector2(280.0, 320.0)
		_face.size = Vector2(280.0, 320.0)

	func lift() -> float:
		return _lift_v


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	var line := "%s %s%s" % ["PASS" if ok else "FAIL", name, (" | " + detail) if detail != "" else ""]
	lines.append(line)
	print("[RPNET] " + line)
	if api != null:
		api.log_info("[RPNET] " + line)


func _near(a: float, b: float, eps: float = 0.02) -> bool:
	return absf(a - b) <= eps


func _roundtrip(scr: GDScript, method_pack: String, method_unpack: String, d: Dictionary) -> Dictionary:
	var b := StreamPeerBuffer.new()
	scr.call(method_pack, b, d)
	b.seek(0)
	var out: Dictionary = scr.call(method_unpack, b)
	if not out.is_empty():
		out["_left"] = b.get_available_bytes()
	return out


func _ack_buf(ver: String, proto_v: int = 4, hash_v: int = 4242, ok: int = 1) -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.put_u8(1)
	b.put_u16(proto_v)
	b.put_utf8_string(ver)
	b.put_u32(hash_v & 0xFFFFFFFF)
	b.put_u8(ok)
	b.seek(0)
	return b


## v2.6.0：带 koh1 字段的 ACK（协议 2 格式）
func _ack_buf_koh(ver: String, koh: Dictionary, proto_v: int = 4, hash_v: int = 4242, ok: int = 1) -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.put_u8(1)
	b.put_u16(proto_v)
	b.put_utf8_string(ver)
	b.put_u32(hash_v & 0xFFFFFFFF)
	b.put_u8(ok)
	b.put_u8(1 if bool(koh.get("koh1_present", false)) else 0)
	b.put_u8(1 if bool(koh.get("koh1_active", false)) else 0)
	b.put_utf8_string(str(koh.get("koh1_version", "")))
	b.put_u8(clampi(int(koh.get("koh1_api", 0)), 0, 255))
	b.put_u8(1 if bool(koh.get("koh1_net_full", false)) else 0)
	b.seek(0)
	return b


func _sample_veh() -> Dictionary:
	return {"kind": 12, "hp": 333.5, "cap": 450.0, "flags": 1 | 32 | 64,
		"fire_t": 2.5, "optics_t": 0.5, "lay_yaw": 1.25, "era": 1, "ammo_fuse": 0.6,
		"tail": 0.0, "fire": 0.0, "heli_flags": 0,
		"comps": [{"i": 0, "hp": 130.0, "dead": false, "present": true, "charges": 0, "max_charges": 0},
			{"i": 8, "hp": 0.0, "dead": true, "present": true, "charges": 0, "max_charges": 0},
			{"i": 11, "hp": 120.0, "dead": false, "present": true, "charges": 1, "max_charges": 2}]}


func _sample_crew() -> Dictionary:
	return {"slots": 4, "alive": 0b1011, "killed": 2, "flags": 1,
		"members": [
			{"slot": 0, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
			{"slot": 1, "state": 1, "pre": 2, "stun": 3.5, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
			{"slot": -1, "state": 3, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
			{"slot": 2, "state": 0, "pre": 0, "stun": 0.0, "swap_to": 3, "swap_from": 2, "swap_t": 1.25, "fresh": 5.0, "lock": 8.0}]}


func _sample_inf() -> Dictionary:
	return {"wound": [12.3, 5.0, 0.0, 0.0], "stress": 63.5, "xp": 35.0,
		"aid_t": 4.0, "stab_t": 2.5, "faked": 3.8, "exec_t": 1.5, "scav_t": 0.0,
		"flags": 1 | 2 | 16, "cause": 1,
		"pain": 42.0, "shock": 18.0, "wound_load": 55.0, "fracture_t": 30.0, "fracture_part": 1,
		"crush_t": 12.0, "organ_hits": 2, "flags2": 255,
		"squad_morale": 62.0, "team_morale": 48.0, "comms_t": 9.0}


func _sample_settings() -> Dictionary:
	var d := {"difficulty": "平衡", "armor_scale": 1.6, "lethal_blast": true,
		"ammo_system": true, "ammo_auto_ai": true, "ammo_auto_player": false,
		"custom": {"veh": {"12": 1.05}, "inf": {"0": 1.0}}}
	var hh := int(proto.call("settings_hash", d))
	# 与 pack_settings(u32)/unpack_settings 一致：>2^31 时按有符号 32 位表示
	if hh >= 0x80000000:
		hh -= 0x100000000
	return {"proto": 4, "version": "2.10.0", "seq": 7, "rp_on": true,
		"hash": hh, "json": JSON.stringify(d)}


## v2.9.0：KIND_AMMO 样例（2 槽：shell + tow；多弹种条目）；v2.10.0 增补 reload_eff（房主权威最终装填值）
func _sample_ammo() -> Dictionary:
	return {"slots": [
			{"slot": 0, "selected": 1, "entries": [[0, 9, 10], [1, 4, 4], [2, 3, 4], [3, 6, 6]],
				"reload_eff": [6.0, 5.0, 7.0, 9.0],
				"reload_t": 3.5, "tow_t": 0.0, "shots": 1, "ver": 2, "flags": 3},
			{"slot": 1, "selected": 0, "entries": [[0, 3, 4]],
				"reload_eff": [10.0],
				"reload_t": 0.0, "tow_t": 4.0, "shots": 1, "ver": 1, "flags": 0}],
		"sig": "ammo-sig-1"}


func run(p_host) -> void:
	host = p_host
	api = host.get("api")
	codec = api.load_script("net/rp_codec.gd")
	proto = api.load_script("net/rp_protocol.gd")
	_check("LOAD.codec_proto", codec != null and proto != null)
	if codec == null or proto == null:
		_finish()
		return
	_test_codec()
	_test_truncated()
	_test_protocol()
	_test_part_kinds()
	_test_snapshot_roundtrip()
	_test_events_and_late_join()
	_test_unknown_safe()
	_test_manager_handshake()
	_test_gate_isolation()
	_test_crew_puppet()
	_test_apply_display()
	_test_koh1()
	_test_mp_koh1()
	_test_inf_full()
	_test_ammo_net()
	_test_perf()
	_finish()


func _finish() -> void:
	var total := passed + failed
	print("[RPNET] RPNET_SELFTEST_RESULT pass=%d fail=%d total=%d" % [passed, failed, total])
	if api != null:
		api.log_info("[RPNET] RPNET_SELFTEST_RESULT pass=%d fail=%d total=%d" % [passed, failed, total])
	get_tree().quit(0 if failed == 0 else 1)


# ---------------------------------------------------------------------------

func _test_codec() -> void:
	var v := _roundtrip(codec, "pack_veh", "unpack_veh", _sample_veh())
	var vc: Array = v.get("comps", [])
	_check("CODEC.veh_roundtrip", int(v.get("kind", -1)) == 12 and _near(float(v.get("hp", 0.0)), 333.5, 0.01)
		and _near(float(v.get("cap", 0.0)), 450.0, 0.01) and int(v.get("flags", 0)) == 97
		and _near(float(v.get("fire_t", 0.0)), 2.5, 0.01) and _near(float(v.get("optics_t", 0.0)), 0.5, 0.01)
		and _near(float(v.get("lay_yaw", 0.0)), 1.25, 0.001) and int(v.get("era", -1)) == 1
		and _near(float(v.get("ammo_fuse", 0.0)), 0.6, 0.01) and vc.size() == 3
		and int(v.get("_left", -1)) == 0, "kind=%s hp=%.1f comps=%d left=%s" % [str(v.get("kind")), float(v.get("hp", 0.0)), vc.size(), str(v.get("_left"))])
	_check("CODEC.veh_comp_fields", vc.size() == 3 and int(vc[1].get("dead", false)) == 1 and bool(vc[1].get("dead", false))
		and int(vc[2].get("charges", -1)) == 1 and int(vc[2].get("max_charges", -1)) == 2 and bool(vc[0].get("present", false)),
		str(vc))

	var c := _roundtrip(codec, "pack_crew", "unpack_crew", _sample_crew())
	var cm: Array = c.get("members", [])
	_check("CODEC.crew_roundtrip", int(c.get("slots", 0)) == 4 and int(c.get("alive", 0)) == 11 and int(c.get("killed", 0)) == 2
		and int(c.get("flags", 0)) == 1 and cm.size() == 4 and int(c.get("_left", -1)) == 0)
	_check("CODEC.crew_member_fields", cm.size() == 4 and int(cm[1].get("state", 0)) == 1 and int(cm[1].get("pre", 0)) == 2
		and _near(float(cm[1].get("stun", 0.0)), 3.5, 0.01) and int(cm[2].get("slot", 0)) == -1
		and int(cm[3].get("swap_to", -1)) == 3 and int(cm[3].get("swap_from", -1)) == 2
		and _near(float(cm[3].get("swap_t", 0.0)), 1.25, 0.01) and _near(float(cm[3].get("fresh", 0.0)), 5.0, 0.01)
		and _near(float(cm[3].get("lock", 0.0)), 8.0, 0.02), str(cm))

	var i := _roundtrip(codec, "pack_inf", "unpack_inf", _sample_inf())
	var w: Array = i.get("wound", [])
	_check("CODEC.inf_roundtrip", w.size() == 4 and _near(float(w[0]), 12.3, 0.05) and _near(float(w[1]), 5.0, 0.05)
		and _near(float(i.get("stress", 0.0)), 63.5, 0.01) and _near(float(i.get("xp", 0.0)), 35.0, 0.01)
		and _near(float(i.get("aid_t", 0.0)), 4.0, 0.05) and _near(float(i.get("stab_t", 0.0)),2.5, 0.05)
		and _near(float(i.get("faked", 0.0)), 3.8, 0.05) and _near(float(i.get("exec_t", 0.0)), 1.5, 0.05)
		and int(i.get("flags", 0)) == 19 and int(i.get("cause", 0)) == 1 and int(i.get("_left", -1)) == 0, str(i))
	# v2.7.0：KIND_INF 追加 11 字节（疼痛/休克/伤口负荷/骨折/挤压伤/器官/士气/通信）
	_check("CODEC.inf_extra_fields", _near(float(i.get("pain", 0.0)), 42.0, 0.01)
		and _near(float(i.get("shock", 0.0)), 18.0, 0.01) and _near(float(i.get("wound_load", 0.0)), 55.0, 0.01)
		and _near(float(i.get("fracture_t", 0.0)), 30.0, 0.01) and int(i.get("fracture_part", 0)) == 1
		and _near(float(i.get("crush_t", 0.0)), 12.0, 0.01) and int(i.get("organ_hits", 0)) == 2
		and int(i.get("flags2", 0)) == 255 and _near(float(i.get("squad_morale", 0.0)), 62.0, 0.01)
		and _near(float(i.get("team_morale", 0.0)), 48.0, 0.01) and _near(float(i.get("comms_t", 0.0)), 9.0, 0.01),
		"pain=%.0f shock=%.0f wl=%.0f frac=%.0f/%.0f crush=%.0f organ=%d f2=%d sq=%.0f tm=%.0f comms=%.0f" % [
			float(i.get("pain", 0.0)), float(i.get("shock", 0.0)), float(i.get("wound_load", 0.0)),
			float(i.get("fracture_t", 0.0)), float(i.get("fracture_part", 0)), float(i.get("crush_t", 0.0)),
			int(i.get("organ_hits", 0)), int(i.get("flags2", 0)), float(i.get("squad_morale", 0.0)),
			float(i.get("team_morale", 0.0)), float(i.get("comms_t", 0.0))])

	var sd := _sample_settings()
	var s := _roundtrip(codec, "pack_settings", "unpack_settings", sd)
	_check("CODEC.settings_roundtrip", int(s.get("proto", 0)) == 4 and str(s.get("version", "")) == "2.10.0"
		and int(s.get("seq", 0)) == 7 and bool(s.get("rp_on", false)) and int(s.get("hash", 0)) == int(sd["hash"])
		and str(s.get("json", "")) == str(sd["json"]) and int(s.get("_left", -1)) == 0,
		"hash=%s/%s json_len=%d" % [str(s.get("hash")), str(sd["hash"]), str(s.get("json", "")).length()])
	var parsed = JSON.parse_string(str(s.get("json", "{}")))
	_check("CODEC.settings_json_zh", parsed is Dictionary and str((parsed as Dictionary).get("difficulty", "")) == "平衡")

	# 半精度字段范围
	var v2 := _sample_veh()
	v2["ammo_fuse"] = -1.0
	var v2r := _roundtrip(codec, "pack_veh", "unpack_veh", v2)
	_check("CODEC.veh_fuse_none", _near(float(v2r.get("ammo_fuse", 0.0)), -1.0, 0.001), str(v2r.get("ammo_fuse")))


func _test_truncated() -> void:
	var empty := StreamPeerBuffer.new()
	_check("SAFE.empty_veh", (codec.call("unpack_veh", empty) as Dictionary).is_empty())
	_check("SAFE.empty_crew", (codec.call("unpack_crew", empty) as Dictionary).is_empty())
	_check("SAFE.empty_inf", (codec.call("unpack_inf", empty) as Dictionary).is_empty())
	_check("SAFE.empty_settings", (codec.call("unpack_settings", empty) as Dictionary).is_empty())
	var b := StreamPeerBuffer.new()
	b.put_u8(12)
	b.put_float(100.0)
	b.seek(0)
	_check("SAFE.partial_veh", (codec.call("unpack_veh", b) as Dictionary).is_empty())
	var b2 := StreamPeerBuffer.new()
	codec.call("pack_crew", b2, _sample_crew())
	b2.data_array = (b2.data_array as PackedByteArray).slice(0, 20)
	b2.seek(0)
	_check("SAFE.partial_crew", (codec.call("unpack_crew", b2) as Dictionary).is_empty())
	var b3 := StreamPeerBuffer.new()
	codec.call("pack_inf", b3, _sample_inf())
	b3.data_array = (b3.data_array as PackedByteArray).slice(0, 7)
	b3.seek(0)
	_check("SAFE.partial_inf", (codec.call("unpack_inf", b3) as Dictionary).is_empty())


func _test_protocol() -> void:
	var a := {"a": 1.0, "b": true, "c": "x"}
	var b := {"c": "x", "b": true, "a": 1.0}
	var c := {"a": 1.0, "b": false, "c": "x"}
	_check("PROTO.hash_order_stable", int(proto.call("settings_hash", a)) == int(proto.call("settings_hash", b)))
	_check("PROTO.hash_value_sensitive", int(proto.call("settings_hash", a)) != int(proto.call("settings_hash", c)))
	var h := int(proto.call("settings_hash", a))
	var ok1: Dictionary = proto.call("client_check_hello", 4, "2.10.0", 4, "2.10.0", h, h)
	_check("PROTO.hello_ok", bool(ok1.get("ok", false)) and bool(ok1.get("settings_ok", false)))
	var ok2: Dictionary = proto.call("client_check_hello", 4, "2.10.0", 1, "2.10.0", h, h)
	_check("PROTO.hello_proto_mismatch", not bool(ok2.get("ok", true)) and str(ok2.get("reason", "")).contains("协议"))
	# v2.9.0：协议 3 客户端/旧版本被拒绝
	var ok_old3: Dictionary = proto.call("client_check_hello", 4, "2.10.0", 3, "2.10.0", h, h)
	_check("PROTO.hello_proto3_rejected", not bool(ok_old3.get("ok", true)) and str(ok_old3.get("reason", "")).contains("协议"), str(ok_old3))
	var ok3: Dictionary = proto.call("client_check_hello", 4, "2.10.0", 4, "2.4.10", h, h)
	_check("PROTO.hello_ver_mismatch", not bool(ok3.get("ok", true)) and str(ok3.get("reason", "")).contains("版本"))
	var ok4: Dictionary = proto.call("client_check_hello", 4, "2.10.0", 4, "2.10.0", h, h + 1)
	_check("PROTO.hello_settings_diff_ok", bool(ok4.get("ok", false)) and not bool(ok4.get("settings_ok", true)))
	var ha1: Dictionary = proto.call("host_check_ack", 4, "2.10.0", 4, "2.10.0")
	_check("PROTO.ack_ok", bool(ha1.get("ok", false)))
	var ha2: Dictionary = proto.call("host_check_ack", 4, "2.10.0", 4, "2.4.10")
	_check("PROTO.ack_ver_mismatch", not bool(ha2.get("ok", true)) and str(ha2.get("reason", "")).contains("版本不一致"))
	var ha3: Dictionary = proto.call("host_check_ack", 4, "2.10.0", 1, "2.10.0")
	_check("PROTO.ack_proto_mismatch", not bool(ha3.get("ok", true)))
	var ha_old3: Dictionary = proto.call("host_check_ack", 4, "2.10.0", 3, "2.10.0")
	_check("PROTO.ack_proto3_rejected", not bool(ha_old3.get("ok", true)), str(ha_old3))
	# 协议常量与设置同步键
	var pkm: Dictionary = proto.get_script_constant_map()
	var sk: Array = pkm.get("SYNC_KEYS", [])
	var submap: Dictionary = pkm.get("Sub", {}) if pkm.get("Sub", null) is Dictionary else {}
	_check("PROTO.consts_v4", int(pkm.get("PROTO", 0)) == 4 and str(pkm.get("MOD_VERSION", "")) == "2.10.0"
		and int(pkm.get("KIND_AMMO", 0)) == 255 and int(submap.get("AMMO_FULL", 0)) == 7, "proto=%s ver=%s" % [str(pkm.get("PROTO")), str(pkm.get("MOD_VERSION"))])
	_check("PROTO.sync_has_ammo", sk.has("ammo_system") and sk.has("ammo_auto_ai") and sk.has("ammo_auto_player"), str(sk))
	# v2.6.0：koh1 兼容判定
	var ki_off := {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}
	var ki_a := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": false}
	var ki_b := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": true}
	var ki_v := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.4", "koh1_api": 1, "koh1_net_full": false}
	var ki_api := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.3", "koh1_api": 2, "koh1_net_full": false}
	_check("PROTO.koh1_compat_off", bool((proto.call("koh1_compat", ki_off, ki_off) as Dictionary).get("ok", false)))
	_check("PROTO.koh1_compat_same", bool((proto.call("koh1_compat", ki_a, ki_b) as Dictionary).get("ok", false)))
	var kc1: Dictionary = proto.call("koh1_compat", ki_a, ki_off)
	_check("PROTO.koh1_mismatch_active", not bool(kc1.get("ok", true)) and str(kc1.get("reason", "")).contains("启用状态"))
	var kc2: Dictionary = proto.call("koh1_compat", ki_a, ki_v)
	_check("PROTO.koh1_mismatch_version", not bool(kc2.get("ok", true)) and str(kc2.get("reason", "")).contains("版本不一致"))
	var kc3: Dictionary = proto.call("koh1_compat", ki_a, ki_api)
	_check("PROTO.koh1_mismatch_api", not bool(kc3.get("ok", true)) and str(kc3.get("reason", "")).contains("接口版本"))


func _test_part_kinds() -> void:
	var pscr = api.load_script("net/rp_net_part.gd")
	_check("PART.load", pscr != null)
	if pscr == null:
		return
	var ng := NetGame.new()
	var p = pscr.new()
	p.setup(ng)
	var ks: Array = p.kinds()
	var uniq := {}
	for k in ks:
		uniq[int(k)] = true
	_check("PART.kinds_free", ks.size() == 5 and uniq.size() == 5 and not ks.has(250)
		and ks.has(251) and ks.has(252) and ks.has(253) and ks.has(254) and ks.has(255), str(ks))
	var km: Dictionary = proto.get_script_constant_map()
	_check("PART.kind_consts_match_proto", int(km.get("KIND_SETTINGS", -1)) == 251 and int(km.get("KIND_VEH", -1)) == 252
		and int(km.get("KIND_CREW", -1)) == 253 and int(km.get("KIND_INF", -1)) == 254 and int(km.get("KIND_AMMO", -1)) == 255)
	_check("PART.event_range", p.event_range() == Vector2i(252, 252) and int(km.get("EV_RP", -1)) == 252
		and not bool(p.is_world(252)))
	_check("PART.msg_free", int(km.get("MSG_RP", -1)) == 29)
	ng.free()


func _new_part(pscr, ng: NetGame, mgr):
	var p = pscr.new()
	p.setup(ng)
	p.mgr = mgr
	p.codec = codec
	return p


func _test_snapshot_roundtrip() -> void:
	var pscr = api.load_script("net/rp_net_part.gd")
	var ng := NetGame.new()
	var hm := FakeMgr.new()
	hm.settings = _sample_settings()
	hm.veh = [[101, _sample_veh()], [102, _sample_veh()]]
	hm.crew = [[201, _sample_crew()]]
	hm.inf = [[301, _sample_inf()], [302, _sample_inf()]]
	hm.ammo = [[401, _sample_ammo()]]
	var hp = _new_part(pscr, ng, hm)
	hp._t = 10.0
	var b := StreamPeerBuffer.new()
	var n: int = hp.host_pack(b)
	_check("SNAP.count_first", n == 7, "n=%d" % n)
	# 用真实 NetGame 的读包方式解析：id u32 + kind u8 + part.client_unpack
	var cm := FakeMgr.new()
	var cp = _new_part(pscr, ng, cm)
	b.seek(0)
	var kinds_seen := {}
	for i in n:
		var id := b.get_u32()
		var kind := b.get_u8()
		kinds_seen[kind] = int(kinds_seen.get(kind, 0)) + 1
		cp.client_unpack(kind, id, 0, b)
	_check("SNAP.stream_consumed", b.get_available_bytes() == 0, "left=%d" % b.get_available_bytes())
	_check("SNAP.kinds_seen", int(kinds_seen.get(251, 0)) == 1 and int(kinds_seen.get(252, 0)) == 2
		and int(kinds_seen.get(253, 0)) == 1 and int(kinds_seen.get(254, 0)) == 2
		and int(kinds_seen.get(255, 0)) == 1, str(kinds_seen))
	cp.client_physics(0)
	_check("SNAP.client_apply", cm.got.size() == 6 and cm.set_got.size() == 1 and cm.hello_got.is_empty(),
		"got=%d set=%d" % [cm.got.size(), cm.set_got.size()])
	var got_veh := {}
	var got_inf := {}
	var got_ammo := {}
	var got_crew := 0
	for e in cm.got:
		if str(e[0]) == "veh":
			got_veh[int(e[1])] = e[2]
		elif str(e[0]) == "inf":
			got_inf[int(e[1])] = e[2]
		elif str(e[0]) == "ammo":
			got_ammo[int(e[1])] = e[2]
		elif str(e[0]) == "crew":
			got_crew += 1
	_check("SNAP.veh_payload", got_veh.has(101) and got_veh.has(102) and _near(float((got_veh[101] as Dictionary).get("hp", 0.0)), 333.5, 0.01)
		and ((got_veh[101] as Dictionary).get("comps", []) as Array).size() == 3 and got_crew == 1)
	_check("SNAP.inf_payload", got_inf.has(301) and _near(float((got_inf[301] as Dictionary).get("stress", 0.0)), 63.5, 0.01)
		and int((got_inf[301] as Dictionary).get("cause", 0)) == 1)
	_check("SNAP.settings_payload", cm.set_got.size() == 1 and int((cm.set_got[0] as Dictionary).get("seq", -1)) == 7)
	# v2.9.0：KIND_AMMO 255 载荷（2 槽、多弹种条目、reload_t/tow_t/shots/ver/flags）
	var ga: Dictionary = got_ammo.get(401, {}) if got_ammo.get(401, null) is Dictionary else {}
	var gas: Array = ga.get("slots", [])
	_check("SNAP.ammo_payload", gas.size() == 2 and int((gas[0] as Dictionary).get("slot", -1)) == 0
		and int((gas[0] as Dictionary).get("selected", -1)) == 1 and ((gas[0] as Dictionary).get("entries", []) as Array).size() == 4
		and _near(float((gas[0] as Dictionary).get("reload_t", 0.0)), 3.5, 0.01)
		and int((gas[0] as Dictionary).get("shots", 0)) == 1 and int((gas[0] as Dictionary).get("ver", 0)) == 2
		and int((gas[0] as Dictionary).get("flags", 0)) == 3
		and _near(float((gas[1] as Dictionary).get("tow_t", 0.0)), 4.0, 0.01)
		and int((gas[1] as Dictionary).get("slot", -1)) == 1, str(ga))

	# 只改一名步兵压力：下一次快照只发这一条（限频 0.2s 内变化不重复发）
	(hm.inf[0][1] as Dictionary)["stress"] = 70.0
	hp._t = 10.05
	var b2 := StreamPeerBuffer.new()
	var n2: int = hp.host_pack(b2)
	_check("SNAP.change_only_flags_same", n2 == 0, "n2=%d（0.2s 限频内不应重发非状态位变化）" % n2)
	hp._t = 10.3
	var b3 := StreamPeerBuffer.new()
	var n3: int = hp.host_pack(b3)
	_check("SNAP.change_only_one_inf", n3 == 1, "n3=%d" % n3)
	b3.seek(0)
	var id3 := b3.get_u32()
	var k3 := b3.get_u8()
	cm.got.clear()
	cp.client_unpack(k3, id3, 0, b3)
	cp.client_physics(0)
	_check("SNAP.change_applied", id3 == 301 and k3 == 254 and cm.got.size() == 1 and _near(float((cm.got[0][2] as Dictionary).get("stress", 0.0)), 70.0, 0.01), str(cm.got))

	# 状态位变化立即发（不等 0.2s）
	(hm.inf[0][1] as Dictionary)["flags"] = 1 | 2 | 16 | 32
	hp._t = 10.35
	var b4 := StreamPeerBuffer.new()
	var n4: int = hp.host_pack(b4)
	_check("SNAP.flags_immediate", n4 == 1, "n4=%d" % n4)

	# 心跳：无变化 1s 后全量重发
	hp._t = 11.5
	var b5 := StreamPeerBuffer.new()
	var n5: int = hp.host_pack(b5)
	_check("SNAP.heartbeat_all", n5 == 7, "n5=%d" % n5)

	# v2.9.0：弹药签名变化立即发 KIND_AMMO(255)，客户端只读落地
	(hm.ammo[0][1] as Dictionary)["sig"] = "ammo-sig-2"
	hp._t = 11.55
	var b5a := StreamPeerBuffer.new()
	var n5a: int = hp.host_pack(b5a)
	_check("SNAP.ammo_change_immediate", n5a == 1, "n5a=%d" % n5a)
	b5a.seek(0)
	var ida := b5a.get_u32()
	var ka := b5a.get_u8()
	cm.got.clear()
	cp.client_unpack(ka, ida, 0, b5a)
	cp.client_physics(0)
	_check("SNAP.ammo_change_applied", ida == 401 and ka == 255 and cm.got.size() == 1
		and str(cm.got[0][0]) == "ammo" and ((cm.got[0][2] as Dictionary).get("slots", []) as Array).size() == 2, str(cm.got))

	# reset 后重新全量
	hp.reset_host()
	hp._t = 12.0
	var b6 := StreamPeerBuffer.new()
	var n6: int = hp.host_pack(b6)
	_check("SNAP.reset_resends", n6 == 7, "n6=%d" % n6)
	ng.free()


func _test_events_and_late_join() -> void:
	var pscr = api.load_script("net/rp_net_part.gd")
	var ng := NetGame.new()
	var hm := FakeMgr.new()
	hm.settings = _sample_settings()
	hm.veh = [[101, _sample_veh()]]
	hm.crew = [[201, _sample_crew()]]
	hm.inf = [[301, _sample_inf()], [302, _sample_inf()]]
	hm.ammo = [[401, _sample_ammo()]]
	var hp = _new_part(pscr, ng, hm)
	var evs: Array = hp.host_join_events()
	_check("JOIN.events_count", evs.size() == 6 and int(evs[0][0]) == 252 and int(evs[0][1]) == 1,
		"n=%d first=%s" % [evs.size(), str(evs[0][1]) if evs.size() > 0 else "?"])
	# 逐条 put_event/get_event 往返
	var cm := FakeMgr.new()
	var cp = _new_part(pscr, ng, cm)
	var bad := 0
	for ev in evs:
		var b := StreamPeerBuffer.new()
		hp.put_event(b, ev)
		b.seek(0)
		var got: Array = cp.get_event(252, b)
		if got.is_empty() or b.get_available_bytes() != 0:
			bad += 1
			continue
		cp.apply_event(got)
	_check("JOIN.wire_roundtrip", bad == 0, "bad=%d" % bad)
	_check("JOIN.hello_applied", cm.hello_got.size() == 1 and int((cm.hello_got[0] as Dictionary).get("proto", 0)) == 4)
	_check("JOIN.full_applied", cm.got.size() == 5 and cm.set_got.is_empty(), "got=%d" % cm.got.size())
	var full_flags := 0
	var full_ammo := 0
	for e in cm.got:
		if bool(e[3]):
			full_flags += 1
		if str(e[0]) == "ammo" and bool(e[3]) and int(e[1]) == 401 and ((e[2] as Dictionary).get("slots", []) as Array).size() == 2:
			full_ammo += 1
	_check("JOIN.full_marked", full_flags == 5, "full=%d" % full_flags)
	_check("JOIN.ammo_full_late_join", full_ammo == 1, str(cm.got))

	# 房主未启用：只发 HELLO（rp_on=false）
	var hm2 := FakeMgr.new()
	hm2.host_active = false
	hm2.settings = {"proto": 4, "version": "2.10.0", "seq": 0, "rp_on": false, "hash": 0, "json": "{}"}
	var hp2 = _new_part(pscr, ng, hm2)
	var evs2: Array = hp2.host_join_events()
	_check("JOIN.host_off_hello_only", evs2.size() == 1 and int(evs2[0][1]) == 1 and not bool((evs2[0][2] as Dictionary).get("rp_on", true)))

	# 广播事件：SETTINGS / DISABLE
	var bset := StreamPeerBuffer.new()
	var sd2 := _sample_settings()
	sd2["seq"] = 8
	hp.put_event(bset, [252, 2, sd2])
	bset.seek(0)
	var gset: Array = cp.get_event(252, bset)
	cp.apply_event(gset)
	_check("JOIN.settings_event", cm.set_got.size() == 1 and int((cm.set_got[0] as Dictionary).get("seq", -1)) == 8)
	var bdis := StreamPeerBuffer.new()
	hp.put_event(bdis, [252, 3, "host disabled"])
	bdis.seek(0)
	var gdis: Array = cp.get_event(252, bdis)
	cp.apply_event(gdis)
	_check("JOIN.disable_event", cm.disabled.size() == 1 and str(cm.disabled[0]) == "host disabled")
	ng.free()


func _test_unknown_safe() -> void:
	var pscr = api.load_script("net/rp_net_part.gd")
	var ng := NetGame.new()
	var cm := FakeMgr.new()
	var cp = _new_part(pscr, ng, cm)
	# 未知 kind：调用方 _kind_part 查不到 → null；直接调 client_unpack 也不崩
	cp.client_unpack(999, 1, 0, StreamPeerBuffer.new())
	cp.client_unpack(255, 1, 0, StreamPeerBuffer.new())
	# 未知子类型事件
	var b := StreamPeerBuffer.new()
	b.put_u8(99)
	b.seek(0)
	var ev: Array = cp.get_event(252, b)
	_check("UNKNOWN.event_sub", ev.is_empty())
	cp.apply_event([252, 99, 1])
	# 过期/截断事件
	var b2 := StreamPeerBuffer.new()
	b2.put_u8(4)
	b2.put_u32(5)
	b2.put_u8(12)
	b2.seek(0)
	var ev2: Array = cp.get_event(252, b2)
	_check("UNKNOWN.truncated_event", ev2.is_empty())
	_check("UNKNOWN.no_apply", cm.got.is_empty() and cm.set_got.is_empty())
	# 模拟 _kind_part 分发：我们的 kind 有 part，未知 kind 安全为 null
	var km := {251: cp, 252: cp, 253: cp, 254: cp, 255: cp}
	var ok_dispatch := true
	for k in [251, 252, 253, 254, 255]:
		if not km.has(k) or km[k] != cp:
			ok_dispatch = false
	_check("UNKNOWN.kind_dispatch", ok_dispatch and km.has(255) and km.get(999, null) == null)
	# 截断的 KIND_AMMO 载荷安全返回空
	var b_am := StreamPeerBuffer.new()
	b_am.put_u8(1)
	b_am.put_u8(0)
	b_am.put_u8(1)
	b_am.put_u8(4)
	b_am.put_u16(0)
	b_am.seek(0)
	_check("UNKNOWN.ammo_truncated", (codec.call("unpack_ammo", b_am) as Dictionary).is_empty())
	ng.free()


func _test_manager_handshake() -> void:
	var mscr = api.load_script("net/rp_net.gd")
	_check("MGR.load", mscr != null)
	if mscr == null:
		return
	# --- 客户端接受同版本 HELLO ---
	var fh := FakeHost.new()
	fh.hash_v = 4242
	var m = mscr.new()
	m.call("setup", fh, api)
	m.set("role_override", 2)
	m.call("on_match_started")
	var gi0: Dictionary = m.call("gate_info")
	_check("MGR.client_pending", int(gi0.get("role", 0)) == 2 and not bool(gi0.get("client_on", true)) and bool(gi0.get("client_pending", false)), str(gi0))
	var hello := {"proto": 4, "version": "2.10.0", "seq": 0, "rp_on": true, "hash": 4242,
		"json": JSON.stringify({"difficulty": "平衡", "armor_scale": 1.6, "lethal_blast": true})}
	m.call("mp_client_hello", hello)
	var gi1: Dictionary = m.call("gate_info")
	_check("MGR.client_on_after_hello", bool(gi1.get("client_on", false)) and int(fh.applied.size()) == 1
		and bool(fh.applied[0][1]) and str((fh.applied[0][0] as Dictionary).get("difficulty", "")) == "平衡", str(gi1))
	# 设置更新（seq 1）
	var hello2 := hello.duplicate(true)
	hello2["seq"] = 1
	hello2["json"] = JSON.stringify({"difficulty": "硬核", "armor_scale": 1.8, "lethal_blast": true})
	m.call("mp_client_settings", hello2)
	_check("MGR.client_settings_update", int(fh.applied.size()) == 2 and str((fh.applied[1][0] as Dictionary).get("difficulty", "")) == "硬核")
	# 过期 seq 忽略
	m.call("mp_client_settings", hello)
	_check("MGR.client_stale_ignored", int(fh.applied.size()) == 2)
	# 房主关闭
	m.call("mp_client_disable", "host off")
	var gi2: Dictionary = m.call("gate_info")
	_check("MGR.client_disabled", not bool(gi2.get("client_on", true)) and int(fh.applied.size()) == 3 and not bool(fh.applied[2][1]) and fh.toasts.size() >= 1)

	# --- 客户端版本不一致 → 停用 + 提示 + NACK ---
	var fh2 := FakeHost.new()
	fh2.hash_v = 4242
	var m2 = mscr.new()
	m2.call("setup", fh2, api)
	m2.set("role_override", 2)
	m2.call("on_match_started")
	var bad_hello := hello.duplicate(true)
	bad_hello["version"] = "2.4.10"
	m2.call("mp_client_hello", bad_hello)
	var gi3: Dictionary = m2.call("gate_info")
	_check("MGR.client_ver_mismatch_off", not bool(gi3.get("client_on", true)) and int(gi3.get("client_state", 0)) == 3
		and fh2.toasts.size() >= 1 and not bool(fh2.applied[0][1]), str(fh2.toasts))
	var bad_proto := hello.duplicate(true)
	bad_proto["proto"] = 9
	m2.call("mp_client_hello", bad_proto)
	_check("MGR.client_proto_mismatch_off", int((m2.call("gate_info") as Dictionary).get("client_state", 0)) == 3)

	# --- 房主：ACK 匹配 / 不匹配（v2.5.1：fake session，catch-up 感知） ---
	var fh3 := FakeHost.new()
	var m3 = mscr.new()
	m3.call("setup", fh3, api)
	m3.set("role_override", 1)
	m3.call("on_match_started")
	var fs := FakeSession.new()
	fs.clients = {
		5: {"stage": 4, "name": "Fast", "catchup_t": 1000},
		6: {"stage": 4, "name": "Mismatch", "catchup_t": 1000},
		10: {"stage": 4, "name": "Slow", "catchup_t": 5000},
		13: {"stage": 4, "name": "NoCu"},
		14: {"stage": 4, "name": "StuckCu", "catchup_t": 5000},
	}
	m3.set("_session_override", fs)
	m3.set("_now", 0.0)
	m3.call("_host_tick", 0.1)
	var hc: Dictionary = m3.get("_host_clients")
	_check("MGR.host_live_registered", hc.has(5) and hc.has(10) and hc.has(13) and not bool(hc[10]["ack"])
		and bool(hc[10]["catchup_seen"]) and not bool(hc[10]["caught"]) and not bool(hc[13]["catchup_seen"]),
		str(hc.get(10, {})))
	m3.call("_on_msg", 5, _ack_buf("2.10.0"))
	_check("MGR.host_ack_ok", bool(hc[5]["ack"]) and not bool(hc[5]["rejected"]) and int((m3.get("stats") as Dictionary).get("ack_rx", 0)) == 1)
	m3.call("_on_msg", 6, _ack_buf("2.4.10"))
	_check("MGR.host_ack_mismatch_reject", bool(hc[6]["rejected"]) and int((m3.get("stats") as Dictionary).get("reject", 0)) == 1, str(hc[6]))

	# A) 慢 catch-up：LIVE 后 10 秒 catch-up 仍未完成 → 不拒绝（只受 LIVE 起 120 秒绝对上限约束）
	m3.set("_now", 10.0)
	m3.call("_host_tick", 0.1)
	_check("MGR.slow_catchup_not_rejected", not bool(hc[10]["rejected"]) and fs.rejected.size() == 1
		and int((m3.get("stats") as Dictionary).get("reject", 0)) == 1
		and _near(float(hc[10]["deadline"]), 120.0, 0.001), "deadline=%.1f" % float(hc[10]["deadline"]))
	# E1) 读不到 catch-up 状态（无 catchup_t 键）：10 秒不拒，截止为 LIVE+30s（不是 LIVE 即 4 秒）
	_check("MGR.no_catchup_state_wait", not bool(hc[13]["rejected"]) and _near(float(hc[13]["deadline"]), 30.0, 0.001),
		"deadline=%.1f" % float(hc[13]["deadline"]))
	# B) catch-up 完成（catchup_t 被清除）→ 记录完成时刻；宽限内不拒，超时未 ACK 才拒
	fs.clients[10].erase("catchup_t")
	m3.set("_now", 10.5)
	m3.call("_host_tick", 0.1)
	_check("MGR.catchup_done_tracked", bool(hc[10]["caught"]) and _near(float(hc[10]["caught_t"]), 10.5, 0.001)
		and _near(float(hc[10]["deadline"]), 16.5, 0.001), "caught_t=%.1f deadline=%.1f" % [float(hc[10]["caught_t"]), float(hc[10]["deadline"])])
	m3.set("_now", 16.0)
	m3.call("_host_tick", 0.1)
	_check("MGR.caught_grace_not_yet", not bool(hc[10]["rejected"]) and fs.rejected.size() == 1)
	m3.set("_now", 16.6)
	m3.call("_host_tick", 0.1)
	_check("MGR.catchup_done_timeout_reject", bool(hc[10]["rejected"]) and fs.rejected.size() == 2
		and int(fs.rejected[1][0]) == 10 and str(fs.rejected[1][1]).contains("未检测到 Realism+"), str(fs.rejected))
	# F1) catch-up 一直不完成的客户端（14）与读不到状态的客户端（13）：29.9 秒都不拒绝
	m3.set("_now", 29.9)
	m3.call("_host_tick", 0.1)
	_check("MGR.slow_catchup_beyond_live_cap", not bool(hc[14]["rejected"]) and not bool(hc[13]["rejected"])
		and fs.rejected.size() == 2 and _near(float(hc[14]["deadline"]), 120.0, 0.001),
		"deadline14=%.1f deadline13=%.1f" % [float(hc[14]["deadline"]), float(hc[13]["deadline"])])
	# E2) 读不到 catch-up 状态的客户端在 LIVE+30s 后被拒
	m3.set("_now", 30.5)
	m3.call("_host_tick", 0.1)
	_check("MGR.no_catchup_state_timeout", bool(hc[13]["rejected"]) and fs.rejected.size() == 3
		and int(fs.rejected[2][0]) == 13, str(fs.rejected))
	# F2) catch-up 一直不完成：120 秒绝对上限内不拒，超过后拒绝
	m3.set("_now", 119.9)
	m3.call("_host_tick", 0.1)
	_check("MGR.catchup_hard_cap_grace", not bool(hc[14]["rejected"]) and _near(float(hc[14]["deadline"]), 120.0, 0.001),
		"deadline=%.1f" % float(hc[14]["deadline"]))
	m3.set("_now", 120.5)
	m3.call("_host_tick", 0.1)
	_check("MGR.catchup_hard_cap_reject", bool(hc[14]["rejected"]) and fs.rejected.size() == 4
		and int(fs.rejected[3][0]) == 14, str(fs.rejected))
	# C) 正常快 catch-up + ACK → 通过；之后很久也不会被误拒
	var fh_fast := FakeHost.new()
	var m5 = mscr.new()
	m5.call("setup", fh_fast, api)
	m5.set("role_override", 1)
	m5.call("on_match_started")
	var fs2 := FakeSession.new()
	fs2.clients = {11: {"stage": 4, "name": "Fast", "catchup_t": 1000}}
	m5.set("_session_override", fs2)
	m5.set("_now", 0.0)
	m5.call("_host_tick", 0.1)
	fs2.clients[11].erase("catchup_t")
	m5.set("_now", 0.5)
	m5.call("_host_tick", 0.1)
	m5.call("_on_msg", 11, _ack_buf("2.10.0"))
	m5.set("_now", 60.0)
	m5.call("_host_tick", 0.1)
	m5.set("_now", 300.0)
	m5.call("_host_tick", 0.1)
	var hc5: Dictionary = m5.get("_host_clients")
	_check("MGR.fast_catchup_ack_ok", bool(hc5[11]["ack"]) and not bool(hc5[11]["rejected"]) and fs2.rejected.is_empty()
		and bool(hc5[11]["caught"]), str(hc5.get(11, {})))
	# D) ACK 早于房主首次 tick 登记（客户端在 LIVE 后立即回 ACK）→ 后续计时不误拒
	fs2.clients[20] = {"stage": 4, "name": "EarlyAck", "catchup_t": 1000}
	m5.call("_on_msg", 20, _ack_buf("2.10.0"))
	m5.set("_now", 400.0)
	m5.call("_host_tick", 0.1)
	_check("MGR.ack_before_register_no_reject", bool(hc5[20]["ack"]) and not bool(hc5[20]["rejected"]) and fs2.rejected.is_empty(),
		str(hc5.get(20, {})))

	# G) 超时且拒绝接口不可用（Net.session 为空）→ 回退关闭联机 Realism+
	var fh5 := FakeHost.new()
	var m6 = mscr.new()
	m6.call("setup", fh5, api)
	m6.set("role_override", 1)
	m6.call("on_match_started")
	m6.set("_host_clients", {7: {"ack": false, "rejected": false, "hash_ok": true, "live_t": -100.0,
		"catchup_seen": true, "caught": true, "caught_t": -100.0, "deadline": 0.0}})
	var saved_sess = Net.session
	Net.session = null
	m6.set("_now", 2.0)
	m6.call("_host_tick", 0.1)
	Net.session = saved_sess
	_check("MGR.host_timeout_fallback_disable", not bool(m6.get("_host_rp_on")) and int(fh5.gate_calls) >= 1
		and int((m6.get("stats") as Dictionary).get("reject", 0)) >= 1,
		"rp_on=%s gate=%d reject=%d" % [str(m6.get("_host_rp_on")), int(fh5.gate_calls), int((m6.get("stats") as Dictionary).get("reject", 0))])
	var gi4: Dictionary = m6.call("gate_info")
	_check("MGR.host_gate_off_after_disable", not bool(gi4.get("host_on", true)) and not bool(gi4.get("host_rp_on", true)))

	# 房主正常状态：设置快照字典与哈希稳定
	var fh4 := FakeHost.new()
	var m4 = mscr.new()
	m4.call("setup", fh4, api)
	m4.set("role_override", 1)
	m4.call("on_match_started")
	var sd: Dictionary = m4.call("mp_settings_dict")
	_check("MGR.host_settings_dict", int(sd.get("proto", 0)) == 4 and str(sd.get("version", "")) == "2.10.0"
		and bool(sd.get("rp_on", false)) and str(sd.get("json", "")).contains("difficulty"), str(sd.keys()))


func _test_gate_isolation() -> void:
	# 角色 0（单机/未知）：门控不启用联机
	var mscr = api.load_script("net/rp_net.gd")
	var fh := FakeHost.new()
	fh._active = true
	var m = mscr.new()
	m.call("setup", fh, api)
	m.set("role_override", 0)
	var gi: Dictionary = m.call("gate_info")
	_check("GATE.role0_off", int(gi.get("role", -1)) == 0 and not bool(gi.get("host_on", true)) and not bool(gi.get("client_on", true)))
	# 客户端未握手/握手失败：_rp_enabled 必须为 false（不显示、不结算）
	var real_mp = host.get("_mp")
	_check("GATE.main_mp_ready", real_mp != null)
	if real_mp != null:
		var saved_active = host.get("_active")
		var saved_diff = host.get("_difficulty")
		host.set("_active", true)
		host.set("_difficulty", "平衡")
		real_mp.set("role_override", 2)
		real_mp.set("_state", 1)
		var en_pending: bool = bool(host.call("_rp_enabled"))
		var sim_pending: bool = bool(host.call("_rp_sim_enabled"))
		real_mp.set("_state", 2)
		var en_on: bool = bool(host.call("_rp_enabled"))
		var sim_on: bool = bool(host.call("_rp_sim_enabled"))
		real_mp.set("_state", 3)
		var en_off: bool = bool(host.call("_rp_enabled"))
		real_mp.set("role_override", 1)
		var en_host: bool = bool(host.call("_rp_enabled"))
		var sim_host: bool = bool(host.call("_rp_sim_enabled"))
		real_mp.set("role_override", -1)
		real_mp.set("_state", 0)
		host.set("_active", saved_active)
		host.set("_difficulty", saved_diff)
		_check("GATE.client_pending_off", not en_pending and not sim_pending)
		_check("GATE.client_on_display_only", en_on and not sim_on)
		_check("GATE.client_mismatch_off", not en_off)
		_check("GATE.host_sim_on", en_host and sim_host)
		_check("GATE.solo_unaffected", not bool(host.call("_mp_is_client")) and int((host.call("realism_mp_status") as Dictionary).get("role", -1)) == 0)


func _test_crew_puppet() -> void:
	var gate = host.get("_crew")
	var cscr = gate.get("crew_refined_script") if gate != null else null
	_check("CREW.script_ready", cscr != null)
	if cscr == null:
		return
	var saved_active = gate.get("active")
	var saved_puppet = gate.get("puppet_active")
	gate.set("active", false)
	gate.set("puppet_active", true)
	var v = Vehicle.new()
	v.kind = 12
	var c = cscr.new()
	c.cr_net_puppet_setup(v, null)
	_check("CREW.puppet_slots", bool(c.get("cr_net_puppet")) and int(c.call("seats")) == 3 and c.call("cr_total_living") == 3,
		"slots=%s living=%d" % [str(c.get("cr_slot_n")), int(c.call("cr_total_living"))])
	var snap := {"slots": 3, "alive": 0b101, "killed": 1, "flags": 0,
		"members": [
			{"slot": 0, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
			{"slot": 1, "state": 1, "pre": 0, "stun": 3.5, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
			{"slot": -1, "state": 3, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0}]}
	c.cr_net_apply(snap)
	var rows: Array = c.call("cr_status_rows")
	_check("CREW.puppet_apply", c.call("cr_total_living") == 2 and c.call("cr_total_dead") == 1
		and int(c.call("cr_state_of_role", 1)) == 1 and str(rows[1].get("label", "")) == "昏迷 3.5s",
		"living=%d dead=%d rows=%s" % [int(c.call("cr_total_living")), int(c.call("cr_total_dead")), str(rows)])
	_check("CREW.puppet_eff", not bool(c.call("can_shoot")) and bool(c.call("can_drive")))
	# 客户端 puppet 不结算：命中/击杀/逃生/全损/原版位同步都不能改状态
	c.call("apply_hit", 1, 0, 50.0, 1.0)
	c.call("kill", 0, Vector3.ZERO, false, false)
	c.call("escape", Vector3.ZERO)
	c.call("lost_with_hull")
	c.call("net_apply", 3)
	var after_live: int = int(c.call("cr_total_living"))
	_check("CREW.puppet_no_sim", after_live == 2 and int(c.call("cr_state_of_role", 0)) == 0 and int(c.call("cr_state_of_role", 1)) == 1,
		"living=%d" % after_live)
	# 显示倒计时只减秒数，不改状态
	c.call("_cr_net_display_tick", 1.0)
	var rows2: Array = c.call("cr_status_rows")
	_check("CREW.puppet_display_tick", int(c.call("cr_state_of_role", 1)) == 1 and str(rows2[1].get("label", "")) == "昏迷 2.5s", str(rows2[1].get("label", "")))
	# 房主完整模式的快照函数可用（用于 host 侧导出）
	c.free()
	v.free()
	gate.set("active", saved_active)
	gate.set("puppet_active", saved_puppet)


func _test_apply_display() -> void:
	# 隔离：真实 koh1 已加载时临时按 ABSENT 跑（koh1 激活时的面板另由 KOH1.ui_rows 覆盖）
	var koh_b = host.get("_koh")
	var koh_fa_saved = null
	if koh_b != null:
		koh_fa_saved = koh_b.get("force_absent")
		koh_b.set("force_absent", true)
		koh_b.set("obj_override", null)
		koh_b.call("refresh")
	# ---- 载具/组件：客户端落地后绝对 hp、组件状态、故障行与颜色 ----
	var v = Vehicle.new()
	v.kind = 12
	v.set("hp", 195.0)
	var d := {"kind": 12, "hp": 333.5, "cap": 450.0, "flags": 1 | 2 | 32 | 64,
		"fire_t": 0.0, "optics_t": 0.0, "lay_yaw": 0.0, "era": 1, "ammo_fuse": 0.6,
		"tail": 0.0, "fire": 0.0, "heli_flags": 0,
		"comps": [{"i": 0, "hp": 95.0, "dead": false, "present": true, "charges": 0, "max_charges": 0},
			{"i": 7, "hp": 0.0, "dead": true, "present": true, "charges": 0, "max_charges": 0},
			{"i": 8, "hp": 60.0, "dead": false, "present": true, "charges": 0, "max_charges": 0}]}
	host.call("_mp_apply_veh_obj", v, d)
	var st: Dictionary = host.get("_veh").get(v.get_instance_id(), {})
	var rows: Array = host.call("realism_comp_rows_for_ui", v)
	var hull_txt := str(rows[0].get("text", "")) if rows.size() > 0 else ""
	_check("APPLY.veh_hp", _near(float(v.get("hp")), 333.5, 0.01) and _near(float(st.get("scale", 0.0)), 1.5, 0.001), "hp=%s scale=%s" % [str(v.get("hp")), str(st.get("scale"))])
	_check("APPLY.veh_faults", hull_txt.contains("334/450") and hull_txt.contains("故障：发动机/方向机/观瞄") and hull_txt.contains("弹药架"), hull_txt)
	var comps: Dictionary = st.get("comp", {})
	_check("APPLY.veh_comp_state", _near(float((comps["engine"] as Dictionary).get("hp", 0.0)), 95.0, 0.01)
		and bool((comps["optics"] as Dictionary).get("dead", false))
		and _near(float((comps["ammo_rack"] as Dictionary).get("hp", 0.0)), 60.0, 0.01)
		and int(st.get("era", -1)) == 1 and _near(float(st.get("ammo_fuse", 0.0)), 0.6, 0.01), str(st.get("era")))
	var era_row := ""
	for r in rows:
		if str(r.get("id", "")) == "era":
			era_row = str(r.get("text", ""))
	_check("APPLY.veh_era_row", era_row.contains("1/2"), era_row)
	host.get("_veh").erase(v.get_instance_id())
	v.free()

	# ---- 步兵：客户端落地后状态面板读到的就是房主结果 ----
	var s = FakeSoldier.new()
	s.downed = true
	add_child(s)
	var inf_d := {"wound": [12.3, 5.0, 0.0, 0.0], "stress": 63.5, "xp": 35.0,
		"aid_t": 0.0, "stab_t": 0.0, "faked": 0.0, "exec_t": 0.0, "scav_t": 0.0,
		"flags": 1 | 2, "cause": 0}
	host.call("_mp_apply_inf_obj", s, inf_d)
	var sid: int = s.get_instance_id()
	var rp: Dictionary = host.get("_rp").get(sid, {})
	var sp: Dictionary = host.get("_sol_p").get(sid, {})
	_check("APPLY.inf_state", _near(float(sp.get("bleed", 0.0)), 12.3, 0.01) and _near(float(sp.get("leg", 0.0)), 5.0, 0.01)
		and _near(float(rp.get("stress", 0.0)), 63.5, 0.01) and _near(float(rp.get("xp", 0.0)), 35.0, 0.01)
		and bool(rp.get("downed", false)) and bool(rp.get("stabilized", false)), str(rp.keys()))
	var lines: Array = host.call("realism_inf_status_lines", s)
	var joined := ""
	for ln in lines:
		joined += str(ln.get("text", "")) + "|"
	_check("APPLY.inf_ui", joined.contains("流血 12.3s") and joined.contains("腿伤 5.0s") and joined.contains("紧张")
		and joined.contains("经验 35（老兵）") and joined.contains("倒地：已自稳"), joined)
	# 状态位清除（被救起）后显示恢复站立
	inf_d["flags"] = 0
	s.downed = false
	inf_d["wound"] = [0.0, 0.0, 0.0, 0.0]
	inf_d["stress"] = 10.0
	host.call("_mp_apply_inf_obj", s, inf_d)
	var lines2: Array = host.call("realism_inf_status_lines", s)
	var joined2 := ""
	for ln in lines2:
		joined2 += str(ln.get("text", "")) + "|"
	_check("APPLY.inf_ui_cleared", joined2.contains("压力：10（镇定）") and joined2.contains("状态：站立"), joined2)
	host.get("_rp").erase(sid)
	host.get("_sol_p").erase(sid)
	s.queue_free()
	if koh_b != null:
		koh_b.set("force_absent", bool(koh_fa_saved) if koh_fa_saved != null else false)
		koh_b.call("refresh")


# ---------------------------------------------------------------------------
# v2.6.0：koh1（断肢模组）共存与只读联动
# ---------------------------------------------------------------------------

func _test_koh1() -> void:
	var bridge = host.get("_koh")
	_check("KOH1.bridge_ready", bridge != null)
	if bridge == null:
		return
	var saved_active = host.get("_active")
	var saved_diff = host.get("_difficulty")
	host.set("_active", true)
	host.set("_difficulty", "平衡")
	var mp = host.get("_mp")
	var saved_mp_role = -1
	if mp != null:
		saved_mp_role = int(mp.get("role_override"))
		mp.set("role_override", -1)
	# --- 1) 无 koh1：ABSENT（force_absent 模拟未加载 koh1；真实环境可能已加载 koh1）---
	bridge.set("obj_override", null)
	bridge.set("force_absent", true)
	bridge.call("refresh")
	_check("KOH1.absent_state", int(bridge.get("state")) == 0 and not bool(bridge.call("overlap_off"))
		and str(bridge.call("state_name")) == "KOH1_ABSENT")
	var hi0: Dictionary = bridge.call("handshake_info")
	_check("KOH1.handshake_fields", hi0.has("koh1_present") and hi0.has("koh1_active") and hi0.has("koh1_version")
		and hi0.has("koh1_api") and hi0.has("koh1_net_full") and not bool(hi0["koh1_active"])
		and str(hi0["koh1_version"]) == "" and int(hi0["koh1_api"]) == 0, str(hi0))
	# --- 2) root.meta["koh1"] 真实检测路径（先备份真实 koh1 的 meta，测完恢复）---
	var fk := FakeKoh1.new()
	fk.net_full = true
	var root_node = host.get_tree().root
	var had_meta: bool = root_node.has_meta(&"koh1")
	var saved_meta = root_node.get_meta(&"koh1", null) if had_meta else null
	root_node.set_meta(&"koh1", fk)
	bridge.set("obj_override", null)
	bridge.set("force_absent", false)
	bridge.call("refresh")
	var hi1: Dictionary = bridge.call("handshake_info")
	_check("KOH1.meta_detect_compat", int(bridge.get("state")) == 1 and bool(bridge.call("overlap_off"))
		and bool(bridge.call("compat")) and bool(bridge.get("present")) and str(bridge.get("version")) == "5.2.3"
		and int(bridge.get("api_ver")) == 1 and bool(bridge.get("net_full")) and bool(hi1["koh1_present"])
		and bool(hi1["koh1_active"]) and str(hi1["koh1_version"]) == "5.2.3" and int(hi1["koh1_api"]) == 1
		and bool(hi1["koh1_net_full"]), str(hi1))
	if had_meta:
		root_node.set_meta(&"koh1", saved_meta)
	else:
		root_node.remove_meta(&"koh1")
	# --- 3) 三态：API/版本/启用开关/更高版本 ---
	bridge.set("obj_override", fk)
	fk.api = 9
	bridge.call("refresh")
	_check("KOH1.unsupported_api", int(bridge.get("state")) == 2 and bool(bridge.call("overlap_off"))
		and str(bridge.call("state_name")) == "KOH1_UNSUPPORTED")
	var hi_u: Dictionary = bridge.call("handshake_info")
	_check("KOH1.unsupported_fields", bool(hi_u["koh1_present"]) and bool(hi_u["koh1_active"])
		and int(hi_u["koh1_api"]) == 9, str(hi_u))
	fk.api = 1
	fk.ver = "5.1.0"
	bridge.call("refresh")
	_check("KOH1.unsupported_old_version", int(bridge.get("state")) == 2)
	fk.ver = "5.3.0"
	bridge.call("refresh")
	_check("KOH1.compat_higher_version", int(bridge.get("state")) == 1 and str(bridge.get("version")) == "5.3.0")
	fk.ver = "5.2.3"
	fk.enabled = false
	bridge.call("refresh")
	_check("KOH1.disabled_cfg_absent", int(bridge.get("state")) == 0 and bool(bridge.get("present"))
		and not bool(bridge.call("active")) and not bool(bridge.call("overlap_off")))
	fk.enabled = true
	bridge.call("refresh")
	_check("KOH1.switch_back_compat", int(bridge.get("state")) == 1)

	# --- 4) 让位：不写 koh1 拥有的属性 ---
	fk.incap = {}
	fk.triage = {}
	fk.med = {}
	var s = FakeSoldier.new()
	add_child(s)
	var sid: int = s.get_instance_id()
	s.aim_spread = 1.0
	s.hit_limp = 0.0
	host.get("_sol_p")[sid] = {"bleed": 0.0, "leg": 0.0, "arm": 25.0, "head": 0.0, "sup": 3.0, "sup_k": 1.6, "aim0": 1.0, "limp0": 0.0}
	host.call("_rp_refresh_aim", s, sid)
	_check("KOH1.no_write_aim_spread", _near(float(s.aim_spread), 1.0, 0.0001) and _near(float(s.hit_limp), 0.0, 0.0001),
		"aim=%.3f" % float(s.aim_spread))
	# _sol_effects：随机部位/流血停用，只保留纯 suppression（原版属性）
	host.get("_sol_p").erase(sid)
	s.suppression = 0.0
	var bleed_seen := 0.0
	var arm_seen := 0.0
	var limp_seen := 0.0
	for i in 40:
		host.call("_sol_effects", s, sid, 80.0)
		var pp: Dictionary = host.get("_sol_p").get(sid, {})
		bleed_seen = maxf(bleed_seen, float(pp.get("bleed", 0.0)))
		arm_seen = maxf(arm_seen, float(pp.get("arm", 0.0)))
		limp_seen = maxf(limp_seen, float(s.hit_limp))
	var pp_end: Dictionary = host.get("_sol_p").get(sid, {})
	_check("KOH1.sol_effects_no_parts", _near(bleed_seen, 0.0, 0.0001) and _near(arm_seen, 0.0, 0.0001)
		and _near(limp_seen, 0.0, 0.0001) and _near(float(s.aim_spread), 1.0, 0.0001)
		and _near(float(s.stagger), 0.0, 0.0001) and float(pp_end.get("sup", 0.0)) > 0.0 and float(s.suppression) > 0.0,
		"bleed=%.2f arm=%.2f limp=%.2f sup=%.2f supp=%.2f" % [bleed_seen, arm_seen, limp_seen,
			float(pp_end.get("sup", 0.0)), float(s.suppression)])
	# _sol_tick：不推进流血计时、不调 _go_down、不写 hit_limp
	var p_tick := {"bleed": 0.5, "leg": 5.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": null, "limp0": null}
	host.get("_sol_p")[sid] = p_tick
	host.call("_sol_tick", s, sid, 1.0)
	_check("KOH1.sol_tick_no_bleed_down", _near(float(p_tick.get("bleed", 9.0)), 0.0, 0.0001)
		and _near(float(p_tick.get("leg", 9.0)), 0.0, 0.0001) and int(s.godown_calls) == 0
		and _near(float(s.hit_limp), 0.0, 0.0001) and not s.downed)
	# _rp_clear_all / _sol_restore：不恢复/不写 aim_spread/hit_limp/stagger_t
	s.aim_spread = 1.25
	s.hit_limp = 0.62
	s.hit_limp_leg = 1
	s.stagger_t = 1.6
	host.get("_sol_p")[sid] = {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 0.5, "limp0": 0.3}
	host.get("_rp")[sid] = {"stress": 10.0}
	host.call("_rp_clear_all")
	_check("KOH1.clear_no_restore", _near(float(s.aim_spread), 1.25, 0.0001) and _near(float(s.hit_limp), 0.62, 0.0001)
		and _near(float(s.hit_limp_leg), 1.0, 0.0001) and _near(float(s.stagger_t), 1.6, 0.0001)
		and (host.get("_sol_p") as Dictionary).is_empty() and (host.get("_rp") as Dictionary).is_empty())
	host.get("_sol_p")[sid] = {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 0.5, "limp0": 0.3}
	host.get("_rp")[sid] = {"stress": 10.0}
	host.call("_sol_restore", s)
	_check("KOH1.sol_restore_no_write", _near(float(s.aim_spread), 1.25, 0.0001) and _near(float(s.hit_limp), 0.62, 0.0001)
		and not (host.get("_sol_p") as Dictionary).has(sid))

	# --- 5) inf_selfaid 让位：清醒自救 / 倒地自稳 / 流血死亡窗口 / 爬行限速 ---
	s.aim_spread = 1.0
	s.hit_limp = 0.0
	s.dead = false
	s.downed = false
	s.being_healed = false
	s.suppression = 0.0
	s.downed_t = 0.0
	s.crawling = false
	host.get("_sol_p")[sid] = {"bleed": 10.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": null, "limp0": null}
	var r: Dictionary = host.call("_rp_ensure", sid, s)
	r["pos"] = Vector3.ZERO
	r["last_pos"] = Vector3.ZERO
	r["team"] = 0
	r["enemy12"] = 0
	r["enemy8"] = 0
	r["leader8"] = 0
	r["stress"] = 0.0
	r["no_dmg_t"] = 10.0
	r["exec_cand"] = 0
	r["scav_cand"] = 0
	r["exec_target"] = 0
	r["exec_t"] = 0.0
	host.call("_rp_tick_one", s, [s], [s], false, 30.0)
	_check("KOH1.selfaid_disabled", _near(float(r.get("aid_t", 0.0)), 0.0, 0.0001)
		and _near(float((host.get("_sol_p").get(sid, {}) as Dictionary).get("bleed", 0.0)), 10.0, 0.0001),
		"aid_t=%.2f bleed=%.2f" % [float(r.get("aid_t", 0.0)), float((host.get("_sol_p").get(sid, {}) as Dictionary).get("bleed", 0.0))])
	s.downed = true
	s.downed_t = 25.0
	r["downed"] = true
	r["stabilized"] = false
	r["selfstab_used"] = false
	r["stab_t"] = 0.0
	r["no_dmg_t"] = 10.0
	r["enemy12"] = 0
	host.call("_rp_tick_one", s, [s], [s], false, 30.0)
	_check("KOH1.selfstab_disabled", not bool(r.get("stabilized", false)) and _near(float(r.get("stab_t", 0.0)), 0.0, 0.0001)
		and _near(float(s.downed_t), 25.0, 0.0001) and int(s.die_calls) == 0, "downed_t=%.1f" % float(s.downed_t))

	# --- 6) 处决：koh1 医疗/后送流程中的目标不抢杀；普通倒地敌人仍可处决 ---
	s.downed = false
	s.downed_t = 0.0
	r["downed"] = false
	r["stabilized"] = false
	r["exec_target"] = 0
	r["exec_t"] = 0.0
	r["exec_cd"] = 0.0
	r["exec_cand"] = 0
	r["last_hp"] = float(s.hp)
	var ex = FakeSoldier.new()
	add_child(ex)
	ex.global_position = Vector3(0.5, 0, 0)
	ex.team = 1
	ex.downed = true
	var eid: int = ex.get_instance_id()
	host.call("_rp_ensure", eid, ex)
	r["exec_cand"] = eid
	fk.incap = {eid: {"downed": true, "incapacitated": true, "evac_tier": 3, "arms_lost": 0, "legs_lost": 1, "evac_state": "evac"}}
	host.call("_rp_tick_one", s, [s, ex], [s, ex], false, 3.0)
	_check("KOH1.exec_skips_med_flow", int(ex.die_calls) == 0 and not ex.dead and _near(float(r.get("exec_t", 0.0)), 0.0, 0.0001)
		and int(r.get("exec_target", 0)) == 0)
	fk.incap[eid]["evac_state"] = "none"
	fk.triage = {}
	fk.med = {}
	r["exec_cand"] = eid
	r["exec_cd"] = 0.0
	r["last_hp"] = float(s.hp)
	host.call("_rp_tick_one", s, [s, ex], [s, ex], false, 3.0)
	var exr: Dictionary = host.get("_rp").get(eid, {})
	_check("KOH1.exec_plain_downed_ok", int(ex.die_calls) == 1 and bool(ex.dead) and str(exr.get("death_cause", "")) == "处决",
		"die=%d cause=%s" % [int(ex.die_calls), str(exr.get("death_cause", ""))])

	# --- 7) 投降/装死：koh1 已接管单位不被抢控制；普通高压力士兵仍投降 ---
	s.downed = false
	s.surrendered = false
	s.surrender_calls = 0
	s.aiming = false
	r["exec_cand"] = 0
	r["exec_target"] = 0
	r["scav_cand"] = 0
	r["brk_t"] = 2.9
	r["faked"] = 0.0
	r["faked_used"] = false
	r["stress"] = 95.0
	r["enemy8"] = 1
	r["leader8"] = 0
	fk.incap = {sid: {"downed": true, "incapacitated": true, "evac_state": "admitted", "evac_tier": 2}}
	host.call("_rp_tick_one", s, [s], [s], false, 0.2)
	_check("KOH1.surrender_skips_taken", int(s.surrender_calls) == 0 and not s.surrendered and _near(float(r.get("brk_t", 0.0)), 0.0, 0.0001))
	fk.incap = {}
	host.call("_rp_tick_one", s, [s], [s], false, 3.2)
	_check("KOH1.surrender_plain_ok", int(s.surrender_calls) == 1 and s.surrendered)

	# --- 8) 伤情→压力：tier / 断肢 / 分诊 / 医疗后送停止 ---
	var s2 = FakeSoldier.new()
	add_child(s2)
	var id2: int = s2.get_instance_id()
	fk.incap = {id2: {"evac_tier": 1, "arms_lost": 0, "legs_lost": 0, "evac_state": "", "downed": false}}
	var rt1: float = float(bridge.call("injury_stress_rate", s2, id2))
	fk.incap[id2]["evac_tier"] = 2
	var rt2: float = float(bridge.call("injury_stress_rate", s2, id2))
	fk.incap[id2]["evac_tier"] = 3
	var rt3: float = float(bridge.call("injury_stress_rate", s2, id2))
	_check("KOH1.stress_tier_rates", _near(rt1, 0.5, 0.001) and _near(rt2, 1.0, 0.001) and _near(rt3, 1.5, 0.001),
		"%.2f/%.2f/%.2f" % [rt1, rt2, rt3])
	fk.incap[id2]["arms_lost"] = 1
	var rt4: float = float(bridge.call("injury_stress_rate", s2, id2))
	_check("KOH1.stress_limb_add", _near(rt4, 2.0, 0.001), "%.2f" % rt4)
	fk.incap[id2]["arms_lost"] = 0
	fk.triage = {id2: {"need": "surgery", "tier": 3, "evac_state": ""}}
	var rt5: float = float(bridge.call("injury_stress_rate", s2, id2))
	fk.triage = {id2: {"need": "rehab", "tier": 3, "evac_state": ""}}
	var rt6: float = float(bridge.call("injury_stress_rate", s2, id2))
	_check("KOH1.stress_triage", _near(rt5, 2.0, 0.001) and _near(rt6, 1.7, 0.001), "%.2f/%.2f" % [rt5, rt6])
	fk.triage = {}
	fk.incap[id2]["evac_state"] = "evac"
	var rt7: float = float(bridge.call("injury_stress_rate", s2, id2))
	fk.incap[id2]["evac_state"] = "admitted"
	var rt8: float = float(bridge.call("injury_stress_rate", s2, id2))
	fk.incap[id2]["evac_state"] = ""
	s2.being_healed = true
	var rt9: float = float(bridge.call("injury_stress_rate", s2, id2))
	s2.being_healed = false
	fk.med = {id2: {"lines": ["留院治疗中 12s"], "warn": true}}
	var rt10: float = float(bridge.call("injury_stress_rate", s2, id2))
	_check("KOH1.stress_stops_in_care", _near(rt7, 0.0, 0.0001) and _near(rt8, 0.0, 0.0001)
		and _near(rt9, 0.0, 0.0001) and _near(rt10, 0.0, 0.0001), "%.2f/%.2f/%.2f/%.2f" % [rt7, rt8, rt9, rt10])
	fk.med = {}

	# --- 9) _rp_spatial 实际加压力：新人 ×1.0 / 精英 ×0.75（老兵倍率作用于新来源）---
	fk.incap = {id2: {"evac_tier": 3, "arms_lost": 1, "legs_lost": 0, "evac_state": "", "downed": false}}
	fk.triage = {id2: {"need": "surgery"}}
	var r2d: Dictionary = host.call("_rp_ensure", id2, s2)
	r2d["team"] = 0
	r2d["pos"] = Vector3(50, 0, 0)
	r2d["leader"] = false
	r2d["stress"] = 0.0
	r2d["xp"] = 0.0
	r2d["calm_t"] = 0.0
	r2d["death_t"] = 99.0
	r2d["faked_used"] = false
	host.get("_sol_p").erase(id2)
	host.call("_rp_spatial", [s2], [], 1.0, false)
	var st_new: float = float(r2d.get("stress", 0.0))
	r2d["stress"] = 0.0
	r2d["xp"] = 80.0
	host.call("_rp_spatial", [s2], [], 1.0, false)
	var st_elite: float = float(r2d.get("stress", 0.0))
	_check("KOH1.stress_spatial_apply", _near(st_new, 2.5, 0.01) and _near(st_elite, 2.5 * 0.75, 0.01),
		"new=%.3f elite=%.3f" % [st_new, st_elite])
	# 高伤情单位更快到达 90 阈值并投降（普通士兵、8m 内有敌人、无班长）
	r2d["xp"] = 0.0
	r2d["stress"] = 0.0
	r2d["faked_used"] = false
	s2.surrendered = false
	s2.surrender_calls = 0
	s2.downed = false
	s2.being_healed = false
	r2d["exec_cand"] = 0
	r2d["scav_cand"] = 0
	r2d["pos"] = Vector3(50, 0, 0)
	r2d["last_pos"] = Vector3(50, 0, 0)
	for i in 40:
		host.call("_rp_spatial", [s2], [], 1.0, false)
	var st_after: float = float(r2d.get("stress", 0.0))
	r2d["enemy8"] = 1
	r2d["leader8"] = 0
	r2d["brk_t"] = 0.0
	r2d["faked"] = 0.0
	host.call("_rp_tick_one", s2, [s2], [s2], false, 3.1)
	_check("KOH1.injury_stress_to_surrender", st_after >= 90.0 and int(s2.surrender_calls) == 1 and s2.surrendered
		and bool(r2d.get("surrendered", false)), "stress=%.1f calls=%d" % [st_after, int(s2.surrender_calls)])

	# --- 10) 无 koh1 不加伤情压力；inf_psych 关闭不加 ---
	bridge.set("obj_override", null)
	bridge.set("force_absent", true)
	bridge.call("refresh")
	r2d["stress"] = 0.0
	host.call("_rp_spatial", [s2], [], 1.0, false)
	_check("KOH1.no_koh_no_injury_stress", int(bridge.get("state")) == 0 and _near(float(r2d.get("stress", 0.0)), 0.0, 0.0001))
	bridge.set("force_absent", false)
	bridge.set("obj_override", fk)
	bridge.call("refresh")
	var saved_psych = api.get_setting("inf_psych", true)
	api.set_setting("inf_psych", false)
	r2d["stress"] = 0.0
	host.call("_rp_spatial", [s2], [], 1.0, false)
	var st_psych_off: float = float(r2d.get("stress", 0.0))
	api.set_setting("inf_psych", saved_psych)
	_check("KOH1.psych_off_no_injury_stress", _near(st_psych_off, 0.0, 0.0001), "%.2f" % st_psych_off)

	# --- 11) 客户端：不本地推断伤情压力；koh1 未同步时 UI 显示未同步 ---
	if mp != null:
		mp.set("role_override", 2)
		var cr: float = float(bridge.call("injury_stress_rate", s2, id2))
		fk.net_full = false
		bridge.call("refresh")
		var unsync: String = str(bridge.call("status_line", s2))
		mp.set("role_override", -1)
		fk.net_full = true
		bridge.call("refresh")
		_check("KOH1.client_no_local_injury_stress", _near(cr, 0.0, 0.0001))
		_check("KOH1.ui_client_unsynced", unsync == "KOH1：未同步（以房主为准）", unsync)

	# --- 12) 面板：koh1 激活 → koh1 多行块（v2.10.1：不再追加“伤势/状态：由断肢接管”固定行）；无 koh1 → 无 KOH1 行 ---
	fk.incap = {id2: {"evac_tier": 3, "arms_lost": 0, "legs_lost": 1, "downed": false, "incapacitated": false,
		"evac_state": "evac", "requires_stretcher": true}}
	fk.triage = {id2: {"need": "surgery", "tier": 3, "evac_state": "evac"}}
	fk.med = {id2: {"lines": ["左腿已断 · 出血0.7", "前往 野战医院 35m"], "warn": true}}
	s2.downed = false
	s2.being_healed = false
	r2d["stress"] = 40.0
	r2d["xp"] = 35.0
	var lines3: Array = host.call("realism_inf_status_lines", s2)
	var j3 := ""
	for ln in lines3:
		j3 += str(ln.get("text", "")) + "|"
	# v2.10.1：koh1 接管时隐藏多余固定行（伤势/状态：由断肢接管），保留 koh1 动态行 + 压力/老兵 → 5 koh 行 + 2 = 7
	_check("KOH1.ui_rows", lines3.size() == 7 and lines3.size() <= 16
		and not j3.contains("伤势：由断肢接管") and not j3.contains("状态：由断肢接管")
		and j3.contains("断肢：左腿已断 · 出血0.7")
		and j3.contains("前往 野战医院 35m") and j3.contains("行动：需担架 ｜ 断腿1")
		and j3.contains("后送：危重后送") and j3.contains("evac")
		and j3.contains("分诊：外科/医院") and j3.contains("tier=3")
		and j3.contains("压力：") and j3.contains("老兵："), j3)
	# v2.9.0：旧 status_line 仍兼容（房主/单行）
	var legacy3: String = str(bridge.call("status_line", s2))
	_check("KOH1.ui_legacy_line", legacy3.begins_with("KOH1：") and legacy3.contains("分诊:surgery")
		and legacy3.contains("前往 野战医院 35m"), legacy3)
	bridge.set("obj_override", null)
	bridge.set("force_absent", true)
	bridge.call("refresh")
	var lines4: Array = host.call("realism_inf_status_lines", s2)
	var j4 := ""
	for ln in lines4:
		j4 += str(ln.get("text", "")) + "|"
	_check("KOH1.ui_rows_absent", lines4.size() == 4 and not j4.contains("KOH1：") and not j4.contains("由断肢接管"), j4)

	# --- 13) 关闭/退出 koh1：恢复完整物理层并重新采样基线 ---
	bridge.set("force_absent", false)
	bridge.set("obj_override", fk)
	bridge.call("refresh")
	_check("KOH1.resume_compat_again", int(bridge.get("state")) == 1)
	host.get("_sol_p")[id2] = {"bleed": 0.0, "leg": 0.0, "arm": 25.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": null, "limp0": null}
	s2.aim_spread = 1.3
	s2.hit_limp = 0.62
	bridge.set("obj_override", null)
	bridge.set("force_absent", true)
	bridge.call("refresh")
	_check("KOH1.resume_absent", int(bridge.get("state")) == 0)
	host.call("_rp_refresh_aim", s2, id2)
	var p_res: Dictionary = host.get("_sol_p").get(id2, {})
	var base_ok: bool = _near(float(p_res.get("aim0", 0.0)), 1.3, 0.001) and _near(float(p_res.get("limp0", 0.0)), 0.62, 0.001)
	# 恢复完整物理层：臂伤再次作用于瞄准散布（以新基线 1.3 × 1.5 = 1.95），_sol_restore 重新写回 limp0
	p_res["arm"] = 25.0
	host.call("_rp_refresh_aim", s2, id2)
	var aim_back: bool = _near(float(s2.aim_spread), 1.3 * 1.5, 0.001)
	s2.hit_limp = 0.0
	host.call("_sol_restore", s2)
	var limp_back: bool = _near(float(s2.hit_limp), 0.62, 0.001)
	_check("KOH1.resume_baseline_resampled", base_ok and aim_back and limp_back,
		"aim=%.3f aim0=%s limp0=%s limp=%.3f" % [float(s2.aim_spread), str(p_res.get("aim0")), str(p_res.get("limp0")), float(s2.hit_limp)])

	# 清理
	for d in [host.get("_sol_p"), host.get("_rp"), host.get("_rp_prev")]:
		if d is Dictionary:
			(d as Dictionary).erase(sid)
			(d as Dictionary).erase(id2)
			(d as Dictionary).erase(eid)
	s.free()
	ex.free()
	s2.free()
	bridge.set("obj_override", null)
	bridge.set("force_absent", false)
	bridge.call("refresh")
	if mp != null:
		mp.set("role_override", saved_mp_role)
	host.set("_active", saved_active)
	host.set("_difficulty", saved_diff)


func _test_mp_koh1() -> void:
	var mscr = api.load_script("net/rp_net.gd")
	if mscr == null:
		_check("MPKOH.script", false)
		return
	var d_off := {"koh1_active": false, "koh1_version": ""}
	var d_on := {"koh1_active": true, "koh1_version": "5.2.3"}
	_check("PROTO.koh1_in_hash", int(proto.call("settings_hash", d_off)) != int(proto.call("settings_hash", d_on)))
	var ki_a := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": true}
	# --- 客户端：房主 koh1 激活而本端未启用 → 停用 + 提示 ---
	var fhc := FakeHost.new()
	fhc.hash_v = 4242
	fhc.koh_info = {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}
	var mc = mscr.new()
	mc.call("setup", fhc, api)
	mc.set("role_override", 2)
	mc.call("on_match_started")
	var hk := {"proto": 4, "version": "2.10.0", "seq": 0, "rp_on": true, "hash": 4242,
		"json": JSON.stringify({"difficulty": "平衡", "armor_scale": 1.6, "koh1_present": true, "koh1_active": true,
			"koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": false})}
	mc.call("mp_client_hello", hk)
	var gik: Dictionary = mc.call("gate_info")
	_check("MGR.client_koh1_mismatch_off", not bool(gik.get("client_on", true)) and int(gik.get("client_state", 0)) == 3
		and fhc.toasts.size() >= 1 and str(fhc.toasts[0]).contains("koh1"), str(fhc.toasts))
	# --- 客户端：双方 koh1 一致 → 通过 ---
	var fhc2 := FakeHost.new()
	fhc2.hash_v = 4242
	fhc2.koh_info = {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": false}
	var mc2 = mscr.new()
	mc2.call("setup", fhc2, api)
	mc2.set("role_override", 2)
	mc2.call("on_match_started")
	mc2.call("mp_client_hello", hk)
	var gik2: Dictionary = mc2.call("gate_info")
	_check("MGR.client_koh1_ok", bool(gik2.get("client_on", false)) and int(fhc2.applied.size()) == 1
		and bool(fhc2.applied[0][1]), str(gik2))
	# 设置更新里 koh1 版本变化 → 客户端停用
	var hk2 := hk.duplicate(true)
	hk2["seq"] = 1
	hk2["json"] = JSON.stringify({"difficulty": "平衡", "koh1_present": true, "koh1_active": true,
		"koh1_version": "5.2.4", "koh1_api": 1, "koh1_net_full": false})
	mc2.call("mp_client_settings", hk2)
	var gik3: Dictionary = mc2.call("gate_info")
	_check("MGR.client_koh1_update_mismatch_off", not bool(gik3.get("client_on", true)) and int(gik3.get("client_state", 0)) == 3)

	# --- 房主：ACK 附带 koh1 字段，不一致拒绝 / 一致通过 ---
	var fhk := FakeHost.new()
	fhk.koh_info = ki_a.duplicate(true)
	var mk = mscr.new()
	mk.call("setup", fhk, api)
	mk.set("role_override", 1)
	mk.call("on_match_started")
	var fsk := FakeSession.new()
	fsk.clients = {30: {"stage": 4, "name": "K30", "catchup_t": 1}, 31: {"stage": 4, "name": "K31", "catchup_t": 1}}
	mk.set("_session_override", fsk)
	mk.set("_now", 0.0)
	mk.call("_host_tick", 0.1)
	var badk := {"koh1_present": true, "koh1_active": true, "koh1_version": "5.2.4", "koh1_api": 1, "koh1_net_full": false}
	mk.call("_on_msg", 30, _ack_buf_koh("2.10.0", badk))
	var hck: Dictionary = mk.get("_host_clients")
	_check("MGR.host_ack_koh1_mismatch_reject", bool(hck[30]["rejected"]) and fsk.rejected.size() == 1
		and str(fsk.rejected[0][1]).contains("koh1 版本不一致"), str(fsk.rejected))
	mk.call("_on_msg", 31, _ack_buf_koh("2.10.0", ki_a))
	_check("MGR.host_ack_koh1_ok", bool(hck[31]["ack"]) and not bool(hck[31]["rejected"]) and fsk.rejected.size() == 1)
	# 房主未启用 koh1 而客户端启用 → 拒绝
	fhk.koh_info = {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}
	fsk.clients[32] = {"stage": 4, "name": "K32", "catchup_t": 1}
	mk.set("_now", 1.0)
	mk.call("_host_tick", 0.1)
	mk.call("_on_msg", 32, _ack_buf_koh("2.10.0", ki_a))
	_check("MGR.host_ack_koh1_active_mismatch_reject", bool(hck[32]["rejected"]) and fsk.rejected.size() == 2
		and str(fsk.rejected[1][1]).contains("启用状态不一致"), str(fsk.rejected))
	# 设置快照包含 koh1 字段（参与哈希）
	fhk.koh_info = ki_a.duplicate(true)
	fhk.settings_v = {"difficulty": "平衡", "koh1_present": true, "koh1_active": true,
		"koh1_version": "5.2.3", "koh1_api": 1, "koh1_net_full": true}
	var sdk: Dictionary = mk.call("mp_settings_dict")
	var jk := str(sdk.get("json", ""))
	_check("MGR.host_settings_koh1_fields", jk.contains("koh1_active") and jk.contains("koh1_present")
		and jk.contains("koh1_version") and jk.contains("koh1_api") and jk.contains("koh1_net_full")
		and int(sdk.get("proto", 0)) == 4, jk.substr(0, 160))
	# 真实 main.gd 的设置快照也带 koh1 字段
	var sd_real: Dictionary = host.call("realism_mp_settings_dict")
	var khr: Dictionary = host.call("realism_koh_handshake_info")
	_check("MPKOH.main_settings_fields", sd_real.has("koh1_present") and sd_real.has("koh1_active")
		and sd_real.has("koh1_version") and sd_real.has("koh1_api") and sd_real.has("koh1_net_full")
		and khr.has("koh1_active"), str(khr))


# ---------------------------------------------------------------------------
# v2.7.0：步兵全量（独立物理伤情 / 真实创伤可选档 / 急救链 / 士气 / 指挥 / 载具卡 / 联机扩展）
# ---------------------------------------------------------------------------

func _test_inf_full() -> void:
	var bridge = host.get("_koh")
	var mp = host.get("_mp")
	var saved_active = host.get("_active")
	var saved_diff = host.get("_difficulty")
	var saved_mp_role = -1
	if mp != null:
		saved_mp_role = int(mp.get("role_override"))
		mp.set("role_override", -1)
	host.set("_active", true)
	host.set("_difficulty", "平衡")
	var saved_tr = api.get_setting("inf_trauma", true)
	var saved_trr = api.get_setting("inf_trauma_real", false)
	var saved_aid = api.get_setting("inf_aidchain", true)
	var saved_mor = api.get_setting("inf_morale", true)
	var saved_cmd = api.get_setting("inf_command", true)
	var saved_psy = api.get_setting("inf_psych", true)
	api.set_setting("inf_trauma", true)
	api.set_setting("inf_trauma_real", false)
	api.set_setting("inf_aidchain", true)
	api.set_setting("inf_morale", true)
	api.set_setting("inf_command", true)
	api.set_setting("inf_psych", true)
	# ---- koh1 v5.3.4 兼容（三态/握手字段）----
	var fk = FakeKoh1.new()
	fk.ver = "5.3.4"
	bridge.set("force_absent", false)
	bridge.set("obj_override", fk)
	bridge.call("refresh")
	var hi534: Dictionary = bridge.call("handshake_info")
	_check("KOH1.compat_534", int(bridge.get("state")) == 1 and str(bridge.get("version")) == "5.3.4"
		and str(hi534.get("koh1_version", "")) == "5.3.4" and int(hi534.get("koh1_api", 0)) == 1, str(hi534))
	bridge.set("obj_override", null)
	bridge.set("force_absent", true)
	bridge.call("refresh")
	_check("KOH1.absent_for_inf", int(bridge.get("state")) == 0 and bool(host.call("_trauma_on")))
	# ---- 设置注册/默认值/联机同步键 ----
	var sync_keys: Array = host.get("MP_SYNC_KEYS")
	var sync_ok := true
	for k in ["inf_trauma", "inf_trauma_real", "inf_aidchain", "inf_morale", "inf_command"]:
		if not sync_keys.has(k):
			sync_ok = false
	var sd: Dictionary = host.call("realism_mp_settings_dict")
	_check("SETTINGS.inf_new_keys", sync_ok and sd.has("inf_trauma") and sd.has("inf_morale") and sd.has("inf_command")
		and bool(sd.get("inf_trauma", false)) and not bool(sd.get("inf_trauma_real", true)) and bool(sd.get("inf_aidchain", false))
		and bool(sd.get("inf_morale", false)) and bool(sd.get("inf_command", false)), "sync_keys=%d" % sync_keys.size())
	# ---- v2.10.1：ui_font_scale 为纯客户端视觉设置——不进入 MP_SYNC_KEYS / 房主设置快照 / 握手哈希 ----
	var saved_fs = api.get_setting("ui_font_scale", 1.0)
	var sd_fs: Dictionary = host.call("realism_mp_settings_dict")
	var h_fs0: int = int(proto.call("settings_hash", sd_fs))
	api.set_setting("ui_font_scale", 1.25)
	var sd_fs2: Dictionary = host.call("realism_mp_settings_dict")
	var h_fs1: int = int(proto.call("settings_hash", sd_fs2))
	api.set_setting("ui_font_scale", saved_fs)
	_check("SETTINGS.ui_font_scale_client_local",
		not sync_keys.has("ui_font_scale") and not sd_fs.has("ui_font_scale") and not sd_fs2.has("ui_font_scale")
		and not (proto.get("SYNC_KEYS") as Array).has("ui_font_scale") and h_fs0 == h_fs1,
		"hash=%s/%s sync_keys=%d" % [str(h_fs0), str(h_fs1), sync_keys.size()])

	# ---- 独立物理伤情：疼痛/休克/瞄准/自救时间 ----
	var s1 = FakeSoldier.new()
	add_child(s1)
	var id1: int = s1.get_instance_id()
	var p1 := {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 1.0, "limp0": 0.0}
	host.get("_sol_p")[id1] = p1
	var r1: Dictionary = host.call("_rp_ensure", id1, s1)
	r1["pos"] = Vector3.ZERO
	r1["last_pos"] = Vector3.ZERO
	r1["team"] = 0
	r1["squad"] = 0
	r1["last_hp"] = float(s1.hp)
	r1["exec_cand"] = 0
	r1["scav_cand"] = 0
	host.call("_trauma_apply_damage", s1, id1, p1, 50.0)
	_check("TRAUMA.pain_shock_add", _near(float(p1.get("pain", 0.0)), 20.0, 0.01) and _near(float(p1.get("shock", 0.0)), 25.0, 0.01),
		"pain=%.1f shock=%.1f" % [float(p1.get("pain", 0.0)), float(p1.get("shock", 0.0))])
	host.call("_rp_refresh_aim", s1, id1)
	_check("TRAUMA.pain_aim", _near(float(s1.aim_spread), 1.0 + 20.0 / 300.0, 0.001), "aim=%.4f" % float(s1.aim_spread))
	_check("TRAUMA.pain_selfaid_time", _near(float(host.call("_rp_selfaid_time", r1, false, p1)), 8.6, 0.11),
		"t=%.2f" % float(host.call("_rp_selfaid_time", r1, false, p1)))
	p1["shock"] = 65.0
	host.call("_trauma_tick_soldier", s1, id1, p1, r1, 0.0)
	var lock_hi: bool = bool(p1.get("shock_lock", false))
	p1["shock"] = 25.0
	host.call("_trauma_tick_soldier", s1, id1, p1, r1, 0.0)
	_check("TRAUMA.shock_lock_hysteresis", lock_hi and not bool(p1.get("shock_lock", true)))
	p1["shock"] = 70.0
	p1["shock_lock"] = true
	p1["pain"] = 0.0
	host.call("_rp_refresh_aim", s1, id1)
	_check("TRAUMA.shock_aim_mul", _near(float(s1.aim_spread), 1.15, 0.001), "aim=%.3f" % float(s1.aim_spread))
	p1["shock"] = 70.0
	p1["shock_lock"] = true
	p1["bleed"] = 10.0
	p1["pain"] = 0.0
	r1["aid_t"] = 0.0
	host.call("_rp_tick_one", s1, [s1], [s1], false, 5.0)
	_check("TRAUMA.shock_pauses_selfaid", _near(float(r1.get("aid_t", 0.0)), 0.0, 0.0001) and _near(float(p1.get("bleed", 0.0)), 10.0, 0.001))
	p1["shock"] = 0.0
	p1["shock_lock"] = false
	p1["pain"] = 30.0
	p1["bleed"] = 10.0
	p1["crush_t"] = 0.0
	p1["fracture_t"] = 0.0
	p1["buddy"] = false
	r1["aid_t"] = 0.0
	r1["last_hp"] = float(s1.hp)
	host.call("_rp_tick_one", s1, [s1], [s1], false, 5.0)
	var aid_mid: float = float(r1.get("aid_t", 0.0))
	host.call("_rp_tick_one", s1, [s1], [s1], false, 4.5)
	_check("TRAUMA.selfaid_complete_pain", _near(aid_mid, 5.0, 0.01) and _near(float(p1.get("bleed", 9.0)), 0.0, 0.0001)
		and _near(float(p1.get("pain", 0.0)), 5.0, 0.01),
		"aid_mid=%.2f bleed=%.2f pain=%.2f" % [aid_mid, float(p1.get("bleed", 0.0)), float(p1.get("pain", 0.0))])
	p1["bleed"] = 0.0
	p1["leg"] = 0.0
	p1["arm"] = 0.0
	p1["head"] = 0.0
	p1["pain"] = 10.0
	p1["shock"] = 30.0
	p1["hurt_t"] = 1.0
	p1["fracture_t"] = 0.0
	p1["crush_t"] = 0.0
	p1["perf_aim"] = 1.0
	p1["perf_body"] = 1.0
	p1["infected"] = false
	p1["sepsis"] = false
	host.call("_trauma_tick_soldier", s1, id1, p1, r1, 1.0)
	var dec_pain: float = float(p1.get("pain", 0.0))
	var dec_shock: float = float(p1.get("shock", 0.0))
	_check("TRAUMA.pain_shock_decay", _near(dec_pain, 9.5, 0.01) and _near(dec_shock, 28.5, 0.01), "pain=%.2f shock=%.2f" % [dec_pain, dec_shock])
	p1["bleed"] = 10.0
	p1["pain"] = 10.0
	host.call("_trauma_tick_soldier", s1, id1, p1, r1, 1.0)
	_check("TRAUMA.pain_bleed_rate", _near(float(p1.get("pain", 0.0)), 10.8, 0.01), "pain=%.2f" % float(p1.get("pain", 0.0)))
	_check("TRAUMA.wound_load", float(p1.get("wound_load", 0.0)) > 10.0 and float(p1.get("wound_load", 0.0)) <= 100.0,
		"wl=%.1f" % float(p1.get("wound_load", 0.0)))
	# 骨折（15% 概率 → 循环到触发）
	p1["bleed"] = 0.0
	p1["pain"] = 0.0
	p1["shock"] = 0.0
	p1["fracture_t"] = 0.0
	p1["fracture_part"] = ""
	s1.hit_limp = 0.0
	s1.aim_spread = 1.0
	var frac_ok := false
	for i in 300:
		host.call("_trauma_limb_hit", s1, id1, p1, "leg", 20.0)
		if float(p1.get("fracture_t", 0.0)) > 0.0:
			frac_ok = true
			break
	_check("TRAUMA.fracture_leg", frac_ok and str(p1.get("fracture_part", "")) == "leg"
		and _near(float(p1.get("fracture_t", 0.0)), 60.0, 0.01) and float(s1.hit_limp) >= 0.28 - 0.0001
		and _near(float(p1.get("pain", 0.0)), 15.0, 0.01),
		"frac=%s limp=%.2f pain=%.1f" % [str(p1.get("fracture_part", "")), float(s1.hit_limp), float(p1.get("pain", 0.0))])
	p1["leg"] = 0.0
	s1.being_healed = true
	host.call("_trauma_tick_soldier", s1, id1, p1, r1, 0.1)
	_check("TRAUMA.fracture_healed_early", _near(float(p1.get("fracture_t", 0.0)), 0.0, 0.0001)
		and _near(float(s1.hit_limp), 0.0, 0.001), "frac=%.1f limp=%.2f" % [float(p1.get("fracture_t", 0.0)), float(s1.hit_limp)])
	s1.being_healed = false
	p1["fracture_t"] = 60.0
	p1["fracture_part"] = "arm"
	p1["pain"] = 0.0
	p1["shock"] = 0.0
	p1["shock_lock"] = false
	p1["arm"] = 0.0
	host.call("_rp_refresh_aim", s1, id1)
	_check("TRAUMA.fracture_arm_aim", _near(float(s1.aim_spread), 1.35, 0.001), "aim=%.3f" % float(s1.aim_spread))
	p1["fracture_t"] = 0.0
	p1["fracture_part"] = ""
	p1["crush_t"] = 0.0
	p1["pain"] = 0.0
	host.call("_trauma_after_part", s1, id1, p1, "leg", 40.0)
	var crush_set: bool = _near(float(p1.get("crush_t", 0.0)), 30.0, 0.01) and _near(float(p1.get("pain", 0.0)), 15.0, 0.01)
	p1["pain"] = 0.0
	var t_crush: float = float(host.call("_rp_selfaid_time", r1, false, p1))
	p1["crush_t"] = 0.0
	var t_norm: float = float(host.call("_rp_selfaid_time", r1, false, p1))
	_check("TRAUMA.crush_injury", crush_set and _near(t_crush, 10.0, 0.11) and _near(t_norm, 8.0, 0.11),
		"t_crush=%.2f t_norm=%.2f" % [t_crush, t_norm])

	# ---- 真实创伤可选档（inf_trauma_real）----
	api.set_setting("inf_trauma_real", true)
	_check("TRAUMA.real_head_roll", bool(host.call("_real_head_kills", 0.96)) and not bool(host.call("_real_head_kills", 0.97)))
	var s2 = FakeSoldier.new()
	add_child(s2)
	var id2: int = s2.get_instance_id()
	var r2: Dictionary = host.call("_rp_ensure", id2, s2)
	var p2 := {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 1.0, "limp0": 0.0}
	host.get("_sol_p")[id2] = p2
	host.call("_trauma_ensure_p", p2)
	host.call("_trauma_organ_hit", s2, id2, p2)
	host.call("_trauma_organ_hit", s2, id2, p2)
	host.call("_trauma_organ_hit", s2, id2, p2)
	var organ3: bool = int(p2.get("organ_hits", 0)) == 3 and not s2.dead \
		and _near(float(p2.get("perf_aim", 0.0)), pow(0.94, 3.0), 0.001) and _near(float(p2.get("perf_body", 0.0)), pow(0.96, 3.0), 0.001)
	host.call("_trauma_organ_hit", s2, id2, p2)
	_check("TRAUMA.real_organ_4th_kill", organ3 and int(p2.get("organ_hits", 0)) == 4 and s2.dead and int(s2.die_calls) == 1,
		"organ3=%s hits=%d dead=%s" % [str(organ3), int(p2.get("organ_hits", 0)), str(s2.dead)])
	host.get("_sol_p").erase(id2)
	host.get("_rp").erase(id2)
	var p2b := {}
	host.call("_trauma_ensure_p", p2b)
	_check("TRAUMA.real_perm_inmatch_only", int(p2b.get("organ_hits", -1)) == 0 and _near(float(p2b.get("perf_aim", 0.0)), 1.0, 0.0001))
	var s3 = FakeSoldier.new()
	add_child(s3)
	var id3: int = s3.get_instance_id()
	var r3: Dictionary = host.call("_rp_ensure", id3, s3)
	var p3 := {"bleed": 5.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 1.0, "limp0": 0.0}
	host.get("_sol_p")[id3] = p3
	host.call("_trauma_ensure_p", p3)
	var steps := 0
	while not bool(p3.get("infected", false)) and steps < 220:
		host.call("_trauma_real_tick", s3, id3, p3, r3, 0.25, false)
		steps += 1
	var t_inf: float = float(p3.get("untreated_t", 0.0))
	steps = 0
	while not bool(p3.get("sepsis", false)) and steps < 300:
		host.call("_trauma_real_tick", s3, id3, p3, r3, 0.25, false)
		steps += 1
	var t_sep: float = float(p3.get("infection_t", 0.0))
	steps = 0
	while not s3.dead and steps < 420:
		host.call("_trauma_real_tick", s3, id3, p3, r3, 0.25, false)
		steps += 1
	_check("TRAUMA.real_infection_chain", bool(p3.get("infected", false)) and _near(t_inf, 45.0, 0.3)
		and bool(p3.get("sepsis", false)) and _near(t_sep, 60.0, 0.3) and s3.dead and str(r3.get("death_cause", "")) == "感染",
		"t_inf=%.2f t_sep=%.2f dead=%s" % [t_inf, t_sep, str(s3.dead)])
	var p4 := {"bleed": 5.0}
	host.call("_trauma_ensure_p", p4)
	host.call("_trauma_real_tick", s1, id1, p4, r1, 10.0, false)
	var u1: float = float(p4.get("untreated_t", 0.0))
	host.call("_trauma_real_tick", s1, id1, p4, r1, 1.0, true)
	var u2: float = float(p4.get("untreated_t", 0.0))
	p4["infected"] = true
	host.call("_trauma_real_tick", s1, id1, p4, r1, 1.0, true)
	_check("TRAUMA.real_treatment_stops", _near(u1, 10.0, 0.01) and u2 < u1 and not bool(p4.get("infected", true)),
		"u1=%.1f u2=%.1f" % [u1, u2])
	api.set_setting("inf_trauma_real", false)
	var p5 := {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6, "aim0": 1.0, "limp0": 0.0}
	host.call("_trauma_ensure_p", p5)
	host.call("_trauma_after_part", s1, id1, p5, "torso", 50.0)
	_check("TRAUMA.real_off_no_organ", not bool(host.call("_trauma_real_on")) and int(p5.get("organ_hits", 0)) == 0 and not s1.dead)
	# inf_trauma 关闭：不产生疼痛修正（旧基线行为）
	api.set_setting("inf_trauma", false)
	var p_off := {"bleed": 1.0, "pain": 100.0, "crush_t": 0.0, "perf_body": 1.0, "buddy": false}
	var t_off: float = float(host.call("_rp_selfaid_time", r1, false, p_off))
	_check("TRAUMA.off_baseline", not bool(host.call("_trauma_on")) and _near(t_off, 8.0, 0.11), "t=%.2f" % t_off)
	api.set_setting("inf_trauma", true)

	# ---- 急救链：战友协助 / 分诊 ----
	var sA = FakeSoldier.new()
	add_child(sA)
	var sB = FakeSoldier.new()
	add_child(sB)
	var idA: int = sA.get_instance_id()
	var idB: int = sB.get_instance_id()
	sA.global_position = Vector3.ZERO
	sB.global_position = Vector3(2.0, 0, 0)
	sA.team = 0
	sB.team = 0
	var rA: Dictionary = host.call("_rp_ensure", idA, sA)
	var rB: Dictionary = host.call("_rp_ensure", idB, sB)
	rB["aiming"] = false
	rB["moved"] = false
	var buddy_ok: bool = bool(host.call("_rp_buddy_near", sA, idA, [sA, sB]))
	rB["aiming"] = true
	var buddy_aim: bool = bool(host.call("_rp_buddy_near", sA, idA, [sA, sB]))
	rB["aiming"] = false
	sB.suppression = 0.5
	var buddy_sup: bool = bool(host.call("_rp_buddy_near", sA, idA, [sA, sB]))
	sB.suppression = 0.0
	sB.downed = true
	var buddy_down: bool = bool(host.call("_rp_buddy_near", sA, idA, [sA, sB]))
	sB.downed = false
	sB.global_position = Vector3(4.5, 0, 0)
	var buddy_far: bool = bool(host.call("_rp_buddy_near", sA, idA, [sA, sB]))
	sB.global_position = Vector3(2.0, 0, 0)
	_check("AID.buddy_conditions", buddy_ok and not buddy_aim and not buddy_sup and not buddy_down and not buddy_far,
		"ok=%s aim=%s sup=%s down=%s far=%s" % [str(buddy_ok), str(buddy_aim), str(buddy_sup), str(buddy_down), str(buddy_far)])
	var pb := {"bleed": 1.0, "pain": 0.0, "crush_t": 0.0, "perf_body": 1.0, "buddy": false, "fracture_t": 0.0, "shock_lock": false}
	host.call("_trauma_ensure_p", pb)
	var t_no_buddy: float = float(host.call("_rp_selfaid_time", rA, false, pb))
	pb["buddy"] = true
	var t_buddy: float = float(host.call("_rp_selfaid_time", rA, false, pb))
	_check("AID.buddy_speed", _near(t_no_buddy, 8.0, 0.11) and _near(t_buddy, 6.4, 0.11), "no=%.2f buddy=%.2f" % [t_no_buddy, t_buddy])
	var pt := {"bleed": 0.0, "pain": 0.0, "shock": 0.0, "fracture_t": 0.0, "crush_t": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0}
	host.call("_trauma_ensure_p", pt)
	sA.downed = true
	sA.downed_t = 25.0
	var tri_urgent: String = str(host.call("_rp_triage_label", sA, idA, rA, pt))
	sA.downed_t = 5.0
	var tri_prio1: String = str(host.call("_rp_triage_label", sA, idA, rA, pt))
	sA.downed = false
	pt["bleed"] = 12.0
	var tri_prio2: String = str(host.call("_rp_triage_label", sA, idA, rA, pt))
	pt["bleed"] = 0.0
	pt["leg"] = 5.0
	var tri_light: String = str(host.call("_rp_triage_label", sA, idA, rA, pt))
	pt["leg"] = 0.0
	var tri_stable: String = str(host.call("_rp_triage_label", sA, idA, rA, pt))
	_check("AID.triage_labels", tri_urgent == "紧急" and tri_prio1 == "优先" and tri_prio2 == "优先" and tri_light == "轻伤" and tri_stable == "稳定",
		"%s/%s/%s/%s/%s" % [tri_urgent, tri_prio1, tri_prio2, tri_light, tri_stable])

	# ---- 士气：公式 / 滞回 / 倍率 / 投降门槛 / 最后抵抗 / 连锁 / 通信 / focus ----
	var fm1 = FakeSoldier.new()
	var fm2 = FakeSoldier.new()
	add_child(fm1)
	add_child(fm2)
	fm1.team = 0
	fm2.team = 0
	var idm1: int = fm1.get_instance_id()
	var idm2: int = fm2.get_instance_id()
	var rm1: Dictionary = host.call("_rp_ensure", idm1, fm1)
	var rm2: Dictionary = host.call("_rp_ensure", idm2, fm2)
	rm1["stress"] = 50.0
	rm2["stress"] = 50.0
	rm1["team"] = 0
	rm2["team"] = 0
	var v_team: float = float(host.call("_morale_calc", [fm1, fm2], false, 0, false, 0.0))
	var v_squad: float = float(host.call("_morale_calc", [fm1, fm2], true, 1, true, 2.0))
	_check("MORALE.formula", _near(v_team, 80.0, 0.01) and _near(v_squad, 96.0, 0.01), "team=%.1f squad=%.1f" % [v_team, v_squad])
	fm2.dead = true
	rm1["stress"] = 0.0
	rm2["stress"] = 0.0
	var v_loss: float = float(host.call("_morale_calc", [fm1, fm2], false, 0, false, 0.0))
	_check("MORALE.formula_loss", _near(v_loss, 50.0, 0.01), "loss=%.1f" % v_loss)
	fm2.dead = false
	var b1 = FakeBrain.new()
	var b2 = FakeBrain.new()
	var sq = FakeSquad.new()
	sq.members = [b1, b2]
	sq.leader = b1
	sq.chosen_leader = b1
	sq.team = 0
	sq.coh = 1
	b1.squad = sq
	b2.squad = sq
	b1.body = fm1
	b2.body = fm2
	fm1.brain = b1
	fm2.brain = b2
	fm1.squad = sq
	fm2.squad = sq
	fm1.global_position = Vector3(100, 0, 0)
	fm2.global_position = Vector3(102, 0, 0)
	rm1["stress"] = 0.0
	rm2["stress"] = 0.0
	rm1["enemy30"] = 0
	rm2["enemy30"] = 0
	rm1["downed"] = false
	rm2["downed"] = false
	fm1.downed = false
	fm2.downed = false
	host.call("_rp_reset_extra")
	host.call("_morale_update", [fm1, fm2])
	var stq: Dictionary = (host.get("_morale_squad") as Dictionary).get(sq.get_instance_id(), {})
	var stt: Dictionary = (host.get("_morale_team") as Dictionary).get(0, {})
	_check("MORALE.update_initial", _near(float(stq.get("value", 0.0)), 100.0, 0.01) and _near(float(stt.get("value", 0.0)), 100.0, 0.01)
		and not bool(stq.get("broken", true)) and not bool(stt.get("broken", true)),
		"sq=%.1f tm=%.1f" % [float(stq.get("value", 0.0)), float(stt.get("value", 0.0))])
	rm1["stress"] = 95.0
	fm2.dead = true
	host.call("_morale_update", [fm1, fm2])
	_check("MORALE.broken_crit", bool(stt.get("broken", false)) and bool(stq.get("broken", false)) and float(stq.get("value", 100.0)) < 25.0,
		"sq=%.1f tm=%.1f" % [float(stq.get("value", 0.0)), float(stt.get("value", 0.0))])
	rm1["stress"] = 50.0
	host.call("_morale_update", [fm1, fm2])
	_check("MORALE.hysteresis_hold", bool(stt.get("broken", false)) and not bool(stq.get("broken", true)),
		"sq=%.1f tm=%.1f" % [float(stq.get("value", 0.0)), float(stt.get("value", 0.0))])
	fm2.dead = false
	rm1["stress"] = 0.0
	host.call("_morale_update", [fm1, fm2])
	_check("MORALE.hysteresis_recover", not bool(stt.get("broken", true)) and not bool(stq.get("broken", true)))
	var sq_id: int = sq.get_instance_id()
	stq["value"] = 80.0
	stq["broken"] = false
	stt["value"] = 20.0
	stt["broken"] = true
	rm1["squad"] = sq_id
	rm1["team"] = 0
	rm1["xp"] = 0.0
	var mm1: float = float(host.call("_rp_stress_mult", rm1, false, false))
	_check("MORALE.stress_mult", _near(mm1, 0.95 * 1.2, 0.001), "m=%.3f" % mm1)
	_check("MORALE.surrender_threshold_team", _near(float(host.call("_rp_surrender_threshold", rm1)), 82.0, 0.001))
	stt["broken"] = false
	stq["broken"] = true
	_check("MORALE.surrender_threshold_squad", _near(float(host.call("_rp_surrender_threshold", rm1)), 85.0, 0.001))
	stq["broken"] = false
	stq["value"] = 70.0
	stt["broken"] = true
	stt["value"] = 20.0
	stt["init_n"] = 2
	stt["last_stand_t"] = 0.0
	stt["last_stand_cd"] = 0.0
	fm2.dead = true
	rm1["stress"] = 50.0
	rm2["stress"] = 0.0
	rm1["enemy30"] = 1
	rm2["enemy30"] = 0
	host.call("_morale_update", [fm1, fm2])
	var ls_t: float = float(stt.get("last_stand_t", 0.0))
	var mm_ls: float = float(host.call("_rp_stress_mult", rm1, false, false))
	_check("MORALE.last_stand_trigger", _near(ls_t, 20.0, 0.001) and _near(mm_ls, 1.1 * 1.1 * 0.5, 0.001),
		"ls=%.1f m=%.3f" % [ls_t, mm_ls])
	rm1["stress"] = 100.0
	rm1["enemy8"] = 1
	rm1["leader8"] = 0
	rm1["brk_t"] = 2.9
	rm1["faked"] = 0.0
	rm1["faked_used"] = false
	rm1["exec_cand"] = 0
	rm1["scav_cand"] = 0
	rm1["pos"] = Vector3(100, 0, 0)
	rm1["last_pos"] = Vector3(100, 0, 0)
	fm1.downed = false
	fm1.surrendered = false
	fm1.surrender_calls = 0
	host.call("_rp_tick_one", fm1, [fm1, fm2], [fm1, fm2], false, 0.2)
	_check("MORALE.last_stand_no_surrender", int(fm1.surrender_calls) == 0 and not fm1.surrendered, "calls=%d" % int(fm1.surrender_calls))
	stt["last_stand_t"] = 0.0
	stt["last_stand_cd"] = 30.0
	stt["broken"] = true
	stt["value"] = 20.0
	stq["broken"] = false
	stq["value"] = 70.0
	fm2.dead = false
	rm1["stress"] = 83.0
	rm1["enemy8"] = 1
	rm1["leader8"] = 0
	rm1["brk_t"] = 2.9
	rm1["faked"] = 0.0
	rm1["surrendered"] = false
	rm1["panic_hi"] = false
	fm1.surrendered = false
	fm1.surrender_calls = 0
	rm2["stress"] = 0.0
	fm2.global_position = Vector3(105, 0, 0)
	host.call("_rp_tick_one", fm1, [fm1, fm2], [fm1, fm2], false, 0.2)
	_check("MORALE.surrender_at_82", int(fm1.surrender_calls) == 1 and fm1.surrendered and bool(rm1.get("surrendered", false)),
		"calls=%d stress=%.1f" % [int(fm1.surrender_calls), float(rm1.get("stress", 0.0))])
	_check("MORALE.surrender_chain_add8", _near(float(rm2.get("stress", 0.0)), 8.0 * 1.2, 0.05),
		"s2=%.2f" % float(rm2.get("stress", 0.0)))
	rm1["surrendered"] = false
	fm1.surrendered = false
	rm1["brk_t"] = 2.9
	host.call("_rp_tick_one", fm1, [fm1, fm2], [fm1, fm2], false, 0.2)
	_check("MORALE.surrender_chain_cd", _near(float(rm2.get("stress", 0.0)), 9.6, 0.05), "s2=%.2f" % float(rm2.get("stress", 0.0)))
	# 同小队 20m 内进入 ≥90 → 队友每秒 +1.5（15 秒，冷却 30 秒）
	host.call("_rp_reset_extra")
	fm1.dead = false
	fm2.dead = false
	rm1["stress"] = 0.0
	rm2["stress"] = 0.0
	rm1["surrendered"] = false
	fm1.surrendered = false
	host.call("_morale_update", [fm1, fm2])
	stq = (host.get("_morale_squad") as Dictionary).get(sq_id, {})
	stt = (host.get("_morale_team") as Dictionary).get(0, {})
	stq["value"] = 70.0
	stt["value"] = 70.0
	rm1["squad"] = sq_id
	rm2["squad"] = sq_id
	rm1["stress"] = 95.0
	rm1["panic_hi"] = false
	rm1["brk_t"] = 0.0
	rm1["enemy8"] = 0
	rm1["exec_cand"] = 0
	rm1["scav_cand"] = 0
	rm1["faked"] = 0.0
	rm1["pos"] = Vector3(100, 0, 0)
	rm1["last_pos"] = Vector3(100, 0, 0)
	rm2["stress"] = 0.0
	rm2["panic_hi"] = false
	fm1.global_position = Vector3(100, 0, 0)
	fm2.global_position = Vector3(108, 0, 0)
	fm1.downed = false
	fm2.downed = false
	host.call("_rp_tick_one", fm1, [fm1, fm2], [fm1, fm2], false, 0.05)
	var pg = (host.get("_panic_group") as Dictionary).get(sq_id, null)
	var pg_ok: bool = pg is Dictionary and ((pg as Dictionary).get("ids", []) as Array).has(idm2) and not ((pg as Dictionary).get("ids", []) as Array).has(idm1)
	rm2["pos"] = Vector3(108, 0, 0)
	rm2["last_pos"] = Vector3(108, 0, 0)
	rm2["enemy8"] = 0
	rm2["exec_cand"] = 0
	rm2["scav_cand"] = 0
	rm2["faked"] = 0.0
	rm2["brk_t"] = 0.0
	host.call("_rp_tick_one", fm2, [fm1, fm2], [fm1, fm2], false, 1.0)
	_check("MORALE.panic_group_chain", pg_ok and _near(float(rm2.get("stress", 0.0)), 1.5, 0.05),
		"pg=%s s2=%.2f" % [str(pg), float(rm2.get("stress", 0.0))])
	# 指挥通信：班长阵亡 → 15 秒 discipline/patience ×0.72，到期恢复
	host.call("_rp_reset_extra")
	b1.discipline = 0.6
	b1.patience = 1.0
	b2.discipline = 0.6
	b2.patience = 1.0
	fm1.dead = false
	fm2.dead = false
	rm1["stress"] = 0.0
	rm2["stress"] = 0.0
	fm1.global_position = Vector3(200, 0, 0)
	fm2.global_position = Vector3(202, 0, 0)
	host.call("_morale_update", [fm1, fm2])
	stq = (host.get("_morale_squad") as Dictionary).get(sq_id, {})
	var before_d: float = b2.discipline
	fm1.dead = true
	host.call("_morale_update", [fm1, fm2])
	var mid_d: float = b2.discipline
	var mid_p: float = b2.patience
	var comms_t: float = float(stq.get("comms_t", 0.0))
	for i in 15:
		host.call("_morale_update", [fm1, fm2])
	var after_d: float = b2.discipline
	var after_p: float = b2.patience
	_check("CMD.comms_072_restore", _near(before_d, 0.6, 0.0001) and _near(mid_d, 0.6 * 0.72, 0.001) and _near(mid_p, 0.72, 0.001)
		and _near(comms_t, 14.0, 0.001) and _near(after_d, 0.6, 0.0001) and _near(after_p, 1.0, 0.0001)
		and _near(float(stq.get("comms_t", 9.0)), 0.0, 0.001),
		"mid=%.3f/%.3f comms=%.1f after=%.3f/%.3f" % [mid_d, mid_p, comms_t, after_d, after_p])
	# 轻量 focus：Squad.focus 为空时指向 40m 内最近敌人
	host.call("_rp_reset_extra")
	var fe = FakeSoldier.new()
	add_child(fe)
	var ide: int = fe.get_instance_id()
	fe.team = 1
	fe.dead = false
	fe.global_position = Vector3(205, 0, 0)
	host.call("_rp_ensure", ide, fe)
	sq.focus = null
	fm1.dead = false
	fm2.dead = false
	host.call("_morale_update", [fm1, fm2, fe])
	_check("CMD.focus_set", sq.focus == fe, str(sq.focus))

	# ---- 原版左下角载具卡 vm 补丁（3/4 席成员组、断履/爆胎、缺员提示）----
	var gate = host.get("_crew")
	var cscr = gate.get("crew_refined_script") if gate != null else null
	var saved_gate_active = gate.get("active") if gate != null else null
	var saved_gate_puppet = gate.get("puppet_active") if gate != null else null
	if gate != null:
		gate.set("active", false)
		gate.set("puppet_active", true)
	var hv = Vehicle.new()
	hv.kind = 12
	var hc = cscr.new()
	hc.cr_net_puppet_setup(hv, null)
	hv.set("crew", hc)
	hv.set("net_puppet", true)
	var hv_id: int = hv.get_instance_id()
	hc.cr_net_apply({"slots": 3, "alive": 0b011, "killed": 0, "flags": 0, "members": [
		{"slot": 0, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 1, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 2, "state": 3, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0}]})
	host.get("_veh")[hv_id] = {"comp": {"track_l": {"dead": true}, "track_r": {"dead": false}}, "hp0": 300.0, "scale": 1.0}
	var vm := {"id": hv_id, "kind": 12,
		"crew": [{"seat": "DRIVER", "name": "", "empty": false}, {"seat": "GUNNER", "name": "", "empty": false}],
		"plan": {"seats": [1, 1], "track": [0, 0], "tyres": 0, "blown": [0, 0], "shape": 0, "turret": true},
		"harm": []}
	host.call("_hull_patch_vm", hv, vm)
	var harm_words: Array = []
	for h in vm.get("harm", []):
		harm_words.append(str((h as Array)[0]))
	var plan_d: Dictionary = vm.get("plan", {})
	var seats_arr: Array = plan_d.get("seats", [])
	var track_arr: Array = plan_d.get("track", [])
	var crew_rows: Array = vm.get("crew", [])
	_check("HULL.crew_3_seats", crew_rows.size() == 3 and bool((crew_rows[2] as Dictionary).get("empty", false))
		and seats_arr.size() == 3 and int(seats_arr[2]) == 2, str(crew_rows))
	_check("HULL.track_from_comp", int(track_arr[0]) == 2 and int(track_arr[1]) == 0 and harm_words.has("TRACK OFF")
		and harm_words.has("NO COMMANDER"), str(harm_words))
	host.get("_veh")[hv_id] = {"comp": {"track_l": {"dead": false}, "track_r": {"dead": false}}, "hp0": 300.0, "scale": 1.0}
	host.call("_hull_patch_vm", hv, vm)
	harm_words.clear()
	for h in vm.get("harm", []):
		harm_words.append(str((h as Array)[0]))
	plan_d = vm.get("plan", {})
	track_arr = plan_d.get("track", [])
	_check("HULL.track_restored", int(track_arr[0]) == 0 and not harm_words.has("TRACK OFF") and not harm_words.has("IMMOBILISED"), str(harm_words))
	host.get("_veh")[hv_id] = {"comp": {"track_l": {"dead": true}, "track_r": {"dead": true}}, "hp0": 300.0, "scale": 1.0}
	host.call("_hull_patch_vm", hv, vm)
	harm_words.clear()
	for h in vm.get("harm", []):
		harm_words.append(str((h as Array)[0]))
	_check("HULL.immobilised", harm_words.has("IMMOBILISED"), str(harm_words))
	host.get("_veh").erase(hv_id)
	hc.free()
	hv.free()
	if gate != null:
		gate.set("active", saved_gate_active)
		gate.set("puppet_active", saved_gate_puppet)

	# ---- 联机 KIND_INF 扩展落地（客户端只显示房主结果）----
	var sm = FakeSoldier.new()
	add_child(sm)
	var idm: int = sm.get_instance_id()
	var d_ext := _sample_inf()
	d_ext["pain"] = 33.0
	d_ext["shock"] = 21.0
	d_ext["wound_load"] = 48.0
	d_ext["fracture_t"] = 25.0
	d_ext["fracture_part"] = 2
	d_ext["crush_t"] = 9.0
	d_ext["organ_hits"] = 2
	d_ext["flags2"] = 1 | 2 | 4 | 8 | 16 | 32 | 64 | 128
	d_ext["squad_morale"] = 61.0
	d_ext["team_morale"] = 47.0
	d_ext["comms_t"] = 7.0
	host.call("_mp_apply_inf_obj", sm, d_ext)
	var pm: Dictionary = host.get("_sol_p").get(idm, {})
	var rm: Dictionary = host.get("_rp").get(idm, {})
	_check("MPINF.apply_extra", _near(float(pm.get("pain", 0.0)), 33.0, 0.01) and _near(float(pm.get("shock", 0.0)), 21.0, 0.01)
		and str(pm.get("fracture_part", "")) == "arm" and _near(float(pm.get("fracture_t", 0.0)), 25.0, 0.01)
		and bool(pm.get("infected", false)) and bool(pm.get("sepsis", false)) and bool(pm.get("shock_lock", false))
		and bool(pm.get("buddy", false)) and _near(float(rm.get("squad_morale", 0.0)), 61.0, 0.01)
		and _near(float(rm.get("team_morale", 0.0)), 47.0, 0.01) and bool(rm.get("squad_broken", false))
		and bool(rm.get("team_broken", false)) and _near(float(rm.get("comms_t", 0.0)), 7.0, 0.01), str(pm.keys()))
	if mp != null:
		mp.set("role_override", 2)
	var lines_m: Array = host.call("realism_inf_status_lines", sm)
	var jm := ""
	for ln in lines_m:
		jm += str(ln.get("text", "")) + "|"
	_check("MPINF.ui_rows", jm.contains("疼痛 33") and jm.contains("休克 21") and jm.contains("臂骨折 25s")
		and jm.contains("挤压伤 9s") and jm.contains("感染") and jm.contains("脓毒症") and jm.contains("器官命中 2/4")
		and jm.contains("小队士气：61") and jm.contains("全队士气：47") and jm.contains("通信中断 7s"), jm)
	if mp != null:
		mp.set("role_override", -1)

	# ---- 老兵隐藏 XP 不写 record ----
	var sx = FakeSoldier.new()
	add_child(sx)
	var idxx: int = sx.get_instance_id()
	var rx: Dictionary = host.call("_rp_ensure", idxx, sx)
	host.call("_rp_add_xp", rx, 15.0)
	_check("XP.hidden_no_record", _near(float(rx.get("xp", 0.0)), 15.0, 0.01) and int(sx.record.get("xp", -1)) == 7
		and int(sx.record.get("grade", -1)) == 1, str(sx.record))

	# 清理
	for d in [host.get("_sol_p"), host.get("_rp"), host.get("_rp_prev")]:
		if d is Dictionary:
			for k in [id1, id2, id3, idA, idB, idm1, idm2, ide, idm, idxx]:
				(d as Dictionary).erase(k)
	for n in [s1, s2, s3, sA, sB, fm1, fm2, fe, sm, sx]:
		if n != null and is_instance_valid(n):
			n.free()
	host.call("_rp_reset_extra")
	api.set_setting("inf_trauma", saved_tr)
	api.set_setting("inf_trauma_real", saved_trr)
	api.set_setting("inf_aidchain", saved_aid)
	api.set_setting("inf_morale", saved_mor)
	api.set_setting("inf_command", saved_cmd)
	api.set_setting("inf_psych", saved_psy)
	bridge.set("obj_override", null)
	bridge.set("force_absent", false)
	bridge.call("refresh")
	if mp != null:
		mp.set("role_override", saved_mp_role)
	host.set("_active", saved_active)
	host.set("_difficulty", saved_diff)


# ---------------------------------------------------------------------------
# v2.8.0：性能优化（空间索引等价 / pair checks / 载具卡缓存 / 绘制层）
# ---------------------------------------------------------------------------

func _perf_snap(solds: Array) -> Dictionary:
	var out := {}
	for s in solds:
		var id: int = s.get_instance_id()
		var r: Dictionary = host.get("_rp")[id]
		out[id] = {"leader10": r.get("leader10", 0), "leader8": r.get("leader8", 0), "friend10": r.get("friend10", 0),
			"enemy8": r.get("enemy8", 0), "enemy12": r.get("enemy12", 0), "enemy15": r.get("enemy15", 0),
			"enemy30": r.get("enemy30", 0), "exec_cand": r.get("exec_cand", 0), "scav_cand": r.get("scav_cand", 0),
			"buddy": bool(r.get("buddy", false)), "stress": float(r.get("stress", 0.0))}
	return out


func _perf_reset_state(solds: Array) -> void:
	for s in solds:
		var id: int = s.get_instance_id()
		var r: Dictionary = host.get("_rp")[id]
		r["stress"] = 0.0
		r["calm_t"] = 0.0
		r["death_t"] = 99.0
		r["faked_used"] = false
		for k in ["leader10", "leader8", "friend10", "enemy8", "enemy12", "enemy15", "enemy30", "exec_cand", "scav_cand"]:
			r[k] = 0
		r["buddy"] = false
		var p = host.get("_sol_p").get(id, null)
		if p is Dictionary:
			(p as Dictionary)["buddy"] = false


func _perf_clear(solds: Array) -> void:
	for s in solds:
		var id: int = s.get_instance_id()
		host.get("_rp").erase(id)
		host.get("_rp_prev").erase(id)
		host.get("_sol_p").erase(id)
		s.free()
	for k in (host.get("_rp_looted") as Dictionary).keys():
		if int(k) >= 950000:
			host.get("_rp_looted").erase(k)


func _perf_world(n: int, dist: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219 + n * 131 + (1 if dist == "dense" else 7)
	var solds: Array = []
	for i in n:
		var s = FakeSoldier.new()
		add_child(s)
		var pos := Vector3.ZERO
		if dist == "dense":
			if i < n / 2:
				var a := rng.randf() * TAU
				var rr := sqrt(rng.randf()) * 30.0
				pos = Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			else:
				var a2 := rng.randf() * TAU
				var r2 := 30.0 + rng.randf() * 90.0
				pos = Vector3(cos(a2) * r2, 0.0, sin(a2) * r2)
		else:
			pos = Vector3(rng.randf_range(-150.0, 150.0), 0.0, rng.randf_range(-150.0, 150.0))
		s.global_position = pos
		s.team = i % 2
		s.is_leader = rng.randf() < 0.15
		s.downed = rng.randf() < 0.12
		s.surrendered = rng.randf() < 0.04
		s.aiming = rng.randf() < 0.35
		s.suppression = rng.randf() * 0.5
		var id: int = s.get_instance_id()
		solds.append(s)
		var r: Dictionary = host.call("_rp_ensure", id, s)
		r["team"] = s.team
		r["pos"] = pos
		r["last_pos"] = pos
		r["leader"] = s.is_leader
		r["downed"] = s.downed
		r["aiming"] = s.aiming
		r["moved"] = rng.randf() < 0.3
		r["stress"] = 0.0
		r["squad"] = 0
		r["xp"] = 0.0
		r["calm_t"] = 0.0
		r["death_t"] = 99.0
		r["faked_used"] = false
	var corpses: Array = []
	for j in 40:
		var cid := 950000 + n * 1000 + j
		var cpos := Vector3.ZERO
		if dist == "dense":
			var a3 := rng.randf() * TAU
			var r3 := sqrt(rng.randf()) * 40.0
			cpos = Vector3(cos(a3) * r3, 0.0, sin(a3) * r3)
		else:
			cpos = Vector3(rng.randf_range(-150.0, 150.0), 0.0, rng.randf_range(-150.0, 150.0))
		corpses.append({"id": cid, "team": j % 2, "pos": cpos})
		if j % 3 == 0:
			host.get("_rp_looted")[cid] = true
	return {"soldiers": solds, "corpses": corpses}


func _perf_edge_case() -> void:
	var ids := {}
	var specs := [
		["a", 0, Vector3(0, 0, 0), true, false],
		["b", 0, Vector3(3.0, 0, 0), false, false],
		["c", 1, Vector3(1.2, 0, 0), false, true],
		["d", 1, Vector3(-1.2, 0, 0), false, true],
		["e", 1, Vector3(7.9, 0, 0), false, false],
		["f", 1, Vector3(8.1, 0, 0), false, false],
		["g", 1, Vector3(3.2, 0, 0), false, false],
	]
	var solds: Array = []
	for sp in specs:
		var s = FakeSoldier.new()
		add_child(s)
		s.global_position = sp[2]
		s.team = int(sp[1])
		s.is_leader = bool(sp[3])
		s.downed = bool(sp[4])
		var id: int = s.get_instance_id()
		ids[sp[0]] = id
		solds.append(s)
		var r: Dictionary = host.call("_rp_ensure", id, s)
		r["team"] = s.team
		r["pos"] = sp[2]
		r["last_pos"] = sp[2]
		r["leader"] = s.is_leader
		r["downed"] = s.downed
		r["aiming"] = false
		r["moved"] = false
		r["stress"] = 0.0
		r["calm_t"] = 0.0
		r["death_t"] = 99.0
		r["faked_used"] = false
	var c1 := 960001
	var c2 := 960002
	var c3 := 960003
	var corpses := [{"id": c1, "team": 0, "pos": Vector3(0.5, 0, 0)}, {"id": c2, "team": 0, "pos": Vector3(1.0, 0, 0)}, {"id": c3, "team": 1, "pos": Vector3(0.4, 0, 0)}]
	host.get("_rp_looted")[c2] = true
	host.call("_rp_spatial_reference", solds, corpses, 0.25, false)
	var sref := _perf_snap(solds)
	_perf_reset_state(solds)
	host.call("_rp_spatial", solds, corpses, 0.25, false)
	var sgrid := _perf_snap(solds)
	var eq := true
	var diff := ""
	for id in sref:
		for k in sref[id]:
			if str(sref[id][k]) != str(sgrid[id][k]):
				eq = false
				if diff == "":
					diff = "id=%d %s ref=%s grid=%s" % [id, k, str(sref[id][k]), str(sgrid[id][k])]
	var ra: Dictionary = host.get("_rp")[ids["a"]]
	var rb: Dictionary = host.get("_rp")[ids["b"]]
	_check("PERF.edge_equiv", eq, diff)
	_check("PERF.edge_fields", int(ra.get("friend10", 0)) == 1 and bool(ra.get("buddy", false)) and int(ra.get("enemy8", 0)) == 4
		and int(ra.get("enemy12", 0)) == 5 and int(ra.get("enemy30", 0)) == 5 and int(ra.get("exec_cand", 0)) == int(ids["c"])
		and int(ra.get("scav_cand", 0)) == c1 and int(rb.get("friend10", 0)) == 1 and int(rb.get("enemy8", 0)) == 5,
		"a.friend=%d buddy=%s e8=%d e12=%d e30=%d exec=%s scav=%s b.e8=%d" % [int(ra.get("friend10", 0)), str(ra.get("buddy", false)),
			int(ra.get("enemy8", 0)), int(ra.get("enemy12", 0)), int(ra.get("enemy30", 0)), str(ra.get("exec_cand", 0)), str(ra.get("scav_cand", 0)), int(rb.get("enemy8", 0))])
	host.get("_rp")[ids["b"]]["aiming"] = true
	host.get("_rp")[ids["a"]]["buddy"] = false
	host.call("_rp_spatial_reference", solds, corpses, 0.25, false)
	var b_ref: bool = bool(host.get("_rp")[ids["a"]]["buddy"])
	host.get("_rp")[ids["a"]]["buddy"] = false
	host.call("_rp_spatial", solds, corpses, 0.25, false)
	var b_grid: bool = bool(host.get("_rp")[ids["a"]]["buddy"])
	_check("PERF.edge_buddy_aiming", not b_ref and not b_grid, "ref=%s grid=%s" % [str(b_ref), str(b_grid)])
	host.get("_rp_looted").erase(c2)
	for s in solds:
		var id2: int = s.get_instance_id()
		host.get("_rp").erase(id2)
		host.get("_rp_prev").erase(id2)
		host.get("_sol_p").erase(id2)
		s.free()


func _test_perf() -> void:
	var bridge = host.get("_koh")
	var mp = host.get("_mp")
	var saved_active = host.get("_active")
	var saved_diff = host.get("_difficulty")
	var saved_role = -1
	if mp != null:
		saved_role = int(mp.get("role_override"))
		mp.set("role_override", -1)
	host.set("_active", true)
	host.set("_difficulty", "平衡")
	if bridge != null:
		bridge.set("obj_override", null)
		bridge.set("force_absent", true)
		bridge.call("refresh")
	api.set_setting("inf_psych", true)
	api.set_setting("inf_aidchain", true)
	api.set_setting("inf_trauma", true)
	api.set_setting("inf_trauma_real", false)
	for n in [64, 160]:
		for dist in ["dense", "sparse"]:
			var w := _perf_world(n, dist)
			var solds: Array = w["soldiers"]
			var corpses: Array = w["corpses"]
			host.call("rp_perf_reset")
			host.call("_rp_spatial_reference", solds, corpses, 0.25, false)
			var sref := _perf_snap(solds)
			var st_r: Dictionary = host.call("rp_perf_stats")
			_perf_reset_state(solds)
			host.call("rp_perf_reset")
			host.call("_rp_spatial", solds, corpses, 0.25, false)
			var sgrid := _perf_snap(solds)
			var st_g: Dictionary = host.call("rp_perf_stats")
			var eq := true
			var diff := ""
			for id in sref:
				for k in sref[id]:
					if str(sref[id][k]) != str(sgrid[id][k]):
						eq = false
						if diff == "":
							diff = "id=%d %s ref=%s grid=%s" % [id, k, str(sref[id][k]), str(sgrid[id][k])]
			_check("PERF.equiv_%s_%d" % [dist, n], eq, diff)
			if n == 160 and dist == "sparse":
				var rp: int = int(st_r.get("spatial_pair_checks", 0))
				var gp: int = int(st_g.get("spatial_pair_checks", 0))
				var rb: int = int(st_r.get("buddy_pair_checks", 0))
				var gb: int = int(st_g.get("buddy_pair_checks", 0))
				var red_sp := 1.0 - float(gp) / maxf(float(rp), 1.0)
				var red_bd := 1.0 - float(gb) / maxf(float(rb), 1.0)
				_check("PERF.sparse160_spatial_reduction90", red_sp >= 0.90, "old=%d new=%d red=%.1f%%" % [rp, gp, red_sp * 100.0])
				_check("PERF.sparse160_buddy_reduction90", red_bd >= 0.90, "old=%d new=%d red=%.1f%%" % [rb, gb, red_bd * 100.0])
				_check("PERF.grid_cells", int(st_g.get("grid_cells", 0)) > 0 and int(st_g.get("spatial_passes", 0)) == 1,
					"cells=%d passes=%d" % [int(st_g.get("grid_cells", 0)), int(st_g.get("spatial_passes", 0))])
			if n == 160 and dist == "dense":
				var rp2: int = int(st_r.get("spatial_pair_checks", 0))
				var gp2: int = int(st_g.get("spatial_pair_checks", 0))
				var red2 := 1.0 - float(gp2) / maxf(float(rp2), 1.0)
				_check("PERF.dense160_measured", red2 > 0.0 and gp2 < rp2, "old=%d new=%d red=%.1f%%" % [rp2, gp2, red2 * 100.0])
			_perf_clear(solds)
	_perf_edge_case()
	_test_hull_cache_overlay()
	if bridge != null:
		bridge.set("force_absent", false)
		bridge.set("obj_override", null)
		bridge.call("refresh")
	if mp != null:
		mp.set("role_override", saved_role)
	host.set("_active", saved_active)
	host.set("_difficulty", saved_diff)


func _test_hull_cache_overlay() -> void:
	var gate = host.get("_crew")
	var cscr = gate.get("crew_refined_script") if gate != null else null
	var saved_ga = gate.get("active") if gate != null else null
	var saved_gp = gate.get("puppet_active") if gate != null else null
	if gate != null:
		gate.set("active", false)
		gate.set("puppet_active", true)
	var hv = Vehicle.new()
	hv.kind = 12
	var hc = cscr.new()
	hc.cr_net_puppet_setup(hv, null)
	hv.set("crew", hc)
	hv.set("net_puppet", true)
	var vid: int = hv.get_instance_id()
	hc.cr_net_apply({"slots": 3, "alive": 0b111, "killed": 0, "flags": 0, "members": [
		{"slot": 0, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 1, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 2, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0}]})
	host.get("_veh")[vid] = {"comp": {"track_l": {"dead": false}, "track_r": {"dead": false}}, "hp0": 300.0, "scale": 1.0}
	var card := FakeHullCard.new()
	card.vm = {"id": vid, "kind": 12,
		"crew": [{"seat": "DRIVER", "name": "", "empty": false}, {"seat": "GUNNER", "name": "", "empty": false}],
		"plan": {"seats": [1, 1], "track": [0, 0], "tyres": 0, "blown": [0, 0], "shape": 0, "turret": true},
		"harm": []}
	host.call("rp_perf_reset")
	host.call("_hull_patch_card", card, hv)
	var st1: Dictionary = host.call("rp_perf_stats")
	var vm1: Dictionary = card.vm
	_check("HULL.cache_first_rebuild", int(st1.get("hull_patch_calls", 0)) == 1 and int(st1.get("hull_patch_rebuilds", 0)) == 1
		and (vm1.get("crew", []) as Array).size() == 3 and ((vm1.get("plan", {}) as Dictionary).get("seats", []) as Array).size() == 3,
		"calls=%d rebuilds=%d" % [int(st1.get("hull_patch_calls", 0)), int(st1.get("hull_patch_rebuilds", 0))])
	var vm_new := {"id": vid, "kind": 12,
		"crew": [{"seat": "DRIVER", "name": "", "empty": false}, {"seat": "GUNNER", "name": "", "empty": false}],
		"plan": {"seats": [1, 1], "track": [0, 0], "tyres": 0, "blown": [0, 0], "shape": 0, "turret": true},
		"harm": []}
	card.vm = vm_new
	host.call("_hull_patch_card", card, hv)
	var st2: Dictionary = host.call("rp_perf_stats")
	var crew_new: Array = vm_new.get("crew", [])
	_check("HULL.cache_hit_no_rebuild", int(st2.get("hull_patch_calls", 0)) == 2 and int(st2.get("hull_patch_rebuilds", 0)) == 1
		and crew_new.size() == 3 and ((vm_new.get("plan", {}) as Dictionary).get("seats", []) as Array).size() == 3
		and str((crew_new[2] as Dictionary).get("seat", "")) == "COMMANDER",
		"calls=%d rebuilds=%d" % [int(st2.get("hull_patch_calls", 0)), int(st2.get("hull_patch_rebuilds", 0))])
	var ov = host.call("_hull_ensure_overlay", card)
	var ov2 = host.call("_hull_ensure_overlay", card)
	var ov_count := 0
	if card._face != null:
		for ch in card._face.get_children():
			if ch == ov:
				ov_count += 1
	_check("HULL.overlay_attach_dedupe", ov != null and is_instance_valid(ov) and ov == ov2 and ov_count == 1
		and card.has_meta(&"rp_hull_overlay"), "count=%d" % ov_count)
	hc.cr_net_apply({"slots": 3, "alive": 0b011, "killed": 0, "flags": 0, "members": [
		{"slot": 0, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 1, "state": 0, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0},
		{"slot": 2, "state": 3, "pre": 0, "stun": 0.0, "swap_to": -1, "swap_from": -1, "swap_t": 0.0, "fresh": 0.0, "lock": 0.0}]})
	card.vm = {"id": vid, "kind": 12,
		"crew": [{"seat": "DRIVER", "name": "", "empty": false}, {"seat": "GUNNER", "name": "", "empty": false}],
		"plan": {"seats": [1, 1], "track": [0, 0], "tyres": 0, "blown": [0, 0], "shape": 0, "turret": true},
		"harm": []}
	host.call("_hull_patch_card", card, hv)
	var st3: Dictionary = host.call("rp_perf_stats")
	var vm3: Dictionary = card.vm
	var seats3: Array = (vm3.get("plan", {}) as Dictionary).get("seats", [])
	_check("HULL.cache_crew_change_rebuild", int(st3.get("hull_patch_rebuilds", 0)) == 2 and seats3.size() == 3 and int(seats3[2]) == 2
		and bool(((vm3.get("crew", []) as Array)[2] as Dictionary).get("empty", false)),
		"rebuilds=%d seats=%s" % [int(st3.get("hull_patch_rebuilds", 0)), str(seats3)])
	host.get("_veh")[vid] = {"comp": {"track_l": {"dead": true}, "track_r": {"dead": false}}, "hp0": 300.0, "scale": 1.0}
	card.vm = {"id": vid, "kind": 12,
		"crew": [{"seat": "DRIVER", "name": "", "empty": false}, {"seat": "GUNNER", "name": "", "empty": false}],
		"plan": {"seats": [1, 1], "track": [0, 0], "tyres": 0, "blown": [0, 0], "shape": 0, "turret": true},
		"harm": []}
	host.call("_hull_patch_card", card, hv)
	var st4: Dictionary = host.call("rp_perf_stats")
	var vm4: Dictionary = card.vm
	var hw4: Array = []
	for h in vm4.get("harm", []):
		hw4.append(str((h as Array)[0]))
	_check("HULL.cache_track_change_rebuild", int(st4.get("hull_patch_rebuilds", 0)) == 3
		and int(((vm4.get("plan", {}) as Dictionary).get("track", [0, 0]) as Array)[0]) == 2 and hw4.has("TRACK OFF")
		and ov != null and is_instance_valid(ov) and str(ov.get("_last_sig")) == str(seats3), str(hw4))
	host.get("_hull_cache")[card.get_instance_id()] = {"sig": "x", "crew": [], "plan": {}, "harm": []}
	host.get("_hull_nodes").append(card)
	host.call("_on_se_node_removed", card)
	_check("HULL.cache_removed_cleanup", not (host.get("_hull_cache") as Dictionary).has(card.get_instance_id())
		and not (host.get("_hull_nodes") as Array).has(card))
	card.free()
	_check("HULL.overlay_freed_with_card", not is_instance_valid(ov))
	host.get("_veh").erase(vid)
	hc.free()
	hv.free()
	if gate != null:
		gate.set("active", saved_ga)
		gate.set("puppet_active", saved_gp)
	var oscr = api.load_script("ui/hull_seat_overlay.gd")
	_check("HULL.overlay_script_load", oscr != null)
	if oscr == null:
		return
	var ov3 = oscr.new()
	var pr := Rect2(0.0, 0.0, 64.0, 30.0)
	var p2 = ov3.call("_seat_points", {"shape": 0, "seats": [1, 1]}, pr)
	var p3 = ov3.call("_seat_points", {"shape": 0, "seats": [1, 1, 2]}, pr)
	var p4 = ov3.call("_seat_points", {"shape": 0, "seats": [1, 1, 1, 3]}, pr)
	var p0 = ov3.call("_seat_points", {"shape": 0, "seats": [1, 1, 0, 1]}, pr)
	_check("HULL.overlay_points_count", (p2 as Array).size() == 0 and (p3 as Array).size() == 1 and (p4 as Array).size() == 2
		and (p0 as Array).size() == 1 and int((p3 as Array)[0]["state"]) == 2 and int((p4 as Array)[1]["state"]) == 3,
		"%d/%d/%d/%d" % [(p2 as Array).size(), (p3 as Array).size(), (p4 as Array).size(), (p0 as Array).size()])
	var body := Rect2(2.0, 30.0 * 0.2, 64.0 - 4.0, 30.0 * 0.6)
	var driver := Vector2(body.position.x + body.size.x * 0.84, body.position.y + body.size.y * 0.30)
	var gunner := Vector2(body.position.x + body.size.x * 0.45, body.position.y + body.size.y * 0.50)
	var in_body := true
	var no_overlap := true
	for e in p4:
		var at: Vector2 = e["at"]
		if not body.has_point(at):
			in_body = false
		if at.distance_to(driver) < 1.0 or at.distance_to(gunner) < 1.0:
			no_overlap = false
	_check("HULL.overlay_ground_positions", in_body and no_overlap and (p4 as Array).size() == 2, str(p4))
	var pa = ov3.call("_seat_points", {"shape": 2, "seats": [1, 1, 1, 2]}, pr)
	var a0 := Vector2(64.0 * 0.42, 15.0)
	var s0 := a0 + Vector2(64.0 * 0.20, 0.0)
	var s1 := a0 + Vector2(64.0 * 0.09, 0.0)
	var air_ok := (pa as Array).size() == 2
	for e in pa:
		var at2: Vector2 = e["at"]
		var ex: float = (at2.x - a0.x) / (64.0 * 0.30)
		var ey: float = (at2.y - a0.y) / (30.0 * 0.17)
		if ex * ex + ey * ey > 1.0 or at2.distance_to(s0) < 1.0 or at2.distance_to(s1) < 1.0 or not pr.has_point(at2):
			air_ok = false
	_check("HULL.overlay_air_positions", air_ok, str(pa))
	var st1s: Dictionary = oscr.call("seat_style", 1)
	var st2s: Dictionary = oscr.call("seat_style", 2)
	var st3s: Dictionary = oscr.call("seat_style", 3)
	var st0s: Dictionary = oscr.call("seat_style", 0)
	_check("HULL.overlay_style_map", st0s.is_empty() and not bool(st1s.get("ring", true)) and _near(float(st1s.get("r", 0.0)), 1.8, 0.001)
		and bool(st2s.get("ring", false)) and _near(float(st2s.get("r", 0.0)), 2.0, 0.001) and _near(float(st2s.get("ring_r", 0.0)), 3.4, 0.001)
		and _near(float(st2s.get("ring_alpha", 0.0)), 0.22, 0.001) and not bool(st3s.get("ring", true)) and _near(float(st3s.get("r", 0.0)), 2.0, 0.001),
		"%s/%s/%s" % [str(st1s), str(st2s), str(st3s)])
	ov3.free()


# ---------------------------------------------------------------------------
# v2.9.0：药分弹种联机（协议 4 / KIND_AMMO 255 / SUB_AMMO_FULL 7 / MSG_RP t=3）
# ---------------------------------------------------------------------------

func _am_buf(nid: int, slot: int, idx: int) -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.put_u8(3)
	b.put_u32(nid & 0xFFFFFFFF)
	b.put_u16(slot & 0xFFFF)
	b.put_u16(idx & 0xFFFF)
	b.seek(0)
	return b


func _test_ammo_net() -> void:
	var mscr = api.load_script("net/rp_net.gd")
	_check("AMNET.load", mscr != null)
	if mscr == null:
		return
	# 1) 编解码 round-trip / 快照大小 / 截断安全
	var sa := _sample_ammo()
	var bb := StreamPeerBuffer.new()
	codec.call("pack_ammo", bb, sa)
	var sz: int = (bb.data_array as PackedByteArray).size()
	var rt := _roundtrip(codec, "pack_ammo", "unpack_ammo", sa)
	var slots: Array = rt.get("slots", [])
	_check("AMNET.codec_roundtrip", slots.size() == 2 and int((slots[0] as Dictionary).get("selected", -1)) == 1
		and ((slots[0] as Dictionary).get("entries", []) as Array).size() == 4
		and int((((slots[0] as Dictionary).get("entries", []) as Array)[0] as Array)[1]) == 9
		and _near(float((slots[0] as Dictionary).get("reload_t", 0.0)), 3.5, 0.01)
		and _near(float((slots[1] as Dictionary).get("tow_t", 0.0)), 4.0, 0.01)
		and int((slots[0] as Dictionary).get("flags", 0)) == 3 and int(rt.get("_left", -1)) == 0, str(rt))
	# v2.10.0：附加字段 reload_eff（每槽 n × u16 0.01s）往返一致，协议仍为 4
	var re0: Array = (slots[0] as Dictionary).get("reload_eff", []) if slots.size() > 0 else []
	var re1: Array = (slots[1] as Dictionary).get("reload_eff", []) if slots.size() > 1 else []
	_check("AMNET.codec_reload_eff_roundtrip", re0.size() == 4 and re1.size() == 1
		and _near(float(re0[0]), 6.0, 0.01) and _near(float(re0[1]), 5.0, 0.01) and _near(float(re0[2]), 7.0, 0.01)
		and _near(float(re0[3]), 9.0, 0.01) and _near(float(re1[0]), 10.0, 0.01), str(re0) + " / " + str(re1))
	_check("AMNET.snapshot_size", sz == 69 and sz <= 96, "sz=%d" % sz)
	var tr_bad := 0
	for cut in [0, 1, 5, 20, 40, sz - 1]:
		var bt := StreamPeerBuffer.new()
		bt.data_array = (bb.data_array as PackedByteArray).slice(0, cut)
		bt.seek(0)
		if not (codec.call("unpack_ammo", bt) as Dictionary).is_empty():
			tr_bad += 1
	_check("AMNET.codec_truncated_safe", tr_bad == 0, "bad=%d" % tr_bad)
	# 2) 房主 _on_msg t=3：接受本队 / 拒绝无权（他队、未知载具、已毁、非法槽位、非法索引、截断）
	var fh := FakeHost.new()
	var fa := FakeAmmoNet.new()
	fh._ammo = fa
	var mh = mscr.new()
	mh.call("setup", fh, api)
	mh.set("role_override", 1)
	mh.call("on_match_started")
	var pteam: int = int(mh.call("_peer_team", 7))
	var fv := FakeVehNet.new()
	fv.team = pteam
	mh.set("_obj_override", {500: fv})
	mh.call("_on_msg", 7, _am_buf(500, 0, 3))
	var st_h: Dictionary = mh.get("stats")
	_check("AMNET.host_accept_own", fa.calls.size() == 1 and str(fa.calls[0][1]) == "shell" and int(fa.calls[0][2]) == 3
		and int(st_h.get("ammo_req", 0)) == 1 and int(st_h.get("ammo_accept", 0)) == 1 and int(st_h.get("ammo_reject", 0)) == 0, str(fa.calls))
	mh.call("_on_msg", 7, _am_buf(500, 1, 0))
	_check("AMNET.host_accept_tow_slot", fa.calls.size() == 2 and str(fa.calls[1][1]) == "tow", str(fa.calls))
	fv.team = pteam + 1
	mh.call("_on_msg", 7, _am_buf(500, 0, 1))
	_check("AMNET.host_reject_other_team", fa.calls.size() == 2 and int((mh.get("stats") as Dictionary).get("ammo_reject", 0)) == 1)
	fv.team = pteam
	mh.set("_obj_override", {})
	mh.call("_on_msg", 7, _am_buf(500, 0, 0))
	mh.set("_obj_override", {500: fv})
	fv.dead = true
	mh.call("_on_msg", 7, _am_buf(500, 0, 0))
	fv.dead = false
	mh.call("_on_msg", 7, _am_buf(500, 2, 0))
	fa.accept = false
	mh.call("_on_msg", 7, _am_buf(500, 0, 9))
	var rej: int = int((mh.get("stats") as Dictionary).get("ammo_reject", 0))
	_check("AMNET.host_reject_invalid", fa.calls.size() == 3 and str(fa.calls[2][1]) == "shell" and int(fa.calls[2][2]) == 9 and rej == 5,
		"rej=%d calls=%d" % [rej, fa.calls.size()])
	fa.accept = true
	var bt2 := StreamPeerBuffer.new()
	bt2.put_u8(3)
	bt2.put_u32(500)
	bt2.seek(0)
	mh.call("_on_msg", 7, bt2)
	_check("AMNET.host_truncated_reject", int((mh.get("stats") as Dictionary).get("ammo_reject", 0)) == 6 and fa.calls.size() == 3,
		"rej=%d calls=%d" % [int((mh.get("stats") as Dictionary).get("ammo_reject", 0)), fa.calls.size()])
	# 客户端角色不处理 t=3（仅房主 role==1）
	mh.set("role_override", 2)
	mh.call("_on_msg", 7, _am_buf(500, 0, 0))
	_check("AMNET.client_ignores_request", fa.calls.size() == 3 and int((mh.get("stats") as Dictionary).get("ammo_req", 0)) == 7,
		"req=%d calls=%d" % [int((mh.get("stats") as Dictionary).get("ammo_req", 0)), fa.calls.size()])
	# 3) 客户端只读落地：mp_client_ammo → host._mp_apply_ammo（不本地结算）
	var fh2 := FakeHost.new()
	fh2.mp_client = true
	var mc = mscr.new()
	mc.call("setup", fh2, api)
	mc.set("role_override", 2)
	mc.call("on_match_started")
	mc.call("mp_client_ammo", 401, sa, true)
	_check("AMNET.client_apply_snapshot", fh2.ammo_applied.size() == 1 and int(fh2.ammo_applied[0][0]) == 401
		and bool(fh2.ammo_applied[0][2]) and int((mc.get("stats") as Dictionary).get("ammo_rx", 0)) == 1, str(fh2.ammo_applied))
	# 4) 设置快照包含三项弹药设置 + 协议 4
	fh2.mp_client = false
	fh2.settings_v = {"difficulty": "平衡", "ammo_system": true, "ammo_auto_ai": true, "ammo_auto_player": false}
	var mh2 = mscr.new()
	mh2.call("setup", fh2, api)
	mh2.set("role_override", 1)
	mh2.call("on_match_started")
	var sd: Dictionary = mh2.call("mp_settings_dict")
	var sj := str(sd.get("json", ""))
	_check("AMNET.settings_has_ammo", int(sd.get("proto", 0)) == 4 and str(sd.get("version", "")) == "2.10.0"
		and sj.contains("ammo_system") and sj.contains("ammo_auto_ai") and sj.contains("ammo_auto_player"), sj)
	# 5) 协议 3 客户端被拒（客户端侧校验 + 房主侧 ACK 校验）
	var fo := FakeHost.new()
	fo.hash_v = 11
	var mo = mscr.new()
	mo.call("setup", fo, api)
	mo.set("role_override", 2)
	mo.call("on_match_started")
	var oldh := {"proto": 3, "version": "2.8.0", "seq": 0, "rp_on": true, "hash": 11,
		"json": JSON.stringify({"difficulty": "平衡"})}
	mo.call("mp_client_hello", oldh)
	_check("AMNET.proto3_client_rejected", int((mo.call("gate_info") as Dictionary).get("client_state", 0)) == 3
		and fo.applied.size() >= 1 and not bool(fo.applied[0][1]), str(fo.toasts))
	var fh3 := FakeHost.new()
	var mh3 = mscr.new()
	mh3.call("setup", fh3, api)
	mh3.set("role_override", 1)
	mh3.call("on_match_started")
	var fs := FakeSession.new()
	mh3.set("_session_override", fs)
	mh3.call("_on_msg", 9, _ack_buf("2.8.0", 3))
	_check("AMNET.proto3_ack_rejected", fs.rejected.size() == 1 and int(fs.rejected[0][0]) == 9
		and int((mh3.get("stats") as Dictionary).get("reject", 0)) == 1, str(fs.rejected))
	# 6) 设置关闭 ammo_system → 主机不收集弹药快照（回退原版）
	var fh4 := FakeHost.new()
	fh4.settings_v = {"difficulty": "平衡", "ammo_system": false, "ammo_auto_ai": true, "ammo_auto_player": false}
	var mh4 = mscr.new()
	mh4.call("setup", fh4, api)
	mh4.set("role_override", 1)
	mh4.call("on_match_started")
	var sd4: Dictionary = mh4.call("mp_settings_dict")
	_check("AMNET.settings_off_mirrored", str(sd4.get("json", "")).contains("\"ammo_system\":false"), str(sd4.get("json", "")))
