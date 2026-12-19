extends Control
## Realism+ v2.8.0 · 原版左下角载具卡（HullCard）额外乘员点绘制层
##
## 背景：0.1.250 原版 hull_card.gd::draw_plan / _plan_air 只绘制 seats[0]/seats[1] 两个乘员点；
## Realism+ 的 3/4 席乘员数据（vm.crew 3/4 行、vm.plan.seats 3/4 项）已在 v2.7.0 补齐。
## 本脚本作为 HullCard 的子节点（挂在 card._face 上，与原版 draw_face 共用坐标系）只绘制
## 索引 >= 2 的额外乘员点；seats[0]/seats[1] 仍由原版绘制，不重画、不改游戏脚本/pck。
## 随父卡片释放自动清理；位置/尺寸跟随父节点；圆点样式与原版 _seat 一致：
##   1 = 小圆点(存活)；2 = 大淡红圈 + 红点(阵亡/缺员)；3 = 橙点(待补位)；0 = 不画。

const PAD := 16.0
const PLAN := Vector2(64.0, 30.0)
const STATS_Y := 126.0
const SEAT_R := 1.8
const DEAD_R := 3.4
const DEAD_R2 := 2.0
const COL_SEAT := Color(0.955, 0.958, 0.955, 0.62)
const COL_BAD := Color(1.0, 0.5, 0.44)
const COL_WARN := Color(0.98, 0.7, 0.36)
const SHAPE_TRACKS := 0
const SHAPE_WHEELS := 1
const SHAPE_AIR := 2

var card: Control = null
var host = null
var _parent: Control = null
var _extra_lift := false
var _last_sig := ""
var _sig_ok := false


func setup(p_card, p_host = null) -> void:
	card = p_card
	host = p_host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	var par: Control = null
	if card != null and is_instance_valid(card):
		var f = card.get("_face")
		if f != null and is_instance_valid(f) and f is Control:
			# 原版 _face 已按 lift() 调整 position，overlay 作为其子节点自动跟随入场动画
			par = f as Control
			_extra_lift = false
		else:
			par = card
			_extra_lift = true
	_parent = par
	if _parent != null:
		position = Vector2.ZERO
		size = _parent.size
	if card != null and is_instance_valid(card) and card.has_signal("draw"):
		var cb := Callable(self, "_on_card_draw")
		if not card.is_connected("draw", cb):
			card.connect("draw", cb)
	set_process(true)


func _process(_dt: float) -> void:
	if card == null or not is_instance_valid(card) or _parent == null or not is_instance_valid(_parent):
		queue_free()
		return
	if size != _parent.size:
		size = _parent.size
		queue_redraw()
		_sig_ok = false
	if not _sig_ok:
		var sig := _seats_sig()
		_sig_ok = true
		if sig != _last_sig:
			_last_sig = sig
			queue_redraw()


func _on_card_draw() -> void:
	queue_redraw()


## 由 main.gd 在 vm 补丁重建后调用：同步尺寸并重绘
func refresh() -> void:
	if card == null or not is_instance_valid(card):
		return
	if _parent != null and is_instance_valid(_parent) and size != _parent.size:
		size = _parent.size
	_last_sig = _seats_sig()
	_sig_ok = true
	queue_redraw()


func _seats_sig() -> String:
	var plan := _plan()
	if plan.is_empty():
		return ""
	return str(plan.get("seats", []))


func _plan() -> Dictionary:
	if card == null or not is_instance_valid(card):
		return {}
	var vm = card.get("vm")
	if not (vm is Dictionary):
		return {}
	var pl = (vm as Dictionary).get("plan", null)
	return pl if pl is Dictionary else {}


func _card_const(name: String, dflt):
	if card != null and is_instance_valid(card):
		var sc = card.get_script()
		if sc != null:
			var cm = sc.get_script_constant_map()
			if cm.has(name):
				return cm[name]
	return dflt


func _plan_rect() -> Rect2:
	var w := 0.0
	if _parent != null and is_instance_valid(_parent):
		w = _parent.size.x
	elif card != null and is_instance_valid(card):
		w = card.size.x
	var pad := float(_card_const("PAD", PAD))
	var plan_sz: Vector2 = _card_const("PLAN", PLAN)
	var y := float(_card_const("STATS_Y", STATS_Y))
	if card != null and is_instance_valid(card):
		var yv = card.get("_y")
		if yv is Dictionary and (yv as Dictionary).has("stats"):
			y = float((yv as Dictionary)["stats"])
	return Rect2(Vector2(w - pad - plan_sz.x - 4.0, y - plan_sz.y + 4.0), plan_sz)


## 圆点样式映射（与原版 HullCard._seat 一致）：返回 {} 表示不绘制
static func seat_style(state: int) -> Dictionary:
	match state:
		1:
			return {"r": SEAT_R, "color": COL_SEAT, "ring": false}
		2:
			return {"r": DEAD_R2, "color": COL_BAD, "ring": true, "ring_r": DEAD_R, "ring_alpha": 0.22}
		3:
			return {"r": DEAD_R2, "color": COL_WARN, "ring": false}
	return {}


## 纯计算：额外乘员点（索引 >= 2 且状态非 0）
## 地面车（TRACKS/WHEELS）：body = Rect2(x0+2, y0+H*0.2, L-4, H*0.6)；第 3 席 = 车长位(body 30%,38%)，第 4 席 = 装填手位(body 30%,72%)
## 直升机（AIR）：机身椭圆内 a0 + (-0.06L, ∓0.10H)，不压住 seats[0](a0+0.20L,0) / seats[1](a0+0.09L,0)
func _seat_points(plan: Dictionary, pr: Rect2) -> Array:
	var seats = plan.get("seats", [])
	if not (seats is Array):
		return []
	var n: int = (seats as Array).size()
	if n <= 2:
		return []
	var shape := int(plan.get("shape", SHAPE_TRACKS))
	var out: Array = []
	var L: float = pr.size.x
	var H: float = pr.size.y
	var x0: float = pr.position.x
	var y0: float = pr.position.y
	if shape == SHAPE_AIR:
		var a0 := Vector2(x0 + L * 0.42, y0 + H * 0.5)
		var offs: Array = [Vector2(-L * 0.06, -H * 0.10), Vector2(-L * 0.06, H * 0.10)]
		for i in range(2, n):
			var st := int((seats as Array)[i])
			if st <= 0:
				continue
			var o: Vector2 = offs[clampi(i - 2, 0, offs.size() - 1)]
			out.append({"index": i, "state": st, "at": a0 + o})
		return out
	var body := Rect2(x0 + 2.0, y0 + H * 0.2, L - 4.0, H * 0.6)
	var rel: Array = [Vector2(0.30, 0.38), Vector2(0.30, 0.72)]
	for i in range(2, n):
		var st2 := int((seats as Array)[i])
		if st2 <= 0:
			continue
		var rv: Vector2 = rel[clampi(i - 2, 0, rel.size() - 1)]
		out.append({"index": i, "state": st2, "at": body.position + Vector2(body.size.x * rv.x, body.size.y * rv.y)})
	return out


func _active() -> bool:
	if host != null and is_instance_valid(host):
		if host.get("_active") == false:
			return false
	if card != null and is_instance_valid(card) and not bool(card.get("visible")):
		return false
	return true


func _draw() -> void:
	if not _active():
		return
	var plan := _plan()
	if plan.is_empty():
		return
	var pr := _plan_rect()
	if _extra_lift and card != null and is_instance_valid(card) and card.has_method("lift"):
		pr.position.y += float(card.call("lift"))
	var pts := _seat_points(plan, pr)
	if pts.is_empty():
		return
	for e in pts:
		var st := seat_style(int(e["state"]))
		if st.is_empty():
			continue
		var at: Vector2 = e["at"]
		if bool(st.get("ring", false)):
			draw_circle(at, float(st["ring_r"]), Color(st["color"], float(st["ring_alpha"])), true, -1.0, true)
		draw_circle(at, float(st["r"]), st["color"], true, -1.0, true)
