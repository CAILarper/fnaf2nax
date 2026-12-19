class_name GameRenderer
extends Node2D

var engine: GameEngine
var _font_rubik: Font
var _font_mono: Font
var _font_mono_bold: Font
var _t: float = 0.0
var _sprites: Dictionary = {}
var cam_zones: Array = []
var _last_cam_hover_key: String = ""

const C_BG: Color = Color(0.008, 0.016, 0.031)
const C_OZON: Color = Color(0.0, 0.357, 1.0)
const C_LIME: Color = Color(0.639, 0.902, 0.208)
const C_AMBER: Color = Color(0.984, 0.749, 0.141)
const C_ROSE: Color = Color(0.957, 0.247, 0.369)
const C_CYAN: Color = Color(0.133, 0.827, 0.933)
const C_PURPLE: Color = Color(0.753, 0.518, 0.988)

const SPRITE_NAMES: Array = [
	"ded_typing", "ded_ready", "ded_grimace",
	"carriers_idle", "carriers_searching", "carriers_grimace",
	"ussr_idle", "ussr_praising", "ussr_angry",
	"tumba_idle", "tumba_carrying", "tumba_grimace",
	"platon", "platon_grimace",
	"mom_idle", "mom_angry",
	"gorshkov_normal", "gorshkov_angry", "gorshkov_scream", "gorshkov_vkusno",
	"cola_clean", "cola_spirit",
	"legs_carriers", "legs_ded", "legs_ussr", "legs_tumba", "legs_mom",
	"screamer_ded_0", "screamer_ded_1",
	"screamer_carriers_0", "screamer_carriers_1",
	"screamer_ussr_0", "screamer_ussr_1",
	"screamer_tumba_0", "screamer_tumba_1",
	"screamer_mom_0", "screamer_mom_1",
	"screamer_platon_0", "screamer_platon_1",
	"screamer_cola_0", "screamer_cola_1",
	"desk_room_bg", "door_frame_overlay", "warehouse_bg", "under_desk_bg",
	"cam1_bg", "cam2_grocery_bg", "cam3_warehouse_bg", "cam4_street_bg", "cam4_van",
	"ending_fired", "ending_vkusno", "ending_fire_pvz", "intro_pvz_new", "icon",
]

func _ready() -> void:
	_font_rubik = _load_font("res://assets/fonts/Rubik-Variable.ttf", ThemeDB.fallback_font)
	_font_mono = _load_font("res://assets/fonts/IBMPlexMono-Medium.ttf", _font_rubik)
	_font_mono_bold = _load_font("res://assets/fonts/IBMPlexMono-Bold.ttf", _font_mono)
	for sname in SPRITE_NAMES:
		var key: String = str(sname)
		var p: String = "res://assets/sprites/%s.png" % key
		if ResourceLoader.exists(p):
			var tx: Texture2D = load(p) as Texture2D
			if tx != null:
				_sprites[key] = tx
		else:
			var abs_p: String = ProjectSettings.globalize_path(p)
			if FileAccess.file_exists(abs_p):
				var img := Image.load_from_file(abs_p)
				if img != null and not img.is_empty():
					_sprites[key] = ImageTexture.create_from_image(img)

func _load_font(res_path: String, fallback: Font) -> Font:
	if ResourceLoader.exists(res_path):
		var f: Font = load(res_path) as Font
		if f != null:
			return f
	return fallback

func get_sprite(key: String) -> Texture2D:
	if _sprites.has(key):
		return _sprites[key] as Texture2D
	return null

func _draw_tex(key: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var tx: Texture2D = get_sprite(key)
	if tx != null:
		draw_texture_rect(tx, rect, false, tint)
		return true
	return false

func _draw_sprite_pivoted(key: String, pos: Vector2, scale_xy: float, pivot_uv: Vector2, tint: Color = Color.WHITE) -> bool:
	var tx: Texture2D = get_sprite(key)
	if tx == null:
		return false
	var sz: Vector2 = tx.get_size() * scale_xy
	var top_left := Vector2(pos.x - sz.x * pivot_uv.x, pos.y - sz.y * pivot_uv.y)
	draw_texture_rect(tx, Rect2(top_left, sz), false, tint)
	return true

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _txt(pos: Vector2, text: String, size: int = 16, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, mono: bool = false, bold: bool = false) -> void:
	var f: Font = (_font_mono_bold if bold else _font_mono) if mono else _font_rubik
	if f == null:
		return
	draw_string(f, pos, text, align, width, size, color)

func _draw_box_round(rect: Rect2, bg: Color, border: Color = Color.TRANSPARENT, radius: int = 6, border_w: int = 1) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w if border.a > 0.01 else 0)
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, rect)

func _draw_corner_brackets(r: Rect2, len_px: float, col: Color, lw: float = 2.0) -> void:
	draw_line(r.position, r.position + Vector2(len_px, 0.0), col, lw)
	draw_line(r.position, r.position + Vector2(0.0, len_px), col, lw)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x - len_px, r.position.y), col, lw)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + len_px), col, lw)
	draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + len_px, r.end.y), col, lw)
	draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.end.y - len_px), col, lw)
	draw_line(r.end, r.end - Vector2(len_px, 0.0), col, lw)
	draw_line(r.end, r.end - Vector2(0.0, len_px), col, lw)

func get_cam_close_rect() -> Rect2:
	for z in cam_zones:
		var zd: Dictionary = z
		if str(zd["action"]) == "close":
			return zd["rect"]
	return Rect2()

func handle_camera_click(pos: Vector2) -> bool:
	if engine == null or not engine.cameras_open:
		return false
	for z in cam_zones:
		var zd: Dictionary = z
		var zr: Rect2 = zd["rect"]
		if zr.has_point(pos):
			var act: String = str(zd["action"])
			SoundEngine.ui_click()
			if act == "cam":
				engine.select_camera(int(zd["cam"]))
			elif act == "lure":
				engine.trigger_audio_lure(int(zd.get("cam", -1)))
			elif act == "callCola":
				engine.spawn_running_cola()
			elif act == "boostCola":
				engine.boost_running_colas()
			elif act == "close":
				engine.toggle_cameras()
			return true
	return false

func _draw() -> void:
	if engine == null:
		return
	var w: float = engine.viewport_w
	var h: float = engine.viewport_h

	draw_rect(Rect2(0.0, 0.0, w, h), C_BG)

	if engine.phase == "menu":
		_draw_menu_scene(w, h)
		return
	if engine.phase == "intro_newspaper":
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.028, 0.036))
		var pulse_i: float = 0.5 + 0.5 * sin(_t * 2.2)
		draw_circle(Vector2(w * 0.5, h * 0.5), maxf(w, h) * 0.62, Color(0.04, 0.09, 0.16, 0.14 + pulse_i * 0.08))
		return
	if engine.phase == "ending":
		_draw_ending_scene(w, h)
		return
	if engine.phase == "screamer":
		_draw_screamer_scene(w, h)
		return

	if engine.location == "warehouse":
		_draw_warehouse(w, h)
	elif engine.location == "underDesk" and engine.dive_progress > 0.45:
		_draw_under_desk(w, h)
	else:
		_draw_desk(w, h)
		if engine.dive_progress > 0.02:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, clampf(engine.dive_progress * 0.88, 0.0, 0.88)))

	if engine.cameras_open:
		_draw_camera_tablet(w, h)
	else:
		cam_zones.clear()
		if engine.repair_open:
			_draw_repair_overlay(w, h)

	_draw_atmosphere(w, h)

# ------------------------------------------------------------------
# MENU SHOWCASE (authentic hall + animated character + grimaces!)
# ------------------------------------------------------------------
func _draw_menu_scene(w: float, h: float) -> void:
	var scale_y: float = h / 720.0
	var world_w: float = 1280.0 * scale_y
	var pad_left: float = 440.0 * scale_y
	var breath_z: float = 1.0 + sin(_t * 0.52) * 0.022
	var pano_w: float = 2160.0 * scale_y * breath_z
	var pano_h: float = h * breath_z
	var drift_x: float = sin(_t * 0.34) * 38.0 * scale_y
	var drift_y: float = cos(_t * 0.24) * 8.0 * scale_y
	var pano_x: float = (w - world_w) * 0.5 - pad_left + drift_x - (pano_w - 2160.0 * scale_y) * 0.5
	var pano_y: float = drift_y - (pano_h - h) * 0.5

	# Subtle fluorescent flicker
	var flk_ph: float = fmod(_t, 6.4)
	var flk_dim: float = 1.0
	if (flk_ph > 5.80 and flk_ph < 5.86) or (flk_ph > 5.92 and flk_ph < 5.96) or (flk_ph > 6.18 and flk_ph < 6.23):
		flk_dim = 0.58
	var bg_tint := Color(0.66 * flk_dim, 0.78 * flk_dim, 0.98 * flk_dim, 1.0)

	if not _draw_tex("desk_room_bg", Rect2(pano_x, pano_y, pano_w, pano_h), bg_tint):
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.02, 0.035, 0.055))

	# Far drifting snow/dust motes
	for i in range(engine.snow.size()):
		var flake: Dictionary = engine.snow[i]
		var par: float = 0.6 if i % 2 == 0 else 1.15
		var sx: float = fmod(float(flake["x"]) * w + sin(_t * 0.45 + float(i)) * 18.0 * par + w, w)
		var sy: float = float(flake["y"]) * h
		var alpha_s: float = 0.20 if i % 2 == 0 else 0.40
		draw_circle(Vector2(sx, sy), float(flake["r"]) * par, Color(0.80, 0.92, 1.0, alpha_s))

	var item: Dictionary = GameData.MENU_CHARS[engine.menu_idx % GameData.MENU_CHARS.size()]
	var cid: String = str(item["id"])
	var grimace: bool = engine.menu_twitch_dur > 0.0
	var tx_off: float = (randf() - 0.5) * 26.0 if grimace else 0.0
	var ty_off: float = (randf() - 0.5) * 14.0 if grimace else 0.0

	# Per-character idle motion matching original web renderer.ts
	var bob_y: float = 0.0
	var sway_x: float = 0.0
	var tilt: float = 0.0
	var glow_col: Color = Color(0.62, 0.90, 0.22)
	var base_sc: float = scale_y * 1.12
	if cid == "ded":
		bob_y = sin(_t * 2.1) * 5.0 * scale_y
		sway_x = sin(_t * 1.15) * 6.0 * scale_y
		tilt = sin(_t * 0.95) * 0.018
		glow_col = Color(0.28, 0.92, 0.52)
	elif cid == "carriers":
		bob_y = sin(_t * 2.9) * 5.5 * scale_y
		sway_x = sin(_t * 0.85) * 10.0 * scale_y
		tilt = sin(_t * 1.1) * 0.016
		glow_col = Color(0.98, 0.80, 0.16)
	elif cid == "ussr":
		bob_y = sin(_t * 3.4) * 5.5 * scale_y
		sway_x = cos(_t * 1.25) * 7.0 * scale_y
		tilt = sin(_t * 1.7) * 0.022
		glow_col = Color(0.96, 0.28, 0.28)
	elif cid == "tumba":
		bob_y = sin(_t * 2.0) * 6.5 * scale_y
		sway_x = sin(_t * 0.72) * 8.0 * scale_y
		tilt = sin(_t * 0.8) * 0.014
		glow_col = Color(0.98, 0.56, 0.18)
	elif cid == "platon":
		bob_y = sin(_t * 2.6) * 15.0 * scale_y
		sway_x = cos(_t * 1.15) * 14.0 * scale_y
		tilt = sin(_t * 1.45) * 0.045
		glow_col = Color(0.18, 0.86, 0.98)
	elif cid == "mom":
		bob_y = sin(_t * 2.5) * 5.5 * scale_y
		sway_x = sin(_t * 1.4) * 9.0 * scale_y
		tilt = cos(_t * 1.5) * 0.024
		glow_col = Color(0.98, 0.42, 0.56)
	elif cid == "cola":
		bob_y = sin(_t * 2.8) * 10.0 * scale_y
		sway_x = sin(_t * 1.2) * 6.0 * scale_y
		tilt = sin(_t * 1.35) * 0.042
		glow_col = Color(0.70, 0.36, 0.98)

	if grimace:
		tilt += (float(engine.menu_grimace) - 1.0) * 0.065 + (randf() - 0.5) * 0.04

	var cx: float = w * 0.73 + sway_x + tx_off
	var feet_y: float = h * 0.88 + bob_y + ty_off

	# Color-coded breathing horror backlight behind featured character
	var pulse_b: float = 0.5 + 0.5 * sin(_t * 1.65)
	var glow_r: float = minf(w, h) * (0.31 + pulse_b * 0.07)
	draw_circle(Vector2(w * 0.73 + sway_x * 0.4, h * 0.48), glow_r, Color(glow_col.r, glow_col.g, glow_col.b, (0.12 + pulse_b * 0.10) * flk_dim))
	draw_circle(Vector2(w * 0.73 + sway_x * 0.4, h * 0.50), glow_r * 0.56, Color(0.0, 0.34, 1.0, (0.05 + (1.0 - pulse_b) * 0.06) * flk_dim))
	if grimace:
		draw_circle(Vector2(cx, h * 0.48), glow_r * 0.78, Color(0.95, 0.16, 0.24, 0.18))

	# Ghost echo double-image on grimace twitch (matches original site renderer.ts)
	var sc_anim: float = base_sc * (1.0 + pulse_b * 0.025)
	if grimace:
		draw_set_transform(Vector2(cx - 14.0 * scale_y, feet_y + 3.0 * scale_y), tilt - 0.02, Vector2.ONE)
		_draw_menu_sprite(cid, 0.0, 0.0, sc_anim, true, 0.32)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_set_transform(Vector2(cx, feet_y), tilt, Vector2.ONE)
	_draw_menu_sprite(cid, 0.0, 0.0, sc_anim, grimace, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Dark left gradient scrim so menu links stay razor sharp
	for i in range(13):
		var a: float = lerpf(0.97, 0.0, float(i) / 13.0)
		draw_rect(Rect2(w * 0.052 * float(i), 0.0, w * 0.058, h), Color(0.004, 0.012, 0.024, a))

	# Rolling CCTV interference bar + scanlines
	var sweep_y: float = fmod(_t * 68.0, h + 120.0) - 60.0
	draw_rect(Rect2(0.0, sweep_y, w, 54.0), Color(0.55, 0.88, 1.0, 0.035))
	draw_rect(Rect2(0.0, sweep_y + 24.0, w, 4.0), Color(0.68, 0.94, 0.28, 0.065))
	for i in range(9):
		var gy: float = fmod(_t * 94.0 + float(i) * 86.0, h)
		draw_rect(Rect2(0.0, gy, w, 1.8), Color(0.52, 0.8, 0.15, 0.04))

	# Random brief VHS micro-tear + strong glitch during grimace twitch
	if grimace:
		for _i in range(9):
			var gy2: float = randf() * h
			draw_rect(Rect2(0.0, gy2, w, 3.0 + randf() * 11.0), Color(0.70, 0.92, 1.0, 0.18))
	elif sin(_t * 17.3) > 0.985:
		var ty2: float = randf() * h
		draw_rect(Rect2(0.0, ty2, w, 2.0 + randf() * 5.0), Color(0.85, 0.95, 1.0, 0.12))

	# Breathing outer frame vignette
	var vig_a: float = 0.24 + pulse_b * 0.08
	draw_rect(Rect2(0.0, 0.0, w, 36.0), Color(0.0, 0.0, 0.0, vig_a))
	draw_rect(Rect2(0.0, h - 42.0, w, 42.0), Color(0.0, 0.0, 0.0, vig_a))

func _draw_menu_carrier_beams(cx: float, feet_y: float, sc: float, alpha_mult: float) -> void:
	# Left carrier aims left & sweeps widely; right carrier aims right & sweeps independently
	var configs: Array = [
		{"ox": -108.0 * sc, "oy": -128.0 * sc, "base_ang": 2.38, "amp": 0.42, "spd": 1.65, "ph": 0.0, "col": Color(1.0, 0.96, 0.72)},
		{"ox": 108.0 * sc, "oy": -128.0 * sc, "base_ang": 0.74, "amp": 0.46, "spd": 1.32, "ph": 1.9, "col": Color(1.0, 0.92, 0.58)},
	]
	for cfg in configs:
		var origin := Vector2(cx + float(cfg["ox"]), feet_y + float(cfg["oy"]))
		var ang: float = float(cfg["base_ang"]) + sin(_t * float(cfg["spd"]) + float(cfg["ph"])) * float(cfg["amp"])
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var bcol: Color = cfg["col"]

		# Flashlight handle body pointing along beam direction
		var p_back: Vector2 = origin - dir * (16.0 * sc)
		var p_tip: Vector2 = origin + dir * (12.0 * sc)
		draw_line(p_back, p_tip, Color(0.06, 0.09, 0.14, 0.95 * alpha_mult), 10.5 * sc)
		draw_circle(p_tip, 5.5 * sc, Color(1.0, 0.98, 0.84, 0.90 * alpha_mult))

		# Outer soft volumetric beam cone
		var length_out: float = 340.0 * sc
		var spread_out: float = 112.0 * sc
		var outer_pts := PackedVector2Array([
			p_tip + perp * (5.0 * sc),
			p_tip + dir * length_out + perp * spread_out,
			p_tip + dir * length_out - perp * spread_out,
			p_tip - perp * (5.0 * sc),
		])
		draw_colored_polygon(outer_pts, Color(bcol.r, bcol.g, bcol.b, 0.14 * alpha_mult))

		# Inner bright core cone
		var length_in: float = 250.0 * sc
		var spread_in: float = 52.0 * sc
		var inner_pts := PackedVector2Array([
			p_tip + perp * (3.0 * sc),
			p_tip + dir * length_in + perp * spread_in,
			p_tip + dir * length_in - perp * spread_in,
			p_tip - perp * (3.0 * sc),
		])
		draw_colored_polygon(inner_pts, Color(bcol.r, bcol.g, bcol.b, 0.18 * alpha_mult))

		# Bright hotspot near lens
		draw_circle(p_tip + dir * (18.0 * sc), 22.0 * sc, Color(1.0, 0.98, 0.82, 0.22 * alpha_mult))

		# Floating dust motes illuminated inside each cone
		for di in range(4):
			var frac: float = fmod(0.20 + float(di) * 0.23 + _t * 0.08, 0.95)
			var lateral: float = sin(_t * 1.9 + float(di) * 2.7 + float(cfg["ph"])) * (spread_in * frac * 0.8)
			var dust_p: Vector2 = p_tip + dir * (length_in * frac) + perp * lateral
			draw_circle(dust_p, (1.6 + float(di % 2)) * sc, Color(1.0, 0.98, 0.86, 0.42 * alpha_mult))

func _draw_menu_carrier_grimace(cx: float, feet_y: float, sc: float, alpha_mult: float) -> void:
	for sx_sign in [-1.0, 1.0]:
		var head := Vector2(cx + sx_sign * 76.0 * sc, feet_y - 232.0 * sc)
		draw_circle(head + Vector2(-11.0 * sc, -6.0 * sc), 8.5 * sc, Color(0.99, 0.92, 0.22, 0.92 * alpha_mult))
		draw_circle(head + Vector2(11.0 * sc, -6.0 * sc), 10.5 * sc, Color(0.99, 0.92, 0.22, 0.92 * alpha_mult))
		draw_circle(head + Vector2(-11.0 * sc, -6.0 * sc), 3.6 * sc, Color(0.05, 0.05, 0.07, 0.96 * alpha_mult))
		draw_circle(head + Vector2(11.0 * sc, -6.0 * sc), 4.0 * sc, Color(0.05, 0.05, 0.07, 0.96 * alpha_mult))
		draw_rect(Rect2(head.x - 16.0 * sc, head.y + 10.0 * sc, 32.0 * sc, 13.0 * sc), Color(0.05, 0.05, 0.07, 0.94 * alpha_mult))
		for ti in range(5):
			draw_rect(Rect2(head.x - 13.0 * sc + float(ti) * 6.0 * sc, head.y + 11.0 * sc, 3.0 * sc, 4.0 * sc), Color(0.96, 0.96, 0.92, 0.92 * alpha_mult))

func _draw_menu_sprite(cid: String, cx: float, feet_y: float, sc: float, grimace: bool, alpha_mult: float = 1.0) -> void:
	var tint := Color(1.0, 1.0, 1.0, alpha_mult)
	if cid == "ded":
		_draw_sprite_pivoted("ded_grimace" if grimace else "ded_typing", Vector2(cx, feet_y), sc, Vector2(0.5, 0.955), tint)
		var ph_p: float = 0.5 + 0.5 * sin(_t * 3.8)
		draw_circle(Vector2(cx, feet_y - 115.0 * sc), (28.0 + ph_p * 12.0) * sc, Color(0.28, 0.88, 0.98, (0.14 + ph_p * 0.10) * alpha_mult))
	elif cid == "carriers":
		var csc: float = sc * 0.94
		# Use clean carriers_idle sprite (no baked static beams) + live sweeping flashlights in opposite directions!
		_draw_sprite_pivoted("carriers_idle", Vector2(cx, feet_y), csc, Vector2(0.5, 0.955), tint)
		if grimace:
			_draw_menu_carrier_grimace(cx, feet_y, csc, alpha_mult)
		_draw_menu_carrier_beams(cx, feet_y, csc, alpha_mult)
	elif cid == "ussr":
		_draw_sprite_pivoted("ussr_angry" if grimace else "ussr_idle", Vector2(cx, feet_y), sc, Vector2(0.5, 0.955), tint)
	elif cid == "tumba":
		_draw_sprite_pivoted("tumba_grimace" if grimace else "tumba_idle", Vector2(cx, feet_y), sc, Vector2(0.5, 0.955), tint)
	elif cid == "platon":
		var p_alpha: float = (0.78 + 0.18 * sin(_t * 3.2)) * alpha_mult
		draw_arc(Vector2(cx, feet_y - 165.0 * sc), (92.0 + sin(_t * 4.0) * 10.0) * sc, 0.0, TAU, 36, Color(0.22, 0.92, 1.0, 0.16 * alpha_mult), 2.5)
		_draw_sprite_pivoted("platon_grimace" if grimace else "platon", Vector2(cx, feet_y - 165.0 * sc), sc * 1.1, Vector2(0.5, 0.55), Color(1, 1, 1, p_alpha))
	elif cid == "mom":
		_draw_sprite_pivoted("mom_angry" if grimace else "mom_idle", Vector2(cx, feet_y), sc, Vector2(0.5, 0.955), tint)
	elif cid == "cola":
		var cpos := Vector2(cx, feet_y - 95.0 * sc)
		_draw_sprite_pivoted("cola_spirit" if grimace else "cola_clean", cpos, sc * 1.45, Vector2(0.5, 0.72), tint)
		_draw_cola_bubbles(cpos, sc * 1.45, grimace)

# ------------------------------------------------------------------
# DESK / PVZ COUNTER (EXACT ORIGINAL PANORAMA + LIVE LAYERED SPRITES)
# ------------------------------------------------------------------
func _draw_desk(w: float, h: float) -> void:
	var sx: float = w / 1280.0
	var sy: float = h / 720.0
	var u: float = minf(sx, sy)
	var pan_x: float = -engine.view_yaw * (w * 0.34)
	var desk_pan_x: float = -engine.view_yaw * (w * 0.055)
	var pad_left: float = 440.0 * sx
	var pano_w: float = 2160.0 * sx
	var wall_bot: float = h * 0.655
	var room_tint: Color = Color(0.75, 0.52, 0.52, 1.0) if engine.bat_lock else Color.WHITE

	if not _draw_tex("desk_room_bg", Rect2(pan_x - pad_left, 0.0, pano_w, h), room_tint):
		draw_rect(Rect2(0.0, 0.0, w, wall_bot), Color(0.045, 0.068, 0.10))

	_draw_wall_vent(pan_x, w, h, sx, sy, u)

	var closet_r := Rect2(pan_x - w * 0.23, h * 0.20, w * 0.22, h * 0.46)
	if engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"]):
		var pulse_c: float = 0.5 + 0.5 * sin(_t * 8.0)
		draw_rect(closet_r, Color(0.98, 0.75, 0.14, 0.08 + pulse_c * 0.12))
		draw_rect(closet_r, C_AMBER * Color(1, 1, 1, 0.85), false, 2.5)
		_txt(Vector2(closet_r.position.x + 12.0, closet_r.position.y + 42.0), "ЗАКАЗ #%s" % str(engine.active_order["code"]), 14, C_AMBER, HORIZONTAL_ALIGNMENT_CENTER, closet_r.size.x - 24.0, true, true)
		_txt(Vector2(closet_r.position.x + 12.0, closet_r.position.y + 64.0), "ПОЛКА %s" % str(GameData.SHELF_LABELS[int(engine.active_order["shelf_index"])]), 13, C_LIME, HORIZONTAL_ALIGNMENT_CENTER, closet_r.size.x - 24.0, true, true)
	elif engine.hover_closet:
		draw_rect(closet_r, C_CYAN * Color(1, 1, 1, 0.55), false, 2.0)
		_txt(Vector2(closet_r.position.x, closet_r.position.y + 38.0), "СКЛАД", 13, C_CYAN, HORIZONTAL_ALIGNMENT_CENTER, closet_r.size.x, true, true)

	var door_r := Rect2(pan_x + w * 0.33, h * 0.24, w * 0.34, h * 0.42)
	var door_cx: float = pan_x + w * 0.5

	for i in range(engine.snow.size()):
		var fl: Dictionary = engine.snow[i]
		var fx: float = door_r.position.x + float(fl["x"]) * door_r.size.x
		var fy: float = door_r.position.y + float(fl["y"]) * door_r.size.y
		draw_rect(Rect2(fx, fy, float(fl["r"]) * 1.4, float(fl["r"]) * 1.4), Color(0.88, 0.94, 1.0, 0.55))

	# Approaching characters behind glass door frame overlay
	var any_approach: bool = false
	var app_scale: float = 0.52 * u
	if engine.ded["state"] == "approaching":
		_draw_sprite_pivoted("ded_typing", Vector2(door_cx, h * 0.652 + sin(float(engine.ded["anim"])) * 3.0), app_scale, Vector2(0.5, 0.955), Color(0.82, 0.90, 0.96, 0.92))
		any_approach = true
	if engine.carriers["state"] == "outside":
		_draw_sprite_pivoted("carriers_idle", Vector2(door_cx, h * 0.648 + sin(float(engine.carriers["anim"])) * 4.0), app_scale * 0.92, Vector2(0.5, 0.955), Color(0.82, 0.88, 0.95, 0.9))
		any_approach = true
	if engine.ussr["state"] == "approaching":
		_draw_sprite_pivoted("ussr_idle", Vector2(door_cx, h * 0.648 + sin(float(engine.ussr["anim"])) * 3.0), app_scale, Vector2(0.5, 0.955), Color(0.82, 0.90, 0.96, 0.92))
		any_approach = true
	if engine.tumba["state"] == "approaching":
		_draw_sprite_pivoted("tumba_idle", Vector2(door_cx, h * 0.652 + sin(float(engine.tumba["anim"])) * 2.5), app_scale, Vector2(0.5, 0.955), Color(0.82, 0.90, 0.96, 0.92))
		any_approach = true
	if engine.mom["state"] == "approaching":
		_draw_sprite_pivoted("mom_idle", Vector2(door_cx, h * 0.652 + sin(float(engine.mom["anim"])) * 3.0), app_scale, Vector2(0.5, 0.955), Color(0.82, 0.90, 0.96, 0.92))
		any_approach = true

	if any_approach:
		_draw_tex("door_frame_overlay", Rect2(door_r.position.x - 12.0 * sx, door_r.position.y - 12.0 * sy, door_r.size.x + 24.0 * sx, door_r.size.y + 24.0 * sy))

	# Characters inside PVZ in front of door frame
	var in_scale: float = 0.72 * u
	if engine.ded["state"] == "typing" or engine.ded["state"] == "ready":
		var ded_key: String = "ded_ready" if engine.ded["state"] == "ready" else "ded_typing"
		_draw_sprite_pivoted(ded_key, Vector2(door_cx, h * 0.655 + sin(float(engine.ded["anim"])) * 2.5), in_scale, Vector2(0.5, 0.955))
		for i in range(4):
			var stx: float = door_cx + sin(_t * 1.8 + float(i) * 1.6) * 78.0 * u
			var sty: float = h * 0.50 - fmod(_t * 28.0 + float(i) * 24.0, 86.0) * u
			draw_circle(Vector2(stx, sty), 28.0 * u, Color(0.18, 0.8, 0.34, 0.14))
	elif engine.carriers["state"] == "atDesk":
		_draw_sprite_pivoted("carriers_searching", Vector2(door_cx, h * 0.65 + sin(float(engine.carriers["anim"])) * 3.5), in_scale * 0.96, Vector2(0.5, 0.955))
	elif engine.ussr["state"] in ["waiting", "checking", "praising", "angry"]:
		var u_key: String = "ussr_angry" if engine.ussr["state"] == "angry" else ("ussr_praising" if engine.ussr["state"] == "praising" else "ussr_idle")
		_draw_sprite_pivoted(u_key, Vector2(door_cx, h * 0.65 + sin(float(engine.ussr["anim"])) * 2.8), in_scale, Vector2(0.5, 0.955))
	elif engine.tumba["state"] in ["waiting", "carrying"]:
		var t_key: String = "tumba_carrying" if engine.tumba["state"] == "carrying" else "tumba_idle"
		_draw_sprite_pivoted(t_key, Vector2(door_cx, h * 0.655 + sin(float(engine.tumba["anim"])) * 2.2), in_scale * 0.98, Vector2(0.5, 0.955))
		if engine.tumba["state"] == "carrying":
			var prog: float = float(engine.tumba["carry_progress"])
			draw_rect(Rect2(door_cx - 64.0 * u, h * 0.25, 128.0 * u, 10.0), Color(0.08, 0.1, 0.15))
			draw_rect(Rect2(door_cx - 64.0 * u, h * 0.25, 128.0 * u * clampf(prog, 0.0, 1.0), 10.0), C_LIME)
	elif engine.mom["state"] in ["waiting", "giving", "angry"]:
		var m_key: String = "mom_angry" if (engine.mom["state"] == "angry" or float(engine.mom["redness"]) > 0.65) else "mom_idle"
		_draw_sprite_pivoted(m_key, Vector2(door_cx, h * 0.655 + sin(float(engine.mom["anim"])) * 2.6), in_scale, Vector2(0.5, 0.955))

	# Fitting room dynamic overlay
	var fit_r := Rect2(pan_x + w * 0.94, h * 0.24, w * 0.16, h * 0.42)
	if engine.mom["state"] == "dressing":
		var mom_red: float = float(engine.mom["redness"])
		draw_rect(fit_r, Color(0.85, 0.08, 0.18, clampf(0.18 + mom_red * 0.45, 0.18, 0.62)))
		draw_rect(fit_r, C_ROSE if engine.noise > 52.0 else C_AMBER, false, 3.0)
		_txt(Vector2(fit_r.position.x, fit_r.position.y + 42.0), "ТИХО! %d дБ" % int(engine.noise), 14, C_ROSE if engine.noise > 52.0 else C_LIME, HORIZONTAL_ALIGNMENT_CENTER, fit_r.size.x, true, true)

	# Wall repair terminal live status overlay
	var rep_r := Rect2(pan_x + w * 1.13, h * 0.25, w * 0.18, h * 0.36)
	var any_err: bool = bool(engine.sys_error["cams"]) or bool(engine.sys_error["vent"]) or bool(engine.sys_error["power"])
	var scr_r := Rect2(rep_r.position.x + 12.0 * sx, rep_r.position.y + 18.0 * sy, rep_r.size.x - 24.0 * sx, rep_r.size.y * 0.66)
	draw_rect(scr_r, Color(0.03, 0.07, 0.04, 0.96))
	var rows: Array = [
		["КАМ", bool(engine.sys_error["cams"])],
		["ВЫТ", bool(engine.sys_error["vent"])],
		["ПИТ", bool(engine.sys_error["power"])],
	]
	_txt(Vector2(scr_r.position.x + 10.0, scr_r.position.y + 20.0), "СЕРВИС-ТЕРМИНАЛ", 10, C_LIME, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
	for ri in range(rows.size()):
		var row: Array = rows[ri]
		var err: bool = bool(row[1])
		_txt(Vector2(scr_r.position.x + 12.0, scr_r.position.y + 46.0 + float(ri) * 26.0), "%s   %s" % [str(row[0]), "СБОЙ!" if err else "OK"], 12, C_ROSE if err else C_LIME, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
	if any_err:
		var blink: bool = int(_t * 4.0) % 2 == 0
		draw_rect(rep_r, C_ROSE if blink else C_AMBER, false, 3.0)
	elif engine.hover_repair:
		draw_rect(rep_r, C_AMBER, false, 2.5)

	# Platon ghost in PVZ
	var platon_side: int = int(engine.platon["side"])
	var p_pos: Vector2 = Vector2(pan_x + (w * 0.12 if platon_side == -1 else w * 0.88), h * 0.44 + sin(float(engine.platon["anim"])) * 14.0)
	if engine.platon["state"] == "pvzFreeze":
		draw_circle(p_pos, 130.0 * u, Color(0.1, 0.8, 1.0, 0.22))
		var pa: float = 0.84 + sin(_t * 14.0) * 0.14
		_draw_sprite_pivoted("platon_grimace", p_pos, 0.82 * u, Vector2(0.5, 0.55), Color(1, 1, 1, pa))
		for i in range(10):
			var ang: float = _t * 1.8 + float(i) * 0.62
			var rad: float = (52.0 + float((i * 19) % 44)) * u
			draw_rect(Rect2(p_pos.x + cos(ang) * rad, p_pos.y + sin(ang * 1.3) * rad * 0.8, 3.5, 3.5), Color(0.88, 0.96, 1.0, 0.85))
	elif engine.platon["state"] == "cooldown" and float(engine.platon["appear_timer"]) > 0.0:
		var flk: float = 0.26 + maxf(0.0, sin(_t * 6.5)) * 0.34
		_draw_sprite_pivoted("platon", p_pos, 0.72 * u, Vector2(0.5, 0.55), Color(1, 1, 1, flk))

	_draw_foreground_counter(w, h, desk_pan_x, u)

func _draw_foreground_counter(w: float, h: float, desk_pan_x: float, u: float) -> void:
	var desk_y: float = h * 0.64
	draw_rect(Rect2(0.0, desk_y, w, h - desk_y), Color(0.0, 0.16, 0.48))
	draw_rect(Rect2(0.0, desk_y + (h - desk_y) * 0.38, w, (h - desk_y) * 0.62), Color(0.01, 0.03, 0.08, 0.62))
	draw_rect(Rect2(0.0, desk_y - 10.0, w, 6.0), Color(0.58, 0.64, 0.72))
	draw_rect(Rect2(0.0, desk_y - 4.0, w, 7.0), Color(0.28, 0.33, 0.41))
	draw_rect(Rect2(0.0, desk_y + 3.0, w, 12.0), Color(0.0, 0.0, 0.0, 0.55))
	draw_rect(Rect2(0.0, desk_y + 18.0, w, 5.0), Color(0.78, 0.055, 0.275))

	var mon_w: float = clampf(w * 0.27, 220.0, 340.0)
	var mon_h: float = clampf(h * 0.27, 138.0, 200.0)
	var mon_x: float = maxf(14.0, w * 0.045 + desk_pan_x)
	var mon_y: float = desk_y - mon_h + 22.0
	draw_rect(Rect2(mon_x + mon_w * 0.42, desk_y - 16.0, mon_w * 0.16, 16.0), Color(0.04, 0.06, 0.095))
	draw_rect(Rect2(mon_x, mon_y, mon_w, mon_h), Color(0.06, 0.09, 0.16))
	var any_err: bool = bool(engine.sys_error["cams"]) or bool(engine.sys_error["vent"]) or bool(engine.sys_error["power"])
	var border_col: Color = (C_ROSE if int(_t * 4.0) % 2 == 0 else C_AMBER) if any_err else Color(0.2, 0.26, 0.34)
	draw_rect(Rect2(mon_x, mon_y, mon_w, mon_h), border_col, false, 3.0)

	var sx: float = mon_x + 9.0
	var sy: float = mon_y + 9.0
	var sw: float = mon_w - 18.0
	var sh: float = mon_h - 22.0
	draw_rect(Rect2(sx, sy, sw, sh), Color(0.14, 0.02, 0.03) if engine.bat_lock else Color(0.02, 0.075, 0.14))
	draw_rect(Rect2(sx, sy, sw, 22.0), Color(0.6, 0.11, 0.11) if engine.bat_lock else C_OZON)
	var night_tag: String = "НОЧЬ 7 · ???" if engine.is_secret_night_7 else ("СВОЯ" if engine.is_custom_night else "НОЧЬ %d/5" % engine.night)
	_txt(Vector2(sx + 8.0, sy + 15.0), "OZON ПВЗ · %s" % night_tag, 10, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
	var alive_colas: int = 0
	for b in engine.cola_bottles:
		if bool(b["present"]):
			alive_colas += 1
	_txt(Vector2(sx, sy + 15.0), "КОЛА %d/3 · ВЫД %d" % [alive_colas, engine.orders_this_night], 10, C_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, sw - 8.0, true, true)

	var col_w: float = (sw - 24.0) * 0.5
	_draw_mon_bar(sx + 8.0, sy + 30.0, col_w, "ВОНЬ", engine.stink, C_ROSE if engine.stink > 60.0 else C_LIME)
	_draw_mon_bar(sx + 16.0 + col_w, sy + 30.0, col_w, "ХОЛОД", engine.cold, C_CYAN)
	_draw_mon_bar(sx + 8.0, sy + 62.0, col_w, "ЗАРЯД", engine.battery, C_ROSE if engine.battery < 25.0 else C_AMBER)
	_draw_mon_bar(sx + 16.0 + col_w, sy + 62.0, col_w, "ШУМ dB", engine.noise, C_ROSE if engine.noise > 52.0 else Color(0.6, 0.72, 0.85))

	var info_r := Rect2(sx + 6.0, sy + 96.0, sw - 12.0, maxf(40.0, sh - 102.0))
	draw_rect(info_r, Color(0.06, 0.09, 0.16, 0.76))
	var sys_parts: Array = []
	if engine.vent_on:
		sys_parts.append("ВЫТ: ВКЛ")
	if bool(engine.sys_error["cams"]):
		sys_parts.append("СБОЙ КАМ")
	if bool(engine.sys_error["vent"]):
		sys_parts.append("СБОЙ ВЫТ")
	if bool(engine.sys_error["power"]):
		sys_parts.append("СБОЙ ПИТ")
	var sys_txt: String = " · ".join(sys_parts) if sys_parts.size() > 0 else "СИСТЕМЫ: В НОРМЕ"
	_txt(Vector2(info_r.position.x + 8.0, info_r.position.y + 15.0), sys_txt, 9, C_ROSE if any_err else (C_CYAN if engine.vent_on else Color(0.6, 0.7, 0.8)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)

	var hint_t: String = "Ждите посетителя · следите за дверью"
	var hint_c: Color = Color(0.73, 0.9, 0.99)
	if engine.carriers["state"] == "atDesk":
		hint_t = "ПЕРЕВОЗЧИКИ! ПОД СТОЛ БЕЗ ФОНАРИКА!"
		hint_c = C_ROSE
	elif engine.platon["state"] == "pvzFreeze":
		hint_t = "ПЛАТОН МОРОЗИТ! СМОТРИТЕ НА%s!" % ("ЛЕВО" if int(engine.platon["side"]) == -1 else "ПРАВО")
		hint_c = C_CYAN
	elif engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"]):
		hint_t = "СКЛАД: #%s → %s" % [str(engine.active_order["code"]), str(GameData.SHELF_LABELS[int(engine.active_order["shelf_index"])])]
		hint_c = C_AMBER
	elif engine.active_order.size() > 0 and bool(engine.active_order["picked_up"]):
		hint_t = "ЗАКАЗ #%s ВЗЯТ → ВЫДАТЬ [E]" % str(engine.active_order["code"])
		hint_c = C_LIME
	elif engine.ded["state"] == "typing":
		hint_t = "ДЕД ИЩЕТ QR (%d%%) · ВКЛЮЧИТЕ ВЫТЯЖКУ" % int(float(engine.ded["typed"]) * 100.0)
		hint_c = C_LIME
	elif engine.ded["state"] == "ready":
		hint_t = "ДЕД ГОТОВ → ПИКНИТЕ КОД [E]"
		hint_c = C_AMBER
	_txt(Vector2(info_r.position.x + 8.0, info_r.position.y + 36.0), hint_t, 9, hint_c, HORIZONTAL_ALIGNMENT_LEFT, info_r.size.x - 16.0, true, true)

	if engine.gazyava_charges > 0:
		var gx: float = w * 0.72 + desk_pan_x
		var gy: float = desk_y - 44.0
		draw_rect(Rect2(gx, gy, 24.0, 44.0), Color(0.05, 0.42, 0.96))
		draw_rect(Rect2(gx + 5.0, gy - 10.0, 14.0, 10.0), C_ROSE)
		draw_rect(Rect2(gx + 2.0, gy + 14.0, 20.0, 14.0), Color.WHITE)
		_txt(Vector2(gx - 22.0, gy + 64.0), "ГАЗЯВА x%d" % engine.gazyava_charges, 9, C_CYAN, HORIZONTAL_ALIGNMENT_CENTER, 68.0, true, true)

	var sp := Vector2(w * 0.56 + desk_pan_x, desk_y + 26.0 * u)
	draw_rect(Rect2(sp.x, sp.y, 46.0 * u, 16.0 * u), Color(0.18, 0.22, 0.28))
	draw_circle(sp + Vector2(8.0 * u, 8.0 * u), 4.0 * u, C_ROSE)

func _draw_mon_bar(x: float, y: float, bw: float, label: String, val: float, col: Color) -> void:
	_txt(Vector2(x, y + 10.0), label, 9, Color(0.8, 0.88, 0.96), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
	_txt(Vector2(x, y + 10.0), "%d%%" % int(round(val)), 9, col, HORIZONTAL_ALIGNMENT_RIGHT, bw, true, true)
	draw_rect(Rect2(x, y + 14.0, bw, 8.0), Color(0.08, 0.12, 0.2))
	draw_rect(Rect2(x, y + 14.0, bw * clampf(val / 100.0, 0.0, 1.0), 8.0), col)

# ------------------------------------------------------------------
# WAREHOUSE (-18°C)
# ------------------------------------------------------------------
func _draw_warehouse(w: float, h: float) -> void:
	if not _draw_tex("warehouse_bg", Rect2(0.0, 0.0, w, h)):
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.055, 0.095))

	var cold_a: float = clampf(engine.cold / 160.0, 0.0, 0.45)
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.12, 0.55, 0.92, cold_a))

	var ac_cx: float = w * 0.5
	var ac_y: float = h * 0.1 + 51.0 * (h / 720.0)
	for side_off in [-54.0, 54.0]:
		var fc := Vector2(ac_cx + float(side_off) * (w / 1280.0), ac_y)
		for bi in range(4):
			var a: float = _t * 9.0 + float(bi) * (PI * 0.5)
			draw_line(fc, fc + Vector2(cos(a), sin(a)) * 18.0 * (h / 720.0), C_CYAN, 2.5)

	engine.parcel_zones.clear()
	var target_idx: int = -1
	if engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"]):
		target_idx = int(engine.active_order["shelf_index"])

	for side in range(2):
		var rx: float = w * (0.04 if side == 0 else 0.68)
		var ry: float = h * 0.18
		var rw: float = w * 0.28
		var rh: float = h * 0.62
		var cell_h: float = rh / 3.0
		for row in range(3):
			var idx: int = side * 3 + row
			var sy: float = ry + float(row) * cell_h
			var shelf_r := Rect2(rx, sy, rw, cell_h)
			if idx == target_idx:
				var pulse: float = 0.5 + 0.5 * sin(_t * 10.0)
				draw_rect(shelf_r.grow(-4.0), Color(0.98, 0.72, 0.08, 0.25 + pulse * 0.22))
				draw_rect(shelf_r.grow(-4.0), C_LIME, false, 4.0)
				_txt(Vector2(shelf_r.position.x, shelf_r.position.y + cell_h * 0.56), "ВЗЯТЬ #%s" % str(engine.active_order["code"]), 20, Color(1.0, 0.96, 0.54), HORIZONTAL_ALIGNMENT_CENTER, rw, true, true)
			engine.parcel_zones.append({"shelf_index": idx, "rect": shelf_r})

	var p_alpha: float = clampf(engine.cold / 85.0, 0.0, 1.0)
	if p_alpha > 0.05:
		var u: float = minf(w / 1280.0, h / 720.0)
		var p_key: String = "platon_grimace" if engine.cold > 65.0 else "platon"
		_draw_sprite_pivoted(p_key, Vector2(w * 0.5, h * 0.54 + sin(_t * 2.4) * 10.0), 0.92 * u, Vector2(0.5, 0.55), Color(1, 1, 1, p_alpha))

	for flake in engine.snow:
		draw_rect(Rect2(float(flake["x"]) * w, float(flake["y"]) * h, float(flake["r"]) * 1.4, float(flake["r"]) * 1.4), Color(0.88, 0.95, 1.0, 0.7))

	_txt(Vector2(0.0, 48.0), "СКЛАД -18°C  ·  ХОЛОД %d%%" % int(engine.cold), 18, C_CYAN, HORIZONTAL_ALIGNMENT_CENTER, w, true, true)

# ------------------------------------------------------------------
# UNDER DESK
# ------------------------------------------------------------------
func _draw_under_desk(w: float, h: float) -> void:
	var u: float = minf(w / 1280.0, h / 720.0)
	if not _draw_tex("under_desk_bg", Rect2(0.0, 0.0, w, h)):
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.015, 0.018, 0.025))

	var slit_rect := Rect2(w * 0.16, h * 0.16, w * 0.68, h * 0.14)
	var slit_bottom: float = slit_rect.end.y
	var leg_sc: float = 0.95 * u
	var has_vis: bool = (
		engine.carriers["state"] == "atDesk"
		or (engine.ded["state"] not in ["away", "leaving"])
		or (engine.ussr["state"] not in ["away", "leaving"])
		or (engine.tumba["state"] not in ["away", "leaving"])
		or engine.mom["state"] == "angry"
	)

	# Subtle backlit floor glow through the narrow under-desk slit so visitor leg silhouettes read faintly
	draw_rect(slit_rect, Color(0.08, 0.14, 0.24, 0.68 if has_vis else 0.28))
	draw_rect(Rect2(slit_rect.position.x, slit_bottom - 4.0, slit_rect.size.x, 4.0), Color(0.28, 0.42, 0.62, 0.34 if has_vis else 0.14))

	if engine.carriers["state"] == "atDesk":
		var sweep: float = sin(_t * 2.7) * w * 0.16
		draw_circle(Vector2(w * 0.5 + sweep, slit_bottom - 10.0 * u), w * 0.17, Color(0.99, 0.85, 0.25, 0.36))
		_draw_sprite_pivoted("legs_carriers", Vector2(w * 0.43, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.75, 0.78, 0.86, 0.95))
		_draw_sprite_pivoted("legs_carriers", Vector2(w * 0.57, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.75, 0.78, 0.86, 0.95))
	elif engine.ded["state"] not in ["away", "leaving"]:
		draw_circle(Vector2(w * 0.5, slit_bottom - 18.0 * u), w * 0.09, Color(0.32, 0.52, 0.82, 0.26))
		_draw_sprite_pivoted("legs_ded", Vector2(w * 0.5, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.88, 0.92, 1.0, 0.92))
	elif engine.ussr["state"] not in ["away", "leaving"]:
		draw_circle(Vector2(w * 0.5, slit_bottom - 18.0 * u), w * 0.09, Color(0.58, 0.32, 0.32, 0.24))
		_draw_sprite_pivoted("legs_ussr", Vector2(w * 0.5, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.90, 0.90, 0.96, 0.92))
	elif engine.tumba["state"] not in ["away", "leaving"]:
		draw_circle(Vector2(w * 0.5, slit_bottom - 18.0 * u), w * 0.11, Color(0.72, 0.46, 0.24, 0.25))
		_draw_sprite_pivoted("legs_tumba", Vector2(w * 0.5, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.88, 0.90, 0.96, 0.92))
	elif engine.mom["state"] == "angry":
		draw_circle(Vector2(w * 0.5, slit_bottom - 18.0 * u), w * 0.09, Color(0.72, 0.22, 0.28, 0.28))
		_draw_sprite_pivoted("legs_mom", Vector2(w * 0.5, slit_bottom), leg_sc, Vector2(0.5, 0.91), Color(0.94, 0.88, 0.92, 0.92))

	var lit_r: float = minf(w, h) * 0.24
	for i in range(engine.cola_bottles.size()):
		var b: Dictionary = engine.cola_bottles[i]
		var bx: float = w * (0.28 + float(i) * 0.22)
		var by: float = h * 0.66
		if not bool(b["present"]):
			draw_rect(Rect2(bx - 36.0 * u, by - 76.0 * u, 72.0 * u, 112.0 * u), Color(0.58, 0.64, 0.72, 0.35), false, 2.0)
			_txt(Vector2(bx - 42.0 * u, by - 12.0 * u), "ПУСТО", 11, Color(0.58, 0.64, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 84.0 * u, true, true)
			continue

		var has_sp: bool = bool(b["has_spirit"])
		var prog: float = float(b["spirit_prog"])
		var m_dist: float = Vector2(engine.mouse_x, engine.mouse_y).distance_to(Vector2(bx, by))
		var lit: bool = engine.flashlight_on and m_dist < lit_r
		# Hide spirit aura, purple bubbles, AND infection progress bar unless directly lit by flashlight!
		var show_sp: bool = has_sp and lit
		_draw_sprite_pivoted("cola_spirit" if show_sp else "cola_clean", Vector2(bx, by), 1.05 * u, Vector2(0.5, 0.73))
		if lit:
			_draw_cola_bubbles(Vector2(bx, by), 1.05 * u, show_sp)
		if has_sp and prog > 0.0 and lit:
			var bw: float = 68.0 * u
			draw_rect(Rect2(bx - bw * 0.5, by - 112.0 * u, bw, 9.0 * u), Color(0.18, 0.06, 0.26))
			draw_rect(Rect2(bx - bw * 0.5, by - 112.0 * u, bw * clampf(prog, 0.0, 1.0), 9.0 * u), C_PURPLE)

	# Soft warm lens edge ring inside beam (the actual darkness mask is rendered by flashlight_mask.gdshader)
	if engine.flashlight_on:
		var m := Vector2(engine.mouse_x, engine.mouse_y)
		draw_circle(m, lit_r * 0.56, Color(1.0, 0.94, 0.70, 0.06))
		draw_arc(m, lit_r * 0.94, 0.0, TAU, 48, Color(1.0, 0.95, 0.76, 0.18), 2.0)

# ------------------------------------------------------------------
# UPGRADED INDUSTRIAL CCTV CAMERA TABLET
# ------------------------------------------------------------------
func _draw_camera_tablet(w: float, h: float) -> void:
	cam_zones.clear()
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.005, 0.012, 0.010, 0.58))

	var outer := Rect2(w * 0.032, h * 0.062, w * 0.936, h * 0.82)
	var border_main: Color = C_ROSE if bool(engine.sys_error["cams"]) else Color(0.54, 0.82, 0.24, 0.86)
	_draw_box_round(outer.grow(4.0), Color(0.0, 0.0, 0.0, 0.55), Color.TRANSPARENT, 14, 0)
	_draw_box_round(outer, Color(0.018, 0.030, 0.028, 0.98), border_main, 12, 2)

	# Top industrial CCTV status strip
	var hdr_h: float = 34.0
	var hdr_r := Rect2(outer.position.x + 12.0, outer.position.y + 8.0, outer.size.x - 24.0, hdr_h)
	_draw_box_round(hdr_r, Color(0.035, 0.062, 0.052, 0.96), Color(0.32, 0.56, 0.30, 0.35), 6, 1)

	var dot_on: bool = int(_t * 2.5) % 2 == 0
	draw_circle(Vector2(hdr_r.position.x + 14.0, hdr_r.get_center().y), 4.0, C_ROSE if bool(engine.sys_error["cams"]) else (C_LIME if dot_on else Color(0.22, 0.45, 0.18)))
	_txt(Vector2(hdr_r.position.x + 26.0, hdr_r.position.y + 22.0), "OZON CCTV v4.2  ·  ПВЗ №404", 11, C_LIME, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)

	# Signal strength bars
	var sig_x: float = hdr_r.position.x + 276.0
	var sig_ok: int = 1 if bool(engine.sys_error["cams"]) else (2 if engine.cam_glitch > 0.0 else 4)
	for bi in range(4):
		var bh: float = 6.0 + float(bi) * 3.5
		var bc: Color = (C_ROSE if sig_ok == 1 else C_LIME) if bi < sig_ok else Color(0.18, 0.24, 0.22)
		draw_rect(Rect2(sig_x + float(bi) * 6.0, hdr_r.end.y - 9.0 - bh, 4.0, bh), bc)

	# Live mini battery + system chips on right of header
	var bat_col: Color = C_ROSE if engine.battery < 25.0 else C_AMBER
	_txt(Vector2(hdr_r.position.x, hdr_r.position.y + 22.0), "БАТ %d%%  ·  %s  ·  ВЫТ: %s  ·  %s" % [
		int(engine.battery),
		engine.get_clock_text(),
		"СБОЙ" if bool(engine.sys_error["vent"]) else ("ВКЛ" if engine.vent_on else "ВЫКЛ"),
		"СБОЙ КАМ" if bool(engine.sys_error["cams"]) else "ОНЛАЙН"
	], 10, bat_col if engine.battery < 25.0 else Color(0.76, 0.90, 0.80), HORIZONTAL_ALIGNMENT_RIGHT, hdr_r.size.x - 14.0, true, true)

	var pad: float = 12.0
	var side_w: float = clampf(w * 0.245, 250.0, 316.0)
	var body_y: float = hdr_r.end.y + 10.0
	var body_h: float = outer.end.y - body_y - 12.0
	var feed_r := Rect2(outer.position.x + pad, body_y, outer.size.x - side_w - pad * 3.0, body_h)
	var side_r := Rect2(feed_r.end.x + pad, body_y, side_w, body_h)

	_draw_camera_feed(feed_r)
	_draw_camera_sidebar(side_r)

	# Subtle hover audio feedback for camera zones
	var cur_hover: String = ""
	var mp := Vector2(engine.mouse_x, engine.mouse_y)
	for z in cam_zones:
		var zd: Dictionary = z
		if (zd["rect"] as Rect2).has_point(mp):
			cur_hover = "%s_%s" % [str(zd["action"]), str(zd.get("cam", ""))]
			break
	if cur_hover != "" and cur_hover != _last_cam_hover_key:
		SoundEngine.ui_hover()
	_last_cam_hover_key = cur_hover

func _draw_camera_feed(inner: Rect2) -> void:
	var cam: int = engine.active_cam
	var cam_tex_map: Dictionary = {
		1: "cam1_bg",
		2: "cam2_grocery_bg",
		3: "cam3_warehouse_bg",
		4: "cam4_street_bg",
	}
	var pan_off: float = sin(_t * 0.36) * 10.0
	_draw_box_round(inner, Color(0.01, 0.02, 0.018), Color.TRANSPARENT, 6, 0)
	var tex_r := Rect2(inner.position.x - 10.0 + pan_off, inner.position.y, inner.size.x + 20.0, inner.size.y)
	_draw_tex(str(cam_tex_map.get(cam, "cam1_bg")), tex_r, Color(0.86, 0.96, 0.88, 1.0))

	# Clip-like clean dark edge masks along sides to hide subtle pan edge
	draw_rect(Rect2(inner.position.x - 12.0, inner.position.y, 12.0, inner.size.y), Color(0.018, 0.030, 0.028))
	draw_rect(Rect2(inner.end.x, inner.position.y, 12.0, inner.size.y), Color(0.018, 0.030, 0.028))

	# Mild CCTV vignette + scanlines
	var vig_h: float = inner.size.y * 0.14
	for i in range(4):
		var frac: float = 1.0 - float(i) / 4.0
		var vc := Color(0.0, 0.02, 0.015, 0.24 * frac)
		draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, vig_h * frac * 0.65), vc)
		draw_rect(Rect2(inner.position.x, inner.end.y - vig_h * frac * 0.72, inner.size.x, vig_h * frac * 0.72), vc)
	var scan_y: float = inner.position.y + fmod(_t * 78.0, inner.size.y)
	draw_rect(Rect2(inner.position.x, scan_y, inner.size.x, 18.0), Color(0.55, 1.0, 0.70, 0.055))
	for gi in range(18):
		var gx: float = inner.position.x + randf() * inner.size.x
		var gy: float = inner.position.y + randf() * inner.size.y
		draw_rect(Rect2(gx, gy, 2.0, 2.0), Color(0.75, 1.0, 0.82, 0.12))

	var cx: float = inner.get_center().x + pan_off * 0.5
	var cy_floor: float = inner.end.y - 34.0
	var u: float = inner.size.y / 540.0
	var mp := Vector2(engine.mouse_x, engine.mouse_y)

	if bool(engine.sys_error["cams"]):
		draw_rect(inner, Color(0.02, 0.03, 0.02, 0.92))
		_draw_box_round(Rect2(cx - 210.0, inner.get_center().y - 32.0, 420.0, 56.0), Color(0.22, 0.03, 0.05, 0.90), C_ROSE, 8, 2)
		_txt(Vector2(inner.position.x, inner.get_center().y + 3.0), "ПОТЕРЯ СИГНАЛА · ПОЧИНИТЕ КАМЕРЫ СПРАВА", 14, C_ROSE, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, true, true)
	elif cam == 1:
		var status_lbl: String = "У входной двери сейчас чисто"
		var status_col: Color = Color(0.72, 0.94, 0.78)
		var motion_rect := Rect2()
		if engine.carriers["state"] in ["outside", "atDesk"]:
			_draw_sprite_pivoted("carriers_searching" if engine.carriers["state"] == "atDesk" else "carriers_idle", Vector2(cx, cy_floor), 0.72 * u, Vector2(0.5, 0.955))
			status_lbl = "ТРЕВОГА: ПЕРЕВОЗЧИКИ У СТОЙКИ!" if engine.carriers["state"] == "atDesk" else "ВНИМАНИЕ: ПЕРЕВОЗЧИКИ У ДВЕРИ!"
			status_col = C_ROSE
			motion_rect = Rect2(cx - 96.0 * u, cy_floor - 285.0 * u, 192.0 * u, 280.0 * u)
		elif engine.ded["state"] not in ["away", "leaving"]:
			_draw_sprite_pivoted("ded_ready" if engine.ded["state"] == "ready" else "ded_typing", Vector2(cx, cy_floor), 0.72 * u, Vector2(0.5, 0.955))
			status_lbl = "Дед ждёт выдачи заказа" if engine.ded["state"] == "ready" else "Дед у входа (накапливается вонь!)"
			status_col = C_AMBER
			motion_rect = Rect2(cx - 72.0 * u, cy_floor - 265.0 * u, 144.0 * u, 260.0 * u)
		elif engine.ussr["state"] not in ["away", "leaving"]:
			var uk: String = "ussr_angry" if engine.ussr["state"] == "angry" else ("ussr_praising" if engine.ussr["state"] == "praising" else "ussr_idle")
			_draw_sprite_pivoted(uk, Vector2(cx, cy_floor), 0.72 * u, Vector2(0.5, 0.955))
			status_lbl = "СССР хвалит заказ!" if engine.ussr["state"] == "praising" else "«Рождён в СССР» у входа!"
			status_col = C_ROSE if engine.ussr["state"] == "angry" else C_AMBER
			motion_rect = Rect2(cx - 78.0 * u, cy_floor - 275.0 * u, 156.0 * u, 270.0 * u)
		elif engine.tumba["state"] not in ["away", "leaving"]:
			_draw_sprite_pivoted("tumba_carrying" if engine.tumba["state"] == "carrying" else "tumba_idle", Vector2(cx, cy_floor), 0.72 * u, Vector2(0.5, 0.955))
			status_lbl = "Тумба (30 лет) у стойки"
			status_col = C_AMBER
			motion_rect = Rect2(cx - 88.0 * u, cy_floor - 275.0 * u, 176.0 * u, 270.0 * u)
		elif engine.mom["state"] not in ["away", "leaving", "dressing"]:
			_draw_sprite_pivoted("mom_angry" if engine.mom["state"] == "angry" else "mom_idle", Vector2(cx, cy_floor), 0.72 * u, Vector2(0.5, 0.955))
			status_lbl = "Женщина с ребёнком у входа"
			status_col = C_ROSE if engine.mom["state"] == "angry" else C_AMBER
			motion_rect = Rect2(cx - 82.0 * u, cy_floor - 265.0 * u, 164.0 * u, 260.0 * u)
		if motion_rect.size.x > 0.0:
			var m_col: Color = C_ROSE if status_col == C_ROSE else C_LIME
			_draw_corner_brackets(motion_rect, 18.0 * u, m_col, 2.0)
			_txt(Vector2(motion_rect.position.x, motion_rect.position.y - 6.0), "MOTION DETECT", 9, m_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
		_draw_cam_bottom_bar(inner, status_lbl, status_col)
	elif cam == 2:
		var alive: int = 0
		for b in engine.cola_bottles:
			if bool(b["present"]):
				alive += 1
		var pill_r := Rect2(inner.position.x + 18.0, inner.position.y + 44.0, 152.0, 24.0)
		_draw_box_round(pill_r, Color(0.02, 0.08, 0.06, 0.86), C_CYAN * Color(1, 1, 1, 0.6), 5, 1)
		_txt(Vector2(pill_r.position.x, pill_r.position.y + 16.0), "НА СТОЛЕ: %d / 3 ШТ." % alive, 10, C_CYAN, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, true, true)

		# Track rail showing Cola delivery path
		var rail_x1: float = inner.position.x + inner.size.x * 0.16
		var rail_x2: float = inner.position.x + inner.size.x * 0.84
		var rail_y: float = inner.position.y + inner.size.y * 0.72
		draw_line(Vector2(rail_x1, rail_y), Vector2(rail_x2, rail_y), Color(0.42, 0.86, 0.68, 0.35), 2.0)
		draw_circle(Vector2(rail_x1, rail_y), 4.0, C_CYAN)
		draw_circle(Vector2(rail_x2, rail_y), 4.0, C_LIME)

		if engine.running_colas.size() == 0:
			var msg2: String = "Не хватает баклажек — нажмите «ПОЗВАТЬ КОЛУ 5Л» справа!" if alive < 3 else "Все 3 баклажки COLA 5L на месте под столом"
			_draw_cam_bottom_bar(inner, msg2, C_AMBER if alive < 3 else Color(0.72, 0.94, 0.78))
		else:
			_draw_cam_bottom_bar(inner, "Кликните по бегущей баклажке, чтобы ускорить её!", C_AMBER)
		for rc in engine.running_colas:
			var prog: float = float(rc["progress"])
			var rx: float = lerpf(rail_x1, rail_x2, prog)
			var ry: float = inner.position.y + inner.size.y * 0.65 - absf(sin(float(rc["leg_phase"]))) * 14.0 * u
			var bz := Rect2(rx - 52.0, ry - 108.0 * u, 104.0, 132.0 * u)
			if bz.has_point(mp):
				_draw_box_round(bz, Color(0.98, 0.78, 0.18, 0.16), C_AMBER, 8, 1)
			_draw_sprite_pivoted("cola_clean", Vector2(rx, ry), 0.92 * u, Vector2(0.5, 0.73))
			_draw_cola_bubbles(Vector2(rx, ry), 0.92 * u, false)
			_txt(Vector2(rx - 64.0, ry - 95.0 * u), "КЛИК — УСКОРИТЬ", 9, C_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 128.0, true, true)
			cam_zones.append({"rect": bz, "action": "boostCola"})
	elif cam == 3:
		var temp_v: float = -18.2 + sin(_t * 1.3) * 0.4
		var t_pill := Rect2(inner.position.x + 18.0, inner.position.y + 44.0, 132.0, 24.0)
		_draw_box_round(t_pill, Color(0.02, 0.08, 0.12, 0.88), C_CYAN * Color(1, 1, 1, 0.6), 5, 1)
		_txt(Vector2(t_pill.position.x, t_pill.position.y + 16.0), "TEMP: %.1f°C" % temp_v, 10, C_CYAN, HORIZONTAL_ALIGNMENT_CENTER, t_pill.size.x, true, true)

		var target_idx: int = int(engine.active_order["shelf_index"]) if (engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"])) else -1
		for idx in range(6):
			var side_i: int = idx / 3
			var row_i: int = idx % 3
			var rw: float = inner.size.x * 0.27
			var rh: float = (inner.size.y - 126.0 * u) / 3.0
			var rx3: float = inner.position.x + (inner.size.x * 0.075 if side_i == 0 else inner.size.x * 0.655)
			var ry3: float = inner.position.y + 78.0 * u + float(row_i) * rh
			var sr := Rect2(rx3, ry3 + 4.0, rw, rh - 10.0)
			if idx == target_idx:
				var p3: float = 0.5 + 0.5 * sin(_t * 9.0)
				_draw_box_round(sr, Color(0.92, 0.54, 0.04, 0.36 + p3 * 0.22), C_AMBER, 6, 2)
				_draw_corner_brackets(sr.grow(3.0), 14.0, Color(1.0, 0.94, 0.55), 2.5)
				_txt(Vector2(rx3, ry3 + rh * 0.54), "%s · #%s" % [str(GameData.SHELF_LABELS[idx]), str(engine.active_order["code"])], 12, Color(1, 0.96, 0.55), HORIZONTAL_ALIGNMENT_CENTER, rw, true, true)
			else:
				_draw_box_round(sr, Color(0.04, 0.08, 0.10, 0.26), Color(0.38, 0.62, 0.72, 0.28), 4, 1)
				_txt(Vector2(rx3, ry3 + rh * 0.54), str(GameData.SHELF_LABELS[idx]), 10, Color(0.58, 0.76, 0.86, 0.62), HORIZONTAL_ALIGNMENT_CENTER, rw, true, false)

		if engine.cold > 25.0:
			_draw_sprite_pivoted("platon", Vector2(cx, inner.position.y + inner.size.y * 0.56), 0.68 * u, Vector2(0.5, 0.55), Color(1, 1, 1, clampf(engine.cold / 100.0, 0.15, 0.85)))
		var msg3: String = ("НУЖНЫЙ ЗАКАЗ: #%s НА ПОЛКЕ %s" % [str(engine.active_order["code"]), str(GameData.SHELF_LABELS[target_idx])]) if target_idx >= 0 else "Активных заказов на складе сейчас нет"
		_draw_cam_bottom_bar(inner, msg3, C_AMBER if target_idx >= 0 else C_CYAN)
	elif cam == 4:
		for flake in engine.snow:
			draw_rect(Rect2(inner.position.x + float(flake["x"]) * inner.size.x, inner.position.y + float(flake["y"]) * inner.size.y, 2.5, 2.5), Color(0.86, 0.94, 1.0, 0.52))
		var carriers_near: bool = engine.carriers["state"] != "away" or float(engine.carriers["timer"]) < 10.0
		if carriers_near:
			var vx: float = inner.position.x + inner.size.x * 0.56 + sin(_t * 2.0) * 10.0
			var vy: float = inner.position.y + inner.size.y * 0.55
			# Sweeping warm headlight beam cones from the van
			draw_circle(Vector2(vx - 74.0 * u, vy + 24.0 * u), 76.0 * u, Color(1.0, 0.92, 0.56, 0.14))
			_draw_sprite_pivoted("cam4_van", Vector2(vx, vy), 1.05 * u, Vector2(0.57, 0.60))
			var dist_r := Rect2(inner.position.x + 18.0, inner.position.y + 44.0, 196.0, 26.0)
			var prox: float = 1.0 if engine.carriers["state"] != "away" else clampf(1.0 - float(engine.carriers["timer"]) / 10.0, 0.0, 1.0)
			_draw_box_round(dist_r, Color(0.14, 0.04, 0.05, 0.88), C_ROSE if prox > 0.65 else C_AMBER, 5, 1)
			draw_rect(Rect2(dist_r.position.x + 4.0, dist_r.end.y - 7.0, (dist_r.size.x - 8.0) * prox, 4.0), C_ROSE if prox > 0.65 else C_AMBER)
			_txt(Vector2(dist_r.position.x + 8.0, dist_r.position.y + 15.0), "ДИСТАНЦИЯ: %d%%" % int(prox * 100.0), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)
		var msg4: String = "На зимнем перекрёстке пока спокойно"
		if engine.carriers["state"] != "away":
			msg4 = "ТРЕВОГА: ПЕРЕВОЗЧИКИ УЖЕ У ВХОДА!"
		elif carriers_near:
			msg4 = "Фургон перевозчиков рядом (~%dс) — ЖМИТЕ ПРИМАНКУ!" % max(1, int(ceil(float(engine.carriers["timer"]))))
		_draw_cam_bottom_bar(inner, msg4, C_ROSE if engine.carriers["state"] != "away" else (C_AMBER if carriers_near else Color(0.66, 0.80, 0.88)))

	if engine.lure_active_cam == cam:
		for ri in range(2):
			var pulse_l: float = fmod(_t * 110.0 + float(ri) * 52.0, 104.0)
			draw_arc(inner.get_center(), 24.0 + pulse_l, 0.0, TAU, 36, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 1.0 - pulse_l / 110.0), 3.0)

	var cam_titles: Dictionary = {
		1: "КАМ 1 · ГЛАВНЫЙ ВХОД ПВЗ",
		2: "КАМ 2 · ПРОДУКТОВЫЙ 24/7",
		3: "КАМ 3 · СКЛАД -18°C (ПОЛКИ)",
		4: "КАМ 4 · НОЧНОЙ ПЕРЕКРЁСТОК",
	}
	var badge_r := Rect2(inner.position.x + 12.0, inner.position.y + 10.0, 266.0, 26.0)
	_draw_box_round(badge_r, Color(0.015, 0.032, 0.028, 0.82), Color(0.52, 0.88, 0.25, 0.4), 5, 1)
	_txt(Vector2(badge_r.position.x + 10.0, badge_r.position.y + 17.0), str(cam_titles.get(cam, "КАМ 1")), 11, C_LIME, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)

	var rec_r := Rect2(inner.end.x - 84.0, inner.position.y + 10.0, 72.0, 26.0)
	_draw_box_round(rec_r, Color(0.015, 0.032, 0.028, 0.82), Color(0.95, 0.25, 0.35, 0.45), 5, 1)
	if int(_t * 2.0) % 2 == 0:
		draw_circle(Vector2(rec_r.position.x + 16.0, rec_r.get_center().y), 4.5, C_ROSE)
	_txt(Vector2(rec_r.position.x + 28.0, rec_r.position.y + 17.0), "REC", 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, true)

	# Viewfinder corner brackets inside feed
	_draw_corner_brackets(inner.grow(-8.0), 22.0, Color(0.64, 0.92, 0.28, 0.65), 2.0)

	if engine.cam_burst > 0.0 or engine.cam_glitch > 0.0 or bool(engine.sys_error["cams"]):
		var count: int = 28 if bool(engine.sys_error["cams"]) else 12
		for _i in range(count):
			var gy: float = inner.position.y + randf() * inner.size.y
			draw_rect(Rect2(inner.position.x, gy, inner.size.x, 2.5 + randf() * 7.0), Color(0.75, 1.0, 0.85, 0.22))

	_draw_box_round(inner, Color.TRANSPARENT, C_ROSE if bool(engine.sys_error["cams"]) else Color(0.56, 0.88, 0.24, 0.78), 6, 2)

func _draw_cam_bottom_bar(inner: Rect2, text: String, col: Color) -> void:
	var br := Rect2(inner.position.x + 12.0, inner.end.y - 34.0, inner.size.x - 24.0, 26.0)
	_draw_box_round(br, Color(0.012, 0.024, 0.022, 0.86), Color(col.r, col.g, col.b, 0.42), 5, 1)
	_txt(Vector2(br.position.x, br.position.y + 17.0), text, 11, col, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true, true)

func _draw_camera_sidebar(side_r: Rect2) -> void:
	var mp := Vector2(engine.mouse_x, engine.mouse_y)
	_draw_box_round(side_r, Color(0.028, 0.056, 0.048), Color(0.52, 0.8, 0.22, 0.38), 8, 1)

	# Upgraded radar minimap box
	var map_r := Rect2(side_r.position.x + 12.0, side_r.position.y + 12.0, side_r.size.x - 24.0, minf(168.0, side_r.size.y * 0.34))
	_draw_box_round(map_r, Color(0.012, 0.030, 0.022), Color(0.32, 0.62, 0.38, 0.42), 6, 1)

	# Subtle animated radar pulse ring
	var rad_p: float = fmod(_t * 0.42, 1.0)
	draw_arc(map_r.get_center(), rad_p * minf(map_r.size.x, map_r.size.y) * 0.48, 0.0, TAU, 36, Color(0.42, 0.90, 0.38, (1.0 - rad_p) * 0.22), 1.5)

	draw_line(Vector2(map_r.position.x + 14.0, map_r.position.y + map_r.size.y * 0.50), Vector2(map_r.end.x - 14.0, map_r.position.y + map_r.size.y * 0.50), Color(0.16, 0.26, 0.30), 6.0)
	draw_line(Vector2(map_r.position.x + map_r.size.x * 0.50, map_r.position.y + 12.0), Vector2(map_r.position.x + map_r.size.x * 0.50, map_r.end.y - 12.0), Color(0.16, 0.26, 0.30), 6.0)

	var pvz_r := Rect2(map_r.position.x + map_r.size.x * 0.33, map_r.position.y + map_r.size.y * 0.57, map_r.size.x * 0.34, map_r.size.y * 0.30)
	_draw_box_round(pvz_r, C_OZON, Color(0.55, 0.80, 1.0, 0.7), 4, 1)
	_txt(Vector2(pvz_r.position.x, pvz_r.position.y + pvz_r.size.y * 0.62), "ПВЗ №404", 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, pvz_r.size.x, true, true)

	var alive_bottles: int = 0
	for b in engine.cola_bottles:
		if bool(b["present"]):
			alive_bottles += 1
	var nodes: Array = [
		{"cam": 1, "label": "К1", "nx": 0.50, "ny": 0.42, "alert": engine.carriers["state"] != "away" or engine.ded["state"] != "away" or engine.ussr["state"] != "away"},
		{"cam": 2, "label": "К2", "nx": 0.20, "ny": 0.24, "alert": alive_bottles < 3 or engine.running_colas.size() > 0},
		{"cam": 3, "label": "К3", "nx": 0.80, "ny": 0.24, "alert": (engine.active_order.size() > 0 and not bool(engine.active_order["picked_up"])) or engine.lure_active_cam == 3},
		{"cam": 4, "label": "К4", "nx": 0.22, "ny": 0.74, "alert": float(engine.carriers["timer"]) < 10.0 or engine.lure_active_cam == 4},
	]
	var blink: bool = int(_t * 4.0) % 2 == 0
	for n in nodes:
		var nd: Dictionary = n
		var nc: int = int(nd["cam"])
		var nr := Rect2(map_r.position.x + map_r.size.x * float(nd["nx"]) - 23.0, map_r.position.y + map_r.size.y * float(nd["ny"]) - 13.0, 46.0, 26.0)
		var act: bool = engine.active_cam == nc
		var al: bool = bool(nd["alert"])
		var hov: bool = nr.has_point(mp)
		var bg_n: Color = C_OZON if act else (Color(0.62, 0.12, 0.14) if (al and blink) else (Color(0.18, 0.26, 0.36) if hov else Color(0.10, 0.15, 0.20)))
		var bd_n: Color = Color(0.72, 0.90, 1.0) if (act or hov) else (C_ROSE if al else Color(0.36, 0.48, 0.54))
		_draw_box_round(nr, bg_n, bd_n, 4, 1)
		_txt(Vector2(nr.position.x, nr.position.y + 17.0), str(nd["label"]), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, true, true)
		cam_zones.append({"rect": nr, "action": "cam", "cam": nc})

	var cur_y: float = map_r.end.y + 12.0
	var cam_list: Array = [
		{"cam": 1, "name": "КАМ 1 · Главный вход", "alert": bool(nodes[0]["alert"])},
		{"cam": 2, "name": "КАМ 2 · Продуктовый 5л", "alert": bool(nodes[1]["alert"])},
		{"cam": 3, "name": "КАМ 3 · Склад -18°C", "alert": bool(nodes[2]["alert"])},
		{"cam": 4, "name": "КАМ 4 · Перекрёсток", "alert": bool(nodes[3]["alert"])},
	]
	for item in cam_list:
		var ci: Dictionary = item
		var cc: int = int(ci["cam"])
		var br := Rect2(side_r.position.x + 12.0, cur_y, side_r.size.x - 24.0, 32.0)
		var is_act: bool = engine.active_cam == cc
		var is_al: bool = bool(ci["alert"])
		var is_hov: bool = br.has_point(mp)
		var bg_b: Color = C_OZON if is_act else (Color(0.13, 0.20, 0.26) if is_hov else Color(0.06, 0.10, 0.13))
		var bd_b: Color = Color(0.68, 0.88, 1.0) if is_act else (Color(0.45, 0.72, 0.42) if is_hov else (C_ROSE * Color(1, 1, 1, 0.65) if is_al else Color(0.20, 0.28, 0.30)))
		_draw_box_round(br, bg_b, bd_b, 5, 1)
		if is_act:
			draw_rect(Rect2(br.position.x + 3.0, br.position.y + 6.0, 3.0, br.size.y - 12.0), C_LIME)
		_txt(Vector2(br.position.x + 12.0, br.position.y + 20.5), str(ci["name"]), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, is_act)
		if is_al:
			draw_circle(Vector2(br.end.x - 14.0, br.get_center().y), 4.0, C_ROSE if blink else C_AMBER)
		cam_zones.append({"rect": br, "action": "cam", "cam": cc})
		cur_y += 38.0

	var lure_cam: int = engine.active_cam if (engine.active_cam == 3 or engine.active_cam == 4) else 4
	var lure_ready: bool = engine.lure_cooldown <= 0.0 and not bool(engine.sys_error["cams"])
	var lr := Rect2(side_r.position.x + 12.0, cur_y + 6.0, side_r.size.x - 24.0, 38.0)
	var lr_hov: bool = lr.has_point(mp)
	_draw_box_round(lr, Color(0.88, 0.49, 0.04) if (lure_ready and lr_hov) else (Color(0.76, 0.40, 0.02) if lure_ready else Color(0.12, 0.13, 0.14)), Color(1.0, 0.92, 0.58) if lure_ready else Color(0.32, 0.34, 0.34), 6, 1)
	if not lure_ready and engine.lure_cooldown > 0.0:
		var cd_frac: float = clampf(1.0 - engine.lure_cooldown / 12.0, 0.0, 1.0)
		draw_rect(Rect2(lr.position.x + 3.0, lr.end.y - 6.0, (lr.size.x - 6.0) * cd_frac, 3.0), C_AMBER)
	var lure_txt: String = ("ПРИМАНКА · КАМ %d" % lure_cam) if lure_ready else ("ПЕРЕЗАРЯДКА: %dс" % int(ceil(engine.lure_cooldown)))
	_txt(Vector2(lr.position.x, lr.position.y + 23.0), lure_txt, 11, Color.WHITE if lure_ready else Color(0.68, 0.68, 0.66), HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, true, true)
	cam_zones.append({"rect": lr, "action": "lure", "cam": lure_cam})
	cur_y += 52.0

	if alive_bottles + engine.running_colas.size() < 3:
		var cr := Rect2(side_r.position.x + 12.0, cur_y + 4.0, side_r.size.x - 24.0, 36.0)
		var cr_hov: bool = cr.has_point(mp)
		_draw_box_round(cr, Color(0.04, 0.68, 0.48) if cr_hov else Color(0.02, 0.52, 0.36), Color(0.45, 0.96, 0.78, 0.8), 6, 1)
		_txt(Vector2(cr.position.x, cr.position.y + 22.0), "ПОЗВАТЬ КОЛУ 5Л", 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true, true)
		cam_zones.append({"rect": cr, "action": "callCola"})
		cur_y += 44.0

	var close_r := Rect2(side_r.position.x + 12.0, side_r.end.y - 46.0, side_r.size.x - 24.0, 36.0)
	var cl_hov: bool = close_r.has_point(mp)
	_draw_box_round(close_r, Color(0.42, 0.10, 0.14) if cl_hov else Color(0.28, 0.07, 0.11), C_ROSE * Color(1, 1, 1, 0.9 if cl_hov else 0.72), 6, 1)
	_txt(Vector2(close_r.position.x, close_r.position.y + 22.0), "ЗАКРЫТЬ ПЛАНШЕТ", 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, close_r.size.x, true, true)
	cam_zones.append({"rect": close_r, "action": "close"})

# ------------------------------------------------------------------
# REPAIR MONITOR OVERLAY
# ------------------------------------------------------------------
func _draw_repair_overlay(w: float, h: float) -> void:
	draw_rect(Rect2(w * 0.14, h * 0.12, w * 0.72, h * 0.72), Color(0.03, 0.045, 0.075, 0.96))
	draw_rect(Rect2(w * 0.14, h * 0.12, w * 0.72, h * 0.72), C_AMBER, false, 3.0)
	_txt(Vector2(w * 0.14, h * 0.19), "СЕРВИСНЫЙ МОНИТОР ПОЧИНКИ", 22, C_AMBER, HORIZONTAL_ALIGNMENT_CENTER, w * 0.72, true, true)
	if engine.sys_rebooting != "":
		var bar_r := Rect2(w * 0.26, h * 0.68, w * 0.48, 22.0)
		draw_rect(bar_r, Color(0.1, 0.14, 0.2))
		draw_rect(Rect2(bar_r.position, Vector2(bar_r.size.x * engine.sys_reboot_prog, bar_r.size.y)), C_LIME)
		_txt(Vector2(w * 0.14, h * 0.65), "ПЕРЕЗАГРУЗКА... %d%% (ВЫЙТИ НЕЛЬЗЯ!)" % int(engine.sys_reboot_prog * 100.0), 15, C_LIME, HORIZONTAL_ALIGNMENT_CENTER, w * 0.72, true, true)

# ------------------------------------------------------------------
# SCREAMERS (ALL 7 ORIGINAL DUAL-FRAME STROBE SCREAMERS)
# ------------------------------------------------------------------
func _draw_screamer_scene(w: float, h: float) -> void:
	var frame_idx: int = int(_t * 18.0) % 2
	var who: String = engine.screamer_who
	var key: String = "screamer_%s_%d" % [who, frame_idx]
	if get_sprite(key) == null:
		key = "screamer_ded_0"

	var shake_on: bool = bool(SaveManager.settings.get("shake", true))
	var shake_x: float = (randf() - 0.5) * 44.0 if shake_on else 0.0
	var shake_y: float = (randf() - 0.5) * 32.0 if shake_on else 0.0
	var zoom: float = 1.04 + clampf((1.45 - engine.screamer_timer) * 0.16, 0.0, 0.26)
	var dw: float = w * zoom
	var dh: float = h * zoom
	_draw_tex(key, Rect2((w - dw) * 0.5 + shake_x, (h - dh) * 0.5 + shake_y, dw, dh))

# ------------------------------------------------------------------
# ENDINGS
# ------------------------------------------------------------------
func _draw_ending_scene(w: float, h: float) -> void:
	if engine.ending_type == "fire":
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.035, 0.025, 0.02))
		var pulse_f: float = 0.5 + 0.5 * sin(_t * 4.2)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.55, 0.14, 0.02, 0.06 + pulse_f * 0.05))
		return
	var key: String = "ending_vkusno" if engine.ending_type == "vkusno" else "ending_fired"
	if not _draw_tex(key, Rect2(0.0, 0.0, w, h)):
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.14, 0.08) if engine.ending_type == "vkusno" else Color(0.06, 0.08, 0.16))

func _draw_wall_vent(pan_x: float, w: float, h: float, sx: float, sy: float, u: float) -> void:
	var vx: float = pan_x + w * 0.16 - 56.0 * sx
	var vy: float = h * 0.11 + 60.0 * sy
	var vw: float = 112.0 * sx
	var vh: float = 48.0 * sy
	var vcx: float = vx + vw * 0.5
	var vcy: float = vy + vh * 0.5
	var is_err: bool = bool(engine.sys_error["vent"])
	var is_on: bool = engine.vent_on and not is_err
	var border_c: Color = C_ROSE if is_err else (Color(0.32, 0.8, 0.98, 0.88) if is_on else Color(0.24, 0.34, 0.48, 0.65))

	draw_rect(Rect2(vx, vy, vw, vh), border_c, false, 2.2 * u)
	if is_on:
		draw_rect(Rect2(vx + 3.0 * sx, vy + 3.0 * sy, vw - 6.0 * sx, vh - 6.0 * sy), Color(0.14, 0.65, 0.95, 0.18 + 0.08 * sin(_t * 9.0)))
		for si in range(4):
			var sly: float = vy + (9.0 + float(si) * 10.0) * sy
			draw_rect(Rect2(vx + 8.0 * sx, sly, vw - 16.0 * sx, 2.2 * sy), Color(0.55, 0.88, 1.0, 0.55))
		# Suction animation: air streaks & dust wisps pulled straight IN into the vent slats (NO fan propeller!)
		for i in range(11):
			var fi: float = float(i)
			var ph: float = fmod(_t * (1.2 + float(i % 3) * 0.25) + fi * 0.19, 1.0)
			var spread: float = (fi / 10.0) * PI * 1.1 - PI * 0.05
			var dist_far: float = lerpf(98.0, 4.0, ph) * u
			var px: float = vcx + cos(spread) * dist_far * 0.95
			var py: float = vcy + 14.0 * sy + sin(spread) * dist_far * 0.85
			var px2: float = vcx + cos(spread) * maxf(0.0, dist_far - 18.0 * u) * 0.95
			var py2: float = vcy + 14.0 * sy + sin(spread) * maxf(0.0, dist_far - 18.0 * u) * 0.85
			var al: float = sin(ph * PI) * 0.66
			var col: Color = Color(0.42, 0.88, 0.65, al * 0.85) if (engine.stink > 22.0 and i % 2 == 0) else Color(0.58, 0.88, 1.0, al)
			draw_line(Vector2(px, py), Vector2(px2, py2), col, (1.5 + ph * 1.1) * u)
			draw_circle(Vector2(px2, py2), (1.6 + (1.0 - ph) * 1.7) * u, col)
	elif is_err:
		var pulse_e: float = 0.35 + 0.45 * absf(sin(_t * 6.0))
		draw_rect(Rect2(vx + 3.0 * sx, vy + 3.0 * sy, vw - 6.0 * sx, vh - 6.0 * sy), Color(0.95, 0.22, 0.28, pulse_e * 0.30))

	var lbl: String = "СБОЙ ВЫТЯЖКИ" if is_err else ("ВЫТЯЖКА ВКЛ" if is_on else "ВЫТЯЖКА")
	var lbl_c: Color = C_ROSE if is_err else (Color(0.52, 0.86, 1.0) if is_on else Color(0.54, 0.64, 0.78))
	_txt(Vector2(vx - 16.0, vy + vh + 15.0 * sy), lbl, 10, lbl_c, HORIZONTAL_ALIGNMENT_CENTER, vw + 32.0, true, true)

func _draw_cola_bubbles(pivot_pos: Vector2, sc: float, haunted: bool) -> void:
	for i in range(12):
		var fi: float = float(i)
		var spd: float = 0.50 + float(i % 4) * 0.15 + (0.28 if haunted else 0.0)
		var ph: float = fmod(_t * spd + fi * 0.27, 1.0)
		var bx: float = pivot_pos.x + (sin(fi * 2.17) * 19.0 + sin(_t * 3.2 + fi * 1.65) * 4.5) * sc
		var by: float = pivot_pos.y + (20.0 - ph * 72.0) * sc
		var br: float = (1.6 + float(i % 3) * 1.2) * sc * (0.65 + 0.55 * sin(ph * PI))
		var al: float = sin(ph * PI) * (0.82 if haunted else 0.72)
		var bcol: Color = Color(0.84, 0.48, 1.0, al) if haunted else Color(1.0, 0.86, 0.54, al)
		draw_circle(Vector2(bx, by), br, bcol)
		if br > 2.1 * sc:
			draw_circle(Vector2(bx - br * 0.28, by - br * 0.28), br * 0.34, Color(1.0, 1.0, 1.0, al * 0.68))

# ------------------------------------------------------------------
# ATMOSPHERE OVERLAYS
# ------------------------------------------------------------------
func _draw_atmosphere(w: float, h: float) -> void:
	var bright: float = clampf(float(SaveManager.settings.get("brightness", 1.0)), 0.75, 1.45)
	if bright < 0.99:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, (1.0 - bright) * 0.78))
	elif bright > 1.01:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.92, 0.96, 1.0, (bright - 1.0) * 0.25))

	# Soft breathing corner vignette for subtle horror tension
	var dread: float = clampf(maxf(engine.stink, engine.cold) / 100.0, 0.0, 1.0)
	var edge_a: float = 0.24 + dread * 0.16 + 0.03 * sin(_t * 1.8)
	var edge_c: Color = Color(0.02, 0.10, 0.20, edge_a) if engine.cold > 45.0 else Color(0.0, 0.0, 0.0, edge_a)
	var bw: float = w * 0.12
	var bh: float = h * 0.14
	for i in range(5):
		var frac: float = 1.0 - float(i) / 5.0
		var col: Color = Color(edge_c.r, edge_c.g, edge_c.b, edge_c.a * frac * 0.40)
		draw_rect(Rect2(0.0, 0.0, bw * frac, h), col)
		draw_rect(Rect2(w - bw * frac, 0.0, bw * frac, h), col)
		draw_rect(Rect2(0.0, 0.0, w, bh * frac), col)
		draw_rect(Rect2(0.0, h - bh * frac, w, bh * frac), col)

	if engine.stink > 25.0:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.35, 0.72, 0.15, clampf((engine.stink - 25.0) / 180.0, 0.0, 0.35)))
	if engine.cold > 25.0:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.15, 0.65, 1.0, clampf((engine.cold - 25.0) / 180.0, 0.0, 0.35)))
	if engine.screen_pulse > 0.2:
		var pulse: float = 0.5 + 0.5 * sin(_t * 9.0)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.85, 0.08, 0.14, engine.screen_pulse * pulse * 0.22))
	if engine.hit_flash > 0.0:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(1.0, 1.0, 1.0, engine.hit_flash * 0.45))
