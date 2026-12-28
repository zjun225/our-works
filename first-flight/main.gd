extends Control
## 苔原十五日 —— MVP（借用灰林的界面风格）
## 15 天 · 行动力 · 关键词对话 · 回合制遭遇 · 信任度

# ───────── 状态 ─────────
var day: int = 1
var day_max: int = 15
var ap: int = 4
var ap_max: int = 4
var hp: int = 100
var hp_max: int = 100
var trust: int = 10
var phase: String = "day"
var mode: String = "intro"

var devices := {"heat": 1, "antenna": 0, "generator": 1}
var device_max: int = 3

var talk_used_today := {}
var talked_today := false
var signal_heard := false
var knows_north := false

# ───────── 数据 ─────────
var kw := {}
var story := {}

# ───────── 对话队列 ─────────
var queue: Array = []
var after_queue: String = "idle"
var waiting_for_click := false

# ───────── 战斗 ─────────
var enemy := {"name": "", "hp": 0, "hp_max": 0, "dmg": 0}

# ───────── 配色（灰林风格：黑 / 奶油纸 / 暖金） ─────────
const C_INK := Color("1b1917")
const C_PAPER := Color("efe6d2")
const C_PAPER_DIM := Color("e2d7bf")
const C_ACCENT := Color("c8a86a")
const C_TEXT_DARK := Color("211f1c")
const C_TEXT_LIGHT := Color("f3ecdd")

# ───────── 节点 ─────────
var lbl_day: Label
var lbl_ap: Label
var lbl_hp: Label
var lbl_trust: Label
var lbl_phase: Label
var lbl_speaker: Label
var txt_dialog: RichTextLabel
var box_actions: HBoxContainer
var log_layer: Control
var btn_log: Button
var log_dates: Array = []
var read_log := false
var amb: AudioStreamPlayer
var box_talk: VBoxContainer
var input_kw: LineEdit
var lbl_hint: Label
var box_battle: VBoxContainer
var lbl_enemy: Label
var box_end: VBoxContainer
var end_layer: Control
var title_layer: Control
var bottom_box: VBoxContainer
var lbl_end_title: Label
var lbl_end_body: Label
var char_rect: TextureRect
var bg_rect: TextureRect


func _ready() -> void:
	_setup_theme()
	_load_data()
	_start_ambience()
	_build_ui()
	_show_title()

	var argv := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for a in argv:
		if str(a).begins_with("--demo="):
			_demo.call_deferred(str(a).substr(7))
			break

	if "--selftest" in OS.get_cmdline_args() or "--selftest" in OS.get_cmdline_user_args():
		_selftest.call_deferred()


# ═════════ 主题 ═════════
func _setup_theme() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "sans-serif"])
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 18
	self.theme = th


func _paper_box(fill: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


func _glass_box(fill: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 12
	return sb


func _style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _paper_box(Color(0.94, 0.90, 0.82, 0.86), Color(0.10, 0.09, 0.08, 0.75), 2, 16))
	b.add_theme_stylebox_override("hover", _paper_box(Color(0.85, 0.72, 0.45, 0.94), Color(0.10, 0.09, 0.08, 0.85), 2, 16))
	b.add_theme_stylebox_override("pressed", _paper_box(Color(0.10, 0.09, 0.08, 0.92), Color(0.10, 0.09, 0.08, 0.9), 2, 16))
	b.add_theme_color_override("font_color", C_TEXT_DARK)
	b.add_theme_color_override("font_hover_color", C_TEXT_DARK)
	b.add_theme_color_override("font_pressed_color", C_TEXT_LIGHT)
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(0, 42)


# ═════════ 数据 ═════════
func _load_data() -> void:
	kw = _read_json("res://data/keywords.json")
	story = _read_json("res://data/story.json")


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("缺少数据文件: " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON 解析失败: " + path)
		return {}
	return parsed


# ═════════ 界面 ═════════
func _build_ui() -> void:
	# 底色（无美术时的兜底渐变：极夜到雪原）
	var grad := Gradient.new()
	grad.set_color(0, Color("0b1220"))
	grad.set_color(1, Color("22303f"))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0, 0)
	gtex.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = gtex
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)

	# 背景 CG（放了 art/bg.webp 就自动用）
	bg_rect = TextureRect.new()
	bg_rect.texture = _load_first(["res://art/bg.webp", "res://art/bg.png", "res://art/bg.jpg"])
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.modulate = Color(0.78, 0.85, 1.0)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bg_rect.texture != null:
		add_child(bg_rect)

	var veil := ColorRect.new()
	veil.color = Color(0.04, 0.06, 0.10, 0.12)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	# 人物立绘（放了 art/char.webp 就自动用）
	char_rect = TextureRect.new()
	char_rect.texture = _load_first(["res://art/char.webp", "res://art/char.png", "res://art/char.jpg"])
	char_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	char_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	char_rect.modulate = Color(0.82, 0.87, 1.0, 0.92)
	char_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	char_rect.anchor_left = 0.54
	char_rect.anchor_top = -0.10
	char_rect.anchor_right = 0.96
	char_rect.anchor_bottom = 1.02
	if char_rect.texture != null:
		add_child(char_rect)

	# 主布局
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	margin.add_child(col)

	# 顶部黑条
	var top_bar := PanelContainer.new()
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.03, 0.03, 0.04, 0.78)
	tb.content_margin_left = 34
	tb.content_margin_right = 34
	tb.content_margin_top = 14
	tb.content_margin_bottom = 14
	top_bar.add_theme_stylebox_override("panel", tb)
	col.add_child(top_bar)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 30)
	top_bar.add_child(top)

	lbl_day = Label.new()
	lbl_day.add_theme_font_size_override("font_size", 30)
	lbl_day.add_theme_color_override("font_color", C_TEXT_LIGHT)
	top.add_child(lbl_day)

	lbl_ap = Label.new()
	lbl_ap.add_theme_font_size_override("font_size", 20)
	lbl_ap.add_theme_color_override("font_color", C_ACCENT)
	top.add_child(lbl_ap)

	lbl_hp = Label.new()
	lbl_hp.add_theme_font_size_override("font_size", 18)
	lbl_hp.add_theme_color_override("font_color", Color(0.88, 0.76, 0.70))
	top.add_child(lbl_hp)

	lbl_trust = Label.new()
	lbl_trust.add_theme_font_size_override("font_size", 18)
	lbl_trust.add_theme_color_override("font_color", Color(0.78, 0.84, 0.92))
	top.add_child(lbl_trust)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	lbl_phase = Label.new()
	lbl_phase.add_theme_font_size_override("font_size", 22)
	lbl_phase.add_theme_color_override("font_color", C_TEXT_LIGHT)
	top.add_child(lbl_phase)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid)

	# 底部区
	var bottom := MarginContainer.new()
	bottom.add_theme_constant_override("margin_left", 34)
	bottom.add_theme_constant_override("margin_right", 34)
	col.add_child(bottom)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 10)
	bottom.add_child(bv)
	bottom_box = bv

	var name_row := HBoxContainer.new()
	bv.add_child(name_row)

	var plate := PanelContainer.new()
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = Color(0.06, 0.06, 0.08, 0.80)
	plate_style.set_corner_radius_all(4)
	plate_style.content_margin_left = 22
	plate_style.content_margin_right = 22
	plate_style.content_margin_top = 6
	plate_style.content_margin_bottom = 6
	plate.add_theme_stylebox_override("panel", plate_style)
	name_row.add_child(plate)

	lbl_speaker = Label.new()
	lbl_speaker.add_theme_font_size_override("font_size", 17)
	lbl_speaker.add_theme_color_override("font_color", C_TEXT_LIGHT)
	plate.add_child(lbl_speaker)

	var dialog_panel := PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.05, 0.08, 0.66), Color(0.85, 0.80, 0.68, 0.55), 2, 8))
	dialog_panel.custom_minimum_size = Vector2(0, 180)
	bv.add_child(dialog_panel)

	txt_dialog = RichTextLabel.new()
	txt_dialog.bbcode_enabled = true
	txt_dialog.scroll_active = false
	txt_dialog.add_theme_font_size_override("normal_font_size", 21)
	txt_dialog.add_theme_color_override("default_color", Color(0.95, 0.94, 0.90))
	dialog_panel.add_child(txt_dialog)

	# 关键词输入
	box_talk = VBoxContainer.new()
	box_talk.visible = false
	box_talk.add_theme_constant_override("separation", 6)
	bv.add_child(box_talk)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box_talk.add_child(row)

	input_kw = LineEdit.new()
	input_kw.placeholder_text = "输入一个词（1–8 字），回车确认"
	input_kw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_kw.max_length = 8
	input_kw.custom_minimum_size = Vector2(0, 44)
	input_kw.add_theme_font_size_override("font_size", 18)
	input_kw.add_theme_stylebox_override("normal", _paper_box(Color(0.94, 0.90, 0.82, 0.90), Color(0.10, 0.09, 0.08, 0.75), 2, 8))
	input_kw.add_theme_color_override("font_color", C_TEXT_DARK)
	input_kw.add_theme_color_override("font_placeholder_color", Color(0.42, 0.38, 0.32))
	input_kw.add_theme_color_override("caret_color", C_INK)
	input_kw.text_submitted.connect(_on_keyword_submitted)
	row.add_child(input_kw)

	var btn_ok := Button.new()
	btn_ok.text = "确认"
	_style_button(btn_ok)
	btn_ok.pressed.connect(func(): _on_keyword_submitted(input_kw.text))
	row.add_child(btn_ok)

	var btn_cancel := Button.new()
	btn_cancel.text = "取消"
	_style_button(btn_cancel)
	btn_cancel.pressed.connect(_cancel_talk)
	row.add_child(btn_cancel)

	lbl_hint = Label.new()
	lbl_hint.add_theme_font_size_override("font_size", 14)
	lbl_hint.add_theme_color_override("font_color", Color(0.80, 0.82, 0.88))
	box_talk.add_child(lbl_hint)

	# 行动按钮
	box_actions = HBoxContainer.new()
	box_actions.add_theme_constant_override("separation", 10)
	bv.add_child(box_actions)
	_add_action("交谈 (1)", _do_talk)
	_add_action("外出 (2)", _do_outside)
	_add_action("修理 (2)", _do_repair)
	_add_action("休息", _do_rest)
	_add_action("保存", _do_save)
	_add_action("读取", _do_load)
	btn_log = _add_action("本子 (B)", _open_log)
	btn_log.visible = false

	# 战斗
	box_battle = VBoxContainer.new()
	box_battle.visible = false
	box_battle.add_theme_constant_override("separation", 10)
	bv.add_child(box_battle)

	lbl_enemy = Label.new()
	lbl_enemy.add_theme_font_size_override("font_size", 20)
	lbl_enemy.add_theme_color_override("font_color", C_ACCENT)
	box_battle.add_child(lbl_enemy)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	box_battle.add_child(brow)

	for spec in [["驱赶", "drive"], ["绕行", "avoid"], ["搏斗", "fight"]]:
		var b := Button.new()
		b.text = spec[0]
		_style_button(b)
		var cmd: String = spec[1]
		b.pressed.connect(func(): _battle_cmd(cmd))
		brow.add_child(b)

	# 标题屏
	title_layer = Control.new()
	title_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_layer)

	var tdim := ColorRect.new()
	tdim.color = Color(0.02, 0.02, 0.03, 0.74)
	tdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(tdim)

	var tcenter := CenterContainer.new()
	tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(tcenter)

	var tcard := PanelContainer.new()
	tcard.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.05, 0.08, 0.93), Color(0.80, 0.74, 0.60, 0.50), 2, 12))
	tcard.custom_minimum_size = Vector2(660, 0)
	tcenter.add_child(tcard)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 20)
	tcard.add_child(tv)

	var ttitle := Label.new()
	ttitle.text = "第一班飞机"
	ttitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttitle.add_theme_font_size_override("font_size", 46)
	ttitle.add_theme_color_override("font_color", C_TEXT_LIGHT)
	tv.add_child(ttitle)

	var tsub := Label.new()
	tsub.text = "冬天里没有飞机。第一班，十五天后落地。"
	tsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tsub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tsub.add_theme_font_size_override("font_size", 17)
	tsub.add_theme_color_override("font_color", C_PAPER_DIM)
	tv.add_child(tsub)

	var tbtn := Button.new()
	tbtn.text = "开始"
	_style_button(tbtn)
	tbtn.custom_minimum_size = Vector2(0, 46)
	tbtn.pressed.connect(_begin_game)
	tv.add_child(tbtn)

	# 结局：全屏覆盖层（不挤在底部栏里）
	end_layer = Control.new()
	end_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_layer.visible = false
	add_child(end_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_layer.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _glass_box(Color(0.05, 0.06, 0.09, 0.94), Color(0.80, 0.74, 0.60, 0.55), 2, 10))
	card.custom_minimum_size = Vector2(700, 0)
	center.add_child(card)

	box_end = VBoxContainer.new()
	box_end.add_theme_constant_override("separation", 18)
	card.add_child(box_end)

	lbl_end_title = Label.new()
	lbl_end_title.add_theme_font_size_override("font_size", 40)
	lbl_end_title.add_theme_color_override("font_color", C_TEXT_LIGHT)
	lbl_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box_end.add_child(lbl_end_title)

	lbl_end_body = Label.new()
	lbl_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_end_body.add_theme_color_override("font_color", C_PAPER_DIM)
	box_end.add_child(lbl_end_body)

	var btn_restart := Button.new()
	btn_restart.text = "重新开始"
	_style_button(btn_restart)
	btn_restart.custom_minimum_size = Vector2(0, 46)
	btn_restart.pressed.connect(_restart)
	box_end.add_child(btn_restart)

	# 本子：知道北边站的事之后可翻
	log_layer = Control.new()
	log_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	log_layer.visible = false
	add_child(log_layer)

	var ldim := ColorRect.new()
	ldim.color = Color(0.02, 0.02, 0.03, 0.93)
	ldim.set_anchors_preset(Control.PRESET_FULL_RECT)
	log_layer.add_child(ldim)

	var lmargin := MarginContainer.new()
	lmargin.set_anchors_preset(Control.PRESET_FULL_RECT)
	lmargin.add_theme_constant_override("margin_left", 120)
	lmargin.add_theme_constant_override("margin_right", 120)
	lmargin.add_theme_constant_override("margin_top", 70)
	lmargin.add_theme_constant_override("margin_bottom", 70)
	log_layer.add_child(lmargin)

	# 本子自己一层纸：不透明面板，别让底下的对话框透出来
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", _glass_box(Color(0.045, 0.05, 0.075, 0.985), Color(0.55, 0.50, 0.40, 0.35), 1, 8))
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lmargin.add_child(paper)

	var paper_pad := MarginContainer.new()
	paper_pad.add_theme_constant_override("margin_left", 34)
	paper_pad.add_theme_constant_override("margin_right", 34)
	paper_pad.add_theme_constant_override("margin_top", 26)
	paper_pad.add_theme_constant_override("margin_bottom", 22)
	paper.add_child(paper_pad)

	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 14)
	paper_pad.add_child(lcol)

	var ltitle := Label.new()
	ltitle.text = "值班室抽屉里的本子"
	ltitle.add_theme_font_size_override("font_size", 24)
	ltitle.add_theme_color_override("font_color", C_ACCENT)
	lcol.add_child(ltitle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lcol.add_child(scroll)

	var lbody := VBoxContainer.new()
	lbody.add_theme_constant_override("separation", 12)
	lbody.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lbody)

	for seg in story.get("log_193", []):
		var h := Label.new()
		h.text = "— " + str(seg.get("t", ""))
		h.add_theme_font_size_override("font_size", 17)
		h.add_theme_color_override("font_color", C_TEXT_LIGHT)
		lbody.add_child(h)
		log_dates.append(h)
		var b := Label.new()
		b.text = str(seg.get("b", ""))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", C_PAPER_DIM)
		lbody.add_child(b)

	# 最后一页：写完 193 天之后是空白，要多滚一屏才见底
	var blank_page := Control.new()
	blank_page.custom_minimum_size = Vector2(0, 380)
	lbody.add_child(blank_page)

	var blank_hint := Label.new()
	blank_hint.text = "——"
	blank_hint.add_theme_color_override("font_color", C_PAPER_DIM)
	blank_hint.modulate.a = 0.18
	blank_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbody.add_child(blank_hint)

	var tail_pad := Control.new()
	tail_pad.custom_minimum_size = Vector2(0, 40)
	lbody.add_child(tail_pad)

	var lclose := Button.new()
	lclose.text = "合上"
	_style_button(lclose)
	lclose.custom_minimum_size = Vector2(0, 44)
	lclose.pressed.connect(_close_log)
	lcol.add_child(lclose)

	_refresh_hud()


var scenes := {
	"night": ["res://art/bg.jpg", "res://art/bg.png", "res://art/bg.webp"],
	"inside": ["res://art/inside.png", "res://art/inside.jpg"],
	"day": ["res://art/day.jpg", "res://art/day.png"],
	"plane": ["res://art/plane.jpg", "res://art/plane.png"]
}
var scene_id := "night"


func _set_bg(id: String) -> void:
	if not scenes.has(id):
		return
	if id == scene_id and bg_rect != null and bg_rect.texture != null:
		return
	var tex := _load_first(scenes[id])
	if tex == null:
		return
	scene_id = id
	if bg_rect == null:
		return
	if bg_rect.get_parent() == null:
		add_child(bg_rect)
		move_child(bg_rect, 1)
	bg_rect.texture = tex
	# 极夜还没结束：白天也是暮光，不是日照
	if id == "day":
		bg_rect.modulate = Color(0.46, 0.53, 0.68)
	elif phase == "night":
		bg_rect.modulate = Color(0.62, 0.70, 0.92)
	else:
		bg_rect.modulate = Color(0.62, 0.68, 0.86)


func _load_first(paths: Array) -> Texture2D:
	for p in paths:
		var t2 := _load_tex(str(p))
		if t2 != null:
			return t2
	return null


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res
	return null


func _add_action(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	_style_button(b)
	b.pressed.connect(cb)
	box_actions.add_child(b)
	return b


func _open_log() -> void:
	if not knows_north:
		return
	read_log = true
	log_layer.visible = true


func _close_log() -> void:
	log_layer.visible = false


func _process(_dt: float) -> void:
	if log_layer == null or not log_layer.visible:
		return
	var top := log_layer.get_global_position().y
	for h in log_dates:
		var y: float = h.get_global_position().y - top
		# 70px 以下完全不透明，往上 100px 内逐渐淡到 0
		# 进入顶部 160px 就开始淡，280px 处全消失
		var a: float = clampf((y - 160.0) / 120.0, 0.0, 1.0)
		h.modulate.a = a


# ═════════ HUD ═════════
func _refresh_hud() -> void:
	lbl_day.text = "DAY %d / %d" % [day, day_max]
	lbl_ap.text = "行动力 %d / %d" % [ap, ap_max]
	lbl_hp.text = "体力 %d" % hp
	lbl_trust.text = "信任 %d" % trust
	lbl_phase.text = "值班" if phase == "day" else "换班"
	if btn_log != null:
		btn_log.visible = knows_north


# ═════════ 对话 ═════════
func _show_queue(lines: Array, then_mode: String) -> void:
	queue = lines.duplicate()
	after_queue = then_mode
	_next_line()


func _next_line() -> void:
	if queue.is_empty():
		waiting_for_click = false
		_enter_mode(after_queue)
		return

	var line: Dictionary = queue.pop_front()
	lbl_speaker.text = str(line.get("speaker", ""))
	txt_dialog.text = str(line.get("text", ""))
	waiting_for_click = true


func _exit_tree() -> void:
	if amb != null:
		amb.stop()
		amb.stream = null
		amb.free()
		amb = null


func _duck_ambience(db: float) -> void:
	if amb == null:
		return
	amb.volume_db = db


func _start_ambience() -> void:
	if not ResourceLoader.exists("res://audio/ambience.wav"):
		return
	# 不放进资源缓存：退出时就不会留一个"still in use"
	var stream = ResourceLoader.load("res://audio/ambience.wav", "", ResourceLoader.CACHE_MODE_IGNORE)
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	amb = AudioStreamPlayer.new()
	amb.stream = stream
	amb.volume_db = -13.0
	add_child(amb)
	amb.play()


func _show_title() -> void:
	title_layer.visible = true
	if bottom_box != null:
		bottom_box.visible = false
	mode = "title"
	lbl_speaker.text = ""
	txt_dialog.text = ""
	_refresh_hud()


func _begin_game() -> void:
	title_layer.visible = false
	if bottom_box != null:
		bottom_box.visible = true
	_show_queue(story.get("intro", []), "idle")


func _enter_mode(m: String) -> void:
	if m == "night_end":
		_next_day()
		return
	mode = m
	box_talk.visible = (m == "talk")
	box_battle.visible = (m == "battle")
	box_actions.visible = (m == "idle")
	if m == "talk":
		lbl_hint.text = kw.get("hint_by_phase", {}).get(phase, "")
		input_kw.text = ""
		input_kw.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if waiting_for_click:
			_next_line()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		if waiting_for_click:
			_next_line()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_B:
		if knows_north:
			if log_layer != null and log_layer.visible:
				_close_log()
			else:
				_open_log()
			get_viewport().set_input_as_handled()


func _show_compact(lines: Array, then_mode: String) -> void:
	var parts: Array = []
	var who := "旁白"
	for l in lines:
		var sp := str(l.get("speaker", "旁白"))
		if sp != "旁白":
			who = sp
			parts.append("%s：%s" % [sp, str(l.get("text", ""))])
		else:
			parts.append(str(l.get("text", "")))
	queue = []
	after_queue = then_mode
	lbl_speaker.text = who
	txt_dialog.text = "\n".join(parts)
	waiting_for_click = true


# ═════════ 行动 ═════════
func _spend(n: int) -> bool:
	if ap < n:
		if ap == 0:
			_say("卡娅", "行动力用完了。点「休息」，我们换班。")
		else:
			_say("卡娅", "今天没这个时间了。")
		return false
	ap -= n
	_refresh_hud()
	return true


func _do_talk() -> void:
	if talked_today:
		_say("卡娅", "今天该说的都说了。明天再说吧。")
		return
	if not _spend(1):
		return
	talked_today = true
	_set_bg("inside")
	box_actions.visible = false
	_show_queue([{"speaker": "旁白", "text": "她停下手里的活，偏过头。"}], "talk")


func _do_outside() -> void:
	if not _spend(2):
		return
	box_actions.visible = false
	_set_bg("day")
	var roll := randf()
	if roll < 0.45:
		_show_queue(story.get("outside_calm", []), "idle")
	elif roll < 0.75:
		_show_compact(story.get("repair_fail", []), "idle")
	else:
		_start_battle()


func _do_repair() -> void:
	if not _spend(2):
		return
	box_actions.visible = false
	_set_bg("inside")
	var key := ""
	for k in devices.keys():
		if devices[k] < device_max:
			key = k
			break
	if key == "":
		_show_queue([{"speaker": "旁白", "text": "所有设备都在正常范围。"}], "idle")
		return
	if randf() < 0.70:
		devices[key] += 1
		_show_compact(story.get("repair_ok", []) + [
			{"speaker": "旁白", "text": "设备状态：%s %d/%d" % [_device_name(key), devices[key], device_max]}
		], "idle")
	else:
		_show_queue(story.get("repair_fail", []), "idle")


func _device_name(k: String) -> String:
	return {"heat": "供暖", "antenna": "天线", "generator": "发电机"}.get(k, k)


func _do_rest() -> void:
	box_actions.visible = false
	_end_day()


func _end_day() -> void:
	phase = "night"
	_set_bg("night")
	_refresh_hud()
	talk_used_today.clear()
	talked_today = false
	var lines: Array = []
	lines.append_array(story.get("night", []))
	if trust >= 90:
		lines.append_array(story.get("night_talk_90", []))
	elif trust >= 60:
		lines.append_array(story.get("night_talk_60", []))
	elif trust >= 30:
		lines.append_array(story.get("night_talk_30", []))
	# 玩家读完夜谈后才进入下一天（night_end 由 _enter_mode 处理）
	if knows_north:
		lines.append({"speaker": "旁白", "text": "（睡不着的话，按 B 可以翻那本本子。）"})
	_show_compact(lines, "night_end")


func _next_day() -> void:
	if day >= day_max:
		_finish()
		return
	day += 1
	ap = ap_max
	hp = min(hp + 25, hp_max)
	if devices["heat"] == 0:
		hp = max(hp - 20, 1)
	phase = "day"
	_set_bg("day")
	_refresh_hud()
	# 第 8 天：天线够好时，收到不该存在的信号
	if day >= 8 and int(devices.get("antenna", 0)) >= 2 and not signal_heard:
		signal_heard = true
		_show_compact(story.get("signal_event", []), "idle")
		return
	# 早上给一句开场，别让夜里那句一直挂着
	_show_compact(story.get("morning", []), "idle")


# ═════════ 关键词 ═════════
func _on_keyword_submitted(raw: String) -> void:
	var word := raw.strip_edges()
	if word == "":
		return
	box_talk.visible = false
	var result := _judge(word)
	var delta: int = result["delta"]
	trust = clampi(trust + delta, 0, 100)
	_refresh_hud()
	var sign_txt := ("+%d" % delta) if delta > 0 else str(delta)
	_show_compact([
		{"speaker": "你", "text": "「%s」" % word},
		{"speaker": "卡娅", "text": result["reply"]},
		{"speaker": "旁白", "text": "信任 %s ……… 现在 %d" % [sign_txt, trust]}
	], "idle")


func _judge(word: String) -> Dictionary:
	var cats: Array = kw.get("cats", [])
	for cat in cats:
		var words: Array = cat.get("words", [])
		for w in words:
			if word.contains(str(w)):
				var times: int = int(talk_used_today.get(cat["id"], 0))
				var delta: int = int(cat.get("delta", 0))
				if phase == "night" and cat.has("night_delta"):
					delta = int(cat["night_delta"])
				# 信号之后：问她过去就撬开，问她冷暖就绕开
				if signal_heard and not knows_north:
					if cat["id"] == "past" or cat["id"] == "close":
						knows_north = true
						talk_used_today[cat["id"]] = times + 1
						return {"delta": delta, "reply": _join_lines(story.get("signal_probe", []))}
					elif cat["id"] == "care" or cat["id"] == "work":
						talk_used_today[cat["id"]] = times + 1
						return {"delta": delta, "reply": _join_lines(story.get("signal_dodge", []))}
				if cat.has("need") and trust < int(cat["need"]):
					delta = int(cat.get("locked_delta", delta))
					talk_used_today[cat["id"]] = times + 1
					return {"delta": delta, "reply": _pick(cat.get("reply_locked", []))}
				if times >= 2:
					delta = 0
				elif times == 1:
					delta = int(round(delta * 0.5))
				talk_used_today[cat["id"]] = times + 1
				return {"delta": delta, "reply": _pick(cat.get("reply_ok", []))}
	return {"delta": -1, "reply": _pick(kw.get("unknown", []))}


func _join_lines(arr: Array) -> String:
	var out := []
	for l in arr:
		out.append(str(l.get("text", "")))
	return "\n".join(out)


func _pick(arr: Array) -> String:
	if arr.is_empty():
		return "……"
	return str(arr[randi() % arr.size()])


func _cancel_talk() -> void:
	box_talk.visible = false
	ap += 1
	_refresh_hud()
	mode = "idle"
	box_actions.visible = true


# ═════════ 战斗 ═════════
func _start_battle() -> void:
	_set_bg("day")
	mode = "battle"
	enemy = {"name": "冰原狼", "hp": 60, "hp_max": 60, "dmg": 18}
	lbl_enemy.text = "%s   体力 %d / %d" % [enemy["name"], enemy["hp"], enemy["hp_max"]]
	box_battle.visible = true
	box_actions.visible = false
	lbl_speaker.text = "旁白"
	txt_dialog.text = "它停在十步外，低着头，喉咙里有声音。"


func _battle_cmd(cmd: String) -> void:
	match cmd:
		"drive":
			var chance := 0.45
			if int(enemy["hp"]) <= 30:
				chance = 0.8
			if randf() < chance:
				_end_battle(true)
			else:
				_hurt(int(enemy["dmg"]))
		"avoid":
			_end_battle(true, "你退了两步，它没有追。")
		"fight":
			enemy["hp"] = max(int(enemy["hp"]) - randi_range(18, 26), 0)
			if int(enemy["hp"]) <= 0:
				_end_battle(true)
			else:
				_hurt(int(enemy["dmg"]))
	lbl_enemy.text = "%s   体力 %d / %d" % [enemy["name"], enemy["hp"], enemy["hp_max"]]
	_refresh_hud()


func _hurt(dmg: int) -> void:
	hp = max(hp - dmg, 0)
	_refresh_hud()
	if hp <= 0:
		_game_over()


func _end_battle(win: bool, custom: String = "") -> void:
	box_battle.visible = false
	mode = "idle"
	if custom != "":
		_show_queue([{"speaker": "旁白", "text": custom}], "idle")
	elif win:
		_show_queue(story.get("battle_wolf_win", []), "idle")


func _game_over() -> void:
	mode = "gameover"
	box_battle.visible = false
	box_actions.visible = false
	box_end.visible = true
	end_layer.visible = true
	lbl_end_title.text = "GAME OVER"
	lbl_end_title.add_theme_color_override("font_color", Color(0.86, 0.40, 0.36))
	lbl_end_body.text = "体力见底。你在雪里跪下去，之后的事没有记录。\n\n第 %d 天，信任 %d。" % [day, trust]


# ═════════ 结局 ═════════
func _finish() -> void:
	mode = "ending"
	box_actions.visible = false
	end_layer.visible = true
	var fixed: int = 0
	for k in devices.keys():
		if devices[k] >= device_max:
			fixed += 1
	if trust >= 65 and fixed == 3:
		lbl_end_title.text = "再排一次班"
		var body := "15 天，设备全部恢复，天线连上了。\n信任 %d。\n\n%s" % [trust, _join(story.get("ending_stay", []))]
		if knows_north:
			if read_log:
				body += "\n\n你翻过那本子。她没有问你翻到哪一页。"
			body += "\n\n" + _join(story.get("ending_stay_deep", []))
		lbl_end_body.text = body
		_duck_ambience(-24.0)
	else:
		lbl_end_title.text = "这次不算等" if knows_north else "各自离开"
		var body2 := "15 天到了。\n信任 %d，设备修好 %d/3。\n\n%s" % [trust, fixed, _join(story.get("ending_leave", []))]
		if knows_north:
			body2 += "\n\n" + _join(story.get("ending_leave_deep", []))
		lbl_end_body.text = body2
		_duck_ambience(-22.0)


func _join(lines: Array) -> String:
	var out := []
	for l in lines:
		var who := str(l.get("speaker", ""))
		var t := str(l.get("text", ""))
		out.append("%s：%s" % [who, t] if who != "旁白" else t)
	return "\n".join(out)


# ═════════ 存读档 ═════════
func _do_save() -> void:
	var data := {
		"day": day, "ap": ap, "hp": hp, "trust": trust,
		"phase": phase, "devices": devices, "mode": "idle",
		"knows_north": knows_north, "read_log": read_log, "signal_heard": signal_heard
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	_say("系统", "已保存（第 %d 天）" % day)


func _do_load() -> void:
	if not FileAccess.file_exists("user://save.json"):
		_say("系统", "没有存档。")
		return
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		_say("系统", "存档损坏。")
		return
	day = int(d.get("day", 1))
	ap = int(d.get("ap", ap_max))
	hp = int(d.get("hp", hp_max))
	trust = int(d.get("trust", 10))
	phase = str(d.get("phase", "day"))
	devices = d.get("devices", devices)
	knows_north = bool(d.get("knows_north", false))
	read_log = bool(d.get("read_log", false))
	signal_heard = bool(d.get("signal_heard", false))
	box_end.visible = false
	mode = "idle"
	box_actions.visible = true
	_refresh_hud()
	_say("系统", "已读取（第 %d 天）" % day)


func _say(who: String, text: String) -> void:
	lbl_speaker.text = who
	txt_dialog.text = text


func _restart() -> void:
	day = 1
	ap = ap_max
	hp = hp_max
	trust = 10
	devices = {"heat": 1, "antenna": 0, "generator": 1}
	phase = "day"
	talk_used_today.clear()
	talked_today = false
	waiting_for_click = false
	queue = []
	mode = "intro"
	box_end.visible = false
	if end_layer != null:
		end_layer.visible = false
	box_talk.visible = false
	box_battle.visible = false
	lbl_end_title.remove_theme_color_override("font_color")
	_set_bg("night")
	_refresh_hud()
	_show_title()


func _demo(kind: String) -> void:
	match kind:
		"endingA":
			day = day_max
			trust = 80
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			_finish()
		"endingLeaveDeep":
			day = day_max
			trust = 60
			knows_north = true
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			_finish()
		"endingDeep":
			day = day_max
			trust = 80
			knows_north = true
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			_finish()
		"endingB":
			day = day_max
			trust = 40
			devices = {"heat": 2, "antenna": 1, "generator": 3}
			_finish()
		"endingDeepRead":
			day = day_max
			trust = 80
			knows_north = true
			read_log = true
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			_finish()
		"flow":
			# 端到端：知道真相 → 真打开本子（不手工置 read_log）→ 合上 → 结局
			title_layer.visible = false
			bottom_box.visible = true
			knows_north = true
			trust = 80
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			_open_log()
			print("[flow] 打开后 read_log=%s，面板可见=%s" % [read_log, log_layer.visible])
			_close_log()
			print("[flow] 结局前音量 %.1f dB" % (amb.volume_db if amb != null else 0.0))
			_finish()
			print("[flow] 结局后音量 %.1f dB" % (amb.volume_db if amb != null else 0.0))
		"night":
			day = 9
			ap = 0
			knows_north = true
			trust = 60
			devices = {"heat": 3, "antenna": 2, "generator": 3}
			title_layer.visible = false
			bottom_box.visible = true
			_do_rest()
		"audio":
			var ok := amb != null and amb.stream != null
			print("[audio] 有播放器=%s 正在播=%s 长度=%.1fs" % [
				amb != null,
				amb.playing if amb != null else false,
				amb.stream.get_length() if ok else 0.0])
		"flagtest":
			# 存档/读档是否保住了叙事标志：先置真、存、清空、读，再打印
			knows_north = true
			read_log = true
			signal_heard = true
			_do_save()
			knows_north = false
			read_log = false
			signal_heard = false
			_do_load()
			print("[flagtest] after load -> knows_north=%s read_log=%s signal_heard=%s" % [knows_north, read_log, signal_heard])
		"log":
			day = 9
			knows_north = true
			trust = 60
			devices = {"heat": 3, "antenna": 3, "generator": 3}
			title_layer.visible = false
			bottom_box.visible = true
			_refresh_hud()
			_open_log()
		"dead":
			hp = 1
			_hurt(10)
		_:
			pass


# ═════════ 自测 ═════════
func _selftest() -> void:
	print("[selftest] 开始")
	_do_save()
	print("[selftest] 存档文件存在: ", FileAccess.file_exists("user://save.json"))
	var before_day := day
	day = 99
	ap = 1
	trust = 0
	_do_load()
	print("[selftest] 读档后 day=%d ap=%d trust=%d（期望 day=%d）" % [day, ap, trust, before_day])
	var d0 := day
	_end_day()
	var guard := 0
	while waiting_for_click and guard < 20:
		_next_line()
		guard += 1
	await get_tree().create_timer(0.2).timeout
	print("[selftest] 过夜→次日后 day=%d phase=%s ap=%d（期望 day=%d phase=day ap=%d）" % [day, phase, ap, d0 + 1, ap_max])
	var r1 := _judge("冷")
	var r2 := _judge("天线")
	var r3 := _judge("乱码词")
	print("[selftest] 关键词 冷->%d 天线->%d 未知->%d" % [r1["delta"], r2["delta"], r3["delta"]])
	# 战斗流程自测
	hp = 100
	_start_battle()
	var rounds := 0
	while mode == "battle" and rounds < 20:
		_battle_cmd("fight")
		rounds += 1
	print("[selftest] 战斗 rounds=%d hp=%d 结果=%s" % [rounds, hp, mode])

	# 行动力耗尽时不该崩
	ap = 0
	_do_talk()
	print("[selftest] AP=0 时点交谈：mode=%s（应仍可操作/给提示）" % mode)
	ap = ap_max

	print("[selftest] 贴图（可选） 背景=%s 立绘=%s（没放 art/*.webp 就是 false，正常）" % [bg_rect.texture != null, char_rect.texture != null])
	# 结局与 Game Over
	day = day_max
	trust = 80
	devices = {"heat": 3, "antenna": 3, "generator": 3}
	_finish()
	print("[selftest] 结局A：%s" % lbl_end_title.text)
	trust = 40
	devices = {"heat": 2, "antenna": 1, "generator": 3}
	_finish()
	print("[selftest] 结局B：%s" % lbl_end_title.text)
	hp = 1
	_hurt(10)
	print("[selftest] 死亡：%s mode=%s" % [lbl_end_title.text, mode])
	_restart()
	print("[selftest] 重开后 day=%d trust=%d hp=%d mode=%s" % [day, trust, hp, mode])
	# 信任曲线：理想路线 vs 只聊天气
	trust = 10
	for i in range(10):
		talk_used_today.clear()
		trust += int(_judge("冷")["delta"])
	if trust >= 40:
		for i in range(5):
			talk_used_today.clear()
			trust += int(_judge("以前")["delta"])
	print("[selftest] 理想路线（10 天关心 + 5 天过去）= %d，需 >= 65" % trust)
	trust = 10
	for i in range(15):
		talk_used_today.clear()
		trust += int(_judge("冷")["delta"])
	print("[selftest] 偷懒路线（15 天只说冷）= %d，应 < 65" % trust)
	# 信号事件与撬开
	day = 7
	signal_heard = false
	knows_north = false
	devices = {"heat": 3, "antenna": 3, "generator": 3}
	_next_day()
	print("[selftest] 第 8 天收到信号: %s（天线 3/3 应为 true）" % signal_heard)
	_next_line()
	var rp := _judge("以前")
	print("[selftest] 追问过去 -> knows_north=%s，回复前 14 字：%s" % [knows_north, str(rp["reply"]).substr(0, 14)])
	# 错过第 8 天的补救：第 9 天才修好天线也应该收到
	day = 7
	signal_heard = false
	knows_north = false
	devices = {"heat": 3, "antenna": 1, "generator": 3}
	_next_day()
	var missed := signal_heard
	day = 8
	devices = {"heat": 3, "antenna": 2, "generator": 3}
	_next_day()
	print("[selftest] 第8天天线不足 -> %s（应 false）；第9天修够 -> %s（应 true）" % [missed, signal_heard])
	_next_line()
	# 绕开：问冷不冷，不该撬开
	knows_north = false
	var rd := _judge("冷")
	print("[selftest] 绕开路线（问冷不冷） knows_north=%s（应 false），回复：%s" % [knows_north, str(rd["reply"]).substr(0, 12)])
	print("[selftest] 结束")
	get_tree().quit()
