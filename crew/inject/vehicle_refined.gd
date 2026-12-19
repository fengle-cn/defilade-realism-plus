extends "res://scripts/vehicles/vehicle.gd"

# crew_refinement · T3/T4/T5 载具层注入（运行时子类，单机门控）
# 只在 gate 开启时改变行为；否则全部回退 super（原版）。
#  - _hit_at      : 把 through 交给乘员层，命中乘员走 apply_hit(10/30/60)，不再直接 kill
#  - _knocked_out : 普通击毁时先在 super 前清空搭载 bay（inside/on_top 随车全灭），并通知乘员层做殉爆/坠机结算
#  - _fire 等     : 把装填手缺口/受伤/换岗减益乘到装填时间
#  - ricochet_chance : 新角度+装甲模型的调试口径估值（游戏本体只用于 [rictest] 打印）
#  - setup 后     : 为 SEATS_OF=0 的直升机补建 2 人乘员层（T5）
#  - _rank_targets / _mg_pick : v2.4.8 按“对自身威胁度”排序，优先消灭锁定本车与反坦克火力

func _cr_gate_node():
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	for g in t.get_nodes_in_group("cr_crew_subsystem"):
		if g != null and is_instance_valid(g) and g.has_method("cr_is_active"):
			return g
	return null

func _cr_ok() -> bool:
	var g = _cr_gate_node()
	return g != null and bool(g.call("cr_is_active"))

func setup(g: Node, in_kind: int, in_team: int, at: Vector3, facing: Vector3) -> void:
	super.setup(g, in_kind, in_team, at, facing)
	_cr_post_setup()

func _cr_post_setup() -> void:
	var gate = _cr_gate_node()
	if gate == null or not bool(gate.call("cr_is_active")):
		return
	if crew != null:
		return
	var count: int = int(gate.call("cr_crew_count", kind))
	if count <= 0:
		return
	var ns = gate.call("cr_crew_script")
	if ns == null:
		return
	var c = ns.new()
	if c == null:
		return
	c.name = "Crew"
	add_child(c)
	crew = c
	c.setup(self, game)
	gate.call("cr_log", "vehicle", "heli/extra crew layer added kind=%d slots=%d" % [kind, count])

func _hit_at(at: Vector3, through: float, m: float) -> void:
	# v2.3.0：命中结果统一由 gate 判定（_deflect 缓存的单次结果优先，无缓存则用 cr_hit_geometry 复算），
	# 事件含 zone/angle/armor_mm/raw/effective/penetrated/surf_local/comp，一次事件只结算一次车体+组件+模块。
	var gate = _cr_gate_node()
	var ev: Dictionary = {}
	if gate != null and bool(gate.call("cr_is_active")):
		ev = gate.call("cr_take_shot", self, at, through, m)
	if crew != null and crew.has_method("cr_begin_hit"):
		crew.call("cr_begin_hit", through, at)
	super._hit_at(at, through, m)
	if crew != null and crew.has_method("cr_end_hit"):
		crew.call("cr_end_hit")
	if not ev.is_empty() and gate != null and bool(gate.call("cr_is_active")):
		ev["vehicle"] = self
		if not ev.has("zone"):
			ev["zone"] = Vehicle.Zone.FLANK
		gate.call("cr_emit_hit", ev)

# 直升机事件：原版 _hit_at 对直升机不调用（take_blast 里 heli==null 才走 _hit_at），
# 因此直升机在 take_blast 层补真实命中事件；glancing（跳弹擦伤）事件一律 penetrated=false，
# 只用于让 Realism+ 抑制旧掉血推断，绝不触发模块判定。
func take_blast(amount: float, from = Vector3.INF, glancing = false, arrive = Vector3.ZERO, glance_dir = Vector3.ZERO) -> void:
	var gate = _cr_gate_node()
	var active_now: bool = gate != null and bool(gate.call("cr_is_active"))
	var hp_before: float = hp
	var ev: Dictionary = {}
	var kind_ev := 0
	if active_now and amount > 0.0 and from != Vector3.INF and not dead:
		if glancing:
			kind_ev = 2
		elif heli != null:
			kind_ev = 1
			ev = gate.call("cr_heli_geometry", self, from, amount)
	super.take_blast(amount, from, glancing, arrive, glance_dir)
	if kind_ev > 0 and gate != null:
		var dropped: float = hp_before - hp
		if dropped > 0.01:
			if kind_ev == 1:
				ev["vehicle"] = self
				ev["damage"] = dropped
				ev["heli"] = true
				gate.call("cr_emit_hit", ev)
			else:
				gate.call("cr_emit_hit", {"vehicle": self, "zone": Vehicle.Zone.GLANCE,
					"through": dropped, "angle": 0.0, "armor_mm": 0.0,
					"penetrated": false, "damage": dropped, "heli": heli != null,
					"glancing": true})

func _knocked_out(from: Vector3) -> void:
	# v2.4.7：Realism+ 激活时，普通击毁也在 super 前先 bay.lost_with_hull()——
	# 清空 inside/on_top 并使仍在车内的搭载步兵死亡；之后原版 bay.on_hull_killed 因列表为空
	# 不会再 let bail_out()/throw_riders() 放人。已下车/车外独立士兵不在 bay 列表内，不受影响。
	# 门控关闭/原版/联机回退到原版：不预清 bay，原版 on_hull_killed 照旧。
	var gate = _cr_gate_node()
	if gate != null and bool(gate.call("cr_is_active")) and bay != null and is_instance_valid(bay):
		bay.lost_with_hull(global_position)
	super._knocked_out(from)
	if crew != null and crew.has_method("cr_on_vehicle_knocked_out"):
		crew.call("cr_on_vehicle_knocked_out", from)

# v2.4.8 威胁分级（数值只决定排序，不改变命中、伤害、索敌范围或开火条件）：
# 正在瞄准本车 > ATGM > 火箭筒 > LMG/精确射手 > 步枪/支援 > 其他。
# 距离只在同一档内作为次级因素，避免“最近但无害”的目标长期挤掉高威胁目标。
func _rp_threat_score(s, distance: float, reach: float) -> float:
	if s == null or not is_instance_valid(s):
		return -INF
	var tier := 0
	if s.get("atgm_team") != null:
		tier = 8
	elif s.has_method("has_rocket") and bool(s.call("has_rocket")):
		tier = 7
	else:
		var cls = s.get("cls")
		var ck := int(cls.get("kind")) if cls != null else SoldierClass.Kind.RIFLEMAN
		match ck:
			SoldierClass.Kind.LMG:
				tier = 4
			SoldierClass.Kind.MARKSMAN, SoldierClass.Kind.SNIPER:
				tier = 4
			SoldierClass.Kind.RIFLEMAN:
				tier = 2
			SoldierClass.Kind.SUPPORT:
				tier = 1
	var locks_self := false
	var brain = s.get("brain")
	if brain != null and is_instance_valid(brain):
		locks_self = brain.get("attack_hull") == self
	var score := float(tier * 10)
	if locks_self:
		score += 200.0
	if bool(s.get("aiming")):
		score += 3.0
	score += clampf(1.0 - distance / maxf(reach, 0.01), 0.0, 1.0)
	return score

func _rank_targets(candidates: Array) -> void:
	if not _cr_ok():
		super._rank_targets(candidates)
		return
	# 保留原版候选过滤、扎堆与反坦克基础分，只在其结果上重排。
	super._rank_targets(candidates)
	var ranked: Array[Soldier] = _target_ranked.duplicate()
	_target_ranked.clear()
	_target_scores.clear()
	var reach := gun_range()
	for i in ranked.size():
		var s: Soldier = ranked[i]
		var score := _rp_threat_score(s, global_position.distance_to(s.global_position), reach)
		# 极小的留目标奖励用于同分稳定，不能跨威胁档或抵消明显威胁差。
		if s == _target:
			score += 0.2
		var at := _target_scores.size()
		while at > 0 and score > float(_target_scores[at - 1]) + 0.0001:
			at -= 1
		_target_scores.insert(at, score)
		_target_ranked.insert(at, s)

func _mg_pick(from: Vector3) -> Soldier:
	if not _cr_ok():
		return super._mg_pick(from)
	# 与原版机枪索敌条件逐项一致，仅把最终评分替换为统一威胁优先级。
	var best: Soldier = null
	var best_score := -INF
	var reach := _mg_range()
	var candidates: Array = game.enemies_near(team, global_position, reach)
	var men_cells: Dictionary = HULL_AND_MEN.cells(game, team)
	for s: Soldier in candidates:
		if s.dead or s.downed or s.surrendered or s.team == team or s.below\
		or s.hidden_from(global_position):
			continue
		var d := global_position.distance_to(s.global_position)
		if d > reach or d < _min_range():
			continue
		if not _can_see(from, s):
			continue
		var score := _rp_threat_score(s, d, reach)
		# 保留原版机枪的压制价值，但权重低于威胁档位。
		var nearby := 0
		for o: Soldier in candidates:
			if o == s or o.dead or o.downed or o.surrendered or o.team == team or o.below\
			or o.hidden_from(global_position):
				continue
			if o.global_position.distance_to(s.global_position) < _mg_cls.suppress_radius * 1.6:
				nearby += 1
		score += minf(float(nearby), 3.0) * 0.08
		score += (1.2 if s.is_moving() else 0.0) + (1.0 - s.suppression) * 0.05
		if not men_cells.is_empty() and HULL_AND_MEN.in_cells(men_cells, s.global_position):
			score += 0.1
		if s == _mg_target:
			score += 0.05
		if score > best_score:
			best_score = score
			best = s
	return best

func _cr_reload_mult() -> float:
	if not _cr_ok():
		return 1.0
	if crew != null and crew.has_method("reload_multiplier"):
		return float(crew.call("reload_multiplier"))
	return 1.0

func _cr_breech_dead() -> bool:
	var gate = _cr_gate_node()
	if gate == null or not bool(gate.call("cr_is_active")):
		return false
	return bool(gate.call("cr_comp_dead", self, "breech"))

func _fire() -> void:
	if _cr_breech_dead():
		return
	# v2.9.0：弹药子系统（独立于 crew_refinement）在 super._fire 前选弹并扣池：
	#  - empty：弹池全空 → 不发射空弹直接返回
	#  - ok：记 pending 供 shell_refined.launch 取 armour_k/blast_k/proj_kind 并写入本次弹种
	#  - off / unsupported / client：走原版（沿用 v2.8.0 逻辑）
	var gate = _cr_gate_node()
	var ammo_spec: Dictionary = {}
	if gate != null and bool(gate.call("ammo_is_active")):
		var r = gate.call("ammo_fire_shell", self)
		if r is Dictionary:
			var st := str((r as Dictionary).get("state", ""))
			if st == "empty":
				return
			if st == "ok":
				ammo_spec = r
				gate.call("ammo_set_pending_shell", self, ammo_spec)
	super._fire()
	var mult := _cr_reload_mult()
	if mult != 1.0:
		_reload_t *= mult
	# 装填时间：有 reload_s 时直接按 reload_s × 原版 Veteran 倍率 × Realism+ 乘员倍率（自动装填只取 reload_s）；
	# 覆盖 super 的旧 RELOAD 值而不是再乘一次；无数据则保留上面的旧常量回退。
	if not ammo_spec.is_empty() and gate != null:
		var rt: float = float(gate.call("ammo_reload_for", self, ammo_spec, _cr_reload_mult()))
		if rt >= 0.0:
			_reload_t = rt

func _ifv_fire(at: Vector3) -> void:
	if _cr_breech_dead():
		return
	super._ifv_fire(at)
	if _mg_reload > 0.0:
		var mult := _cr_reload_mult()
		if mult != 1.0:
			_mg_reload *= mult

func _fire_tow(at: Vector3) -> void:
	if _cr_breech_dead():
		return
	var gate = _cr_gate_node()
	var ammo_spec: Dictionary = {}
	if gate != null and bool(gate.call("ammo_is_active")):
		var r = gate.call("ammo_fire_tow", self)
		if r is Dictionary:
			var st := str((r as Dictionary).get("state", ""))
			if st == "empty":
				return
			if st == "ok":
				ammo_spec = r
				gate.call("ammo_set_pending_tow", self, ammo_spec)
	super._fire_tow(at)
	var mult := _cr_reload_mult()
	if mult != 1.0:
		_tow_t *= mult
	if not ammo_spec.is_empty() and gate != null:
		var rt: float = float(gate.call("ammo_reload_for", self, ammo_spec, _cr_reload_mult()))
		if rt >= 0.0:
			_tow_t = rt

# 传动损坏 / 油罐起火减速：AI 速度规划与实际驱动都乘速度系数（恢复后还原原值）
# v2.4.5：发动机停机时 top_speed 直接 0；其他传动/油罐系数保持原样。
func top_speed() -> float:
	var gate = _cr_gate_node()
	if gate != null:
		if bool(gate.call("cr_engine_stopped", self)):
			return 0.0
		if bool(gate.call("cr_is_active")):
			var f: float = float(gate.call("cr_speed_factor", self))
			if f < 0.999:
				return super.top_speed() * f
	return super.top_speed()

func _drive(delta: float) -> void:
	var gate = _cr_gate_node()
	if gate != null and bool(gate.call("cr_engine_stopped", self)):
		# v2.4.5 发动机停机：不进入 super 的油门/倒车/转向/脱困调度，只按刹车减速度滑行到停；
		# 脱困倒车与 AI 重新规划都无法再驱动车辆，修复后自动恢复。
		_speed = move_toward(_speed, 0.0, BRAKE[kind] * delta)
		var fwd_stop: Vector3 = - global_transform.basis.z
		fwd_stop.y = 0.0
		velocity = fwd_stop.normalized() * _speed
		if absf(_speed) > 0.01:
			_slide_lod()
			global_position.y = 0.0
		return
	var f := 1.0
	if gate != null and bool(gate.call("cr_is_active")):
		f = float(gate.call("cr_speed_factor", self))
	if f >= 0.999:
		super._drive(delta)
		return
	var saved_mob: float = mobility
	mobility = saved_mob * f
	super._drive(delta)
	mobility = saved_mob
	if bool(gate.call("cr_comp_dead", self, "transmission")) and _speed < 0.0:
		_speed = 0.0
		velocity = Vector3.ZERO

func ricochet_chance(from: Vector3) -> float:
	var gate = _cr_gate_node()
	if gate == null or not bool(gate.call("cr_is_active")):
		return super.ricochet_chance(from)
	var dir: Vector3 = global_position - from
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	var res: Dictionary = gate.call("cr_estimate_chance", self, dir, Vehicle.SHELL_ARMOUR, "AP")
	return float(res.get("chance", 0.0))
