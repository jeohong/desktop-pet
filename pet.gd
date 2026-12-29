extends Node2D

const WALK_SPEED := 60.0   # 초당 걷는 거리
const GRAVITY := 1800.0    # 떨어지는 가속도

enum State { WALK, REST, SLEEP }

const SAVE_PATH := "user://pet.cfg"
const PETS := ["cat", "dog"]
const PET_NAMES := ["고양이", "강아지"]
const MENU_QUIT := 100
const MENU_FEED := 101
const MENU_AFFINITY := 102
const MENU_SIZE := 200         # 200, 201, 202 = 작게, 보통, 크게
const SIZES := [0.75, 1.0, 1.5]
const SIZE_NAMES := ["작게", "보통", "크게"]
const PET_POINTS := 1          # 쓰다듬기 친밀도
const FEED_POINTS := 5         # 밥 주기 친밀도
const PET_COOLDOWN := 60       # 쓰다듬기 점수는 1분에 한 번
const POINTS_PER_LEVEL := 10
const JUMP_LEVEL := 2          # 이 레벨부터 기분 좋으면 점프

var affinity := [0, 0]         # PETS 순서대로 따로 저장
var last_pet_point := [0, 0]
var jumping := false
var size_index := 1
const HUNGER_SECONDS := 3 * 60 * 60   # 3시간

var bubble := Sprite2D.new()   # 배고플 때 뜨는 밥그릇 말풍선
var last_fed := 0              # 마지막으로 밥 먹은 시각(유닉스 시간)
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
	apply_size()
	set_pet(pet_index)
	setup_menu(screen_scale)

	setup_heart()
	setup_bubble()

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


# 창 크기를 바꾸면 안의 그림도 같이 커지고 작아진다
func apply_size() -> void:
	var screen_scale := DisplayServer.screen_get_scale(window.current_screen)
	var old_height := window.size.y
	window.size = Vector2i(Vector2(128, 128) * screen_scale * SIZES[size_index])
	pos.y += old_height - window.size.y   # 발 위치는 그대로
	window.position = Vector2i(pos)


func load_choice() -> void:
	var now := int(Time.get_unix_time_from_system())
	last_fed = now
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		pet_index = clampi(config.get_value("pet", "index", 0), 0, PETS.size() - 1)
		last_fed = config.get_value("pet", "last_fed", now)
		size_index = clampi(config.get_value("pet", "size", 1), 0, SIZES.size() - 1)
		for i in PETS.size():
			affinity[i] = config.get_value("affinity", PETS[i], 0)
	save_choice()


func save_choice() -> void:
	var config := ConfigFile.new()
	config.set_value("pet", "index", pet_index)
	config.set_value("pet", "last_fed", last_fed)
	config.set_value("pet", "size", size_index)
	for i in PETS.size():
		config.set_value("affinity", PETS[i], affinity[i])
	config.save(SAVE_PATH)


func setup_menu(screen_scale: float) -> void:
	# 작은 펫 창에 메뉴가 잘리지 않게 별도 창으로 띄운다
	get_viewport().gui_embed_subwindows = false
	for i in PETS.size():
		menu.add_radio_check_item(PET_NAMES[i], i)
	menu.add_separator()
	for i in SIZES.size():
		menu.add_radio_check_item(SIZE_NAMES[i], MENU_SIZE + i)
	menu.add_separator()
	menu.add_item("", MENU_AFFINITY)       # 글자는 열 때마다 채운다
	menu.set_item_disabled(menu.get_item_index(MENU_AFFINITY), true)
	menu.add_item("밥 주기", MENU_FEED)
	menu.add_item("종료", MENU_QUIT)
	menu.add_theme_font_size_override("font_size", int(14 * screen_scale))
	menu.id_pressed.connect(_on_menu_pressed)
	add_child(menu)


func open_menu() -> void:
	for i in PETS.size():
		menu.set_item_checked(i, i == pet_index)
	# 배고플 때만 밥을 줄 수 있다
	menu.set_item_disabled(menu.get_item_index(MENU_FEED), not is_hungry())
	for i in SIZES.size():
		menu.set_item_checked(menu.get_item_index(MENU_SIZE + i), i == size_index)
	menu.set_item_text(menu.get_item_index(MENU_AFFINITY),
			"친밀도 Lv.%d (%d점)" % [level(), affinity[pet_index]])
	menu.reset_size()
	menu.position = DisplayServer.mouse_get_position() - Vector2i(0, menu.size.y)
	menu.popup()


func _on_menu_pressed(id: int) -> void:
	if id == MENU_QUIT:
		get_tree().quit()
		return
	if id == MENU_FEED:
		feed()
		return
	if id >= MENU_SIZE:
		size_index = id - MENU_SIZE
		apply_size()
		save_choice()
		return
	set_pet(id)
	save_choice()


# 상태에 맞는 줄(row)의 그림을 순서대로 보여준다
func animate(delta: float, falling: bool) -> void:
	anim_time += delta
	var row := 0
	var fps := 8.0
	if jumping:
		fps = 12.0            # 점프 중에는 걷는 그림을 빠르게
	elif dragging or falling:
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


# 흰 말풍선 안에 밥그릇을 도트로 그린다
func setup_bubble() -> void:
	var shape := [
		".#########.",
		"#ooooooooo#",
		"#ooofffooo#",
		"#oofffffoo#",
		"#obbbbbbbo#",
		"#oobbbbboo#",
		"#ooooooooo#",
		".#########.",
		"....#o#....",
		".....#.....",
	]
	var colors := {
		"#": Color(0.23, 0.14, 0.12), "o": Color.WHITE,
		"f": Color(0.72, 0.48, 0.25), "b": Color(0.35, 0.6, 0.9),
	}
	var image := Image.create_empty(11, shape.size(), false, Image.FORMAT_RGBA8)
	for y in shape.size():
		for x in 11:
			if colors.has(shape[y][x]):
				image.set_pixel(x, y, colors[shape[y][x]])
	bubble.texture = ImageTexture.create_from_image(image)
	bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bubble.scale = Vector2(3, 3)
	bubble.position = Vector2(26, 24)
	bubble.visible = false
	add_child(bubble)


func is_hungry() -> bool:
	return int(Time.get_unix_time_from_system()) - last_fed >= HUNGER_SECONDS


func level() -> int:
	return 1 + affinity[pet_index] / POINTS_PER_LEVEL


# 클릭으로 쓰다듬었을 때: 점수는 쿨타임, 반응은 매번
func stroke() -> void:
	var now := int(Time.get_unix_time_from_system())
	if now - last_pet_point[pet_index] >= PET_COOLDOWN:
		last_pet_point[pet_index] = now
		affinity[pet_index] += PET_POINTS
		save_choice()
	pet_the_pet()


func jump() -> void:
	if jumping:
		return
	jumping = true
	var screen_scale := DisplayServer.screen_get_scale(window.current_screen)
	velocity_y = -450.0 * screen_scale
	pos.y -= 1.0               # 바닥에서 살짝 띄우면 중력이 나머지를 처리한다


func feed() -> void:
	last_fed = int(Time.get_unix_time_from_system())
	affinity[pet_index] += FEED_POINTS
	save_choice()
	pet_the_pet()              # 먹고 나면 하트


func pet_the_pet() -> void:
	change_state(State.REST)   # 앉아서 좋아한다
	state_time = 2.0
	heart_left = HEART_TIME
	if level() >= JUMP_LEVEL:
		jump()


func update_heart(delta: float) -> void:
	heart_left = maxf(heart_left - delta, 0.0)
	heart.visible = heart_left > 0.0
	var progress := 1.0 - heart_left / HEART_TIME
	heart.position = Vector2(64, 36 - 22 * progress)   # 위로 떠오르며
	heart.modulate.a = 1.0 - progress * progress       # 점점 사라진다


func _process(delta: float) -> void:
	update_heart(delta)
	bubble.visible = is_hungry()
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
		jumping = false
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
				stroke()
		else:
			press_mouse = DisplayServer.mouse_get_position()
			velocity_y = 0.0
			jumping = false
			change_state(State.WALK)   # 잡으면 깨어난다
			drag_offset = DisplayServer.mouse_get_position() - window.position
