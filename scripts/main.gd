extends Control

var engine: GameEngine
var renderer: GameRenderer
var flash_mask_rect: ColorRect
var crt_rect: ColorRect

# Exact original Google Fonts bundled offline
var font_rubik: Font
var font_oswald: Font
var font_mono: Font
var font_mono_bold: Font

var ui_layer: Control
var menu_root: Control
var intro_root: Control
var hud_root: Control
var repair_panel: Control
var extras_root: Control
var modal_root: Control
var end_root: Control
var ending_root: Control

# Dynamic menu refs
var menu_title_lime: Label
var menu_dot: ColorRect
var menu_caption_lbl: Label
var menu_max_note_lbl: Label
var menu_continue_btn: Button
var menu_custom_btn: Button
var menu_extras_btn: Button
var menu_ending_fired_btn: Button
var menu_ending_vkusno_btn: Button
var menu_ending_fire_btn: Button
var menu_endings_row: HBoxContainer
var menu_mute_btn: Button
var menu_nights_row: HBoxContainer
var menu_stars_row: HBoxContainer
var menu_new_btn: Button
var confirm_new_timer: float = 0.0

# Dynamic HUD refs
var hud_clock_lbl: Label
var hud_night_lbl: Label
var hud_alerts_lbl: Label
var speech_panel: PanelContainer
var speech_lbl: Label
var tip_panel: PanelContainer
var tip_title_lbl: Label
var tip_body_lbl: Label
var action_btn: Button
var vent_btn: Button
var gazyava_btn: Button
var warehouse_edge: ChevronEdge
var repair_edge: ChevronEdge
var wh_hint_strip: ColorRect
var rep_hint_strip: ColorRect
var dive_edge: ChevronEdge
var cam_edge: ChevronEdge
var ending_top_card: PanelContainer
var ending_fire_panel: Control

# Repair monitor refs
var repair_status_lbl: Label
var repair_cams_btn: Button
var repair_vent_btn: Button
var repair_power_btn: Button
var repair_all_btn: Button
var repair_close_btn: Button

# Extras state & refs
var extras_tab: String = "characters" # characters | screamers | locations | rewards
var extras_char_id: String = "ded"
var extras_char_mood: String = "normal" # normal | angry | scream
var extras_scream_id: String = "platon"
var extras_loc_id: String = "desk"
var extras_scream_anim: float = 0.0
var extras_scream_playing: bool = false
var extras_sidebar_sub: VBoxContainer
var extras_preview_tex: TextureRect
var extras_preview_wrap: Control
var extras_info_box: VBoxContainer
var extras_rewards_box: VBoxContainer
var extras_tab_btns: Dictionary = {}
var extras_replay_btn: Button

var custom_ai_draft: Dictionary = {"ded": 10, "carriers": 10, "ussr": 10, "tumba": 10, "platon": 10, "cola": 10, "mom": 10}
var _last_phase: String = ""
var _flicker_t: float = 0.0
var _menu_base_lime_x: float = 0.0
var _cam_close_armed: bool = true
var _cam_close_hovered: bool = false
var _cam_close_rearm: float = 0.0
var _cam_close_cd: float = 0.0
var _btn_latches: Array = []
var _btn_cds: Dictionary = {}

func _ready() -> void:
	randomize()
	_load_original_fonts()

	engine = GameEngine.new()

	renderer = GameRenderer.new()
	renderer.engine = engine
	add_child(renderer)

	flash_mask_rect = ColorRect.new()
	flash_mask_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_mask_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_mask_rect.visible = false
	var fshader: Shader = load("res://shaders/flashlight_mask.gdshader") as Shader
	if fshader != null:
		var fmat := ShaderMaterial.new()
		fmat.shader = fshader
		flash_mask_rect.material = fmat
	add_child(flash_mask_rect)

	crt_rect = ColorRect.new()
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader: Shader = load("res://shaders/crt.gdshader") as Shader
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		crt_rect.material = mat
	add_child(crt_rect)

	ui_layer = Control.new()
	ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ui_layer)

	_build_menu_ui()
	_build_intro_newspaper_ui()
	_build_hud_ui()
	_build_repair_panel()
	_build_extras_ui()
	_build_end_ui()
	_build_ending_ui()

	modal_root = Control.new()
	modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.visible = false
	ui_layer.add_child(modal_root)

	_apply_fullscreen_setting()
	_apply_fx_setting()
	_refresh_menu_state()
	_sync_phase_visibility()
	SoundEngine.set_menu_music(true, 1.0)

func _load_original_fonts() -> void:
	font_rubik = _load_font_file("res://assets/fonts/Rubik-Variable.ttf", ThemeDB.fallback_font)
	font_oswald = _load_font_file("res://assets/fonts/Oswald-Bold.ttf", font_rubik)
	font_mono = _load_font_file("res://assets/fonts/IBMPlexMono-Medium.ttf", font_rubik)
	font_mono_bold = _load_font_file("res://assets/fonts/IBMPlexMono-Bold.ttf", font_mono)

	var th := Theme.new()
	th.default_font = font_rubik
	th.default_font_size = 15
	theme = th

func _load_font_file(path: String, fallback: Font) -> Font:
	if ResourceLoader.exists(path):
		var f: Font = load(path) as Font
		if f != null:
			return f
	return fallback

func _set_font(ctrl: Control, f: Font, sz: int) -> void:
	if f != null:
		ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", sz)

func _style_box(bg: Color, border: Color = Color(0.22, 0.28, 0.38, 0.65), radius: int = 12, border_w: int = 1, pad_x: int = 14, pad_y: int = 9) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

func _make_btn(text: String, bg: Color = Color(0.06, 0.09, 0.14, 0.90), fg: Color = Color(0.92, 0.95, 0.98), border: Color = Color(0.24, 0.32, 0.44, 0.62), font_size: int = 14, f: Font = null) -> Button:
	var b := Button.new()
	b.text = text
	_set_font(b, f if f != null else font_mono_bold, font_size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg.lightened(0.14))
	b.add_theme_stylebox_override("normal", _style_box(bg, border, 10, 1))
	b.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.12), border.lightened(0.18), 10, 1))
	b.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.16), border, 10, 1))
	b.add_theme_stylebox_override("disabled", _style_box(bg.darkened(0.45), border.darkened(0.45), 10, 1))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func():
		if not b.disabled:
			SoundEngine.ui_hover()
	)
	b.pressed.connect(func():
		if not b.disabled:
			SoundEngine.ui_click()
	)
	return b

func _make_menu_link(text: String, fg: Color, font_size: int = 26, f: Font = null) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_set_font(b, f if f != null else font_oswald, font_size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg.lightened(0.32))
	b.add_theme_color_override("font_pressed_color", fg.darkened(0.08))
	b.add_theme_color_override("font_hover_pressed_color", fg.lightened(0.18))
	b.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.94))
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): SoundEngine.ui_hover())
	b.pressed.connect(func(): SoundEngine.ui_click())
	var sb_empty := StyleBoxEmpty.new()
	sb_empty.content_margin_left = 0
	sb_empty.content_margin_right = 8
	sb_empty.content_margin_top = 0
	sb_empty.content_margin_bottom = 0
	b.add_theme_stylebox_override("normal", sb_empty)
	b.add_theme_stylebox_override("hover", sb_empty)
	b.add_theme_stylebox_override("pressed", sb_empty)
	b.add_theme_stylebox_override("hover_pressed", sb_empty)
	b.add_theme_stylebox_override("focus", sb_empty)
	return b

func _attach_hover_latch(btn: Button, callback: Callable) -> void:
	var state := {"btn": btn, "armed": true, "hovered": false, "rearm": 0.0, "cd": 0.0}
	btn.mouse_entered.connect(func():
		state["hovered"] = true
		state["rearm"] = 0.0
		if btn.disabled or not bool(state["armed"]) or float(state["cd"]) > 0.0:
			return
		state["armed"] = false
		state["cd"] = 1.0
		btn.modulate.a = 0.45
		callback.call()
	)
	btn.mouse_exited.connect(func():
		state["hovered"] = false
		state["rearm"] = 0.16
	)
	btn.pressed.connect(func():
		if btn.disabled or float(state["cd"]) > 0.0:
			return
		state["armed"] = false
		state["cd"] = 1.0
		btn.modulate.a = 0.45
		callback.call()
	)
	_btn_latches.append(state)

func _try_btn_cd(key: String, sec: float = 1.0) -> bool:
	if float(_btn_cds.get(key, 0.0)) > 0.0:
		return false
	_btn_cds[key] = sec
	return true

# ------------------------------------------------------------------
# MENU (EXACT MATCH TO src/App.tsx)
# ------------------------------------------------------------------
func _build_menu_ui() -> void:
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(menu_root)

	# Top bar
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 48
	top_bar.offset_right = -48
	top_bar.offset_top = 26
	top_bar.offset_bottom = 52
	menu_root.add_child(top_bar)

	var top_l := Label.new()
	top_l.text = "OZON ПВЗ №404 · НОЧНАЯ СМЕНА"
	top_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_font(top_l, font_mono, 12)
	top_l.add_theme_color_override("font_color", Color(0.64, 0.72, 0.82))
	top_bar.add_child(top_l)

	var top_r := Label.new()
	top_r.text = "−18°C · 00:00 – 06:00 AM"
	_set_font(top_r, font_mono, 12)
	top_r.add_theme_color_override("font_color", Color(0.49, 0.83, 0.99, 0.85))
	top_bar.add_child(top_r)

	# Main left column (compact vertical rhythm so zero text ever overlaps bottom hint at 720p!)
	var col := VBoxContainer.new()
	col.position = Vector2(48, 56)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_theme_constant_override("separation", 3)
	menu_root.add_child(col)

	var accent := ColorRect.new()
	accent.color = Color(0.0, 0.357, 1.0)
	accent.custom_minimum_size = Vector2(60, 4)
	accent.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(accent)

	var sp_t := Control.new()
	sp_t.custom_minimum_size = Vector2(0, 4)
	col.add_child(sp_t)

	# 3-line Oswald display title matching exact colors
	var t1 := Label.new()
	t1.text = "ПЯТЬ НОЧЕЙ"
	_set_font(t1, font_oswald, 46)
	t1.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(t1)

	menu_title_lime = Label.new()
	menu_title_lime.text = "С ГОРШКОВЫМ"
	_set_font(menu_title_lime, font_oswald, 46)
	menu_title_lime.add_theme_color_override("font_color", Color(0.639, 0.902, 0.208))
	col.add_child(menu_title_lime)

	var t3_row := HBoxContainer.new()
	t3_row.add_theme_constant_override("separation", 10)
	col.add_child(t3_row)
	var t3a := Label.new()
	t3a.text = "НА"
	_set_font(t3a, font_oswald, 46)
	t3a.add_theme_color_override("font_color", Color.WHITE)
	t3_row.add_child(t3a)
	var t3b := Label.new()
	t3b.text = "OZON"
	_set_font(t3b, font_oswald, 46)
	t3b.add_theme_color_override("font_color", Color(0.184, 0.482, 1.0))
	t3_row.add_child(t3b)

	# Pulsing dot + live caption
	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 9)
	col.add_child(cap_row)
	menu_dot = ColorRect.new()
	menu_dot.color = Color(0.957, 0.247, 0.369)
	menu_dot.custom_minimum_size = Vector2(8, 8)
	menu_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap_row.add_child(menu_dot)
	menu_caption_lbl = Label.new()
	menu_caption_lbl.text = "ДЕД («РОССИЯ») · Вонь у стойки"
	_set_font(menu_caption_lbl, font_mono, 12)
	menu_caption_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.92))
	cap_row.add_child(menu_caption_lbl)

	menu_max_note_lbl = Label.new()
	menu_max_note_lbl.text = "7/20 пройдена · открыто приглашение во «Вкусно — и точка»"
	_set_font(menu_max_note_lbl, font_mono, 11)
	menu_max_note_lbl.add_theme_color_override("font_color", Color(0.99, 0.78, 0.22))
	menu_max_note_lbl.visible = false
	col.add_child(menu_max_note_lbl)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	col.add_child(sp)

	menu_new_btn = _make_menu_link("НОВАЯ ИГРА", Color.WHITE, 28, font_oswald)
	menu_new_btn.pressed.connect(_on_new_game_pressed)
	col.add_child(menu_new_btn)

	menu_continue_btn = _make_menu_link("ПРОДОЛЖИТЬ", Color(0.75, 0.96, 0.38), 23, font_oswald)
	menu_continue_btn.pressed.connect(func(): _start_night(int(SaveManager.progress.get("unlocked_night", 1))))
	col.add_child(menu_continue_btn)

	menu_custom_btn = _make_menu_link("СВОЯ НОЧЬ (0–20 ИИ)", Color(0.99, 0.78, 0.22), 20, font_oswald)
	menu_custom_btn.pressed.connect(_open_custom_modal)
	col.add_child(menu_custom_btn)

	menu_extras_btn = _make_menu_link("✦ ЭКСТРА", Color(0.84, 0.71, 0.99), 20, font_oswald)
	menu_extras_btn.pressed.connect(_open_extras_screen)
	col.add_child(menu_extras_btn)

	var sep := ColorRect.new()
	sep.color = Color(0.18, 0.24, 0.34, 0.85)
	sep.custom_minimum_size = Vector2(220, 1)
	sep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(sep)

	var settings_btn := _make_menu_link("НАСТРОЙКИ", Color(0.49, 0.83, 0.99), 17, font_oswald)
	settings_btn.pressed.connect(_open_settings_modal)
	col.add_child(settings_btn)

	# Compact single-line row for unlocked endings replay (prevents overflow onto bottom hint!)
	menu_endings_row = HBoxContainer.new()
	menu_endings_row.add_theme_constant_override("separation", 14)
	menu_endings_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(menu_endings_row)

	menu_ending_fired_btn = _make_menu_link("Чек 200 ₽", Color(0.72, 0.76, 0.82), 11, font_mono)
	menu_ending_fired_btn.pressed.connect(func():
		engine.trigger_ending("fired", true)
		_sync_phase_visibility()
	)
	menu_endings_row.add_child(menu_ending_fired_btn)

	menu_ending_vkusno_btn = _make_menu_link("7/20 «Вкусно»", Color(0.43, 0.91, 0.72), 11, font_mono)
	menu_ending_vkusno_btn.pressed.connect(func():
		engine.trigger_ending("vkusno", true)
		_sync_phase_visibility()
	)
	menu_endings_row.add_child(menu_ending_vkusno_btn)

	menu_ending_fire_btn = _make_menu_link("Пожар в ПВЗ", Color(0.98, 0.45, 0.30), 11, font_mono)
	menu_ending_fire_btn.pressed.connect(func():
		engine.trigger_ending("fire", true)
		_sync_phase_visibility()
	)
	menu_endings_row.add_child(menu_ending_fire_btn)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 18)
	util_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(util_row)

	menu_mute_btn = _make_menu_link("Звук: включён", Color(0.64, 0.70, 0.80), 11, font_mono)
	menu_mute_btn.pressed.connect(_toggle_mute)
	util_row.add_child(menu_mute_btn)

	var quit_btn := _make_menu_link("ВЫХОД", Color(0.58, 0.64, 0.72), 11, font_mono)
	quit_btn.pressed.connect(func(): get_tree().quit())
	util_row.add_child(quit_btn)

	var sp_n := Control.new()
	sp_n.custom_minimum_size = Vector2(0, 4)
	col.add_child(sp_n)

	menu_nights_row = HBoxContainer.new()
	menu_nights_row.add_theme_constant_override("separation", 6)
	menu_nights_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(menu_nights_row)

	# Bottom-left minimal hint (only mouse, E, R!)
	var hint_bottom := Label.new()
	hint_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_bottom.offset_left = 48
	hint_bottom.offset_right = -220
	hint_bottom.offset_top = -28
	hint_bottom.offset_bottom = -8
	hint_bottom.text = "Обзор: мышь · Стрелки по краям: склад / починка · Снизу: стол и камеры · Действие: E · Тумба: R"
	_set_font(hint_bottom, font_mono, 11)
	hint_bottom.add_theme_color_override("font_color", Color(0.58, 0.65, 0.75, 0.85))
	menu_root.add_child(hint_bottom)

	# Bottom-right 3 progression stars
	menu_stars_row = HBoxContainer.new()
	menu_stars_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu_stars_row.offset_left = -220
	menu_stars_row.offset_right = -44
	menu_stars_row.offset_top = -84
	menu_stars_row.offset_bottom = -20
	menu_stars_row.alignment = BoxContainer.ALIGNMENT_END
	menu_stars_row.add_theme_constant_override("separation", 10)
	menu_root.add_child(menu_stars_row)

func _refresh_menu_state() -> void:
	var unlocked: int = int(SaveManager.progress.get("unlocked_night", 1))
	var beaten: bool = bool(SaveManager.progress.get("game_beaten", false))
	var max_beaten: bool = bool(SaveManager.progress.get("max_night_beaten", false))
	var n7_beaten: bool = bool(SaveManager.progress.get("secret_night_7_beaten", false))
	var done: Array = SaveManager.progress.get("completed_nights", [])
	menu_continue_btn.visible = unlocked > 1 or done.size() > 0
	menu_continue_btn.text = "ПРОДОЛЖИТЬ   Ночь %d" % unlocked
	menu_custom_btn.visible = beaten
	menu_extras_btn.visible = beaten
	menu_max_note_lbl.visible = max_beaten
	menu_ending_fired_btn.visible = beaten
	menu_ending_vkusno_btn.visible = max_beaten
	menu_ending_fire_btn.visible = n7_beaten
	menu_endings_row.visible = beaten or max_beaten or n7_beaten
	menu_mute_btn.text = "Звук: выключен" if bool(SaveManager.settings.get("muted", false)) else "Звук: включён"

	for child in menu_nights_row.get_children():
		child.queue_free()
	if unlocked > 1 or beaten:
		for n in range(1, 6):
			var can_play: bool = n <= unlocked or beaten
			var is_done: bool = done.has(n)
			var nb: Button = _make_btn(
				"Ночь %d" % n,
				Color(0.04, 0.20, 0.13, 0.88) if is_done else Color(0.07, 0.10, 0.17, 0.88),
				Color(0.52, 0.96, 0.68) if is_done else Color.WHITE,
				Color(0.22, 0.72, 0.44, 0.65) if is_done else Color(0.28, 0.38, 0.54, 0.6),
				11,
				font_mono_bold
			)
			nb.disabled = not can_play
			var nn: int = n
			nb.pressed.connect(func(): _start_night(nn))
			menu_nights_row.add_child(nb)

	# 3 stars bottom-right (1: Night 5, 2: All 20, 3: Night 7)
	for child in menu_stars_row.get_children():
		child.queue_free()
	var star_specs: Array = [
		[beaten, Color(0.99, 0.82, 0.28)],
		[max_beaten, Color(0.45, 0.96, 0.68)],
		[n7_beaten, Color(0.99, 0.38, 0.24)],
	]
	for sp in star_specs:
		var earned: bool = bool(sp[0])
		if not earned:
			continue
		var st := Label.new()
		st.text = "★"
		_set_font(st, font_oswald, 46)
		st.add_theme_color_override("font_color", sp[1])
		st.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		st.add_theme_constant_override("shadow_offset_x", 0)
		st.add_theme_constant_override("shadow_offset_y", 3)
		menu_stars_row.add_child(st)

func _on_new_game_pressed() -> void:
	var has_save: bool = int(SaveManager.progress.get("unlocked_night", 1)) > 1 or (SaveManager.progress.get("completed_nights", []) as Array).size() > 0
	if has_save and confirm_new_timer <= 0.0:
		confirm_new_timer = 3.5
		menu_new_btn.text = "СТЕРЕТЬ ПРОГРЕСС? НАЖМИТЕ СНОВА"
		return
	SaveManager.reset_progress()
	confirm_new_timer = 0.0
	menu_new_btn.text = "НОВАЯ ИГРА"
	_clear_modal()
	extras_root.visible = false
	engine.start_intro_newspaper()
	_sync_phase_visibility()

# ------------------------------------------------------------------
# INTRO NEWSPAPER CUTSCENE (Industrial District new PVZ)
# ------------------------------------------------------------------
func _build_intro_newspaper_ui() -> void:
	intro_root = Control.new()
	intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_root.visible = false
	ui_layer.add_child(intro_root)

	var paper := PanelContainer.new()
	paper.set_anchors_preset(Control.PRESET_CENTER)
	paper.offset_left = -520
	paper.offset_right = 520
	paper.offset_top = -275
	paper.offset_bottom = 235
	paper.add_theme_stylebox_override("panel", _style_box(Color(0.90, 0.86, 0.75, 0.98), Color(0.24, 0.20, 0.15), 4, 3, 28, 22))
	intro_root.add_child(paper)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	paper.add_child(pv)

	var masthead := Label.new()
	masthead.text = "ГОРОДСКОЙ ВЕСТНИК  ·  ИНДУСТРИАЛЬНЫЙ РАЙОН  ·  №404"
	masthead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(masthead, font_mono_bold, 12)
	masthead.add_theme_color_override("font_color", Color(0.22, 0.18, 0.12))
	pv.add_child(masthead)

	var rule1 := ColorRect.new()
	rule1.color = Color(0.16, 0.13, 0.10)
	rule1.custom_minimum_size = Vector2(0, 3)
	pv.add_child(rule1)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 24)
	pv.add_child(cols)

	var art_v := VBoxContainer.new()
	art_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_v.add_theme_constant_override("separation", 12)
	cols.add_child(art_v)

	var headline := Label.new()
	headline.text = "В ИНДУСТРИАЛЬНОМ\nРАЙОНЕ ОТКРЫЛСЯ\nНОВЫЙ ПВЗ"
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(headline, font_oswald, 38)
	headline.add_theme_color_override("font_color", Color(0.08, 0.06, 0.05))
	art_v.add_child(headline)

	var sub_h := Label.new()
	sub_h.text = "Срочно требуются сотрудники на ночную смену (00:00 – 06:00)"
	sub_h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(sub_h, font_mono_bold, 12)
	sub_h.add_theme_color_override("font_color", Color(0.0, 0.30, 0.72))
	art_v.add_child(sub_h)

	var body_lbl := Label.new()
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.text = "На окраине Индустриального района распахнул двери круглосуточный пункт выдачи заказов OZON ПВЗ №404. Руководство ищет ответственного оператора на ночную смену.\n\nУсловия: тёплая форма, работа со сканером и складом, тихий район. Опыт не требуется.\n\nОплата сдельная — главное дожить до открытия смены в 06:00 утра."
	_set_font(body_lbl, font_rubik, 14)
	body_lbl.add_theme_color_override("font_color", Color(0.14, 0.11, 0.08))
	art_v.add_child(body_lbl)

	var ph_v := VBoxContainer.new()
	ph_v.custom_minimum_size = Vector2(460, 0)
	ph_v.add_theme_constant_override("separation", 8)
	cols.add_child(ph_v)

	var ph_frame := PanelContainer.new()
	ph_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ph_frame.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.06, 0.05), Color(0.18, 0.14, 0.10), 2, 2, 6, 6))
	ph_v.add_child(ph_frame)

	var ph_tex := TextureRect.new()
	ph_tex.texture = renderer.get_sprite("intro_pvz_new")
	ph_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ph_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ph_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ph_frame.add_child(ph_tex)

	var ph_cap := Label.new()
	ph_cap.text = "Новый пункт выдачи · Индустриальный район · 23:55"
	ph_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(ph_cap, font_mono, 11)
	ph_cap.add_theme_color_override("font_color", Color(0.28, 0.22, 0.16))
	ph_v.add_child(ph_cap)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -62
	row.offset_bottom = -16
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	intro_root.add_child(row)

	var start_b: Button = _make_btn("НАЧАТЬ СМЕНУ", Color(0.0, 0.36, 0.96), Color.WHITE, Color(0.55, 0.85, 1.0, 0.85), 16, font_oswald)
	start_b.custom_minimum_size = Vector2(240, 42)
	start_b.pressed.connect(func():
		engine.finish_intro_newspaper()
		_sync_phase_visibility()
	)
	row.add_child(start_b)

	var back_b: Button = _make_btn("В МЕНЮ", Color(0.08, 0.10, 0.16), Color(0.75, 0.82, 0.92), Color(0.32, 0.40, 0.54, 0.65), 13, font_mono_bold)
	back_b.custom_minimum_size = Vector2(130, 42)
	back_b.pressed.connect(func():
		engine.go_menu()
		_refresh_menu_state()
	)
	row.add_child(back_b)

# ------------------------------------------------------------------
# HUD (EXACT TOP-RIGHT CLOCK, SPEECH, PHONE TIP, EDGE ZONES)
# ------------------------------------------------------------------
func _build_hud_ui() -> void:
	hud_root = Control.new()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(hud_root)

	# Top-right clock box (matches original src/App.tsx!)
	var clock_panel := PanelContainer.new()
	clock_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_panel.offset_left = -196
	clock_panel.offset_right = -14
	clock_panel.offset_top = 12
	clock_panel.offset_bottom = 74
	clock_panel.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.035, 0.067, 0.92), Color(0.28, 0.35, 0.45), 8, 1, 12, 8))
	hud_root.add_child(clock_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	clock_panel.add_child(cv)
	hud_clock_lbl = Label.new()
	hud_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_set_font(hud_clock_lbl, font_mono_bold, 22)
	hud_clock_lbl.add_theme_color_override("font_color", Color.WHITE)
	cv.add_child(hud_clock_lbl)
	hud_night_lbl = Label.new()
	hud_night_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_set_font(hud_night_lbl, font_mono, 11)
	hud_night_lbl.add_theme_color_override("font_color", Color(0.58, 0.65, 0.76))
	cv.add_child(hud_night_lbl)

	# Top-right Pause & Mute buttons
	var top_btns := HBoxContainer.new()
	top_btns.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_btns.offset_left = -196
	top_btns.offset_right = -14
	top_btns.offset_top = 80
	top_btns.offset_bottom = 110
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 6)
	hud_root.add_child(top_btns)

	var pause_btn: Button = _make_btn("ПАУЗА [Esc]", Color(0.02, 0.035, 0.067, 0.92), Color(0.88, 0.92, 0.98), Color(0.28, 0.35, 0.45), 11, font_mono_bold)
	pause_btn.pressed.connect(func():
		engine.toggle_pause()
		_open_pause_modal_if_needed()
	)
	top_btns.add_child(pause_btn)

	# Top-left alerts strip
	hud_alerts_lbl = Label.new()
	hud_alerts_lbl.position = Vector2(18, 16)
	_set_font(hud_alerts_lbl, font_mono_bold, 13)
	hud_alerts_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.48))
	hud_root.add_child(hud_alerts_lbl)

	# Speech subtitle (top-center)
	speech_panel = PanelContainer.new()
	speech_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	speech_panel.offset_left = 260
	speech_panel.offset_right = -260
	speech_panel.offset_top = 14
	speech_panel.offset_bottom = 58
	speech_panel.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.035, 0.067, 0.94), Color(0.32, 0.42, 0.56), 8, 1, 14, 8))
	hud_root.add_child(speech_panel)
	speech_lbl = Label.new()
	speech_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(speech_lbl, font_rubik, 13)
	speech_lbl.add_theme_color_override("font_color", Color.WHITE)
	speech_panel.add_child(speech_lbl)

	# Phone tip card (top-right below buttons)
	tip_panel = PanelContainer.new()
	tip_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tip_panel.offset_left = -316
	tip_panel.offset_right = -14
	tip_panel.offset_top = 118
	tip_panel.add_theme_stylebox_override("panel", _style_box(Color(0.024, 0.047, 0.078, 0.96), Color(0.64, 0.9, 0.21, 0.55), 8, 1, 12, 10))
	hud_root.add_child(tip_panel)
	var tip_v := VBoxContainer.new()
	tip_v.add_theme_constant_override("separation", 6)
	tip_panel.add_child(tip_v)
	tip_title_lbl = Label.new()
	_set_font(tip_title_lbl, font_mono_bold, 11)
	tip_title_lbl.add_theme_color_override("font_color", Color(0.75, 0.95, 0.35))
	tip_v.add_child(tip_title_lbl)
	tip_body_lbl = Label.new()
	tip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(tip_body_lbl, font_rubik, 12)
	tip_body_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	tip_v.add_child(tip_body_lbl)
	var tip_close: Button = _make_btn("ПОНЯТНО", Color(0.0, 0.34, 0.9), Color.WHITE, Color(0.3, 0.6, 1.0), 11, font_mono_bold)
	tip_close.pressed.connect(func(): engine.dismiss_phone_tip())
	tip_v.add_child(tip_close)

	# Subtle edge alert strips visible when looking at center (remind player to pan left/right)
	wh_hint_strip = ColorRect.new()
	wh_hint_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh_hint_strip.color = Color(0.98, 0.76, 0.18, 0.85)
	wh_hint_strip.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	wh_hint_strip.offset_left = 0
	wh_hint_strip.offset_right = 5
	wh_hint_strip.offset_top = 150
	wh_hint_strip.offset_bottom = -110
	wh_hint_strip.visible = false
	hud_root.add_child(wh_hint_strip)

	rep_hint_strip = ColorRect.new()
	rep_hint_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rep_hint_strip.color = Color(0.96, 0.28, 0.34, 0.85)
	rep_hint_strip.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	rep_hint_strip.offset_left = -5
	rep_hint_strip.offset_right = 0
	rep_hint_strip.offset_top = 150
	rep_hint_strip.offset_bottom = -110
	rep_hint_strip.visible = false
	hud_root.add_child(rep_hint_strip)

	# FNaF-style translucent vertical double-chevron edge strips (appear only when panned near left/right edge!)
	warehouse_edge = ChevronEdge.new()
	warehouse_edge.direction = "left"
	warehouse_edge.edge_label = "СКЛАД"
	warehouse_edge.accent_color = Color(0.32, 0.82, 0.96)
	warehouse_edge.base_alpha = 0.28
	warehouse_edge.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	warehouse_edge.offset_left = 6
	warehouse_edge.offset_right = 62
	warehouse_edge.offset_top = 128
	warehouse_edge.offset_bottom = -78
	warehouse_edge.activated.connect(func(): engine.go_warehouse())
	hud_root.add_child(warehouse_edge)

	repair_edge = ChevronEdge.new()
	repair_edge.direction = "right"
	repair_edge.edge_label = "ПОЧИНКА"
	repair_edge.accent_color = Color(0.98, 0.76, 0.24)
	repair_edge.base_alpha = 0.28
	repair_edge.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	repair_edge.offset_left = -62
	repair_edge.offset_right = -6
	repair_edge.offset_top = 128
	repair_edge.offset_bottom = -78
	repair_edge.activated.connect(func(): engine.toggle_repair())
	hud_root.add_child(repair_edge)

	# Contextual action button centered cleanly above the symmetrical bottom edge bars
	action_btn = _make_btn("[E] ДЕЙСТВИЕ", Color(0.0, 0.34, 0.94, 0.92), Color.WHITE, Color(0.65, 0.94, 0.25, 0.8), 16, font_oswald)
	action_btn.anchor_left = 0.34
	action_btn.anchor_right = 0.66
	action_btn.anchor_top = 1.0
	action_btn.anchor_bottom = 1.0
	action_btn.offset_left = 0
	action_btn.offset_right = 0
	action_btn.offset_top = -98
	action_btn.offset_bottom = -52
	action_btn.button_down.connect(_on_action_btn_down)
	action_btn.button_up.connect(_on_action_btn_up)
	hud_root.add_child(action_btn)

	# Two 100% symmetrical, equal-width bottom FNaF chevron bars (Under desk left + Camera tablet right)
	dive_edge = ChevronEdge.new()
	dive_edge.direction = "down"
	dive_edge.edge_label = "ПОД СТОЛ"
	dive_edge.accent_color = Color(0.98, 0.76, 0.32)
	dive_edge.base_alpha = 0.30
	dive_edge.anchor_left = 0.08
	dive_edge.anchor_right = 0.48
	dive_edge.anchor_top = 1.0
	dive_edge.anchor_bottom = 1.0
	dive_edge.offset_left = 0
	dive_edge.offset_right = 0
	dive_edge.offset_top = -42
	dive_edge.offset_bottom = -6
	dive_edge.activated.connect(func(): engine.toggle_dive())
	hud_root.add_child(dive_edge)

	cam_edge = ChevronEdge.new()
	cam_edge.direction = "up"
	cam_edge.edge_label = "КАМЕРЫ"
	cam_edge.accent_color = Color(0.64, 0.90, 0.25)
	cam_edge.base_alpha = 0.30
	cam_edge.anchor_left = 0.52
	cam_edge.anchor_right = 0.92
	cam_edge.anchor_top = 1.0
	cam_edge.anchor_bottom = 1.0
	cam_edge.offset_left = 0
	cam_edge.offset_right = 0
	cam_edge.offset_top = -42
	cam_edge.offset_bottom = -6
	cam_edge.activated.connect(func():
		engine.toggle_cameras("cams")
		_cam_close_cd = 1.0
	)
	hud_root.add_child(cam_edge)

	# Subtle mouse-only corner quick pills for Vent & Gazyava (zero keybind text!)
	var quick_row := HBoxContainer.new()
	quick_row.set_anchors_preset(Control.PRESET_TOP_LEFT)
	quick_row.offset_left = 18
	quick_row.offset_top = 42
	quick_row.add_theme_constant_override("separation", 8)
	hud_root.add_child(quick_row)

	vent_btn = _make_btn("ВЫТЯЖКА", Color(0.04, 0.08, 0.14, 0.78), Color(0.75, 0.85, 0.96), Color(0.28, 0.42, 0.58, 0.55), 11, font_mono_bold)
	_attach_hover_latch(vent_btn, func(): engine.toggle_vent())
	quick_row.add_child(vent_btn)

	gazyava_btn = _make_btn("ГАЗЯВА (1)", Color(0.03, 0.16, 0.38, 0.82), Color(0.62, 0.90, 1.0), Color(0.22, 0.56, 0.95, 0.6), 11, font_mono_bold)
	gazyava_btn.pressed.connect(func():
		if _try_btn_cd("gazyava", 1.0):
			engine.use_gazyava()
	)
	quick_row.add_child(gazyava_btn)

# ------------------------------------------------------------------
# REPAIR MONITOR CONTROLS
# ------------------------------------------------------------------
func _build_repair_panel() -> void:
	repair_panel = VBoxContainer.new()
	repair_panel.set_anchors_preset(Control.PRESET_CENTER)
	repair_panel.offset_left = -330
	repair_panel.offset_right = 330
	repair_panel.offset_top = -140
	repair_panel.offset_bottom = 170
	repair_panel.add_theme_constant_override("separation", 12)
	repair_panel.visible = false
	ui_layer.add_child(repair_panel)

	repair_status_lbl = Label.new()
	repair_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(repair_status_lbl, font_mono_bold, 14)
	repair_status_lbl.add_theme_color_override("font_color", Color(0.86, 0.91, 0.98))
	repair_panel.add_child(repair_status_lbl)

	repair_cams_btn = _make_btn("ПЕРЕЗАГРУЗИТЬ КАМЕРЫ", Color(0.06, 0.12, 0.20), Color.WHITE, Color(0.32, 0.56, 0.92, 0.7), 14, font_mono_bold)
	repair_cams_btn.pressed.connect(func():
		if _try_btn_cd("repair_cams", 1.0):
			engine.start_reboot("cams")
	)
	repair_panel.add_child(repair_cams_btn)

	repair_vent_btn = _make_btn("ПЕРЕЗАГРУЗИТЬ ВЫТЯЖКУ", Color(0.06, 0.12, 0.20), Color.WHITE, Color(0.32, 0.56, 0.92, 0.7), 14, font_mono_bold)
	repair_vent_btn.pressed.connect(func():
		if _try_btn_cd("repair_vent", 1.0):
			engine.start_reboot("vent")
	)
	repair_panel.add_child(repair_vent_btn)

	repair_power_btn = _make_btn("ПЕРЕЗАГРУЗИТЬ ПИТАНИЕ", Color(0.06, 0.12, 0.20), Color.WHITE, Color(0.32, 0.56, 0.92, 0.7), 14, font_mono_bold)
	repair_power_btn.pressed.connect(func():
		if _try_btn_cd("repair_power", 1.0):
			engine.start_reboot("power")
	)
	repair_panel.add_child(repair_power_btn)

	repair_all_btn = _make_btn("ПЕРЕЗАГРУЗИТЬ ВСЁ", Color(0.22, 0.14, 0.04), Color(0.99, 0.82, 0.25), Color(0.94, 0.72, 0.15, 0.75), 14, font_mono_bold)
	repair_all_btn.pressed.connect(func():
		if _try_btn_cd("repair_all", 1.0):
			engine.start_reboot("all")
	)
	repair_panel.add_child(repair_all_btn)

	repair_close_btn = _make_btn("ЗАКРЫТЬ МОНИТОР", Color(0.22, 0.08, 0.10), Color.WHITE, Color(0.85, 0.28, 0.36, 0.7), 13, font_mono_bold)
	_attach_hover_latch(repair_close_btn, func(): engine.toggle_repair())
	repair_panel.add_child(repair_close_btn)

# ------------------------------------------------------------------
# FULL AUTHENTIC EXTRAS MENU (MATCHING src/components/ExtrasMenu.tsx)
# ------------------------------------------------------------------
func _build_extras_ui() -> void:
	extras_root = Control.new()
	extras_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extras_root.visible = false
	ui_layer.add_child(extras_root)

	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.016, 0.031)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extras_root.add_child(bg)

	var shell := VBoxContainer.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extras_root.add_child(shell)

	# Header
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _style_box(Color(0.016, 0.031, 0.063), Color(0.14, 0.18, 0.26), 0, 1, 28, 16))
	shell.add_child(hdr)
	var hh := HBoxContainer.new()
	hdr.add_child(hh)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(hv)
	var hsub := Label.new()
	hsub.text = "OZON ПВЗ №404 · АРХИВ"
	_set_font(hsub, font_mono_bold, 11)
	hsub.add_theme_color_override("font_color", Color(0.64, 0.9, 0.21))
	hv.add_child(hsub)
	var htitle := Label.new()
	htitle.text = "ЭКСТРА"
	_set_font(htitle, font_oswald, 34)
	htitle.add_theme_color_override("font_color", Color.WHITE)
	hv.add_child(htitle)
	var back_b: Button = _make_btn("← НАЗАД [Esc]", Color(0.07, 0.1, 0.15), Color.WHITE, Color(0.28, 0.34, 0.44), 12, font_mono_bold)
	back_b.pressed.connect(func():
		SoundEngine.cam_click()
		extras_root.visible = false
	)
	hh.add_child(back_b)

	# Body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	shell.add_child(body)

	# Left sidebar
	var side_p := PanelContainer.new()
	side_p.custom_minimum_size = Vector2(276, 0)
	side_p.add_theme_stylebox_override("panel", _style_box(Color(0.012, 0.024, 0.047), Color(0.14, 0.18, 0.26), 0, 1, 18, 18))
	body.add_child(side_p)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	side_p.add_child(sv)

	for t_item in [
		["characters", "ПЕРСОНАЖИ"],
		["screamers", "СКРИМЕРЫ"],
		["locations", "ЛОКАЦИИ"],
		["rewards", "НАГРАДЫ И ЧЕКИ"],
	]:
		var tid: String = str(t_item[0])
		var tb: Button = _make_btn(str(t_item[1]), Color(0.04, 0.06, 0.1), Color(0.82, 0.86, 0.92), Color(0.16, 0.22, 0.3), 16, font_oswald)
		tb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tb.pressed.connect(func():
			SoundEngine.cam_click()
			extras_tab = tid
			extras_scream_playing = false
			_refresh_extras_ui()
		)
		sv.add_child(tb)
		extras_tab_btns[tid] = tb

	var div := ColorRect.new()
	div.color = Color(0.14, 0.18, 0.26)
	div.custom_minimum_size = Vector2(0, 1)
	sv.add_child(div)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(scroll)
	extras_sidebar_sub = VBoxContainer.new()
	extras_sidebar_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extras_sidebar_sub.add_theme_constant_override("separation", 4)
	scroll.add_child(extras_sidebar_sub)

	# Right main area
	var main_p := MarginContainer.new()
	main_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_p.add_theme_constant_override("margin_left", 24)
	main_p.add_theme_constant_override("margin_right", 24)
	main_p.add_theme_constant_override("margin_top", 20)
	main_p.add_theme_constant_override("margin_bottom", 20)
	body.add_child(main_p)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 14)
	main_p.add_child(mv)

	extras_preview_wrap = PanelContainer.new()
	extras_preview_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(extras_preview_wrap as PanelContainer).add_theme_stylebox_override("panel", _style_box(Color(0.01, 0.018, 0.035), Color(0.18, 0.24, 0.34), 12, 2, 10, 10))
	mv.add_child(extras_preview_wrap)

	var prev_overlay := Control.new()
	prev_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	extras_preview_wrap.add_child(prev_overlay)

	extras_preview_tex = TextureRect.new()
	extras_preview_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extras_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	extras_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_overlay.add_child(extras_preview_tex)

	extras_replay_btn = _make_btn("▶ ПОВТОРИТЬ СКРИМЕР", Color(0.82, 0.14, 0.24), Color.WHITE, Color(1.0, 0.4, 0.5), 12, font_mono_bold)
	extras_replay_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	extras_replay_btn.offset_left = -210
	extras_replay_btn.offset_right = -12
	extras_replay_btn.offset_top = -46
	extras_replay_btn.offset_bottom = -10
	extras_replay_btn.pressed.connect(func():
		extras_scream_anim = 0.0
		extras_scream_playing = true
		SoundEngine.screamer(extras_scream_id)
	)
	prev_overlay.add_child(extras_replay_btn)

	extras_info_box = VBoxContainer.new()
	extras_info_box.add_theme_constant_override("separation", 6)
	mv.add_child(extras_info_box)

	extras_rewards_box = VBoxContainer.new()
	extras_rewards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	extras_rewards_box.add_theme_constant_override("separation", 14)
	mv.add_child(extras_rewards_box)

func _open_extras_screen() -> void:
	SoundEngine.cam_click()
	extras_root.visible = true
	_refresh_extras_ui()

func _refresh_extras_ui() -> void:
	for tid in extras_tab_btns.keys():
		var btn: Button = extras_tab_btns[tid]
		var act: bool = str(tid) == extras_tab
		btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.34, 0.06, 0.3) if act else Color(0.03, 0.05, 0.08), Color(0.64, 0.9, 0.21) if act else Color(0.16, 0.22, 0.3), 8, 1))
		btn.add_theme_color_override("font_color", Color(0.75, 0.95, 0.38) if act else Color(0.8, 0.85, 0.92))

	for c in extras_sidebar_sub.get_children():
		c.queue_free()
	for c in extras_info_box.get_children():
		c.queue_free()
	for c in extras_rewards_box.get_children():
		c.queue_free()

	var is_rewards: bool = extras_tab == "rewards"
	extras_preview_wrap.visible = not is_rewards
	extras_info_box.visible = not is_rewards
	extras_rewards_box.visible = is_rewards
	extras_replay_btn.visible = extras_tab == "screamers"

	if extras_tab == "characters":
		var sel: Dictionary = GameData.EXTRAS_CHARACTERS[0]
		for ch in GameData.EXTRAS_CHARACTERS:
			var cd: Dictionary = ch
			var cid: String = str(cd["id"])
			var active_c: bool = cid == extras_char_id
			if active_c:
				sel = cd
			var cb: Button = _make_btn(str(cd["name"]), Color(0.0, 0.36, 1.0, 0.28) if active_c else Color(0.04, 0.06, 0.09), Color(0.72, 0.88, 1.0) if active_c else Color(0.65, 0.72, 0.82), Color(0.0, 0.36, 1.0) if active_c else Color(0.12, 0.16, 0.22), 12, font_mono)
			cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			cb.pressed.connect(func():
				SoundEngine.cam_click()
				extras_char_id = cid
				_refresh_extras_ui()
			)
			extras_sidebar_sub.add_child(cb)

		_update_extras_preview_tex()
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style_box(Color(0.024, 0.047, 0.086), Color(0.18, 0.24, 0.34), 10, 1, 18, 14))
		extras_info_box.add_child(card)
		var ch_h := HBoxContainer.new()
		ch_h.add_theme_constant_override("separation", 16)
		card.add_child(ch_h)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch_h.add_child(lv)
		var nt := Label.new()
		nt.text = "%s  ·  %s  ·  Угроза: %s" % [str(sel["name"]), str(sel["tag"]), str(sel["danger"])]
		_set_font(nt, font_oswald, 22)
		nt.add_theme_color_override("font_color", Color.WHITE)
		lv.add_child(nt)
		var ds := Label.new()
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.text = str(sel["desc"])
		_set_font(ds, font_rubik, 13)
		ds.add_theme_color_override("font_color", Color(0.82, 0.87, 0.94))
		lv.add_child(ds)

		var mood_row := HBoxContainer.new()
		mood_row.add_theme_constant_override("separation", 8)
		mood_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ch_h.add_child(mood_row)
		for m_item in [["normal", "ОБЫЧНЫЙ"], ["angry", "УГРОЗА"], ["scream", "СКРИМЕР"]]:
			var mid: String = str(m_item[0])
			var is_m: bool = extras_char_mood == mid
			var mb: Button = _make_btn(str(m_item[1]), Color(0.64, 0.9, 0.21) if is_m else Color(0.08, 0.11, 0.16), Color(0.03, 0.05, 0.08) if is_m else Color(0.82, 0.86, 0.92), Color(0.64, 0.9, 0.21) if is_m else Color(0.28, 0.34, 0.44), 11, font_mono_bold)
			mb.pressed.connect(func():
				SoundEngine.cam_click()
				extras_char_mood = mid
				_refresh_extras_ui()
			)
			mood_row.add_child(mb)

	elif extras_tab == "screamers":
		for s in GameData.EXTRAS_SCREAMERS:
			var sd: Dictionary = s
			var sid: String = str(sd["id"])
			var active_s: bool = sid == extras_scream_id
			var sb_btn: Button = _make_btn("▶  %s" % str(sd["name"]), Color(0.32, 0.05, 0.09) if active_s else Color(0.04, 0.06, 0.09), sd["color"], Color(0.95, 0.28, 0.38) if active_s else Color(0.18, 0.22, 0.3), 12, font_mono)
			sb_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			sb_btn.pressed.connect(func():
				extras_scream_id = sid
				extras_scream_anim = 0.0
				extras_scream_playing = true
				SoundEngine.screamer(sid)
				_refresh_extras_ui()
			)
			extras_sidebar_sub.add_child(sb_btn)
		_update_extras_preview_tex()
		var sc_lbl := Label.new()
		sc_lbl.text = "Выберите любого противника слева, чтобы воспроизвести его оригинальный скример со звуком."
		_set_font(sc_lbl, font_rubik, 13)
		sc_lbl.add_theme_color_override("font_color", Color(0.8, 0.86, 0.94))
		extras_info_box.add_child(sc_lbl)

	elif extras_tab == "locations":
		var sel_l: Dictionary = GameData.EXTRAS_LOCATIONS[0]
		for loc in GameData.EXTRAS_LOCATIONS:
			var ld: Dictionary = loc
			var lid: String = str(ld["id"])
			var active_l: bool = lid == extras_loc_id
			if active_l:
				sel_l = ld
			var lb: Button = _make_btn(str(ld["name"]), Color(0.06, 0.22, 0.28) if active_l else Color(0.04, 0.06, 0.09), Color(0.65, 0.94, 0.99) if active_l else Color(0.65, 0.72, 0.82), Color(0.13, 0.83, 0.93) if active_l else Color(0.16, 0.22, 0.3), 12, font_mono)
			lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			lb.pressed.connect(func():
				SoundEngine.cam_click()
				extras_loc_id = lid
				_refresh_extras_ui()
			)
			extras_sidebar_sub.add_child(lb)
		_update_extras_preview_tex()
		var lcard := PanelContainer.new()
		lcard.add_theme_stylebox_override("panel", _style_box(Color(0.024, 0.047, 0.086), Color(0.18, 0.24, 0.34), 10, 1, 18, 14))
		extras_info_box.add_child(lcard)
		var lv2 := VBoxContainer.new()
		lcard.add_child(lv2)
		var ln_lbl := Label.new()
		ln_lbl.text = str(sel_l["name"])
		_set_font(ln_lbl, font_oswald, 22)
		ln_lbl.add_theme_color_override("font_color", Color(0.65, 0.94, 0.99))
		lv2.add_child(ln_lbl)
		var ld_lbl := Label.new()
		ld_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ld_lbl.text = str(sel_l["desc"])
		_set_font(ld_lbl, font_rubik, 13)
		ld_lbl.add_theme_color_override("font_color", Color(0.82, 0.87, 0.94))
		lv2.add_child(ld_lbl)

	elif extras_tab == "rewards":
		var stats_row := HBoxContainer.new()
		stats_row.add_theme_constant_override("separation", 12)
		extras_rewards_box.add_child(stats_row)
		var done_n: int = (SaveManager.progress.get("completed_nights", []) as Array).size()
		for st_item in [
			["НОЧЕЙ ПРОЙДЕНО", "%d / 5" % done_n, Color(0.75, 0.95, 0.38)],
			["РЕКОРД «СВОЯ НОЧЬ»", "%d / 140" % int(SaveManager.progress.get("best_custom_sum", 0)), Color(0.99, 0.8, 0.24)],
			["ВЫДАНО / ПОРАЖЕНИЙ", "%d / %d" % [int(SaveManager.progress.get("orders_served", 0)), int(SaveManager.progress.get("deaths", 0))], Color(0.49, 0.83, 0.99)],
		]:
			var scard := PanelContainer.new()
			scard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scard.add_theme_stylebox_override("panel", _style_box(Color(0.024, 0.047, 0.086), Color(0.18, 0.24, 0.34), 10, 1, 16, 14))
			var sv2 := VBoxContainer.new()
			scard.add_child(sv2)
			var k1 := Label.new()
			k1.text = str(st_item[0])
			_set_font(k1, font_mono, 11)
			k1.add_theme_color_override("font_color", Color(0.58, 0.65, 0.76))
			sv2.add_child(k1)
			var v1 := Label.new()
			v1.text = str(st_item[1])
			_set_font(v1, font_oswald, 30)
			v1.add_theme_color_override("font_color", st_item[2])
			sv2.add_child(v1)
			stats_row.add_child(scard)

		var stars_card := PanelContainer.new()
		stars_card.add_theme_stylebox_override("panel", _style_box(Color(0.024, 0.047, 0.086), Color(0.18, 0.24, 0.34), 10, 1, 20, 18))
		extras_rewards_box.add_child(stars_card)
		var stv := VBoxContainer.new()
		stv.add_theme_constant_override("separation", 14)
		stars_card.add_child(stv)
		var st_title := Label.new()
		st_title.text = "ЗВЁЗДЫ СМЕНЫ"
		_set_font(st_title, font_oswald, 22)
		st_title.add_theme_color_override("font_color", Color.WHITE)
		stv.add_child(st_title)

		var beaten: bool = bool(SaveManager.progress.get("game_beaten", false))
		var max_beaten: bool = bool(SaveManager.progress.get("max_night_beaten", false))
		var r1 := HBoxContainer.new()
		stv.add_child(r1)
		var r1l := Label.new()
		r1l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r1l.text = "%s 5 ночей на Ozon — Чек на 200 ₽ и увольнение" % ("★" if beaten else "☆")
		_set_font(r1l, font_rubik, 14)
		r1l.add_theme_color_override("font_color", Color(0.99, 0.82, 0.28) if beaten else Color(0.55, 0.62, 0.72))
		r1.add_child(r1l)
		var b_fired: Button = _make_btn("СМОТРЕТЬ ЧЕК", Color(0.32, 0.22, 0.06), Color(0.99, 0.86, 0.45), Color(0.95, 0.72, 0.18), 11, font_mono_bold)
		b_fired.pressed.connect(func():
			extras_root.visible = false
			engine.trigger_ending("fired", true)
			_sync_phase_visibility()
		)
		r1.add_child(b_fired)

		var r2 := HBoxContainer.new()
		stv.add_child(r2)
		var r2l := Label.new()
		r2l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2l.text = "%s Кошмар 7/20 — «Вкусно — и точка»: «Возвращайся, у нас избыток бургеров»" % ("★" if max_beaten else "☆")
		_set_font(r2l, font_rubik, 14)
		r2l.add_theme_color_override("font_color", Color(0.43, 0.91, 0.72) if max_beaten else Color(0.55, 0.62, 0.72))
		r2.add_child(r2l)
		var b_vk: Button = _make_btn("СМОТРЕТЬ ЧЕК", Color(0.05, 0.24, 0.15), Color(0.43, 0.91, 0.72), Color(0.2, 0.75, 0.48), 11, font_mono_bold)
		b_vk.pressed.connect(func():
			extras_root.visible = false
			engine.trigger_ending("vkusno", true)
			_sync_phase_visibility()
		)
		r2.add_child(b_vk)

func _update_extras_preview_tex() -> void:
	var key: String = "ded_typing"
	if extras_tab == "characters":
		var cid: String = extras_char_id
		var m: String = extras_char_mood
		if m == "scream" and cid != "gorshkov":
			key = "screamer_%s_0" % cid
		elif cid == "gorshkov":
			key = "gorshkov_scream" if m == "scream" else ("gorshkov_angry" if m == "angry" else "gorshkov_normal")
		elif cid == "ded":
			key = "ded_grimace" if m == "angry" else "ded_typing"
		elif cid == "carriers":
			key = "carriers_grimace" if m == "angry" else "carriers_searching"
		elif cid == "ussr":
			key = "ussr_angry" if m == "angry" else "ussr_idle"
		elif cid == "tumba":
			key = "tumba_grimace" if m == "angry" else "tumba_idle"
		elif cid == "mom":
			key = "mom_angry" if m == "angry" else "mom_idle"
		elif cid == "platon":
			key = "platon_grimace" if m == "angry" else "platon"
		elif cid == "cola":
			key = "cola_spirit" if m == "angry" else "cola_clean"
	elif extras_tab == "screamers":
		var fi: int = int(extras_scream_anim * 16.0) % 2 if extras_scream_playing else 0
		key = "screamer_%s_%d" % [extras_scream_id, fi]
	elif extras_tab == "locations":
		if extras_loc_id == "desk":
			key = "desk_room_bg"
		elif extras_loc_id == "warehouse":
			key = "warehouse_bg"
		elif extras_loc_id == "underDesk":
			key = "under_desk_bg"
		else:
			key = "cam4_street_bg"
	var tx: Texture2D = renderer.get_sprite(key)
	extras_preview_tex.texture = tx

# ------------------------------------------------------------------
# GAME OVER / VICTORY / ENDINGS
# ------------------------------------------------------------------
var end_tag_lbl: Label
var end_title_lbl: Label
var end_reason_lbl: Label
var end_next_btn: Button

func _build_end_ui() -> void:
	end_root = Control.new()
	end_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_root.visible = false
	ui_layer.add_child(end_root)

	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.90)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_root.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -140
	card.offset_bottom = 140
	card.add_theme_stylebox_override("panel", _style_box(Color(0.027, 0.051, 0.086), Color(0.28, 0.35, 0.45), 14, 1, 28, 28))
	end_root.add_child(card)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	end_tag_lbl = Label.new()
	end_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(end_tag_lbl, font_mono_bold, 12)
	v.add_child(end_tag_lbl)

	end_title_lbl = Label.new()
	end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(end_title_lbl, font_oswald, 34)
	end_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(end_title_lbl)

	end_reason_lbl = Label.new()
	end_reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(end_reason_lbl, font_rubik, 14)
	end_reason_lbl.add_theme_color_override("font_color", Color(0.8, 0.86, 0.94))
	v.add_child(end_reason_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)

	end_next_btn = _make_btn("СЛЕДУЮЩАЯ НОЧЬ", Color(0.64, 0.9, 0.21), Color(0.04, 0.06, 0.1), Color(0.75, 0.98, 0.35), 13, font_rubik)
	end_next_btn.pressed.connect(func(): _start_night(engine.night + 1))
	row.add_child(end_next_btn)

	var retry_btn: Button = _make_btn("ПОПРОБОВАТЬ СНОВА", Color(0.0, 0.357, 1.0), Color.WHITE, Color(0.32, 0.62, 1.0), 13, font_rubik)
	retry_btn.pressed.connect(func(): _start_night(engine.night, engine.last_custom_ai if engine.is_custom_night else {}))
	row.add_child(retry_btn)

	var menu_btn: Button = _make_btn("В МЕНЮ", Color(0.12, 0.16, 0.24), Color.WHITE, Color(0.38, 0.48, 0.62), 13, font_rubik)
	menu_btn.pressed.connect(func():
		engine.go_menu()
		_refresh_menu_state()
	)
	row.add_child(menu_btn)

var ending_title_lbl: Label
var ending_desc_lbl: Label

func _build_ending_ui() -> void:
	ending_root = Control.new()
	ending_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending_root.visible = false
	ui_layer.add_child(ending_root)

	ending_top_card = PanelContainer.new()
	ending_top_card.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ending_top_card.offset_left = 220
	ending_top_card.offset_right = -220
	ending_top_card.offset_top = 24
	ending_top_card.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.04, 0.08, 0.90), Color(0.95, 0.72, 0.18, 0.75), 14, 1, 22, 14))
	ending_root.add_child(ending_top_card)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	ending_top_card.add_child(v)

	ending_title_lbl = Label.new()
	ending_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(ending_title_lbl, font_oswald, 26)
	ending_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(ending_title_lbl)

	ending_desc_lbl = Label.new()
	ending_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(ending_desc_lbl, font_rubik, 13)
	ending_desc_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))
	v.add_child(ending_desc_lbl)

	# Newspaper fire ending clipping (Night 7 finale)
	ending_fire_panel = Control.new()
	ending_fire_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending_fire_panel.visible = false
	ending_root.add_child(ending_fire_panel)

	var paper := PanelContainer.new()
	paper.set_anchors_preset(Control.PRESET_CENTER)
	paper.offset_left = -520
	paper.offset_right = 520
	paper.offset_top = -275
	paper.offset_bottom = 245
	paper.add_theme_stylebox_override("panel", _style_box(Color(0.89, 0.84, 0.72, 0.98), Color(0.24, 0.19, 0.14), 4, 3, 28, 22))
	ending_fire_panel.add_child(paper)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	paper.add_child(pv)

	var masthead := Label.new()
	masthead.text = "ВЕСТНИК ГОРОДА  ·  ЭКСТРЕННЫЙ ВЫПУСК  ·  ДЕКАБРЬ 2024"
	masthead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(masthead, font_mono_bold, 12)
	masthead.add_theme_color_override("font_color", Color(0.26, 0.18, 0.12))
	pv.add_child(masthead)

	var rule1 := ColorRect.new()
	rule1.color = Color(0.18, 0.14, 0.10)
	rule1.custom_minimum_size = Vector2(0, 3)
	pv.add_child(rule1)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 24)
	pv.add_child(cols)

	# Left newspaper article column
	var art_v := VBoxContainer.new()
	art_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_v.add_theme_constant_override("separation", 12)
	cols.add_child(art_v)

	var headline := Label.new()
	headline.text = "ПУНКТ ВЫДАЧИ\nСГОРЕЛ ДОТЛА"
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(headline, font_oswald, 42)
	headline.add_theme_color_override("font_color", Color(0.08, 0.06, 0.05))
	art_v.add_child(headline)

	var sub_h := Label.new()
	sub_h.text = "Вместе со зданием сгорели все, кто находился внутри"
	sub_h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_font(sub_h, font_mono_bold, 13)
	sub_h.add_theme_color_override("font_color", Color(0.55, 0.12, 0.08))
	art_v.add_child(sub_h)

	var body_lbl := Label.new()
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.text = "Сегодня в 06:00 утра экстренные службы получили сообщение о сильном возгорании в круглосуточном пункте выдачи заказов OZON №404.\n\nПо предварительным данным, огонь мгновенно охватил стойку выдачи и складское помещение. Здание выгорело полностью — вместе со всеми, кто оставался внутри в ту ночь. Выживших не обнаружили.\n\nПричина пожара официально не установлена. Однако очевидцы уверяют: на единственном уцелевшем снимке с места происшествия в густом дыму стоит улыбающийся человек в зелёной форме сети «Вкусно — и точка»."
	_set_font(body_lbl, font_rubik, 14)
	body_lbl.add_theme_color_override("font_color", Color(0.14, 0.11, 0.08))
	art_v.add_child(body_lbl)

	# Right photo column
	var ph_v := VBoxContainer.new()
	ph_v.custom_minimum_size = Vector2(460, 0)
	ph_v.add_theme_constant_override("separation", 8)
	cols.add_child(ph_v)

	var ph_frame := PanelContainer.new()
	ph_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ph_frame.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.06, 0.05), Color(0.18, 0.14, 0.10), 2, 2, 6, 6))
	ph_v.add_child(ph_frame)

	var ph_tex := TextureRect.new()
	ph_tex.texture = renderer.get_sprite("ending_fire_pvz")
	ph_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ph_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ph_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ph_frame.add_child(ph_tex)

	var ph_cap := Label.new()
	ph_cap.text = "Фото очевидца с места пожара · ПВЗ №404 · 06:03"
	ph_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(ph_cap, font_mono, 11)
	ph_cap.add_theme_color_override("font_color", Color(0.28, 0.22, 0.16))
	ph_v.add_child(ph_cap)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -58
	row.offset_bottom = -16
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	ending_root.add_child(row)

	var restart_b: Button = _make_btn("С НОЧИ 1", Color(0.0, 0.34, 0.94), Color.WHITE, Color(0.35, 0.62, 1.0, 0.7), 13, font_mono_bold)
	restart_b.pressed.connect(func(): _start_night(1))
	row.add_child(restart_b)

	var back_b: Button = _make_btn("В ГЛАВНОЕ МЕНЮ", Color(0.06, 0.11, 0.18), Color(0.7, 0.95, 0.35), Color(0.45, 0.78, 0.28, 0.7), 13, font_mono_bold)
	back_b.pressed.connect(func():
		engine.go_menu()
		_refresh_menu_state()
	)
	row.add_child(back_b)

# ------------------------------------------------------------------
# MODALS (PAUSE / SETTINGS / CUSTOM NIGHT)
# ------------------------------------------------------------------
func _clear_modal() -> void:
	for c in modal_root.get_children():
		c.queue_free()
	modal_root.visible = false

func _modal_shell(title: String, width: float = 560.0) -> VBoxContainer:
	_clear_modal()
	modal_root.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -260
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.027, 0.047, 0.086), Color(0.28, 0.38, 0.52), 14, 2, 22, 18))
	modal_root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var h := HBoxContainer.new()
	v.add_child(h)
	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_font(lbl, font_oswald, 24)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	h.add_child(lbl)

	var close_b: Button = _make_btn("✕", Color(0.14, 0.16, 0.22), Color.WHITE, Color(0.35, 0.42, 0.55), 14, font_mono_bold)
	close_b.pressed.connect(_close_modal_resume)
	h.add_child(close_b)
	return v

func _close_modal_resume() -> void:
	_clear_modal()
	if engine.phase == "paused":
		engine.toggle_pause()

func _open_pause_modal_if_needed() -> void:
	if engine.phase != "paused":
		_clear_modal()
		return
	_clear_modal()
	modal_root.visible = true

	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.012, 0.024, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -240
	panel.offset_right = 240
	panel.offset_top = -225
	panel.offset_bottom = 225
	var p_sb := _style_box(Color(0.024, 0.036, 0.064, 0.97), Color(0.28, 0.38, 0.56, 0.72), 16, 1, 28, 22)
	p_sb.shadow_size = 24
	p_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	panel.add_theme_stylebox_override("panel", p_sb)
	modal_root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	# Top crimson/blue accent bar
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 0)
	v.add_child(acc_row)
	var acc_b := ColorRect.new()
	acc_b.color = Color(0.0, 0.38, 1.0, 0.9)
	acc_b.custom_minimum_size = Vector2(54, 4)
	acc_row.add_child(acc_b)
	var acc_r := ColorRect.new()
	acc_r.color = Color(0.92, 0.16, 0.34, 0.85)
	acc_r.custom_minimum_size = Vector2(28, 4)
	acc_row.add_child(acc_r)

	var hdr_row := HBoxContainer.new()
	v.add_child(hdr_row)
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 1)
	hdr_row.add_child(title_v)
	var ttl := Label.new()
	ttl.text = "ПАУЗА"
	_set_font(ttl, font_oswald, 38)
	ttl.add_theme_color_override("font_color", Color.WHITE)
	title_v.add_child(ttl)
	var night_sub: String = "СЕКРЕТНАЯ НОЧЬ 7 · ???" if engine.is_secret_night_7 else ("СВОЯ НОЧЬ (0–20 ИИ)" if engine.is_custom_night else "НОЧЬ %d ИЗ 5 · ПВЗ №404" % engine.night)
	var sub_l := Label.new()
	sub_l.text = night_sub
	_set_font(sub_l, font_mono, 11)
	sub_l.add_theme_color_override("font_color", Color(0.56, 0.72, 0.92))
	title_v.add_child(sub_l)

	var x_btn: Button = _make_btn("✕", Color(0.10, 0.14, 0.22), Color(0.84, 0.88, 0.95), Color(0.30, 0.40, 0.56, 0.65), 14, font_mono_bold)
	x_btn.custom_minimum_size = Vector2(38, 38)
	x_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x_btn.pressed.connect(_close_modal_resume)
	hdr_row.add_child(x_btn)

	# Live shift telemetry strip
	var stat_card := PanelContainer.new()
	stat_card.add_theme_stylebox_override("panel", _style_box(Color(0.012, 0.020, 0.036, 0.92), Color(0.18, 0.26, 0.38, 0.65), 10, 1, 14, 10))
	v.add_child(stat_card)
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 10)
	stat_card.add_child(stat_row)
	for st_item in [
		["ВРЕМЯ", engine.get_clock_text(), Color.WHITE],
		["ЗАРЯД", "%d%%" % int(engine.battery), Color(0.99, 0.78, 0.22)],
		["ВОНЬ", "%d%%" % int(engine.stink), Color(0.95, 0.32, 0.38) if engine.stink > 55.0 else Color(0.64, 0.90, 0.25)],
		["ХОЛОД", "%d%%" % int(engine.cold), Color(0.36, 0.85, 0.99)],
	]:
		var sv := VBoxContainer.new()
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.add_theme_constant_override("separation", 1)
		var sk := Label.new()
		sk.text = str(st_item[0])
		sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_set_font(sk, font_mono, 9)
		sk.add_theme_color_override("font_color", Color(0.54, 0.64, 0.78))
		sv.add_child(sk)
		var sval := Label.new()
		sval.text = str(st_item[1])
		sval.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_set_font(sval, font_mono_bold, 13)
		sval.add_theme_color_override("font_color", st_item[2])
		sv.add_child(sval)
		stat_row.add_child(sv)

	var r1: Button = _make_btn("▶   ПРОДОЛЖИТЬ", Color(0.52, 0.84, 0.20), Color(0.03, 0.06, 0.08), Color(0.70, 0.96, 0.36), 16, font_oswald)
	r1.custom_minimum_size = Vector2(0, 44)
	r1.pressed.connect(_close_modal_resume)
	v.add_child(r1)

	var r2: Button = _make_btn("↺   ПЕРЕЗАПУСТИТЬ НОЧЬ", Color(0.0, 0.32, 0.88), Color.WHITE, Color(0.35, 0.65, 1.0, 0.78), 15, font_oswald)
	r2.custom_minimum_size = Vector2(0, 42)
	r2.pressed.connect(func():
		_clear_modal()
		_start_night(engine.night, engine.last_custom_ai if engine.is_custom_night else {})
	)
	v.add_child(r2)

	var r3: Button = _make_btn("⚙   НАСТРОЙКИ", Color(0.08, 0.13, 0.22), Color(0.86, 0.92, 0.98), Color(0.30, 0.44, 0.64, 0.7), 15, font_oswald)
	r3.custom_minimum_size = Vector2(0, 42)
	r3.pressed.connect(_open_settings_modal)
	v.add_child(r3)

	var r4: Button = _make_btn("←   В ГЛАВНОЕ МЕНЮ", Color(0.24, 0.07, 0.10), Color(1.0, 0.88, 0.90), Color(0.86, 0.26, 0.36, 0.72), 15, font_oswald)
	r4.custom_minimum_size = Vector2(0, 42)
	r4.pressed.connect(func():
		_clear_modal()
		engine.go_menu()
		_refresh_menu_state()
	)
	v.add_child(r4)

	var esc_hint := Label.new()
	esc_hint.text = "Нажмите Esc, чтобы вернуться к смене"
	esc_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_font(esc_hint, font_mono, 10)
	esc_hint.add_theme_color_override("font_color", Color(0.48, 0.56, 0.68))
	v.add_child(esc_hint)

func _open_settings_modal() -> void:
	var v: VBoxContainer = _modal_shell("НАСТРОЙКИ", 560.0)

	# Fullscreen toggle
	var fs_cb := CheckButton.new()
	fs_cb.text = "Полный экран"
	_set_font(fs_cb, font_rubik, 14)
	fs_cb.button_pressed = bool(SaveManager.settings.get("fullscreen", false))
	fs_cb.toggled.connect(func(on):
		SaveManager.settings["fullscreen"] = on
		_apply_fullscreen_setting()
		SaveManager.save_all()
	)
	v.add_child(fs_cb)

	# Difficulty selector
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	v.add_child(diff_row)
	var dl := Label.new()
	dl.text = "Сложность:"
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_font(dl, font_rubik, 14)
	diff_row.add_child(dl)
	for d_item in [["easy", "Легко"], ["normal", "Обычная"], ["hard", "Сложно"]]:
		var did: String = str(d_item[0])
		var active_d: bool = str(SaveManager.settings.get("difficulty", "normal")) == did
		var db: Button = _make_btn(str(d_item[1]), Color(0.0, 0.34, 0.94) if active_d else Color(0.06, 0.10, 0.16), Color.WHITE, Color(0.42, 0.70, 1.0, 0.8) if active_d else Color(0.24, 0.34, 0.48, 0.55), 12, font_mono_bold)
		db.pressed.connect(func():
			SaveManager.settings["difficulty"] = did
			SaveManager.save_all()
			_open_settings_modal()
		)
		diff_row.add_child(db)

	var vol_lbl := Label.new()
	vol_lbl.text = "Общая громкость: %d%%" % int(float(SaveManager.settings.get("volume", 0.85)) * 100.0)
	_set_font(vol_lbl, font_mono, 12)
	v.add_child(vol_lbl)
	var vol_sl := HSlider.new()
	vol_sl.min_value = 0.0
	vol_sl.max_value = 1.0
	vol_sl.step = 0.05
	vol_sl.value = float(SaveManager.settings.get("volume", 0.85))
	vol_sl.value_changed.connect(func(val):
		SaveManager.settings["volume"] = val
		vol_lbl.text = "Общая громкость: %d%%" % int(val * 100.0)
		SoundEngine.apply_volume(bool(SaveManager.settings["muted"]), val, float(SaveManager.settings.get("ambient_volume", 0.85)))
		SaveManager.save_all()
	)
	v.add_child(vol_sl)

	var amb_lbl := Label.new()
	amb_lbl.text = "Эмбиент и шорохи: %d%%" % int(float(SaveManager.settings.get("ambient_volume", 0.85)) * 100.0)
	_set_font(amb_lbl, font_mono, 12)
	v.add_child(amb_lbl)
	var amb_sl := HSlider.new()
	amb_sl.min_value = 0.0
	amb_sl.max_value = 1.0
	amb_sl.step = 0.05
	amb_sl.value = float(SaveManager.settings.get("ambient_volume", 0.85))
	amb_sl.value_changed.connect(func(val):
		SaveManager.settings["ambient_volume"] = val
		amb_lbl.text = "Эмбиент и шорохи: %d%%" % int(val * 100.0)
		SoundEngine.apply_volume(bool(SaveManager.settings["muted"]), float(SaveManager.settings["volume"]), val)
		SaveManager.save_all()
	)
	v.add_child(amb_sl)

	var br_lbl := Label.new()
	br_lbl.text = "Яркость: %d%%" % int(float(SaveManager.settings.get("brightness", 1.0)) * 100.0)
	_set_font(br_lbl, font_mono, 12)
	v.add_child(br_lbl)
	var br_sl := HSlider.new()
	br_sl.min_value = 0.75
	br_sl.max_value = 1.45
	br_sl.step = 0.05
	br_sl.value = float(SaveManager.settings.get("brightness", 1.0))
	br_sl.value_changed.connect(func(val):
		SaveManager.settings["brightness"] = val
		br_lbl.text = "Яркость: %d%%" % int(val * 100.0)
		SaveManager.save_all()
	)
	v.add_child(br_sl)

	var ms_lbl := Label.new()
	ms_lbl.text = "Чувствительность мыши: %d%%" % int(float(SaveManager.settings.get("mouse_sens", 1.0)) * 100.0)
	_set_font(ms_lbl, font_mono, 12)
	v.add_child(ms_lbl)
	var ms_sl := HSlider.new()
	ms_sl.min_value = 0.5
	ms_sl.max_value = 1.8
	ms_sl.step = 0.05
	ms_sl.value = float(SaveManager.settings.get("mouse_sens", 1.0))
	ms_sl.value_changed.connect(func(val):
		SaveManager.settings["mouse_sens"] = val
		ms_lbl.text = "Чувствительность мыши: %d%%" % int(val * 100.0)
		SaveManager.save_all()
	)
	v.add_child(ms_sl)

	for item in [
		{"key": "muted", "label": "Выключить звук"},
		{"key": "shake", "label": "Тряска экрана при скримере"},
		{"key": "hints", "label": "Памятка в начале смены"},
		{"key": "mouse_pan", "label": "Поворот обзора мышью"},
	]:
		var cb := CheckButton.new()
		cb.text = str(item["label"])
		_set_font(cb, font_rubik, 13)
		cb.button_pressed = bool(SaveManager.settings.get(str(item["key"]), true))
		var key_name: String = str(item["key"])
		cb.toggled.connect(func(on):
			SaveManager.settings[key_name] = on
			if key_name == "muted":
				SoundEngine.apply_volume(on, float(SaveManager.settings["volume"]), float(SaveManager.settings.get("ambient_volume", 0.85)))
				_refresh_menu_state()
			SaveManager.save_all()
		)
		v.add_child(cb)

	var fx_names: Array = ["Выкл", "Слабый", "Сильный"]
	var cur_fx: int = clampi(int(SaveManager.settings.get("fx", 1)), 0, 2)
	var fx_btn: Button = _make_btn("ЭЛТ-фильтр: %s" % str(fx_names[cur_fx]), Color(0.08, 0.13, 0.21), Color.WHITE, Color(0.28, 0.38, 0.54, 0.6), 12, font_mono_bold)
	fx_btn.pressed.connect(func():
		var nxt: int = (int(SaveManager.settings.get("fx", 1)) + 1) % 3
		SaveManager.settings["fx"] = nxt
		fx_btn.text = "ЭЛТ-фильтр: %s" % str(fx_names[nxt])
		_apply_fx_setting()
		SaveManager.save_all()
	)
	v.add_child(fx_btn)

	var ok_b: Button = _make_btn("ГОТОВО", Color(0.0, 0.34, 0.94), Color.WHITE, Color(0.32, 0.62, 1.0, 0.75), 13, font_mono_bold)
	ok_b.pressed.connect(_close_modal_resume)
	v.add_child(ok_b)

func _open_custom_modal() -> void:
	var v: VBoxContainer = _modal_shell("СВОЯ НОЧЬ (0–20 ИИ)", 640.0)
	var pre_row := HBoxContainer.new()
	pre_row.add_theme_constant_override("separation", 8)
	v.add_child(pre_row)
	for pr in GameData.CUSTOM_PRESETS:
		var pb: Button = _make_btn(str(pr["label"]), Color(0.12, 0.16, 0.26), Color(0.99, 0.8, 0.24), Color(0.6, 0.5, 0.2), 11, font_mono_bold)
		var pai: Dictionary = pr["ai"]
		pb.pressed.connect(func():
			custom_ai_draft = GameData.copy_ai(pai)
			_open_custom_modal()
		)
		pre_row.add_child(pb)

	var sum_lbl := Label.new()
	sum_lbl.text = "Сумма уровней ИИ: %d / 140" % GameData.ai_sum(custom_ai_draft)
	_set_font(sum_lbl, font_mono_bold, 12)
	sum_lbl.add_theme_color_override("font_color", Color(0.99, 0.8, 0.24))
	v.add_child(sum_lbl)

	for meta in GameData.AI_META:
		var k: String = str(meta["key"])
		var row := HBoxContainer.new()
		v.add_child(row)
		var nl := Label.new()
		nl.text = "%s (%d)" % [str(meta["label"]), int(custom_ai_draft.get(k, 0))]
		nl.custom_minimum_size = Vector2(250, 0)
		_set_font(nl, font_mono, 12)
		nl.add_theme_color_override("font_color", meta["color"])
		row.add_child(nl)
		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 20
		sl.step = 1
		sl.value = int(custom_ai_draft.get(k, 0))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key_copy: String = k
		var lbl_text: String = str(meta["label"])
		sl.value_changed.connect(func(val):
			custom_ai_draft[key_copy] = int(val)
			nl.text = "%s (%d)" % [lbl_text, int(val)]
			sum_lbl.text = "Сумма уровней ИИ: %d / 140" % GameData.ai_sum(custom_ai_draft)
		)
		row.add_child(sl)

	var go_b: Button = _make_btn("НАЧАТЬ СВОЮ НОЧЬ", Color(0.95, 0.65, 0.12), Color(0.05, 0.05, 0.08), Color(1.0, 0.82, 0.28), 16, font_oswald)
	go_b.pressed.connect(func():
		_clear_modal()
		if GameData.is_special_combo(custom_ai_draft):
			extras_root.visible = false
			engine.start_secret_intro()
			_sync_phase_visibility()
		else:
			_start_night(4, custom_ai_draft)
	)
	v.add_child(go_b)

# ------------------------------------------------------------------
# INPUT / LOOP
# ------------------------------------------------------------------
func _start_night(n: int, custom_ai: Dictionary = {}) -> void:
	_clear_modal()
	extras_root.visible = false
	engine.start_night(n, custom_ai)
	_sync_phase_visibility()

func _toggle_mute() -> void:
	var next_m: bool = not bool(SaveManager.settings.get("muted", false))
	SaveManager.settings["muted"] = next_m
	SoundEngine.apply_volume(next_m, float(SaveManager.settings.get("volume", 0.85)), float(SaveManager.settings.get("ambient_volume", 0.85)))
	SaveManager.save_all()
	_refresh_menu_state()

func _apply_fullscreen_setting() -> void:
	var want_fs: bool = bool(SaveManager.settings.get("fullscreen", false))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED)

func _apply_fx_setting() -> void:
	var fx_lvl: int = clampi(int(SaveManager.settings.get("fx", 1)), 0, 2)
	crt_rect.visible = fx_lvl > 0
	crt_rect.modulate.a = 0.55 if fx_lvl == 1 else 1.0

func _on_action_btn_down() -> void:
	if engine.location == "warehouse":
		if _try_btn_cd("action", 1.0):
			engine.take_warehouse_order()
		return
	var mode: String = engine.get_action_mode()
	if mode == "carryTumba":
		engine.holding_tumba = true
	elif mode == "needWarehouse":
		return
	elif _try_btn_cd("action", 1.0):
		engine.do_interact()

func _on_action_btn_up() -> void:
	engine.holding_tumba = false

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		engine.mouse_x = event.position.x
		engine.mouse_y = event.position.y
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		engine.mouse_down = event.pressed
		if event.pressed and engine.phase == "playing":
			if engine.cameras_open:
				renderer.handle_camera_click(event.position)
			else:
				engine.handle_world_click(event.position)
	elif event is InputEventKey:
		var kc: int = event.keycode
		# Only E (interact), R (hold Tumba), and Escape (pause/close) — all other keybinds removed!
		if kc == KEY_R:
			engine.holding_tumba = event.pressed and engine.phase == "playing"
			return
		if not event.pressed or event.echo:
			return
		if kc == KEY_ESCAPE:
			if extras_root.visible:
				extras_root.visible = false
				return
			if engine.phase == "intro_newspaper":
				engine.go_menu()
				_refresh_menu_state()
				return
			if modal_root.visible:
				_close_modal_resume()
				return
			if engine.phase == "playing" or engine.phase == "paused":
				engine.toggle_pause()
				_open_pause_modal_if_needed()
			return
		if engine.phase == "intro_newspaper" and kc == KEY_E:
			engine.finish_intro_newspaper()
			_sync_phase_visibility()
			return
		if engine.phase != "playing":
			return
		if kc == KEY_E:
			if engine.location == "warehouse":
				engine.take_warehouse_order()
			else:
				engine.do_interact()

func _process(delta: float) -> void:
	engine.set_viewport(size.x, size.y)
	engine.update(delta)
	_flicker_t += delta

	# Tick button hover-latches, 1s gameplay cooldowns & camera-tablet close hover-latch
	for ck in _btn_cds.keys():
		var left: float = float(_btn_cds[ck])
		if left > 0.0:
			_btn_cds[ck] = maxf(0.0, left - delta)

	for st_obj in _btn_latches:
		var st: Dictionary = st_obj
		var b_ref: Button = st.get("btn", null) as Button
		if float(st["cd"]) > 0.0:
			st["cd"] = maxf(0.0, float(st["cd"]) - delta)
			if b_ref != null:
				b_ref.modulate.a = 0.45
		elif b_ref != null:
			b_ref.modulate.a = 1.0
		if float(st["rearm"]) > 0.0:
			st["rearm"] = float(st["rearm"]) - delta
			if float(st["rearm"]) <= 0.0 and not bool(st["hovered"]):
				st["armed"] = true

	if _cam_close_cd > 0.0:
		_cam_close_cd = maxf(0.0, _cam_close_cd - delta)
	if engine.phase == "playing" and engine.cameras_open:
		var cr: Rect2 = renderer.get_cam_close_rect()
		var inside: bool = cr.size.x > 0.0 and cr.has_point(Vector2(engine.mouse_x, engine.mouse_y))
		if inside and not _cam_close_hovered:
			_cam_close_hovered = true
			_cam_close_rearm = 0.0
			if _cam_close_armed and _cam_close_cd <= 0.0:
				_cam_close_armed = false
				_cam_close_cd = 1.0
				engine.toggle_cameras("cams")
				cam_edge.trigger_cooldown(1.0)
		elif not inside and _cam_close_hovered:
			_cam_close_hovered = false
			_cam_close_rearm = 0.16
		if _cam_close_rearm > 0.0:
			_cam_close_rearm -= delta
			if _cam_close_rearm <= 0.0 and not _cam_close_hovered:
				_cam_close_armed = true
	else:
		_cam_close_hovered = false
		_cam_close_armed = true

	if menu_root.visible and menu_title_lime != null:
		var m_ph: float = fmod(_flicker_t, 4.8)
		var op: float = 1.0
		if m_ph > 4.65 and m_ph < 4.70:
			op = 0.68
		elif m_ph > 4.74 and m_ph < 4.79:
			op = 0.56
		if engine.menu_twitch_dur > 0.0:
			op = 0.72 + randf() * 0.28
			menu_title_lime.position.x = _menu_base_lime_x + (randf() - 0.5) * 6.0
		else:
			menu_title_lime.position.x = lerpf(menu_title_lime.position.x, _menu_base_lime_x, clampf(delta * 16.0, 0.0, 1.0))
		menu_title_lime.modulate.a = op
		if menu_dot != null:
			menu_dot.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_flicker_t * 5.2))

	if extras_root.visible and extras_tab == "screamers" and extras_scream_playing:
		extras_scream_anim += delta
		if extras_scream_anim >= 1.45:
			extras_scream_playing = false
		_update_extras_preview_tex()

	if confirm_new_timer > 0.0:
		confirm_new_timer = maxf(0.0, confirm_new_timer - delta)
		if confirm_new_timer <= 0.0:
			menu_new_btn.text = "НОВАЯ ИГРА"

	if engine.phase != _last_phase:
		_last_phase = engine.phase
		_sync_phase_visibility()

	if engine.phase == "menu":
		menu_caption_lbl.text = engine.get_menu_caption()
	elif engine.phase == "playing":
		_update_hud()

func _sync_phase_visibility() -> void:
	var p: String = engine.phase
	menu_root.visible = p == "menu"
	intro_root.visible = p == "intro_newspaper"
	hud_root.visible = p == "playing" or p == "paused"
	end_root.visible = p == "gameover" or p == "victory"
	ending_root.visible = p == "ending"
	if p == "playing":
		if warehouse_edge != null:
			warehouse_edge.reset_latch()
		if repair_edge != null:
			repair_edge.reset_latch()
		if dive_edge != null:
			dive_edge.reset_latch()
		if cam_edge != null:
			cam_edge.reset_latch()
	if p != "playing":
		repair_panel.visible = false
		if flash_mask_rect != null:
			flash_mask_rect.visible = false
	if p == "gameover" or p == "victory":
		end_tag_lbl.text = "06:00 AM · Смена закрыта" if engine.end_victory else "Смена провалена"
		end_tag_lbl.add_theme_color_override("font_color", Color(0.3, 0.92, 0.55) if engine.end_victory else Color(0.98, 0.35, 0.42))
		end_title_lbl.text = engine.end_title
		end_reason_lbl.text = engine.end_reason
		end_next_btn.visible = engine.end_victory and not engine.is_custom_night and engine.night < 5
	elif p == "ending":
		var is_fire: bool = engine.ending_type == "fire"
		ending_top_card.visible = not is_fire
		ending_fire_panel.visible = is_fire
		if engine.ending_type == "vkusno":
			ending_title_lbl.text = "Секретная концовка 7/20 · «Вкусно — и точка»"
			ending_desc_lbl.text = "Вы прошли максимальную сложность 7/20 и получили приглашение в тёплый зал!"
		elif engine.ending_type == "fired":
			ending_title_lbl.text = "Финал 5-й ночи · Приказ об увольнении"
			ending_desc_lbl.text = "За все 5 ночей не принято ни одной перевозки. Выплата: 200 ₽ на газяву и кирики."

func _update_hud() -> void:
	hud_clock_lbl.text = engine.get_clock_text()
	hud_night_lbl.text = ("НОЧЬ 7 · ??? · " if engine.is_secret_night_7 else ("СВОЯ НОЧЬ · " if engine.is_custom_night else "НОЧЬ %d · " % engine.night)) + "БАТ %d%%" % int(engine.battery)

	var alerts: Array = engine.get_alerts()
	var lines: Array = []
	for a in alerts:
		lines.append(str(a["label"]))
	hud_alerts_lbl.text = " · ".join(lines)

	if engine.phone_tip.size() > 0 and not bool(engine.phone_tip["dismissed"]):
		tip_panel.visible = true
		tip_title_lbl.text = str(engine.phone_tip["title"])
		var tip_lines: Array = engine.phone_tip["lines"]
		tip_body_lbl.text = "\n".join(tip_lines)
	else:
		tip_panel.visible = false

	if engine.speech_timer > 0.0 and engine.speech_text != "":
		speech_panel.visible = true
		speech_lbl.text = "%s: «%s»" % [engine.speech_speaker, engine.speech_text]
	else:
		speech_panel.visible = false

	var mode: String = engine.get_action_mode()
	var mode_labels: Dictionary = {
		"scanDed": "[E] ПИКНУТЬ QR (ДЕД)",
		"giveDed": "[E] ВЫДАТЬ ЗАКАЗ ДЕДУ",
		"scanUssr": "[E] ПИКНУТЬ QR (СССР)",
		"giveUssr": "[E] ВЫДАТЬ ПО ГОСТУ",
		"scanMom": "[E] ПИКНУТЬ QR (МАМА)",
		"giveMom": "[E] ВЫДАТЬ ВЕЩЬ (%d/%d)" % [int(engine.mom["items_given"]), int(engine.mom["items_total"])],
		"scanTumba": "[E] ПИКНУТЬ ТУМБУ",
		"carryTumba": "УДЕРЖИВАЙТЕ [R] (%d%%)" % int(float(engine.tumba["carry_progress"]) * 100.0),
		"needWarehouse": "← ВЛЕВО НА СКЛАД (МЫШЬЮ)",
	}
	var act_cooling: bool = float(_btn_cds.get("action", 0.0)) > 0.0
	if mode != "none" and mode_labels.has(mode) and not engine.cameras_open and not engine.repair_open:
		action_btn.visible = true
		action_btn.text = str(mode_labels[mode])
		action_btn.disabled = (mode == "needWarehouse") or (mode != "carryTumba" and act_cooling)
	elif engine.location == "warehouse" and engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"]):
		action_btn.visible = true
		action_btn.text = "[E] ВЗЯТЬ #%s (%s)" % [str(engine.active_order["code"]), str(GameData.SHELF_LABELS[int(engine.active_order["shelf_index"])])]
		action_btn.disabled = act_cooling
	else:
		action_btn.visible = false

	var any_err: bool = bool(engine.sys_error["cams"]) or bool(engine.sys_error["vent"]) or bool(engine.sys_error["power"])
	var need_wh: bool = engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"])
	var pulse_strip: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_flicker_t * 7.5))

	# Show warehouse button ONLY when panned almost all the way left (or already inside warehouse)
	var show_wh_edge: bool = not engine.cameras_open and not engine.repair_open and (engine.location == "warehouse" or (engine.location == "desk" and engine.view_yaw <= -0.78))
	warehouse_edge.visible = show_wh_edge
	warehouse_edge.direction = "right" if engine.location == "warehouse" else "left"
	warehouse_edge.edge_label = "В ЗАЛ" if engine.location == "warehouse" else "СКЛАД"
	warehouse_edge.alert_pulse = need_wh and engine.location == "desk"

	wh_hint_strip.visible = (engine.location == "desk" and not engine.cameras_open and not engine.repair_open and not show_wh_edge and need_wh)
	wh_hint_strip.modulate.a = pulse_strip

	# Show repair button ONLY when panned almost all the way right (or repair monitor is open)
	var show_rep_edge: bool = engine.location == "desk" and not engine.cameras_open and engine.sys_rebooting == "" and (engine.repair_open or engine.view_yaw >= 0.78)
	repair_edge.visible = show_rep_edge
	repair_edge.direction = "left" if engine.repair_open else "right"
	repair_edge.edge_label = "ЗАКР." if engine.repair_open else "ПОЧИНКА"
	repair_edge.alert_pulse = any_err and not engine.repair_open

	rep_hint_strip.visible = (engine.location == "desk" and not engine.cameras_open and not engine.repair_open and not show_rep_edge and any_err)
	rep_hint_strip.modulate.a = pulse_strip

	dive_edge.visible = not engine.cameras_open and not engine.repair_open and engine.sys_rebooting == ""
	dive_edge.direction = "up" if engine.location == "underDesk" else "down"
	dive_edge.edge_label = "К СТОЛУ" if engine.location == "underDesk" else "ПОД СТОЛ"
	dive_edge.alert_pulse = (engine.carriers["state"] == "atDesk" and engine.location != "underDesk")

	cam_edge.visible = engine.location == "desk" and not engine.repair_open
	cam_edge.direction = "down" if engine.cameras_open else "up"
	cam_edge.edge_label = "ЗАКРЫТЬ КАМЕРЫ" if engine.cameras_open else "КАМЕРЫ"
	cam_edge.disabled_state = engine.sys_rebooting != ""

	# True radial flashlight darkness mask shader over under-desk view (+ faint upper slit leg silhouette reveal)
	if flash_mask_rect != null:
		var in_under: bool = engine.phase == "playing" and engine.location == "underDesk" and engine.dive_progress > 0.45
		flash_mask_rect.visible = in_under
		if in_under and flash_mask_rect.material is ShaderMaterial:
			var sm: ShaderMaterial = flash_mask_rect.material as ShaderMaterial
			var carriers_desk: bool = engine.carriers["state"] == "atDesk"
			var has_vis: bool = (
				carriers_desk
				or (engine.ded["state"] not in ["away", "leaving"])
				or (engine.ussr["state"] not in ["away", "leaving"])
				or (engine.tumba["state"] not in ["away", "leaving"])
				or engine.mom["state"] == "angry"
			)
			sm.set_shader_parameter("viewport_size", Vector2(engine.viewport_w, engine.viewport_h))
			sm.set_shader_parameter("mouse_pos", Vector2(engine.mouse_x, engine.mouse_y))
			sm.set_shader_parameter("radius_px", minf(engine.viewport_w, engine.viewport_h) * 0.24)
			sm.set_shader_parameter("flash_on", 1.0 if engine.flashlight_on else 0.0)
			sm.set_shader_parameter("slit_has_visitor", 1.0 if has_vis else 0.0)
			sm.set_shader_parameter("slit_glow_x", 0.5 + sin(_flicker_t * 2.7) * 0.16)
			sm.set_shader_parameter("slit_glow_a", 1.0 if carriers_desk else 0.0)

	vent_btn.visible = engine.location == "desk" and not engine.cameras_open and not engine.repair_open
	vent_btn.text = "ВЫТЯЖКА: СБОЙ" if bool(engine.sys_error["vent"]) else ("ВЫТЯЖКА: ВКЛ" if engine.vent_on else "ВЫТЯЖКА")
	gazyava_btn.visible = engine.location == "desk" and not engine.cameras_open and not engine.repair_open and engine.gazyava_charges > 0
	gazyava_btn.text = "ГАЗЯВА (%d)" % engine.gazyava_charges
	gazyava_btn.disabled = float(_btn_cds.get("gazyava", 0.0)) > 0.0

	repair_panel.visible = engine.repair_open
	if engine.repair_open:
		var locked: bool = engine.sys_rebooting != ""
		repair_status_lbl.text = "Камеры: %s  |  Вытяжка: %s  |  Питание: %s" % [
			"ОШИБКА" if bool(engine.sys_error["cams"]) else "ОК",
			"ОШИБКА" if bool(engine.sys_error["vent"]) else "ОК",
			"ОШИБКА" if bool(engine.sys_error["power"]) else "ОК",
		]
		repair_cams_btn.disabled = locked or not bool(engine.sys_error["cams"]) or float(_btn_cds.get("repair_cams", 0.0)) > 0.0
		repair_vent_btn.disabled = locked or not bool(engine.sys_error["vent"]) or float(_btn_cds.get("repair_vent", 0.0)) > 0.0
		repair_power_btn.disabled = locked or not bool(engine.sys_error["power"]) or float(_btn_cds.get("repair_power", 0.0)) > 0.0
		repair_all_btn.disabled = locked or (not bool(engine.sys_error["cams"]) and not bool(engine.sys_error["vent"]) and not bool(engine.sys_error["power"])) or float(_btn_cds.get("repair_all", 0.0)) > 0.0
		repair_close_btn.disabled = locked
