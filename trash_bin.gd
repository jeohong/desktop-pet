extends "res://desktop_item.gd"
# 털뭉치를 끄는 동안에만 나타나는 휴지통

const PetView := preload("res://pet_view.gd")
const SHOW_TIME := 0.9     # 코인 표시 시간(초)
const ART := [
	"................",
	"......####......",
	"..############..",
	"..#llllllllll#..",
	"..############..",
	"...#gggggggg#...",
	"...#g#gg#gg##...",
	"...#g#gg#gg##...",
	"...#g#gg#gg##...",
	"...#g#gg#gg##...",
	"...#gggggggg#...",
	"....########....",
]

var label := Label.new()
var hide_left := 0.0


func setup() -> void:
	var screen_scale := DisplayServer.screen_get_scale(get_tree().root.current_screen)
	setup_window(Vector2i(16, 18), 4.0 * screen_scale)
	sprite.texture = PetView.pixel_art(ART,
			{"#": Color("2f3b46"), "l": Color("c8d4dc"), "g": Color("8fa3b0")})
	sprite.position.y = 6 * sprite.scale.y     # 위쪽은 코인 글자 자리
	label.add_theme_font_size_override("font_size", int(16 * screen_scale))
	label.add_theme_color_override("font_color", Color("ffd84a"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", int(6 * screen_scale))
	label.size.x = size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)


# 화면 오른쪽 아래(Dock 위)에 나타난다
func open(screen: int) -> void:
	hide_left = 0.0
	label.text = ""
	var area := DisplayServer.screen_get_usable_rect(screen)
	position = area.end - size - Vector2i(24, 0)
	show()


func show_reward(amount: int) -> void:
	label.text = "+%d" % amount
	hide_left = SHOW_TIME


func _process(delta: float) -> void:
	if hide_left > 0.0:
		hide_left -= delta
		if hide_left <= 0.0:
			hide()
