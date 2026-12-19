extends "res://scripts/weapons/shell.gd"

# crew_refinement · T4 主炮炮弹跳弹重写（运行时子类，单机门控）
# Shell 本体无弹药类型字段：按任务书 2.5 归为“装甲穿透型(AP)”处理并记录。
# 跳弹与否交由 gate.cr_resolve_armor(入射角 + 分区基础装甲 + 穿深) 决定；不再调用 hull.ricochet_chance。
# v2.9.0：接入弹药子系统（ammo_subsystem.gd）：按当前弹种写入 armour_k / blast_k / _cr_proj_kind；
#         _deflect 用当前弹种投影类型；弹池全空时由 ammo_on_shell_launch 返回 block 不发射空弹。
#         弹药独立于 crew_refinement：ammo_is_active 时即使 cr_is_active=false 也生效。

var _cr_proj_kind := "AP"

func _cr_gate_node():
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	for g in t.get_nodes_in_group("cr_crew_subsystem"):
		if g != null and is_instance_valid(g) and g.has_method("cr_is_active"):
			return g
	return null

func _deflect(hit: Dictionary) -> bool:
	var gate = _cr_gate_node()
	if gate == null or not bool(gate.call("cr_is_active")):
		return super._deflect(hit)
	if net_cosmetic:
		return false
	if _bounced or _game == null:
		return false
	if not _game.has_method("ricochets_on") or not _game.ricochets_on():
		return false
	var hull: = hit.get("collider") as Vehicle
	if hull == null:
		return false
	var incoming: = _vel.normalized()
	# v2.3.0：统一单次判定（入射角 + 分区装甲 + 穿深），结果缓存给 _hit_at 复用；未穿透一律按跳弹处理（不扣血/不伤组件）
	var res: Dictionary = gate.call("cr_resolve_shot", hull, hit.position, hit.normal, incoming,
		Vehicle.SHELL_ARMOUR * armour_k, str(_cr_proj_kind))
	if heavy_bites_on and shooter != null and is_instance_valid(shooter) and shooter is Vehicle\
	and (shooter as Vehicle).is_tank() and not hull.is_tank():
		if bool(res.get("ricochet", true)):
			res["ricochet"] = false
			res["penetrated"] = true
			res["reason"] = "heavy_bites"
	if not bool(res.get("ricochet", false)):
		gate.call("cr_store_shot", hull, res)
		return false
	_cr_bounce(hit, hull, incoming)
	return true

# 炮管损坏：主炮发射时按散射角明显偏离瞄准线（精度/散布大幅下降）
func launch(g: Node, by: Node, in_team: int, from: Vector3, dir: Vector3) -> void:
	var gate = _cr_gate_node()
	if gate != null and bool(gate.call("ammo_is_active")):
		var spec = gate.call("ammo_on_shell_launch", self, by)
		if spec is Dictionary:
			if bool(spec.get("block", false)):
				return
			if str(spec.get("state", "")) == "ok":
				if spec.get("shell_armour_k", null) != null:
					armour_k = float(spec.get("shell_armour_k", armour_k))
				if spec.get("blast_k", null) != null:
					blast_k = float(spec.get("blast_k", blast_k))
				_cr_proj_kind = str(spec.get("proj_kind", "AP"))
	if gate != null and bool(gate.call("cr_is_active")) and by != null and by is Vehicle:
		var k: float = float(gate.call("cr_barrel_scatter", by))
		if k > 0.0:
			var d: Vector3 = dir.normalized()
			var side: Vector3 = d.cross(Vector3.UP)
			if side.length_squared() < 0.001:
				side = Vector3.RIGHT
			side = side.normalized()
			var up: Vector3 = side.cross(d).normalized()
			var vr := 0.6
			var rules = gate.get("comp_rules")
			if rules is Dictionary:
				vr = float(rules.get("barrel_scatter_vertical_ratio", 0.6))
			d = (d + side * randf_range(- k, k) + up * randfn(0.0, k * vr)).normalized()
			dir = d
	super.launch(g, by, in_team, from, dir)

# 复刻原版 _deflect 命中后的跳弹表现（数值用字面量，避免依赖父脚本常量名漂移）
func _cr_bounce(hit: Dictionary, hull: Vehicle, incoming: Vector3) -> void:
	_bounced = true
	hull.note_deflection()
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	var out: = Vehicle.deflect(incoming, n)
	if Vehicle.RICOCHET_BLEED > 0.0:
		hull.take_blast(Vehicle.SHELL_ARMOUR * Vehicle.RICOCHET_BLEED,
			global_position, true, Vector3.ZERO, incoming)
	if _game.has_method("spawn_impact_sparks"):
		_game.spawn_impact_sparks(at, incoming, n, 1.3, out)
	_game.on_sound(null, at, Game.Sfx.DEFLECT, true)
	_vel = out * (_vel.length() * 0.5)
	_trail_step = 3.5 / 2.0
	_trail_girth = 1.25
	_dense_left = 90
	var away: = n.normalized()
	if away.dot(out) < 0.0:
		away = - away
	global_position = at + away * 0.6
	_skipped = hit.get("rid", RID())
	_skipped_t = 0.12
	_life = maxf(_life, 6.0 - 2.5)
	var ar = _game.get("arena")
	_drop = maxf(3.0, Vehicle.skip_drop(get_world_3d().direct_space_state,
		global_position, _vel, _skipped,
		randf_range(35.0, 75.0), 0.45,
		2.5, float(ar.half) if ar != null else INF))
	if _mat != null:
		if _mat == _shared_body_material():
			_mat = _mat.duplicate() as StandardMaterial3D
			_mesh.material_override = _mat
		_mat.albedo_color = Color(5.5, 1.9, 0.35, 1.0)
	if _mesh != null:
		_mesh.scale = Vector3(2.6, 1.0, 2.6) * Vector3(1.0, 2.6 * 0.55, 1.0)
	_spin = 13.0
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.52, 0.18)
	_light.light_energy = 2.8
	_light.omni_range = 5.5
	_light.shadow_enabled = false
	add_child(_light)
	look_at(global_position + out, Vector3.UP)
