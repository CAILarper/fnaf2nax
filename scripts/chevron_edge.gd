class_name ChevronEdge
extends Control

signal activated

var direction: String = "left" # left | right | up | down
var edge_label: String = ""
var accent_color: Color = Color(0.55, 0.85, 0.98)
var base_alpha: float = 0.24
var hovered: bool = false
var alert_pulse: bool = false
var disabled_state: bool = false
var hover_armed: bool = true
var rearm_timer: float = 0.0
var cooldown: float = 0.0
var cooldown_duration: float = 1.0
var _t: float = 0.0
var _hover_mix: float = 0.0
var _mono_font: Font

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists("res://assets/fonts/IBMPlexMono-Bold.ttf"):
		_mono_font = load("res://assets/fonts/IBMPlexMono-Bold.ttf") as Font
	if _mono_font == null:
		_mono_font = ThemeDB.fallback_font
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func reset_latch() -> void:
	hover_armed = not hovered
	rearm_timer = 0.0
	cooldown = 0.45

func trigger_cooldown(sec: float = -1.0) -> void:
	cooldown = cooldown_duration if sec < 0.0 else sec
	hover_armed = false

func _on_mouse_entered() -> void:
	hovered = true
	rearm_timer = 0.0
	if disabled_state or cooldown > 0.0:
		return
	SoundEngine.ui_hover()
	if not hover_armed:
		return
	hover_armed = false
	cooldown = cooldown_duration
	SoundEngine.ui_click()
	activated.emit()

func _on_mouse_exited() -> void:
	hovered = false
	rearm_timer = 0.16

func _gui_input(event: InputEvent) -> void:
	if disabled_state or cooldown > 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		hover_armed = false
		cooldown = cooldown_duration
		SoundEngine.ui_click()
		activated.emit()
		accept_event()

func _process(delta: float) -> void:
	_t += delta
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)
	if rearm_timer > 0.0:
		rearm_timer -= delta
		if rearm_timer <= 0.0 and not hovered:
			hover_armed = true
	var inactive: bool = disabled_state or cooldown > 0.0
	mouse_default_cursor_shape = Control.CURSOR_ARROW if inactive else Control.CURSOR_POINTING_HAND
	var target: float = 1.0 if (hovered and not inactive) else 0.0
	_hover_mix = lerpf(_hover_mix, target, clampf(delta * 10.0, 0.0, 1.0))
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 4.0 or h < 4.0:
		return

	var cooling: bool = cooldown > 0.0 and not disabled_state
	var pulse: float = (0.5 + 0.5 * sin(_t * 6.0)) if (alert_pulse and not cooling) else 0.0
	var bg_a: float = lerpf(0.20 + pulse * 0.18, 0.56, _hover_mix)
	var line_a: float = lerpf(base_alpha + 0.14 + pulse * 0.44, 0.98, _hover_mix)
	if disabled_state:
		bg_a = 0.08
		line_a = 0.18
	elif cooling:
		bg_a = 0.09
		line_a = 0.24

	var col := Color(accent_color.r, accent_color.g, accent_color.b, line_a)
	if alert_pulse and not hovered and not cooling and not disabled_state:
		col = Color(0.98, 0.36, 0.34, line_a)

	# Sleek rounded translucent FNaF-style frame
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent_color.r * 0.12, accent_color.g * 0.14, accent_color.b * 0.18, bg_a)
	sb.border_color = Color(col.r, col.g, col.b, clampf(line_a * 0.68, 0.15, 0.92))
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	draw_style_box(sb, Rect2(0.0, 0.0, w, h))

	# Subtle 1-second cooldown bar so deactivation reads clearly
	if cooling:
		var frac: float = clampf(cooldown / maxf(0.001, cooldown_duration), 0.0, 1.0)
		if direction == "left" or direction == "right":
			var bh: float = (h - 12.0) * frac
			draw_rect(Rect2(3.0, h - 6.0 - bh, 3.0, bh), Color(accent_color.r, accent_color.g, accent_color.b, 0.55))
		else:
			var bw: float = (w - 16.0) * frac
			draw_rect(Rect2(8.0, h - 4.0, bw, 2.5), Color(accent_color.r, accent_color.g, accent_color.b, 0.55))

	var lw: float = lerpf(2.0, 3.0, _hover_mix)
	var cx: float = w * 0.5
	var cy: float = h * 0.5

	if direction == "left" or direction == "right":
		var sgn: float = -1.0 if direction == "left" else 1.0
		var half_h: float = minf(h * 0.28, 86.0)
		var span_x: float = minf(w * 0.24, 12.0)
		var shift: float = sin(_t * 3.2) * 2.0 * _hover_mix
		for idx in range(2):
			var ox: float = cx + (float(idx) - 0.5) * (span_x * 1.15) + shift * sgn
			var tip := Vector2(ox + span_x * 0.55 * sgn, cy)
			var top := Vector2(ox - span_x * 0.55 * sgn, cy - half_h)
			var bot := Vector2(ox - span_x * 0.55 * sgn, cy + half_h)
			draw_line(top, tip, col, lw, true)
			draw_line(tip, bot, col, lw, true)
		if edge_label != "" and _mono_font != null:
			draw_string(_mono_font, Vector2(0.0, h - 14.0), edge_label, HORIZONTAL_ALIGNMENT_CENTER, w, 9, Color(col.r, col.g, col.b, clampf(line_a, 0.28, 0.98)))
	else:
		var sgn_y: float = -1.0 if direction == "up" else 1.0
		var half_w: float = 20.0
		var span_y: float = 6.5
		var shift_y: float = sin(_t * 3.2) * 1.5 * _hover_mix
		for side_x in [-1.0, 1.0]:
			var bx: float = cx + side_x * minf(w * 0.32, 130.0)
			for idx in range(2):
				var oy: float = cy + (float(idx) - 0.5) * (span_y * 1.05) + shift_y * sgn_y
				var tip_y := Vector2(bx, oy + span_y * 0.5 * sgn_y)
				var lpt := Vector2(bx - half_w, oy - span_y * 0.5 * sgn_y)
				var rpt := Vector2(bx + half_w, oy - span_y * 0.5 * sgn_y)
				draw_line(lpt, tip_y, col, lw, true)
				draw_line(tip_y, rpt, col, lw, true)
		if edge_label != "" and _mono_font != null:
			draw_string(_mono_font, Vector2(0.0, cy + 4.5), edge_label, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.95, 0.97, 1.0, clampf(line_a + 0.15, 0.32, 1.0)))
