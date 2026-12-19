class_name HorseRace
extends RefCounted

## メダル競馬の 1 レース(#84)。賭け方は単勝だけ。
##
## 流れは Roulette と同じで、走らせる前に勝ち馬を決め、画面はそれを見せるだけ。
## プッシャーの盤面には触れない(設計書 5 章の「盤面に確率の補正を入れない」とは別の話)。
##
## レースごとに各馬の強さを決め、勝つ確率は強さに比例させる。
## オッズは「勝つ確率の逆数 × RETURN_RATE」を 0.1 刻みで切り下げた値。
## どの馬に賭けても、長く続ければ賭けた枚数の RETURN_RATE 前後が戻る(残りが店の取り分)。
## 賭けるのは手持ちのメダルだけ。現金では賭けられない。

## 勝ち馬が決まって払い戻した。
signal finished(winner: int, payout: int)

const HORSES := 6
## 払い戻しの期待値。賭けた枚数に対する割合。
const RETURN_RATE := 0.9
## オッズの下限。本命でも賭けた枚数より少しは増える。
const MIN_ODDS := 1.2
## 強さの幅。弱い馬と強い馬の差が開くほど、本命と大穴のオッズが離れる。
const STRENGTH_MIN := 1.0
const STRENGTH_MAX := 5.0

var strengths: Array[float] = []
var odds: Array[float] = []
var bets: Array[int] = []
## 賭けを受け付けているか。走らせたら次のレースまで受け付けない。
var open := false
## decide() で決めて、まだ払っていない勝ち馬。無ければ -1。
var winner := -1

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 20261219) -> void:
	_rng.seed = seed_value


## 次のレースの出走表を作る。
func new_race() -> void:
	strengths.clear()
	odds.clear()
	bets.clear()
	var total := 0.0
	for horse in HORSES:
		var strength := _rng.randf_range(STRENGTH_MIN, STRENGTH_MAX)
		strengths.append(strength)
		total += strength
	for horse in HORSES:
		var fair := total / strengths[horse] * RETURN_RATE
		odds.append(maxf(MIN_ODDS, floorf(fair * 10.0) / 10.0))
		bets.append(0)
	open = true


## horse に medals 枚を賭ける。受付が終わっている・枚数が足りない・番号が無いときは何もせず false。
func bet(wallet: PlayerWallet, horse: int, medals: int) -> bool:
	if not open or horse < 0 or horse >= HORSES or medals <= 0:
		return false
	if not wallet.take_medals(medals):
		return false
	bets[horse] += medals
	return true


## 走らせる。勝ち馬に賭けたぶんを払い戻し、勝ち馬の番号を返す。
func run(wallet: PlayerWallet) -> int:
	var decided := decide()
	settle(wallet)
	return decided


## 受付を締めて勝ち馬を決める。払い戻しはまだしない(#88)。
## 画面はこの結果を見せながら走らせ、ゴールしてから settle() で払う。
func decide() -> int:
	open = false
	var total := 0.0
	for strength in strengths:
		total += strength
	var pick := _rng.randf() * total
	winner = HORSES - 1
	for horse in HORSES:
		pick -= strengths[horse]
		if pick < 0.0:
			winner = horse
			break
	return winner


## 決めた勝ち馬に賭けたぶんを払い戻し、払った枚数を返す。2 度目からは 0。
func settle(wallet: PlayerWallet) -> int:
	if winner < 0:
		return 0
	var paid_horse := winner
	winner = -1
	var payout := int(floor(bets[paid_horse] * odds[paid_horse]))
	if payout > 0:
		wallet.add_medals(payout)
	finished.emit(paid_horse, payout)
	return payout
