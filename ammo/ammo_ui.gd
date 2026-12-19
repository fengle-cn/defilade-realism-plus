extends Node
## Realism+ 弹药模块 UI（v2.9.0）：选中恰好 1 辆受支持载具时，左下角显示各弹种及余量，可点击切换；Alt+V 循环。
## 只读 ammo_subsystem.get_rows()；不接管鼠标（点击按钮才操作）。
## 联机客户端：只读房主快照，点击/Alt+V 仅向房主发请求（request_select），由房主校验后广播新快照。
## 摆放：避开原版左下角载具卡（host._hull_nodes）与 Realism+ 底部面板（乘员/步兵），不遮挡。
## v2.10.0 增补（1A）：弹药按钮悬停显示弹种种类（英文代号 + 中文类别名）与弹种名/ID；槽位标题与签名改用最终装填 reload_eff。

const UI_WIDTH := 430.0
const UI_BOTTOM_SAFE := 96.0
const SCAN_INTERVAL := 0.10
const PANEL_LAYER := 92
# 弹种种类中文映射（1A.1）；未列出的 class 原样显示，不猜
const CLASS_ZH := {
	"APFSDS": "尾翼稳定脱壳穿甲弹",
	"APDS": "脱壳穿甲弹",
	"AP": "穿甲弹",
	"HEAT": "破甲弹/空心装药破甲弹",
	"HE": "高爆弹",
	"HEI": "高爆燃烧弹",
	"API": "穿甲燃烧弹",
	"HEIAP": "高爆穿甲燃烧弹",
	"Canister": "霰弹",
	"ATGM": "反坦克导弹",
	"Rocket": "火箭弹",
	"Smoke": "烟雾弹",
	"SAM": "防空导弹",
	"Artillery": "火炮",
	"MLRS": "多管火箭",
	"Missile": "导弹",
}

var host = null
var api = null
var mgr = null
var _layer: CanvasLayer = null
var _panel: PanelContainer = null
var _box: VBoxContainer = null
var _sig := ""
var _t := 0.0
var _font = null
var _panel_key := 0


func setup(p_host, p_api, p_mgr) -> void:
	host = p_host
	api = p_api
	mgr = p_mgr
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = SCAN_INTERVAL
	_tick()


func _selected_vehicle():
	if api == null or not api.has_method("get_game"):
		return null
	var g = api.get_game()
	if g == null or not is_instance_valid(g):
		return null
	var cmd = g.get("command")
	if cmd == null or not is_instance_valid(cmd):
		return null
	var sv = cmd.get("selected_vehicles")
	if not (sv is Array):
		return null
	var arr: Array = sv
	if arr.size() != 1:
		return null
	var v = arr[0]
	if v == null or not is_instance_valid(v):
		return null
	if bool(v.get("dead")):
		return null
	return v


func _tick() -> void:
	if mgr == null or not mgr.is_active():
		_hide()
		return
	var v = _selected_vehicle()
	if v == null:
		_hide()
		return
	var rows: Array = mgr.get_rows(v)
	if rows.is_empty():
		_hide()
		return
	if _panel == null and not _build_panel():
		return
	var sig := _sig_of(v, rows)
	if sig == _sig and _panel.visible:
		_place(v)
		return
	_sig = sig
	_panel_key = v.get_instance_id()
	_rebuild(v, rows)
	_panel.visible = true
	_place(v)


func _sig_of(v, rows: Array) -> String:
	var s := str(v.get_instance_id()) + ("|C" if bool(mgr.call("is_client")) else "|L")
	for r in rows:
		s += "|" + str(r.get("slot", "")) + ":" + str(r.get("selected", 0)) + ":"
		for row in r.get("rows", []):
			# v2.10.0（1A.2）：最终装填值纳入签名——老兵晋级/乘员受伤/换岗导致最终值变化时重建面板
			s += str(row.get("id", "")) + "=" + str(row.get("count", 0)) + "/" + str(row.get("max", 0)) \
				+ "@" + str(row.get("reload_eff", 0.0)) + ","
	return s


func _build_panel() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var fp = "res://Assets/UI/fonts/NotoSansSC-Defilade.woff2"
	if ResourceLoader.exists(fp):
		_font = load(fp)
	_layer = CanvasLayer.new()
	_layer.name = "RP_AmmoLayer"
	_layer.layer = PANEL_LAYER
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.name = "RP_AmmoPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.075, 0.90)
	sb.border_color = Color(0.78, 0.74, 0.6, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.visible = false
	_layer.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	_panel.add_child(_box)
	return true


func _mk_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if _font is Font:
		l.add_theme_font_override("font", _font)
	return l


## v2.10.0（1A.1）：弹种种类中文名；未知 class 返回 ""（调用方原样显示英文代号，不猜）
static func class_zh(cls: String) -> String:
	return str(CLASS_ZH.get(cls, ""))


## v2.10.0（1A.1）：弹药按钮悬停文本。例：3BM42 · 3BM42 Mango · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）
## 未知 class 原样显示：ID · 名称 · 弹种：<class>
static func ammo_tooltip(aid: String, name_zh: String, cls: String) -> String:
	var nm := name_zh if name_zh != "" else aid
	var c := cls if cls != "" else "未知"
	var zh := class_zh(c)
	if zh == "":
		return "%s · %s · 弹种：%s" % [aid, nm, c]
	return "%s · %s · 弹种：%s（%s）" % [aid, nm, c, zh]


func _slot_title(slot_name: String, reload_s: float) -> String:
	var base := slot_name
	if slot_name == "shell":
		base = "主炮弹种"
	elif slot_name == "tow":
		base = "反坦克导弹"
	if reload_s > 0.0:
		return "%s(%.1fs)" % [base, reload_s]
	return base


func _rebuild(v, rows: Array) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var client_mode: bool = bool(mgr.call("is_client"))
	_box.add_child(_mk_label("弹药" + ("（只读 · 房主权威）" if client_mode else ""), 13, Color(0.96, 0.93, 0.82)))
	var vid: int = v.get_instance_id()
	for r in rows:
		var slot_name := str(r.get("slot", ""))
		var row_items: Array = r.get("rows", [])
		if row_items.is_empty():
			continue
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 3)
		_box.add_child(hb)
		var rl := 0.0
		var sel_i := int(r.get("selected", 0))
		if sel_i >= 0 and sel_i < row_items.size():
			var sel_item: Dictionary = row_items[sel_i]
			# v2.10.0（1A.2）：槽位标题显示当前选中弹种的最终装填值（已乘老兵/乘员倍率；客户端为房主权威值）
			rl = float(sel_item.get("reload_eff", 0.0))
			if rl <= 0.0:
				rl = float(sel_item.get("reload_s", 0.0))
		hb.add_child(_mk_label(_slot_title(slot_name, rl), 11, Color(0.82, 0.86, 0.9)))
		for i in range(row_items.size()):
			var item: Dictionary = row_items[i]
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			var sel: bool = (i == sel_i)
			b.text = "%s%s ×%d" % ["▶ " if sel else "", str(item.get("id", "")), int(item.get("count", 0))]
			b.add_theme_font_size_override("font_size", 11)
			if _font is Font:
				b.add_theme_font_override("font", _font)
			var cnt := int(item.get("count", 0))
			b.disabled = cnt <= 0 and not sel
			if sel:
				b.modulate = Color(1.0, 0.9, 0.6)
			else:
				b.modulate = Color(0.88, 0.92, 0.98, 1.0) if cnt > 0 else Color(0.5, 0.5, 0.5, 1.0)
			var aid := str(item.get("id", ""))
			# v2.10.0（1A.1）：悬停显示弹种种类（中文类别名 + 英文代号）与弹种名/ID；余量 0 的按钮也要能弹出：
			# disabled Button 不接收鼠标事件 → 外层透明包装节点持 tooltip，按钮设为 IGNORE 让包装节点接收悬停。
			var tip := ammo_tooltip(aid, str(item.get("name", aid)), str(item.get("class", "")))
			b.tooltip_text = tip
			var wrap := MarginContainer.new()
			wrap.mouse_filter = Control.MOUSE_FILTER_STOP
			wrap.tooltip_text = tip
			wrap.add_child(b)
			if b.disabled:
				b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.pressed.connect(func():
				var vv = instance_from_id(vid)
				if vv != null and mgr != null:
					mgr.select_ammo(vv, slot_name, aid)
					_sig = "")
			hb.add_child(wrap)
	var hint := "Alt+V 切换弹种 · 悬停弹药查看弹种种类 · 装填为最终值"
	if client_mode:
		hint = "Alt+V / 点击 = 向房主请求切弹（以房主快照为准）"
	_box.add_child(_mk_label(hint, 10, Color(0.62, 0.68, 0.78)))


## 收集需要避让的屏幕矩形：当前载具的原版左下角载具卡 + Realism+ 底部面板（乘员/步兵）
func _avoid_rects(v) -> Array:
	var out: Array = []
	if host == null or not is_instance_valid(host):
		return out
	var vid: int = v.get_instance_id() if v != null and is_instance_valid(v) else 0
	var hn = host.get("_hull_nodes")
	if hn is Array:
		for c in hn:
			if c == null or not is_instance_valid(c) or not (c is Control):
				continue
			if not (c as Control).is_visible_in_tree():
				continue
			var vm = c.get("vm")
			if not (vm is Dictionary):
				continue
			if int((vm as Dictionary).get("id", -1)) != vid:
				continue
			out.append((c as Control).get_global_rect())
	var crew = host.get("_crew")
	if crew != null and is_instance_valid(crew):
		var cp = crew.get("ui_panel")
		if cp != null and is_instance_valid(cp) and cp is Control and (cp as Control).is_visible_in_tree():
			out.append((cp as Control).get_global_rect())
	var inf = host.get("_inf_ui")
	if inf != null and is_instance_valid(inf):
		var ip = inf.get("_panel")
		if ip != null and is_instance_valid(ip) and ip is Control and (ip as Control).is_visible_in_tree():
			out.append((ip as Control).get_global_rect())
	return out


func _place(v = null) -> void:
	if _panel == null:
		return
	var vp = get_viewport()
	if vp == null:
		return
	var sz: Vector2 = vp.get_visible_rect().size
	var w: float = minf(UI_WIDTH, maxf(300.0, sz.x - 40.0))
	_panel.custom_minimum_size = Vector2(w, 0.0)
	_panel.size = Vector2(w, 0.0)
	var min_sz: Vector2 = _panel.get_combined_minimum_size()
	_panel.size = Vector2(w, min_sz.y)
	var h: float = _panel.size.y
	var x := 16.0
	var y: float = maxf(8.0, sz.y - UI_BOTTOM_SAFE - h)
	var blocks: Array = _avoid_rects(v)
	for _k in range(4):
		var rect := Rect2(Vector2(x, y), Vector2(w, h))
		var moved := false
		for b in blocks:
			if not (b is Rect2):
				continue
			var br: Rect2 = b
			if not rect.intersects(br):
				continue
			# 放到该遮挡物上方
			y = maxf(8.0, br.position.y - h - 8.0)
			rect = Rect2(Vector2(x, y), Vector2(w, h))
			moved = true
		if not moved:
			break
	_panel.position = Vector2(x, y)


func _hide() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.visible = false
	_sig = ""
