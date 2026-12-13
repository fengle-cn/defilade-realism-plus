extends Node
## 拟真强化 · Realism+  v1.9.2
## 加载器适配：所有宿主调用集中在 Host 适配层（DefiladeSE 直通；换别的加载器走回退实现）
## DefiladeSE 模组：规则对 AI 与玩家同等生效。
## 难度档位：原版 / 平衡 / 硬核 / 自定义（逐单位改数值，改完即时生效）
## F8 打开面板，F6 循环切换难度。

const TICK_DT := 0.05
const CUSTOM := "自定义"
const HOTKEY_FILE := "user://realism_plus_hotkeys.json"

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
const KIND_SCALE := {
	0: 1.00, 1: 0.55, 2: 0.24, 3: 0.28, 4: 0.24, 5: 0.50,
	6: 1.20, 7: 1.00, 8: 0.60, 9: 0.62, 10: 0.35, 11: 0.30,
	12: 1.05, 13: 0.40, 14: 0.65, 15: 1.00, 16: 0.90, 17: 0.55,
	18: 0.65, 19: 0.58, 20: 0.58, 21: 0.40, 22: 0.45, 23: 0.20,
	24: 0.40, 25: 0.10, 26: 0.30, 27: 1.00, 28: 0.26,
}

const VEH_NAMES := {
	0: "主战坦克", 1: "装甲运兵车（通用）", 2: "运输卡车", 3: "冰雹火箭炮",
	4: "武装皮卡", 5: "2S35 自行火炮", 6: "米-24 雌鹿直升机", 7: "豹2 主战坦克",
	8: "BMP-3 步兵战车", 9: "布雷德利 步兵战车", 10: "弹药补给车", 11: "雷达车",
	12: "T-90 主战坦克", 13: "自行防空车", 14: "架桥车", 15: "阿帕奇 武装直升机",
	16: "黑鹰 直升机", 17: "MT-LB 装甲输送车", 18: "TOS-1A 喷火坦克",
	19: "斯特赖克 装甲车", 20: "BTR-80 装甲运兵车", 21: "Kozak-5 装甲车",
	22: "MaxxPro 防雷车", 23: "军用吉普", 24: "工程挖掘机", 25: "无人地面载具",
	26: "SCUD 战术导弹车", 27: "T-72 主战坦克", 28: "喀秋莎火箭炮",
}

# 步兵按兵种修正（SoldierClass.Kind 索引）
const INF_SCALE := {
	0: 1.00, 1: 1.05, 2: 0.95, 3: 0.95, 4: 1.00, 5: 0.90,
	6: 1.00, 7: 0.90, 8: 0.85, 9: 0.95, 10: 1.00, 11: 0.90,
	12: 0.85, 13: 0.90, 14: 0.90, 15: 0.85, 16: 0.85, 17: 0.90,
}
const INF_NAMES := {
	0: "步枪兵", 1: "机枪手", 2: "精确射手", 3: "医疗兵", 4: "支援兵",
	5: "火箭筒手", 6: "无人机操作员", 7: "迫击炮射手", 8: "迫击炮弹药手",
	9: "医疗后送兵", 10: "工兵", 11: "车组", 12: "搬运工", 13: "防空导弹兵",
	14: "反坦克导弹手", 15: "反坦克弹药手", 16: "狙击手", 17: "观察员",
}

# kind → CommandLayer.Tool（用于读取社区整合包写进 Engine meta 的替换单位名）
const VEH_TOOL := {
	0: 15, 1: 14, 2: 19, 3: 16, 4: 17, 5: 18, 6: 23, 7: 34,
	8: 35, 9: 36, 10: 30, 11: -1, 12: 47, 13: 48, 14: 51, 15: -1,
	16: 52, 17: -1, 18: 61, 19: 64, 20: 65, 21: 62, 22: 63, 23: 66,
	24: 75, 25: 78, 26: 81, 27: 79, 28: 80,
}
const INF_TOOL := {
	0: 9, 1: 10, 2: 12, 3: 11, 5: 27, 6: 13, 7: 21, 8: -1, 9: 29,
	10: 31, 11: -1, 12: -1, 13: 49, 14: 56, 15: -1, 16: 59, 17: -1,
}

const CUSTOM_FILE := "user://realism_plus_custom.json"
const NAMES_FILE := "user://realism_plus_names.json"
const VEH_STEP := 0.05
const VEH_MIN := 0.05
const VEH_MAX := 3.0
const INF_STEP := 0.05
const INF_MIN := 0.50
const INF_MAX := 2.00
const CUSTOM_MAX_PRESETS := 12

# ---------------- 宿主适配层 ----------------
# 所有对加载器的调用都经过 Host：有 DefiladeSE 时原样转发；
# 换到别的加载器（如统一框架 avrt）时走下面的回退实现，本文件其余代码不用改。
class Host extends RefCounted:
	var inner = null
	var _settings: Dictionary = {}
	var _specs: Dictionary = {}
	var _subs: Dictionary = {}
	var _nodes_cache: Dictionary = {}
	var _nodes_t: Dictionary = {}
	var _fallback_in_match := false

	func attach(p_inner) -> void:
		inner = p_inner
		if inner != null:
			# 把 SE 里已有的设置镜像到本地，回退实现也能读到
			for k in ["difficulty", "lethal_blast", "lethal_small", "trench_damage", "trench_aim",
					"armor_scale", "kind_balance", "modules", "mod_mbt", "mod_ifv",
					"mod_notify", "at_boost", "unstick", "hp_display"]:
				if inner.has_method("get_setting"):
					_settings[k] = inner.get_setting(k, _settings.get(k, null))

	func _has(m: String) -> bool:
		return inner != null and inner.has_method(m)

	# --- 日志 ---
	func log_info(msg: String) -> void:
		if _has("log_info"):
			inner.log_info(msg)
		else:
			print("[realism] ", msg)

	# --- 设置 ---
	func get_setting(key: String, def_value):
		if _has("get_setting"):
			return inner.get_setting(key, def_value)
		if _settings.has(key) and _settings[key] != null:
			return _settings[key]
		return def_value

	func set_setting(key: String, value) -> void:
		if _has("set_setting"):
			inner.set_setting(key, value)
			return
		_settings[key] = value
		var spec = _specs.get(key, null)
		if spec is Dictionary and spec.has("callback"):
			var cb = spec["callback"]
			if cb is Callable and cb.is_valid():
				cb.call(value)
		_emit("setting_changed", {"key": key, "value": value})

	func register_setting(key: String, spec: Dictionary) -> void:
		_specs[key] = spec
		if not _settings.has(key):
			_settings[key] = spec.get("default", null)
		if _has("register_setting"):
			inner.register_setting(key, spec)

	# --- 事件 ---
	func on(event: String, cb: Callable) -> void:
		if _has("on"):
			inner.on(event, cb)
			return
		if not _subs.has(event):
			_subs[event] = []
		(_subs[event] as Array).append(cb)

	func _emit(event: String, arg) -> void:
		for cb in (_subs.get(event, []) as Array):
			if cb is Callable and cb.is_valid():
				cb.call(arg)

	# 回退模式下的 tick/match 驱动：调用方每帧调一次
	func fallback_tick(dt: float) -> void:
		if _has("on"):
			return
		var g = get_game()
		var in_match: bool = g != null
		if in_match and g.has_method("is_in_match"):
			in_match = bool(g.is_in_match())
		if not _fallback_in_match and in_match:
			_fallback_in_match = true
			_emit("match_started", g)
		elif _fallback_in_match and not in_match:
			_fallback_in_match = false
			_emit("match_ended", g)
		_emit("tick", dt)

	# --- 场景 / 节点 ---
	func get_tree():
		if _has("get_tree"):
			return inner.get_tree()
		return Engine.get_main_loop() as SceneTree

	func get_game():
		if _has("get_game"):
			return inner.get_game()
		for n in find_nodes_by_script("game.gd"):
			if n != null and is_instance_valid(n):
				return n
		return null

	func find_nodes_by_script(script_name: String) -> Array:
		if _has("find_nodes_by_script"):
			return inner.find_nodes_by_script(script_name)
		var now := float(Time.get_ticks_msec()) / 1000.0
		var t := float(_nodes_t.get(script_name, -1e9))
		if now - t < 0.25:
			return (_nodes_cache.get(script_name, []) as Array).duplicate()
		var out: Array = []
		var tree = get_tree()
		if tree != null and tree.root != null:
			_walk(tree.root, script_name, out)
		_nodes_cache[script_name] = out
		_nodes_t[script_name] = now
		return out.duplicate()

	func _walk(n, script_name: String, out: Array) -> void:
		var sc = n.get_script()
		# 兼容 .gd / .gdc / .remap：按「去掉扩展名的文件名」比较，避免换加载器后匹配不到
		if sc != null and _stem(String(sc.resource_path)) == _stem(script_name):
			out.append(n)
		for c in n.get_children():
			_walk(c, script_name, out)

	func _stem(p: String) -> String:
		var b := p.get_file()
		for ext in [".gdc", ".gd", ".remap"]:
			if b.ends_with(ext):
				return b.substr(0, b.length() - ext.length())
		return b

	func get_vehicles() -> Array:
		if _has("get_vehicles"):
			return inner.get_vehicles()
		return find_nodes_by_script("vehicle.gd")

	func get_soldiers() -> Array:
		if _has("get_soldiers"):
			return inner.get_soldiers()
		return find_nodes_by_script("soldier.gd")

	func add_overlay(c: Control) -> void:
		if _has("add_overlay"):
			inner.add_overlay(c)
			return
		var tree = get_tree()
		if tree == null:
			return
		var cl := CanvasLayer.new()
		cl.layer = 200
		tree.root.add_child(cl)
		cl.add_child(c)

	# --- 文件 ---
	func load_json(path: String, def_value):
		if _has("load_json"):
			return inner.load_json(path, def_value)
		if not FileAccess.file_exists(path):
			return def_value
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		return d if d != null else def_value

	func save_json(path: String, data) -> void:
		if _has("save_json"):
			inner.save_json(path, data)
			return
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

var api = null
var _hk_menu: int = KEY_F8
var _hk_cycle: int = KEY_F6
var _hk_capture: String = ""
var _active := false
var _difficulty := "平衡"
var _acc := 0.0
var _trench: GDScript = null
var _label: Label = null
var _label_t := 0.0
var _menu: CanvasLayer = null
var _menu_box: VBoxContainer = null

# 自定义档的逐单位数值（kind → 系数），默认取自 KIND_SCALE / INF_SCALE
var _custom_veh: Dictionary = {}
var _custom_global := false
var _custom_inf: Dictionary = {}
var _presets: Dictionary = {}
var _sol_f: Dictionary = {}
var _names: Dictionary = {}          # 显示名覆盖：其他模组换皮/新增单位时填这里
var _names_fac: Dictionary = {}      # 阵营级名字覆盖：{"red": {12: "99A"}}
var _fac_veh: Dictionary = {}        # 阵营级载具系数：{"red": {12: 1.0}}
var _fac_inf: Dictionary = {}        # 阵营级兵种系数：{"red": {6: 1.0}}
var _edit_fac := ""                  # 数值页当前编辑的阵营："" = 全部

# 子面板
var _sub_menu: CanvasLayer = null
var _sub_box: VBoxContainer = null
var _sub_kind := ""
var _preset_edit: LineEdit = null

var _sheet_nodes: Array = []
var _sheet_t := 0.0
var _plate_nodes: Array = []
var _plate_t := 0.0
var _hull_nodes: Array = []
var _hull_log_t: int = 0
var _hull_t := 0.0
var _army_nodes: Array = []
var _dossier_nodes: Array = []
var _mark_nodes: Array = []
var _mark_t := 0.0
var _sol_hp := {}
var _veh := {}
var _stats := {"blast": 0, "small": 0, "engine": 0, "lay": 0, "unstick": 0, "at": 0, "repaired": 0}


func _mod_init(p_api) -> void:
	if not (api is Host):
		api = Host.new()
	api.attach(p_api)


func _mod_ready(p_api) -> void:
	if not (api is Host):
		api = Host.new()
	api.attach(p_api)
	process_priority = 4000
	_load_custom()
	_load_names()
	_register_settings()
	api.on("tick", _on_tick)
	api.on("match_started", _on_match_started)
	api.on("match_ended", _on_match_ended)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_hotkeys()
	_difficulty = String(api.get_setting("difficulty", "平衡"))
	if _difficulty != CUSTOM and not PRESETS.has(_difficulty):
		_difficulty = "平衡"
	_make_overlay()
	_sync_preset()
	_apply_trench()
	if _difficulty == CUSTOM:
		_apply_custom_all()
	api.log_info("[realism] ready, difficulty=" + _difficulty)


func _load_hotkeys() -> void:
	if not FileAccess.file_exists(HOTKEY_FILE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(HOTKEY_FILE))
	if not (data is Dictionary):
		return
	_hk_menu = int((data as Dictionary).get("menu", KEY_F8))
	_hk_cycle = int((data as Dictionary).get("cycle", KEY_F6))


func _save_hotkeys() -> void:
	var f := FileAccess.open(HOTKEY_FILE, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"menu": _hk_menu, "cycle": _hk_cycle}))
	f.close()


func _hk_text(code: int) -> String:
	if code == 0:
		return "未设置"
	return OS.get_keycode_string(code)


func _input(event) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var kc: int = event.keycode
	if _hk_capture != "":
		if kc == KEY_ESCAPE:
			_hk_capture = ""
			_refresh_sub()
			return
		if kc == 0:
			return
		if _hk_capture == "menu":
			_hk_menu = kc
		else:
			_hk_cycle = kc
		_hk_capture = ""
		_save_hotkeys()
		_refresh_sub()
		get_viewport().set_input_as_handled()
		return
	# 正在输入文字时不抢键（预设名称输入框）
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	# 若由外部加载器（统一框架 entry.gd）用 Alt+热键 驱动，这里让路，避免按一次开两次
	if Input.is_key_pressed(KEY_ALT):
		return
	if kc == _hk_menu:
		_toggle_menu()
		get_viewport().set_input_as_handled()
	elif kc == _hk_cycle:
		_cycle_difficulty()
		get_viewport().set_input_as_handled()

func _sync_preset() -> void:
	if _difficulty == CUSTOM or not PRESETS.has(_difficulty):
		return
	var vals: Array = PRESETS[_difficulty]
	for i in PRESET_KEYS.size():
		api.set_setting(PRESET_KEYS[i], vals[i])


func _rescale_fleet() -> void:
	# 切难度时把场上载具按新口径折算，保证“原版=官方血量、平衡/硬核=新血量”
	if _veh.is_empty():
		return
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v) or bool(v.get("dead")):
			continue
		var st = _veh.get(int(v.get_instance_id()), null)
		if st == null:
			continue
		var kind := int(st["kind"])
		var old_cap: float = float(st["hp0"]) * float(st["scale"])
		if old_cap <= 0.01:
			continue
		var new_cap: float = _veh_cap(kind)
		var ratio: float = new_cap / old_cap
		var hp: float = maxf(float(v.get("hp")), 0.0) * ratio
		v.set("hp", minf(hp, new_cap))
		st["scale"] = new_cap / float(st["hp0"])
		st["last_hp"] = minf(hp, new_cap)


func _cb_none(_v) -> void:
	pass


func _cb_trench(_v) -> void:
	_apply_trench()


func _cb_armor(_v) -> void:
	_apply_armor_scale_now()


func _cb_inf(_v) -> void:
	_apply_inf_now()


func _cb_diff(v) -> void:
	_on_difficulty_changed(String(v))


func _register_settings() -> void:
	api.register_setting("difficulty", {
		"type": "choice", "label": "难度档位",
		"description": "原版=游戏原样；平衡=爆炸致死+装甲增强+部位损伤+AI脱困；硬核=更狠；自定义=按下面逐单位数值",
		"options": ["原版", "平衡", "硬核", CUSTOM], "default": "平衡",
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
		"description": "在逐单位系数之上再乘的全局倍率。1.0=原版硬度",
		"default": 1.6, "min": 1.0, "max": 2.0, "step": 0.1,
		"callback": Callable(self, "_cb_armor"),
	})
	api.register_setting("kind_balance", {
		"type": "bool", "label": "按单位修正耐久（载具+兵种）",
		"description": "平衡/硬核档使用默认系数表；自定义档始终使用你改的数值",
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
		"description": "载具发动机/方向机受损时，在车顶显示彩色文字",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("at_boost", {
		"type": "bool", "label": "反坦克补偿（默认关）",
		"description": "开启后识别到火箭筒/反坦克导弹命中会追加 50% 伤害",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("unstick", {
		"type": "bool", "label": "AI 载具脱困倒车",
		"description": "AI 载具卡住 3 秒以上时自动倒车脱困",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("hp_display", {
		"type": "bool", "label": "血量显示按实际值（悬停板/属性卡）",
		"description": "把悬停板和属性卡里的百分比/数字改成实际生效血量，关闭则显示游戏原版比例",
		"default": true, "callback": Callable(self, "_cb_none"),
	})


# ---------------- 难度 ----------------

func _on_difficulty_changed(d: String) -> void:
	if d == CUSTOM:
		_difficulty = d
		_apply_trench()
		_apply_custom_all()
		_rescale_fleet()
		_toast("拟真强度：" + CUSTOM)
		api.log_info("[realism] difficulty → " + CUSTOM)
		return
	if not PRESETS.has(d):
		return
	_difficulty = d
	var vals: Array = PRESETS[d]
	for i in PRESET_KEYS.size():
		api.set_setting(PRESET_KEYS[i], vals[i])
	_apply_trench()
	_apply_armor_scale_now()
	_rescale_fleet()
	_toast("拟真强度：" + d)
	api.log_info("[realism] difficulty → " + d)


func _cycle_difficulty() -> void:
	var order := ["原版", "平衡", "硬核", CUSTOM]
	api.set_setting("difficulty", order[(order.find(_difficulty) + 1) % order.size()])


func _force_custom() -> void:
	if String(api.get_setting("difficulty", "平衡")) != CUSTOM:
		api.set_setting("difficulty", CUSTOM)
	else:
		_difficulty = CUSTOM
		_apply_custom_all()


func _on_match_started(_g) -> void:
	_active = true
	_sol_hp.clear()
	_sol_f.clear()
	_veh.clear()
	_stats = {"blast": 0, "small": 0, "engine": 0, "lay": 0, "unstick": 0, "at": 0, "repaired": 0}
	_apply_trench()
	if _difficulty == CUSTOM:
		_apply_custom_all()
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
	if want_aim:
		while args.has("--notrenchrest"):
			args.erase("--notrenchrest")
	elif not args.has("--notrenchrest"):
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


func _fac_of(o) -> String:
	# 阵营：blue / red / rebels；拿不到就返回空串
	if o == null:
		return ""
	var t := int(o.get("team"))
	var idx := t
	if t >= 0 and t < Game.factions.size():
		idx = int(Game.factions[t])
	var names := ["blue", "red", "rebels"]
	return names[clampi(idx, 0, 2)]


func _fac_label(f: String) -> String:
	match f:
		"blue":
			return "蓝方（西方）"
		"red":
			return "红方（东方）"
		"rebels":
			return "叛军"
	return "全部 AI / 双方"


func _armor_for(kind: int, global_scale: float, fac: String = "") -> float:
	if fac != "" and _fac_veh.has(fac) and (_fac_veh[fac] as Dictionary).has(kind):
		var fc := float((_fac_veh[fac] as Dictionary)[kind])
		if _difficulty == CUSTOM:
			return fc * global_scale if _custom_global else fc
		return fc * global_scale
	if _difficulty == CUSTOM:
		# 自定义档以用户填的逐单位系数为准；可选再乘全局倍率
		var c := float(_custom_veh.get(kind, KIND_SCALE.get(kind, 1.0)))
		return c * global_scale if _custom_global else c
	var base := 1.0
	if bool(api.get_setting("kind_balance", true)):
		base = float(KIND_SCALE.get(kind, 1.0))
	return base * global_scale


func _vanilla_max(kind: int) -> float:
	# 原版上限：300 × 官方系数，修理/治疗会被夹在这个值上
	return 300.0 * float(Vehicle.HP_SCALE[clampi(kind, 0, Vehicle.HP_SCALE.size() - 1)])


func _module_on(kind: int) -> bool:
	if not bool(api.get_setting("modules", true)):
		return false
	if kind in CLASS_MBT:
		return bool(api.get_setting("mod_mbt", true))
	if kind in CLASS_IFV:
		return bool(api.get_setting("mod_ifv", true))
	return false


func _apply_armor_scale_now() -> void:
	if api == null:
		return
	var g := float(api.get_setting("armor_scale", 1.6))
	var per_unit := _difficulty == CUSTOM or bool(api.get_setting("kind_balance", true))
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		var id: int = v.get_instance_id()
		var st: Dictionary = _veh.get(id, {})
		if st.is_empty():
			continue
		var want := _armor_for(int(v.get("kind")), g, _fac_of(v)) if per_unit else 1.0
		var old := float(st.get("scale", 1.0))
		if is_equal_approx(old, want):
			continue
		v.set("hp", float(v.get("hp")) / maxf(old, 0.01) * want)
		st["scale"] = want
		st["last_hp"] = float(v.get("hp"))
		_veh[id] = st


func _apply_inf_now() -> void:
	if api == null:
		return
	var per_unit := _difficulty == CUSTOM or bool(api.get_setting("kind_balance", true))
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		if bool(s.get("dead")) or bool(s.get("downed")):
			continue
		var id: int = s.get_instance_id()
		var f := _inf_factor(_soldier_class(s), _fac_of(s)) if per_unit else 1.0
		var old := float(_sol_f.get(id, 1.0))
		if is_equal_approx(old, f):
			_sol_f[id] = f
			continue
		var hp := float(s.get("hp"))
		if hp <= 0.0:
			continue
		s.set("hp", clampf(hp / maxf(old, 0.01) * f, 1.0, 300.0))
		_sol_f[id] = f
		_sol_hp[id] = float(s.get("hp"))


func _apply_custom_all() -> void:
	_apply_armor_scale_now()
	_apply_inf_now()


# ---------------- 自定义数据 ----------------

func _load_custom() -> void:
	_custom_veh.clear()
	_custom_inf.clear()
	_presets.clear()
	var data = api.load_json(CUSTOM_FILE, {})
	if data is Dictionary:
		var fvd: Dictionary = data.get("fac_veh", {})
		for f in fvd.keys():
			var inner: Dictionary = fvd[f]
			var t: Dictionary = {}
			for k in inner.keys():
				t[int(str(k))] = clampf(float(inner[k]), VEH_MIN, VEH_MAX)
			_fac_veh[str(f)] = t
		var fid: Dictionary = data.get("fac_inf", {})
		for f in fid.keys():
			var inner2: Dictionary = fid[f]
			var t2: Dictionary = {}
			for k in inner2.keys():
				t2[int(str(k))] = clampf(float(inner2[k]), INF_MIN, INF_MAX)
			_fac_inf[str(f)] = t2
		var vd: Dictionary = data.get("veh", {})
		for k in vd.keys():
			_custom_veh[int(str(k))] = clampf(float(vd[k]), VEH_MIN, VEH_MAX)
		var fd: Dictionary = data.get("inf", {})
		for k in fd.keys():
			_custom_inf[int(str(k))] = clampf(float(fd[k]), INF_MIN, INF_MAX)
		var pd: Dictionary = data.get("presets", {})
		if pd is Dictionary:
			_presets = pd
		_custom_global = bool(data.get("custom_global", false))
	for k in KIND_SCALE.keys():
		if not _custom_veh.has(k):
			_custom_veh[k] = float(KIND_SCALE[k])
	for k in INF_SCALE.keys():
		if not _custom_inf.has(k):
			_custom_inf[k] = float(INF_SCALE[k])


func _load_names() -> void:
	_names.clear()
	_names_fac.clear()
	var data = api.load_json(NAMES_FILE, {})
	if data is Dictionary:
		var vd: Dictionary = data.get("vehicles", {})
		for k in vd.keys():
			_names[int(str(k))] = str(vd[k])
		var fd: Dictionary = data.get("by_faction", {})
		for f in fd.keys():
			var inner: Dictionary = fd[f]
			var t: Dictionary = {}
			var vv: Dictionary = inner.get("vehicles", {})
			for k in vv.keys():
				t[int(str(k))] = str(vv[k])
			_names_fac[str(f)] = t


# ---------------- 动态单位表（适配其他模组换皮 / 新增单位） ----------------

func _veh_kinds() -> Array:
	var out: Array = []
	var dict = Vehicle.Kind
	if dict is Dictionary:
		for nm in dict.keys():
			out.append(int(dict[nm]))
	else:
		for k in KIND_SCALE.keys():
			out.append(int(k))
	out.sort()
	return out


func _inf_kinds() -> Array:
	var out: Array = []
	var dict = SoldierClass.Kind
	if dict is Dictionary:
		for nm in dict.keys():
			out.append(int(dict[nm]))
	else:
		for k in INF_SCALE.keys():
			out.append(int(k))
	out.sort()
	return out


func _veh_name(k: int, fac: String = "") -> String:
	if fac != "" and _names_fac.has(fac) and (_names_fac[fac] as Dictionary).has(k):
		return String((_names_fac[fac] as Dictionary)[k])
	if _names.has(k):
		return String(_names[k])
	var live := _live_veh_name(k)
	if live != "":
		return live
	var tl := _meta_name(int(VEH_TOOL.get(k, -1)))
	if tl != "":
		return tl
	var base: Array = Vehicle.KIND_NAME
	if k >= 0 and k < base.size():
		var raw := String(base[k])
		if raw != "":
			var t := tr(raw)
			return raw if (t == "" or t == raw) else t
	return String(VEH_NAMES.get(k, "载具%d" % k))


func _inf_name(k: int, fac: String = "") -> String:
	var tl := _meta_name(int(INF_TOOL.get(k, -1)))
	if tl != "":
		return tl
	var base: Array = SoldierClass.NAME
	if k >= 0 and k < base.size():
		var raw := String(base[k])
		if raw != "":
			var t := tr(raw)
			return raw if (t == "" or t == raw) else t
	return String(INF_NAMES.get(k, "兵种%d" % k))


func _live_veh_name(k: int) -> String:
	## 场上已有该型号时，直接读它当前的显示名（换皮模组会在 label() 里返回新名字）。
	if api == null:
		return ""
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		if int(v.get("kind")) != k:
			continue
		var s := ""
		if v.has_method("label"):
			s = String(v.call("label"))
		elif v.has_method("display_name"):
			s = String(v.call("display_name"))
		if s != "":
			return s
	return ""


func _meta_name(tool: int) -> String:
	## 社区整合包把替换/新增单位名写进 Engine meta（如 community_china_labels: {tool: 名字}）。
	if tool < 0:
		return ""
	for key in ["community_china_labels", "community_labels", "unit_labels"]:
		if Engine.has_meta(key):
			var d = Engine.get_meta(key)
			if d is Dictionary and (d as Dictionary).has(tool):
				var s := String((d as Dictionary)[tool])
				if s != "":
					return s
	return ""


func _save_custom() -> void:
	if api == null:
		return
	api.save_json(CUSTOM_FILE, {"veh": _custom_veh, "inf": _custom_inf, "presets": _presets,
		"custom_global": _custom_global,
		"fac_veh": _fac_veh, "fac_inf": _fac_inf})


func _reset_custom_values() -> void:
	if _edit_fac != "":
		_fac_veh.erase(_edit_fac)
		_fac_inf.erase(_edit_fac)
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
		return
	for k in KIND_SCALE.keys():
		_custom_veh[k] = float(KIND_SCALE[k])
	for k in INF_SCALE.keys():
		_custom_inf[k] = float(INF_SCALE[k])
	_save_custom()
	_apply_custom_all()
	_refresh_sub()


func _nudge_custom(table: String, key: int, d: float) -> void:
	if _edit_fac != "":
		if table == "veh":
			if not _fac_veh.has(_edit_fac):
				_fac_veh[_edit_fac] = {}
			var t: Dictionary = _fac_veh[_edit_fac]
			t[key] = snappedf(clampf(float(t.get(key, _custom_veh.get(key, KIND_SCALE.get(key, 1.0)))) + d, VEH_MIN, VEH_MAX), 0.01)
		else:
			if not _fac_inf.has(_edit_fac):
				_fac_inf[_edit_fac] = {}
			var t2: Dictionary = _fac_inf[_edit_fac]
			t2[key] = snappedf(clampf(float(t2.get(key, _custom_inf.get(key, INF_SCALE.get(key, 1.0)))) + d, INF_MIN, INF_MAX), 0.01)
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
		return
	if table == "veh":
		_custom_veh[key] = snappedf(clampf(float(_custom_veh.get(key, 1.0)) + d, VEH_MIN, VEH_MAX), 0.01)
	else:
		_custom_inf[key] = snappedf(clampf(float(_custom_inf.get(key, 1.0)) + d, INF_MIN, INF_MAX), 0.01)
	_force_custom()
	_save_custom()
	_refresh_sub()


func _save_preset(name: String) -> void:
	var n := name.strip_edges()
	if n == "":
		_toast("请先输入预设名称")
		return
	if not _presets.has(n) and _presets.size() >= CUSTOM_MAX_PRESETS:
		_toast("预设最多 %d 个，请先删除" % CUSTOM_MAX_PRESETS)
		return
	_presets[n] = {"veh": _custom_veh.duplicate(true), "inf": _custom_inf.duplicate(true)}
	_save_custom()
	_toast("已保存预设：" + n)
	_refresh_sub()


func _load_preset(name: String) -> void:
	if not _presets.has(name):
		return
	var pd: Dictionary = _presets[name]
	var vd: Dictionary = pd.get("veh", {})
	for k in vd.keys():
		_custom_veh[int(str(k))] = clampf(float(vd[k]), VEH_MIN, VEH_MAX)
	var fd: Dictionary = pd.get("inf", {})
	for k in fd.keys():
		_custom_inf[int(str(k))] = clampf(float(fd[k]), INF_MIN, INF_MAX)
	_save_custom()
	_force_custom()
	_toast("已载入预设：" + name)
	_refresh_sub()


func _delete_preset(name: String) -> void:
	_presets.erase(name)
	_save_custom()
	_refresh_sub()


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


func _process(delta: float) -> void:
	# 回退模式（非 SE 加载器）自己驱动 tick / match 事件
	if api is Host:
		api.fallback_tick(delta)
	# 悬停板每帧由游戏重算百分比；这里在它之后把数值改回我们的实际血量
	if api == null or not _active:
		return
	if not bool(api.get_setting("hp_display", true)):
		return
	_plate_t -= delta
	if _plate_t <= 0.0:
		_plate_t = 0.4
		_plate_nodes = api.find_nodes_by_script("hover_plate.gd")
	_patch_plates()
	_hull_t -= delta
	if _hull_t <= 0.0:
		_hull_t = 0.4
		_hull_nodes = api.find_nodes_by_script("hull_card.gd")
		_army_nodes = api.find_nodes_by_script("army_bar.gd")
		_dossier_nodes = api.find_nodes_by_script("dossier.gd")
	_patch_hull_cards()
	_patch_army_cards()
	_patch_roster_rows()
	_mark_t -= delta
	if _mark_t <= 0.0:
		_mark_t = 0.3
		_mark_nodes = api.find_nodes_by_script("unit_marks.gd")
	_patch_marks()


func _veh_cap(kind: int, fac: String = "") -> float:
	# 该单位在“我们口径”下的满血值：按单位修正开启时 = 300×系数×全局倍率；
	# 关掉修正（原版档）时退回官方上限，保证原版档满血仍是 100%。
	var g := float(api.get_setting("armor_scale", 1.6))
	if _difficulty == CUSTOM or bool(api.get_setting("kind_balance", true)):
		return maxf(300.0 * _armor_for(kind, g, fac), 1.0)
	return maxf(_vanilla_max(kind), 1.0)


func _patch_hull_cards() -> void:
	# 档案卡 vm 里只有 id/kind 和比例，比例会被 clamp 掉超出原版上限的部分；
	# 所以按 id 找到载具本体，直接读真实 hp，再换算成我们的口径。
	var live := {}
	for v in api.get_vehicles():
		if v != null and is_instance_valid(v):
			live[int(v.get_instance_id())] = v
	for c in _hull_nodes:
		if c == null or not is_instance_valid(c):
			continue
		var vm = c.get("vm")
		if not (vm is Dictionary) or not (vm as Dictionary).has("id"):
			continue
		var vv = live.get(int((vm as Dictionary).get("id", 0)))
		if vv == null or not is_instance_valid(vv):
			continue
		var kind := int(vv.get("kind"))
		var cap := _veh_cap(kind, _fac_of(vv))
		var actual := maxf(float(vv.get("hp")), 0.0)
		(vm as Dictionary)["hp"] = clampf(actual / cap, 0.0, 1.0)
		(vm as Dictionary)["hp_word"] = "%d/%d" % [int(ceil(actual)), int(ceil(cap))]
		if Time.get_ticks_msec() > _hull_log_t:
			_hull_log_t = Time.get_ticks_msec() + 3000
			api.log_info("[realism] card kind=%d hp=%.1f cap=%.1f diff=%s" % [kind, actual, cap, _difficulty])


func _patch_marks() -> void:
	# 世界里单位图标下方那条血线：游戏用 hp / 官方上限，满血也填不满。
	# 这里在它汇总数据之后、真正绘制之前把比例换成我们口径。
	for mk in _mark_nodes:
		if mk == null or not is_instance_valid(mk):
			continue
		# 真正的 Mark 节点挂在 mk 的 _root 下面，必须递归找，直接子节点只有 _root。
		for c in mk.find_children("*", "Node2D", true, false):
			var e = c.get("e")
			if not (e is Dictionary):
				continue
			var hull = (e as Dictionary).get("hull")
			if hull == null or not is_instance_valid(hull):
				continue
			if bool(hull.get("dead")):
				continue
			var kind := int(hull.get("kind"))
			var cap := _veh_cap(kind, _fac_of(hull))
			var frac := clampf(float(hull.get("hp")) / maxf(cap, 1.0), 0.0, 1.0)
			if absf(float((e as Dictionary).get("str", 1.0)) - frac) > 0.01:
				(e as Dictionary)["str"] = frac
				c.call("queue_redraw")


func _patch_army_cards() -> void:
	# 军队栏（屏幕下方那排单位卡片）的血条也按我们的上限算
	for b in _army_nodes:
		if b == null or not is_instance_valid(b):
			continue
		var cards = b.get("_cards")
		if not (cards is Array):
			continue
		for c in cards:
			if c == null or not is_instance_valid(c):
				continue
			var hull = c.get("hull")
			if hull == null or not is_instance_valid(hull) or not (hull is Vehicle):
				continue
			var kind := int(hull.get("kind"))
			var cap := _veh_cap(kind, _fac_of(hull))
			var frac := clampf(float(hull.get("hp")) / cap, 0.0, 1.0)
			if absf(float(c.get("frac")) - frac) > 0.002:
				c.set("frac", frac)
				c.call("queue_redraw")


func _patch_roster_rows() -> void:
	# 左下角列表里载具行的血量比例
	for d in _dossier_nodes:
		if d == null or not is_instance_valid(d):
			continue
		var roster = d.get("_roster")
		if roster == null or not is_instance_valid(roster):
			continue
		var rows = roster.get("rows")
		if not (rows is Array):
			continue
		for r in rows:
			if not (r is Dictionary):
				continue
			var body = (r as Dictionary).get("body")
			if body == null or not is_instance_valid(body) or not (body is Vehicle):
				continue
			var kind := int(body.get("kind"))
			var cap := _veh_cap(kind, _fac_of(body))
			(r as Dictionary)["hp"] = clampf(float(body.get("hp")) / cap, 0.0, 1.0)


func _patch_plates() -> void:
	var g := float(api.get_setting("armor_scale", 1.6))
	for p in _plate_nodes:
		if p == null or not is_instance_valid(p):
			continue
		var t = p.get("_target")
		if t == null or not is_instance_valid(t) or not (t is Vehicle):
			continue
		if bool(t.get("dead")):
			continue
		var kind := int(t.get("kind"))
		var maxv := 300.0 * _armor_for(kind, g, _fac_of(t))
		var frac := clampf(float(t.get("hp")) / maxf(maxv, 1.0), 0.0, 1.0)
		var tag := "" if frac >= 0.995 else "%d%%" % int(ceil(frac * 100.0))
		var meter := -1.0 if frac >= 0.995 else frac
		var ink: Color = Dossier.INK if frac > 0.6 else (Dossier.WARN if frac > 0.3 else Dossier.BAD)
		var changed := false
		if absf(float(p.get("meter")) - meter) > 0.002 or String(p.get("tag")) != tag:
			p.set("meter", meter)
			p.set("tag", tag)
			p.set("tag_ink", ink)
			p.set("meter_ink", ink)
			changed = true
		if _patch_plate_rows(p, frac, t, maxv):
			changed = true
		if changed:
			var panel = p.get("_panel")
			if panel != null and is_instance_valid(panel):
				panel.call("queue_redraw")


func _patch_plate_rows(p, frac: float, t, maxv: float) -> bool:
	var rows = p.get("rows")
	if not (rows is Array):
		return false
	var pct := "%d%%" % int(ceil(frac * 100.0))
	var tone: int = Dossier.Tone.CALM if frac > 0.6 else (Dossier.Tone.WARN if frac > 0.3 else Dossier.Tone.BAD)
	var changed := false
	for r in rows:
		if r is Dictionary and String((r as Dictionary).get("l", "")) == "HEALTH":
			if String((r as Dictionary).get("v", "")) != pct:
				(r as Dictionary)["v"] = pct
				(r as Dictionary)["t"] = tone
				changed = true
	var want_hp := "%d / %d" % [int(round(float(t.get("hp")))), int(round(maxv))]
	var seen_hp := false
	for r in rows:
		if r is Dictionary and String((r as Dictionary).get("l", "")) == "HP":
			seen_hp = true
			if String((r as Dictionary).get("v", "")) != want_hp:
				(r as Dictionary)["v"] = want_hp
				changed = true
	if not seen_hp:
		rows.append({"l": "HP", "v": want_hp, "t": Dossier.Tone.CALM, "n": true, "note": ""})
		changed = true
	return changed


func _soldier_class(s) -> int:
	var klass = s.get("cls")
	if klass == null:
		return -1
	return int(klass.get("kind"))


func _inf_factor(k: int, fac: String = "") -> float:
	if fac != "" and _fac_inf.has(fac) and (_fac_inf[fac] as Dictionary).has(k):
		return float((_fac_inf[fac] as Dictionary)[k])
	if _difficulty == CUSTOM:
		return float(_custom_inf.get(k, INF_SCALE.get(k, 1.0)))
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
		v.set("_laid_t", 0.0)


func _tick_soldiers() -> void:
	var lethal_blast := bool(api.get_setting("lethal_blast", true))
	var lethal_small := bool(api.get_setting("lethal_small", false))
	var per_unit := _difficulty == CUSTOM or bool(api.get_setting("kind_balance", true))
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		if bool(s.get("dead")):
			_sol_hp.erase(id)
			_sol_f.erase(id)
			continue
		var hp := float(s.get("hp"))
		if per_unit and not _sol_hp.has(id) and hp >= 99.0:
			var f := _inf_factor(_soldier_class(s), _fac_of(s))
			if f != 1.0:
				hp = 100.0 * f
				s.set("hp", hp)
			_sol_f[id] = f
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
		if lethal_blast and prev >= BLAST_HP_MIN:
			s.call("_die")
			_stats["blast"] += 1
			continue
		if lethal_small and downed:
			if randf() < SMALL_KILL_CHANCE:
				s.call("_die")
				_stats["small"] += 1


func _tick_vehicles(dt: float) -> void:
	if _difficulty == "原版":
		return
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
			var sc := _armor_for(kind, g, _fac_of(v))
			# 以 300 为统一基准：原版各车型血量差异很大（卡车仅 78），
			# 这里按“表里写多少就是多少”重设为 300×系数，避免二次缩放。
			var target := 300.0 * sc
			v.set("hp", target)
			st = {"kind": kind, "scale": sc, "hp0": 300.0, "last_hp": target,
				"engine": false, "lay": false, "lay_yaw": 0.0, "stuck": 0.0, "cool": 0.0,
				"label": null}
			_veh[id] = st
			continue
		var kind := int(st["kind"])
		var hp_now := float(v.get("hp"))
		var hp_cap := float(st["hp0"]) * float(st["scale"])
		var van := _vanilla_max(kind)
		# 原版修理会把血量夹回 max_hp()（300×官方系数）；被夹时恢复原值，不当作损伤
		if hp_cap > van + 1.0 and float(st["last_hp"]) > van + 1.0\
		and hp_now <= van + 1.0 and hp_now < float(st["last_hp"]) - 0.5:
			v.set("hp", float(st["last_hp"]))
			hp_now = float(st["last_hp"])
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
	_sheet_t -= dt
	if _sheet_t <= 0.0:
		_sheet_t = 0.5
		_sheet_nodes = api.find_nodes_by_script("stats_sheet.gd")
	_tick_sheets(g)


func _tick_sheets(g: float) -> void:
	# 游戏内的单位属性卡按 300×官方系数 显示血量；这里把它改成我们实际生效的数值
	var sheets: Array = _sheet_nodes
	for n in sheets:
		if n == null or not is_instance_valid(n):
			continue
		if not bool(n.get("visible")):
			continue
		var vm = n.get("vm")
		if not (vm is Dictionary) or vm.is_empty():
			continue
		if not bool(vm.get("hull", false)):
			continue
		var kind := int(vm.get("kind", -1))
		if kind < 0:
			continue
		var target := 300.0 * _armor_for(kind, g)
		# 首次接管时记下游戏原本的数字；之后每次切档都从原值重算，避免重复缩放
		if not vm.has("_rp_orig"):
			vm["_rp_orig"] = float(vm.get("hp", 300.0))
			var t0 = vm.get("takes", [])
			vm["_rp_takes0"] = (t0 as Array).duplicate(true) if t0 is Array else []
		var orig := float(vm["_rp_orig"])
		if absf(float(vm.get("_rp_applied", -1.0)) - target) < 0.01:
			continue
		var ratio := target / maxf(orig, 0.01)
		var takes0 = vm.get("_rp_takes0", [])
		if takes0 is Array and not takes0.is_empty():
			var nt: Array = []
			for row in takes0:
				var r: Array = (row as Array).duplicate()
				for i in range(1, r.size()):
					r[i] = int(round(float(r[i]) * ratio))
				nt.append(r)
			vm["takes"] = nt
		vm["hp"] = target
		vm["_rp_applied"] = target
		n.call("queue_redraw")


func _maybe_at_bonus(v, st: Dictionary, drop: float, zone: int) -> void:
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
	if float(st["stuck"]) < 5.0 or float(st["cool"]) > 0.0:
		return
	if v.has_method("attacking") and bool(v.call("attacking")):
		st["stuck"] = 0.0
		return
	var fwd: Vector3 = -v.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return
	fwd = fwd.normalized()
	v.call("order_to", v.global_position - fwd * 7.0)
	st["stuck"] = 0.0
	st["cool"] = 15.0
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


# ---------------- 面板 ----------------

func _toggle_menu() -> void:
	if _menu == null:
		_build_menu()
	_menu.visible = not _menu.visible
	if not _menu.visible:
		_hk_capture = ""
		return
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
	frame.offset_left = -560.0
	frame.offset_right = -24.0
	frame.offset_top = 100.0
	frame.offset_bottom = 100.0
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
	if _sub_kind != "":
		_build_sub_view()
		return
	_build_main_view()


func _build_sub_view() -> void:
	var head := HBoxContainer.new()
	_menu_box.add_child(head)
	var back := Button.new()
	back.text = "‹ 返回"
	back.pressed.connect(_back_to_main)
	head.add_child(back)
	var tl := Label.new()
	tl.text = "自定义数值"
	tl.add_theme_font_size_override("font_size", 18)
	head.add_child(tl)
	var sc := ScrollContainer.new()
	var vh: float = float(api.get_tree().root.size.y)
	sc.custom_minimum_size = Vector2(0, clampf(vh * 0.62, 320.0, 620.0))
	_menu_box.add_child(sc)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(0, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	sc.add_child(col)
	_sub_box = col
	match _sub_kind:
		"veh":
			tl.text = "载具数值"
			_build_veh_list()
		"inf":
			tl.text = "步兵数值"
			_build_inf_list()
		"preset":
			tl.text = "数值预设"
			_build_preset_list()
		"hotkey":
			tl.text = "热键设置"
			_build_hotkey_list()


func _back_to_main() -> void:
	_sub_kind = ""
	_refresh_menu()


func _build_main_view() -> void:
	var title := Label.new()
	title.text = "拟真强化 · Realism+ v1.9.2"
	title.add_theme_font_size_override("font_size", 20)
	_menu_box.add_child(title)
	var sub := Label.new()
	sub.text = "%s 开关本面板 · %s 切换难度" % [_hk_text(_hk_menu), _hk_text(_hk_cycle)]
	sub.modulate = Color(1, 1, 1, 0.6)
	_menu_box.add_child(sub)
	_menu_box.add_child(HSeparator.new())
	_add_choice_row("难度档位", "difficulty", ["原版", "平衡", "硬核", CUSTOM])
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
	var hint := Label.new()
	hint.text = "自定义：逐单位改耐久，改完即时生效；该档按你填的数值为准（全局倍率不参与）"
	hint.modulate = Color(1, 1, 1, 0.55)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(380, 0)
	_menu_box.add_child(hint)
	var b_veh := Button.new()
	b_veh.text = "载具数值（29 项）…"
	b_veh.pressed.connect(func(): _open_sub("veh"))
	_menu_box.add_child(b_veh)
	var b_inf := Button.new()
	b_inf.text = "步兵数值（18 项）…"
	b_inf.pressed.connect(func(): _open_sub("inf"))
	_menu_box.add_child(b_inf)
	var b_pre := Button.new()
	b_pre.text = "数值预设（保存 / 载入）…"
	b_pre.pressed.connect(func(): _open_sub("preset"))
	_menu_box.add_child(b_pre)
	var b_hk := Button.new()
	b_hk.text = "热键设置（%s / %s）…" % [_hk_text(_hk_menu), _hk_text(_hk_cycle)]
	b_hk.pressed.connect(func(): _open_sub("hotkey"))
	_menu_box.add_child(b_hk)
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
	val.custom_minimum_size = Vector2(76, 0)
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


# ---------------- 子面板（逐单位数值 / 预设） ----------------

func _open_sub(kind: String) -> void:
	_sub_kind = kind
	_refresh_menu()


func _refresh_sub() -> void:
	_refresh_menu()



func _fac_selector(table: String) -> Control:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = "阵营："
	lb.custom_minimum_size = Vector2(60, 0)
	row.add_child(lb)
	var opts := [["", "全部"], ["blue", "蓝方"], ["red", "红方"], ["rebels", "叛军"]]
	for o in opts:
		var b := Button.new()
		b.text = String(o[1])
		b.disabled = _edit_fac == String(o[0])
		b.pressed.connect(func():
			_edit_fac = String(o[0])
			_refresh_sub()
		)
		row.add_child(b)
	var hint := Label.new()
	hint.text = "（选中某阵营后，这里改的系数只对该阵营生效）"
	hint.modulate = Color(1, 1, 1, 0.5)
	row.add_child(hint)
	return row


func _build_veh_list() -> void:
	_sub_box.add_child(_fac_selector("veh"))
	var tip := Label.new()
	tip.text = "载具耐久系数（×原版血量）｜当前档位：%s｜%s" % [_difficulty, _fac_label(_edit_fac)]
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	for k in _veh_kinds():
		_add_value_row(int(k), "veh", VEH_STEP)
	var bar := HBoxContainer.new()
	var reset := Button.new()
	reset.text = "恢复本阵营默认" if _edit_fac != "" else "全部恢复默认"
	reset.pressed.connect(_reset_custom_values)
	bar.add_child(reset)
	_sub_box.add_child(bar)


func _build_inf_list() -> void:
	_sub_box.add_child(_fac_selector("inf"))
	var tip := Label.new()
	tip.text = "步兵血量系数（100 血 × 系数）｜当前档位：%s｜%s" % [_difficulty, _fac_label(_edit_fac)]
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	for k in _inf_kinds():
		_add_value_row(int(k), "inf", INF_STEP)
	var bar := HBoxContainer.new()
	var reset := Button.new()
	reset.text = "全部恢复默认"
	reset.pressed.connect(_reset_custom_values)
	bar.add_child(reset)
	_sub_box.add_child(bar)


func _build_hotkey_list() -> void:
	var tip := Label.new()
	tip.text = "点「修改」后按下想用的键（Esc 取消）。关闭后立即生效，并写入 user://realism_plus_hotkeys.json"
	tip.modulate = Color(1, 1, 1, 0.65)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(400, 0)
	_sub_box.add_child(tip)
	_sub_box.add_child(HSeparator.new())
	_sub_box.add_child(_hotkey_row("打开 / 关闭面板", "menu"))
	_sub_box.add_child(_hotkey_row("切换难度", "cycle"))
	_sub_box.add_child(HSeparator.new())
	var reset := Button.new()
	reset.text = "恢复默认热键（F8 面板 / F6 难度）"
	reset.pressed.connect(func():
		_hk_menu = KEY_F8
		_hk_cycle = KEY_F6
		_hk_capture = ""
		_save_hotkeys()
		_refresh_sub()
	)
	_sub_box.add_child(reset)


func _hotkey_row(text: String, which: String) -> Control:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(180, 0)
	row.add_child(lb)
	var val := Label.new()
	var code := _hk_menu if which == "menu" else _hk_cycle
	var editing := _hk_capture == which
	val.text = "按下新按键…" if editing else _hk_text(code)
	val.custom_minimum_size = Vector2(120, 0)
	val.modulate = Color(1, 0.8, 0.3) if editing else Color(1, 1, 1, 0.9)
	row.add_child(val)
	var btn := Button.new()
	btn.text = "取消" if editing else "修改"
	btn.pressed.connect(func():
		_hk_capture = "" if editing else which
		_refresh_sub()
	)
	row.add_child(btn)
	return row

func _add_value_row(key: int, table: String, step: float) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	if table == "veh":
		lb.text = "%d. %s" % [key, _veh_name(key, _edit_fac)]
	else:
		lb.text = "%d. %s" % [key, _inf_name(key, _edit_fac)]
	lb.custom_minimum_size = Vector2(240, 0)
	lb.clip_text = true
	row.add_child(lb)
	var cur := 1.0
	if _edit_fac != "":
		if table == "veh":
			cur = float((_fac_veh.get(_edit_fac, {}) as Dictionary).get(key, _custom_veh.get(key, KIND_SCALE.get(key, 1.0))))
		else:
			cur = float((_fac_inf.get(_edit_fac, {}) as Dictionary).get(key, _custom_inf.get(key, INF_SCALE.get(key, 1.0))))
	else:
		cur = float(_custom_veh.get(key, 1.0)) if table == "veh" else float(_custom_inf.get(key, 1.0))
	var minus := Button.new()
	minus.text = "-"
	minus.pressed.connect(func(): _nudge_custom(table, key, -step))
	row.add_child(minus)
	var val := Label.new()
	val.text = "×%.2f" % cur
	val.custom_minimum_size = Vector2(76, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var plus := Button.new()
	plus.text = "+"
	plus.pressed.connect(func(): _nudge_custom(table, key, step))
	row.add_child(plus)
	var hp := Label.new()
	hp.text = "%d" % roundi(300.0 * cur) if table == "veh" else "%d" % roundi(100.0 * cur)
	hp.modulate = Color(1, 1, 1, 0.55)
	row.add_child(hp)
	_sub_box.add_child(row)


func _build_preset_list() -> void:
	var g := float(api.get_setting("armor_scale", 1.6))
	var tbar := HBoxContainer.new()
	var tg := Button.new()
	tg.text = "自定义档再乘全局倍率（×%.2f）：%s" % [g, "开" if _custom_global else "关"]
	tg.pressed.connect(func():
		_custom_global = not _custom_global
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
	)
	tbar.add_child(tg)
	var tinfo := Label.new()
	tinfo.text = "开启后：自定义血量 = 300 × 逐单位系数 × 全局倍率"
	tinfo.modulate = Color(1, 1, 1, 0.55)
	tbar.add_child(tinfo)
	_sub_box.add_child(tbar)
	_sub_box.add_child(HSeparator.new())
	var tip := Label.new()
	tip.text = "把当前逐单位数值存成预设，随时切换（最多 %d 个）" % CUSTOM_MAX_PRESETS
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	var bar := HBoxContainer.new()
	_preset_edit = LineEdit.new()
	_preset_edit.placeholder_text = "预设名称"
	_preset_edit.custom_minimum_size = Vector2(300, 0)
	bar.add_child(_preset_edit)
	var save := Button.new()
	save.text = "保存当前数值"
	save.pressed.connect(func(): _save_preset(_preset_edit.text))
	bar.add_child(save)
	_sub_box.add_child(bar)
	_sub_box.add_child(HSeparator.new())
	if _presets.is_empty():
		var empty := Label.new()
		empty.text = "（还没有预设）"
		empty.modulate = Color(1, 1, 1, 0.5)
		_sub_box.add_child(empty)
	var names := _presets.keys()
	names.sort()
	for n in names:
		var row := HBoxContainer.new()
		var lb := Label.new()
		lb.text = String(n)
		lb.custom_minimum_size = Vector2(240, 0)
		row.add_child(lb)
		var load_b := Button.new()
		load_b.text = "载入"
		var nm := String(n)
		load_b.pressed.connect(func(): _load_preset(nm))
		row.add_child(load_b)
		var over := Button.new()
		over.text = "覆盖"
		over.pressed.connect(func(): _save_preset(nm))
		row.add_child(over)
		var del := Button.new()
		del.text = "删除"
		del.pressed.connect(func(): _delete_preset(nm))
		row.add_child(del)
		_sub_box.add_child(row)
	_sub_box.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	var cur_lbl := Label.new()
	cur_lbl.text = "当前档位：%s" % _difficulty
	cur_lbl.modulate = Color(1, 1, 1, 0.6)
	foot.add_child(cur_lbl)
	var to_custom := Button.new()
	to_custom.text = "切到自定义档"
	to_custom.pressed.connect(func():
		api.set_setting("difficulty", CUSTOM)
		_refresh_sub())
	foot.add_child(to_custom)
	_sub_box.add_child(foot)
