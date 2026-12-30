extends Node2D
# 화면 그리기 (View). 캐릭터, 하트, 말풍선, Zzz를 담당한다.

# 그림(sprite sheet)에서 동작별 줄 번호
enum Anim { WALK, REST, SLEEP, HELD, JUMP }

const HEART_TIME := 1.2     # 하트가 떠 있는 시간(초)

var sprite: Sprite2D
var heart := Sprite2D.new()
var bubble := Sprite2D.new()   # 배고플 때 뜨는 밥그릇 말풍선
var zzz := Label.new()
var hat := Sprite2D.new()
var flag := Sprite2D.new()
var paw := Sprite2D.new()      # 깃발을 쥔 앞발
var paw_colors := {"cat": Color("f29c46"), "dog": Color("d7a569")}
var current_pet := "cat"
var heart_left := 0.0
var anim_time := 0.0


func setup(target: Sprite2D) -> void:
	sprite = target
	# 도트가 흐려지지 않게 그대로 확대한다
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(4, 4)
	sprite.position = Vector2(64, 64)
	hat.centered = false
	hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hat.scale = Vector2(4, 4)
	hat.visible = false
	add_child(hat)
	setup_flag()
	setup_heart()
	setup_bubble()
	setup_zzz()


func set_pet(pet_id: String) -> void:
	current_pet = pet_id
	paw.texture = pixel_art([
		".##.",
		"#oo#",
		".##.",
	], {"#": Color("3a241e"), "o": paw_colors[pet_id]})
	sprite.texture = load("res://%s.png" % pet_id)
	sprite.hframes = 4
	sprite.vframes = 4


func animate(delta: float, anim: Anim, direction: int) -> void:
	anim_time += delta
	var row := 0
	var fps := 8.0
	match anim:
		Anim.JUMP:
			fps = 12.0            # 점프 중에는 걷는 그림을 빠르게
		Anim.HELD:
			row = 3
			fps = 6.0
		Anim.REST:
			row = 1
			fps = 2.0
		Anim.SLEEP:
			row = 2
			fps = 1.5
	sprite.frame = row * 4 + int(anim_time * fps) % 4
	sprite.flip_h = direction < 0
	place_hat(row)


func set_hat(id: String) -> void:
	hat.visible = id != ""
	if id == "party":
		hat.texture = pixel_art([
			"...y...",
			"..#p#..",
			"..#y#..",
			".#ppp#.",
			"#yyyyy#",
		], {"#": Color("3a241e"), "p": Color("e8556f"), "y": Color("ffe066")})
	elif id == "crown":
		hat.texture = pixel_art([
			"#..#..#",
			"##.#.##",
			"#y#y#y#",
			"#yryry#",
			"#######",
		], {"#": Color("8a5a00"), "y": Color("ffd84a"), "r": Color("e8556f")})


# 동작마다 머리 위치가 달라서 모자를 따라 옮긴다
func place_hat(row: int) -> void:
	if not hat.visible:
		return
	# 그림 한 칸(32x32) 안에서 머리 가운데 x와 정수리 y
	var head := Vector2(23, 9 - sprite.frame % 2)    # 걷기(위아래로 흔들림)
	if row == 1:
		head = Vector2(16, 8)
	elif row == 2:
		head = Vector2(22, 19)
	elif row == 3:
		head = Vector2(16, 4)
	var x := head.x + 0.5
	if sprite.flip_h:
		x = 32.0 - x
	hat.position = Vector2(x - 3.5, head.y - 4.0) * 4.0


func setup_flag() -> void:
	flag.texture = pixel_art([
		"#......",
		"#rrrrr.",
		"#rwrwrr",
		"#rwwwrr",
		"#rrwrrr",
		"#rrrrr.",
		"#......",
		"#......",
		"#......",
		"#......",
		"#......",
		"#......",
		"#......",
	], {"#": Color("6b4226"), "r": Color("e8556f"), "w": Color.WHITE})
	flag.centered = false
	flag.offset = Vector2(-0.5, -12)     # 깃대 아래쪽을 중심으로 흔든다
	flag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paw.scale = Vector2(4, 4)
	for node in [flag, paw]:
		node.visible = false
		add_child(node)


func wave_flag(active: bool) -> void:
	flag.visible = active
	paw.visible = active
	if not active:
		return
	var side := -1.0 if sprite.flip_h else 1.0
	var hand := Vector2(64 + side * 22, 100)
	flag.position = hand
	flag.scale = Vector2(4 * side, 4)
	flag.rotation = side * (0.12 + sin(anim_time * 8.0) * 0.25)
	paw.position = hand


func show_heart() -> void:
	heart_left = HEART_TIME


func update_effects(delta: float, hungry: bool, sleeping: bool) -> void:
	bubble.visible = hungry
	zzz.visible = sleeping
	heart_left = maxf(heart_left - delta, 0.0)
	heart.visible = heart_left > 0.0
	var progress := 1.0 - heart_left / HEART_TIME
	heart.position = Vector2(64, 36 - 22 * progress)   # 위로 떠오르며
	heart.modulate.a = 1.0 - progress * progress       # 점점 사라진다


func setup_heart() -> void:
	heart.texture = pixel_art([
		".##.##.",
		"#######",
		"#######",
		".#####.",
		"..###..",
		"...#...",
	], {"#": Color(1.0, 0.35, 0.45)})
	heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	heart.scale = Vector2(4, 4)
	heart.visible = false
	add_child(heart)


func setup_bubble() -> void:
	bubble.texture = pixel_art([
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
	], {
		"#": Color(0.23, 0.14, 0.12), "o": Color.WHITE,
		"f": Color(0.72, 0.48, 0.25), "b": Color(0.35, 0.6, 0.9),
	})
	bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bubble.scale = Vector2(3, 3)
	bubble.position = Vector2(26, 24)
	bubble.visible = false
	add_child(bubble)


func setup_zzz() -> void:
	zzz.text = "Zzz"
	zzz.position = Vector2(84, 40)
	zzz.add_theme_font_size_override("font_size", 24)
	zzz.add_theme_color_override("font_outline_color", Color.BLACK)
	zzz.add_theme_constant_override("outline_size", 6)
	zzz.visible = false
	add_child(zzz)


# 그림 파일 없이 글자 배열로 도트 그림을 만든다
static func pixel_art(rows: Array, colors: Dictionary) -> ImageTexture:
	var width: int = rows[0].length()
	var image := Image.create_empty(width, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in width:
			if colors.has(rows[y][x]):
				image.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(image)
