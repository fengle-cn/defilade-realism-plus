extends "res://scripts/vehicles/vehicle_crew.gd"

# crew_refinement · T2/T5 乘员状态机
# 运行时子类：extends 原版 VehicleCrew，通过 set_script 注入；仅单机门控开启时生效。
# 状态：NORMAL(0) / STUNNED(1) / INJURED(2) / DEAD(3) / ESCAPED(4)
# 岗位（槽位）：slots 0..n-1，cr_roles[slot] = 角色 id（0 驾驶员 / 1 炮手 / 2 车长 / 3 装填手）

const CR_COMMANDER := 2
const CR_LOADER := 3
const CR_ROLE_TAG := ["DRIVER", "GUNNER", "COMMANDER", "LOADER"]
const CR_ROLE_ZH := {"DRIVER": "驾驶员", "GUNNER": "炮手", "COMMANDER": "车长", "LOADER": "装填手"}
const CR_ST_NORMAL := 0
const CR_ST_STUNNED := 1
const CR_ST_INJURED := 2
const CR_ST_DEAD := 3
const CR_ST_ESCAPED := 4
const CR_STATE_NAME := ["NORMAL", "STUNNED", "INJURED", "DEAD", "ESCAPED"]
const CR_STATE_ZH := ["正常", "昏迷", "受伤", "死亡", "已撤离"]
const CR_STUN_TIME := 4.0
const CR_SWAP_TIME := 2.0
const CR_SWAP_DEBUFF_TIME := 5.0
const CR_SWAP_DEBUFF_MULT := 0.8
const CR_SWAP_LOCK_TIME := 8.0
const CR_INJURY_MULT := 0.5
const CR_EMPTY_LOADER_MULT := 2.0
const CR_MIN_CREW := 1

# 空岗接替优先顺序（按角色 id）：炮手空 -> 车长/装填手/驾驶员；驾驶员空 -> 车长/装填手/炮手；
# 装填手空 -> 车长/炮手（带走炮手前先检查炮手位能否回填）；车长空 -> 不补。
const CR_PRIORITY := {
	1: [2, 3, 0],
	0: [2, 3, 1],
	3: [2, 1],
	2: [],
}

var cr_active := false
# v2.5.0：联机客户端 puppet——只接收并显示房主同步的乘员状态，不执行任何随机/结算/计时推进
var cr_net_puppet := false
var cr_roles: Array = []
var cr_slot_n := 0
var cr_members: Array = []
var cr_next_id := 1
var cr_in_hit_at := false
var cr_hit_through := 0.0
var cr_hit_at := Vector3.ZERO
var cr_deathtouch := false
var cr_knocked_done := false
var cr_last_event := ""
var cr_events: Array = []
var cr_knock_hook := Callable()
var _cr_gate_node = null

# v2.3.3 性能：空闲物理帧休眠。无昏迷/换岗/逃兵队列/计时器时，用 set_physics_process(false)
# 停掉引擎每物理帧回调，1 秒心跳重评一次；任何命中/击杀/撤离/换岗事件立即唤醒。
# 注意：自测是直接调用 _physics_process(dt)（绕过引擎调度），所以休眠只影响引擎路径，
# 不改变方法体语义，计时/死亡判定/位置同步行为不变。
var cr_phys_sleep := false
var cr_vac_ok := {}      # slot -> true：已确认“无人可补”的空槽，避免每帧重扫换岗搜索

# ---------------------------------------------------------------------------
# 门控 / 工具
# ---------------------------------------------------------------------------

func _cr_gate():
	if _cr_gate_node != null and is_instance_valid(_cr_gate_node):
		return _cr_gate_node
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	for g in t.get_nodes_in_group("cr_crew_subsystem"):
		if g != null and is_instance_valid(g) and g.has_method("cr_is_active"):
			_cr_gate_node = g
			return _cr_gate_node
	return null

func cr_log(txt: String) -> void:
	cr_last_event = txt
	cr_events.append(txt)
	if cr_events.size() > 80:
		cr_events.pop_front()
	var gate = _cr_gate()
	if gate != null and gate.has_method("cr_log"):
		gate.call("cr_log", "crew", txt)
	else:
		print("[crew_refinement] " + txt)

func _cr_live() -> bool:
	if not cr_active and not cr_net_puppet:
		return false
	var g = _cr_gate()
	if g == null:
		return false
	if cr_net_puppet:
		return bool(g.call("cr_is_puppet"))
	return bool(g.call("cr_is_active"))

func _cr_new_member(slot: int) -> Dictionary:
	var id := cr_next_id
	cr_next_id += 1
	return {"id": id, "slot": slot, "state": CR_ST_NORMAL, "pre": CR_ST_NORMAL, "stun": 0.0,
		"swap_t": 0.0, "swap_to": -1, "swap_from": -1, "fresh": 0.0, "lock": 0.0}

func _cr_slot_of_role(role: int) -> int:
	for s in cr_slot_n:
		if int(cr_roles[s]) == role:
			return s
	return -1

func _cr_member_at(slot: int) -> int:
	for i in cr_members.size():
		if int(cr_members[i]["slot"]) == slot:
			return i
	return -1

func _cr_role_tag(slot: int) -> String:
	if slot >= 0 and slot < cr_roles.size():
		return str(CR_ROLE_TAG[int(cr_roles[slot])])
	return "?"

func _cr_random_living() -> int:
	var pool := []
	for i in cr_members.size():
		var st := int(cr_members[i]["state"])
		if st == CR_ST_NORMAL or st == CR_ST_INJURED or st == CR_ST_STUNNED:
			pool.append(i)
	if pool.is_empty():
		return -1
	return int(pool[randi() % pool.size()])

# ---------------------------------------------------------------------------
# 生命周期
# ---------------------------------------------------------------------------

func setup(v: Vehicle, g: Node) -> void:
	var gate = _cr_gate()
	cr_active = gate != null and bool(gate.call("cr_is_active"))
	cr_net_puppet = gate != null and not cr_active and bool(gate.call("cr_is_puppet"))
	if not cr_active and not cr_net_puppet:
		super.setup(v, g)
		return
	vehicle = v
	game = g
	_cr_build_slots(v, gate)
	cr_log("setup kind=%d slots=%d roles=%s puppet=%s" % [v.kind, cr_slot_n, str(cr_roles), str(cr_net_puppet)])
	if cr_slot_n > 0 and not cr_net_puppet:
		Veterancy.man_hull(g, self)
		# Veterancy.man_hull 会把 records 重置为 [null, null]；补回槽位长度
		while records.size() < cr_slot_n:
			records.append(null)
		while men.size() < cr_slot_n:
			men.append(null)
			alive.append(false)
			filler.append(null)


## v2.5.0：按乘员表重建槽位/成员（host 完整模式与客户端 puppet 共用）
func _cr_build_slots(v, gate) -> void:
	var roles: Array = gate.call("cr_roles_for", v.kind) if v != null else []
	cr_roles = roles.duplicate()
	cr_slot_n = cr_roles.size()
	alive = []
	men = []
	records = []
	filler = []
	cr_members = []
	cr_next_id = 1
	cr_deathtouch = false
	cr_knocked_done = false
	cr_vac_ok.clear()
	for s in cr_slot_n:
		alive.append(true)
		men.append(null)
		records.append(null)
		filler.append(null)
		cr_members.append(_cr_new_member(s))


## v2.5.0：联机客户端 puppet 初始化（对已存在的乘员节点重新 set_script 后调用）
func cr_net_puppet_setup(v, g) -> void:
	var gate = _cr_gate()
	if gate == null or not bool(gate.call("cr_is_puppet")):
		return
	cr_active = false
	cr_net_puppet = true
	vehicle = v
	game = g
	if v != null:
		_cr_build_slots(v, gate)
		cr_log("puppet setup kind=%d slots=%d roles=%s" % [v.kind, cr_slot_n, str(cr_roles)])


func cr_is_net_puppet() -> bool:
	return cr_net_puppet


## 房主侧：乘员细化是否真的在结算（供 NetPart 决定是否收集/发送乘员状态）
func cr_is_net_active() -> bool:
	return cr_active and not cr_net_puppet and _cr_live()


## 房主（完整模式）导出乘员状态
func cr_net_snapshot() -> Dictionary:
	var ms: Array = []
	for m in cr_members:
		ms.append({"slot": int(m.get("slot", 0)), "state": int(m.get("state", 0)),
			"pre": int(m.get("pre", 0)), "stun": float(m.get("stun", 0.0)),
			"swap_to": int(m.get("swap_to", -1)), "swap_from": int(m.get("swap_from", -1)),
			"swap_t": float(m.get("swap_t", 0.0)), "fresh": float(m.get("fresh", 0.0)),
			"lock": float(m.get("lock", 0.0))})
	var abits := 0
	for s in mini(cr_slot_n, 8):
		if s < alive.size() and bool(alive[s]):
			abits |= 1 << s
	var fl := 0
	if cr_deathtouch:
		fl |= 1
	if cr_knocked_done:
		fl |= 2
	return {"slots": cr_slot_n, "alive": abits, "killed": killed, "flags": fl, "members": ms}


## 房主侧供 NetPart 做变化检测的签名（与面板显示相关字段一致）
func cr_net_sig() -> String:
	var abits := 0
	for s in mini(cr_slot_n, 8):
		if s < alive.size() and bool(alive[s]):
			abits |= 1 << s
	return "%d|%d|%d|%d|%s" % [abits, killed, 1 if cr_deathtouch else 0, 1 if cr_knocked_done else 0, cr_status_sig()]


## 联机客户端：应用房主同步的乘员状态（只写状态，不触发任何结算）
func cr_net_apply(d: Dictionary) -> void:
	if not cr_net_puppet:
		return
	var slots := int(d.get("slots", 0))
	if slots != cr_slot_n or cr_members.size() != slots:
		var gate = _cr_gate()
		if gate != null and vehicle != null and is_instance_valid(vehicle):
			_cr_build_slots(vehicle, gate)
		if slots != cr_slot_n:
			return
	var abits := int(d.get("alive", 0))
	for s in cr_slot_n:
		alive[s] = (abits & (1 << s)) != 0
	killed = int(d.get("killed", 0))
	var fl := int(d.get("flags", 0))
	cr_deathtouch = (fl & 1) != 0
	cr_knocked_done = (fl & 2) != 0
	var ms: Array = d.get("members", [])
	for i in range(mini(ms.size(), cr_members.size())):
		var src = ms[i]
		if not (src is Dictionary):
			continue
		var m: Dictionary = cr_members[i]
		m["slot"] = int((src as Dictionary).get("slot", -1))
		m["state"] = int((src as Dictionary).get("state", 0))
		m["pre"] = int((src as Dictionary).get("pre", 0))
		m["stun"] = float((src as Dictionary).get("stun", 0.0))
		m["swap_to"] = int((src as Dictionary).get("swap_to", -1))
		m["swap_from"] = int((src as Dictionary).get("swap_from", -1))
		m["swap_t"] = float((src as Dictionary).get("swap_t", 0.0))
		m["fresh"] = float((src as Dictionary).get("fresh", 0.0))
		m["lock"] = float((src as Dictionary).get("lock", 0.0))
	cr_vac_ok.clear()


## 客户端 puppet 的显示倒计时（只减显示用秒数，不改变状态/不触发结算；房主状态随后覆盖）
func _cr_net_display_tick(delta: float) -> void:
	for i in cr_members.size():
		var m: Dictionary = cr_members[i]
		if int(m["state"]) == CR_ST_STUNNED and float(m["stun"]) > 0.0:
			m["stun"] = maxf(0.05, float(m["stun"]) - delta)
		if float(m["swap_t"]) > 0.0:
			m["swap_t"] = maxf(0.0, float(m["swap_t"]) - delta)
		if float(m["fresh"]) > 0.0:
			m["fresh"] = maxf(0.0, float(m["fresh"]) - delta)
		if float(m["lock"]) > 0.0:
			m["lock"] = maxf(0.0, float(m["lock"]) - delta)

func seats() -> int:
	if _cr_live():
		return cr_slot_n
	return super.seats()

func has(role: int) -> bool:
	if _cr_live():
		return role >= 0 and role < cr_slot_n and bool(alive[role])
	return super.has(role)

func can_drive() -> bool:
	if not _cr_live():
		return super.can_drive()
	if cr_slot_n == 0:
		return true
	var s := _cr_slot_of_role(0)
	if s < 0:
		return super.can_drive()
	return _cr_operational(s)

func can_shoot() -> bool:
	if not _cr_live():
		return super.can_shoot()
	if cr_slot_n == 0:
		return true
	var s := _cr_slot_of_role(1)
	if s < 0:
		s = _cr_slot_of_role(CR_COMMANDER)
	if s < 0:
		return true
	return _cr_operational(s)

func wants(role: int) -> bool:
	if _cr_live():
		var gate = _cr_gate()
		if gate != null and bool(gate.call("cr_infantry_refill_allowed")):
			return role >= 0 and role < cr_slot_n and not bool(alive[role])\
				and vehicle != null and is_instance_valid(vehicle) and not vehicle.dead
		return false
	return super.wants(role)

func _cr_operational(slot: int) -> bool:
	var mi := _cr_member_at(slot)
	if mi < 0:
		return slot >= 0 and slot < alive.size() and bool(alive[slot])
	var st := int(cr_members[mi]["state"])
	return st == CR_ST_NORMAL or st == CR_ST_INJURED

func slot_efficiency(slot: int) -> float:
	if not _cr_live():
		return 1.0
	var mi := _cr_member_at(slot)
	if mi < 0:
		return 1.0 if (slot >= 0 and slot < alive.size() and bool(alive[slot])) else 0.0
	var m: Dictionary = cr_members[mi]
	var st := int(m["state"])
	if st == CR_ST_DEAD or st == CR_ST_ESCAPED or st == CR_ST_STUNNED:
		return 0.0
	var e := 1.0
	if st == CR_ST_INJURED:
		e *= CR_INJURY_MULT
	if float(m["fresh"]) > 0.0:
		e *= CR_SWAP_DEBUFF_MULT
	return e

# 装填/射击节拍倍率：装填手空/昏迷 -> x2.0；受伤/换岗减益按效率倒数放大；炮手同理。
func reload_multiplier() -> float:
	if not _cr_live() or cr_slot_n == 0:
		return 1.0
	var mult := 1.0
	var gs := _cr_slot_of_role(1)
	if gs < 0:
		gs = _cr_slot_of_role(CR_COMMANDER)
	if gs >= 0:
		var ge := slot_efficiency(gs)
		if ge <= 0.0:
			return CR_EMPTY_LOADER_MULT
		mult *= 1.0 / maxf(ge, 0.01)
	var ls := _cr_slot_of_role(CR_LOADER)
	if ls >= 0:
		var le := slot_efficiency(ls)
		if le <= 0.0:
			mult *= CR_EMPTY_LOADER_MULT
		else:
			mult *= 1.0 / maxf(le, 0.01)
	return mult

# ---------------------------------------------------------------------------
# 伤害入口
# ---------------------------------------------------------------------------

func cr_begin_hit(through: float, at: Vector3) -> void:
	_cr_wake()
	cr_in_hit_at = true
	cr_hit_through = through
	cr_hit_at = at

func cr_end_hit() -> void:
	cr_in_hit_at = false

# 兼容入口：原版 _hit_at 调用 crew.kill(role, world)
func kill(role: int, at: Vector3, in_seat: bool = false, smoke: bool = true) -> void:
	if not _cr_live():
		super.kill(role, at, in_seat, smoke)
		return
	if cr_net_puppet:
		return
	_cr_wake()
	if role < 0 or role >= cr_slot_n:
		return
	if cr_in_hit_at:
		apply_hit(role, vehicle.last_zone if vehicle != null else -1, cr_hit_through, 1.0, at)
		return
	if not bool(alive[role]):
		return
	var mi := _cr_member_at(role)
	if mi < 0:
		return
	_cr_kill_member(mi, at, in_seat, smoke)

# 穿透命中后的状态映射：普通 10% 死亡 / 30% 受伤 / 60% 昏迷；重伤(through >= 2×ROCKET_ARMOUR) 20/40/40。
func apply_hit(role: int, zone: int, through: float, damage: float, at: Vector3 = Vector3.ZERO) -> void:
	if not _cr_live():
		return
	if cr_net_puppet:
		return
	_cr_wake()
	if role < 0 or role >= cr_slot_n:
		return
	var mi := _cr_member_at(role)
	if mi < 0:
		mi = _cr_random_living()
	if mi < 0:
		return
	var m: Dictionary = cr_members[mi]
	var st := int(m["state"])
	if st == CR_ST_DEAD or st == CR_ST_ESCAPED:
		return
	var severe: bool = through >= 2.0 * Vehicle.ROCKET_ARMOUR
	var p_dead: float = 0.20 if severe else 0.10
	var p_inj: float = 0.40 if severe else 0.30
	var r := randf()
	var pos := at
	if pos == Vector3.ZERO and vehicle != null and is_instance_valid(vehicle):
		pos = vehicle.global_position
	var tag := _cr_role_tag(role)
	if r < p_dead:
		cr_log("hit %s zone=%d through=%.1f severe=%s roll=%.3f -> DEAD" % [tag, zone, through, str(severe), r])
		_cr_kill_member(mi, pos, false, true)
	elif r < p_dead + p_inj:
		if st != CR_ST_INJURED:
			if st == CR_ST_STUNNED:
				m["pre"] = CR_ST_INJURED
			else:
				m["state"] = CR_ST_INJURED
		cr_log("hit %s zone=%d through=%.1f severe=%s roll=%.3f -> INJURED" % [tag, zone, through, str(severe), r])
	else:
		if st != CR_ST_STUNNED:
			m["pre"] = CR_ST_INJURED if st == CR_ST_INJURED else CR_ST_NORMAL
		m["state"] = CR_ST_STUNNED
		m["stun"] = CR_STUN_TIME
		if int(m["swap_to"]) >= 0:
			_cr_abort_swap(mi)
		cr_log("hit %s zone=%d through=%.1f severe=%s roll=%.3f -> STUNNED %.1fs" % [tag, zone, through, str(severe), r, CR_STUN_TIME])
		_cr_refresh_driver_state()

func _cr_refresh_driver_state() -> void:
	if vehicle == null or not is_instance_valid(vehicle) or vehicle.dead:
		return
	if not can_drive():
		vehicle.cancel_orders()
		vehicle.stop()
		vehicle._speed = 0.0

func _cr_kill_member(mi: int, at: Vector3, in_seat: bool, smoke: bool) -> void:
	if mi < 0 or mi >= cr_members.size():
		return
	var m: Dictionary = cr_members[mi]
	if int(m["state"]) == CR_ST_DEAD:
		return
	var s := int(m["slot"])
	if int(m["swap_to"]) >= 0:
		m["swap_to"] = -1
		m["swap_from"] = -1
		m["swap_t"] = 0.0
	m["state"] = CR_ST_DEAD
	m["pre"] = CR_ST_NORMAL
	m["stun"] = 0.0
	m["fresh"] = 0.0
	m["lock"] = 0.0
	m["slot"] = -1
	var tag := _cr_role_tag(s) if s >= 0 else "TRANSIT"
	cr_log("member %d %s (slot %d) DEAD in_seat=%s" % [int(m["id"]), tag, s, str(in_seat)])
	if s >= 0 and s < cr_slot_n and bool(alive[s]):
		super.kill(s, at, in_seat, smoke)

# 全车乘员死亡（弹药架/殉爆/落空等）：不进入撤离队列
func _cr_kill_all_aboard(reason: String) -> void:
	cr_log("all aboard killed: " + reason)
	_escape_queue.clear()
	for i in cr_members.size():
		var m: Dictionary = cr_members[i]
		var st := int(m["state"])
		if st == CR_ST_DEAD or st == CR_ST_ESCAPED:
			continue
		var s := int(m["slot"])
		m["state"] = CR_ST_DEAD
		m["pre"] = CR_ST_NORMAL
		m["stun"] = 0.0
		m["swap_t"] = 0.0
		m["swap_to"] = -1
		m["swap_from"] = -1
		m["fresh"] = 0.0
		m["lock"] = 0.0
		m["slot"] = -1
		killed += 1
		if s >= 0 and s < cr_slot_n:
			alive[s] = false
			men[s] = null
			var rec = records[s]
			records[s] = null
			if rec != null:
				Veterancy.seat_killed(game, rec)

# ---------------------------------------------------------------------------
# 换岗
# ---------------------------------------------------------------------------

func _cr_can_move(mi: int, locked: Array) -> bool:
	if mi in locked:
		return false
	var m: Dictionary = cr_members[mi]
	var st := int(m["state"])
	if st != CR_ST_NORMAL and st != CR_ST_INJURED:
		return false
	if int(m["swap_to"]) >= 0:
		return false
	if float(m["lock"]) > 0.0:
		return false
	if int(m["slot"]) < 0:
		return false
	return true

func _cr_find_mover(vacant_slot: int, locked: Array) -> int:
	var role := int(cr_roles[vacant_slot])
	var prio: Array = CR_PRIORITY.get(role, [])
	for pr_v in prio:
		var pr := int(pr_v)
		var os := _cr_slot_of_role(pr)
		if os < 0 or os == vacant_slot:
			continue
		var mi := _cr_member_at(os)
		if mi < 0 or mi in locked:
			continue
		if not _cr_can_move(mi, locked):
			continue
		if pr == CR_COMMANDER:
			return mi
		if role == CR_LOADER:
			# 炮手 -> 装填手：先看炮手位空出后能否由非关键岗位回填，否则宁可空着装填手(装填 x2)
			var l2 := locked.duplicate()
			l2.append(mi)
			if _cr_backfill_ok(os, l2):
				return mi
			continue
		if pr == CR_LOADER:
			return mi
		# 关键岗位互换（驾驶员 <-> 炮手）：最后手段
		return mi
	return -1

func _cr_backfill_ok(vacant_slot: int, locked: Array) -> bool:
	var role := int(cr_roles[vacant_slot])
	var prio: Array = CR_PRIORITY.get(role, [])
	for pr_v in prio:
		var pr := int(pr_v)
		if pr != CR_COMMANDER and pr != CR_LOADER:
			continue
		var os := _cr_slot_of_role(pr)
		if os < 0 or os == vacant_slot:
			continue
		var mi := _cr_member_at(os)
		if mi < 0 or mi in locked:
			continue
		if _cr_can_move(mi, locked):
			return true
	return false

func _cr_start_swap(mi: int, target: int) -> void:
	var m: Dictionary = cr_members[mi]
	var org := int(m["slot"])
	if org < 0:
		return
	m["swap_from"] = org
	m["swap_to"] = target
	m["swap_t"] = CR_SWAP_TIME
	m["lock"] = CR_SWAP_LOCK_TIME
	alive[org] = false
	cr_log("swap start: member %d %s(slot%d) -> %s(slot%d) %.1fs" % [int(m["id"]), _cr_role_tag(org), org, _cr_role_tag(target), target, CR_SWAP_TIME])
	if int(cr_roles[org]) == 0:
		_cr_refresh_driver_state()

func _cr_abort_swap(mi: int) -> void:
	var m: Dictionary = cr_members[mi]
	if int(m["swap_to"]) < 0:
		return
	var tgt := int(m["swap_to"])
	var org := int(m["swap_from"])
	m["swap_to"] = -1
	m["swap_from"] = -1
	m["swap_t"] = 0.0
	if org >= 0 and _cr_member_at(org) < 0 and not bool(alive[org]):
		m["slot"] = org
		alive[org] = true
		cr_log("swap aborted: member %d back to %s(slot%d)" % [int(m["id"]), _cr_role_tag(org), org])
	elif tgt >= 0 and _cr_member_at(tgt) < 0 and not bool(alive[tgt]):
		m["slot"] = tgt
		alive[tgt] = true
		m["fresh"] = CR_SWAP_DEBUFF_TIME
		cr_log("swap aborted: member %d lands at %s(slot%d)" % [int(m["id"]), _cr_role_tag(tgt), tgt])
	else:
		m["slot"] = -1
		for s in cr_slot_n:
			if _cr_member_at(s) < 0 and not bool(alive[s]):
				m["slot"] = s
				alive[s] = true
				break

func _cr_complete_swap(mi: int) -> void:
	var m: Dictionary = cr_members[mi]
	var tgt := int(m["swap_to"])
	var org := int(m["swap_from"])
	m["swap_to"] = -1
	m["swap_from"] = -1
	m["swap_t"] = 0.0
	if tgt < 0 or tgt >= cr_slot_n:
		return
	if _cr_member_at(tgt) >= 0 or bool(alive[tgt]):
		# 目标已被占（极端情况）：能回原槽就回，否则找空槽
		if org >= 0 and _cr_member_at(org) < 0 and not bool(alive[org]):
			m["slot"] = org
			alive[org] = true
		else:
			m["slot"] = -1
			for s in cr_slot_n:
				if _cr_member_at(s) < 0 and not bool(alive[s]):
					m["slot"] = s
					alive[s] = true
					break
		return
	m["slot"] = tgt
	m["fresh"] = CR_SWAP_DEBUFF_TIME
	alive[tgt] = true
	men[tgt] = men[org] if org >= 0 and org < men.size() else null
	records[tgt] = records[org] if org >= 0 and org < records.size() else null
	if org >= 0 and org < men.size():
		men[org] = null
		records[org] = null
	cr_log("swap done: member %d now %s(slot%d), debuff %.0fs" % [int(m["id"]), _cr_role_tag(tgt), tgt, CR_SWAP_DEBUFF_TIME])
	if vehicle != null and is_instance_valid(vehicle):
		vehicle.crew_skill_changed()

func _cr_tick_swaps(delta: float) -> void:
	for i in cr_members.size():
		var m: Dictionary = cr_members[i]
		if int(m["swap_to"]) >= 0:
			m["swap_t"] = float(m["swap_t"]) - delta
			if float(m["swap_t"]) <= 0.0:
				_cr_complete_swap(i)
	for s in cr_slot_n:
		if _cr_member_at(s) >= 0:
			continue
		if s < alive.size() and bool(alive[s]):
			continue
		var incoming := false
		for m in cr_members:
			if int(m["swap_to"]) == s:
				incoming = true
				break
		if incoming:
			continue
		var mover := _cr_find_mover(s, [])
		if mover >= 0:
			_cr_start_swap(mover, s)
		else:
			cr_vac_ok[s] = true   # v2.3.3：确认无人可补 → 该空槽可随休眠跳过

# ---------------------------------------------------------------------------
# 击毁 / 撤离
# ---------------------------------------------------------------------------

func escape(from: Vector3) -> void:
	# v2.4.6：普通击毁与殉爆/全损同口径——车上乘员组全部死亡，不再弃车逃生（不生成 ESCAPED / 逃生队列 / 逃生小人）。
	# 仅 Realism+ 乘员子系统激活时生效；crew_refinement 关闭、原版难度、联机/PvE 或门控 inactive 时走原版 escape。
	# v2.5.0：联机客户端 puppet 不执行全灭/逃生（结果由房主同步）。
	if cr_net_puppet and _cr_live():
		return
	if _cr_live() and vehicle != null and is_instance_valid(vehicle):
		_cr_wake()
		_cr_kill_all_aboard("hull_destroyed")
		return
	if not _cr_live():
		super.escape(from)
		return
	# 门控临时失效但 cr_active 仍为真（vehicle 无效）时保留原逻辑，避免空引用
	_cr_wake()
	if vehicle == null or cr_slot_n == 0:
		return
	_escape_queue.clear()
	for i in cr_members.size():
		var m: Dictionary = cr_members[i]
		var st := int(m["state"])
		if st == CR_ST_DEAD or st == CR_ST_ESCAPED:
			continue
		var s := int(m["slot"])
		if int(m["swap_to"]) >= 0:
			m["swap_to"] = -1
			m["swap_from"] = -1
			m["swap_t"] = 0.0
		m["state"] = CR_ST_ESCAPED
		m["stun"] = 0.0
		m["fresh"] = 0.0
		m["slot"] = -1
		if s >= 0 and s < cr_slot_n:
			alive[s] = false
			_escape_queue.append(s)
	cr_log("escape: queue=%s" % str(_escape_queue))
	_escape_t = 0.0
	_escape_from = from

func lost_with_hull() -> void:
	if cr_net_puppet and _cr_live():
		return
	if not _cr_live():
		super.lost_with_hull()
		return
	_cr_wake()
	_cr_kill_all_aboard("lost_with_hull")

func cr_on_vehicle_knocked_out(from: Vector3) -> void:
	if cr_net_puppet:
		return
	if not _cr_live():
		return
	_cr_wake()
	cr_knocked_done = true
	if vehicle != null and is_instance_valid(vehicle) and vehicle.heli != null:
		_cr_kill_all_aboard("heli_down")

# ---------------------------------------------------------------------------
# 主循环
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _cr_live():
		super._physics_process(delta)
		return
	if vehicle == null or not is_instance_valid(vehicle) or game == null:
		return
	if cr_net_puppet:
		_cr_net_display_tick(delta)
		return
	if not _escape_queue.is_empty():
		_escape_t -= delta
		if _escape_t <= 0.0:
			_escape_t = ESCAPE_GAP
			_escape_one(_escape_queue.pop_front())
	if not _out.is_empty():
		_tick_out(delta)
	if vehicle.bay == null:
		for s in men:
			if s != null and is_instance_valid(s) and s.carrier == vehicle:
				s.global_position = vehicle.global_position
	_cr_tick_timers(delta)
	if vehicle.dead:
		if vehicle.heli != null and not cr_knocked_done:
			cr_knocked_done = true
			_cr_kill_all_aboard("heli_down")
		return
	if vehicle.net_puppet or Net.puppet():
		return
	_cr_tick_swaps(delta)
	_cr_tick_all_dead()
	_cr_maybe_sleep()


# ---------------------------------------------------------------------------
# v2.3.3 空闲休眠
# ---------------------------------------------------------------------------

func _cr_wake() -> void:
	# 任何可能引入待处理状态的事件入口都调用：命中/击杀/撤离/换岗/网络同步
	if cr_phys_sleep:
		cr_phys_sleep = false
		set_physics_process(true)
	cr_vac_ok.clear()


func _cr_sleep_heartbeat() -> void:
	# 心跳：醒一帧重评（门控可能已关、外部可能写了状态）；仍安静则下一帧再次入睡
	if cr_phys_sleep:
		cr_phys_sleep = false
		set_physics_process(true)


func _cr_can_sleep() -> bool:
	if not _escape_queue.is_empty() or not _out.is_empty():
		return false
	# 允许原版步兵补位时，men 可能被外部写入需要逐帧位置同步 → 不睡
	var gate = _cr_gate()
	if gate != null and bool(gate.call("cr_infantry_refill_allowed")):
		return false
	for s in men:
		if s != null and is_instance_valid(s):
			return false
	for m in cr_members:
		if int(m["swap_to"]) >= 0:
			return false
		if int(m["state"]) == CR_ST_STUNNED:
			return false   # 昏迷倒计时需推进
		if float(m["fresh"]) > 0.0 or float(m["lock"]) > 0.0:
			return false
	# 全员阵亡且尚未结算 knock-out → 不能睡（否则 _cr_tick_all_dead 不再触发）
	if not cr_deathtouch and cr_total_living() < CR_MIN_CREW:
		return false
	# 空槽：只有“已确认无人可补”的槽可以带着睡
	for s in cr_slot_n:
		if s < alive.size() and bool(alive[s]):
			continue
		var incoming := false
		for m in cr_members:
			if int(m["swap_to"]) == s:
				incoming = true
				break
		if incoming:
			return false
		if not bool(cr_vac_ok.get(s, false)):
			return false
	return true


func _cr_maybe_sleep() -> void:
	if cr_phys_sleep or not _cr_live():
		return
	if not _cr_can_sleep():
		return
	cr_phys_sleep = true
	set_physics_process(false)
	if is_inside_tree():
		var tw: SceneTreeTimer = get_tree().create_timer(1.0)
		tw.timeout.connect(_cr_sleep_heartbeat)

func _cr_tick_timers(delta: float) -> void:
	for i in cr_members.size():
		var m: Dictionary = cr_members[i]
		var st := int(m["state"])
		if st == CR_ST_STUNNED:
			m["stun"] = float(m["stun"]) - delta
			if float(m["stun"]) <= 0.0:
				m["stun"] = 0.0
				m["state"] = CR_ST_INJURED if int(m["pre"]) == CR_ST_INJURED else CR_ST_NORMAL
				cr_log("member %d woke: %s" % [int(m["id"]), CR_STATE_NAME[int(m["state"])]])
		if float(m["fresh"]) > 0.0:
			m["fresh"] = maxf(0.0, float(m["fresh"]) - delta)
		if float(m["lock"]) > 0.0:
			m["lock"] = maxf(0.0, float(m["lock"]) - delta)

func _cr_tick_all_dead() -> void:
	if cr_deathtouch:
		return
	var living := 0
	for m in cr_members:
		var st := int(m["state"])
		if st != CR_ST_DEAD and st != CR_ST_ESCAPED:
			living += 1
	if living < CR_MIN_CREW:
		cr_deathtouch = true
		cr_log("all crew dead (%d living) -> knock out once" % living)
		if vehicle != null and is_instance_valid(vehicle) and not vehicle.dead:
			if cr_knock_hook.is_valid():
				cr_knock_hook.call(vehicle)
			else:
				vehicle._knocked_out(vehicle.global_position)

# ---------------------------------------------------------------------------
# 旧接口兼容 / 状态输出
# ---------------------------------------------------------------------------

func status() -> String:
	if not _cr_live():
		return super.status()
	var out := PackedStringArray()
	for s in cr_slot_n:
		var tag := _cr_role_tag(s)
		var mi := _cr_member_at(s)
		if mi < 0:
			var incoming := false
			for mm in cr_members:
				if int(mm["swap_to"]) == s:
					incoming = true
					break
			if incoming:
				out.append(tag + " SWAPPING")
			elif not (s < alive.size() and bool(alive[s])):
				out.append("NO " + tag)
			continue
		var m: Dictionary = cr_members[mi]
		var st := int(m["state"])
		if st == CR_ST_DEAD:
			out.append("NO " + tag)
		elif st == CR_ST_STUNNED:
			out.append("%s OUT %.1fs" % [tag, float(m["stun"])])
		elif st == CR_ST_INJURED:
			out.append(tag + " HURT")
	if out.is_empty():
		return ""
	return " / ".join(out)

func net_state() -> int:
	if not _cr_live():
		return super.net_state()
	var b := 0
	for role in mini(2, cr_slot_n):
		if not bool(alive[role]):
			b |= 1 << role
	return b

func net_apply(bits: int) -> void:
	if not _cr_live():
		super.net_apply(bits)
		return
	if cr_net_puppet:
		return
	_cr_wake()
	for role in mini(2, cr_slot_n):
		alive[role] = (bits & (1 << role)) == 0

# 供 UI / 测试读取
func cr_total_living() -> int:
	var n := 0
	for m in cr_members:
		var st := int(m["state"])
		if st != CR_ST_DEAD and st != CR_ST_ESCAPED:
			n += 1
	return n

func cr_total_dead() -> int:
	var n := 0
	for m in cr_members:
		if int(m["state"]) == CR_ST_DEAD:
			n += 1
	return n

func cr_state_of_role(role: int) -> int:
	var s := _cr_slot_of_role(role)
	if s < 0:
		return -1
	var mi := _cr_member_at(s)
	if mi < 0:
		return -1
	return int(cr_members[mi]["state"])

func cr_member_of_role(role: int) -> Dictionary:
	var s := _cr_slot_of_role(role)
	if s < 0:
		return {}
	var mi := _cr_member_at(s)
	if mi < 0:
		return {}
	return cr_members[mi]

func cr_status_rows() -> Array:
	var rows := []
	for s in cr_slot_n:
		var role := int(cr_roles[s])
		var tag := str(CR_ROLE_TAG[role])
		var row := {"slot": s, "role": role, "role_tag": tag, "role_zh": str(CR_ROLE_ZH[tag]),
			"state": CR_ST_DEAD, "state_name": "DEAD", "state_zh": "死亡", "stun": 0.0,
			"swap_remain": 0.0, "eff": 0.0, "label": "死亡"}
		var mi := _cr_member_at(s)
		if mi >= 0:
			var m: Dictionary = cr_members[mi]
			var st := int(m["state"])
			row["state"] = st
			row["state_name"] = CR_STATE_NAME[st]
			row["state_zh"] = CR_STATE_ZH[st]
			row["stun"] = float(m["stun"])
			if st == CR_ST_STUNNED:
				row["label"] = "昏迷 %.1fs" % float(m["stun"])
			elif st == CR_ST_INJURED:
				row["label"] = "受伤"
			elif st == CR_ST_NORMAL:
				row["label"] = "正常"
			row["eff"] = slot_efficiency(s)
		else:
			# 是否有成员正赶来接替
			var incoming := -1
			for j in cr_members.size():
				if int(cr_members[j]["swap_to"]) == s:
					incoming = j
					break
			if incoming >= 0:
				row["state"] = -1
				row["state_name"] = "SWAPPING"
				row["state_zh"] = "接替中"
				row["swap_remain"] = float(cr_members[incoming]["swap_t"])
				row["label"] = "接替中 %.1fs" % float(cr_members[incoming]["swap_t"])
			else:
				row["label"] = "空缺"
		rows.append(row)
	return rows

func cr_status_sig() -> String:
	# v2.3.3：面板状态签名——只含真正影响显示文本的字段（状态/昏迷秒/换岗秒/换岗目标）。
	# 全部 NORMAL 时签名稳定，crew_subsystem._tick_ui 据此跳过文本/数组重建。
	var s := ""
	for m in cr_members:
		s += "%d,%d,%d,%d;" % [int(m["state"]), int(round(float(m["stun"]) * 10.0)),
			int(round(float(m["swap_t"]) * 10.0)), int(m["swap_to"])]
	return s


func cr_debug_state() -> Dictionary:
	var ms := []
	for m in cr_members:
		ms.append(m.duplicate())
	return {"active": cr_active, "slots": cr_slot_n, "roles": cr_roles.duplicate(), "members": ms,
		"alive": alive.duplicate(), "killed": killed, "deathtouch": cr_deathtouch, "events": cr_events.duplicate()}
