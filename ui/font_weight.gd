extends Node
## Realism+ v2.10.2 · 界面字体粗细运行时控制器（纯客户端视觉设置，不参与联机同步）
## 与外部“中文字体粗细”模组同类能力的内置实现（不依赖、不修改、不打包该外部模组）：
##   - 扫描场景树中的 Control 与 Label3D 的字体资源（font / normal_font / bold_font / italics_font /
##     bold_italics_font / mono_font、Label.label_settings.font、Label3D.font）；
##   - 记录每份字体的原始 fallbacks 与含中文字符 RID 的 embolden / MSDF 状态；
##   - 通过 TextServer 对含中文 RID 应用 `原 embolden + ui_font_weight`；字体缺中文时按参考实现补系统 CJK fallback
##     （Microsoft YaHei / Microsoft JhengHei / Noto Sans CJK SC / SimHei），并用 FontVariation.variation_embolden；
##   - ui_font_weight == 0 或控制器关闭时完整恢复原 fallbacks / embolden / MSDF 并丢弃 FontVariation，不残留 CJK fallback 或双重加粗；
##   - 只改字重，不改字号（与 ui/font_size.gd 独立共存）；弱引用队列 + node_added + theme_changed，不每帧整树扫描。

const WEIGHT_KEY := "ui_font_weight"
const MIN_WEIGHT := -0.25
const MAX_WEIGHT := 1.5
const BUDGET_PER_FRAME := 96
const RESCAN_S := 2.0
const FONT_KEYS := ["font", "normal_font", "bold_font", "italics_font", "bold_italics_font", "mono_font"]
const CJK_PROBE := [20320, 20013, 30340]   # 你 / 中 / 的

var host = null
var api = null
var _weight := 0.0
var _alive := true
var _fonts: Dictionary = {}        # font instance_id -> {"font": Font, "fallbacks": Array[Font]}
var _rids: Dictionary = {}         # RID -> {"embolden": float, "msdf": bool}
var _nodes: Dictionary = {}        # node instance_id -> {"ref": WeakRef, "cb": Callable}
var _pending: Dictionary = {}      # instance_id -> WeakRef(node)
var _fallback: FontVariation = null
var _elapsed := 0.0
var _applied_total := 0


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
	_restore()
	var t := get_tree()
	if t != null and t.has_signal("node_added") and t.node_added.is_connected(_on_node_added):
		t.node_added.disconnect(_on_node_added)


func weight_value() -> float:
	return _weight


func active() -> bool:
	return _alive and absf(_weight) > 0.0001


func tracked_fonts() -> int:
	return _fonts.size()


func tracked_rids() -> int:
	return _rids.size()


func tracked_nodes() -> int:
	return _nodes.size()


func pending_count() -> int:
	return _pending.size()


func applied_total() -> int:
	return _applied_total


func has_fallback() -> bool:
	return _fallback != null


## 设置额外字重：0 → 完整恢复并停用；其它值 clamp 到 -0.25..1.5 并立即重新应用（不叠加旧值）
func set_weight(v) -> void:
	var w: float = clampf(float(v), MIN_WEIGHT, MAX_WEIGHT)
	if absf(w - _weight) < 0.0001:
		return
	_weight = w
	if not _alive or absf(_weight) < 0.0001:
		_restore()
		set_process(false)
		return
	set_process(true)
	if _fallback != null:
		_fallback.variation_embolden = _weight
	_apply_rids()
	_scan_tree_now()


func _restore() -> void:
	var ts: TextServer = TextServerManager.get_primary_interface()
	for record in _fonts.values():
		var f: Font = record.get("font", null)
		if f != null and is_instance_valid(f):
			var orig = record.get("fallbacks", null)
			if orig is Array and f.fallbacks != orig:
				f.fallbacks = orig
	for rid in _rids.keys():
		var r: Dictionary = _rids[rid]
		ts.font_set_embolden(rid, float(r.get("embolden", 0.0)))
		ts.font_set_multichannel_signed_distance_field(rid, bool(r.get("msdf", false)))
	for record in _fonts.values():
		var f2: Font = record.get("font", null)
		if f2 != null and is_instance_valid(f2):
			f2.emit_changed()
	_rids.clear()
	_fonts.clear()
	_fallback = null
	_pending.clear()
	_elapsed = 0.0
	for id in _nodes.keys():
		var rec = _nodes[id]
		if not (rec is Dictionary):
			continue
		var node = (rec.get("ref", null) as WeakRef).get_ref() if rec.get("ref", null) is WeakRef else null
		var cb = rec.get("cb", null)
		if node != null and is_instance_valid(node) and cb is Callable and cb.is_valid():
			if node.has_signal("theme_changed") and node.theme_changed.is_connected(cb):
				node.theme_changed.disconnect(cb)
	_nodes.clear()


## 一次性扫描当前场景树（仅切换字重时调用；不是每帧扫描）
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
		if n is Control or n is Label3D:
			_inspect(n)
		for c in n.get_children():
			stack.append(c)


func _on_node_added(node) -> void:
	if not active():
		return
	if node == null or not is_instance_valid(node):
		return
	if node is Control or node is Label3D:
		_pending[node.get_instance_id()] = weakref(node)


func _process(delta: float) -> void:
	if not active():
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
		for record in _fonts.values():
			var f: Font = record.get("font", null)
			if f != null and is_instance_valid(f):
				_remember_rids(f)
		for id in _nodes.keys():
			var rec = _nodes[id]
			if not (rec is Dictionary) or not (rec.get("ref", null) is WeakRef):
				_nodes.erase(id)
				continue
			var cur = (rec["ref"] as WeakRef).get_ref()
			if cur == null or not is_instance_valid(cur):
				_nodes.erase(id)
			else:
				_pending[id] = rec["ref"]


## 测试/立即处理：同步清空待处理队列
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
	if node == null or not is_instance_valid(node):
		return
	if not (node is Control or node is Label3D):
		return
	var id: int = node.get_instance_id()
	if not _nodes.has(id):
		var ref: WeakRef = weakref(node)
		var cb = null
		if node is Control:
			cb = func():
				if active():
					var cur = ref.get_ref()
					if cur != null and is_instance_valid(cur):
						_pending[cur.get_instance_id()] = ref
			if not node.theme_changed.is_connected(cb):
				node.theme_changed.connect(cb)
		_nodes[id] = {"ref": ref, "cb": cb}
	if node is Control:
		for key in FONT_KEYS:
			if node.has_theme_font(key):
				_remember_font(node.get_theme_font(key))
		if node is Label and node.label_settings != null:
			_remember_font(node.label_settings.font)
	elif node is Label3D:
		_remember_font(node.font)


func _make_fallback() -> FontVariation:
	if _fallback == null:
		var system := SystemFont.new()
		system.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC", "SimHei"])
		system.font_weight = 400
		_fallback = FontVariation.new()
		_fallback.base_font = system
		_fallback.variation_embolden = _weight
	return _fallback


func _remember_font(font) -> void:
	if font == null or not is_instance_valid(font) or not (font is Font):
		return
	if font == _fallback or _fonts.has(font.get_instance_id()):
		return
	var original: Array[Font] = font.fallbacks.duplicate()
	_fonts[font.get_instance_id()] = {"font": font, "fallbacks": original}
	for fb in original:
		_remember_font(fb)
	_remember_rids(font)
	# 默认拉丁字体缺中文字形：仅在缺 CJK 时补可调字重的系统 CJK fallback（与参考实现一致）
	if not font.has_char(20320) and font.has_char(65):
		var chain: Array[Font] = [_make_fallback()]
		chain.append_array(original)
		font.fallbacks = chain


func _remember_rids(font: Font) -> void:
	var ts: TextServer = TextServerManager.get_primary_interface()
	for rid in font.get_rids():
		if _rids.has(rid):
			continue
		var chars: String = ts.font_get_supported_chars(rid)
		var has_cjk := false
		for cp in CJK_PROBE:
			if chars.contains(String.chr(cp)):
				has_cjk = true
				break
		if not has_cjk:
			continue
		if _fallback != null and rid in _fallback.get_rids():
			continue
		_rids[rid] = {"embolden": float(ts.font_get_embolden(rid)),
			"msdf": bool(ts.font_is_multichannel_signed_distance_field(rid))}
		ts.font_set_multichannel_signed_distance_field(rid, false)
		ts.font_set_embolden(rid, float(_rids[rid]["embolden"]) + _weight)
		_applied_total += 1
		font.emit_changed()


func _apply_rids() -> void:
	var ts: TextServer = TextServerManager.get_primary_interface()
	for rid in _rids.keys():
		ts.font_set_embolden(rid, float((_rids[rid] as Dictionary).get("embolden", 0.0)) + _weight)
	for record in _fonts.values():
		var f: Font = record.get("font", null)
		if f != null and is_instance_valid(f):
			f.emit_changed()
