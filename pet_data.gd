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

const COIN_INTERVAL := 60.0    # 켜둔 시간 60초마다
const TIME_COINS := 1
const PET_COINS := 2           # 쓰다듬기(친밀도와 같은 쿨타임)
const FEED_COINS := 10
const HAIRBALL_COINS := 3
const GOLDEN_COINS := 30
const GOLDEN_CHANCE := 0.05    # 황금 털뭉치 확률
const STROKE_DROP_CHANCE := 0.2

const PLAY_COOLDOWN := 5 * 60  # 놀이 보상은 5분에 한 번
const PLAY_POINTS := 3
const PLAY_COINS := 5          # 기본 보상, 잡을 때마다 +1
const PLAY_MAX_BONUS := 10

const SNACK_PRICE := 30
const SNACK_POINTS := 10       # 간식 친밀도
const HATS := {
	"party": {"name": "고깔모자", "price": 100},
	"crown": {"name": "왕관", "price": 300},
}

var pet_index := 0
var size_index := 1
var last_fed := 0              # 마지막으로 밥 먹은 시각(유닉스 시간)
var affinity := [0, 0]         # PETS 순서대로 따로 저장
var last_pet_point := [0, 0]
var coins := 0                 # 고양이와 강아지가 함께 쓴다
var coin_time := 0.0           # 다음 코인까지 쌓인 시간
var owned_hats: Array = []     # 산 모자
var hat := ""                  # 쓰고 있는 모자 (없으면 "")
var last_play := 0             # 마지막으로 놀이 보상을 받은 시각


func load_data() -> void:
	last_fed = now()
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		pet_index = clampi(config.get_value("pet", "index", 0), 0, PETS.size() - 1)
		size_index = clampi(config.get_value("pet", "size", 1), 0, SIZES.size() - 1)
		last_fed = config.get_value("pet", "last_fed", last_fed)
		for i in PETS.size():
			affinity[i] = config.get_value("affinity", PETS[i], 0)
		coins = config.get_value("wallet", "coins", 0)
		owned_hats = config.get_value("shop", "owned_hats", [])
		hat = config.get_value("shop", "hat", "")
		if not HATS.has(hat):
			hat = ""
		last_play = config.get_value("pet", "last_play", 0)
	save_data()


func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("pet", "index", pet_index)
	config.set_value("pet", "size", size_index)
	config.set_value("pet", "last_play", last_play)
	config.set_value("pet", "last_fed", last_fed)
	for i in PETS.size():
		config.set_value("affinity", PETS[i], affinity[i])
	config.set_value("wallet", "coins", coins)
	config.set_value("shop", "owned_hats", owned_hats)
	config.set_value("shop", "hat", hat)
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
func add_pet_point() -> bool:
	if now() - last_pet_point[pet_index] < PET_COOLDOWN:
		return false
	last_pet_point[pet_index] = now()
	affinity[pet_index] += PET_POINTS
	coins += PET_COINS
	save_data()
	return true


# 털뭉치를 버리고 받은 코인 수를 돌려준다
func collect_hairball(golden: bool) -> int:
	var amount := GOLDEN_COINS if golden else HAIRBALL_COINS
	coins += amount
	save_data()
	return amount


func feed() -> void:
	last_fed = now()
	affinity[pet_index] += FEED_POINTS
	coins += FEED_COINS
	save_data()


# 켜둔 시간만큼 코인을 준다
func add_play_time(delta: float) -> void:
	coin_time += delta
	if coin_time >= COIN_INTERVAL:
		coin_time -= COIN_INTERVAL
		coins += TIME_COINS
		save_data()


func buy_snack() -> bool:
	if coins < SNACK_PRICE:
		return false
	coins -= SNACK_PRICE
	affinity[pet_index] += SNACK_POINTS
	save_data()
	return true


# 없으면 사서 쓰고, 있으면 쓰거나 벗는다
func use_hat(id: String) -> bool:
	if not owned_hats.has(id):
		if coins < HATS[id]["price"]:
			return false
		coins -= HATS[id]["price"]
		owned_hats.append(id)
		hat = id
	else:
		hat = "" if hat == id else id
	save_data()
	return true



# 놀이를 끝내고 받은 코인. 쿨타임이면 0
func finish_play(catches: int) -> int:
	if now() - last_play < PLAY_COOLDOWN:
		return 0
	last_play = now()
	var amount := PLAY_COINS + mini(catches, PLAY_MAX_BONUS)
	coins += amount
	affinity[pet_index] += PLAY_POINTS
	save_data()
	return amount
