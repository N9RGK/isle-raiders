class_name CameraRig
extends Node3D
## Orbits the island. Drag to turn, wheel or pinch to zoom, arrow keys or Q and E to turn.

signal tapped(at: Vector2)
signal painted(at: Vector2)  # while paint is on: the finger or mouse is down here
signal paint_lifted(keep: bool)  # keep is false when it turned out to be two fingers turning the island

const DRAG_START := 10.0

var camera := Camera3D.new()
var yaw := 0.7
var pitch := 0.72
var distance := 27.0
var _yaw := 0.7
var _pitch := 0.72
var _distance := 27.0
var _pressed_at := Vector2.INF
var _dragging := false
var _touches := {}
var _pinch := 0.0
var _shake := 0.0
var paint := false  # one finger paints and two turn the island (or the right mouse button)
var _painting := false
var farthest := 36.0
var _framed := 0
var aside := 0.0  # slides the picture sideways, to leave room for the menu


func _ready() -> void:
	camera.fov = 24.0
	camera.far = 180.0
	add_child(camera)


func frame_island(size: int) -> void:
	farthest = 36.0 * maxf(1.0, size / 13.0)
	if size != _framed:  # step back for a bigger island, but leave the view alone when the same one is drawn again
		_framed = size
		distance = 27.0 * maxf(1.0, size / 13.0 * 0.82)
		_distance = distance
	position = Vector3(size / 2.0, 0.5, size / 2.0)


func shake(amount: float) -> void:
	_shake = minf(_shake + amount, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch = 0.0
		if paint and _touches.size() == 2:
			_pressed_at = Vector2.INF
			if _painting:
				_painting = false
				paint_lifted.emit(false)
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var p: Array = _touches.values()
			var gap: float = p[0].distance_to(p[1])
			if _pinch > 0.0:
				distance = clampf(distance * _pinch / maxf(gap, 1.0), 13.0, farthest)
			_pinch = gap
			_dragging = true
			if paint:
				yaw += event.relative.x * 0.003
				pitch = clampf(pitch + event.relative.y * 0.002, 0.38, 1.45)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			distance = maxf(13.0, distance * 0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			distance = minf(farthest, distance * 1.08)
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if paint and event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed and _touches.size() < 2:
					_painting = true
					painted.emit(event.position)
				elif not event.pressed and _painting:
					_painting = false
					paint_lifted.emit(true)
			elif event.pressed:
				_pressed_at = event.position
				_dragging = event.button_index != MOUSE_BUTTON_LEFT
			else:
				if not _dragging and _pressed_at != Vector2.INF:
					tapped.emit(event.position)
				_pressed_at = Vector2.INF
				_dragging = false
	elif event is InputEventMouseMotion and _painting:
		painted.emit(event.position)
	elif event is InputEventMouseMotion and _pressed_at != Vector2.INF:
		if not _dragging and event.position.distance_to(_pressed_at) > DRAG_START:
			_dragging = true
		if _dragging and _touches.size() < 2:
			yaw += event.relative.x * 0.006
			pitch = clampf(pitch + event.relative.y * 0.004, 0.38, 1.45)


func _process(delta: float) -> void:
	var turn := 0.0
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if not typing and (Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_Q)):
		turn -= 1.0
	if not typing and (Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_E)):
		turn += 1.0
	yaw += turn * delta * 1.8
	var k := 1.0 - exp(-delta * 12.0)
	_yaw = lerpf(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	_distance = lerpf(_distance, distance, k)
	var out := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	# Tall, narrow screens need to stand farther back to fit the island.
	var view := get_viewport().get_visible_rect().size
	var back := maxf(1.0, 1.35 / maxf(0.3, view.x / view.y))
	camera.position = out * _distance * back
	camera.look_at(global_position)
	_shake = maxf(0.0, _shake - delta * 0.6)
	camera.h_offset = aside + sin(Time.get_ticks_msec() * 0.06) * _shake
	camera.v_offset = cos(Time.get_ticks_msec() * 0.071) * _shake - _distance * 0.012
