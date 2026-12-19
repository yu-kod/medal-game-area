class_name RacePanel
extends KioskPanel

## メダル競馬の画面(#88)。店の競馬筐体の前に立つと開く(StoreWalk.Spot.RACE)。
##
## 1 頭につき BET_STEP 枚ずつ賭けて、出走で走らせる。賭けるのは手持ちのメダルだけ。
## 勝ち馬は出走の時点で決まっていて(HorseRace.decide)、バーはそれを見せるだけ。
## 払い戻しはゴールしてから。先に手持ちが増えると、走る前に結果が分かってしまう。
## 走っている途中で離れたら、その場でゴールさせて払い戻す(賭けたメダルを消さない)。

## ボタン 1 回で賭ける枚数。
const BET_STEP := 10
## 勝ち馬がゴールするまでの秒数。
const RUN_SEC := 5.0
## 負けた馬の遅さ。勝ち馬の何倍の時間でゴールに向かうか。
const LOSER_SLOWDOWN_MIN := 1.05
const LOSER_SLOWDOWN_MAX := 1.4

const PANEL_WIDTH := 440.0
const BUTTON_HEIGHT := 36.0

var wallet: PlayerWallet
var race: HorseRace
## 最後に走ったレースの勝ち馬。まだ走っていなければ -1。
var last_winner := -1

var _title: Label
var _hand: Label
var _result: Label
var _bets: Array[Button] = []
var _lanes: Array[ProgressBar] = []
var _start: Button
var _race_number := 1
var _tween: Tween
## 負けた馬の走りの見せ方だけに使う。勝ち負けは HorseRace が決める。
var _rng := RandomNumberGenerator.new()


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create(target_wallet: PlayerWallet, target_race: HorseRace) -> RacePanel:
	var panel := RacePanel.new()
	panel.name = "RacePanel"
	panel.layer = LAYER
	panel.visible = false
	panel.wallet = target_wallet
	panel.race = target_race
	panel._rng.seed = 8801
	target_race.new_race()
	panel._build()
	target_wallet.medals_changed.connect(panel._refresh.unbind(1))
	panel.closed.connect(panel.finish)
	panel._refresh()
	return panel


## 馬ごとの賭けボタン。1 番から順。
func bet_buttons() -> Array[Button]:
	return _bets


func start_button() -> Button:
	return _start


func result_text() -> String:
	return _result.text


## 走っているか(勝ち馬は決まったが、まだ払い戻していない)。
func running() -> bool:
	return race.winner >= 0


## 出走。勝ち馬を決め、バーを走らせる。ゴールで finish() が呼ばれる。
func start() -> void:
	if not race.open:
		return
	last_winner = race.decide()
	_result.text = "走っています…"
	_tween = create_tween().set_parallel()
	for horse in _lanes.size():
		_lanes[horse].value = 0.0
		var seconds := RUN_SEC
		if horse != last_winner:
			seconds *= _rng.randf_range(LOSER_SLOWDOWN_MIN, LOSER_SLOWDOWN_MAX)
		_tween.tween_property(_lanes[horse], "value", 100.0, seconds)
	_tween.tween_callback(finish).set_delay(RUN_SEC)
	_refresh()


## ゴール。払い戻して、次のレースの受付を始める。走っていなければ何もしない。
func finish() -> void:
	if not running():
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	_lanes[last_winner].value = 100.0
	var payout := race.settle(wallet)
	if payout > 0:
		_result.text = "%d番の勝ち!  払い戻し %d枚" % [last_winner + 1, payout]
		medals_moved.emit(payout)
	else:
		_result.text = "%d番の勝ち。はずれ" % (last_winner + 1)
	race.new_race()
	_race_number += 1
	_refresh()


func _build() -> void:
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -PANEL_WIDTH * 0.5
	frame.offset_right = PANEL_WIDTH * 0.5
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	frame.add_child(column)

	_title = _line("")
	column.add_child(_title)

	for horse in HorseRace.HORSES:
		var row := HBoxContainer.new()
		column.add_child(row)
		var button := Button.new()
		button.custom_minimum_size = Vector2(210.0, BUTTON_HEIGHT)
		# キー操作で押されないように。Space の投入がボタンに吸われると事故になる。
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(
			func() -> void:
				if race.bet(wallet, horse, BET_STEP):
					medals_moved.emit(BET_STEP)
					_refresh()
		)
		row.add_child(button)
		_bets.append(button)
		var lane := ProgressBar.new()
		lane.show_percentage = false
		lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lane.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lane)
		_lanes.append(lane)

	_start = Button.new()
	_start.text = "出走"
	_start.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	_start.focus_mode = Control.FOCUS_NONE
	_start.pressed.connect(start)
	column.add_child(_start)

	_result = _line("1 頭に %d枚ずつ賭けられます" % BET_STEP)
	column.add_child(_result)
	_hand = _line("")
	column.add_child(_hand)


func _refresh() -> void:
	_title.text = "メダル競馬  第%dレース" % _race_number
	_hand.text = "手持ち %d枚" % wallet.medals()
	var staked := 0
	for horse in _bets.size():
		var bet: int = race.bets[horse]
		staked += bet
		_bets[horse].text = (
			"%d番  %.1f倍%s" % [horse + 1, race.odds[horse], ("  %d枚" % bet) if bet > 0 else ""]
		)
		_bets[horse].disabled = not race.open or wallet.medals() < BET_STEP
	_start.disabled = not race.open or staked <= 0


func _line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
