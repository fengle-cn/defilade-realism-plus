extends Node
## 拟真强化 · Realism+  v1.6.1
## DefiladeSE 模组：规则对 AI 与玩家同等生效。
## 难度可在 F9 模组菜单或按 F5 切换。

const TICK_DT := 0.05

const PRESETS := {
	"原版": [false, false, true, true, 1.0, false, false],
	"平衡": [true, false, false, true, 1.6, true, true],
	"硬核": [true, true, false, false, 2.0, true, true],
}
const PRESET_KEYS := ["lethal_blast", "lethal_small", "trench_damage", "trench_aim", "armor_scale", "modules", "kind_balance"]

const BLAST_HP_MIN := 58.0     # 倒地前最后一帧血量 >= 该值视为爆炸/大口径致死
const SMALL_KILL_CHANCE := 0.35
const AT_BONUS := 0.5      # 反坦克补偿：识别到火箭筒/导弹命中时追加的伤害比例

# 载具类别（kind 索引取自 Vehicle.Kind）
const CLASS_MBT := [0, 7, 12, 27]                  # TANK LEOPARD T90 T72
const CLASS_IFV := [1, 8, 9, 17, 19, 20]           # APC BMP BRADLEY MTLB STRYKER BTR
const CLASS_LIGHT := [2, 3, 4, 10, 21, 22, 23, 24, 25, 26, 28]  # 软皮/轻装甲
const CLASS_SUP := [5, 11, 13, 14, 18]             # 火炮 雷达 SAM 架桥 TOS
const CLASS_AIR := [6, 15, 16]                     # HIND APACHE BLACKHAWK

# 逐单位耐久系数（相对原版），用于修正原版“BMP 与 T-90 同血”的倒挂。
# 只在“平衡/硬核”档生效；原版档保持 1.0。
const KIND_SCALE := {
	0: 1.00, 1: 0.55, 2: 0.24, 3: 0.28, 4: 0.24, 5: 0.50,
	6: 1.20, 7: 1.00, 8: 0.60, 9: 0.62, 10: 0.35, 11: 0.30,
	12: 1.05, 13: 0.40, 14: 0.65, 15: 1.00, 16: 0.90, 17: 0.55,
	18: 0.65, 19: 0.58, 20: 0.58, 21: 0.40, 22: 0.45, 23: 0.20,
	24: 0.40, 25: 0.10, 26: 0.30, 27: 1.00, 28: 0.26,
}

var api = null
var _active := false
var _difficulty := "平衡"
var _acc := 0.0
var _trench: GDScript = null
var _label: Label = null
var _label_t := 0.0
var _menu: CanvasLayer = null
var _menu_box: VBoxContainer = null

# 步兵按兵种修正（SoldierClass.Kind 索引）：
# 0RIFLEMAN 1LMG 2MARKSMAN 3MEDIC 4SUPPORT 5ROCKET 6DRONE 7MORTAR
# 8MORTAR_AMMO 9MEDEVAC 10ENGINEER 11CREW 12PORTER 13MANPADS
# 14ATGM 15ATGM_AMMO 16SNIPER 17SPOTTER
const INF_SCALE := {
	0: 1.00, 1: 1.05, 2: 0.95, 3: 0.95, 4: 1.00, 5: 0.90,
	6: 1.00, 7: 0.90, 8: 0.85, 9: 0.95, 10: 1.00, 11: 0.90,
	12: 0.85, 13: 0.90, 14: 0.90, 15: 0.85, 16: 0.85, 17: 0.90,
}

var _sol_hp := {}
var _veh := {}
var _stats := {"blast": 0, "small": 0, "engine": 0, "lay": 0, "unstick": 0, "at": 0}


func _mod_init(p_api) -> void:
	api = p_api


func _mod_ready(p_api) -> void:
	api = p_api
	_register_settings()
	api.on("tick", _on_tick)
	api.on("match_started", _on_match_started)
	api.on("match_ended", _on_match_ended)
	api.register_hotkey("realism_cycle", KEY_F10, "拟真强化：切换难度", Callable(self, "_cycle_difficulty"))
	api.register_hotkey("realism_menu", KEY_F8, "拟真强化：打开设置面板", Callable(self, "_toggle_menu"))
	_difficulty = String(api.get_setting("difficulty", "平衡"))
	if not PRESETS.has(_difficulty):
		_difficulty = "平衡"
	_make_overlay()
	_apply_trench()
	api.log_info("[realism] ready, difficulty=" + _difficulty)


func _cb_none(_v) -> void:
	pass


func _cb_trench(_v) -> void:
	_apply_trench()


func _open_mod_menu() -> void:
	var se := _find_se(get_tree().root)
	if se != null:
		se.call("toggle_mod_menu")


func _find_se(n: Node) -> Node:
	for c in n.get_children():
		if c.has_method("toggle_mod_menu") and c.get("registered_hotkeys") != null:
			return c
		var d := _find_se(c)
		if d != null:
			return d
	return null


func _cb_armor(_v) -> void:
	_apply_armor_scale_now()


func _cb_diff(v) -> void:
	_on_difficulty_changed(String(v))


func _register_settings() -> void:
	api.register_setting("difficulty", {
		"type": "choice", "label": "难度档位",
		"description": "原版=游戏原样；平衡=爆炸致死+装甲增强+部位损伤+AI脱困；硬核=更狠",
		"options": ["原版", "平衡", "硬核"], "default": "平衡",
		"callback": Callable(self, "_cb_diff"),
	})
	api.register_setting("lethal_blast", {
		"type": "bool", "label": "爆炸/炮击致死",
		"description": "被炮弹、火箭弹、破片、空袭击倒的人直接死亡，不能再被救起",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("lethal_small", {
		"type": "bool", "label": "小口径失能致死（硬核）",
		"description": "步枪/机枪把人打倒时有 35% 概率直接死亡",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("trench_damage", {
		"type": "bool", "label": "战壕射手伤害+34%",
		"description": "关闭后战壕不再提供伤害加成",
		"default": false, "callback": Callable(self, "_cb_trench"),
	})
	api.register_setting("trench_aim", {
		"type": "bool", "label": "战壕瞄准加成",
		"description": "关闭后战壕不再让射击更准、瞄准更快",
		"default": true, "callback": Callable(self, "_cb_trench"),
	})
	api.register_setting("armor_scale", {
		"type": "float", "label": "载具装甲强度倍率",
		"description": "1.0=原版硬度。倍率对所有载具等比例生效，单位之间的硬度差由“按单位修正耐久”控制",
		"default": 1.6, "min": 1.0, "max": 2.0, "step": 0.1,
		"callback": Callable(self, "_cb_armor"),
	})
	api.register_setting("kind_balance", {
		"type": "bool", "label": "按单位修正耐久",
		"description": "修正原版“BMP 与 T-90 同血”的倒挂：坦克 > 步战/装甲车 > 防雷车 > 卡车/软皮",
		"default": true, "callback": Callable(self, "_cb_armor"),
	})
	api.register_setting("modules", {
		"type": "bool", "label": "载具部位损伤",
		"description": "只有主战坦克/步战车/装甲车在“被打穿掉血”时才会出故障；卡车和软皮车不参与",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("mod_mbt", {
		"type": "bool", "label": "模块：主战坦克",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("mod_ifv", {
		"type": "bool", "label": "模块：步兵战车/装甲车",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("mod_notify", {
		"type": "bool", "label": "故障提示（车顶彩字）",
		"description": "载具发动机/行走机构受损时，在车顶显示彩色文字：橙色=行走受损，红色=发动机报废",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("at_boost", {
		"type": "bool", "label": "反坦克补偿（默认关）",
		"description": "开启后识别到火箭筒/反坦克导弹命中会追加 50% 伤害，让反坦克步兵回到接近原版的手感",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("unstick", {
		"type": "bool", "label": "AI 载具脱困倒车",
		"description": "AI 载具卡住 3 秒以上时自动倒车脱困",
		"default": true, "callback": Callable(self, "_cb_none"),
	})


func _on_difficulty_changed(d: String) -> void:
	if not PRESETS.has(d):
		return
	_difficulty = d
	var vals: Array = PRESETS[d]
	for i in PRESET_KEYS.size():
		api.set_setting(PRESET_KEYS[i], vals[i])
	_apply_trench()
	_apply_armor_scale_now()
	_toast("拟真强度：" + d)
	api.log_info("[realism] difficulty → " + d)


func _cycle_difficulty() -> void:
	var order := ["原版", "平衡", "硬核"]
	api.set_setting("difficulty", order[(order.find(_difficulty) + 1) % order.size()])


func _on_match_started(_g) -> void:
	_active = true
	_sol_hp.clear()
	_veh.clear()
	_stats = {"blast": 0, "small": 0, "engine": 0, "turret": 0, "unstick": 0, "at": 0}
	_apply_trench()
	api.log_info("[realism] match started, diff=" + _difficulty)


func _on_match_ended(_g) -> void:
	_active = false


# ---------------- 战壕 ----------------

func _apply_trench() -> void:
	if api == null:
		return
	var want_damage := bool(api.get_setting("trench_damage", false))
	var want_aim := bool(api.get_setting("trench_aim", true))
	if _trench == null:
		_trench = load("res://scripts/ai/trench_rest.gd")
	if _trench != null:
		_trench.set("damage_on", want_damage)
		_trench.set("rest_on", want_aim)
	var args: Array = UserArgs.args
	if want_damage:
		while args.has("--notrenchdamage"):
			args.erase("--notrenchdamage")
	elif not args.has("--notrenchdamage"):
		args.append("--notrenchdamage")
	if not want_aim and not args.has("--notrenchrest"):
		args.append("--notrenchrest")


# ---------------- 载具装甲 ----------------

func _class_of(kind: int) -> String:
	if kind in CLASS_MBT:
		return "mbt"
	if kind in CLASS_IFV:
		return "ifv"
	if kind in CLASS_SUP:
		return "sup"
	if kind in CLASS_LIGHT:
		return "light"
	if kind in CLASS_AIR:
		return "air"
	return ""


func _armor_for(kind: int, global_scale: float) -> float:
	var base := 1.0
	if bool(api.get_setting("kind_balance", true)):
		base = float(KIND_SCALE.get(kind, 1.0))
	return base * global_scale


func _module_on(kind: int) -> bool:
	if not bool(api.get_setting("modules", true)):
		return false
	if kind in CLASS_MBT:
		return bool(api.get_setting("mod_mbt", true))
	if kind in CLASS_IFV:
		return bool(api.get_setting("mod_ifv", true))
	return false


func _apply_armor_scale_now() -> void:
	var g := float(api.get_setting("armor_scale", 1.6))
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		var id: int = v.get_instance_id()
		var st: Dictionary = _veh.get(id, {})
		if st.is_empty():
			continue
		var want := _armor_for(int(v.get("kind")), g)
		var old := float(st.get("scale", 1.0))
		if is_equal_approx(old, want):
			continue
		v.set("hp", float(v.get("hp")) / maxf(old, 0.01) * want)
		st["scale"] = want
		st["last_hp"] = float(v.get("hp"))
		_veh[id] = st


# ---------------- 主循环 ----------------

func _on_tick(delta: float) -> void:
	if _label_t > 0.0:
		_label_t -= delta
		if _label_t <= 0.0 and _label != null:
			_label.visible = false
	if api == null or not _active:
		return
	_freeze_lay()
	_acc += delta
	if _acc < TICK_DT:
		return
	var dt: float = _acc
	_acc = 0.0
	_tick_soldiers()
	_tick_vehicles(dt)


func _soldier_class(s) -> int:
	var klass = s.get("cls")
	if klass == null:
		return -1
	return int(klass.get("kind"))


func _inf_factor(k: int) -> float:
	return float(INF_SCALE.get(k, 1.0))


func _freeze_lay() -> void:
	if _veh.is_empty():
		return
	for id in _veh.keys():
		var st = _veh[id]
		if not bool(st.get("lay", false)):
			continue
		var v = instance_from_id(id)
		if v == null or not is_instance_valid(v):
			continue
		v.set("_turret_yaw", float(st.get("lay_yaw", 0.0)))
		# 方向机坏了：主炮与同轴机枪都不能开火（重置瞄准计时与机枪连发）
		v.set("_laid_t", 0.0)
		v.set("_mg_left", 0)


func _tick_soldiers() -> void:
	var lethal_blast := bool(api.get_setting("lethal_blast", true))
	var lethal_small := bool(api.get_setting("lethal_small", false))
	var kind_bal := bool(api.get_setting("kind_balance", true))
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		if bool(s.get("dead")):
			_sol_hp.erase(id)
			continue
		var hp := float(s.get("hp"))
		if kind_bal and not _sol_hp.has(id) and hp >= 99.0:
			var f := _inf_factor(_soldier_class(s))
			if f != 1.0:
				hp = 100.0 * f
				s.set("hp", hp)
		var prev := float(_sol_hp.get(id, hp))
		_sol_hp[id] = hp
		if not lethal_blast and not lethal_small:
			continue
		if prev <= 0.0:
			continue
		var downed := bool(s.get("downed"))
		if not downed and hp > 0.0:
			continue
		# _go_down() 会把 hp 归零，所以用“倒地前一帧的血量”判断死因：
		# 单帧从高位直接归零 = 爆炸/大口径/狙杀；多次命中慢慢消耗 = 普通倒地。
		if lethal_blast and prev >= BLAST_HP_MIN:
			s.call("_die")
			_stats["blast"] += 1
			continue
		if lethal_small and downed:
			if randf() < SMALL_KILL_CHANCE:
				s.call("_die")
				_stats["small"] += 1


func _tick_vehicles(dt: float) -> void:
	var g := float(api.get_setting("armor_scale", 1.6))
	var unstick := bool(api.get_setting("unstick", true))
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		if bool(v.get("dead")):
			continue
		var id: int = v.get_instance_id()
		var st = _veh.get(id, null)
		if st == null:
			var kind := int(v.get("kind"))
			var hp0 := float(v.get("hp"))
			var sc := _armor_for(kind, g)
			st = {"kind": kind, "scale": sc, "hp0": hp0, "last_hp": hp0 * sc,
				"engine": false, "lay": false, "lay_yaw": 0.0, "stuck": 0.0, "cool": 0.0,
				"label": null}
			v.set("hp", hp0 * sc)
			_veh[id] = st
			continue
		var kind := int(st["kind"])
		var hp_now := float(v.get("hp"))
		var hp_cap := float(st["hp0"]) * float(st["scale"])
		# 修理工把血拉回原版上限(300)时，补回被抹掉的加成；同时修好模块故障
		if hp_now > float(st["last_hp"]) + 0.5:
			var healed := hp_now - float(st["last_hp"])
			if hp_cap > 300.0:
				v.set("hp", minf(hp_cap, float(st["last_hp"]) + healed * float(st["scale"])))
				hp_now = float(v.get("hp"))
			if bool(st.get("engine", false)) or bool(st.get("lay", false)):
				st["engine"] = false
				st["lay"] = false
				st["lay_yaw"] = 0.0
				v.set("_engine_smoke", 0.0)
				_stats["repaired"] = int(_stats.get("repaired", 0)) + 1
		if _module_on(kind):
			# 只有“真的掉血”（被打穿）才判定故障；跳弹/擦伤不掉血，不触发
			if hp_now < float(st["last_hp"]) - 0.5:
				_zone_hit(v, st, int(v.get("last_zone")))
				_maybe_at_bonus(v, st, float(st["last_hp"]) - hp_now, int(v.get("last_zone")))
			if bool(st["engine"]):
				v.set("_speed", 0.0)
				v.set("velocity", Vector3.ZERO)
				_engine_smoke(v)

		st["last_hp"] = float(v.get("hp"))
		_update_fail_label(v, st)
		if unstick:
			_tick_unstick(v, st, dt)


func _maybe_at_bonus(v, st: Dictionary, drop: float, zone: int) -> void:
	# 反坦克补偿：识别火箭筒(100)/导弹(200)那一下，追加伤害
	if not bool(api.get_setting("at_boost", false)):
		return
	if drop <= 4.0:
		return
	var m := 1.0
	if int(st["kind"]) in CLASS_LIGHT:
		m = 4.2
	elif zone == 5:
		m = 3.0
	elif zone in [3, 4, 0]:
		m = 1.5
	for base: float in [100.0, 200.0]:
		var want := base * m
		if absf(drop - want) <= 3.0:
			var extra := drop * AT_BONUS
			v.set("hp", float(v.get("hp")) - extra)
			_stats["at"] = int(_stats.get("at", 0)) + 1
			return


func _update_fail_label(v, st: Dictionary) -> void:
	var lbl = st.get("label")
	var want := ""
	var col := Color(1.0, 0.55, 0.1)
	var hp_cap := maxf(1.0, float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0)))
	var ratio := float(v.get("hp")) / hp_cap
	if bool(st.get("engine", false)):
		want = "发动机报废"
		col = Color(1.0, 0.22, 0.16)
	elif bool(st.get("lay", false)):
		want = "方向机损坏"
		col = Color(1.0, 0.85, 0.2)
	elif ratio <= 0.35:
		want = "车体受损"
		col = Color(1.0, 0.72, 0.25)

	if want == "":
		if lbl != null and is_instance_valid(lbl):
			lbl.queue_free()
		st["label"] = null
		return
	if not bool(api.get_setting("mod_notify", true)):
		if lbl != null and is_instance_valid(lbl):
			lbl.visible = false
		return
	if lbl == null or not is_instance_valid(lbl):
		lbl = Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.font_size = 96
		lbl.pixel_size = 0.0022
		lbl.outline_size = 14
		lbl.outline_modulate = Color(0, 0, 0, 0.85)
		lbl.position = Vector3(0, 3.6, 0)
		v.add_child(lbl)
		st["label"] = lbl
	lbl.visible = true
	lbl.text = want
	lbl.modulate = col


func _zone_hit(v, st: Dictionary, zone: int) -> void:
	var hard := (_difficulty == "硬核")
	match zone:
		5:
			if not bool(st["engine"]) and randf() < (0.7 if hard else 0.45):
				st["engine"] = true
				v.set("_engine_smoke", 12.0)
				_stats["engine"] += 1

		2:
			# 炮塔正面被击穿：方向机受损，炮塔锁死在当前角度，无法再瞄准
			if not bool(st.get("lay", false)) and randf() < (0.6 if hard else 0.4):
				st["lay"] = true
				st["lay_yaw"] = float(v.get("_turret_yaw"))
				_stats["lay"] = int(_stats.get("lay", 0)) + 1

		_:
			pass


func _engine_smoke(v) -> void:
	var game = api.get_game()
	if game == null or not game.has_method("spawn_engine_smoke"):
		return
	if randf() < 0.25:
		game.call("spawn_engine_smoke", v.global_position + Vector3(0, 1.2, 0))


func _tick_unstick(v, st: Dictionary, dt: float) -> void:
	if float(st["cool"]) > 0.0:
		st["cool"] = float(st["cool"]) - dt
	# 发动机报废的车不参与脱困；AI 会把它当停车位反复下指令
	if bool(st.get("engine", false)):
		st["stuck"] = 0.0
		return
	var dest: Vector3 = v.get("dest")
	if bool(v.get("tracks_dead")) or dest == Vector3.INF:
		st["stuck"] = 0.0
		return
	if absf(float(v.get("_speed"))) > 0.12:
		st["stuck"] = 0.0
		return
	st["stuck"] = float(st["stuck"]) + dt
	if float(st["stuck"]) >= 3.0 and float(st["cool"]) <= 0.0:
		var fwd: Vector3 = -v.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			return
		fwd = fwd.normalized()
		v.call("order_to", v.global_position - fwd * 7.0)
		st["stuck"] = 0.0
		st["cool"] = 8.0
		_stats["unstick"] += 1


# ---------------- 提示 ----------------

func _make_overlay() -> void:
	_label = Label.new()
	_label.visible = false
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-160, 96)
	_label.custom_minimum_size = Vector2(320, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	api.add_overlay(_label)


func _toast(text: String) -> void:
	if _label == null:
		return
	_label.text = text
	_label.visible = true
	_label_t = 2.2


func _toggle_menu() -> void:
	if _menu == null:
		_build_menu()
	_menu.visible = not _menu.visible
	if _menu.visible:
		_refresh_menu()


func _build_menu() -> void:
	_menu = CanvasLayer.new()
	_menu.name = "RealismPanel"
	_menu.layer = 120
	add_child(_menu)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(root)
	var frame := PanelContainer.new()
	frame.anchor_left = 1.0
	frame.anchor_right = 1.0
	frame.offset_left = -420.0
	frame.offset_right = -24.0
	frame.offset_top = 110.0
	frame.offset_bottom = 110.0
	frame.grow_vertical = Control.GROW_DIRECTION_END
	root.add_child(frame)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	frame.add_child(margin)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 6)
	margin.add_child(_menu_box)
	_menu.visible = false


func _refresh_menu() -> void:
	if _menu_box == null:
		return
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.text = "拟真强化 · Realism+"
	title.add_theme_font_size_override("font_size", 20)
	_menu_box.add_child(title)
	var sub := Label.new()
	sub.text = "F8 开关本面板 · F10 切换难度"
	sub.modulate = Color(1, 1, 1, 0.6)
	_menu_box.add_child(sub)
	_menu_box.add_child(HSeparator.new())
	_add_choice_row("难度档位", "difficulty", ["原版", "平衡", "硬核"])
	_add_float_row("载具装甲强度倍率", "armor_scale", 0.1, 1.0, 2.0)
	_add_bool_row("爆炸/炮击致死", "lethal_blast")
	_add_bool_row("小口径失能致死（硬核）", "lethal_small")
	_add_bool_row("战壕射手伤害+34%", "trench_damage")
	_add_bool_row("战壕瞄准加成", "trench_aim")
	_add_bool_row("按单位修正耐久（载具+兵种）", "kind_balance")
	_add_bool_row("载具部位损伤", "modules")
	_add_bool_row("故障提示（车顶彩字）", "mod_notify")
	_add_bool_row("反坦克补偿", "at_boost")
	_add_bool_row("AI 载具脱困倒车", "unstick")
	_menu_box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = "关闭面板"
	close.pressed.connect(func(): _menu.visible = false)
	_menu_box.add_child(close)


func _add_bool_row(text: String, key: String) -> void:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = bool(api.get_setting(key, false))
	cb.toggled.connect(func(on: bool): api.set_setting(key, on))
	_menu_box.add_child(cb)


func _add_choice_row(text: String, key: String, options: Array) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(200, 0)
	row.add_child(lb)
	var prev := Button.new()
	prev.text = "◀"
	prev.pressed.connect(func(): _cycle_choice(key, options, -1))
	row.add_child(prev)
	var val := Label.new()
	val.text = str(api.get_setting(key, options[0]))
	val.custom_minimum_size = Vector2(80, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var nxt := Button.new()
	nxt.text = "▶"
	nxt.pressed.connect(func(): _cycle_choice(key, options, 1))
	row.add_child(nxt)
	_menu_box.add_child(row)


func _cycle_choice(key: String, options: Array, d: int) -> void:
	var cur := str(api.get_setting(key, options[0]))
	var i := options.find(cur)
	i = (i + d + options.size()) % options.size()
	api.set_setting(key, options[i])
	_refresh_menu()


func _add_float_row(text: String, key: String, step: float, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(200, 0)
	row.add_child(lb)
	var minus := Button.new()
	minus.text = "-"
	minus.pressed.connect(func(): _nudge_float(key, -step, lo, hi))
	row.add_child(minus)
	var val := Label.new()
	val.text = "%.1f" % float(api.get_setting(key, 1.0))
	val.custom_minimum_size = Vector2(60, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var plus := Button.new()
	plus.text = "+"
	plus.pressed.connect(func(): _nudge_float(key, step, lo, hi))
	row.add_child(plus)
	_menu_box.add_child(row)


func _nudge_float(key: String, d: float, lo: float, hi: float) -> void:
	var v := clampf(float(api.get_setting(key, 1.0)) + d, lo, hi)
	api.set_setting(key, snappedf(v, 0.1))
	_refresh_menu()
