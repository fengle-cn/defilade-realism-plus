extends "res://scripts/weapons/rocket.gd"

# crew_refinement · T4 火箭弹(RPG)跳弹重写（运行时子类，单机门控）
# Rocket 弹头按 HEAT 处理：不做入射角必跳，穿深不足时给较低跳弹率；不再调用 hull.ricochet_chance。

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
	# v2.3.0：统一单次判定（HEAT：穿深不足/极大入射角一律不穿透，不再二次随机）
	var res: Dictionary = gate.call("cr_resolve_shot", hull, hit.position, hit.normal, incoming,
		armour, "HEAT")
	if not bool(res.get("ricochet", false)):
		gate.call("cr_store_shot", hull, res)
		return false
	_cr_bounce(hit, hull, incoming)
	return true

# 复刻原版 Rocket._deflect 命中后的跳弹表现（数值用字面量）
func _cr_bounce(hit: Dictionary, hull: Vehicle, incoming: Vector3) -> void:
	_bounced = true
	hull.note_deflection()
	_tumbling = true
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	var out: = Vehicle.deflect(incoming, n)
	if Vehicle.RICOCHET_BLEED > 0.0:
		hull.take_blast(armour * Vehicle.RICOCHET_BLEED,
			global_position, true, Vector3.ZERO, incoming)
	if _game.has_method("spawn_impact_sparks"):
		_game.spawn_impact_sparks(at, incoming, n, 0.78 * 1.2, out)
	_game.on_sound(null, at, Game.Sfx.DEFLECT, true)
	_speed = _vel.length() * 0.6
	_dir = out
	_fall = 0.0
	_vel = _dir * _speed
	_trail_step = 0.55 / 2.2
	_trail_girth = 1.5
	_dense_left = 110
	var away: = n.normalized()
	if away.dot(out) < 0.0:
		away = - away
	_hold.let_go(self, _game, false)
	global_position = at + away * 0.55
	_skipped = hit.get("rid", RID())
	_skipped_t = 0.12
	_life = maxf(_life, _fuse() - 2.2)
	var ar = _game.get("arena")
	_drop = maxf(9.0, Vehicle.skip_drop(get_world_3d().direct_space_state,
		global_position, _vel, _skipped,
		randf_range(25.0, 60.0), 0.55,
		2.2, float(ar.half) if ar != null else INF))
	if _flame != null:
		_flame.visible = false
	if _light != null:
		_light.visible = true
		_light.light_color = Color(1.0, 0.46, 0.16)
		_light.light_energy = 2.4
		_light.omni_range = 5.0
	if _mesh != null:
		if _mesh.mesh != _shared_body_mesh():
			_mesh.mesh = _shared_body_mesh()
			_mesh.rotation_degrees = Vector3(-90, 0, 0)
			_mesh.material_override = _shared_body_material()
		_mesh.scale = Vector3(2.2, 2.2 * 0.7, 2.2)
		var bm: = _mesh.material_override as StandardMaterial3D
		if bm != null:
			if bm == _shared_body_material():
				bm = bm.duplicate() as StandardMaterial3D
				_mesh.material_override = bm
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.albedo_color = Color(2.4, 0.85, 0.22, 1.0)
	_spin = 16.0
	look_at(global_position + out, Vector3.UP)
