class_name CounterPanel
extends KioskPanel

## 受付カウンター(#42)。預かりメダル(MedalStorage)の出し入れ。
##
## 手持ちはセッションを跨いで残らない(設計書 §8 / §12)。遊び終わったら預けに来る場所。
##
## 枚数は**ケースごとに**並べる。増えるのは金額ではなく物理的なかさばり(§8)なので、
## 「2 ケースと端数」が見えることのほうが合計枚数より大事。
## 失効までの日数は出さない。実機のカウンターにも出ていない。
## 現金に換える口は作らない(§6.1)。
## 景品はここで手持ちのメダルと交換する(#78、PrizeShelf)。
##
## 店内移動(Phase 3)が入るまでは、キーでカウンターの前に立ったことにする。

## 開く・閉じる。C は counter の C。投入・働く・貸機・検証キーと被らない。
const TOGGLE_KEY := KEY_C

const PANEL_WIDTH := 300.0
const BUTTON_HEIGHT := 44.0
const MARGIN := 24.0

var wallet: PlayerWallet
var storage: MedalStorage
var shelf: PrizeShelf

var _title: Label
var _name: LineEdit
var _cases: VBoxContainer
var _deposit: Button
var _withdraw: Button
var _prizes: Array[Button] = []


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create(
	target_wallet: PlayerWallet, target_storage: MedalStorage, target_shelf: PrizeShelf = null
) -> CounterPanel:
	var panel := CounterPanel.new()
	panel.name = "CounterPanel"
	panel.layer = LAYER
	panel.visible = false
	panel.wallet = target_wallet
	panel.storage = target_storage
	panel.shelf = target_shelf if target_shelf != null else PrizeShelf.new()
	panel._build()
	# 入力中の文字を消さないよう、名前欄に写すのは開いた最初と確定したときだけ。
	panel._name.text = target_storage.case_name
	target_wallet.medals_changed.connect(panel._refresh.unbind(1))
	target_storage.stored_changed.connect(panel._refresh.unbind(1))
	target_storage.case_name_changed.connect(panel._refresh.unbind(1))
	panel.shelf.changed.connect(panel._refresh)
	panel._refresh()
	return panel


func deposit_button() -> Button:
	return _deposit


func withdraw_button() -> Button:
	return _withdraw


## 景品の交換ボタン。PrizeShelf.CATALOG と同じ並び。
func prize_buttons() -> Array[Button]:
	return _prizes


func name_field() -> LineEdit:
	return _name


func title_text() -> String:
	return _title.text


## ケースごとの行。1 番から。
func case_lines() -> Array[String]:
	var lines: Array[String] = []
	for child in _cases.get_children():
		lines.append((child as Label).text)
	return lines


func _build() -> void:
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -PANEL_WIDTH * 0.5
	frame.offset_right = PANEL_WIDTH * 0.5
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)

	_cases = VBoxContainer.new()
	column.add_child(_cases)

	# 札の名前(設計書 §8「所属感」)。Enter で確定する。
	_name = LineEdit.new()
	_name.placeholder_text = "札に書く名前"
	_name.max_length = MedalStorage.NAME_MAX_LENGTH
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.text_submitted.connect(_on_name_submitted)
	column.add_child(_name)

	_deposit = _button("手持ちを全部預ける")
	_deposit.pressed.connect(func() -> void: _moved(storage.deposit_all(wallet)))
	column.add_child(_deposit)

	# 実機でもケース単位で受け取る。1 枚ずつの操作は作らない。
	_withdraw = _button("1 ケース引き出す")
	_withdraw.pressed.connect(
		func() -> void: _moved(storage.withdraw(wallet, MedalStorage.CASE_CAPACITY))
	)
	column.add_child(_withdraw)

	var prize_title := _line("景品交換")
	column.add_child(prize_title)
	for index in PrizeShelf.CATALOG.size():
		var item: Dictionary = PrizeShelf.CATALOG[index]
		var button := _button("")
		button.pressed.connect(
			func() -> void:
				var price: int = item["medals"]
				if shelf.exchange(wallet, index):
					medals_moved.emit(price)
		)
		column.add_child(button)
		_prizes.append(button)


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	# キー操作で押されないように。Space の投入がボタンに吸われると事故になる。
	button.focus_mode = Control.FOCUS_NONE
	return button


func _refresh() -> void:
	var owner_name := storage.case_name if not storage.case_name.is_empty() else "お客様"
	_title.text = "預かりメダル  %s" % owner_name

	for child in _cases.get_children():
		_cases.remove_child(child)
		child.queue_free()
	var contents := storage.case_contents()
	if contents.is_empty():
		_cases.add_child(_line("お預かりはありません"))
	for index in contents.size():
		_cases.add_child(_line("ケース %d   %d枚" % [index + 1, contents[index]]))

	_deposit.disabled = wallet.medals() <= 0
	_withdraw.disabled = storage.total() <= 0
	for index in _prizes.size():
		var item: Dictionary = PrizeShelf.CATALOG[index]
		var owned := shelf.count_of(item["id"])
		_prizes[index].text = (
			"%s  %d枚%s" % [item["name"], item["medals"], ("  (%d個)" % owned) if owned > 0 else ""]
		)
		_prizes[index].disabled = wallet.medals() < int(item["medals"])


func _moved(count: int) -> void:
	if count > 0:
		medals_moved.emit(count)


func _on_name_submitted(text: String) -> void:
	storage.set_case_name(text)
	_name.text = storage.case_name
	# 入力を抜ける。フォーカスが残ると、台を操作するキーが名前欄に吸われる。
	_name.release_focus()


func _line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _toggle_key() -> Key:
	return TOGGLE_KEY
