extends Window
# 바탕화면에 따로 뜨는 작은 투명 창 (털뭉치, 휴지통의 공통 부분)

var sprite := Sprite2D.new()


func setup_window(pixels: Vector2i, pixel_size: float) -> void:
	visible = false
	borderless = true
	always_on_top = true
	unresizable = true
	unfocusable = true        # 작업 중인 앱의 포커스를 뺏지 않는다
	transparent = true
	transparent_bg = true
	size = Vector2i(Vector2(pixels) * pixel_size)
	sprite.centered = false
	sprite.scale = Vector2(pixel_size, pixel_size)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func screen_rect() -> Rect2i:
	return Rect2i(position, size)
