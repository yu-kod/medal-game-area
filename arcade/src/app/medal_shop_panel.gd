class_name MedalShopPanel
extends KioskPanel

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
## 曜日を決める壁時計。テストで差し替えられるように外に出してある。
var clock: Callable = Time.get_unix_time_from_system

var _buttons: Array[Button] = []
var _cash_label: Label
## 曜日限定ボーナスの貼り紙。実機の POP 程度。何枚お得かは書かない。
var _sign: Label


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create(target_wallet: PlayerWallet) -> MedalShopPanel:
	var panel := MedalShopPanel.new()
	panel.name = "MedalShopPanel"
	panel.layer = LAYER
	panel.visible = false
	panel.wallet = target_wallet
	panel._build()
	target_wallet.cash_changed.connect(panel.refresh.unbind(1))
	panel.refresh()
	return panel


func option_buttons() -> Array[Button]:
	return _buttons


func sign_visible() -> bool:
	return _sign.visible


## 段の表示と押せる・押せないを読み直す。開いたときにも呼ぶ(曜日が変わっているかもしれない)。
func refresh() -> void:
	var table := MedalShop.options_on(_weekday())
	var affordable := MedalShop.affordable_indices(wallet.cash())
	for index in _buttons.size():
		var option: Dictionary = table[index]
		_buttons[index].text = "%d円  %d枚" % [option["yen"], option["medals"]]
		_buttons[index].disabled = not index in affordable
	_cash_label.text = "所持金 %d円" % wallet.cash()
	_sign.visible = _weekday() == MedalShop.BONUS_WEEKDAY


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

	_sign = Label.new()
	# 曜日は MedalShop.BONUS_WEEKDAY から出す。ここに曜日を書かない。
	_sign.text = "本日 %s曜サービスデー" % "日月火水木金土"[MedalShop.BONUS_WEEKDAY]
	_sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign.add_theme_color_override("font_color", Color(1.0, 0.78, 0.30))
	column.add_child(_sign)

	_cash_label = Label.new()
	_cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_cash_label)

	for index in MedalShop.OPTIONS.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
		# キー操作で押されないように。投入の Space が貸機のボタンに吸われると事故になる。
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_buy.bind(index))
		column.add_child(button)
		_buttons.append(button)


func _buy(index: int) -> void:
	var weekday := _weekday()
	if MedalShop.purchase(wallet, index, weekday):
		medals_moved.emit(int(MedalShop.options_on(weekday)[index]["medals"]))


func _weekday() -> int:
	return MedalShop.weekday_of(clock.call(), WorkControls.local_utc_offset_sec())


func _toggle_key() -> Key:
	return TOGGLE_KEY


## 開いたときに読み直す。曜日が変わっているかもしれない。
func _on_opened() -> void:
	refresh()
