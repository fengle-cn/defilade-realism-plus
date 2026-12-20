extends Node
## Realism+ v2.10.1 · 界面字体大小倍率运行时控制器（纯客户端视觉设置，不参与联机同步）
## 只做字号：扫描场景树中的 Control（2D UI；跳过 Node2D 下的单位兵牌/标记与 Label3D），
## 对实际存在的字体大小主题项（font_size / normal_font_size / bold_font_size / italics_font_size /
## bold_italics_font_size / mono_font_size）记录原值与是否覆盖，再 add_theme_font_size_override(round(原值 × scale)，最小 1)；
## 对 Label.label_settings.font_size 记录原值后按同一比例缩放（共享 LabelSettings 只记一次）。
## ui_font_scale==1.0 时恢复全部原值并停止处理；动态新增节点走弱引用队列（每帧预算，不整树扫描）；
## theme_changed 重新入队；参考 chinese_font_weight 的弱引用/队列思路，但只改字号，不碰 TextServer embolden / 字体字重，
## 可与字体粗细模组并存。未知主题键不猜（只探测固定白名单，has_theme_font_size 为假则跳过）。

const SCALE_KEY := "ui_font_scale"
const MIN_SCALE := 0.8
const MAX_SCALE := 1.5
const BUDGET_PER_FRAME := 64
const RESCAN_S := 2.0
const MAX_UI_ANCESTOR_DEPTH := 16
# Godot 4 标准字体大小主题项（未知键不猜）
const FONT_SIZE_KEYS := ["font_size", "normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]

var host = null
var api = null
var _scale := 1.0
var _alive := true
var _pending: Dictionary = {}      # instance_id -> WeakRef(Control)
var _controls: Dictionary = {}     # instance_id -> {"ref": WeakRef, "cb": Callable, "keys": {key: {"base": int, "had": bool, "applied": int}}}
var _ls: Dictionary = {}           # LabelSettings instance_id -> {"ref": WeakRef, "base": int, "applied": int}
var _elapsed := 0.0
var _applied_total := 0            # 诊断：累计写入次数（测试用）


func setup(p_host, p_api) -> void:
	host = p_host
	api = p_api
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if api != null and api.has_method("on"):
		api.on("node_added", _on_node_added)
	var t := get_tree()
	if t != null and t.has_signal("node_added") and not t.node_added.is_connected(_on_node_added):
		t.node_added.connect(_on_node_added)


func _exit_tree() -> void:
	_alive = false
	_restore_all()
	var t := get_tree()
	if t != null and t.has_signal("node_added") and t.node_added.is_connected(_on_node_added):
		t.node_added.disconnect(_on_node_added)


func scale_value() -> float:
	return _scale


func tracked_count() -> int:
	return _controls.size()


func pending_count() -> int:
	return _pending.size()


func applied_total() -> int:
	return _applied_total


## 设置倍率：1.0（或关闭）→ 恢复全部原值；其它值 → 立即全树扫描一次并应用；之后新增节点走队列
func set_scale(v) -> void:
	var s: float = clampf(float(v), MIN_SCALE, MAX_SCALE)
	if absf(s - _scale) < 0.0001:
		return
	_scale = s
	if not _alive or _scale == 1.0:
		_restore_all()
		set_process(false)
		return
	set_process(true)
	_scan_tree_now()


func _restore_all() -> void:
	for id in _controls.keys():
		var rec = _controls[id]
		if not (rec is Dictionary):
			continue
		var node = (rec.get("ref", null) as WeakRef).get_ref() if rec.get("ref", null) != null else null
		if node != null and is_instance_valid(node):
			var keys: Dictionary = rec.get("keys", {})
			for key in keys.keys():
				var kr: Dictionary = keys[key]
				if bool(kr.get("had", false)):
					if not node.has_theme_font_size_override(key) or node.get_theme_font_size(key) != int(kr.get("base", 0)):
						node.add_theme_font_size_override(key, int(kr.get("base", 1)))
				else:
					if node.has_theme_font_size_override(key):
						node.remove_theme_font_size_override(key)
			var cb = rec.get("cb", null)
			if cb is Callable and cb.is_valid() and node.theme_changed.is_connected(cb):
				node.theme_changed.disconnect(cb)
	_controls.clear()
	for id in _ls.keys():
		var lr = _ls[id]
		if not (lr is Dictionary):
			continue
		var res = (lr.get("ref", null) as WeakRef).get_ref() if lr.get("ref", null) != null else null
		if res != null and is_instance_valid(res):
			if res.font_size != int(lr.get("base", 0)):
				res.font_size = int(lr.get("base", 0))
	_ls.clear()
	_pending.clear()
	_elapsed = 0.0


## 一次性扫描当前场景树（只在切换倍率时调用；不是每帧扫描）
func _scan_tree_now() -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var stack: Array = [tree.root]
	var guard := 0
	while not stack.is_empty() and guard < 200000:
		guard += 1
		var n = stack.pop_back()
		if n == null or not is_instance_valid(n):
			continue
		if n is Control:
			_inspect(n)
		for c in n.get_children():
			stack.append(c)


## 2D UI 判定：Control 且祖先链上没有 Node2D（跳过单位兵牌/标记下的控件）
func _is_ui_control(node) -> bool:
	if node == null or not is_instance_valid(node) or not (node is Control):
		return false
	if node is Label3D:
		return false
	var p = node.get_parent()
	var depth := 0
	while p != null and depth < MAX_UI_ANCESTOR_DEPTH:
		if p is Node2D:
			return false
		if p is Viewport:
			return true
		p = p.get_parent()
		depth += 1
	return depth < MAX_UI_ANCESTOR_DEPTH


func _on_node_added(node) -> void:
	if not _alive or _scale == 1.0:
		return
	if node == null or not is_instance_valid(node) or not (node is Control):
		return
	_pending[node.get_instance_id()] = weakref(node)


func _process(delta: float) -> void:
	if not _alive or _scale == 1.0:
		return
	if not _pending.is_empty():
		var budget := BUDGET_PER_FRAME
		for id in _pending.keys():
			var ref = _pending.get(id, null)
			_pending.erase(id)
			var node = ref.get_ref() if ref is WeakRef else null
			if node != null and is_instance_valid(node):
				_inspect(node)
			budget -= 1
			if budget <= 0:
				break
	_elapsed += delta
	if _elapsed >= RESCAN_S:
		_elapsed = 0.0
		for id in _controls.keys():
			var rec = _controls[id]
			if not (rec is Dictionary) or not (rec.get("ref", null) is WeakRef):
				_controls.erase(id)
				continue
			var n = (rec["ref"] as WeakRef).get_ref()
			if n == null or not is_instance_valid(n):
				_controls.erase(id)
			else:
				_pending[id] = rec["ref"]
		for id in _ls.keys():
			var lr = _ls[id]
			if not (lr is Dictionary) or not (lr.get("ref", null) is WeakRef):
				_ls.erase(id)
				continue
			var r = (lr["ref"] as WeakRef).get_ref()
			if r == null or not is_instance_valid(r):
				_ls.erase(id)


## 测试/立即处理：同步清空待处理队列（正常运行时由 _process 按每帧预算处理）
func flush_pending() -> int:
	var n := 0
	var guard := 0
	while not _pending.is_empty() and guard < 5000:
		guard += 1
		var ids: Array = _pending.keys()
		for id in ids:
			var ref = _pending.get(id, null)
			_pending.erase(id)
			var node = ref.get_ref() if ref is WeakRef else null
			if node != null and is_instance_valid(node):
				_inspect(node)
				n += 1
	return n


func _inspect(node) -> void:
	if not _is_ui_control(node):
		return
	var id: int = node.get_instance_id()
	var rec = _controls.get(id, null)
	if rec == null:
		var ref: WeakRef = weakref(node)
		var cb: Callable = func():
			if _alive and _scale != 1.0:
				var cur = ref.get_ref()
				if cur != null and is_instance_valid(cur):
					_pending[cur.get_instance_id()] = ref
		if not node.theme_changed.is_connected(cb):
			node.theme_changed.connect(cb)
		rec = {"ref": ref, "cb": cb, "keys": {}}
		_controls[id] = rec
	var keys: Dictionary = rec["keys"]
	for key in FONT_SIZE_KEYS:
		if not node.has_theme_font_size(key):
			continue
		var cur_size: int = node.get_theme_font_size(key)
		var has_ov: bool = node.has_theme_font_size_override(key)
		var kr = keys.get(key, null)
		if kr == null:
			kr = {"base": cur_size, "had": has_ov, "applied": cur_size}
			keys[key] = kr
		else:
			# 外部改了覆盖值（不是我们写入的）→ 以新值作为原值重新缩放
			if has_ov and cur_size != int(kr.get("applied", -999999)) and cur_size != int(kr.get("base", -999998)):
				kr["base"] = cur_size
				kr["had"] = true
			elif not has_ov and not bool(kr.get("had", false)) and cur_size != int(kr.get("base", -999998)):
				# 主题基础值变化（未覆盖时 get_theme_font_size 返回主题值）
				kr["base"] = cur_size
		var target: int = maxi(1, int(round(float(int(kr["base"])) * _scale)))
		if not has_ov or cur_size != target:
			node.add_theme_font_size_override(key, target)
			_applied_total += 1
		kr["applied"] = target
	if node is Label:
		var ls = node.label_settings
		if ls != null:
			var lid: int = ls.get_instance_id()
			var lr = _ls.get(lid, null)
			if lr == null:
				lr = {"ref": weakref(ls), "base": int(ls.font_size), "applied": int(ls.font_size)}
				_ls[lid] = lr
			else:
				if int(ls.font_size) != int(lr.get("applied", -999999)) and int(ls.font_size) != int(lr.get("base", -999998)):
					lr["base"] = int(ls.font_size)
			var lt: int = maxi(1, int(round(float(int(lr["base"])) * _scale)))
			if int(ls.font_size) != lt:
				ls.font_size = lt
				_applied_total += 1
			lr["applied"] = lt
