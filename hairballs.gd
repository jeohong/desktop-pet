extends Node
# 털뭉치 드롭 시간과 휴지통 버리기를 관리한다

const PetData := preload("res://pet_data.gd")
const Hairball := preload("res://hairball.gd")
const TrashBin := preload("res://trash_bin.gd")

const DROP_MIN := 30.0      # 테스트용 30초. 확인 후 600.0 (10분)
const DROP_MAX := 30.0      # 테스트용 30초. 확인 후 1200.0 (20분)
const MAX_BALLS := 5

var data: PetData
var trash := TrashBin.new()
var balls: Array = []
var next_drop := 0.0


func setup(pet_data: PetData) -> void:
	data = pet_data
	add_child(trash)
	trash.setup()
	next_drop = randf_range(DROP_MIN, DROP_MAX)


func is_drop_time(delta: float) -> bool:
	next_drop -= delta
	if next_drop > 0.0:
		return false
	next_drop = randf_range(DROP_MIN, DROP_MAX)
	return true


func drop(center: Vector2i, screen: int) -> void:
	if balls.size() >= MAX_BALLS:
		return
	var ball := Hairball.new()
	ball.setup(randf() < PetData.GOLDEN_CHANCE, center, screen)
	add_child(ball)
	ball.position = Vector2i(ball.pos)
	ball.show()
	ball.grabbed.connect(func(): trash.open(ball.screen))
	ball.released.connect(_on_released)
	balls.append(ball)


func _on_released(ball: Window) -> void:
	if not trash.screen_rect().grow(20).intersects(ball.screen_rect()):
		trash.hide()
		return
	trash.show_reward(data.collect_hairball(ball.golden))
	balls.erase(ball)
	ball.queue_free()
