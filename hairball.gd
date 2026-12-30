extends "res://desktop_item.gd"
# 털뭉치 하나. 떨어지고, 끌 수 있다.

signal grabbed
signal released(ball: Window)

const PetView := preload("res://pet_view.gd")
const GRAVITY := 1800.0
const ART := [
	"....####....",
	"..##oooo##..",
	".#oodooooo#.",
	"#oodooodddo#",
	"#odooodooodo",
	"#ooodddoooo#",
	"#oodooooddo#",
	"#odooodddoo#",
	".#oodddooo#.",
	"..##oooo##..",
	"....####....",
]

var golden := false
var dragging := false
var drag_offset := Vector2i.ZERO
var pos := Vector2.ZERO
var velocity_y := 0.0
var screen := 0


func setup(is_golden: bool, center: Vector2i, screen_id: int) -> void:
	golden = is_golden
	screen = screen_id
	var screen_scale := DisplayServer.screen_get_scale(screen)
	setup_window(Vector2i(12, ART.size()), 3.0 * screen_scale)
	var colors := {"#": Color("5a4038"), "o": Color("b9a89c"), "d": Color("8d776b")}
	if golden:
		colors = {"#": Color("8a5a00"), "o": Color("ffd84a"), "d": Color("f0a81e")}
	sprite.texture = PetView.pixel_art(ART, colors)
	pos = Vector2(center - size / 2)
	window_input.connect(_on_window_input)


func _process(delta: float) -> void:
	if golden:   # 황금 털뭉치는 반짝인다
		var glow := 1.0 + 0.3 * absf(sin(Time.get_ticks_msec() / 200.0))
		sprite.modulate = Color(glow, glow, glow)
	if dragging:
		pos = Vector2(DisplayServer.mouse_get_position() - drag_offset)
	else:
		var area := DisplayServer.screen_get_usable_rect(screen)
		var floor_y := float(area.end.y - size.y)
		velocity_y += GRAVITY * DisplayServer.screen_get_scale(screen) * delta
		pos.y += velocity_y * delta
		if pos.y >= floor_y:
			pos.y = floor_y
			velocity_y = 0.0
		pos.x = clampf(pos.x, area.position.x, maxf(area.position.x, area.end.x - size.x))
	position = Vector2i(pos)


func _on_window_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		dragging = true
		velocity_y = 0.0
		drag_offset = DisplayServer.mouse_get_position() - position
		grabbed.emit()
	elif dragging:
		dragging = false
		released.emit(self)
