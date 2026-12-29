extends RefCounted
# 데이터와 저장 (Model). 화면은 전혀 모른다.

const SAVE_PATH := "user://pet.cfg"
const PETS := ["cat", "dog"]
const PET_NAMES := ["고양이", "강아지"]
const SIZES := [0.75, 1.0, 1.5]
const SIZE_NAMES := ["작게", "보통", "크게"]

const HUNGER_SECONDS := 3 * 60 * 60   # 3시간
const PET_POINTS := 1          # 쓰다듬기 친밀도
const FEED_POINTS := 5         # 밥 주기 친밀도
const PET_COOLDOWN := 60       # 쓰다듬기 점수는 1분에 한 번
const POINTS_PER_LEVEL := 10
const JUMP_LEVEL := 2          # 이 레벨부터 기분 좋으면 점프

var pet_index := 0
var size_index := 1
var last_fed := 0              # 마지막으로 밥 먹은 시각(유닉스 시간)
var affinity := [0, 0]         # PETS 순서대로 따로 저장
var last_pet_point := [0, 0]


func load_data() -> void:
	last_fed = now()
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		pet_index = clampi(config.get_value("pet", "index", 0), 0, PETS.size() - 1)
		size_index = clampi(config.get_value("pet", "size", 1), 0, SIZES.size() - 1)
		last_fed = config.get_value("pet", "last_fed", last_fed)
		for i in PETS.size():
			affinity[i] = config.get_value("affinity", PETS[i], 0)
	save_data()


func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("pet", "index", pet_index)
	config.set_value("pet", "size", size_index)
	config.set_value("pet", "last_fed", last_fed)
	for i in PETS.size():
		config.set_value("affinity", PETS[i], affinity[i])
	config.save(SAVE_PATH)


func now() -> int:
	return int(Time.get_unix_time_from_system())


func pet_id() -> String:
	return PETS[pet_index]


func size_factor() -> float:
	return SIZES[size_index]


func select_pet(index: int) -> void:
	pet_index = index
	save_data()


func select_size(index: int) -> void:
	size_index = index
	save_data()


func is_hungry() -> bool:
	return now() - last_fed >= HUNGER_SECONDS


func points() -> int:
	return affinity[pet_index]


@warning_ignore("integer_division")
func level() -> int:
	return 1 + points() / POINTS_PER_LEVEL


func can_jump() -> bool:
	return level() >= JUMP_LEVEL


# 쓰다듬기 점수는 쿨타임이 지났을 때만
func add_pet_point() -> void:
	if now() - last_pet_point[pet_index] < PET_COOLDOWN:
		return
	last_pet_point[pet_index] = now()
	affinity[pet_index] += PET_POINTS
	save_data()


func feed() -> void:
	last_fed = now()
	affinity[pet_index] += FEED_POINTS
	save_data()
