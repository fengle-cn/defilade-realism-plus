extends RefCounted
## Realism+ v2.9.0 联机适配 · 二进制编解码（纯函数，可无头单测）
## 所有函数只读写 StreamPeerBuffer，不触碰场景树/对象。
## v2.9.0（协议 4）：新增 pack_ammo/unpack_ammo（KIND_AMMO 255 弹药分弹种快照，含晚加入 SUB_AMMO_FULL）。
## v2.10.0 增补（协议保持 4）：pack_ammo/unpack_ammo 槽记录尾部追加 n × reload_eff u16（房主权威最终装填值，0.01s）。
## v2.7.0（协议 3）：pack_inf/unpack_inf 由 20 字节扩到 31 字节（追加 11 字节步兵创伤/士气状态）。

const VEIL_BASE := 27
const VEIL_COMP := 7
const CREW_BASE := 6
const CREW_MEMBER := 13
const INF_SIZE := 31
const INF_BASE := 20
const INF_EXTRA := 11
const SETTINGS_BASE := 12
const AMMO_SLOTS_MAX := 4
const AMMO_ENTRIES_MAX := 16
const AMMO_ENTRY_SIZE := 6   # def_index u16 + count u16 + max u16
const AMMO_SLOT_TAIL := 11   # reload_t half + tow_t half + shots u16 + ver u32 + flags u8
const AMMO_RELOAD_EXTRA := 2 # v2.10.0：每个条目追加 reload_eff u16（0.01s 精度，0=未知）；仅附加在槽记录尾部，协议仍为 4


static func _ds(v: float) -> int:
	return clampi(roundi(v * 10.0), 0, 65535)


static func _fds(i: int) -> float:
	return float(i) / 10.0


# ---------------- 载具 / 组件 ----------------

static func pack_veh(b: StreamPeerBuffer, d: Dictionary) -> void:
	b.put_u8(clampi(int(d.get("kind", 0)), 0, 255))
	b.put_float(float(d.get("hp", 0.0)))
	b.put_float(float(d.get("cap", 300.0)))
	b.put_u8(clampi(int(d.get("flags", 0)), 0, 255))
	b.put_half(float(d.get("fire_t", 0.0)))
	b.put_half(float(d.get("optics_t", 0.0)))
	b.put_float(float(d.get("lay_yaw", 0.0)))
	b.put_u8(clampi(int(d.get("era", 0)), 0, 255))
	b.put_half(float(d.get("ammo_fuse", -1.0)))
	b.put_half(float(d.get("tail", 0.0)))
	b.put_half(float(d.get("fire", 0.0)))
	b.put_u8(clampi(int(d.get("heli_flags", 0)), 0, 255))
	var comps: Array = d.get("comps", [])
	b.put_u8(clampi(comps.size(), 0, 255))
	for c in comps:
		if not (c is Dictionary):
			c = {}
		b.put_u8(clampi(int(c.get("i", 0)), 0, 255))
		b.put_float(float(c.get("hp", 0.0)))
		var cf := 0
		if bool(c.get("dead", false)):
			cf |= 1
		if bool(c.get("present", false)):
			cf |= 2
		b.put_u8(cf)
		b.put_u8(clampi(int(c.get("charges", 0)), 0, 255))
		b.put_u8(clampi(int(c.get("max_charges", 0)), 0, 255))


static func unpack_veh(b: StreamPeerBuffer) -> Dictionary:
	if b.get_available_bytes() < VEIL_BASE:
		return {}
	var kind := b.get_u8()
	var hp := b.get_float()
	var cap := b.get_float()
	var flags := b.get_u8()
	var fire_t := b.get_half()
	var optics_t := b.get_half()
	var lay_yaw := b.get_float()
	var era := b.get_u8()
	var ammo_fuse := b.get_half()
	var tail := b.get_half()
	var fire := b.get_half()
	var heli_flags := b.get_u8()
	var ncomp := b.get_u8()
	if b.get_available_bytes() < ncomp * VEIL_COMP:
		return {}
	var comps: Array = []
	for i in ncomp:
		var ci := b.get_u8()
		var chp := b.get_float()
		var cf := b.get_u8()
		var charges := b.get_u8()
		var maxc := b.get_u8()
		comps.append({"i": ci, "hp": chp, "dead": (cf & 1) != 0, "present": (cf & 2) != 0,
			"charges": charges, "max_charges": maxc})
	return {"kind": kind, "hp": hp, "cap": cap, "flags": flags, "fire_t": fire_t,
		"optics_t": optics_t, "lay_yaw": lay_yaw, "era": era, "ammo_fuse": ammo_fuse,
		"tail": tail, "fire": fire, "heli_flags": heli_flags, "comps": comps}


# ---------------- 乘员 ----------------

static func pack_crew(b: StreamPeerBuffer, d: Dictionary) -> void:
	var ms: Array = d.get("members", [])
	b.put_u8(clampi(int(d.get("slots", 0)), 0, 255))
	b.put_u8(clampi(int(d.get("alive", 0)), 0, 255))
	b.put_u16(clampi(int(d.get("killed", 0)), 0, 65535))
	b.put_u8(clampi(int(d.get("flags", 0)), 0, 255))
	b.put_u8(clampi(ms.size(), 0, 255))
	for mv in ms:
		var m: Dictionary = mv if mv is Dictionary else {}
		var slot := int(m.get("slot", -1))
		var swap_to := int(m.get("swap_to", -1))
		var swap_from := int(m.get("swap_from", -1))
		b.put_u8(255 if slot < 0 or slot > 254 else slot)
		b.put_u8(clampi(int(m.get("state", 0)), 0, 255))
		b.put_u8(clampi(int(m.get("pre", 0)), 0, 255))
		b.put_u8(255 if swap_to < 0 or swap_to > 254 else swap_to)
		b.put_u8(255 if swap_from < 0 or swap_from > 254 else swap_from)
		b.put_half(float(m.get("stun", 0.0)))
		b.put_half(float(m.get("swap_t", 0.0)))
		b.put_half(float(m.get("fresh", 0.0)))
		b.put_half(float(m.get("lock", 0.0)))


static func unpack_crew(b: StreamPeerBuffer) -> Dictionary:
	if b.get_available_bytes() < CREW_BASE:
		return {}
	var slots := b.get_u8()
	var alive := b.get_u8()
	var killed := b.get_u16()
	var flags := b.get_u8()
	var nmem := b.get_u8()
	if b.get_available_bytes() < nmem * CREW_MEMBER:
		return {}
	var ms: Array = []
	for i in nmem:
		var slot := b.get_u8()
		var state := b.get_u8()
		var pre := b.get_u8()
		var swap_to := b.get_u8()
		var swap_from := b.get_u8()
		var stun := b.get_half()
		var swap_t := b.get_half()
		var fresh := b.get_half()
		var lock := b.get_half()
		ms.append({"slot": -1 if slot == 255 else int(slot), "state": state, "pre": pre,
			"swap_to": -1 if swap_to == 255 else int(swap_to),
			"swap_from": -1 if swap_from == 255 else int(swap_from),
			"stun": stun, "swap_t": swap_t, "fresh": fresh, "lock": lock})
	return {"slots": slots, "alive": alive, "killed": killed, "flags": flags, "members": ms}


# ---------------- 步兵 RP 状态 ----------------

static func pack_inf(b: StreamPeerBuffer, d: Dictionary) -> void:
	var w: Array = d.get("wound", [0.0, 0.0, 0.0, 0.0])
	if w.size() < 4:
		w = [0.0, 0.0, 0.0, 0.0]
	b.put_u16(_ds(float(w[0])))
	b.put_u16(_ds(float(w[1])))
	b.put_u16(_ds(float(w[2])))
	b.put_u16(_ds(float(w[3])))
	b.put_u8(clampi(roundi(float(d.get("stress", 0.0)) * 2.0), 0, 200))
	b.put_u16(clampi(roundi(float(d.get("xp", 0.0))), 0, 65535))
	b.put_u16(_ds(float(d.get("aid_t", 0.0))))
	b.put_u16(_ds(float(d.get("stab_t", 0.0))))
	b.put_u8(clampi(roundi(float(d.get("faked", 0.0)) * 10.0), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("exec_t", 0.0)) * 10.0), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("scav_t", 0.0)) * 10.0), 0, 255))
	b.put_u8(clampi(int(d.get("flags", 0)), 0, 255))
	b.put_u8(clampi(int(d.get("cause", 0)), 0, 255))
	# ---- v2.7.0 追加 11 字节（协议 3）----
	b.put_u8(clampi(roundi(float(d.get("pain", 0.0))), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("shock", 0.0))), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("wound_load", 0.0))), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("fracture_t", 0.0))), 0, 255))
	b.put_u8(clampi(int(d.get("fracture_part", 0)), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("crush_t", 0.0))), 0, 255))
	b.put_u8(clampi(int(d.get("organ_hits", 0)), 0, 255))
	b.put_u8(clampi(int(d.get("flags2", 0)), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("squad_morale", 0.0))), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("team_morale", 0.0))), 0, 255))
	b.put_u8(clampi(roundi(float(d.get("comms_t", 0.0))), 0, 255))


static func unpack_inf(b: StreamPeerBuffer) -> Dictionary:
	if b.get_available_bytes() < INF_SIZE:
		return {}
	var bleed := b.get_u16()
	var leg := b.get_u16()
	var arm := b.get_u16()
	var head := b.get_u16()
	var stress_q := b.get_u8()
	var xp := b.get_u16()
	var aid := b.get_u16()
	var stab := b.get_u16()
	var faked := b.get_u8()
	var exec_t := b.get_u8()
	var scav_t := b.get_u8()
	var flags := b.get_u8()
	var cause := b.get_u8()
	var pain := b.get_u8()
	var shock := b.get_u8()
	var wound_load := b.get_u8()
	var fracture_t := b.get_u8()
	var fracture_part := b.get_u8()
	var crush_t := b.get_u8()
	var organ_hits := b.get_u8()
	var flags2 := b.get_u8()
	var squad_morale := b.get_u8()
	var team_morale := b.get_u8()
	var comms_t := b.get_u8()
	return {"wound": [_fds(bleed), _fds(leg), _fds(arm), _fds(head)],
		"stress": float(stress_q) * 0.5, "xp": float(xp),
		"aid_t": _fds(aid), "stab_t": _fds(stab),
		"faked": float(faked) / 10.0, "exec_t": float(exec_t) / 10.0,
		"scav_t": float(scav_t) / 10.0, "flags": flags, "cause": cause,
		"pain": float(pain), "shock": float(shock), "wound_load": float(wound_load),
		"fracture_t": float(fracture_t), "fracture_part": fracture_part,
		"crush_t": float(crush_t), "organ_hits": organ_hits, "flags2": flags2,
		"squad_morale": float(squad_morale), "team_morale": float(team_morale),
		"comms_t": float(comms_t)}


# ---------------- 弹药分弹种快照（v2.9.0 / KIND_AMMO 255 / SUB_AMMO_FULL 7） ----------------
# 载荷：nslots u8；每槽：slot u8, selected u8, n u8,
#   n × {def_index u16, count u16, max u16},
#   reload_t half, tow_t half, shots u16, ver u32, flags u8,
#   v2.10.0 附加：n × reload_eff u16（房主权威最终装填值，单位 0.01s；0=未提供）

static func pack_ammo(b: StreamPeerBuffer, d: Dictionary) -> void:
	var slots: Array = d.get("slots", [])
	var valid: Array = []
	for sv in slots:
		if sv is Dictionary and valid.size() < AMMO_SLOTS_MAX:
			valid.append(sv)
	b.put_u8(valid.size())
	for sv in valid:
		var s: Dictionary = sv
		b.put_u8(clampi(int(s.get("slot", 0)), 0, 255))
		b.put_u8(clampi(int(s.get("selected", 0)), 0, 255))
		var ents: Array = s.get("entries", [])
		var n: int = mini(ents.size(), AMMO_ENTRIES_MAX)
		b.put_u8(n)
		for i in n:
			var e = ents[i]
			var di := 0
			var cnt := 0
			var mx := 0
			if e is Array and (e as Array).size() >= 3:
				di = int(e[0])
				cnt = int(e[1])
				mx = int(e[2])
			b.put_u16(clampi(di, 0, 65535))
			b.put_u16(clampi(cnt, 0, 65535))
			b.put_u16(clampi(mx, 0, 65535))
		b.put_half(float(s.get("reload_t", 0.0)))
		b.put_half(float(s.get("tow_t", 0.0)))
		b.put_u16(clampi(int(s.get("shots", 0)), 0, 65535))
		b.put_u32(int(s.get("ver", 0)) & 0xFFFFFFFF)
		b.put_u8(clampi(int(s.get("flags", 0)), 0, 255))
		var re = s.get("reload_eff", null)
		var re_arr: Array = re if re is Array else []
		for i in n:
			var cs := 0
			if i < re_arr.size():
				var rv := float(re_arr[i])
				if rv > 0.0:
					cs = clampi(roundi(rv * 100.0), 1, 65535)
			b.put_u16(cs)


static func unpack_ammo(b: StreamPeerBuffer) -> Dictionary:
	if b.get_available_bytes() < 1:
		return {}
	var nslots := b.get_u8()
	if nslots > AMMO_SLOTS_MAX:
		return {}
	var slots: Array = []
	for _si in nslots:
		if b.get_available_bytes() < 3:
			return {}
		var slot := b.get_u8()
		var selected := b.get_u8()
		var n := b.get_u8()
		if n > AMMO_ENTRIES_MAX:
			return {}
		if b.get_available_bytes() < n * AMMO_ENTRY_SIZE + AMMO_SLOT_TAIL + n * AMMO_RELOAD_EXTRA:
			return {}
		var entries: Array = []
		for _ei in n:
			var di := b.get_u16()
			var cnt := b.get_u16()
			var mx := b.get_u16()
			entries.append([di, cnt, mx])
		var reload_t := b.get_half()
		var tow_t := b.get_half()
		var shots := b.get_u16()
		var ver_u := b.get_u32()
		var ver := ver_u if ver_u < 0x80000000 else ver_u - 0x100000000
		var flags := b.get_u8()
		var reload_eff: Array = []
		for _ri in n:
			reload_eff.append(float(b.get_u16()) / 100.0)
		slots.append({"slot": slot, "selected": selected, "entries": entries,
			"reload_t": reload_t, "tow_t": tow_t, "shots": shots, "ver": ver, "flags": flags,
			"reload_eff": reload_eff})
	return {"slots": slots}


# ---------------- 设置快照 / 握手载荷 ----------------

static func pack_settings(b: StreamPeerBuffer, d: Dictionary) -> void:
	b.put_u16(clampi(int(d.get("proto", 0)), 0, 65535))
	b.put_utf8_string(str(d.get("version", "")))
	b.put_u32(int(d.get("seq", 0)) & 0xFFFFFFFF)
	b.put_u8(1 if bool(d.get("rp_on", true)) else 0)
	b.put_u32(int(d.get("hash", 0)) & 0xFFFFFFFF)
	b.put_utf8_string(str(d.get("json", "{}")))


static func unpack_settings(b: StreamPeerBuffer) -> Dictionary:
	if b.get_available_bytes() < SETTINGS_BASE:
		return {}
	var proto := b.get_u16()
	var version := b.get_utf8_string()
	if b.get_available_bytes() < 9:
		return {}
	var seq := b.get_u32()
	var rp_on := b.get_u8() != 0
	var hash_u := b.get_u32()
	if b.get_available_bytes() < 4:
		return {}
	var json := b.get_utf8_string()
	var hash_i := hash_u if hash_u < 0x80000000 else hash_u - 0x100000000
	return {"proto": proto, "version": version, "seq": seq, "rp_on": rp_on,
		"hash": hash_i, "json": json}
