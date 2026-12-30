extends Node2D
# 펫의 상태와 움직임. 데이터(pet_data), 화면(pet_view), 메뉴(pet_menu)를 연결한다.

const PetData := preload("res://pet_data.gd")
const PetView := preload("res://pet_view.gd")
const PetMenu := preload("res://pet_menu.gd")
const Hairballs := preload("res://hairballs.gd")
const Shop := preload("res://shop.gd")

const WALK_SPEED := 60.0   # 초당 걷는 거리
const GRAVITY := 1800.0    # 떨어지는 가속도
const JUMP_SPEED := 450.0

enum State { WALK, REST, SLEEP }

var data := PetData.new()
var view := PetView.new()
var menu := PetMenu.new()
var hairballs := Hairballs.new()
var shop := Shop.new()

var state := State.WALK
var state_time := 5.0      # 지금 상태가 끝날 때까지 남은 시간(초)

var pos := Vector2.ZERO
var velocity_y := 0.0
var direction := 1
var jumping := false
var dragging := false
var drag_offset := Vector2i.ZERO
var press_mouse := Vector2i.ZERO

@onready var window: Window = get_window()


func _ready() -> void:
	pos = Vector2(window.position)
	data.load_data()

	add_child(view)
	view.setup($Sprite2D)
	view.set_pet(data.pet_id())
	apply_size()
	setup_menu()
	add_child(hairballs)
	hairballs.setup(data)
	add_child(shop)
	shop.setup(data)
	shop.snack_bought.connect(be_happy)
	shop.hat_changed.connect(view.set_hat)
	menu.shop_requested.connect(shop.open)
	view.set_hat(data.hat)
	change_state(State.WALK)


func setup_menu() -> void:
	# 작은 펫 창에 메뉴가 잘리지 않게 별도 창으로 띄운다
	get_viewport().gui_embed_subwindows = false
	add_child(menu)
	menu.setup(screen_scale())
	menu.pet_selected.connect(_on_pet_selected)
	menu.size_selected.connect(_on_size_selected)
	menu.feed_requested.connect(feed)
	menu.quit_requested.connect(get_tree().quit)


func screen_scale() -> float:
	return DisplayServer.screen_get_scale(window.current_screen)


# 창 크기를 바꾸면 안의 그림도 같이 커지고 작아진다
func apply_size() -> void:
	# 레티나 화면에서도 같은 크기로 보이게 화면 배율을 곱한다
	var old_height := window.size.y
	window.size = Vector2i(Vector2(128, 128) * screen_scale() * data.size_factor())
	pos.y += old_height - window.size.y   # 발 위치는 그대로
	window.position = Vector2i(pos)


func _on_pet_selected(index: int) -> void:
	data.select_pet(index)
	view.set_pet(data.pet_id())


func _on_size_selected(index: int) -> void:
	data.select_size(index)
	apply_size()


# ── 상태 ──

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


# ── 반응 ──

func stroke() -> void:
	if data.add_pet_point() and randf() < PetData.STROKE_DROP_CHANCE:
		drop_hairball()
	be_happy()


func drop_hairball() -> void:
	var center := window.position + window.size / 2
	hairballs.drop(center, window.current_screen)


func feed() -> void:
	data.feed()
	be_happy()


func be_happy() -> void:
	change_state(State.REST)   # 앉아서 좋아한다
	state_time = 2.0
	view.show_heart()
	if data.can_jump():
		jump()


func jump() -> void:
	if jumping:
		return
	jumping = true
	velocity_y = -JUMP_SPEED * screen_scale()
	pos.y -= 1.0               # 바닥에서 살짝 띄우면 중력이 나머지를 처리한다


# ── 매 프레임 ──

func current_anim(falling: bool) -> int:
	if jumping:
		return PetView.Anim.JUMP
	if dragging or falling:
		return PetView.Anim.HELD
	match state:
		State.REST:
			return PetView.Anim.REST
		State.SLEEP:
			return PetView.Anim.SLEEP
	return PetView.Anim.WALK


func _process(delta: float) -> void:
	data.add_play_time(delta)
	if hairballs.is_drop_time(delta):
		drop_hairball()
	view.update_effects(delta, data.is_hungry(), state == State.SLEEP)
	if menu.visible:          # 메뉴를 고르는 동안은 멈춘다
		return
	if dragging:
		pos = Vector2(DisplayServer.mouse_get_position() - drag_offset)
		window.position = Vector2i(pos)
		view.animate(delta, current_anim(false), direction)
		return

	# Dock과 메뉴바를 뺀 영역
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var floor_y := float(area.end.y - window.size.y)

	var falling := pos.y < floor_y
	if falling:
		velocity_y += GRAVITY * screen_scale() * delta
		pos.y = minf(pos.y + velocity_y * delta, floor_y)
	else:
		velocity_y = 0.0
		pos.y = floor_y
		jumping = false
		update_state(delta)
		if state == State.WALK:
			walk(delta, area)

	view.animate(delta, current_anim(falling), direction)
	window.position = Vector2i(pos)


func walk(delta: float, area: Rect2i) -> void:
	pos.x += direction * WALK_SPEED * screen_scale() * delta
	if pos.x <= area.position.x:
		direction = 1
	elif pos.x >= area.end.x - window.size.x:
		direction = -1


# ── 마우스 ──

func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		menu.open(data)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			grab()
		else:
			release()


func grab() -> void:
	dragging = true
	jumping = false
	velocity_y = 0.0
	press_mouse = DisplayServer.mouse_get_position()
	drag_offset = press_mouse - window.position
	change_state(State.WALK)   # 잡으면 깨어난다


func release() -> void:
	dragging = false
	# 거의 안 움직이고 뗐으면 쓰다듬기로 본다
	var moved := Vector2(DisplayServer.mouse_get_position() - press_mouse).length()
	if moved < 6.0 * screen_scale():
		stroke()
