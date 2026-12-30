extends Window
# 상점 창. 사고파는 계산은 pet_data가 하고, 여기는 화면만 맡는다.

signal snack_bought
signal hat_changed(id: String)

const PetData := preload("res://pet_data.gd")

var data: PetData
var coin_label := Label.new()
var snack_button := Button.new()
var hat_buttons := {}


func setup(pet_data: PetData) -> void:
	data = pet_data
	visible = false
	title = "상점"
	always_on_top = true      # 다른 창에 가려지지 않게
	unresizable = true
	close_requested.connect(hide)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	margin.add_child(list)
	list.add_child(coin_label)

	snack_button.pressed.connect(_on_snack_pressed)
	list.add_child(snack_button)

	for id in PetData.HATS:
		var button := Button.new()
		button.pressed.connect(_on_hat_pressed.bind(id))
		hat_buttons[id] = button
		list.add_child(button)


func open() -> void:
	var screen := get_tree().root.current_screen
	var screen_scale := DisplayServer.screen_get_scale(screen)
	content_scale_factor = screen_scale    # 레티나에서 글자가 작지 않게
	size = Vector2i(Vector2(260, 200) * screen_scale)
	var area := DisplayServer.screen_get_usable_rect(screen)
	position = area.get_center() - size / 2
	refresh()
	show()
	grab_focus()


# 코인이 켜둔 시간으로도 늘어나서 열려 있는 동안 계속 갱신한다
func _process(_delta: float) -> void:
	if visible:
		refresh()


func refresh() -> void:
	coin_label.text = "보유 코인 %d" % data.coins
	snack_button.text = "간식 (친밀도 +%d) · %d코인" % [PetData.SNACK_POINTS, PetData.SNACK_PRICE]
	snack_button.disabled = data.coins < PetData.SNACK_PRICE
	for id in hat_buttons:
		var item: Dictionary = PetData.HATS[id]
		var button: Button = hat_buttons[id]
		if data.hat == id:
			button.text = "%s · 벗기" % item["name"]
		elif data.owned_hats.has(id):
			button.text = "%s · 쓰기" % item["name"]
		else:
			button.text = "%s · %d코인" % [item["name"], item["price"]]
		button.disabled = not data.owned_hats.has(id) and data.coins < item["price"]


func _on_snack_pressed() -> void:
	if data.buy_snack():
		snack_bought.emit()
	refresh()


func _on_hat_pressed(id: String) -> void:
	if data.use_hat(id):
		hat_changed.emit(data.hat)
	refresh()
