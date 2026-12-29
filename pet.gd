extends Node2D

const WALK_SPEED := 60.0   # 초당 걷는 거리
const GRAVITY := 1800.0    # 떨어지는 가속도

enum State { WALK, REST, SLEEP }

const SAVE_PATH := "user://pet.cfg"
const PETS := ["cat", "dog"]
const PET_NAMES := ["고양이", "강아지"]
const MENU_QUIT := 100
const HEART_TIME := 1.2     # 하트가 떠 있는 시간(초)

var heart := Sprite2D.new()
var heart_left := 0.0
var press_mouse := Vector2i.ZERO

var pet_index := 0
var anim_time := 0.0
var menu := PopupMenu.new()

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

	# 도트가 흐려지지 않게 그대로 확대한다
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(4, 4)
	sprite.position = Vector2(64, 64)
	load_choice()
	set_pet(pet_index)
	setup_menu(screen_scale)

	setup_heart()

	zzz.text = "Zzz"
	zzz.position = Vector2(84, 40)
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

	zzz.visible = state == State.SLEEP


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


func set_pet(index: int) -> void:
	pet_index = index
	sprite.texture = load("res://%s.png" % PETS[index])
	sprite.hframes = 4
	sprite.vframes = 4


func load_choice() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		pet_index = clampi(config.get_value("pet", "index", 0), 0, PETS.size() - 1)


func save_choice() -> void:
	var config := ConfigFile.new()
	config.set_value("pet", "index", pet_index)
	config.save(SAVE_PATH)


func setup_menu(screen_scale: float) -> void:
	# 작은 펫 창에 메뉴가 잘리지 않게 별도 창으로 띄운다
	get_viewport().gui_embed_subwindows = false
	for i in PETS.size():
		menu.add_radio_check_item(PET_NAMES[i], i)
	menu.add_separator()
	menu.add_item("종료", MENU_QUIT)
	menu.add_theme_font_size_override("font_size", int(14 * screen_scale))
	menu.id_pressed.connect(_on_menu_pressed)
	add_child(menu)


func open_menu() -> void:
	for i in PETS.size():
		menu.set_item_checked(i, i == pet_index)
	menu.reset_size()
	menu.position = DisplayServer.mouse_get_position() - Vector2i(0, menu.size.y)
	menu.popup()


func _on_menu_pressed(id: int) -> void:
	if id == MENU_QUIT:
		get_tree().quit()
		return
	set_pet(id)
	save_choice()


# 상태에 맞는 줄(row)의 그림을 순서대로 보여준다
func animate(delta: float, falling: bool) -> void:
	anim_time += delta
	var row := 0
	var fps := 8.0
	if dragging or falling:
		row = 3
		fps = 6.0
	elif state == State.REST:
		row = 1
		fps = 2.0
	elif state == State.SLEEP:
		row = 2
		fps = 1.5
	sprite.frame = row * 4 + int(anim_time * fps) % 4
	sprite.flip_h = direction < 0


# 그림 파일 없이 도트 하트를 코드로 만든다
func setup_heart() -> void:
	var shape := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	var image := Image.create_empty(7, 6, false, Image.FORMAT_RGBA8)
	for y in shape.size():
		for x in 7:
			if shape[y][x] == "#":
				image.set_pixel(x, y, Color(1.0, 0.35, 0.45))
	heart.texture = ImageTexture.create_from_image(image)
	heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	heart.scale = Vector2(4, 4)
	heart.visible = false
	add_child(heart)


func pet_the_pet() -> void:
	change_state(State.REST)   # 앉아서 좋아한다
	state_time = 2.0
	heart_left = HEART_TIME


func update_heart(delta: float) -> void:
	heart_left = maxf(heart_left - delta, 0.0)
	heart.visible = heart_left > 0.0
	var progress := 1.0 - heart_left / HEART_TIME
	heart.position = Vector2(64, 36 - 22 * progress)   # 위로 떠오르며
	heart.modulate.a = 1.0 - progress * progress       # 점점 사라진다


func _process(delta: float) -> void:
	update_heart(delta)
	if menu.visible:          # 메뉴를 고르는 동안은 멈춘다
		return
	if dragging:
		animate(delta, false)
		pos = Vector2(DisplayServer.mouse_get_position() - drag_offset)
		window.position = Vector2i(pos)
		return

	var screen_scale := DisplayServer.screen_get_scale(window.current_screen)
	# Dock과 메뉴바를 뺀 영역
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var floor_y := float(area.end.y - window.size.y)

	var falling := pos.y < floor_y
	if falling:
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

	animate(delta, falling)
	window.position = Vector2i(pos)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		open_menu()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if not dragging:
			# 거의 안 움직이고 뗐으면 쓰다듬기로 본다
			var moved := Vector2(DisplayServer.mouse_get_position() - press_mouse).length()
			if moved < 6.0 * DisplayServer.screen_get_scale(window.current_screen):
				pet_the_pet()
		else:
			press_mouse = DisplayServer.mouse_get_position()
			velocity_y = 0.0
			change_state(State.WALK)   # 잡으면 깨어난다
			drag_offset = DisplayServer.mouse_get_position() - window.position
