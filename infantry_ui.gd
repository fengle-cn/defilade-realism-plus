extends Node
## Realism+ v2.4.3：选中单个步兵时显示压力 / 老兵 / 伤势状态。
## 只读 main.gd 的 _rp、_sol_p 和原版 Soldier 字段；不接管鼠标、不改变玩法。
## v2.10.1：koh1 接管物理层（koh_ov）时不再追加“伤势：由断肢接管”“状态：由断肢接管（倒地/治疗中）”固定行，
## 只保留 KOH1 动态行（断肢伤势/行动/后送/分诊）与压力/老兵/士气；KOH1 行为空时显示“KOH1：无伤情记录”；
## ABSENT 时保持原 v2.10.0 的伤势/状态行；UNSUPPORTED/客户端未同步的 KOH1 提示行不变。

var host = null
var api = null
var _layer: CanvasLayer = null
var _panel: PanelContainer = null
var _title: Label = null
var _over: Label = null
var _rows: Array = []
var _t := 0.0
var _key := ""

const UI_WIDTH := 520.0
const UI_BOTTOM_SAFE := 96.0
const SCAN_INTERVAL := 0.10
const NORMAL := Color(0.9, 0.94, 0.9)


func setup(p_host, p_api) -> void:
	host = p_host
	api = p_api
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	if host == null or not is_instance_valid(host) or api == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = SCAN_INTERVAL
	_tick()


func _tick() -> void:
	if host == null or not is_instance_valid(host):
		return
	if not bool(host.get("_active")):
		_hide()
		return
	if host.has_method("_rp_enabled") and not bool(host.call("_rp_enabled")):
		_hide()
		return
	var body = _selected_soldier()
	if body == null:
		_hide()
		return
	if _panel == null and not _build_panel():
		return
	_apply(status_lines(body))


func _selected_soldier():
	var g = null
	if api.has_method("get_game"):
		g = api.get_game()
	if g == null:
		return null
	var cmd = g.get("command")
	if cmd == null:
		return null
	var sv = cmd.get("selected_vehicles")
	if sv != null and sv is Array and not (sv as Array).is_empty():
		return null
	var sm = cmd.get("selected_men")
	if sm == null or not (sm is Array):
		return null
	var men: Array = sm
	if men.size() != 1:
		return null
	var m = men[0]
	if m == null or not is_instance_valid(m):
		return null
	var body = m.get("body")
	if body == null or not is_instance_valid(body):
		body = m
	if body == null or not is_instance_valid(body):
		return null
	if bool(body.get("dead")):
		return null
	return body


func _build_panel() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var font = load("res://Assets/UI/fonts/NotoSansSC-Defilade.woff2")
	_layer = CanvasLayer.new()
	_layer.name = "RP_InfStatusLayer"
	_layer.layer = 91
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.name = "RP_InfStatusPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.075, 0.88)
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
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 1)
	_panel.add_child(vb)
	_title = _mk_label(vb, 13, Color(0.96, 0.93, 0.82), font)
	_over = _mk_label(vb, 11, Color(0.82, 0.86, 0.9), font)
	# v2.9.0：koh1 多行状态块（断肢伤势最多 3 行 + 行动 + 后送 + 分诊 + 压力/老兵/状态/士气）→ 16 行容量
	for i in 16:
		_rows.append(_mk_label(vb, 11, NORMAL, font))
	return true


func _mk_label(parent: Node, size: int, color: Color, font) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font is Font:
		l.add_theme_font_override("font", font)
	parent.add_child(l)
	return l


func _apply(data: Dictionary) -> void:
	if _panel == null:
		return
	var rows: Array = data.get("rows", [])
	var sig := str(data.get("title", "")) + "|" + str(data.get("over", ""))
	for r in rows:
		if r is Dictionary:
			sig += "|" + str(r.get("text", "")) + ":" + str(r.get("color", ""))
	if sig == _key and _panel.visible:
		_place()
		return
	_key = sig
	_title.text = str(data.get("title", ""))
	_over.text = str(data.get("over", ""))
	_over.visible = _over.text != ""
	for i in _rows.size():
		var l: Label = _rows[i]
		if i < rows.size() and rows[i] is Dictionary:
			var rr: Dictionary = rows[i]
			l.visible = true
			l.text = str(rr.get("text", ""))
			var c = rr.get("color", NORMAL)
			l.add_theme_color_override("font_color", c if c is Color else NORMAL)
		else:
			l.visible = false
	_panel.visible = true
	_place()


func _place() -> void:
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
	var y: float = sz.y - UI_BOTTOM_SAFE - _panel.size.y
	_panel.position = Vector2((sz.x - w) * 0.5, maxf(8.0, y))


func _hide() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.visible = false
	_key = ""


func _num(d: Dictionary, key: String) -> float:
	var v = d.get(key, 0.0)
	if v == null:
		return 0.0
	return float(v)


## v2.5.0：联机客户端读取房主设置快照（经 main.gd realism_setting），单机读本端设置
func _setting(key: String, def_value):
	if host != null and is_instance_valid(host) and host.has_method("realism_setting"):
		return host.call("realism_setting", key, def_value)
	return api.get_setting(key, def_value) if api != null else def_value


func status_lines(body) -> Dictionary:
	var id: int = body.get_instance_id()
	var hp_v = body.get("hp")
	var hp: float = 100.0 if hp_v == null else float(hp_v)
	var downed: bool = bool(body.get("downed"))
	var r: Dictionary = {}
	var rp = host.get("_rp") if host != null else null
	if rp is Dictionary and (rp as Dictionary).has(id):
		r = (rp as Dictionary)[id]
	var p: Dictionary = {}
	var sp = host.get("_sol_p") if host != null else null
	if sp is Dictionary and (sp as Dictionary).has(id):
		p = (sp as Dictionary)[id]
	var hard: bool = String(host.get("_difficulty") if host != null else "平衡") == "硬核"
	var psych_on: bool = bool(_setting("inf_psych", true))
	var vet_on: bool = bool(_setting("inf_veteran", true))
	var selfaid_on: bool = bool(_setting("inf_selfaid", true))

	var bleed := _num(p, "bleed")
	var leg := _num(p, "leg")
	var arm := _num(p, "arm")
	var head := _num(p, "head")
	var wound_bits: Array = []
	if bleed > 0.05:
		wound_bits.append("流血 %.1fs" % bleed)
	if leg > 0.05:
		wound_bits.append("腿伤 %.1fs" % leg)
	if arm > 0.05:
		wound_bits.append("臂伤 %.1fs" % arm)
	if head > 0.05:
		wound_bits.append("头伤 %.1fs" % head)
	var wound_txt := "无"
	if not wound_bits.is_empty():
		wound_txt = " ｜ ".join(wound_bits)
	# v2.6.0：koh1（断肢模组）启用时伤势层由 koh1 接管；无 koh1 时不显示 KOH1 行
	var koh_ov: bool = host != null and is_instance_valid(host) and host.has_method("_koh_overlap") and bool(host.call("_koh_overlap"))
	var koh_line := ""
	if host != null and is_instance_valid(host) and host.has_method("_koh_status_line"):
		koh_line = str(host.call("_koh_status_line", body))
	# v2.9.0：koh1 多行只读状态块（ABSENT → []；UNSUPPORTED/未同步 → 提示行；COMPAT → 断肢/行动/后送/分诊）
	var koh_rows: Array = []
	if host != null and is_instance_valid(host) and host.has_method("_koh_status_rows"):
		var kb = host.call("_koh_status_rows", body)
		if kb is Array:
			koh_rows = kb
	if koh_rows.is_empty() and koh_line != "":
		koh_rows = [{"text": koh_line}]
	if koh_ov:
		wound_txt = "由断肢接管"
	# v2.7.0：独立物理伤情（仅无 koh1 且 inf_trauma 开启）
	var trauma_on: bool = host != null and is_instance_valid(host) and host.has_method("_trauma_on") and bool(host.call("_trauma_on"))
	var morale_on: bool = host != null and is_instance_valid(host) and host.has_method("_morale_on") and bool(host.call("_morale_on"))
	var pain := _num(p, "pain")
	var shock := _num(p, "shock")
	var wound_load := _num(p, "wound_load")
	var fracture_t := _num(p, "fracture_t")
	var fracture_part := str(p.get("fracture_part", ""))
	var crush_t := _num(p, "crush_t")
	var organ_hits := int(_num(p, "organ_hits"))
	var infected := bool(p.get("infected", false))
	var sepsis := bool(p.get("sepsis", false))
	var trauma_row := ""
	var triage_lbl := ""
	if not koh_ov and trauma_on:
		if host != null and is_instance_valid(host) and host.has_method("_rp_triage_label"):
			triage_lbl = str(host.call("_rp_triage_label", body, id, r, p))
		var bits: Array = []
		if pain >= 0.5:
			bits.append("疼痛 %d" % int(round(pain)))
		if shock >= 0.5:
			bits.append("休克 %d" % int(round(shock)))
		if wound_load >= 1.0:
			bits.append("伤口负荷 %d" % int(round(wound_load)))
		if fracture_t > 0.0:
			bits.append("%s骨折 %.0fs" % ["腿" if fracture_part == "leg" else "臂", fracture_t])
		if crush_t > 0.0:
			bits.append("挤压伤 %.0fs" % crush_t)
		if infected:
			bits.append("感染")
		if sepsis:
			bits.append("脓毒症")
		if organ_hits > 0:
			bits.append("器官命中 %d/4" % organ_hits)
		if not bits.is_empty():
			if triage_lbl != "":
				bits.append("分诊：" + triage_lbl)
			trauma_row = "伤情：" + " ｜ ".join(bits)
		elif triage_lbl != "" and triage_lbl != "稳定" and (not wound_bits.is_empty() or downed):
			# 没有 v2.7.0 创伤字段时（旧路径/仅流血腿伤），分诊并入伤势行，保持原有四行布局
			wound_txt += " ｜ 分诊：" + triage_lbl
	# v2.7.0：小队/全队士气与指挥提示（房主/单机实时；客户端读房主同步镜像）
	var ms: Dictionary = {}
	if host != null and is_instance_valid(host) and host.has_method("realism_morale_for_soldier"):
		var mv = host.call("realism_morale_for_soldier", body)
		if mv is Dictionary:
			ms = mv
	var sq_morale := _num(ms, "squad")
	var tm_morale := _num(ms, "team")
	var show_morale := morale_on and not ms.is_empty() and (sq_morale > 0.0 or tm_morale > 0.0)

	var stress := _num(r, "stress")
	var stress_tier := "镇定"
	if stress >= 90.0:
		stress_tier = "崩溃"
	elif stress >= 75.0:
		stress_tier = "慌乱"
	elif stress >= 50.0:
		stress_tier = "紧张"
	var stress_col := NORMAL
	if psych_on:
		if stress >= 90.0:
			stress_col = Color(1.0, 0.38, 0.35)
		elif stress >= 75.0:
			stress_col = Color(1.0, 0.62, 0.28)
		elif stress >= 50.0:
			stress_col = Color(1.0, 0.86, 0.35)
	var stress_txt := "关闭"
	if psych_on:
		stress_txt = "%d（%s）" % [int(round(stress)), stress_tier]

	var xp := _num(r, "xp")
	var tier := 0
	if host != null and host.has_method("_rp_tier"):
		tier = int(host.call("_rp_tier", r))
	var vnames := ["新兵", "老兵", "精英"]
	var vet_txt := "关闭"
	var vet_col := NORMAL
	if vet_on:
		vet_txt = "经验 %d（%s）" % [int(round(xp)), vnames[clampi(tier, 0, 2)]]
		if tier == 2:
			vet_col = Color(0.96, 0.86, 0.55)
		elif tier == 1:
			vet_col = Color(0.78, 0.9, 1.0)

	var stabilized := bool(r.get("stabilized", false))
	var aid_t := _num(r, "aid_t")
	var stab_t := _num(r, "stab_t")
	var dtv = body.get("downed_t")
	var downed_t: float = 0.0 if dtv == null else float(dtv)
	var death_cap := 20.0 if hard else 30.0
	var aid_cap := 8.0
	if host != null and host.has_method("_rp_selfaid_time"):
		aid_cap = float(host.call("_rp_selfaid_time", r, hard, p))
	var stab_cap := 15.0
	if host != null and host.has_method("_rp_stab_time"):
		stab_cap = float(host.call("_rp_stab_time", r, hard))
	var state_txt := "站立"
	var state_col := NORMAL
	if koh_ov:
		# 清醒自救/倒地自稳/流血死亡窗口已让位 koh1，不再显示 Realism+ 的自救与死亡倒计时
		state_txt = "由断肢接管"
		if downed:
			state_txt += "（倒地）"
		if bool(body.get("being_healed")):
			state_txt += "（治疗中）"
		state_col = Color(0.78, 0.9, 1.0)
	elif downed:
		if stabilized:
			state_txt = "倒地：已自稳"
			state_col = Color(0.78, 0.9, 1.0)
		else:
			var rem := maxf(0.0, death_cap - downed_t)
			state_txt = "倒地：%.1fs 后死亡" % rem
			if selfaid_on:
				state_txt += " ｜ 自稳 %.1f/%.1fs" % [stab_t, stab_cap]
			else:
				state_txt += "（自救关闭）"
			state_col = Color(1.0, 0.38, 0.35)
	elif aid_t > 0.0:
		state_txt = "清醒自救：%.1f/%.1fs" % [aid_t, aid_cap]
		state_col = Color(0.55, 0.85, 1.0)
	elif not selfaid_on:
		state_txt = "站立（自救关闭）"
	# v2.7.0：状态提示（最后抵抗 / 通信中断 / 战友协助 / 低落 / 骨折 / 休克 / 挤压伤 / 感染 / 脓毒症）
	var hints: Array = []
	if not ms.is_empty():
		if _num(ms, "last_stand") > 0.0:
			hints.append("最后抵抗 %ds" % int(ceil(_num(ms, "last_stand"))))
		if _num(ms, "comms") > 0.0:
			hints.append("通信中断 %ds" % int(ceil(_num(ms, "comms"))))
		if bool(ms.get("buddy", false)) and not koh_ov and trauma_on:
			hints.append("战友协助")
		if _num(ms, "grief") > 0.0:
			hints.append("低落 %ds" % int(ceil(_num(ms, "grief"))))
	if not koh_ov and trauma_on:
		if bool(p.get("shock_lock", false)):
			hints.append("休克")
		if fracture_t > 0.0:
			hints.append("骨折")
		if crush_t > 0.0:
			hints.append("挤压伤")
		if infected:
			hints.append("感染")
		if sepsis:
			hints.append("脓毒症")
	if not hints.is_empty():
		state_txt += " ｜ " + " ｜ ".join(hints)

	var state_word := "倒地" if downed else "站立"
	if downed and stabilized:
		state_word = "倒地已自稳"
	var rows: Array = []
	if koh_ov:
		# v2.10.1：koh1 接管物理层时不再追加“伤势：由断肢接管”固定行（具体伤情由下方 koh1 动态行给出）；
		# 保留 KOH1 动态行（断肢伤势/行动/后送/分诊）与兼容提示；koh_rows 为空时兜底“KOH1：无伤情记录”，不让面板空白。
		for kr in koh_rows:
			if kr is Dictionary:
				var kt := str((kr as Dictionary).get("text", ""))
				if kt != "":
					rows.append({"text": kt, "color": _koh_row_color(kt)})
		if rows.is_empty():
			rows.append({"text": "KOH1：无伤情记录", "color": Color(0.9, 0.78, 0.72)})
	else:
		rows.append({"text": "伤势：" + wound_txt, "color": Color(1.0, 0.62, 0.28) if not wound_bits.is_empty() else NORMAL})
		if trauma_row != "":
			rows.append({"text": trauma_row, "color": Color(1.0, 0.72, 0.42)})
	rows.append({"text": "压力：" + stress_txt, "color": stress_col})
	rows.append({"text": "老兵：" + vet_txt, "color": vet_col})
	if not koh_ov:
		# v2.10.1：koh1 接管时不再追加“状态：由断肢接管（倒地/治疗中）”固定行；ABSENT 时保持原 v2.10.0 状态行
		rows.append({"text": "状态：" + state_txt, "color": state_col})
	if show_morale:
		var sq_broken := bool(ms.get("squad_broken", false))
		var tm_broken := bool(ms.get("team_broken", false))
		var sq_lab := _morale_label(sq_morale, sq_broken)
		var tm_lab := _morale_label(tm_morale, tm_broken)
		var sq_col := NORMAL
		if sq_broken or sq_morale < 25.0:
			sq_col = Color(1.0, 0.38, 0.35)
		elif sq_morale < 50.0:
			sq_col = Color(1.0, 0.62, 0.28)
		elif sq_morale < 75.0:
			sq_col = Color(1.0, 0.86, 0.35)
		rows.append({"text": "小队士气：%d（%s）" % [int(round(sq_morale)), sq_lab], "color": sq_col})
		rows.append({"text": "全队士气：%d（%s）" % [int(round(tm_morale)), tm_lab], "color": NORMAL})
	return {
		"title": "步兵状态",
		"over": "生命 %d ｜ %s" % [int(round(hp)), state_word],
		"rows": rows,
	}


func _koh_row_color(t: String) -> Color:
	if t.begins_with("断肢：") or t.begins_with("　"):
		return Color(1.0, 0.72, 0.62)
	if t.begins_with("行动："):
		for w in ["倒地", "失能", "阵亡", "无法移动", "需担架", "断臂", "断腿"]:
			if t.find(w) >= 0:
				return Color(1.0, 0.62, 0.28)
		return Color(0.82, 0.9, 0.82)
	if t.begins_with("后送："):
		return Color(0.78, 0.9, 1.0)
	if t.begins_with("分诊："):
		return Color(0.96, 0.86, 0.55)
	return Color(0.9, 0.78, 0.72)


func _morale_label(v: float, broken: bool) -> String:
	if broken or v < 25.0:
		return "崩溃"
	if v < 50.0:
		return "低落"
	if v < 75.0:
		return "动摇"
	return "稳定"
