class_name RouletteReel
extends Control

## 抽選モニターの中身。3 ドラムのルーレットと、その周りの表示。
##
## 結果は回り始める前に決まっている。ここがやるのは、決まっている目まで
## 3 つのドラムを順に止めることだけ。回転中に結果を探しはしない。
##
## 止まる順は左 → 中 → 右。2 つ揃って最後の 1 つが回っている状態が「リーチ」で、
## ハズレのときもときどきリーチを作る。当落が変わるわけではなく、見せ方の問題。
##
## 保留・クレジット・払い出し中の枚数も、外付けのランプではなくここに描く。
## 描くものを増やすだけで演出を足せるので、実機の液晶と同じ位置付けにしてある。

## 絵柄。揃えば当たり。ハズレ用の絵柄も同じ扱いで並べる。
enum Symbol { SMALL, BIG, JACKPOT, BLANK_A, BLANK_B, BLANK_C }

const SYMBOL_ART := {
	Symbol.SMALL: preload("res://assets/textures/screen/small.png"),
	Symbol.BIG: preload("res://assets/textures/screen/big.png"),
	Symbol.JACKPOT: preload("res://assets/textures/screen/jackpot.png"),
	Symbol.BLANK_A: preload("res://assets/textures/screen/blank_a.png"),
	Symbol.BLANK_B: preload("res://assets/textures/screen/blank_b.png"),
	Symbol.BLANK_C: preload("res://assets/textures/screen/blank_c.png"),
}
## 画面の地。台の名前とリールの金枠まで描いてある(1024 x 768)。
const BACKGROUND := preload("res://assets/textures/screen/background.jpg")
const FONT := preload("res://assets/fonts/bungee.woff2")

const DRUM_COUNT := 3
## ドラムに巻いてある絵柄の並び。1 周ぶん。
const STRIP := [
	Symbol.BLANK_A,
	Symbol.SMALL,
	Symbol.BLANK_B,
	Symbol.BIG,
	Symbol.BLANK_C,
	Symbol.SMALL,
	Symbol.BLANK_A,
	Symbol.JACKPOT,
	Symbol.BLANK_B,
	Symbol.SMALL,
	Symbol.BLANK_C,
	Symbol.BIG,
]

const CELL_HEIGHT := 142.0
const DRUM_WIDTH := 262.0
const DRUM_GAP := 22.0
## 止まるまでに回す周回数。右のドラムほど長く回す。
const BASE_LAPS := 3
## 各ドラムが止まる時刻。回転時間に対する割合。
## 左と中を早めに揃えるほど、リーチの間が長く取れる。
const STOP_AT := [0.34, 0.58, 1.0]

# --- 画面の割り付け(VIEW_SIZE = 1024 x 768 が前提) ---
const HEADER_HEIGHT := 112.0
const FOOTER_TOP := 622.0
const MARGIN := 34.0

const COLOR_OUTLINE := Color(0.10, 0.02, 0.16)
## リールの帯。実機のドラムと同じ生成り。
const COLOR_STRIP := Color(0.97, 0.94, 0.86)
const COLOR_LINE := Color(0.55, 0.32, 0.12)
const COLOR_DIM := Color(0.86, 0.78, 0.92)
const COLOR_TEXT := Color(0.90, 0.94, 1.00)
const COLOR_ACCENT := Color(1.00, 0.82, 0.42)

var _offset := [0.0, 0.0, 0.0]
var _from := [0.0, 0.0, 0.0]
var _to := [0.0, 0.0, 0.0]
var _stopped := [true, true, true]
var _elapsed := 0.0
var _duration := 0.0
var _spinning := false
var _flash := 0.0
var _result := -1
var _stock := 0
var _credit := 0
var _payout_pending := 0
var _needs_staff := false
var _pulse := 0.0
var _rng := RandomNumberGenerator.new()


static func create(view_size: Vector2i) -> RouletteReel:
	var reel := RouletteReel.new()
	reel.name = "Reel"
	reel.size = Vector2(view_size)
	reel._rng.seed = 991
	return reel


## 決まっている結果の目まで回して止める。
func start(outcome: int, duration: float) -> void:
	var target := _target_symbols(outcome)
	var lap := CELL_HEIGHT * STRIP.size()
	for drum in DRUM_COUNT:
		var index := _pick_cell(target[drum])
		var goal := index * CELL_HEIGHT
		var minimum: float = _offset[drum] + lap * (BASE_LAPS + drum)
		while goal < minimum:
			goal += lap
		_from[drum] = _offset[drum]
		_to[drum] = goal
		_stopped[drum] = false
	_elapsed = 0.0
	_duration = duration
	_spinning = true
	_result = -1
	_flash = 0.0


func show_result(outcome: int) -> void:
	_result = outcome
	_flash = 1.0


func set_stock(stock: int) -> void:
	_stock = stock


func set_credit(credit: int) -> void:
	_credit = credit


func set_payout_pending(count: int) -> void:
	_payout_pending = count


func set_needs_staff(on: bool) -> void:
	_needs_staff = on


## リーチ中か。左と中が揃っていて、右がまだ回っている状態。
##
## いまは枠を明滅させて文字を出すだけ。長い演出はここを起点に足していく。
func is_reach() -> bool:
	if not _spinning or _stopped[DRUM_COUNT - 1]:
		return false
	if not (_stopped[0] and _stopped[1]):
		return false
	return _landed_symbol(0) == _landed_symbol(1)


## 結果に対応する 3 つの絵柄。当たりは 3 つ揃い、ハズレは揃えない。
func _target_symbols(outcome: int) -> Array:
	match outcome:
		Roulette.Outcome.SMALL:
			return [Symbol.SMALL, Symbol.SMALL, Symbol.SMALL]
		Roulette.Outcome.BIG:
			return [Symbol.BIG, Symbol.BIG, Symbol.BIG]
		Roulette.Outcome.JACKPOT:
			return [Symbol.JACKPOT, Symbol.JACKPOT, Symbol.JACKPOT]

	# ハズレ。3 回に 1 回はリーチ(左と中が揃って右だけ外す)にして緊張を作る。
	# 当落はもう決まっているので、これは見せ方でしかない。
	if _rng.randf() < 0.34:
		var hit: int = [Symbol.SMALL, Symbol.BIG, Symbol.JACKPOT][_rng.randi_range(0, 2)]
		return [hit, hit, Symbol.BLANK_A]
	return [Symbol.BLANK_A, Symbol.SMALL, Symbol.BLANK_B]


func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta, 10.0)
	if _spinning:
		_elapsed += delta
		var done := 0
		for drum in DRUM_COUNT:
			var span: float = _duration * STOP_AT[drum]
			var t := clampf(_elapsed / maxf(span, 0.001), 0.0, 1.0)
			# 終盤で急に減速する。実機のドラムの止まり方。
			var eased := 1.0 - pow(1.0 - t, 3.0)
			_offset[drum] = lerpf(_from[drum], _to[drum], eased)
			if t >= 1.0:
				_offset[drum] = _to[drum]
				_stopped[drum] = true
				done += 1
		if done == DRUM_COUNT:
			_spinning = false
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 0.8, 0.0)
	queue_redraw()


## そのドラムが止まる目。
func _landed_symbol(drum: int) -> int:
	var index := int(round(_to[drum] / CELL_HEIGHT))
	return STRIP[posmod(index, STRIP.size())]


## その絵柄が巻かれているコマをひとつ選ぶ。
func _pick_cell(symbol: int) -> int:
	for index in STRIP.size():
		if STRIP[index] == symbol:
			return index
	return 0


func _draw() -> void:
	var view := size
	draw_texture_rect(BACKGROUND, Rect2(Vector2.ZERO, view), false)
	_draw_reels(Rect2(0.0, HEADER_HEIGHT, view.x, FOOTER_TOP - HEADER_HEIGHT))
	_draw_header(Rect2(0.0, 0.0, view.x, HEADER_HEIGHT))
	_draw_footer(Rect2(0.0, FOOTER_TOP, view.x, view.y - FOOTER_TOP))
	_draw_scanlines(view)


## 縁取りした文字。派手な地の上では、縁が無いと読めない。
func _text(
	at: Vector2, text: String, align: HorizontalAlignment, width: float, font_size: int, tint: Color
) -> void:
	draw_string_outline(FONT, at, text, align, width, font_size, 10, COLOR_OUTLINE)
	draw_string(FONT, at, text, align, width, font_size, tint)


## 上の帯の右側。いま何をしているか。台の名前は地の絵に入っている。
func _draw_header(bar: Rect2) -> void:
	var state := "WAITING"
	var lit := false
	if _spinning:
		state = "REACH!!" if is_reach() else "SPINNING"
		lit = true
	elif _result > Roulette.Outcome.LOSE:
		state = ["", "SMALL WIN", "BIG WIN", "JACKPOT!!"][_result]
		lit = true
	_text(
		Vector2(bar.end.x - 340.0 - MARGIN, bar.position.y + 66.0),
		state,
		HORIZONTAL_ALIGNMENT_RIGHT,
		340.0,
		40,
		COLOR_ACCENT if lit else COLOR_DIM
	)


func _draw_reels(area: Rect2) -> void:
	var total := DRUM_COUNT * DRUM_WIDTH + (DRUM_COUNT - 1) * DRUM_GAP
	var left := area.position.x + (area.size.x - total) * 0.5
	var window_h := CELL_HEIGHT * 3.0
	var top := area.position.y + (area.size.y - window_h) * 0.5

	for drum in DRUM_COUNT:
		var x := left + drum * (DRUM_WIDTH + DRUM_GAP)
		_draw_drum(Rect2(x, top, DRUM_WIDTH, window_h), _offset[drum])

	_draw_payline(Rect2(left, top + CELL_HEIGHT, total, CELL_HEIGHT))


## ドラム 1 本ぶん。窓の中に 3 コマ見える。
func _draw_drum(window: Rect2, offset: float) -> void:
	draw_rect(window, COLOR_STRIP)

	var center := window.get_center()
	var base := int(floor(offset / CELL_HEIGHT))
	for step in range(-2, 3):
		var index := base + step
		var y := center.y - (offset - index * CELL_HEIGHT) - CELL_HEIGHT * 0.5
		var picture: Texture2D = SYMBOL_ART[STRIP[posmod(index, STRIP.size())]]
		var cell := Rect2(center.x - CELL_HEIGHT * 0.5, y, CELL_HEIGHT, CELL_HEIGHT)
		var parts := clip_cell(cell, window, picture.get_size())
		if parts[0].has_area():
			draw_texture_rect_region(picture, parts[0], parts[1])

	# 円筒の陰。上下を暗く落とすと、板ではなく回る筒に見える。
	_draw_shade(Rect2(window.position, Vector2(window.size.x, CELL_HEIGHT)), 0.62, 0.0)
	_draw_shade(
		Rect2(window.position.x, window.end.y - CELL_HEIGHT, window.size.x, CELL_HEIGHT), 0.0, 0.62
	)
	draw_rect(window, COLOR_LINE, false, 4.0)


func _draw_shade(area: Rect2, top: float, bottom: float) -> void:
	var high := Color(COLOR_OUTLINE, top)
	var low := Color(COLOR_OUTLINE, bottom)
	draw_polygon(
		[
			area.position,
			Vector2(area.end.x, area.position.y),
			area.end,
			Vector2(area.position.x, area.end.y)
		],
		[high, high, low, low]
	)


## コマを窓で切り、[描く場所, 絵のどこを使うか] を返す。窓の外なら面積の無い場所になる。
static func clip_cell(cell: Rect2, window: Rect2, picture: Vector2) -> Array[Rect2]:
	var shown := cell.intersection(window)
	var ratio := picture / cell.size
	return [shown, Rect2((shown.position - cell.position) * ratio, shown.size * ratio)]


## 中央の当たりライン。当たりのときとリーチのときだけ光らせる。
func _draw_payline(line: Rect2) -> void:
	var tint := COLOR_LINE
	var width := 3.0
	if _result > Roulette.Outcome.LOSE:
		tint = COLOR_ACCENT.lerp(Color(1.0, 0.32, 0.28), _flash)
		width = 7.0
	elif is_reach():
		# 明滅させる。長い演出を足すならここを起点にする。
		tint = COLOR_LINE.lerp(Color(1.0, 0.40, 0.30), 0.5 + 0.5 * sin(_pulse * 12.0))
		width = 6.0
	draw_rect(line.grow(4.0), tint, false, width)


## 下の帯。保留・払い出し中・クレジット。
func _draw_footer(bar: Rect2) -> void:
	_draw_stock(bar)
	_draw_payout(bar)
	_draw_credit(bar)


## 保留。溜まっている数だけメダルが点く。実機のランプをそのまま画面に移したもの。
func _draw_stock(bar: Rect2) -> void:
	_text(
		Vector2(MARGIN, bar.position.y + 56.0),
		"STOCK",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		30,
		COLOR_DIM
	)
	var pip := 46.0
	var top := bar.position.y + 72.0
	for index in PusherSpec.STOCK_LAMP_COUNT:
		var box := Rect2(MARGIN + index * (pip + 4.0), top, pip, pip)
		draw_circle(box.get_center(), pip * 0.40, Color(COLOR_OUTLINE, 0.85))
		draw_arc(box.get_center(), pip * 0.40, 0.0, TAU, 32, COLOR_LINE, 3.0, true)
		if index < _stock:
			draw_texture_rect(SYMBOL_ART[Symbol.BIG], box, false)


## 払い出し中の残り枚数。出し切ったら消える。機械が止まっている間は係員の呼び出しに替わる。
func _draw_payout(bar: Rect2) -> void:
	if _payout_pending <= 0 and not _needs_staff:
		return
	var blink := 0.55 + 0.45 * sin(_pulse * 8.0)
	_text(
		Vector2(bar.size.x * 0.5 - 170.0, bar.position.y + 100.0),
		"CALL STAFF" if _needs_staff else "PAYOUT  %d" % _payout_pending,
		HORIZONTAL_ALIGNMENT_CENTER,
		340.0,
		38,
		Color(1.0, 0.72, 0.30, blink)
	)


## クレジット。右下に小さく。台の主役ではないので目立たせない。
func _draw_credit(bar: Rect2) -> void:
	var left := bar.end.x - MARGIN - 260.0
	_text(
		Vector2(left, bar.position.y + 56.0),
		"CREDIT",
		HORIZONTAL_ALIGNMENT_RIGHT,
		260.0,
		30,
		COLOR_DIM
	)
	_text(
		Vector2(left, bar.position.y + 122.0),
		str(_credit),
		HORIZONTAL_ALIGNMENT_RIGHT,
		260.0,
		62,
		COLOR_TEXT
	)


## 走査線。うっすら横縞を重ねると、板ではなくモニターに見える。
func _draw_scanlines(view: Vector2) -> void:
	var tint := Color(0.0, 0.0, 0.0, 0.08)
	var y := 0.0
	while y < view.y:
		draw_rect(Rect2(0.0, y, view.x, 2.0), tint)
		y += 4.0
