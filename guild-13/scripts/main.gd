extends Control
## 主界面：全代码构建 UI，避免手改 .tscn 出错。
## 运行参数：
##   --selftest        只跑逻辑检查就退出
##   --shot=<路径>     等 N 帧后截图存盘（用来看效果）

# 美术包：换皮只改这一个值。素材放在 art/<包名>/ 下，路径结构固定（bg/、portraits/、ui/）
# 现在是 mono（1-bit 像素）。将来上高清插画就新建一个包，代码不动。
# 配色模式：
#   "nord" = 文档原版（多色语义齐上）
#   "mono" = 与 1-bit 画面统一（只留青、红、灰三个语义色）
const UI_MODE := "nord"
const ART_PACK := "mono"
const SHOW_BG := false           # 插画/背景：暂停（用户 2026-11-18 决定，后期再做）
const SHOW_PORTRAIT := false    # 1-bit 立绘还没做好，先关   # 立绘先关掉（占位太丑，等真素材）
# Nord 配色（借自参考文档的排版规范，见 docs/美化规范.md）
const C_BG := Color("#0B0C10")        # 屏幕底
const C_PANEL := Color("#12161A")     # 面板底
const C_PANEL2 := Color("#0F1414")    # 次级面板（直觉框）
const C_BORDER := Color("#3A536B")    # 常规边框
const C_BORDER2 := Color("#2E4045")   # 直觉框边框
var C_TITLE := Color("#8FBCBB")     # 标题
const C_TEXT := Color("#E5E9F0")      # 正文
const C_TEXT2 := Color("#D8DEE9")     # 正文次
const C_DIM := Color("#4C566A")
# 进度条用的冷色（Nord Frost 一族）
const C_HP := Color("#CF5560")      # 生命：红（比危险色亮一档、比鲜红收一点）
const C_MP := Color("#88C0D0")      # 魔素：青
const C_EP := Color("#81A1C1")      # 存在值：钢蓝
const C_POS := Color("#88C0D0")     # 关系正向：青
const C_NEG := Color("#B48EAD")     # 关系负向：紫（冷色里的"坏"）       # 注释/占位
var C_BLUE := Color("#81A1C1")      # 标签蓝
var C_GREEN := Color("#A3BE8C")     # 正常
var C_CYAN := Color("#88C0D0")      # 魔素
var C_YELLOW := Color("#EBCB8B")    # 警示
var C_RED := Color("#BF616A")       # 危险
var C_PURPLE := Color("#B48EAD")    # 次要选项
var C_ORANGE := Color("#D08770")    # 直觉
var GOLD := C_TITLE
var PAPER := C_TEXT
var DIM := C_DIM
var BG := C_BG
var PANEL := C_PANEL

var font_body: FontFile
var font_title: FontFile
var font_pixel: FontFile

var lbl_place: Label
var lbl_status: RichTextLabel
var lbl_status2: RichTextLabel
var lbl_body: RichTextLabel
var body_wrap: Control
var body_scroll: ScrollContainer
var box_choices: VBoxContainer
var box_intuition: PanelContainer
var overlay: Control
var ov_box: PanelContainer
var ov_title: Label
var ov_body: RichTextLabel
var map_ui: Control
var map_left: Control
var map_tex: TextureRect
var map_anchor_items := []   # [{btn, nx, ny, half_x, half_y}]
var map_town_btns: Control
var map_town_items := []     # 镇图地点按钮
var map_right: VBoxContainer
var map_world_layer: Control
var map_town_layer: Control
var btn_map_back: Button
var map_info: RichTextLabel
var lbl_intuition: RichTextLabel
var box_map: VBoxContainer
var tex_bg: TextureRect
var bgm_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var tex_portrait: TextureRect
var lbl_hint: Label
var lbl_speaker: Label

var cur_scene := {}
var chosen_echo := ""
var scene_history := ""
var hist_place := ""
var new_game_armed := false   # 「重新开档」第一次点击只是提醒，第二次才真删
var last_divider_place := ""
var reveal_block := ""
var typing := false
var reveal_token := 0
var pending_choices: Array = []
var pending_intuition: Array = []
var revealing := false
var follow_bottom := false
var reveal_lines: PackedStringArray = []
var reveal_idx := 0
var reveal_next_ms := 0
# 打字速度：0 慢 / 1 中 / 2 快（存 user://settings.json）
var type_speed := 1
# 已看过的结局 id（ch3_end_account / ch3_end_put_out / ch3_end_take_lamp）
var endings_seen: Array = []
const TYPE_DELAYS := [0.075, 0.042, 0.018]
var type_progress := 0.0
var full_text := ""

var shot_path := ""
var shot_frames := 8






func _apply_ui_mode() -> void:
	if UI_MODE == "nord":
		return
	# mono：把多色压到"青 / 红 / 灰"三色，剩下全走正文色
	C_GREEN = C_TEXT
	C_BLUE = C_TEXT
	C_CYAN = C_TEXT2
	C_YELLOW = C_TEXT2
	C_PURPLE = C_TEXT2
	C_ORANGE = C_TITLE
	PAPER = C_TEXT
	GOLD = C_TITLE
	print("[UI] 模式=%s 绿=%s 蓝=%s" % [UI_MODE, C_GREEN, C_BLUE])


func _ready() -> void:
	_log("启动")
	_apply_ui_mode()
	_load_fonts()
	GameState.load_data()
	_load_settings()
	_build_ui()
	_build_overlay()

	# 诊断用：打印 user:// 解析到哪、能不能写
	if OS.get_cmdline_user_args().has("--printuser"):
		print("[user] dir=", OS.get_user_data_dir())
		var da := DirAccess.open("user://")
		print("[user] DirAccess=", da != null)
		if da != null:
			var werr := da.make_dir_recursive_absolute("user://_probe_dir")
			print("[user] make_dir err=", werr)
			var fa := FileAccess.open("user://_probe.txt", FileAccess.WRITE)
			print("[user] FileAccess=", fa != null, " err=", FileAccess.get_open_error() if fa == null else 0)
			if fa != null:
				fa.store_string("ok")
				fa.close()
		get_tree().quit(0)
		return

	shot_path = _arg_value("--shot")
	var panel_arg := _arg_value("--panel")
	var probe := _arg_value("--probe")
	if probe != "":
		_probe_flow(probe)
		return
	if OS.get_cmdline_user_args().has("--selftest"):
		_run_selftest()
		return
	# --autocreate=名字：自动建角，用来测开场流程
	var ac := _arg_value("--autocreate")
	if ac != "":
		_show_creation()
		await get_tree().process_frame
		var parts2: PackedStringArray = ac.split(",")
		cr_name.text = parts2[0]
		cr_race.selected = int(parts2[1]) if parts2.size() > 1 else 0
		cr_job.selected = int(parts2[2]) if parts2.size() > 2 else 0
		_confirm_creation()
		for i in 3:
			await get_tree().process_frame

	# --fightlose：直接跟一个必赢的敌人打，用来验证濒死/失败面板
	if OS.get_cmdline_user_args().has("--fightlose"):
		GameState.load_game()
		GameState.hero["hp"] = 3
		_start_combat({"enemy": {"name": "测试守卫", "race": "构装体", "hp": 99, "atk": 99,
			"def": 20, "dex": 8, "desc": "用来测失败面板的靶子。"},
			"win": "", "lose": "", "can_talk": false}, {})
		await get_tree().process_frame
		var bs := []
		for c in cb_btns.get_children():
			if c is Button:
				bs.append(c)
		var fate := int(_arg_value("--fate"))
		if bs.size() > 0:
			bs[0].emit_signal("pressed")
		for k in fate:
			await get_tree().process_frame
			var bs2 := []
			for c in cb_btns.get_children():
				if c is Button:
					bs2.append(c)
			print("[第 %d 次抉择] %s ｜ 豁免 成功%d 失败%d ｜ 按钮%d" % [k + 1, cb_title.text, ds_ok, ds_fail, bs2.size()])
			if bs2.size() >= 3:
				bs2[0].emit_signal("pressed")
			else:
				break
		for i in 4:
			await get_tree().process_frame
		if shot_path != "":
			var im3 := get_viewport().get_texture().get_image()
			im3.save_png(shot_path)
		print("[截图] ", shot_path)
		print("[面板] ", cb_title.text)
		get_tree().quit(0)
		return

	if OS.get_cmdline_user_args().has("--skilltest"):
		GameState.load_game()
		print("技能表场数：", GameState.skills.size())
		print("我的受训：", GameState.hero.get("skills", []))
		print("巧手→属性：", GameState.skill_attr("巧手"), " 受训？", GameState.is_trained("巧手"))
		for i in 3:
			var r := GameState.roll_check("巧手", 12)
			print("  判定：", str(r["line"]))
		for i in 2:
			var r2 := GameState.roll_check("威吓", 12)
			print("  判定：", str(r2["line"]))
		get_tree().quit(0)
		return

	if OS.get_cmdline_user_args().has("--dump"):
		GameState.load_game()
		var h = GameState.hero
		print("DUMP name=%s race=%s job=%s hp=%d/%d ep=%d/%d talent=%s" % [
			h["name"], h["race"], h["job"], h["hp"], h["hp_max"], h["ep"], h["ep_max"],
			str(h.get("talent", ""))])
		print("DUMP money=%d place=%s flags=%d rel=%d" % [
			GameState.money, GameState.place, GameState.flags.size(), GameState.relations.size()])
		print("DUMP chargen races=%d classes=%d map cities=%d regions=%d" % [
			GameState.chargen.get("races", []).size(), GameState.chargen.get("classes", []).size(),
			GameState.world_map.get("cities", []).size(), GameState.world_map.get("regions", []).size()])
		get_tree().quit(0)
		return

	if _arg_value("--fight") != "" or OS.get_cmdline_user_args().has("--fight"):
		GameState.load_game()
		if not GameState.flags.has("created"):
			GameState.flags["created"] = true
		GameState.flags["registered"] = true   # 测战斗要走已登记的路径
		_enter_place("forest")
		var steps := int(_arg_value("--fight"))
		if _arg_value("--fight") == "":
			steps = 40
		if cb_ui and cb_ui.visible:
			for i in maxi(steps, 0):
				if not cb_ui.visible:
					break
				await get_tree().process_frame
				var btns := []
				for c in cb_btns.get_children():
					if c is Button:
						btns.append(c)
				if btns.is_empty():
					break
				# 结算面板只有"继续"一个按钮：到底了就停
				if btns.size() == 1:
					print("[战斗结束] ", cb_title.text)
					for l in cb_log:
						print("  · ", l)
					break
				btns[0].emit_signal("pressed")
		if shot_path != "":
			for i in 4:
				await get_tree().process_frame
			var im2 := get_viewport().get_texture().get_image()
			im2.save_png(shot_path)
		print("[截图] ", shot_path)
		get_tree().quit(0)
		return

	if OS.get_cmdline_user_args().has("--newgame"):
		GameState.load_game()
		_enter_place(GameState.place)
		print("[newgame] 点击前：存档存在？", FileAccess.file_exists("user://save1.json"),
			" flags 数=", GameState.flags.size())
		_on_new_game()                 # 第一次：只提醒
		await get_tree().process_frame
		print("[newgame] 第一次点击后 armed=", new_game_armed,
			" 存档还在？", FileAccess.file_exists("user://save1.json"))
		_on_new_game()                 # 第二次：真删
		await get_tree().process_frame
		print("[newgame] 第二次点击后 存档存在？", FileAccess.file_exists("user://save1.json"),
			" 创建面板可见=", (create_ui != null and create_ui.visible),
			" flags 数=", GameState.flags.size())
		if shot_path != "":
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(shot_path)
		print("[截图] ", shot_path)
		get_tree().quit(0)
		return

	if panel_arg != "":
		GameState.load_game()
		_enter_place(GameState.place)
		call("_panel_" + panel_arg)
		if OS.get_cmdline_user_args().has("--paneltown") and panel_arg == "map":
			_map_show_town()
		if shot_path != "":
			await get_tree().process_frame
			await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			im.save_png(shot_path)
			print("[截图] ", shot_path)
			get_tree().quit(0)
			return

	GameState.load_game()
	if not GameState.flags.has("created"):
		_show_creation()
	else:
		_enter_place(GameState.place)
	# --late=毫秒：正常游玩路径下等一会儿再截图（用来验证逐行铺开）
	var late_ms := int(_arg_value("--late"))
	if late_ms > 0 and OS.get_cmdline_user_args().has("--latecount"):
		print("[latecount] place=%s created=%s flags=%d" % [
			GameState.place, str(GameState.flags.get("created", false)), GameState.flags.size()])
		await get_tree().create_timer(late_ms / 1000.0).timeout
		var head := lbl_body.text.split("\n")
		for i in mini(3, head.size()):
			print("[head%d] %s" % [i, head[i]])
		print("[lh] _body_line_height=%s 平均高=%s 行数=%d" % [
			str(_body_line_height()),
			str(float(lbl_body.size.y) / maxf(1.0, float(lbl_body.get_line_count()))),
			lbl_body.get_line_count()])
		print("[revealcount] 行数=%d revealing=%s scroll=%d 内容=%d 视口=%d" % [
			lbl_body.get_line_count(), str(revealing),
			body_scroll.scroll_vertical if body_scroll else -1,
			int(lbl_body.size.y), int(body_scroll.size.y) if body_scroll else -1])
		get_tree().quit(0)
		return
	if late_ms > 0 and shot_path != "":
		await get_tree().create_timer(late_ms / 1000.0).timeout
		var imL := get_viewport().get_texture().get_image()
		imL.save_png(shot_path)
		print("[截图] ", shot_path)
		get_tree().quit(0)
		return

	var auto_n := int(_arg_value("--auto"))
	if auto_n > 0:
		await _auto_play(auto_n)


func _arg_value(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix + "="):
			return a.substr(prefix.length() + 1)
		if a.begins_with(prefix) and a.length() > prefix.length() and a[prefix.length()] == "=":
			return a.substr(prefix.length() + 1)
	return ""


func _log(s: String) -> void:
	print("[主界面] ", s)


func _load_fonts() -> void:
	font_body = _try_font("res://fonts/simhei.ttf")
	font_title = _try_font("res://fonts/simhei.ttf")
	font_pixel = _try_font("res://fonts/pixel.ttf")
	if font_pixel == null:
		font_pixel = _try_font("res://fonts/dos.ttf")
	if font_body == null:
		font_body = font_title
	if font_body == null:
		push_warning("没找到中文字体，正文会是方块")


func _try_font(path: String) -> FontFile:
	# 导出成 pck 后，原始 .ttf 不在包里（只有导入后的 .fontdata），
	# 所以先走资源加载；编辑器里两种都行。
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is FontFile:
			return res
	if not FileAccess.file_exists(path):
		return null
	var f := FontFile.new()
	var err := f.load_dynamic_font(path)
	if err != OK:
		push_warning("字体加载失败：" + path)
		return null
	return f


# ---------------------------------------------------------------- UI


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# 音频：缺文件就静默，不报错
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	add_child(bgm_player)
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_top = 16
	root.offset_right = -24
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 顶栏
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	root.add_child(top)

	lbl_place = _mk_label("", 26, C_TITLE, font_title)
	top.add_child(lbl_place)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var stbox := VBoxContainer.new()
	stbox.add_theme_constant_override("separation", 5)
	top.add_child(stbox)

	lbl_status = RichTextLabel.new()
	lbl_status.bbcode_enabled = true
	lbl_status.fit_content = false
	lbl_status.custom_minimum_size = Vector2(760, 22)
	lbl_status.scroll_active = false
	lbl_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_status.add_theme_font_override("normal_font", font_body)
	lbl_status.add_theme_font_size_override("normal_font_size", 15)
	lbl_status.add_theme_color_override("default_color", C_TEXT)
	stbox.add_child(lbl_status)

	lbl_status2 = RichTextLabel.new()
	lbl_status2.bbcode_enabled = true
	lbl_status2.fit_content = false
	lbl_status2.custom_minimum_size = Vector2(760, 18)
	lbl_status2.scroll_active = false
	lbl_status2.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_status2.add_theme_font_override("normal_font", font_body)
	lbl_status2.add_theme_font_size_override("normal_font_size", 13)
	lbl_status2.add_theme_color_override("default_color", C_DIM)
	stbox.add_child(lbl_status2)

	# 中部：左地点列 | 右（画面上横幅 + 正文）
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.custom_minimum_size = Vector2(0, 300)
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	var left := PanelContainer.new()
	var ls := StyleBoxFlat.new()
	ls.bg_color = C_PANEL
	ls.border_width_left = 1
	ls.border_width_top = 1
	ls.border_width_right = 1
	ls.border_width_bottom = 1
	ls.border_color = C_BORDER
	ls.content_margin_left = 12
	ls.content_margin_right = 12
	ls.content_margin_top = 12
	ls.content_margin_bottom = 12
	left.add_theme_stylebox_override("panel", ls)
	left.custom_minimum_size = Vector2(200, 0)
	mid.add_child(left)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left.add_child(lv)
	lv.add_child(_mk_label("面板", 15, GOLD, font_title))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	lv.add_child(grid)
	for pair in [["状态", "_panel_status"], ["背包", "_panel_bag"], ["地图", "_panel_map"],
			["法则", "_panel_law"], ["见闻", "_panel_notes"], ["委托", "_panel_quests"],
		["上帝视角", "_panel_god"], ["领地", "_panel_domain"],
		["速度", "_panel_settings"]]:
		var pb := _mk_button(str(pair[0]), C_PANEL2)
		pb.custom_minimum_size = Vector2(0, 30)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.add_theme_font_size_override("font_size", 13)
		var mname: String = pair[1]
		pb.pressed.connect(func(): _play_sfx("page"); call(mname))
		grid.add_child(pb)

	lv.add_child(_mk_label("去别处", 15, GOLD, font_title))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	box_map = VBoxContainer.new()
	box_map.add_theme_constant_override("separation", 4)
	box_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box_map)

	# 破坏性操作放最底部，小一点、暗一点
	lv.add_child(_mk_label("", 4, DIM, font_body))
	var ng := _mk_button("重新开档…", Color(0.14, 0.09, 0.10))
	ng.custom_minimum_size = Vector2(0, 26)
	ng.add_theme_font_size_override("font_size", 12)
	ng.tooltip_text = "删掉现在这份进度，从头捏人（要点两次）"
	ng.pressed.connect(func(): _on_new_game())
	lv.add_child(ng)

	# 画面区（背景 + 立绘）：只在 SHOW_BG 打开时创建，否则不建，避免留下没挂上树的节点
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 8)
	mid.add_child(center)

	if SHOW_BG:
		var right := PanelContainer.new()
		right.add_theme_stylebox_override("panel", ls)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.custom_minimum_size = Vector2(0, 250)   # 画面横幅（文字占主，画面辅助）
		right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		center.add_child(right)

		var rv := Control.new()
		right.add_child(rv)

		tex_bg = TextureRect.new()
		tex_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rv.add_child(tex_bg)

		var hint := _mk_label("", 15, DIM, font_body)
		hint.set_anchors_preset(Control.PRESET_CENTER)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.anchor_left = 0.0
		hint.anchor_top = 0.5
		hint.anchor_right = 1.0
		hint.anchor_bottom = 0.5
		rv.add_child(hint)
		lbl_hint = hint

		# 立绘：右下角，压在画面上
		tex_portrait = TextureRect.new()
		tex_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		tex_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_portrait.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		tex_portrait.anchor_left = 1.0
		tex_portrait.anchor_top = 1.0
		tex_portrait.anchor_right = 1.0
		tex_portrait.anchor_bottom = 1.0
		tex_portrait.offset_left = -248
		tex_portrait.offset_top = -352
		tex_portrait.offset_right = -8
		tex_portrait.offset_bottom = -16
		rv.add_child(tex_portrait)

	# 正文区
	var textpanel := PanelContainer.new()
	textpanel.add_theme_stylebox_override("panel", ls)
	textpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if SHOW_BG:
		textpanel.custom_minimum_size = Vector2(0, 300)
		textpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		center.add_child(textpanel)
	else:
		center.add_child(textpanel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	textpanel.add_child(tv)

	lbl_speaker = _mk_label("", 18, GOLD, font_title)
	tv.add_child(lbl_speaker)

	# 正文：外层 Control（最小高 0，不撑破面板）／内层 ScrollContainer（滚动）
	# ＋ 把滚动区高度压成行高整数倍（不让最后一行被切成半截）
	body_wrap = Control.new()
	body_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(body_wrap)
	body_wrap.resized.connect(_fit_body_lines)

	body_scroll = ScrollContainer.new()
	body_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_wrap.add_child(body_scroll)

	lbl_body = RichTextLabel.new()
	lbl_body.bbcode_enabled = true
	lbl_body.scroll_active = false
	lbl_body.fit_content = true
	lbl_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_body.add_theme_font_override("normal_font", font_body)
	lbl_body.add_theme_font_size_override("normal_font_size", 16)
	lbl_body.add_theme_constant_override("line_separation", 9)
	lbl_body.add_theme_color_override("default_color", C_TEXT)
	body_scroll.add_child(lbl_body)
	body_scroll.gui_input.connect(_on_body_gui_input)

	# 直觉框（没有 intuition 字段时隐藏）
	box_intuition = PanelContainer.new()
	var isb := StyleBoxFlat.new()
	isb.bg_color = C_PANEL2
	isb.border_width_left = 1
	isb.border_width_top = 1
	isb.border_width_right = 1
	isb.border_width_bottom = 1
	isb.border_color = C_BORDER2
	isb.content_margin_left = 12
	isb.content_margin_right = 12
	isb.content_margin_top = 8
	isb.content_margin_bottom = 8
	box_intuition.add_theme_stylebox_override("panel", isb)
	tv.add_child(box_intuition)
	lbl_intuition = RichTextLabel.new()
	lbl_intuition.bbcode_enabled = true
	lbl_intuition.fit_content = true
	lbl_intuition.scroll_active = false
	lbl_intuition.add_theme_font_override("normal_font", font_body)
	lbl_intuition.add_theme_font_size_override("normal_font_size", 15)
	box_intuition.add_child(lbl_intuition)
	box_intuition.visible = false

	# 选项区
	box_choices = VBoxContainer.new()
	box_choices.add_theme_constant_override("separation", 6)
	root.add_child(box_choices)


func _mk_label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l


# ---------------------------------------------------------------- 场景流程


func _dump_layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var root2: Control = null
	for c in get_children():
		if c is VBoxContainer:
			root2 = c
			break
	if root2 == null:
		print("[L] 找不到 root")
		return
	print("[L] viewport=", get_viewport_rect().size, " root=", root2.size, " root_min=", root2.get_combined_minimum_size())
	for i in root2.get_child_count():
		var ch: Control = root2.get_child(i)
		print("[L] root child", i, " ", ch.get_class(), " size=", ch.size, " min=", ch.get_combined_minimum_size())
	if box_choices:
		print("[L] choices children=", box_choices.get_child_count(), " size=", box_choices.size, " min=", box_choices.get_combined_minimum_size())


func _switch_history(key: String) -> void:
	## 换地点：把当前缓冲存回它所属的地点，再取出新地点自己的记录
	if hist_place != "":
		GameState.place_history[hist_place] = scene_history
	if key == hist_place:
		return
	hist_place = key
	scene_history = str(GameState.place_history.get(key, ""))
	last_divider_place = ""


func _sync_history() -> void:
	## 正文一改就把缓冲写回地点记录，存档时才能带走
	if hist_place != "":
		GameState.place_history[hist_place] = scene_history


func _on_new_game() -> void:
	## 两段式：第一次点提醒，第二次才删档，避免误触
	if not new_game_armed:
		new_game_armed = true
		_append_system("再点一次「重新开档」就会删掉现在的进度，从头开始。")
		if lbl_status2:
			lbl_status2.text += "[color=#%s]　｜ 重新开档？再点一次[/color]" % C_NEG.to_html(false)
		var t := get_tree().create_timer(6.0)
		t.timeout.connect(func(): new_game_armed = false)
		return
	new_game_armed = false
	var sp := ProjectSettings.globalize_path("user://save1.json")
	if FileAccess.file_exists("user://save1.json"):
		DirAccess.remove_absolute(sp)
	# 逐项清空（autoload 节点上不能靠 __init__ 重置）
	GameState.hero = GameState.default_hero()
	GameState.money = 12
	GameState.guild_rank = 1
	GameState.card_no = "013"
	GameState.place = "guild"
	GameState.turn = 0
	GameState.flags = {}
	GameState.done_scenes = []
	GameState.bag = []
	GameState.party = []
	GameState.quests = []
	GameState.place_history = {}
	GameState.relations = {}
	GameState.init_relations()
	GameState.place = "guild"
	hist_place = ""
	scene_history = ""
	GameState.place_history = {}
	last_divider_place = ""
	chosen_echo = ""
	_show_creation()              # 回到捏人面板


func _enter_place(key: String) -> void:
	GameState.place = key
	_switch_history(key)
	var info := GameState.place_info(key)
	lbl_place.text = info.get("name", key)
	_set_bg(str(info.get("bg", "town")))
	_play_bgm(str(info.get("bgm", info.get("bg", "town"))))
	_clear_portrait()
	_refresh_status()
	_build_map()

	var sc := GameState.scene_at(key)
	if sc.is_empty():
		cur_scene = {}
		lbl_speaker.text = ""
		_set_body(info.get("desc", "这里没什么事。"))
		_show_choices([{"t": "四处看看（等待事件）", "do": {"turn": 1}}])
		return
	_play(sc)


func _find_audio(base: String) -> String:
	for ext in [".ogg", ".wav", ".mp3"]:
		if ResourceLoader.exists(base + ext):
			return base + ext
	return ""


func _play_bgm(area: String) -> void:
	if bgm_player == null or area == "":
		return
	var path := _find_audio("res://audio/bgm/%s" % area)
	if path == "":
		return
	var st = load(path)
	if st == null:
		return
	if bgm_player.stream == st and bgm_player.playing:
		return
	bgm_player.stream = st
	bgm_player.play()
	print("[BGM] %s 播放中=%s" % [path, bgm_player.playing])


func _play_sfx(name: String) -> void:
	if sfx_player == null or name == "":
		return
	var path := _find_audio("res://audio/sfx/%s" % name)
	if path == "":
		return
	var st = load(path)
	if st == null:
		return
	sfx_player.stream = st
	sfx_player.play()


func _load_png(path: String) -> Texture2D:
	## 运行时直接读 PNG，绕开 Godot 的导入缓存（缓存会让改了图还显示旧图）。
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.load_from_file(abs_path)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


func _set_bg(name: String) -> void:
	if tex_bg == null:
		return
	var path := "res://art/%s/bg/%s.png" % [ART_PACK, name]
	var t := _load_png(path)
	tex_bg.texture = t
	if t == null:
		if lbl_hint:
			lbl_hint.text = "（缺背景：%s）" % name
	else:
		if lbl_hint:
			lbl_hint.text = ""
		print("[背景] %s -> %s" % [path, str(t.get_size())])


func _set_portrait(who: String, expr: String) -> void:
	if tex_portrait == null or not SHOW_PORTRAIT or who == "":
		_clear_portrait()
		return
	var path := "res://art/%s/portraits/%s_%s.png" % [ART_PACK, who, expr if expr != "" else "normal"]
	tex_portrait.texture = _load_png(path)


func _clear_portrait() -> void:
	if tex_portrait != null and is_instance_valid(tex_portrait):
		tex_portrait.texture = null


func _play(sc: Dictionary) -> void:
	if OS.get_cmdline_user_args().has("--reveallog"):
		print("[play] id=%s place=%s" % [str(sc.get("_id", "")), GameState.place])
	if sc.has("extended") or sc.has("combat"):
		GameState.pending_echo = {}   # 战斗/延长检定不播回声，避免串场
	if sc.has("extended"):
		cur_scene = sc
		_play_extended(sc)
		return
	if sc.has("combat"):
		cur_scene = sc
		_start_combat(sc["combat"], sc)
		return
	_play_sfx("page")
	var sc_id := str(sc.get("_id", ""))
	if sc_id.begins_with("ch3_end_"):
		_record_ending(sc_id)
	cur_scene = sc
	# 上一选项的回声：插成这一场的第一行（一次性）
	if not GameState.pending_echo.is_empty():
		var arr_e: Array = sc.get("lines", []).duplicate(true)
		arr_e.insert(0, GameState.pending_echo)
		sc = sc.duplicate(true)
		sc["lines"] = arr_e
		cur_scene = sc
		GameState.pending_echo = {}
	_set_portrait(str(sc.get("portrait", "")), str(sc.get("portrait_expr", "normal")))
	var first: Dictionary = {}
	var arr: Array = sc.get("lines", [])
	for cand in arr:
		if GameState.line_ok(cand):
			first = cand
			break
	lbl_speaker.text = first.get("s", "")
	# 场景分隔线：换场有个视觉断点
	var place_name := str(GameState.place_info(GameState.place).get("name", ""))
	var txt := ""
	# 同一地点连续场景不重复画分隔线
	if last_divider_place != place_name:
		txt = ("[color=#%s]────────[/color] [color=#%s]%s[/color] [color=#%s]────────[/color]\n"
			% [C_BORDER.to_html(false), C_TITLE.to_html(false), place_name, C_BORDER.to_html(false)])
		last_divider_place = place_name
	# 把玩家上一步的选择显示在新文本上方（像对话记录）
	if chosen_echo != "":
		# 只把选项原样搬上去，不加「你：」
		txt += "▸ [color=#%s]%s[/color]\n" % [C_GREEN.to_html(false), chosen_echo]
		chosen_echo = ""
	txt += "\n"
	# 剧情推进时顺带更新关系（先用最简单的映射）
	if GameState.flags.has("registered"):
		GameState.set_rel("receptionist", {"relation": "登记在册"})
	if GameState.flags.has("met_receptionist"):
		GameState.bump_rel("receptionist", "favor", 2)
		GameState.set_rel("receptionist", {"their_label": "接了单的 013"})
	if GameState.flags.has("cellar_done"):
		GameState.bump_rel("receptionist", "trust", 3)
		GameState.set_rel("receptionist", {"relation": "长期往来", "my_label": "看得懂活的人"})
		GameState.bump_rel("innkeeper", "trust", 4)
		GameState.set_rel("innkeeper", {"relation": "欠你一次", "their_label": "帮过他家的人"})
	if GameState.flags.has("found_cat"):
		GameState.bump_rel("old_man", "favor", 5)
		GameState.set_rel("old_man", {"name": "卖绳子的老人", "relation": "谢过你的人",
			"their_label": "把它抱出来的人", "my_label": "疼一只老猫的人"})


	for i in arr.size():
		var l: Dictionary = arr[i]
		if not GameState.line_ok(l):
			continue
		var sp := str(l.get("s", ""))
		sp = sp.replace("{name}", str(GameState.hero["name"]))
		var body := str(l.get("t", ""))
		# 占位符：让剧情文本能叫出玩家的名字/种族/职业/铜牌号
		body = body.replace("{name}", str(GameState.hero["name"]))
		body = body.replace("{race}", str(GameState.hero["race"]))
		body = body.replace("{job}", str(GameState.hero["job"]))
		body = body.replace("{card}", str(GameState.card_no))
		var kind := str(l.get("k", ""))

		# 自动判类型：k 字段优先，否则看文本长相
		if kind == "":
			if body.begins_with("【"):
				kind = "sys"          # 判定 / 系统提示
			elif body.begins_with("（"):
				kind = "inner"        # 心声
			elif sp == "你":
				kind = "me"           # 玩家台词
			elif sp != "":
				kind = "say"          # NPC 台词
			else:
				kind = "nar"          # 叙述

		# k=raw：文本自带颜色与对齐，原样输出，不再被正文色包一层
		if kind == "raw":
			txt += body + "\n"
			continue

		match kind:
			"sys":
				txt += "[center][color=#%s]%s[/color][/center]\n" % [C_YELLOW.to_html(false), body]
			"inner":
				txt += "[color=#%s]　　%s[/color]\n" % [C_PURPLE.to_html(false), body]
			"say":
				txt += "[color=#%s]%s[/color]　[color=#%s]%s[/color]\n" % [
					C_CYAN.to_html(false), sp, C_TEXT.to_html(false), body]
			"me":
				txt += "[color=#%s]你[/color]　[color=#%s]%s[/color]\n" % [
					C_GREEN.to_html(false), C_TEXT2.to_html(false), body]
			_:
				txt += "[color=#%s]%s[/color]\n" % [C_TEXT2.to_html(false), body]

		# 类型切换处留一点空气，读起来有节奏
		if i + 1 < arr.size():
			var nk := str(arr[i + 1].get("k", ""))
			var nbody := str(arr[i + 1].get("t", ""))
			if nk == "":
				if nbody.begins_with("【"):
					nk = "sys"
				elif nbody.begins_with("（"):
					nk = "inner"
				elif str(arr[i + 1].get("s", "")) != "":
					nk = "say"
				else:
					nk = "nar"
			# 只在"叙述 ↔ 台词"之间留空行；内心、判定不隔断，长场景才不会散
			var gap := (kind == "nar" and nk == "say") or (kind == "say" and nk == "nar")
			if gap:
				txt += "\n"
	_start_type(txt)
	_show_intuition(sc.get("intuition", []))
	_show_choices(sc.get("choices", []))
	if OS.get_cmdline_user_args().has("--layout"):
		_dump_layout()


func _set_body(t: String) -> void:
	_start_type(t)


func _start_type(t: String) -> void:
	full_text = t
	reveal_block = t
	typing = false
	type_progress = 1.0
	reveal_token += 1
	revealing = true
	follow_bottom = true
	# 旧文本保留在上方，新场景接在下面
	lbl_body.text = scene_history
	if body_scroll:
		body_scroll.scroll_vertical = 1 << 20
	_run_reveal(t, reveal_token)


func _stop_follow_after(frames: int) -> void:
	## instant 模式下让 _process 每帧跟到底，等布局稳定后停止
	for _k in frames:
		await get_tree().process_frame
	follow_bottom = false
	_scroll_body_bottom()


func _trim_history() -> void:
	# 历史太长就裁掉前面，避免越玩越慢
	if scene_history.length() <= 60000:
		return
	var cut := scene_history.length() - 50000
	var nl := scene_history.find("\n", cut)
	if nl > 0:
		cut = nl + 1
	scene_history = scene_history.substr(cut)


func _run_reveal(t: String, token: int) -> void:
	var fast := OS.get_cmdline_user_args().has("--instant")
	var arr := t.split("\n")
	for line in arr:
		if token != reveal_token or not revealing:
			return
		lbl_body.text += line + "\n"
		_scroll_body_bottom()
		if not fast:
			await get_tree().create_timer(float(TYPE_DELAYS[type_speed])).timeout
	if token == reveal_token:
		revealing = false
		scene_history = lbl_body.text
		_trim_history()
		_apply_pending()
		await get_tree().process_frame
		_scroll_body_bottom()
		follow_bottom = false
	_sync_history()
	if GameState.flags.has("created"):
		GameState.save_game()   # 每场铺完就存一次，退出游戏也不丢当前地点的记录

func _on_body_gui_input(event: InputEvent) -> void:
	# 玩家自己往上滚，就别再把他拽回底部
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			follow_bottom = false


func _snap_scroll_to_line() -> void:
	## 把滚动位置对齐到行高整数倍，顶部就不会露出半行字
	if body_scroll == null:
		return
	var lh := _real_line_height()
	if lh <= 1.0:
		return
	var v := body_scroll.scroll_vertical
	var snapped := int(floor(float(v) / lh)) * int(lh)
	if snapped != v and snapped >= 0:
		body_scroll.scroll_vertical = snapped


func _real_line_height() -> float:
	## 真实平均行高：正文高度 / 行数（字高 + 行距），用来把滚动位置对齐到行边界
	if lbl_body == null:
		return _body_line_height()
	var lc := lbl_body.get_line_count()
	if lc <= 0:
		return _body_line_height()
	return maxf(1.0, float(lbl_body.size.y) / float(lc))


func _scroll_body_bottom() -> void:
	## 滚到底，但落点对齐行高：顶部就不会露出半行字
	if body_scroll == null or lbl_body == null:
		return
	var lh := _real_line_height()
	var maxs := maxf(0.0, lbl_body.size.y - body_scroll.size.y)
	var tgt := maxs
	if lh > 1.0:
		tgt = floor(maxs / lh) * lh
	body_scroll.scroll_vertical = int(tgt)


func _finish_reveal() -> void:
	if not revealing:
		return
	revealing = false
	follow_bottom = false
	reveal_token += 1
	lbl_body.text = scene_history + reveal_block
	scene_history = lbl_body.text
	_trim_history()
	_sync_history()
	_scroll_body_bottom()
	_apply_pending()


func _apply_pending() -> void:
	var intu := pending_intuition.duplicate()
	var chs := pending_choices.duplicate()
	pending_intuition = []
	pending_choices = []
	if intu.size() > 0 or (box_intuition and box_intuition.visible == false):
		_show_intuition_now(intu)
	if chs.size() > 0:
		_show_choices_now(chs)


func _show_intuition(lines: Array) -> void:
	if revealing:
		pending_intuition = lines.duplicate()
		if box_intuition:
			box_intuition.visible = false
		return
	_show_intuition_now(lines)


func _show_intuition_now(lines: Array) -> void:
	if box_intuition == null or lbl_intuition == null:
		return
	if lines == null or lines.size() == 0:
		box_intuition.visible = false
		return
	var txt := "[font_size=17][color=#%s]【 隐约的直觉 · 错觉 】[/color][/font_size]\n" % C_ORANGE.to_html(false)
	for i in lines.size():
		var indent := "" if i == 0 else "　　　　"
		txt += "%s[color=#%s]“%s”[/color]\n" % [indent, C_TEXT2.to_html(false), str(lines[i])]
	txt += "[color=#%s]（注：此判定源于主观视角的观察，可能包含误解）[/color]" % C_DIM.to_html(false)
	lbl_intuition.text = txt
	box_intuition.visible = true


func _show_choices(choices: Array) -> void:
	if revealing:
		pending_choices = choices.duplicate()
		for c in box_choices.get_children():
			c.queue_free()
		return
	_show_choices_now(choices)


func _show_choices_now(choices: Array) -> void:
	for c in box_choices.get_children():
		c.queue_free()
	# 文档要求的标题行
	if choices.size() > 0:
		var head := _mk_label("▶ 请选择你的行动：", 15, C_TITLE, font_body)
		box_choices.add_child(head)

	if choices.is_empty():
		var b := _mk_button("继续", Color(0.16, 0.16, 0.17))
		b.pressed.connect(func(): _play_sfx("ui_click"); _on_continue())
		box_choices.add_child(b)
		return
	var letter := "A"
	for ch in choices:
		ch["_letter"] = letter
		var label := "%s. %s" % [letter, str(ch.get("t", "……"))]
		letter = char(letter.unicode_at(0) + 1)
		if ch.has("check"):
			label += "　　（判定：%s DC %d）" % [str(ch["check"].get("attr", "敏")), int(ch["check"].get("dc", 12))]
		elif ch.has("risk") or ch.has("tendency"):
			var bits: Array[String] = []
			if ch.has("risk"):
				bits.append("风险：" + str(ch["risk"]))
			if ch.has("tendency"):
				bits.append("倾向：" + str(ch["tendency"]))
			label += "　　（" + " ｜ ".join(bits) + "）"
		var b := _mk_button(label, Color(0.14, 0.14, 0.15))
		b.pressed.connect(func(): _play_sfx("ui_click"); _on_choice(ch))
		box_choices.add_child(b)
	if not OS.get_cmdline_user_args().has("--nocustom"):
		box_choices.add_child(_mk_custom_row())


func _ctl_text(c: Control) -> String:
	if c is Button:
		return (c as Button).text
	if c is Label:
		return (c as Label).text
	return "（自定义战术输入行）"


func _mk_custom_row() -> Control:
	## 文档里的 D 项：输入你想做的其他事
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lbl := _mk_label("D. [ 自定义战术 ]", 15, C_PURPLE, font_body)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.placeholder_text = "输入你想做的其他事"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 34)
	edit.add_theme_font_override("font", font_body)
	edit.add_theme_font_size_override("font_size", 15)
	edit.text_submitted.connect(func(t): _resolve_custom(t))
	row.add_child(edit)
	var btn := _mk_button("执行", C_PANEL)
	btn.custom_minimum_size = Vector2(72, 34)
	btn.pressed.connect(func(): _resolve_custom(edit.text))
	row.add_child(btn)
	return row


func _resolve_custom(text: String) -> void:
	## 自由行动没有预写分支，就掷一次骰子给个判定，不当成万能
	var t := text.strip_edges()
	if t == "":
		return
	_play_sfx("ui_click")
	var dc := 13
	# 按字面猜属性：动作/力气→力，偷/躲→敏，说/问/劝→魅，看/听→感，算/记→智
	var attr := "智"
	for pair in [["打", "力"], ["推", "力"], ["拉", "力"], ["砸", "力"],
			["躲", "敏"], ["跑", "敏"], ["偷", "敏"], ["爬", "敏"],
			["说", "魅"], ["问", "魅"], ["劝", "魅"], ["求", "魅"],
			["看", "感"], ["听", "感"], ["闻", "感"], ["摸", "感"]]:
		if t.contains(pair[0]):
			attr = pair[1]
			break
	var res := GameState.roll_check(attr, dc)
	chosen_echo = "D. " + t
	_play({"lines": [
		{"s": "", "t": "【自定义战术】" + t},
		{"s": "", "t": str(res["line"])},
		{"s": "", "t": _custom_flavor(str(res["tier"]))},
	], "choices": [{"t": "收手，回到眼前", "goto_scene": ""}], "_id": ""})
	_refresh_status()


func _custom_flavor(tier: String) -> String:
	match tier:
		"大成功":
			return "你做得比预想的干净。周围没人注意到，但你清楚自己刚才越了线。"
		"成功":
			return "成了。代价是时间和一点动静。"
		"部分成功":
			return "做到一半。剩下的部分，得等下次。"
		"灾难性失败":
			return "动作变形，声音很大。附近有人停下来了。"
		_:
			return "没成。你退回来，手上多了道口子。"


func _mk_button(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 18)
	if font_body:
		b.add_theme_font_override("font", font_body)
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = C_BORDER
	st.content_margin_left = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", st)
	var sh := st.duplicate()
	sh.bg_color = col.lightened(0.12)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	return b


func _mark_done() -> void:
	## 一场戏走完就必须记账，否则会被反复触发（经验无限刷）。
	if cur_scene.is_empty():
		return
	var id := str(cur_scene.get("_id", ""))
	if id == "" or bool(cur_scene.get("repeat", false)):
		return   # 日常/可重复场景不记账
	if not GameState.done_scenes.has(id):
		GameState.done_scenes.append(id)


func _on_continue() -> void:
	if not cur_scene.is_empty():
		GameState.apply(cur_scene.get("on_done", {}))
	_mark_done()
	cur_scene = {}
	_sync_history()
	GameState.save_game()
	_enter_place(GameState.place)


func _after_effect() -> void:
	## 选项/事件改完状态之后统一收尾：委托接单与交付、期限推进
	_sync_quests()
	for name in GameState.tick_quests():
		_append_system("委托过期：%s" % name)
	_refresh_status()


func _on_choice(ch: Dictionary) -> void:
	var eff: Dictionary = ch.get("do", {}).duplicate(true)
	var lt := str(ch.get("_letter", ""))
	chosen_echo = ("%s. %s" % [lt, str(ch.get("t", ""))]) if lt != "" else str(ch.get("t", ""))
	# 选项自带回声：下一场开头播一句，让"选了什么"当场有反应
	if ch.has("echo"):
		GameState.pending_echo = (ch["echo"] as Dictionary).duplicate(true)
	# 先记账，再跳转：这样跳过去的场景不会再被重复播放
	_mark_done()

	# 带检定的选项：掷一次，按档位走不同分支（失败也有戏，不卡住）
	if ch.has("check"):
		var ck: Dictionary = ch["check"]
		var use_attr := str(ck.get("attr", "敏"))
		if ck.has("skill"):
			use_attr = str(ck["skill"])
		var res := GameState.roll_check(use_attr, int(ck.get("dc", 12)))
		var target := str(ck.get("success", ch.get("goto_scene", "")))
		var tier := str(res["tier"])
		# 房规五档：大失败 / 失败 / 成功 / 强成功 / 大成功
		if tier == "大成功" and ck.has("crit"):
			target = str(ck["crit"])
		elif tier == "强成功" and ck.has("crit"):
			target = str(ck["crit"])          # 强成功也走"更好"的分支
		elif (tier == "失败" or tier == "大失败") and ck.has("fail"):
			target = str(ck["fail"])
		GameState.apply(eff)
		_after_effect()
		# 判定结果先显示，再进目标场景
		if target != "" and GameState.scenes.has(target):
			var nxt: Dictionary = GameState.scenes[target].duplicate(true)
			nxt["_id"] = target
			var arr: Array = nxt.get("lines", [])
			arr.insert(0, {"s": "", "t": "[center][color=#%s]%s[/color][/center]" % [C_YELLOW.to_html(false), str(res["line"])], "k": "raw"})
			nxt["lines"] = arr
			_play(nxt)
			return
		_play({"lines": [{"s": "", "t": str(res["line"])}], "choices": [], "_id": ""})
		return

	if ch.has("goto_scene") and GameState.scenes.has(ch["goto_scene"]):
		var nid := str(ch["goto_scene"])
		if GameState.done_scenes.has(nid):
			# 目标场景已经看过，不再重播，退回地点
			GameState.apply(eff)
			_after_effect()
			cur_scene = {}
			_sync_history()
			GameState.save_game()
			_enter_place(GameState.place)
			return
		var nxt: Dictionary = GameState.scenes[nid].duplicate(true)
		nxt["_id"] = nid
		GameState.apply(eff)
		_after_effect()
		_play(nxt)
		return

	if eff.has("turn"):
		GameState.turn += int(eff["turn"])
	GameState.apply(eff)
	_after_effect()
	var dest := str(ch["goto"]) if ch.has("goto") else GameState.place
	cur_scene = {}
	_enter_place(dest)
	_sync_history()
	GameState.save_game()


func _refresh_status() -> void:
	var h = GameState.hero
	var hp_state := "正常" if h["hp"] * 100 / max(1, h["hp_max"]) > 50 else "重伤"
	var t1 := "[color=#%s]◆ 状态：[/color][color=#%s]%s[/color]　　[color=#%s]HP：[/color][color=#%s]%d/%d[/color]　　[color=#%s]魔素：[/color][color=#%s]%d/%d[/color]" % [
		C_TITLE.to_html(false), C_GREEN.to_html(false), hp_state,
		C_BLUE.to_html(false), C_TEXT.to_html(false), h["hp"], h["hp_max"],
		C_BLUE.to_html(false), C_TEXT.to_html(false), h["mp"], h["mp_max"]
	]
	var rank_text := "未登记" if not GameState.flags.has("registered") else ("%d 级" % int(GameState.guild_rank))
	var sep := "[color=#%s]｜[/color]" % C_DIM.to_html(false)
	var dim := C_DIM.to_html(false)
	var t2 := ("[color=#%s]时间：第 %d 天　|　地点：%s[/color]　　" % [
			dim, int(GameState.turn) + 1,
			str(GameState.place_info(GameState.place).get("name", GameState.place))])
	t2 += "[color=#%s]公会 %s[/color]　%s　[color=#%s]%s[/color]　%s　[color=#%s]%s[/color]" % [
		dim, rank_text, sep, C_TEXT2.to_html(false), GameState.money_text(),
		sep, dim, GameState.card_no]
	# 手上有委托时，末尾挂一条剩余天数
	var qs: Array = GameState.active_quests()
	if not qs.is_empty():
		var q0: Dictionary = qs[0]
		var left := GameState.quest_left(q0)
		var d0: Dictionary = GameState.quest_defs.get(str(q0["id"]), {})
		var qcol: Color = C_HP if left > 2 else (C_YELLOW if left > 0 else C_NEG)
		t2 += "　%s　[color=#%s]%s[/color][color=#%s] 剩 %d 日[/color]" % [
			sep, C_TEXT2.to_html(false), str(d0.get("name", q0["id"])),
			qcol.to_html(false), left]

	if lbl_status:
		lbl_status.text = t1
	if lbl_status2:
		lbl_status2.text = t2


func _build_map() -> void:
	for c in box_map.get_children():
		c.queue_free()
	var places: Dictionary = GameState.world.get("places", {})
	for key in places.keys():
		var p: Dictionary = places[key]
		var label := str(p.get("name", key))
		if key == GameState.place:
			label = "▶ " + label
		var b := _mk_button(label, Color(0.10, 0.10, 0.11) if key != GameState.place else Color(0.18, 0.18, 0.19))
		b.custom_minimum_size = Vector2(0, 32)
		b.pressed.connect(func(): _enter_place(key))
		box_map.add_child(b)


# ---------------------------------------------------------------- 自测 / 截图


func _run_selftest() -> void:
	var ok := true
	print("=== 自测开始 ===")
	print("地点数：", GameState.world.get("places", {}).size())
	print("场景数：", GameState.scenes.size())
	ok = ok and GameState.world.get("places", {}).size() > 0
	ok = ok and GameState.scenes.size() > 0

	# 读一场看结构
	var sc := GameState.scene_at("guild")
	print("guild 可触发场景：", sc.get("_id", "（无）"))
	ok = ok and not sc.is_empty()

	# 存读档
	GameState.money = 1234
	GameState.flags["test"] = true
	var saved: bool = GameState.save_game("user://selftest.json")
	GameState.money = 0
	GameState.flags.clear()
	var loaded: bool = GameState.load_game("user://selftest.json")
	print("存档：", saved, " 读档：", loaded, " 钱：", GameState.money, " flag：", GameState.flags)
	ok = ok and saved and loaded and GameState.money == 1234 and GameState.flags.get("test", false)

	# 钱显示（12345 铜 = 1 金 23 银 45 铜）
	GameState.money = 12345
	print("钱显示：", GameState.money_text())
	ok = ok and GameState.money_text().contains("金")
	GameState.money = 1234

	# 场景优先级：条件多的应该胜出
	GameState.flags.clear()
	GameState.done_scenes.clear()
	GameState.flags["met_receptionist"] = true
	var sc2 := GameState.scene_at("guild")
	print("带 flag 时的场景：", sc2.get("_id", "（无）"))
	ok = ok and str(sc2.get("_id", "")) == "guild_meet"

	print("=== 自测", "通过" if ok else "失败", "===")
	get_tree().quit(0 if ok else 1)


func _probe_flow(spec: String) -> void:
	## spec 形如 "inn:registered" —— 设好 flag 后走进该地点，看触发哪场戏
	var parts := spec.split(":")
	if OS.get_cmdline_user_args().has("--keepdone"):
		GameState.load_game()           # --keepdone：吃掉存档里的已看记录/旗标，用来测「剧情看完之后」的状态
	else:
		GameState.done_scenes.clear()   # 探针默认给干净状态
	GameState.place = parts[0]
	if parts.size() > 1:
		for f in parts[1].split(","):
			if f != "":
				GameState.flags[f] = true
	_enter_place(parts[0])
	print("=== 探针：地点=%s flags=%s ===" % [parts[0], str(GameState.flags.keys())])
	print("触发场景：", cur_scene.get("_id", "（无）"))
	print("标题行：", cur_scene.get("lines", [{}])[0].get("t", "") if cur_scene.has("lines") else "")
	print("选项数：", box_choices.get_child_count())
	if OS.get_cmdline_user_args().has("--linecount"):
		var arr2: Array = cur_scene.get("lines", [])
		var shown := 0
		var skipped := 0
		for l2 in arr2:
			if GameState.line_ok(l2):
				shown += 1
			else:
				skipped += 1
		print("[linecount] 有效 %d / 共 %d（被条件挡掉 %d）" % [shown, arr2.size(), skipped])
		for l2 in arr2:
			if not GameState.line_ok(l2):
				var tx2 := str(l2.get("t", ""))
				print("  ○ 挡掉：", tx2.substr(0, 30), " when=", str(l2.get("when", {})))
	for c in box_choices.get_children():
		print("  - ", _ctl_text(c))
	# 探针可以顺便点第一个选项，看判定结果
	if OS.get_cmdline_user_args().has("--click"):
		if revealing:
			_finish_reveal()
			await get_tree().process_frame
		var btns2 := []
		for c in box_choices.get_children():
			if c is Button:
				btns2.append(c)
		if body_scroll:
			await get_tree().process_frame
			await get_tree().process_frame
			body_scroll.scroll_vertical = 99999
			print("[scrolltest] 点击前滚到底 =", body_scroll.scroll_vertical,
				" 内容高=", lbl_body.size.y, " 视口=", body_scroll.size.y)
		if btns2.size() > 0:
			btns2[0].emit_signal("pressed")
			await get_tree().process_frame
			print("--- 点下去之后 ---")
			if body_scroll:
				print("[scrolltest] 新场景滚动位置 =", body_scroll.scroll_vertical)
			print("触发场景：", cur_scene.get("_id", "（结果页）"))
			for l in cur_scene.get("lines", []):
				print("   ", l.get("t", ""))
			print("选项数：", box_choices.get_child_count())
			for c in box_choices.get_children():
				print("  - ", _ctl_text(c))
			# --ext=N：延长检定连点 N 次，看进度与结局
			var extn := int(_arg_value("--ext"))
			for k in extn:
				await get_tree().process_frame
				var bs3 := []
				for c in box_choices.get_children():
					if c is Button:
						bs3.append(c)
				if bs3.is_empty():
					break
				print("[延长 %d] 成功%d 失败%d ｜ 按钮%d" % [k + 1, ext_ok, ext_fail, bs3.size()])
				bs3[0].emit_signal("pressed")
	# 如果同时给了 --shot，就先按帧存图再退出
	if shot_path != "":
		var delay_ms := int(_arg_value("--delay"))
		if delay_ms > 0:
			await get_tree().create_timer(delay_ms / 1000.0).timeout
		# 等布局稳定（instant 模式下正文要几帧才对齐滚动），再截
		for i in 45:
			await get_tree().process_frame
		_scroll_body_bottom()
		await get_tree().process_frame
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png(shot_path)
		print("[截图] ", shot_path)
	get_tree().quit(0)


func _auto_play(n: int) -> void:
	print("=== 自动跑 %d 步 ===" % n)
	# 没建角就先自动建一个，否则第一步就卡在创建面板
	if create_ui == null or (create_ui and create_ui.visible):
		_show_creation()
		await get_tree().process_frame
		cr_name.text = "测试员"
		_confirm_creation()
		await get_tree().create_timer(0.1).timeout
	for i in n:
		await get_tree().process_frame
		if revealing:
			_finish_reveal()
			await get_tree().process_frame
		var btns := []
		for c in box_choices.get_children():
			if c is Button:
				btns.append(c)
		if btns.is_empty():
			print("第 %d 步：没有按钮，停" % (i + 1))
			break
		var pick := clampi(int(_arg_value("--pick")), 0, btns.size() - 1)
		var b = btns[pick]
		print("第 %d 步：%s ｜ 地点=%s 钱=%d 经验=%d" % [i + 1, _ctl_text(b), GameState.place, GameState.money, GameState.hero["exp"]])
		b.emit_signal("pressed")
		await get_tree().create_timer(0.05).timeout
		_finish_reveal()
		await get_tree().process_frame
		if shot_path != "":
			await get_tree().process_frame
			var imA := get_viewport().get_texture().get_image()
			imA.save_png(shot_path.replace(".png", "_%d.png" % (i + 1)))
			print("[截图] 第%d步" % (i + 1))
		if OS.get_cmdline_user_args().has("--reveallog"):
			var h0 := lbl_body.text.split("\n")
			var picks := []
			for k in h0.size():
				if h0[k].find("#ebcb8b") >= 0:
					picks.append(h0[k])
			print("[选择回显 %d 条] %s" % [picks.size(), str(picks).substr(0, 160)])
			var last_amber := -1
			for k in h0.size():
				if h0[k].find("#ebcb8b") >= 0:
					last_amber = k
			for k in range(last_amber + 1, mini(last_amber + 4, h0.size())):
				if h0[k].strip_edges() != "":
					print("[随后行] %s" % h0[k].substr(0, 80))
			print("[after] 长度=%d 分隔线=%d 末行=%s" % [
				lbl_body.text.length(), lbl_body.text.count("────────"),
				h0[h0.size() - 2] if h0.size() > 1 else ""])
	print("=== 跑完 ===")
	print("最终：地点=%s 钱=%s 经验=%d 公会=%d级 flags=%s" % [
		GameState.place, GameState.money_text(), GameState.hero["exp"],
		GameState.guild_rank, str(GameState.flags.keys())])
	get_tree().quit(0)


func _process(_dt: float) -> void:
	# 逐行铺开时，每帧按最新布局把正文拉到底（避免用到还没更新的高度）
	if follow_bottom and body_scroll:
		var target := int(max(0.0, lbl_body.size.y - body_scroll.size.y))
		if target > body_scroll.scroll_vertical:
			body_scroll.scroll_vertical = target
		_snap_scroll_to_line()
	# 地图打开时每帧校正按钮位置：容器改了 min size 要一两帧才落定，逐帧对齐最稳
	if map_ui != null and map_ui.visible:
		if map_town_layer != null and map_town_layer.visible and map_town_btns != null:
			_layout_town_anchors()
		elif map_world_layer != null and map_world_layer.visible:
			_layout_map_anchors()
	if shot_path != "":
		shot_frames -= 1
		if shot_frames <= 0:
			var img := get_viewport().get_texture().get_image()
			img.save_png(shot_path)
			print("[截图] ", shot_path)
			get_tree().quit(0)


# ---------------------------------------------------------------- 覆盖面板（文档第六阶段）


func _build_overlay() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var box := PanelContainer.new()
	ov_box = box
	var st := StyleBoxFlat.new()
	st.bg_color = C_PANEL
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = C_BORDER
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	box.add_theme_stylebox_override("panel", st)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.anchor_left = 0.5
	box.anchor_top = 0.5
	box.anchor_right = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -500
	box.offset_top = -330
	box.offset_right = 500
	box.offset_bottom = 330
	overlay.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	ov_title = _mk_label("", 22, C_TITLE, font_title)
	ov_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ov_title)

	var rule := ColorRect.new()
	rule.color = C_BORDER
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	ov_body = RichTextLabel.new()
	ov_body.bbcode_enabled = true
	ov_body.scroll_active = true
	ov_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ov_body.add_theme_font_override("normal_font", font_body)
	ov_body.add_theme_font_size_override("normal_font_size", 16)
	ov_body.add_theme_constant_override("line_separation", 5)
	ov_body.add_theme_color_override("default_color", C_TEXT)
	vb.add_child(ov_body)

	var close := _mk_button("关闭（Esc）", C_PANEL)
	close.custom_minimum_size = Vector2(0, 36)
	close.pressed.connect(_hide_overlay)
	vb.add_child(close)


func _fit_overlay() -> void:
	## 面板高度按内容走：空面板不再拉成一大块黑
	if ov_box == null or ov_body == null:
		return
	var body_h: float = ov_body.get_content_height()
	var chrome := 150.0   # 标题 + 分隔线 + 关闭键 + 间距 + 内边距
	var h: float = clampf(body_h + chrome, 220.0, 660.0)
	ov_box.offset_top = -h * 0.5
	ov_box.offset_bottom = h * 0.5


func _show_overlay(title: String, bb: String) -> void:
	if overlay == null:
		return
	# 创建面板/地图等是后来 add_child 的，会把 overlay 盖住；显示前先提到最上层
	if overlay.get_parent() == self and overlay.get_index() != get_child_count() - 1:
		move_child(overlay, get_child_count() - 1)
	ov_title.text = "✦  " + title + "  ✦"
	ov_body.text = bb
	overlay.visible = true
	ov_body.scroll_to_line(0)
	_fit_overlay.call_deferred()


func _hide_overlay() -> void:
	if overlay:
		overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if revealing and (event is InputEventKey or event is InputEventMouseButton):
		_finish_reveal()
		get_viewport().set_input_as_handled()
		return
	_unhandled_key_input(event)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_hide_overlay()


func _row(k: String, v: String, kc: Color = C_BLUE, vc: Color = C_TEXT) -> String:
	return "[color=#%s]%s[/color]　[color=#%s]%s[/color]\n" % [
		kc.to_html(false), k, vc.to_html(false), v]


# ---- 查看状态
# ---------------------------------------------------------------- 面板公共件


func _cell(col: Color) -> String:
	## 一个方块：用字体里确实有的 ■（实心）/□（空心），别再折腾 bgcolor（它按行高铺，会变长条）
	if col.a < 1.0 or col.v < 0.25:
		return "[font_size=19][color=#%s]□[/color][/font_size]" % Color(0.34, 0.39, 0.47).to_html(false)
	return "[font_size=19][color=#%s]■[/color][/font_size]" % col.lightened(0.14).to_html(false)


func _bar(cur: int, mx: int, cells: int, col: Color) -> String:
	## 方块进度条：填充格用实色，空格用暗色
	var n: int = 0
	if mx > 0:
		n = int(round(float(cur) * cells / float(mx)))
	n = clampi(n, 0, cells)
	var t := ""
	for i in cells:
		t += _cell(col) if i < n else _cell(Color(0.16, 0.19, 0.24))
	return t


func _bi_bar(v: int, half: int = 5) -> String:
	## 双向条：左负右正，中间是 0；方块格，颜色随正负变
	var n: int = clampi(int(round(float(v) * half / 10.0)), -half, half)
	var col: Color = C_NEG if n < 0 else (C_POS if n > 0 else C_DIM)
	var empty := Color(0.16, 0.19, 0.24)
	var t := ""
	for i in half:
		t += _cell(col) if (n < 0 and half - i <= -n) else _cell(empty)
	t += "[color=#%s]│[/color]" % C_DIM.to_html(false)
	for i in half:
		t += _cell(col) if (n > 0 and i < n) else _cell(empty)
	return t


func _stat(v: int) -> String:
	## 属性显示：数字为准，后面括号里给修正和等级
	var mod := int((v - 10) / 2.0)
	return "%d[color=#%s]（%+d · %s）[/color]" % [v, C_DIM.to_html(false), mod, _rating(v)]


func _rating(v: int) -> String:
	## 属性值 → 评级字母
	if v >= 20: return "A"
	if v >= 17: return "B"
	if v >= 14: return "C"
	if v >= 12: return "D"
	if v >= 9: return "E"
	return "F"


func _sec(title: String, col: Color = C_TITLE) -> String:
	return "\n[color=#%s]【 %s 】[/color]\n" % [col.to_html(false), title]


func _kv(k: String, v: String, kc: Color = C_BLUE) -> String:
	return "[color=#%s]▸ %s[/color]　%s\n" % [kc.to_html(false), k, v]


func _gap() -> String:
	## 分区之间的细间隔：小字号空行，比整行空行省一半高度
	return "[font_size=8]　[/font_size]\n"


func _val(v: int, vmax: int) -> String:
	## 数值定宽，让进度条起点对齐（全角空格补位）
	var a := str(v)
	var b := str(vmax)
	var pad_a := 3 - a.length()
	var pad_b := 3 - b.length()
	var out := ""
	for k in range(maxi(0, pad_a)):
		out += "　"
	out += a + " / "
	for k in range(maxi(0, pad_b)):
		out += "　"
	out += b
	return "[color=#%s]%s[/color]" % [C_TEXT.to_html(false), out]


func _panel_status() -> void:
	var h = GameState.hero
	var t := ""
	t += _gap() + "[color=#%s]【 基础档案 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]▸ 姓名：[/color]%s　[color=#%s]▸ 种族：[/color]%s\n" % [
		C_BLUE.to_html(false), str(h["name"]), C_BLUE.to_html(false), str(h["race"])]
	t += "[color=#%s]▸ 性别：[/color]%s　[color=#%s]▸ 出身：[/color]%s\n" % [
		C_BLUE.to_html(false), str(h.get("gender", "未定")), C_BLUE.to_html(false), str(h["job"])]
	t += "[color=#%s]▸ 灾害度：[/color][color=#%s]E[/color]　[color=#%s]▸ 等阶：[/color]一级公会证\n" % [
		C_BLUE.to_html(false), C_GREEN.to_html(false), C_BLUE.to_html(false)]

	t += _gap() + "[color=#%s]【 核心数值 】[/color]\n" % C_TITLE.to_html(false)
	# 三个标签宽度不同，用全角空格补齐，数值与进度条才能对齐成一列
	t += "[color=#%s]▸ HP：　　　[/color]%s　%s\n" % [
		C_BLUE.to_html(false), _val(h["hp"], h["hp_max"]), _bar(h["hp"], h["hp_max"], 10, C_HP)]
	t += "[color=#%s]▸ 魔素：　　[/color]%s　%s\n" % [
		C_BLUE.to_html(false), _val(h["mp"], h["mp_max"]), _bar(h["mp"], h["mp_max"], 10, C_MP)]
	t += "[color=#%s]▸ 存在值 EP：[/color]%s　%s\n" % [
		C_BLUE.to_html(false), _val(h["ep"], h["ep_max"]), _bar(h["ep"], h["ep_max"], 10, C_EP)]
	t += "[color=#%s]　　（魔素 + 身体强度 + 装备的综合值）[/color]\n" % C_DIM.to_html(false)

	t += _gap() + "[color=#%s]【 战力判定 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]▸ 力量：[/color]%s　[color=#%s]▸ 体质：[/color]%s\n" % [
		C_BLUE.to_html(false), _stat(h["str"]), C_BLUE.to_html(false), _stat(h["con"])]
	t += "[color=#%s]▸ 智力：[/color]%s　[color=#%s]▸ 感知：[/color]%s\n" % [
		C_BLUE.to_html(false), _stat(h["int"]), C_BLUE.to_html(false), _stat(h["wis"])]
	t += "[color=#%s]▸ 敏捷：[/color]%s　[color=#%s]▸ 魅力：[/color]%s\n" % [
		C_BLUE.to_html(false), _stat(h["dex"]), C_BLUE.to_html(false), _stat(h["cha"])]
	var atk_total: int = mini(GameState.attr_mod("力") + int(h.get("atk_train", 0)) + int((int(h["level"]) - 1) / 2), 10)
	t += "[color=#%s]▸ 攻击修正：[/color]%+d（属性 %+d ／ 受训 %+d）\n" % [
		C_BLUE.to_html(false), atk_total, GameState.attr_mod("力"), int(h.get("atk_train", 0))]

	# 独有技能更重要，放在受训技能之前（原来被挤到折叠线以下）
	var own_sk := str(h.get("skill", ""))
	if own_sk != "":
		t += _gap() + "[color=#%s]【 独有技能 】[/color]\n" % C_TITLE.to_html(false)
		t += "[color=#%s]▸ %s[/color]\n" % [C_BLUE.to_html(false), own_sk]

	var trained: Array = h.get("skills", [])
	if trained.size() > 0:
		t += _gap() + "[color=#%s]【 受训技能 】[/color]\n" % C_TITLE.to_html(false)
		for sk2 in trained:
			var use := ""
			for entry in GameState.skills:
				if str(entry["name"]) == str(sk2):
					use = str(entry["use"])
					break
			t += "[color=#%s]▸ %s[/color]（%+d）　[color=#%s]%s[/color]\n" % [
				C_BLUE.to_html(false), str(sk2), 2, C_DIM.to_html(false), use]

	if str(h.get("talent", "")) != "":
		t += _gap() + "[color=#%s]【 种族天赋 】[/color]\n" % C_TITLE.to_html(false)
		t += "[color=#%s]▸ %s：[/color]%s\n" % [
			C_BLUE.to_html(false), str(h["race"]), str(h["talent"])]

	t += _gap() + "[color=#%s]【 状态与耐受 】[/color]\n" % C_TITLE.to_html(false)
	var st := "正常"
	if int(h["hp"]) * 100 / max(1, int(h["hp_max"])) <= 30:
		st = "重伤"
	t += "[color=#%s]▸ 当前状态：[/color]%s\n" % [C_BLUE.to_html(false), st]
	t += "[color=#%s]▸ 耐受／无效：[/color]无\n" % C_BLUE.to_html(false)



	t += "\n[color=#%s]────────────────\n注：存在值是综合性参考，技能与相性可以改变实际胜负。[/color]" % C_DIM.to_html(false)
	_show_overlay("状态面板 · 存在值解析", t)


func _sync_quests() -> void:
	## flags 一变就调：自动接单、自动交付、推进期限
	var defs: Dictionary = GameState.quest_defs
	if defs.is_empty():
		return
	for id in defs.keys():
		var d: Dictionary = defs[id]
		var accept_flag := str(d.get("accept_flag", ""))
		var done_flag := str(d.get("done_flag", ""))
		var active := false
		var finished := false
		for q in GameState.quests:
			if str(q["id"]) == id:
				if str(q["state"]) == "active":
					active = true
				if str(q["state"]) == "done":
					finished = true
		if active and done_flag != "" and GameState.flags.has(done_flag):
			if GameState.finish_quest(id):
				var rw: Dictionary = d.get("reward", {})
				var got := []
				if int(rw.get("money", 0)) > 0:
					got.append("%d 铜" % int(rw["money"]))
				if int(rw.get("exp", 0)) > 0:
					got.append("%d 经验" % int(rw["exp"]))
				_append_system("委托交付：%s（%s）" % [str(d.get("name", id)), "、".join(got)])
			continue
		if not active and not finished and accept_flag != "" and GameState.flags.has(accept_flag):
			if GameState.accept_quest(id):
				_append_system("接取委托：%s（限 %d 日）" % [
					str(d.get("name", id)), int(d.get("deadline", 6))])


func _append_system(text: String) -> void:
	## 往正文里补一行系统提示（黄、居中），不打断当前流程
	var line := "[center][color=#%s]▸ %s[/color][/center]\n" % [
		C_YELLOW.to_html(false), text]
	scene_history += line
	if lbl_body:
		lbl_body.text = scene_history
		follow_bottom = true
		_scroll_body_bottom()
	_sync_history()


func _panel_quests() -> void:
	var t := ""
	var active := GameState.active_quests()
	var defs: Dictionary = GameState.quest_defs
	if defs.is_empty():
		t = "[color=#%s]（没有委托数据）[/color]\n" % C_DIM.to_html(false)
	if active.is_empty():
		t += "[color=#%s]【 进行中 】[/color]\n" % C_TITLE.to_html(false)
		t += "[color=#%s]　（手上没有委托。去公会柜台看看板。）[/color]\n" % C_DIM.to_html(false)
	else:
		t += "[color=#%s]【 进行中 】[/color]\n" % C_TITLE.to_html(false)
		for q in active:
			var d: Dictionary = defs.get(str(q["id"]), {})
			var left := GameState.quest_left(q)
			var tone: Color = C_HP if left > 2 else C_YELLOW
			if left <= 1:
				tone = C_NEG
			t += "[color=#%s]▸ %s[/color]　[color=#%s]剩 %d 日[/color]\n" % [
				C_YELLOW.to_html(false), str(d.get("name", q["id"])),
				tone.to_html(false), left]
			t += "　[color=#%s]委托人：%s　｜　%s[/color]\n" % [
				C_TEXT2.to_html(false), str(d.get("giver", "？")),
				str(d.get("brief", ""))]

	var history: Array[String] = []
	for q in GameState.quests:
		var st := str(q["state"])
		if st == "active":
			continue
		var d: Dictionary = defs.get(str(q["id"]), {})
		var name := str(d.get("name", q["id"]))
		if st == "done":
			var rw: Dictionary = d.get("reward", {})
			history.append("[color=#%s]▸ 已完成：%s（%d 铜 / %d 经验）[/color]" % [
				C_GREEN.to_html(false), name,
				int(rw.get("money", 0)), int(rw.get("exp", 0))])
		else:
			history.append("[color=#%s]▸ 已过期：%s　%s[/color]" % [
				C_DIM.to_html(false), name, str(d.get("fail_text", ""))])
	if not history.is_empty():
		t += _gap() + "[color=#%s]【 旧单 】[/color]\n" % C_TITLE.to_html(false)
		for h in history:
			t += h + "\n"
	_show_overlay("委托", t)


func _panel_notes() -> void:
	## 见闻录：把走过的路、问过的人、看过的东西列出来（读 flags）
	var t := ""
	var any := false

	var people: Array[String] = []
	if GameState.flags.has("met_smith"):
		people.append("铁匠铺的矮人老板——炉子一天只开一次话头，台上有三样不肯卖的旧件。")
	if GameState.flags.has("met_deacon"):
		people.append("小教堂的执事——墙上木牌刻名字，册子记到一半停了。")
	if GameState.flags.has("met_orcs"):
		people.append("荒原边缘的兽人商队——他们不进镇，账上记过上一个 013。")

	var facts: Array[String] = []
	if GameState.flags.has("asked_013_last"):
		facts.append("上一个 013 去过小教堂。")
	if GameState.flags.has("asked_013_camp"):
		facts.append("上一个 013 从兽人营地过境，他们记得。")
	if GameState.flags.has("asked_cellar_man"):
		facts.append("镇上有说法：地窖里出过人。铁匠不肯多说。")
	if GameState.flags.has("saw_card_back"):
		facts.append("铜牌背面刻着东西，只看了一眼。")
	if GameState.flags.has("found_cat"):
		facts.append("集市那只猫找到了。")
	if GameState.flags.has("saw_collar"):
		facts.append("林子里那条狗脖子上的项圈，有主人的记认。")
	if GameState.flags.has("smith_chain_done"):
		facts.append("铁匠那段铁链是从一扇门上截的，截的是他师父；要刻号他能刻，但不收钱，要东西换。")
	if GameState.flags.has("main2_opened"):
		facts.append("铁门开着。门后有灯、有床板、墙上刻痕几十道——一直有人在下面点灯。")
	if GameState.flags.has("main2_gate_seen"):
		facts.append("深层第二层走廊尽头有一扇铁门，门上有两位的编号，门缝里的麻是新塞的——有人在换麻。")
	if GameState.flags.has("noted_gate_number"):
		facts.append("那个编号我记下来了。公会册子上没有这扇门。")
	if GameState.flags.has("knocked_gate"):
		facts.append("我敲过那扇门。里面没有回应，但停下来之后，管道里有东西动了一下。")
	if GameState.flags.has("token_name"):
		facts.append("上一个 013 姓阿。名字的后一个字，执事说不确定。")
	if GameState.flags.has("wrote_oath"):
		facts.append("我在教堂册子边上按了指印，答应回来补一行——不写，他就一直是划掉的。")
	if GameState.flags.has("token_orc"):
		facts.append("兽人转给他的原话：别替我说好话。他还说，往下走，下面不冷。")
	if GameState.flags.has("token_tag"):
		facts.append("哨塔砖坑里那块铁片是门牌被掰下来的一半，铜片对得上；墙上刻痕数到二十五。")
	if GameState.flags.has("looked_gate_seam"):
		facts.append("门缝的麻是从里面塞的。塞的人站在门后，手伸不出来那么远——除非门是开着的。")

	var places: Array[String] = []
	if GameState.flags.has("saw_tower_marks"):
		places.append("旧哨塔：墙上有二十几道刻痕，火堆灰是新的。")
	if GameState.flags.has("counted_marks"):
		places.append("刻痕数清了：前二十道浅，最后一道刻了两遍。")
	if GameState.flags.has("dug_firepit"):
		places.append("哨塔的火堆灰底下埋着东西。")
	if GameState.flags.has("entered_first_layer"):
		places.append("深层第一层：旧矿井，左边有连成一线的水声。")
	if GameState.flags.has("heard_water"):
		places.append("水声在左墙后面，不是滴水。")
	if GameState.flags.has("saw_iron_door"):
		places.append("深层第二层：走廊被一扇铁门截断，门上有新刻的编号。")
	if GameState.flags.has("noted_door_number"):
		places.append("铁门的编号记下了，等着回去查公会的册子。")

	var smalls: Array[String] = []
	if GameState.flags.has("helped_smith"):
		smalls.append("替铁匠添过一铲煤。")
	if GameState.flags.has("read_names"):
		smalls.append("看过执事册子上上一个 013 那一页。")
	if GameState.flags.has("changed_candle"):
		smalls.append("替教堂换过一根蜡烛。")
	if GameState.flags.has("waited_tower"):
		smalls.append("在哨塔门洞里等过那个人，没等到。")
	if GameState.flags.has("followed_prints"):
		smalls.append("顺着旧脚印往里走过。")
	if GameState.flags.has("mapped_first"):
		smalls.append("只记了第一层的路，退回来了。")
	if GameState.flags.has("tried_door"):
		smalls.append("用刀背撬过铁门，没开。")
	if GameState.flags.has("listened_door"):
		smalls.append("在铁门边坐过，听里面的水声。")
	if GameState.flags.has("traded_orcs"):
		smalls.append("跟兽人换过东西。")
	if GameState.flags.has("watched_orcs"):
		smalls.append("蹲着看兽人削过木条。")

	var proofs: Array[String] = []
	if GameState.flags.has("proof_smith"):
		proofs.append("铁匠的链子")
	if GameState.flags.has("proof_chapel"):
		proofs.append("教堂的册页")
	if GameState.flags.has("proof_orc"):
		proofs.append("兽人的原话")

	if GameState.flags.has("main2_ch2_done"):
		t += "[color=#%s]【 证物 %d / 3 】[/color]\n" % [C_TITLE.to_html(false), proofs.size()]
		if proofs.is_empty():
			t += "[color=#%s]　　还一样都还没拿到：铁匠的链子、教堂的册页、兽人的原话。[/color]\n" % C_DIM.to_html(false)
		else:
			t += "[color=#%s]　　%s[/color]\n" % [C_TEXT2.to_html(false), "、".join(proofs)]
			if proofs.size() < 3:
				t += "[color=#%s]　　还差 %d 件。[/color]\n" % [C_DIM.to_html(false), 3 - proofs.size()]
			else:
				t += "[color=#%s]　　三件齐了——公会柜台认的就是这三样。[/color]\n" % C_GREEN.to_html(false)
		any = true

	if not people.is_empty():
		t += "[color=#%s]【 见过的人 】[/color]\n" % C_TITLE.to_html(false)
		for x in people:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_YELLOW.to_html(false), C_TEXT2.to_html(false), x]
		any = true
	if not facts.is_empty():
		t += _gap() + "[color=#%s]【 听到的事 】[/color]\n" % C_TITLE.to_html(false)
		for x in facts:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_BLUE.to_html(false), C_TEXT2.to_html(false), x]
		any = true
	if not places.is_empty():
		t += _gap() + "[color=#%s]【 走过的路 】[/color]\n" % C_TITLE.to_html(false)
		for x in places:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_CYAN.to_html(false), C_TEXT2.to_html(false), x]
		any = true
	if not smalls.is_empty():
		t += _gap() + "[color=#%s]【 做过的小事 】[/color]\n" % C_TITLE.to_html(false)
		for x in smalls:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_DIM.to_html(false), C_TEXT2.to_html(false), x]
		any = true

	if not any:
		t = "[color=#%s]（还没什么可记的。多走走，多问问。）[/color]\n" % C_DIM.to_html(false)
	t += _gap() + "[color=#%s]这里只记你自己看见、听见的。别人说的未必对，记下来的也未必对。[/color]" % C_DIM.to_html(false)
	if not endings_seen.is_empty():
		var en := _ending_names()
		var got: Array[String] = []
		for e in endings_seen:
			got.append(str(en.get(str(e), str(e))))
		t += "\n[color=#%s]结局收集 %d / 3：[/color][color=#%s]%s[/color]" % [
			C_DIM.to_html(false), endings_seen.size(), C_TEXT2.to_html(false), "、".join(got)]
	if GameState.flags.has("ch3_confront"):
		t += "\n[color=#%s]（三条路摆在柜台上了：写「在册」、写「未归」，或者把那块小一号的牌子拿走。）[/color]" % C_DIM.to_html(false)
	elif GameState.flags.has("main2_opened"):
		t += "\n[color=#%s]（门开着。下头有人在点灯。）[/color]" % C_DIM.to_html(false)
	elif GameState.flags.has("main2_gate_seen"):
		t += "\n[color=#%s]（铁门后面的故事还没走完。）[/color]" % C_DIM.to_html(false)
	_show_overlay("见闻录", t)


func _panel_bag() -> void:
	var t := ""
	t += "[color=#%s]【 随身 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]▸ 铜钱：[/color][color=#%s]%s[/color]\n" % [
		C_BLUE.to_html(false), C_TEXT2.to_html(false), GameState.money_text()]
	t += "[color=#%s]▸ 公会证：[/color][color=#%s]%s 号（%s）[/color]\n" % [
		C_BLUE.to_html(false), C_TEXT2.to_html(false), str(GameState.card_no),
		("一级" if GameState.flags.has("registered") else "未登记")]
	t += "\n[color=#%s]【 携带 】[/color]\n" % C_TITLE.to_html(false)
	if GameState.bag.is_empty():
		t += "[color=#%s]▸ （空的）[/color]\n" % C_DIM.to_html(false)
	else:
		for it in GameState.bag:
			t += _row(str(it["id"]), "× %d" % int(it["n"]))
	t += "\n[color=#%s]【 说明 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]▸ 这一版还没有装备与负重，先记账。[/color]\n" % C_DIM.to_html(false)
	t += "[color=#%s]▸ 委托给的东西会先记在这里，卖钱去集市。[/color]\n" % C_DIM.to_html(false)
	_show_overlay("背包", t)


# ---- 查看领地


func _panel_domain() -> void:
	var t := ""
	t += "【 灰桥镇 】\n"
	t += _row("当前所在", str(GameState.place_info(GameState.place).get("name", "—")))
	t += _row("天数", "第 %d 天" % (GameState.turn + 1))
	t += _row("公会评级", "%d 级" % GameState.guild_rank)
	t += _row("现金", GameState.money_text())
	t += "\n【 已经历 】\n"
	t += _row("看过的事件", "%d 件" % GameState.done_scenes.size())
	t += _row("剧情标记", "%d 条" % GameState.flags.size())
	var has_cat: bool = GameState.flags.has("found_cat")
	var has_dog: bool = GameState.flags.has("flag_dog_stays")
	t += _row("集市的老猫", "找到了" if has_cat else "还没找到")
	t += _row("地窖那条狗", "留下了" if has_dog else "不知道")
	_show_overlay("领地", t)


# ---- 世界法则


func _load_settings() -> void:
	var path := "user://settings.json"
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return
	if d.has("type_speed"):
		type_speed = clampi(int(d["type_speed"]), 0, 2)
	if d.has("endings") and typeof(d["endings"]) == TYPE_ARRAY:
		for one in d["endings"]:
			var eid := str(one)
			if not eid in endings_seen:
				endings_seen.append(eid)


func _save_settings() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"type_speed": type_speed, "endings": endings_seen}))
	f.close()


func _record_ending(eid: String) -> void:
	if eid in endings_seen:
		return
	endings_seen.append(eid)
	_save_settings()


func _ending_names() -> Dictionary:
	return {
		"ch3_end_account": "改账（在册）",
		"ch3_end_put_out": "灭灯（未归）",
		"ch3_end_take_lamp": "接灯（拿小牌）",
	}


func _panel_settings() -> void:
	## 点一下循环一档：慢 → 中 → 快 → 慢
	type_speed = (type_speed + 1) % 3
	_save_settings()
	var names := ["慢", "中", "快"]
	var t := "[color=#%s]【 文字速度 】[/color]\n\n" % C_TITLE.to_html(false)
	for i in 3:
		var mark := "▸ " if i == type_speed else "　 "
		var col := C_YELLOW if i == type_speed else C_TEXT2
		t += "[color=#%s]%s%s[/color]\n" % [col.to_html(false), mark, names[i]]
	t += "\n[color=#%s]当前：[/color][color=#%s]%s[/color]" % [
		C_DIM.to_html(false), C_TEXT2.to_html(false), names[type_speed]]
	t += "\n[color=#%s]（再点一次左边的「速度」换下一档，选完就存，下次打开还是这个速度。）[/color]" % C_DIM.to_html(false)
	_show_overlay("设置", t)


func _panel_law() -> void:
	var laws: Array = GameState.world.get("laws", [])
	var t := "[color=#%s]【 世界法则 】[/color]\n\n" % C_TITLE.to_html(false)
	if laws.is_empty():
		t += "[color=#%s]（world.json 里没有 laws 段）[/color]\n" % C_DIM.to_html(false)
	for i in laws.size():
		var one := str(laws[i]).strip_edges()
		# 冒号前那半句当小标题，后面当说明
		var head := one
		var tail := ""
		var cut: int = one.find("：")
		if cut > 0 and cut < 18:
			head = one.substr(0, cut)
			tail = one.substr(cut + 1)
		t += "[color=#%s]▸ %d. %s[/color]" % [C_YELLOW.to_html(false), i + 1, head]
		if tail != "":
			t += "[color=#%s]　%s[/color]" % [C_TEXT2.to_html(false), tail]
		t += "\n\n"
	_show_overlay("世界法则", t)


func _panel_god() -> void:
	var t := ""
	t += "[color=#%s]【 观测目标 】[/color]\n" % C_TITLE.to_html(false)
	var key := "receptionist"
	if GameState.place == "inn":
		key = "innkeeper"
	elif GameState.place == "market":
		key = "old_man"
	var r: Dictionary = GameState.rel_of(key)
	t += "[color=#%s]▸ 对象：[/color]%s　[color=#%s]▸ 种族：[/color]%s\n" % [
		C_BLUE.to_html(false), str(r["name"]), C_BLUE.to_html(false), str(r["race"])]
	t += "[color=#%s]▸ 关系：[/color]%s\n" % [C_BLUE.to_html(false), str(r["relation"])]
	if str(r["mood"]) != "":
		t += "[color=#%s]▸ 情感底色：[/color]%s\n" % [C_BLUE.to_html(false), str(r["mood"])]

	t += "\n[color=#%s]【 四维双向认知 】[/color]\n" % C_TITLE.to_html(false)
	for d in [["友善值", "favor"], ["爱慕值", "love"], ["敬畏值", "awe"], ["警惕信任", "trust"]]:
		var v := int(r[d[1]])
		t += "[color=#%s]▸ %s：[/color]%s　[color=#%s](%+d)[/color]\n" % [
			C_BLUE.to_html(false), str(d[0]), _bi_bar(v), C_TEXT2.to_html(false), v]
	t += "[color=#%s]（左负右正，中间为 0。负值是厌恶／戒备，正值是信任）[/color]\n" % C_DIM.to_html(false)

	t += "\n[color=#%s]【 双向认知 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]◇ 对方眼中的你：[/color]\n　[%s]\n" % [
		C_CYAN.to_html(false), str(r["their_label"])]
	if str(r["their_quote"]) != "":
		t += "　[color=#%s]「%s」[/color]\n" % [C_TEXT2.to_html(false), str(r["their_quote"])]
	t += "\n[color=#%s]◇ 你眼中的对方：[/color]\n　[%s]\n" % [
		C_PURPLE.to_html(false), str(r["my_label"])]
	if str(r["my_quote"]) != "":
		t += "　[color=#%s]「%s」[/color]\n" % [C_TEXT2.to_html(false), str(r["my_quote"])]

	t += "\n[color=#%s]────────────────\n系统提示：该面板仅展示已解锁的情报。[/color]" % C_DIM.to_html(false)
	_show_overlay("上帝视角 · 关系与认知面板", t)


# ---------------------------------------------------------------- 初始创建面板的字段

func _races() -> Array:
	return GameState.chargen.get("races", [])


func _jobs() -> Array:
	return GameState.chargen.get("classes", [])


var create_ui: Control
var cr_name: LineEdit
var cr_gender: LineEdit
var cr_race: OptionButton
var cr_job: OptionButton
var cr_origin: LineEdit
var cr_trait: LineEdit
var cr_hobby: LineEdit
var cr_skill: LineEdit
var cr_story: TextEdit



func _build_creation() -> void:
	if create_ui:
		return
	create_ui = Control.new()
	create_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	create_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(create_ui)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.93)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	create_ui.add_child(dim)

	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = C_PANEL
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = C_BORDER
	st.content_margin_left = 30
	st.content_margin_right = 30
	st.content_margin_top = 22
	st.content_margin_bottom = 22
	box.add_theme_stylebox_override("panel", st)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.anchor_left = 0.5
	box.anchor_top = 0.5
	box.anchor_right = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -420
	box.offset_top = -310
	box.offset_right = 420
	box.offset_bottom = 310
	create_ui.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	box.add_child(vb)

	var title := _mk_label("✦  世界身份录入 · 初始创建  ✦", 24, C_TITLE, font_title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := _mk_label("灰桥镇的公会门外，登记员抬头看了你一眼，把笔搁下。", 15, C_DIM, font_body)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var rule := ColorRect.new()
	rule.color = C_BORDER
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# 姓名
	vb.add_child(_mk_label("▶ 姓名 *", 15, C_BLUE, font_body))
	cr_name = LineEdit.new()
	cr_name.placeholder_text = "（必填，写你愿意被叫的名字）"
	cr_name.custom_minimum_size = Vector2(0, 36)
	cr_name.add_theme_font_override("font", font_body)
	cr_name.add_theme_font_size_override("font_size", 16)
	vb.add_child(cr_name)

	# 种族 / 职业
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	var c1 := VBoxContainer.new()
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.add_theme_constant_override("separation", 6)
	row.add_child(c1)
	c1.add_child(_mk_label("▶ 种族 *（13 族，见参考图鉴）", 15, C_BLUE, font_body))
	cr_race = OptionButton.new()
	cr_race.custom_minimum_size = Vector2(0, 36)
	cr_race.add_theme_font_override("font", font_body)
	cr_race.add_theme_font_size_override("font_size", 16)
	for r in _races():
		cr_race.add_item(str(r["name"]))
	c1.add_child(cr_race)

	var c2 := VBoxContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_constant_override("separation", 6)
	row.add_child(c2)
	c2.add_child(_mk_label("▶ 出身 *（12 职业）", 15, C_BLUE, font_body))
	cr_job = OptionButton.new()
	cr_job.custom_minimum_size = Vector2(0, 36)
	cr_job.add_theme_font_override("font", font_body)
	cr_job.add_theme_font_size_override("font_size", 16)
	for j in _jobs():
		cr_job.add_item(str(j["name"]))
	c2.add_child(cr_job)

	# 性别 / 性格 / 爱好 — 一行三个
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	vb.add_child(row2)
	for pair in [["▶ 性别 *", "gender"], ["▶ 性格倾向", "trait"], ["▶ 个人爱好", "hobby"]]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 4)
		row2.add_child(cell)
		cell.add_child(_mk_label(str(pair[0]), 14, C_BLUE, font_body))
		var ed := LineEdit.new()
		ed.custom_minimum_size = Vector2(0, 34)
		ed.add_theme_font_override("font", font_body)
		ed.add_theme_font_size_override("font_size", 15)
		cell.add_child(ed)
		match str(pair[1]):
			"gender": cr_gender = ed
			"trait": cr_trait = ed
			"hobby": cr_hobby = ed

	# 独有技能
	vb.add_child(_mk_label("▶ 独有技能（写一句话：它能做什么、代价是什么）", 14, C_BLUE, font_body))
	cr_skill = LineEdit.new()
	cr_skill.placeholder_text = "例：短距传送——十步之内，一天两次，用完眼前发黑"
	cr_skill.custom_minimum_size = Vector2(0, 34)
	cr_skill.add_theme_font_override("font", font_body)
	cr_skill.add_theme_font_size_override("font_size", 15)
	vb.add_child(cr_skill)

	# 一句来处
	vb.add_child(_mk_label("▶ 来处（可不填）", 14, C_BLUE, font_body))
	cr_story = TextEdit.new()
	cr_story.placeholder_text = "你是怎么走到灰桥镇的。三两句话就够。"
	cr_story.custom_minimum_size = Vector2(0, 76)
	cr_story.add_theme_font_override("font", font_body)
	cr_story.add_theme_font_size_override("font_size", 15)
	vb.add_child(cr_story)

	var hint := _mk_label("* 为必填。登记之后不能改。", 13, C_DIM, font_body)
	vb.add_child(hint)

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	vb.add_child(row3)
	var gal := _mk_button("◇ 参考图鉴", C_PANEL2)
	gal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gal.pressed.connect(_show_gazetteer)
	row3.add_child(gal)

	var go := _mk_button("▶  登记", C_BORDER)
	go.custom_minimum_size = Vector2(0, 42)
	go.pressed.connect(_confirm_creation)
	vb.add_child(go)


func _show_creation() -> void:
	_build_creation()
	create_ui.visible = true
	cr_name.grab_focus()


func _confirm_creation() -> void:
	var nm: String = cr_name.text.strip_edges()
	if nm == "":
		cr_name.placeholder_text = "（名字不能空着）"
		_play_sfx("hurt")
		return
	GameState.hero["name"] = nm
	# 种族
	var races := _races()
	if cr_race.selected >= 0 and cr_race.selected < races.size():
		var r: Dictionary = races[cr_race.selected]
		GameState.hero["race"] = str(r["name"])
		var bonus: Dictionary = r.get("bonus", {})
		for k in bonus:
			GameState.hero[k] = int(GameState.hero.get(k, 10)) + int(bonus[k])
		GameState.hero["talent"] = str(r.get("talent", ""))
		GameState.hero["race_note"] = str(r.get("note", ""))
	# 职业：生命骰满值 + 体质修正
	var jobs := _jobs()
	if cr_job.selected >= 0 and cr_job.selected < jobs.size():
		var j2: Dictionary = jobs[cr_job.selected]
		GameState.hero["job"] = str(j2["name"])
		var train := 1
		if str(j2["name"]) in ["战士", "野蛮人", "圣武士", "游侠", "武僧"]:
			train = 2
		elif str(j2["name"]) in ["法师", "术士"]:
			train = 0
		GameState.hero["atk_train"] = train
		# 按职业推荐给受训技能（数量取职业的 skills 数）
		var suggest: Dictionary = (GameState.chargen.get("class_suggest", {}) as Dictionary)
		var pool: Array = []
		var sg: Dictionary = GameState._read_json("res://data/skills.json").get("class_suggest", {})
		for sk_name in sg.get(str(j2["name"]), []):
			pool.append(str(sk_name))
		var want: int = int(j2.get("skills", 2))
		GameState.hero["skills"] = pool.slice(0, want)
		var con_mod := int(floor((int(GameState.hero["con"]) - 10) / 2.0))
		var hp_full: int = int(j2.get("die", 8)) + con_mod
		GameState.hero["hp_max"] = maxi(1, hp_full)
		GameState.hero["hp"] = GameState.hero["hp_max"]
		GameState.hero["ep_max"] = 1000 + GameState.hero["hp_max"] * 40
		GameState.hero["ep"] = GameState.hero["ep_max"]

	GameState.hero["gender"] = cr_gender.text.strip_edges() if cr_gender.text.strip_edges() != "" else "未定"
	GameState.hero["trait"] = cr_trait.text.strip_edges()
	GameState.hero["hobby"] = cr_hobby.text.strip_edges()
	var sk: String = cr_skill.text.strip_edges()
	if sk != "":
		GameState.hero["skill"] = sk.split("——")[0].strip_edges()
		GameState.hero["skill_desc"] = sk
	var story: String = cr_story.text.strip_edges()
	if story != "":
		GameState.flags["player_story"] = true
		GameState.hero["story"] = story
	GameState.flags["created"] = true
	scene_history = ""   # 新建角色，对话记录清空
	last_divider_place = ""
	_sync_history()
	GameState.save_game()
	create_ui.visible = false
	print("[创建] ", GameState.hero["name"], " / ", GameState.hero["race"], " / ", GameState.hero["job"])
	_refresh_status()
	_enter_place(GameState.place)


# ---------------------------------------------------------------- 战斗（文档第五阶段）

var cb_ui: Control
var cb_title: Label
var cb_body: RichTextLabel
var cb_btns: VBoxContainer
var cb_enemy: Dictionary = {}
var cb_round := 1
var cb_log: Array = []
var cb_win_scene := ""
var cb_lose_scene := ""
var cb_can_talk := false
var ds_ok := 0
var ds_fail := 0
var ds_lost := 0


func _build_combat_ui() -> void:
	if cb_ui:
		return
	cb_ui = Control.new()
	cb_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	cb_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	cb_ui.visible = false
	add_child(cb_ui)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.01, 0.90)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	cb_ui.add_child(dim)

	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.078, 0.051, 0.051)
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = C_RED
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	box.add_theme_stylebox_override("panel", st)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.anchor_left = 0.5
	box.anchor_top = 0.5
	box.anchor_right = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -500
	box.offset_top = -350
	box.offset_right = 500
	box.offset_bottom = 350
	cb_ui.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	cb_title = _mk_label("", 22, C_RED, font_title)
	cb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cb_title)

	var rule := ColorRect.new()
	rule.color = Color(0.35, 0.18, 0.18)
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	cb_body = RichTextLabel.new()
	cb_body.bbcode_enabled = true
	cb_body.scroll_active = true
	cb_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cb_body.add_theme_font_override("normal_font", font_body)
	cb_body.add_theme_font_size_override("normal_font_size", 16)
	cb_body.add_theme_constant_override("line_separation", 4)
	cb_body.add_theme_color_override("default_color", C_TEXT)
	vb.add_child(cb_body)

	cb_btns = VBoxContainer.new()
	cb_btns.add_theme_constant_override("separation", 4)
	vb.add_child(cb_btns)


func _start_combat(data: Dictionary, sc: Dictionary = {}) -> void:
	_build_combat_ui()
	cb_enemy = (data.get("enemy", {}) as Dictionary).duplicate(true)
	cb_enemy["hp"] = int(cb_enemy.get("hp", 15))
	cb_enemy["hp_max"] = int(cb_enemy["hp"])
	cb_win_scene = str(data.get("win", ""))
	cb_lose_scene = str(data.get("lose", ""))
	cb_can_talk = bool(data.get("can_talk", false))
	cb_round = 1
	cb_log = []
	for l in sc.get("lines", []):
		var sp := str(l.get("s", ""))
		var tx := str(l.get("t", ""))
		if tx == "":
			continue
		cb_log.append(tx if sp == "" else "%s　%s" % [sp, tx])
	var init_me := randi_range(1, 20) + GameState.attr_mod("敏")
	var init_it := randi_range(1, 20) + int(floor((int(cb_enemy.get("dex", 10)) - 10) / 2.0))
	if init_me >= init_it:
		cb_log.append("【先攻判定】你 d20+敏 = %d，对方 = %d → 你先手。" % [init_me, init_it])
	else:
		cb_log.append("【先攻判定】你 d20+敏 = %d，对方 = %d → 它先动。" % [init_me, init_it])
	_play_bgm("")   # 战斗中不放 BGM，让音效留白
	cb_ui.visible = true
	_render_combat()


func _render_combat(final: String = "") -> void:
	cb_title.text = "✦  战 斗 轮 次 · 第 %d 回合  ✦" % cb_round
	var h = GameState.hero
	var t := ""
	# 【我方阵营】
	t += "[color=#%s]【 我方阵营 】[/color]\n" % C_TITLE.to_html(false)
	t += "%s　[color=#%s]种族：[/color]%s　[color=#%s]速度：[/color]%s\n" % [
		str(h["name"]), C_BLUE.to_html(false), str(h["race"]),
		C_BLUE.to_html(false), _stat(h["dex"])]
	t += "[color=#%s]▸ HP：[/color]%d / %d　%s\n" % [
		C_BLUE.to_html(false), h["hp"], h["hp_max"],
		_bar(int(h["hp"]), int(h["hp_max"]), 10, C_HP)]
	t += "[color=#%s]▸ 魔素：[/color]%d / %d　%s\n" % [
		C_BLUE.to_html(false), h["mp"], h["mp_max"],
		_bar(int(h["mp"]), int(h["mp_max"]), 10, C_MP)]
	var pst := "正常"
	if int(h["hp"]) * 100 / max(1, int(h["hp_max"])) <= 30:
		pst = "重伤"
	t += "[color=#%s]▸ 状态：[/color]%s\n" % [C_BLUE.to_html(false), pst]

	# 【敌对目标】
	t += "\n[color=#%s]【 敌对目标 】[/color]\n" % C_RED.to_html(false)
	t += "%s　[color=#%s]种族：[/color]%s　[color=#%s]速度：[/color]%s\n" % [
		str(cb_enemy.get("name", "？")), C_BLUE.to_html(false), str(cb_enemy.get("race", "？")),
		C_BLUE.to_html(false), _stat(int(cb_enemy.get("dex", 10)))]
	t += "[color=#%s]▸ HP：[/color]%d / %d　%s\n" % [
		C_BLUE.to_html(false), int(cb_enemy["hp"]), int(cb_enemy["hp_max"]),
		_bar(int(cb_enemy["hp"]), int(cb_enemy["hp_max"]), 10, C_NEG)]
	var cover_v := int(cb_enemy.get("cover", 0))
	if cover_v > 0:
		t += "[color=#%s]▸ 掩护：[/color]%s（AC +%d）\n" % [
			C_BLUE.to_html(false), ("半掩护" if cover_v < 5 else "四分之三掩护"), cover_v]
	if str(cb_enemy.get("desc", "")) != "":
		t += "[color=#%s]　%s[/color]\n" % [C_DIM.to_html(false), str(cb_enemy["desc"])]

	# 【回合判定 · 战斗日志】
	t += "\n[color=#%s]【 回合判定 · 战斗日志 】[/color]\n" % C_BORDER.to_html(false)
	var start: int = max(0, cb_log.size() - 4)
	for k in range(start, cb_log.size()):
		var line := str(cb_log[k])
		if line.begins_with("「"):
			t += "　[color=#%s]%s[/color]\n" % [C_TEXT2.to_html(false), line]
		else:
			t += "[color=#%s]%s[/color]\n" % [C_TEXT2.to_html(false), line]

	if final != "":
		t += "\n[center][color=#%s]%s[/color][/center]\n" % [C_YELLOW.to_html(false), final]
	cb_body.text = t
	cb_body.scroll_to_line(0)

	for c in cb_btns.get_children():
		c.queue_free()

	if final != "":
		var b0 := _mk_button("▶  继续", C_PANEL)
		b0.pressed.connect(func(): _close_combat(final == "胜利"))
		cb_btns.add_child(b0)
		return

	# ▶ 下达战斗指令
	var head := _mk_label("▶ 下达战斗指令：", 15, C_RED, font_body)
	cb_btns.add_child(head)
	var risk := "中"
	if int(cb_enemy["hp"]) * 2 <= int(cb_enemy["hp_max"]):
		risk = "低"
	var rows := [
		["A. 物理攻击　（风险：%s）" % risk, "kill"],
		["B. 释放技能　（消耗：2 魔素）", "magic"],
		["C. 防御／闪避", "guard"],
	]
	for pair in rows:
		var b := _mk_button(str(pair[0]), C_PANEL2)
		var kind2: String = pair[1]
		b.pressed.connect(func(): _combat_action(kind2))
		cb_btns.add_child(b)
	if cb_can_talk:
		var bt := _mk_button("D. 开口说话　（消耗：0，看魅力）", C_PANEL2)
		bt.pressed.connect(func(): _combat_action("talk"))
		cb_btns.add_child(bt)
	var letter_flee := "E" if cb_can_talk else "D"
	var bf := _mk_button("%s. 自定义战术（撤退）" % letter_flee, Color(0.16, 0.10, 0.11))
	bf.pressed.connect(func(): _combat_action("flee"))
	cb_btns.add_child(bf)


func _roll_combat(attr: String, dc: int) -> Dictionary:
	return GameState.roll_check(attr, dc)


func _combat_action(kind: String) -> void:
	_play_sfx("ui_click")
	var ac := GameState.ac_of(cb_enemy)
	match kind:
		"kill":
			var a := GameState.roll_attack(ac, mini(GameState.attr_mod("力") + int(GameState.hero.get("atk_train", 0)) + int((int(GameState.hero["level"]) - 1) / 2), 10), 0)
			cb_log.append(str(a["line"]))
			if a["kind"] == "重击" or a["kind"] == "命中":
				var dice := randi_range(1, 6)
				if a["kind"] == "重击":
					dice += randi_range(1, 6)   # 房规：重击伤害骰翻倍，加值不翻
				var dmg: int = maxi(1, dice + maxi(0, GameState.attr_mod("力")))
				cb_enemy["hp"] = int(cb_enemy["hp"]) - dmg
				cb_log.append("「刀落在它肩上。%s 掉了 %d 点。」" % [str(cb_enemy["name"]), dmg])
		"magic":
			if int(GameState.hero["mp"]) < 2:
				cb_log.append("「魔素不够，只挤出一点火星。」")
			else:
				GameState.hero["mp"] = int(GameState.hero["mp"]) - 2
				var a2 := GameState.roll_attack(ac, mini(GameState.attr_mod("智") + int(GameState.hero.get("atk_train", 0)), 10), 1)
				cb_log.append(str(a2["line"]))
				if a2["kind"] == "重击" or a2["kind"] == "命中":
					var d2 := randi_range(1, 8)
					if a2["kind"] == "重击":
						d2 += randi_range(1, 8)
					cb_enemy["hp"] = int(cb_enemy["hp"]) - d2
					cb_log.append("「火光在它身上炸开。%d 点。」" % d2)
		"guard":
			cb_log.append("「你把重心压低，护住肋下——这一回合它打你得掷劣势。」")
		"talk":
			var r3 := GameState.roll_check("魅", 12, 0)
			cb_log.append(str(r3["line"]))
			if str(r3["tier"]) in ["成功", "强成功", "大成功"]:
				cb_log.append("「你开口，声音不大。它停了半秒，耳朵动了动。」")
				cb_can_talk = false
			else:
				cb_log.append("「你说话，它没听。」")
		"flee":
			# 房规 §二十二：离开近战范围触发机会攻击（敌方这次有优势）
			var my_ac2 := GameState.ac_of({"dex": int(GameState.hero["dex"])})
			var oa := GameState.roll_attack(my_ac2, int(cb_enemy.get("atk", 2)), 1)
			cb_log.append("【机会攻击】" + str(oa["line"]))
			if oa["kind"] == "重击" or oa["kind"] == "命中":
				var oa_dmg := randi_range(1, 6)
				if oa["kind"] == "重击":
					oa_dmg += randi_range(1, 6)
				GameState.hero["hp"] = maxi(-1, int(GameState.hero["hp"]) - oa_dmg)
				cb_log.append("「转身的瞬间它咬了上来，你掉了 %d 点。」" % oa_dmg)
			else:
				cb_log.append("「它扑空了，你抓住这个空当。」")
			if int(GameState.hero["hp"]) <= 0:
				cb_round += 1
				_refresh_status()
				_combat_defeat()
				return
			var r4 := GameState.roll_check("敏", 12, 0)
			cb_log.append(str(r4["line"]))
			if str(r4["tier"]) in ["成功", "强成功", "大成功"]:
				cb_log.append("「你退进树影里，它追了两步就停了。」")
				cb_round += 1
				_render_combat("你脱身了。")
				return
			else:
				cb_log.append("「你没能拉开距离，它又贴了上来。」")

	# 敌方回合：攻击你（AC = 10 + 敏修正）
	if int(cb_enemy["hp"]) > 0:
		var my_ac := GameState.ac_of({"dex": int(GameState.hero["dex"]), "armor": 0, "shield": 0})
		var ea := GameState.roll_attack(my_ac, int(cb_enemy.get("atk", 4)), -1 if kind == "guard" else 0)
		cb_log.append(str(ea["line"]))
		if ea["kind"] == "重击" or ea["kind"] == "命中":
			var ed := randi_range(1, 6)
			if ea["kind"] == "重击":
				ed += randi_range(1, 6)
			GameState.hero["hp"] = maxi(-1, int(GameState.hero["hp"]) - ed)
			cb_log.append("「它扑上来，你掉了 %d 点。」" % ed)
		else:
			cb_log.append("「它扑空了。」")

	cb_round += 1
	_refresh_status()

	if int(cb_enemy["hp"]) <= 0:
		_combat_victory()
	elif int(GameState.hero["hp"]) <= 0:
		_combat_defeat()
	else:
		_render_combat()


func _combat_victory() -> void:
	_play_sfx("levelup")
	var exp := 12 + cb_round * 2
	var ep := 40 + cb_round * 8
	GameState.hero["exp"] = int(GameState.hero["exp"]) + exp
	GameState.hero["ep"] = mini(int(GameState.hero["ep_max"]), int(GameState.hero["ep"]) + ep)
	cb_title.text = "✦  战 斗 胜 利  ✦"
	var t := ""
	t += "[color=#%s]【 战利品与收获 】[/color]\n" % C_TITLE.to_html(false)
	t += "[color=#%s]▸ 存在值（EP）：[/color][color=#%s]+%d EP[/color]\n" % [
		C_BLUE.to_html(false), C_GREEN.to_html(false), ep]
	t += "[color=#%s]▸ 掉落物品：[/color]无（它还不到掉东西的分量）\n" % C_BLUE.to_html(false)

	t += "\n[color=#%s]【 状态结算 】[/color]\n" % C_TITLE.to_html(false)
	var st := "正常" if int(GameState.hero["hp"]) * 100 / max(1, int(GameState.hero["hp_max"])) > 30 else "重伤"
	t += "[color=#%s]▸ 剩余状态：[/color]HP %d / %d（%s）\n" % [
		C_BLUE.to_html(false), GameState.hero["hp"], GameState.hero["hp_max"], st]
	t += "[color=#%s]▸ 羁绊／成长：[/color]经验 +%d，" % [C_BLUE.to_html(false), exp]
	t += "受付娘对你多了点印象（友善 +1）\n"
	GameState.bump_rel("receptionist", "favor", 1)

	t += "\n[color=#%s]────────────────\n　它倒下的时候还在喘。你站着，手在抖，血从虎口一直流到手腕。[/color]" % C_TEXT2.to_html(false)
	_combat_finish(t, "胜利")


func _combat_defeat() -> void:
	_play_sfx("hurt")
	GameState.hero["hp"] = 0
	if ds_ok == 0 and ds_fail == 0 and ds_lost == 0:
		ds_lost = int(GameState.money / 2)
		GameState.money = int(GameState.money) - ds_lost
		GameState.hero["ep"] = maxi(0, int(GameState.hero["ep"]) - 120)
	_refresh_status()
	_render_defeat_panel()


func _render_defeat_panel() -> void:
	cb_title.text = "✦  战 斗 失 败  ✦"
	var t := ""
	t += "[color=#%s]【 严重战损与惩罚 】[/color]\n" % C_RED.to_html(false)
	t += "[color=#%s]▸ 存在值（EP）掉落：[/color][color=#%s]-120[/color]\n" % [
		C_BLUE.to_html(false), C_RED.to_html(false)]
	t += "[color=#%s]▸ 遗失金币：[/color]%d 铜\n" % [C_BLUE.to_html(false), ds_lost]

	t += "\n[color=#%s]【 状态崩坏 】[/color]\n" % C_RED.to_html(false)
	t += "[color=#%s]▸ 核心状态：[/color]HP 0 / %d　[color=#%s][陷入濒死][/color]\n" % [
		C_BLUE.to_html(false), int(GameState.hero["hp_max"]), C_RED.to_html(false)]
	t += "[color=#%s]▸ 死亡豁免：[/color]成功 [color=#%s]%d[/color] / 3　失败 [color=#%s]%d[/color] / 3\n" % [
		C_BLUE.to_html(false), C_GREEN.to_html(false), ds_ok, C_RED.to_html(false), ds_fail]
	t += "[color=#%s]　（每回合掷一次 DC 10；三次失败就死在这里。）[/color]\n" % C_DIM.to_html(false)

	t += "\n[color=#%s]【 结局判定与命运抉择 】[/color]\n" % C_YELLOW.to_html(false)
	t += "[color=#%s]「视野在收缩。耳朵里的血响得比外面的声音大。\n" % C_TEXT2.to_html(false)
	t += "[color=#%s]　你摸到自己的手，是凉的。泥很软，贴着脸。」[/color]\n" % C_TEXT2.to_html(false)
	cb_body.text = t

	for c in cb_btns.get_children():
		c.queue_free()
	for pair in [["A. 绝境求生（体 DC 12）", "survive"],
			["B. 拼死一搏（力 DC 15）", "laststand"],
			["C. 放弃抵抗（可能被俘或死亡）", "giveup"]]:
		var b := _mk_button(str(pair[0]), Color(0.16, 0.10, 0.11))
		var act: String = pair[1]
		b.pressed.connect(func(): _fate_choice(act))
		cb_btns.add_child(b)
	cb_body.scroll_to_line(0)


func _death_save() -> bool:
	var roll := randi_range(1, 20)
	if roll == 20:
		ds_ok = 3
		cb_log.append("【死亡豁免】d20=20 → 自然 20，你睁开了眼。")
		return true
	if roll == 1:
		ds_fail += 2
		cb_log.append("【死亡豁免】d20=1 → 自然 1，记两次失败。")
		return false
	if roll >= 10:
		ds_ok += 1
		cb_log.append("【死亡豁免】d20=%d ≥ 10 → 成功。" % roll)
		return false
	ds_fail += 1
	cb_log.append("【死亡豁免】d20=%d < 10 → 失败。" % roll)
	return false


func _fate_choice(act: String) -> void:
	_play_sfx("ui_click")
	var woke := _death_save()
	if ds_fail >= 3:
		_deliver_death()
		return

	var attr := "体"
	var dc := 12
	if act == "laststand":
		attr = "力"
		dc = 15
	elif act == "giveup":
		attr = "魅"
		dc = 13
	var r := GameState.roll_check(attr, dc)
	cb_log.append(str(r["line"]))
	var won: bool = str(r["tier"]) in ["成功", "强成功", "大成功"]

	if woke:
		GameState.hero["hp"] = 1
		_deliver_fate("你自己醒了", "它已经走了。你的手指能动，腿不能。", true)
		return

	match act:
		"survive":
			if won:
				GameState.hero["hp"] = 1
				_deliver_fate("你撑起来了", "拖着一条腿回到镇上。天亮前到的。", true)
			else:
				cb_log.append("「手肘在泥里滑开。你得再试一次。」")
				_render_defeat_panel()
		"laststand":
			if won:
				GameState.hero["hp"] = 1
				cb_enemy["hp"] = maxi(1, int(cb_enemy["hp"]) - 8)
				_deliver_fate("你赌赢了", "你把它撞翻，压住它的脖子。右手两根手指以后握不稳剑。", true)
			else:
				cb_log.append("「你扑空了。它咬住你的小臂，往上拖。」")
				_render_defeat_panel()
		_:
			GameState.hero["hp"] = 1
			_deliver_fate("你放弃了抵抗", "它没有杀你。它把干粮拖走了，只留一盏灭了的灯。", false)


func _deliver_death() -> void:
	cb_title.text = "✦  死 亡  ✦"
	var t := "[center][color=#%s]【 死 亡 】[/color][/center]\n\n" % C_RED.to_html(false)
	t += "[color=#%s]三次死亡豁免都失败了。\n\n" % C_TEXT2.to_html(false)
	t += "泥是凉的，已经和你一个温度。\n"
	t += "最后听见的是血在耳朵里响，一直响，响到听不见别的东西。\n\n"
	t += "013 这号，公会会收回去，磨掉，再给别人。[/color]\n"
	t += "\n[color=#%s]────────────────\n（这是一条结局，不是 Game Over：活着的人明天还得起床。）[/color]" % C_DIM.to_html(false)
	cb_body.text = t
	for c in cb_btns.get_children():
		c.queue_free()
	var b := _mk_button("▶  重新开始", C_PANEL)
	b.pressed.connect(func():
		GameState.hero["hp"] = int(GameState.hero["hp_max"])
		GameState.hero["ep"] = int(GameState.hero["ep_max"])
		GameState.flags["death_seen"] = true
		ds_ok = 0
		ds_fail = 0
		ds_lost = 0
		cb_ui.visible = false
		_sync_history()
		GameState.save_game()
		_enter_place("guild"))
	cb_btns.add_child(b)


func _combat_finish(body: String, result: String) -> void:
	cb_body.text = body
	for c in cb_btns.get_children():
		c.queue_free()
	var b := _mk_button("▶  继续", C_PANEL)
	b.pressed.connect(func(): _close_combat(result == "胜利"))
	cb_btns.add_child(b)


func _close_combat(won: bool) -> void:
	cb_ui.visible = false
	_sync_history()
	GameState.save_game()
	var target := cb_win_scene if won else cb_lose_scene
	if target != "" and GameState.scenes.has(target):
		_play(GameState.scenes[target].duplicate(true))
	else:
		_enter_place(GameState.place)


func _deliver_fate(title: String, text: String, won: bool) -> void:
	var t := "[center][color=#%s]【 %s 】[/color][/center]\n\n[color=#%s]%s[/color]\n" % [
		C_YELLOW.to_html(false), title, C_TEXT2.to_html(false), text]
	t += "\n[color=#%s]────────────────[/color]\n" % C_BORDER.to_html(false)
	for l in cb_log.slice(-4):
		t += "[color=#%s]· %s[/color]\n" % [C_DIM.to_html(false), str(l)]
	cb_body.text = t
	for c in cb_btns.get_children():
		c.queue_free()
	var b := _mk_button("▶  继续", C_PANEL)
	b.pressed.connect(func():
		ds_ok = 0
		ds_fail = 0
		ds_lost = 0
		_close_combat(won))
	cb_btns.add_child(b)


func _panel_gazetteer() -> void:
	## 测试用：在创建面板上打开参考图鉴（验证层级）
	_show_creation()
	_show_gazetteer()


func _show_gazetteer() -> void:
	var t := ""
	t += "[color=#%s]【 种族名录 】[/color]　[color=#%s]（泰拉瑟规则书 · 第十四章）[/color]\n" % [
		C_TITLE.to_html(false), C_DIM.to_html(false)]
	for r in _races():
		t += "[color=#%s]▸ %s[/color]　[color=#%s]%s[/color]\n" % [
			C_BLUE.to_html(false), str(r["name"]), C_DIM.to_html(false), str(r.get("role", ""))]
		t += "　[color=#%s]天赋：%s[/color]\n" % [C_TEXT2.to_html(false), str(r.get("talent", ""))]

	t += "\n[color=#%s]【 职业总览 】[/color]　[color=#%s]（第二十章）[/color]\n" % [
		C_TITLE.to_html(false), C_DIM.to_html(false)]
	for j in _jobs():
		t += "[color=#%s]▸ %s[/color]　[color=#%s]核心属性 %s ｜ 生命骰 d%d ｜ %s[/color]\n" % [
			C_BLUE.to_html(false), str(j["name"]), C_DIM.to_html(false),
			str(j.get("attr", "")), int(j.get("die", 8)), str(j.get("role", ""))]

	t += "\n[color=#%s]【 独有技能参考 】[/color]\n" % C_TITLE.to_html(false)
	for pair in [["短距传送", "十步之内，一天两次，用完眼前发黑"],
			["野兽直觉", "察觉到杀气的方向，但说不清是谁"],
			["读痕", "摸到物件能知道上一个人碰它时在做什么"],
			["夜眼", "暗处看得清，亮处会流泪"],
			["铁胃", "什么都能吃，包括不该吃的"]]:
		t += "[color=#%s]◆ [%s][/color] %s\n" % [C_PURPLE.to_html(false), pair[0], pair[1]]
	t += "\n[color=#%s]注：种族与职业来自泰拉瑟规则书；独有技能写自己的也行——但要有代价。[/color]" % C_DIM.to_html(false)
	_show_overlay("异世界生存指南 · 参考图鉴", t)

func _layout_town_anchors() -> void:
	## 镇图按钮：按镇图贴图的实际矩形摆（和大陆图同一套算法）
	if map_town_layer == null or map_town_layer.texture == null or map_town_btns == null:
		return
	var ir := Vector2(map_town_layer.texture.get_width(), map_town_layer.texture.get_height())
	if ir.x <= 0 or ir.y <= 0:
		return
	var sc := minf(map_town_layer.size.x / ir.x, map_town_layer.size.y / ir.y)
	var draw_size := ir * sc
	var off := Vector2((map_town_layer.size.x - draw_size.x) * 0.5,
		(map_town_layer.size.y - draw_size.y) * 0.5)
	var origin: Vector2 = map_town_layer.position + off
	for it in map_town_items:
		var b: Button = it["btn"]
		if b == null or not is_instance_valid(b):
			continue
		b.position = origin + Vector2(
			float(it["nx"]) * draw_size.x - b.custom_minimum_size.x * 0.5,
			float(it["ny"]) * draw_size.y + 14.0)   # 名字落在图标下面


func _layout_map_anchors() -> void:
	## 按贴图在屏幕上的真实矩形放按钮（布局完成后调用，别写死 800×576）
	if map_tex == null or map_tex.texture == null:
		return
	var draw_size: Vector2 = map_tex.size
	var off := Vector2.ZERO
	var ir := Vector2(map_tex.texture.get_width(), map_tex.texture.get_height())
	if ir.x > 0 and ir.y > 0 and map_tex.size.x > 0 and map_tex.size.y > 0:
		var sc := minf(map_tex.size.x / ir.x, map_tex.size.y / ir.y)
		draw_size = ir * sc
		off = Vector2((map_tex.size.x - draw_size.x) * 0.5, (map_tex.size.y - draw_size.y) * 0.5)
	var origin: Vector2 = map_tex.position + off
	for it in map_anchor_items:
		var b: Button = it["btn"]
		if b == null or not is_instance_valid(b):
			continue
		b.position = origin + Vector2(
			float(it["nx"]) * draw_size.x - float(it["half_x"]),
			float(it["ny"]) * draw_size.y - float(it["half_y"]))


func _panel_region() -> void:
	## 测试用：开地图并直接显示一个区域档案
	_panel_map()
	_map_show_region("翠野平原")


func _panel_town() -> void:
	## 测试用：开地图并直接切到镇图
	_panel_map()
	_map_show_town()
	var tc := _arg_value("--townclick")
	if tc != "":
		# 真点一下镇图上的那个按钮：验证闭包里的地点 id 绑对了没有
		for i in 4:
			await get_tree().process_frame
		for it in map_town_items:
			var b: Button = it["btn"]
			if b != null and b.text == tc:
				print("[townclick] 点", tc, " → 当前地点 ", GameState.place)
				b.pressed.emit()
				await get_tree().process_frame
				print("[townclick] 之后地点 = ", GameState.place, " ｜场景 ", str(cur_scene.get("_id", "")))
				return
		print("[townclick] 没找到按钮：", tc)


func _panel_map() -> void:
	if map_ui == null:
		_build_map_ui()
	map_ui.visible = true
	_layout_map_anchors.call_deferred()
	_map_show_overview()


func _build_map_ui() -> void:
	map_ui = Control.new()
	map_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(map_ui)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_ui.add_child(dim)

	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = C_PANEL
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = C_BORDER
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	box.add_theme_stylebox_override("panel", st)
	box.anchor_left = 0.5
	box.anchor_top = 0.5
	box.anchor_right = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -660
	box.offset_top = -380
	box.offset_right = 660
	box.offset_bottom = 380
	map_ui.add_child(box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)

	# 左：地图 + 城市按钮（按 SVG 的 1000x720 坐标换算到 800x576）
	var left := Control.new()
	left.custom_minimum_size = Vector2(800, 576)
	# 必须固定成 800×576：下面的坐标换算按这个尺寸算，行容器一旦把它拉高，
	# 贴图会垂直居中、按钮就整体上移（区域◇和城市名都会飘）
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_left = left
	row.add_child(left)

	# 大陆图层
	map_world_layer = Control.new()
	map_world_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	left.add_child(map_world_layer)

	var tex := TextureRect.new()
	map_tex = tex
	var wimg := Image.new()
	var has_map := wimg.load("res://art/world_map_telas.png") == OK
	if has_map:
		tex.texture = ImageTexture.create_from_image(wimg)
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_world_layer.add_child(tex)

	# 贴图在 800×576 区域里按等比缩放居中，算出实际绘制矩形（黑边要扣掉）
	var area := Vector2(800, 576)
	var draw_size := area
	var draw_off := Vector2.ZERO
	if has_map and wimg.get_height() > 0:
		var ir := Vector2(wimg.get_width(), wimg.get_height())
		var sc := minf(area.x / ir.x, area.y / ir.y)
		draw_size = ir * sc
		draw_off = (area - draw_size) * 0.5

	# 归一化坐标（1000×720 画布）→ 屏幕坐标
	var to_px = func(nx: float, ny: float) -> Vector2:
		return draw_off + Vector2(nx / 1000.0 * draw_size.x, ny / 720.0 * draw_size.y)

	# 城市点
	for c in GameState.world_map.get("cities", []):
		var b := Button.new()
		b.text = str(c["name"])
		b.add_theme_font_override("font", font_body)
		b.add_theme_font_size_override("font_size", 15)
		b.flat = true
		b.add_theme_color_override("font_color", Color(0.20, 0.15, 0.10))
		b.add_theme_color_override("font_hover_color", C_YELLOW)
		b.add_theme_color_override("font_pressed_color", C_YELLOW)
		b.custom_minimum_size = Vector2(76, 22)
		map_anchor_items.append({"btn": b, "nx": float(c["x"]) / 1000.0,
			"ny": float(c["y"]) / 720.0, "half_x": 34.0, "half_y": 11.0})
		b.tooltip_text = str(c.get("line", ""))
		var city_name := str(c["name"])
		b.pressed.connect(func(): _play_sfx("page"); _map_show_city(city_name))
		map_world_layer.add_child(b)

	# 区域锚点：小菱形按钮，点开看区域档案（名字已经烙在底图上，这里只做可点区域）
	for r in GameState.world_map.get("regions", []):
		var rb := Button.new()
		rb.text = "◇"
		rb.add_theme_font_override("font", font_body)
		rb.add_theme_font_size_override("font_size", 17)
		rb.flat = true
		rb.focus_mode = Control.FOCUS_NONE
		rb.add_theme_color_override("font_color", Color(0.36, 0.28, 0.17, 0.55))
		rb.add_theme_color_override("font_hover_color", C_YELLOW)
		rb.add_theme_color_override("font_pressed_color", C_YELLOW)
		rb.custom_minimum_size = Vector2(24, 24)
		map_anchor_items.append({"btn": rb, "nx": float(r["x"]) / 1000.0,
			"ny": float(r["y"]) / 720.0, "half_x": 12.0, "half_y": 13.0})
		rb.tooltip_text = "%s（点击看区域档案）" % str(r["name"])
		var rname := str(r["name"])
		rb.pressed.connect(func(): _play_sfx("page"); _map_show_region(rname))
		map_world_layer.add_child(rb)

	# 起点城镇（starts）也标出来
	for start_info in GameState.world_map.get("starts", []):
		var sb := Button.new()
		sb.text = "◆ " + str(start_info["place"])
		sb.add_theme_font_override("font", font_body)
		sb.add_theme_font_size_override("font_size", 13)
		sb.flat = true
		sb.add_theme_font_size_override("font_size", 16)
		sb.add_theme_color_override("font_color", Color(0.55, 0.16, 0.12))
		sb.add_theme_color_override("font_hover_color", C_YELLOW)
		sb.custom_minimum_size = Vector2(96, 22)
		map_anchor_items.append({"btn": sb, "nx": float(start_info["x"]) / 1000.0,
			"ny": float(start_info["y"]) / 720.0, "half_x": 44.0, "half_y": -8.0})
		sb.tooltip_text = str(start_info.get("note", ""))
		sb.pressed.connect(func():
			_play_sfx("page")
			_map_show_town())
		map_world_layer.add_child(sb)

	# 镇图层（灰桥镇平面图）
	map_town_layer = TextureRect.new()
	var timg := Image.new()
	if timg.load("res://art/town_gray_bridge.png") == OK:
		map_town_layer.texture = ImageTexture.create_from_image(timg)
	map_town_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_town_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_town_layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_town_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_town_layer.visible = false
	left.add_child(map_town_layer)

	# 镇图地点按钮（地名由按钮画，图上只有图标）
	map_town_btns = Control.new()
	map_town_btns.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_town_btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_town_btns.visible = false
	left.add_child(map_town_btns)
	for tp in GameState.world_map.get("town_places", []):
		var tb := Button.new()
		tb.text = str(tp["name"])
		tb.add_theme_font_override("font", font_body)
		tb.add_theme_font_size_override("font_size", 15)
		tb.flat = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_color_override("font_color", Color(0.16, 0.12, 0.08))
		tb.add_theme_color_override("font_hover_color", C_YELLOW)
		tb.add_theme_color_override("font_pressed_color", C_YELLOW)
		tb.custom_minimum_size = Vector2(96, 24)
		tb.tooltip_text = "去" + str(tp["name"])
		var tid := str(tp["id"])
		tb.pressed.connect(func():
			_play_sfx("page")
			if map_ui:
				map_ui.visible = false
			_enter_place(tid))
		map_town_btns.add_child(tb)
		map_town_items.append({"btn": tb, "nx": float(tp["x"]) / 1000.0,
			"ny": float(tp["y"]) / 720.0})

	# 右：信息栏
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(470, 0)
	map_right = right
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)

	map_info = RichTextLabel.new()
	map_info.bbcode_enabled = true
	map_info.scroll_active = true
	map_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_info.add_theme_font_override("normal_font", font_body)
	map_info.add_theme_font_size_override("font_size", 15)
	map_info.add_theme_color_override("default_color", C_TEXT)
	right.add_child(map_info)

	var close := _mk_button("关闭（Esc）", C_PANEL)
	close.custom_minimum_size = Vector2(0, 34)
	close.pressed.connect(func(): map_ui.visible = false)
	right.add_child(close)

	# 「回大陆」浮层按钮（镇图视图时贴在面板右下）
	btn_map_back = _mk_button("◂ 回大陆", C_PANEL)
	btn_map_back.custom_minimum_size = Vector2(150, 36)
	btn_map_back.visible = false
	# 放在地图左侧的留白里：地图按 4:3 居中，左边本来就有空，按钮不压图
	btn_map_back.anchor_left = 0.0
	btn_map_back.anchor_right = 0.0
	btn_map_back.anchor_top = 0.5
	btn_map_back.anchor_bottom = 0.5
	btn_map_back.offset_left = 14
	btn_map_back.offset_right = 164
	btn_map_back.offset_top = -19
	btn_map_back.offset_bottom = 19
	btn_map_back.pressed.connect(func(): _map_show_world())
	left.add_child(btn_map_back)

	# 布局还没完成，等一帧按贴图真实矩形把按钮摆上去
	_layout_map_anchors.call_deferred()


func _map_show_overview() -> void:
	var t := "[color=#%s]【 %s 】[/color]\n\n" % [C_TITLE.to_html(false), str(GameState.world_map.get("name", "泰拉瑟"))]
	t += "[color=#%s]%s[/color]\n\n" % [C_TEXT2.to_html(false), str(GameState.world_map.get("intro", ""))]
	t += "[color=#%s]点地图上的城市名看城市档案；点区域旁的 ◇ 看这一带的地形与势力。[/color]\n" % C_DIM.to_html(false)
	for c in GameState.world_map.get("cities", []):
		t += "[color=#%s]▸ %s[/color]　[color=#%s]%s · %s[/color]\n" % [
			C_BLUE.to_html(false), str(c["name"]), C_DIM.to_html(false), str(c["region"]), str(c["role"])]
	map_info.text = t


func _map_show_town() -> void:
	if map_town_layer == null:
		return
	map_world_layer.visible = false
	map_town_layer.visible = true
	if map_town_btns:
		map_town_btns.visible = true
	btn_map_back.visible = true
	if map_right:
		map_right.visible = false
	if map_left:
		map_left.custom_minimum_size = Vector2(1280, 690)
	var places: Dictionary = GameState.world.get("places", {})
	var town := []
	var out := []
	for k in places.keys():
		var p: Dictionary = places[k]
		if str(p.get("region", "")) == "灰桥镇":
			town.append(str(p.get("name", k)))
		else:
			out.append(str(p.get("name", k)))
	var t := "[color=#%s]【 灰桥镇 · 镇图 】[/color]\n\n" % C_TITLE.to_html(false)
	t += "[color=#%s]翠野平原北缘，银穗城往北三天。公会在这里设了一处分会。[/color]\n\n" % C_TEXT2.to_html(false)
	t += "[color=#%s]【 镇内 】[/color]\n" % C_TITLE.to_html(false)
	for n in town:
		t += "[color=#%s]▸ %s[/color]\n" % [C_BLUE.to_html(false), n]
	t += "\n[color=#%s]【 镇外 】[/color]\n" % C_TITLE.to_html(false)
	for n in out:
		t += "[color=#%s]▸ %s[/color]\n" % [C_DIM.to_html(false), n]
	t += "\n[color=#%s]镇图是俯视示意：北面林边、东侧河道与灰桥；主街横穿镇子，公会与旅店在这条街上。[/color]\n" % C_DIM.to_html(false)
	map_info.text = t


func _map_show_world() -> void:
	if map_town_layer == null:
		return
	map_town_layer.visible = false
	if map_town_btns:
		map_town_btns.visible = false
	map_world_layer.visible = true
	btn_map_back.visible = false
	if map_right:
		map_right.visible = true
	if map_left:
		map_left.custom_minimum_size = Vector2(800, 576)


func _map_show_region(region_name: String) -> void:
	var r := {}
	for x in GameState.world_map.get("regions", []):
		if str(x["name"]) == region_name:
			r = x
			break
	if r.is_empty() or map_info == null:
		return
	var t := "[color=#%s]【 %s 】[/color]\n\n" % [C_TITLE.to_html(false), region_name]

	t += "[color=#%s]▸ 地理：[/color][color=#%s]%s[/color]\n" % [
		C_BLUE.to_html(false), C_TEXT2.to_html(false), str(r.get("geo", "—"))]
	t += "[color=#%s]▸ 族群：[/color][color=#%s]%s[/color]\n" % [
		C_BLUE.to_html(false), C_TEXT2.to_html(false), str(r.get("people", "—"))]
	t += "[color=#%s]▸ 核心城：[/color][color=#%s]%s[/color]\n" % [
		C_BLUE.to_html(false), C_TEXT2.to_html(false), str(r.get("core", "—"))]

	var hooks := str(r.get("hooks", ""))
	if hooks != "":
		t += _gap() + "[color=#%s]【 钩子 】[/color]\n" % C_TITLE.to_html(false)
		for h in hooks.split("；"):
			if h.strip_edges() != "":
				t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
					C_YELLOW.to_html(false), C_TEXT2.to_html(false), h.strip_edges()]

	var cities: Array[String] = []
	for c in GameState.world_map.get("cities", []):
		if str(c.get("region", "")) == region_name:
			cities.append("%s（%s）" % [str(c["name"]), str(c.get("role", ""))])
	if not cities.is_empty():
		t += _gap() + "[color=#%s]【 这一带的城 】[/color]\n" % C_TITLE.to_html(false)
		for c in cities:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_CYAN.to_html(false), C_TEXT2.to_html(false), c]

	var sites: Array[String] = []
	for st in GameState.world_map.get("sites", []):
		if str(st.get("region", "")) == region_name:
			sites.append("%s——%s" % [str(st["name"]), str(st.get("note", ""))])
	if not sites.is_empty():
		t += _gap() + "[color=#%s]【 地点 】[/color]\n" % C_TITLE.to_html(false)
		for st in sites:
			t += "[color=#%s]▸ [/color][color=#%s]%s[/color]\n" % [
				C_PURPLE.to_html(false), C_TEXT2.to_html(false), st]

	t += _gap() + "[color=#%s]点地图上的城市按钮可看城市档案。[/color]" % C_DIM.to_html(false)
	map_info.text = t
	map_info.scroll_to_line(0)


func _map_show_city(city_name: String) -> void:
	var c := {}
	for x in GameState.world_map.get("cities", []):
		if str(x["name"]) == city_name:
			c = x
			break
	if c.is_empty():
		return
	var region := {}
	for r in GameState.world_map.get("regions", []):
		if str(r["name"]) == str(c["region"]):
			region = r
			break
	var t := "[color=#%s]【 %s 】[/color]\n\n" % [C_TITLE.to_html(false), city_name]
	t += "[color=#%s]%s[/color]\n\n" % [C_TEXT2.to_html(false), str(c.get("line", ""))]
	if not region.is_empty():
		t += "[color=#%s]【 所在区域 】[/color]\n" % C_TITLE.to_html(false)
		t += "[color=#%s]▸ %s[/color]　[color=#%s]%s[/color]\n" % [
			C_BLUE.to_html(false), str(region["name"]), C_TEXT2.to_html(false), str(region["geo"])]
		t += "[color=#%s]▸ 主要居民：[/color]%s\n" % [C_BLUE.to_html(false), str(region["people"])]
		t += "[color=#%s]▸ 钩子：[/color]%s\n" % [C_BLUE.to_html(false), str(region["hooks"])]
	map_info.text = t




# ---------------------------------------------------------------- 延长检定（房规 §十）

var ext_id := ""
var ext_ok := 0
var ext_fail := 0
var ext_log: Array = []


func _play_extended(sc: Dictionary) -> void:
	var ex: Dictionary = sc["extended"]
	var sid := str(sc.get("_id", ""))
	if ext_id != sid:
		ext_id = sid
		ext_ok = 0
		ext_fail = 0
		ext_log = []

	var need := int(ex.get("need", 3))
	var max_fail := int(ex.get("max_fail", 2))
	var dc := int(ex.get("dc", 12))
	var skill := str(ex.get("skill", "敏"))

	# 正文交给 _play 渲染（不给它选项，避免它自己生成按钮）
	var copy: Dictionary = sc.duplicate(true)
	copy["choices"] = []
	copy.erase("extended")
	_play(copy)

	# 进度放在选项区上方（不依赖滚动位置，玩家一定看得见）
	for c in box_choices.get_children():
		c.queue_free()
	var prog := RichTextLabel.new()
	prog.bbcode_enabled = true
	prog.fit_content = true
	prog.scroll_active = false
	prog.custom_minimum_size = Vector2(0, 58)
	prog.add_theme_font_override("normal_font", font_body)
	prog.add_theme_font_size_override("font_size", 14)
	var t := "[color=#%s]【 延长检定 · %s 】[/color]　[color=#%s]成功 %d / %d　失败 %d / %d（失败满了就砸）[/color]\n" % [
		C_TITLE.to_html(false), skill, C_BLUE.to_html(false), ext_ok, need, ext_fail, max_fail]
	for line in ext_log.slice(-2):
		t += "[color=#%s]　%s[/color]\n" % [C_DIM.to_html(false), str(line)]
	prog.text = t
	box_choices.add_child(prog)

	var head := _mk_label("▶ 请选择你的行动：", 15, C_TITLE, font_body)
	box_choices.add_child(head)
	var b := _mk_button("A. 再来一次（%s DC %d）" % [skill, dc], C_PANEL2)
	b.pressed.connect(func(): _ext_roll(sc, skill, dc, need, max_fail))
	box_choices.add_child(b)
	var quit := _mk_button("B. 先停下，做别的", C_PANEL2)
	quit.pressed.connect(func():
		ext_id = ""
		_enter_place(GameState.place))
	box_choices.add_child(quit)
	box_choices.add_child(_mk_custom_row())


func _ext_roll(sc: Dictionary, skill: String, dc: int, need: int, max_fail: int) -> void:
	_play_sfx("ui_click")
	var r := GameState.roll_check(skill, dc)
	print("[延长检定] ", str(r["line"]))
	ext_log.append(str(r["line"]))
	var tier := str(r["tier"])
	if tier == "大失败":
		ext_fail += 2
	elif tier == "失败":
		ext_fail += 1
	elif tier == "大成功":
		ext_ok += 2
	else:
		ext_ok += 1

	var ex: Dictionary = sc["extended"]
	if ext_ok >= need:
		var nid := str(ex.get("success", ""))
		ext_id = ""
		if nid != "" and GameState.scenes.has(nid):
			var nxt: Dictionary = GameState.scenes[nid].duplicate(true)
			nxt["_id"] = nid
			_play(nxt)
			return
		ext_id = ""
		_enter_place(GameState.place)
		return
	if ext_fail >= max_fail:
		var fid := str(ex.get("fail", ""))
		ext_id = ""
		if fid != "" and GameState.scenes.has(fid):
			var nxt2: Dictionary = GameState.scenes[fid].duplicate(true)
			nxt2["_id"] = fid
			_play(nxt2)
			return
		ext_id = ""
		_enter_place(GameState.place)
		return
	_play_extended(sc)




func _body_line_height() -> float:
	var f := font_body
	if f == null:
		return 26.0
	return float(f.get_height(16)) + 9.0


func _fit_body_lines() -> void:
	## 让滚动区底边落在行与行之间：只把「不足一行的余量」压掉，避免切字形
	if lbl_body == null or body_wrap == null:
		return
	var lh := _body_line_height()
	if lh <= 1.0:
		return
	var h := body_wrap.size.y
	if h <= lh:
		return
	if body_scroll == null:
		return
	var rem := fmod(h, lh)
	body_scroll.offset_bottom = -rem
