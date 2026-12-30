extends PopupMenu
# 우클릭 메뉴. 무엇을 골랐는지 시그널로 알리기만 한다.

signal pet_selected(index: int)
signal size_selected(index: int)
signal feed_requested
signal shop_requested
signal play_requested
signal flag_requested
signal quit_requested

const PetData := preload("res://pet_data.gd")
const ID_QUIT := 100
const ID_FEED := 101
const ID_AFFINITY := 102
const ID_COINS := 103
const ID_SHOP := 104
const ID_PLAY := 105
const ID_FLAG := 106
const ID_SIZE := 200        # 200, 201, 202 = 작게, 보통, 크게


func setup(screen_scale: float) -> void:
	for i in PetData.PETS.size():
		add_radio_check_item(PetData.PET_NAMES[i], i)
	add_separator()
	for i in PetData.SIZES.size():
		add_radio_check_item(PetData.SIZE_NAMES[i], ID_SIZE + i)
	add_separator()
	add_item("", ID_AFFINITY)       # 글자는 열 때마다 채운다
	set_item_disabled(get_item_index(ID_AFFINITY), true)
	add_item("", ID_COINS)
	set_item_disabled(get_item_index(ID_COINS), true)
	add_item("밥 주기", ID_FEED)
	add_item("놀아주기", ID_PLAY)
	add_item("깃발 흔들기", ID_FLAG)
	add_item("상점", ID_SHOP)
	add_item("종료", ID_QUIT)
	add_theme_font_size_override("font_size", int(14 * screen_scale))
	id_pressed.connect(_on_id_pressed)


func open(data: PetData, playing: bool) -> void:
	set_item_text(get_item_index(ID_PLAY), "놀이 그만" if playing else "놀아주기")
	for i in PetData.PETS.size():
		set_item_checked(get_item_index(i), i == data.pet_index)
	for i in PetData.SIZES.size():
		set_item_checked(get_item_index(ID_SIZE + i), i == data.size_index)
	set_item_text(get_item_index(ID_AFFINITY),
			"친밀도 Lv.%d (%d점)" % [data.level(), data.points()])
	set_item_text(get_item_index(ID_COINS), "코인 %d" % data.coins)
	# 배고플 때만 밥을 줄 수 있다
	set_item_disabled(get_item_index(ID_FEED), not data.is_hungry())
	reset_size()
	position = DisplayServer.mouse_get_position() - Vector2i(0, size.y)
	popup()


func _on_id_pressed(id: int) -> void:
	if id == ID_QUIT:
		quit_requested.emit()
	elif id == ID_PLAY:
		play_requested.emit()
	elif id == ID_FLAG:
		flag_requested.emit()
	elif id == ID_SHOP:
		shop_requested.emit()
	elif id == ID_FEED:
		feed_requested.emit()
	elif id >= ID_SIZE:
		size_selected.emit(id - ID_SIZE)
	else:
		pet_selected.emit(id)
