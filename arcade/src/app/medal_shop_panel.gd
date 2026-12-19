class_name MedalShopPanel
extends CanvasLayer

## メダル貸機(#4)。現金でメダルを買う画面。
##
## 店に実在する機械の操作面として作る。並べるのは**金額と枚数だけ**。
## 単価も追加分単価も出さない(設計書 §6.2)。1200 円の段の歪みには、
## プレイヤーが自分で割り算をして気づくのが正しい。
##
## 段の数値は MedalShop.OPTIONS から読む。ここに数値を書かない。
## 買える・買えないの判定も MedalShop に任せる。
##
## 店内移動(Phase 3)が入るまでは、キーで貸機の前に立ったことにする。

## 貸機を開く・閉じる。B は buy の B。A / D / ← / → / Space(投入)と W(働く)は避ける。
const TOGGLE_KEY := KEY_B

const PANEL_WIDTH := 300.0
const BUTTON_HEIGHT := 44.0
const MARGIN := 24.0

var wallet: PlayerWallet

var _buttons: Array[Button] = []
var _cash_label: Label


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create(target_wallet: PlayerWallet) -> MedalShopPanel:
	var panel := MedalShopPanel.new()
	panel.name = "MedalShopPanel"
	panel.layer = 10
	panel.visible = false
	panel.wallet = target_wallet
	panel._build()
	target_wallet.cash_changed.connect(panel._refresh.unbind(1))
	panel._refresh()
	return panel


func option_buttons() -> Array[Button]:
	return _buttons


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == TOGGLE_KEY:
		visible = not visible


func _build() -> void:
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	frame.offset_left = -PANEL_WIDTH - MARGIN
	frame.offset_right = -MARGIN
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	var title := Label.new()
	title.text = "メダル貸機"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_cash_label = Label.new()
	_cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_cash_label)

	for index in MedalShop.OPTIONS.size():
		var option: Dictionary = MedalShop.OPTIONS[index]
		var button := Button.new()
		button.text = "%d円  %d枚" % [option["yen"], option["medals"]]
		button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
		# キー操作で押されないように。投入の Space が貸機のボタンに吸われると事故になる。
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(MedalShop.purchase.bind(wallet, index))
		column.add_child(button)
		_buttons.append(button)


func _refresh() -> void:
	var affordable := MedalShop.affordable_indices(wallet.cash())
	for index in _buttons.size():
		_buttons[index].disabled = not index in affordable
	_cash_label.text = "所持金 %d円" % wallet.cash()
