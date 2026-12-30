extends "res://desktop_item.gd"
# 마우스를 따라다니는 낚싯대 장난감

const PetView := preload("res://pet_view.gd")
const ART := [
	"##..........",
	".##.........",
	"..##........",
	"...##.......",
	"....##......",
	".....##.....",
	"......##....",
	".......#....",
	".......#....",
	"......ppp...",
	".....ppppp..",
	".....pyppp..",
	"......ppp...",
	".......p....",
]

var pixel := 3.0


func setup() -> void:
	var screen_scale := DisplayServer.screen_get_scale(get_tree().root.current_screen)
	pixel = 3.0 * screen_scale
	setup_window(Vector2i(12, ART.size()), pixel)
	mouse_passthrough = true     # 장난감이 클릭을 가로채지 않게
	sprite.texture = PetView.pixel_art(ART,
			{"#": Color("8a5a32"), "p": Color("e8556f"), "y": Color("ffe066")})


func open() -> void:
	follow()
	show()


# 깃털의 화면 좌표
func feather() -> Vector2:
	return Vector2(position) + Vector2(7.5, 11.0) * pixel


func follow() -> void:
	# 커서 바로 아래를 비켜서 둔다
	position = DisplayServer.mouse_get_position() + Vector2i(Vector2(2, 2) * pixel)


func _process(_delta: float) -> void:
	if visible:
		follow()
