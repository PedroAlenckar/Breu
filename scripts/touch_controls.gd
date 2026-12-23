extends Control
class_name TouchControls

# Automatic multi-touch HUD for iPhone / Safari / Android / Touchscreens.
# Stays 100% hidden and inert on Desktop PC (keyboard + mouse).
# Uses native InputEventScreenTouch / InputEventScreenDrag tracking by finger index
# so walking, camera look, and holding [E] to brace the door all work simultaneously!

signal touch_mode_activated
signal look_dragged(relative: Vector2)
signal interact_pressed
signal interact_hold_changed(holding: bool)
signal crouch_toggled
signal notebook_toggled
signal pause_requested

const JOY_OUTER_RADIUS: float = 72.0
const JOY_KNOB_RADIUS: float = 28.0
const JOY_DEADZONE: float = 0.10
const JOY_SPRINT_THRESHOLD: float = 0.85

var touch_enabled: bool = false
var gameplay_active: bool = false

var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var is_holding_interact: bool = false

var _joy_touch_id: int = -1
var _joy_default_center: Vector2 = Vector2(150.0, 565.0)
var _joy_center: Vector2 = Vector2(150.0, 565.0)
var _joy_knob: Vector2 = Vector2(150.0, 565.0)

var _look_touch_id: int = -1
var _interact_touch_id: int = -1
var _crouch_touch_id: int = -1
var _notes_touch_id: int = -1
var _pause_touch_id: int = -1

var _btn_interact: PanelContainer
var _lbl_interact: Label
var _btn_crouch: PanelContainer
var _lbl_crouch: Label
var _btn_notes: PanelContainer
var _btn_pause: PanelContainer

var _sb_idle: StyleBoxFlat
var _sb_active: StyleBoxFlat
var _sb_highlight: StyleBoxFlat
var _sb_crouch_on: StyleBoxFlat

var _interact_available: bool = false
var _crouch_active_visual: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_build_styles()
	_build_buttons()
	_layout_controls()
	
	touch_enabled = _detect_touch_device()
	visible = false
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_controls()

func _layout_controls() -> void:
	var vp = get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		return
	# Extra horizontal safe-area margin on ultrawide phones (e.g. iPhone 14 Pro Max Dynamic Island)
	var is_ultrawide = (vp.x / max(vp.y, 1.0)) > 1.85
	var safe_x = 64.0 if is_ultrawide else 28.0
	var safe_top = 22.0
	var safe_bottom = 34.0
	
	_joy_default_center = Vector2(safe_x + 112.0, vp.y - safe_bottom - 110.0)
	if _joy_touch_id == -1:
		_joy_center = _joy_default_center
		_joy_knob = _joy_default_center
	
	if _btn_interact:
		_btn_interact.position = Vector2(vp.x - safe_x - 100.0, vp.y - safe_bottom - 120.0)
	if _btn_crouch:
		_btn_crouch.position = Vector2(vp.x - safe_x - 224.0, vp.y - safe_bottom - 82.0)
	if _btn_notes:
		_btn_notes.position = Vector2(vp.x - safe_x - 104.0, safe_top)
	if _btn_pause:
		_btn_pause.position = Vector2(safe_x, safe_top)
	queue_redraw()

static func _detect_touch_device() -> bool:
	return (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or OS.has_feature("web_ios")
		or OS.has_feature("web_android")
	)

func _build_styles() -> void:
	_sb_idle = StyleBoxFlat.new()
	_sb_idle.bg_color = Color(0.05, 0.055, 0.052, 0.48)
	_sb_idle.border_color = Color(0.62, 0.64, 0.58, 0.42)
	_sb_idle.set_border_width_all(1)
	_sb_idle.set_corner_radius_all(10)
	_sb_idle.set_content_margin_all(6)
	
	_sb_active = StyleBoxFlat.new()
	_sb_active.bg_color = Color(0.28, 0.10, 0.08, 0.72)
	_sb_active.border_color = Color(0.92, 0.46, 0.36, 0.85)
	_sb_active.set_border_width_all(2)
	_sb_active.set_corner_radius_all(10)
	_sb_active.set_content_margin_all(6)
	
	_sb_highlight = StyleBoxFlat.new()
	_sb_highlight.bg_color = Color(0.14, 0.13, 0.08, 0.65)
	_sb_highlight.border_color = Color(0.95, 0.84, 0.50, 0.82)
	_sb_highlight.set_border_width_all(2)
	_sb_highlight.set_corner_radius_all(10)
	_sb_highlight.set_content_margin_all(6)
	
	_sb_crouch_on = StyleBoxFlat.new()
	_sb_crouch_on.bg_color = Color(0.16, 0.20, 0.14, 0.68)
	_sb_crouch_on.border_color = Color(0.72, 0.84, 0.62, 0.80)
	_sb_crouch_on.set_border_width_all(2)
	_sb_crouch_on.set_corner_radius_all(10)
	_sb_crouch_on.set_content_margin_all(6)

func _make_touch_panel(pos: Vector2, sz: Vector2, text: String, font_sz: int, circular: bool = false) -> Array:
	var p = PanelContainer.new()
	p.position = pos
	p.size = sz
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = _sb_idle.duplicate()
	if circular:
		sb.set_corner_radius_all(int(sz.x * 0.5))
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	
	var lbl = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color(0.86, 0.86, 0.80, 0.88))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(lbl)
	return [p, lbl]

func _build_buttons() -> void:
	# Bottom-Right: Main Interact / Hold-Door Button ("E")
	var inter = _make_touch_panel(Vector2(1142, 520), Vector2(96, 96), "E\nUSAR", 17, true)
	_btn_interact = inter[0]
	_lbl_interact = inter[1]
	
	# Bottom-Right (to the left of E): Crouch Toggle
	var crouch = _make_touch_panel(Vector2(1018, 558), Vector2(106, 58), "AGACHAR", 14, false)
	_btn_crouch = crouch[0]
	_lbl_crouch = crouch[1]
	
	# Top-Right: Clue Notebook Toggle
	var notes = _make_touch_panel(Vector2(1152, 22), Vector2(104, 44), "NOTAS", 14, false)
	_btn_notes = notes[0]
	
	# Top-Left: Pause Menu
	var pause = _make_touch_panel(Vector2(24, 22), Vector2(104, 44), "PAUSA", 14, false)
	_btn_pause = pause[0]

func set_gameplay_active(active: bool) -> void:
	gameplay_active = active
	visible = touch_enabled and gameplay_active
	if not active:
		reset_inputs()
	queue_redraw()

func update_visual_hints(has_prompt: bool, is_crouched: bool, is_door_forced: bool) -> void:
	if not touch_enabled:
		return
	_interact_available = has_prompt
	_crouch_active_visual = is_crouched
	
	if _lbl_interact:
		if is_door_forced:
			_lbl_interact.text = "SEGURE\nPORTA"
		else:
			_lbl_interact.text = "E\nUSAR"
	
	if _btn_interact:
		var target_sb: StyleBoxFlat
		if is_holding_interact:
			target_sb = _sb_active.duplicate()
		elif has_prompt or is_door_forced:
			target_sb = _sb_highlight.duplicate()
		else:
			target_sb = _sb_idle.duplicate()
		target_sb.set_corner_radius_all(48)
		_btn_interact.add_theme_stylebox_override("panel", target_sb)
	
	if _btn_crouch:
		var c_sb = _sb_crouch_on if is_crouched else _sb_idle
		_btn_crouch.add_theme_stylebox_override("panel", c_sb)
	if _lbl_crouch:
		_lbl_crouch.text = "LEVANTAR" if is_crouched else "AGACHAR"

func reset_inputs() -> void:
	_joy_touch_id = -1
	_look_touch_id = -1
	_interact_touch_id = -1
	_crouch_touch_id = -1
	_notes_touch_id = -1
	_pause_touch_id = -1
	move_vector = Vector2.ZERO
	is_sprinting = false
	if is_holding_interact:
		is_holding_interact = false
		interact_hold_changed.emit(false)
	_joy_center = _joy_default_center
	_joy_knob = _joy_default_center
	queue_redraw()

func _input(event: InputEvent) -> void:
	# Auto-activate touch mode if any real touch arrives (covers iPadOS desktop-mode Safari!)
	if event is InputEventScreenTouch and not touch_enabled:
		touch_enabled = true
		touch_mode_activated.emit()
		visible = gameplay_active
		queue_redraw()
	
	if not touch_enabled or not gameplay_active:
		return
	
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		var idx: int = event.index
		if event.pressed:
			# 1. Check action buttons first
			if _btn_pause.get_global_rect().grow(10.0).has_point(pos):
				_pause_touch_id = idx
				pause_requested.emit()
				get_viewport().set_input_as_handled()
				return
			if _btn_notes.get_global_rect().grow(10.0).has_point(pos):
				_notes_touch_id = idx
				notebook_toggled.emit()
				get_viewport().set_input_as_handled()
				return
			if _btn_interact.get_global_rect().grow(14.0).has_point(pos):
				_interact_touch_id = idx
				is_holding_interact = true
				interact_hold_changed.emit(true)
				interact_pressed.emit()
				get_viewport().set_input_as_handled()
				return
			if _btn_crouch.get_global_rect().grow(12.0).has_point(pos):
				_crouch_touch_id = idx
				crouch_toggled.emit()
				get_viewport().set_input_as_handled()
				return
			
			# 2. Left 44% of screen -> Virtual Movement Joystick
			var vp_w = get_viewport_rect().size.x
			var vp_h = get_viewport_rect().size.y
			if pos.x < vp_w * 0.44 and _joy_touch_id == -1:
				_joy_touch_id = idx
				_joy_center = Vector2(
					clamp(pos.x, 96.0, vp_w * 0.36),
					clamp(pos.y, 180.0, vp_h - 96.0)
				)
				_joy_knob = _joy_center
				move_vector = Vector2.ZERO
				is_sprinting = false
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			
			# 3. Right side of screen -> Camera Look Drag
			if _look_touch_id == -1:
				_look_touch_id = idx
				get_viewport().set_input_as_handled()
				return
		else:
			if idx == _joy_touch_id:
				_joy_touch_id = -1
				move_vector = Vector2.ZERO
				is_sprinting = false
				_joy_center = _joy_default_center
				_joy_knob = _joy_default_center
				queue_redraw()
				get_viewport().set_input_as_handled()
			elif idx == _look_touch_id:
				_look_touch_id = -1
				get_viewport().set_input_as_handled()
			elif idx == _interact_touch_id:
				_interact_touch_id = -1
				if is_holding_interact:
					is_holding_interact = false
					interact_hold_changed.emit(false)
				get_viewport().set_input_as_handled()
			elif idx == _crouch_touch_id:
				_crouch_touch_id = -1
				get_viewport().set_input_as_handled()
			elif idx == _notes_touch_id:
				_notes_touch_id = -1
				get_viewport().set_input_as_handled()
			elif idx == _pause_touch_id:
				_pause_touch_id = -1
				get_viewport().set_input_as_handled()
	
	elif event is InputEventScreenDrag:
		var idx: int = event.index
		if idx == _joy_touch_id:
			var delta_v = event.position - _joy_center
			var dist = delta_v.length()
			var clamped_dist = min(dist, JOY_OUTER_RADIUS)
			var dir = delta_v / max(dist, 0.001)
			_joy_knob = _joy_center + dir * clamped_dist
			var norm_mag = clamped_dist / JOY_OUTER_RADIUS
			if norm_mag < JOY_DEADZONE:
				move_vector = Vector2.ZERO
				is_sprinting = false
			else:
				move_vector = dir * norm_mag
				is_sprinting = (norm_mag >= JOY_SPRINT_THRESHOLD)
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif idx == _look_touch_id:
			look_dragged.emit(event.relative)
			get_viewport().set_input_as_handled()

func _draw() -> void:
	if not touch_enabled or not gameplay_active:
		return
	var active = (_joy_touch_id != -1)
	var base_fill = Color(0.04, 0.045, 0.042, 0.42 if active else 0.24)
	var ring_col = Color(0.88, 0.78, 0.56, 0.62) if is_sprinting else Color(0.68, 0.70, 0.65, 0.45 if active else 0.26)
	var knob_fill = Color(0.76, 0.76, 0.70, 0.52 if active else 0.28)
	
	draw_circle(_joy_center, JOY_OUTER_RADIUS, base_fill)
	draw_arc(_joy_center, JOY_OUTER_RADIUS, 0.0, TAU, 36, ring_col, 2.0, true)
	draw_circle(_joy_knob, JOY_KNOB_RADIUS, knob_fill)
	draw_arc(_joy_knob, JOY_KNOB_RADIUS, 0.0, TAU, 24, ring_col, 1.5, true)
