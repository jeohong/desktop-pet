extends Node2D

const WALK_SPEED := 60.0   # 초당 걷는 거리
const GRAVITY := 1800.0    # 떨어지는 가속도

enum State { WALK, REST, SLEEP }

var state := State.WALK
var state_time := 5.0      # 지금 상태가 끝날 때까지 남은 시간(초)
var zzz := Label.new()

var pos := Vector2.ZERO
var velocity_y := 0.0
var direction := 1
var dragging := false
var drag_offset := Vector2i.ZERO

@onready var sprite: Sprite2D = $Sprite2D
@onready var window: Window = get_window()


func _ready() -> void:
	# 레티나 화면에서도 같은 크기로 보이게 화면 배율을 곱한다
	var screen_scale := DisplayServer.screen_get_scale(window.current_screen)
	window.size = Vector2i(Vector2(128, 128) * screen_scale)
	pos = Vector2(window.position)

	zzz.text = "Zzz"
	zzz.position = Vector2(80, 4)
	zzz.add_theme_font_size_override("font_size", 24)
	zzz.add_theme_color_override("font_outline_color", Color.BLACK)
	zzz.add_theme_constant_override("outline_size", 6)
	add_child(zzz)
	change_state(State.WALK)


func change_state(next: State) -> void:
	state = next
	match state:
		State.WALK:
			state_time = randf_range(4.0, 10.0)
			direction = 1 if randf() < 0.5 else -1
		State.REST:
			state_time = randf_range(2.0, 5.0)
		State.SLEEP:
			state_time = randf_range(6.0, 12.0)

	# 잘 때는 납작하게 눕고 Zzz를 띄운다
	var sleeping := state == State.SLEEP
	sprite.scale = Vector2(1.0, 0.7) if sleeping else Vector2.ONE
	sprite.position.y = 83.2 if sleeping else 64.0
	zzz.visible = sleeping


func update_state(delta: float) -> void:
	state_time -= delta
	if state_time > 0.0:
		return
	match state:
		State.WALK:
			change_state(State.REST)
		State.REST:
			change_state(State.SLEEP if randf() < 0.4 else State.WALK)
		State.SLEEP:
			change_state(State.WALK)


func _process(delta: float) -> void:
	if dragging:
		pos = Vector2(DisplayServer.mouse_get_position() - drag_offset)
		window.position = Vector2i(pos)
		return

	var screen_scale := DisplayServer.screen_get_scale(window.current_screen)
	# Dock과 메뉴바를 뺀 영역
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var floor_y := float(area.end.y - window.size.y)

	if pos.y < floor_y:
		velocity_y += GRAVITY * screen_scale * delta
		pos.y = minf(pos.y + velocity_y * delta, floor_y)
	else:
		velocity_y = 0.0
		pos.y = floor_y
		update_state(delta)
		if state == State.WALK:
			pos.x += direction * WALK_SPEED * screen_scale * delta
			if pos.x <= area.position.x:
				direction = 1
			elif pos.x >= area.end.x - window.size.x:
				direction = -1

	sprite.flip_h = direction < 0
	window.position = Vector2i(pos)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			velocity_y = 0.0
			change_state(State.WALK)   # 잡으면 깨어난다
			drag_offset = DisplayServer.mouse_get_position() - window.position
