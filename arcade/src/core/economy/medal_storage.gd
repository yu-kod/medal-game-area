class_name MedalStorage
extends RefCounted

## 預かりメダル。セッションを跨いで残る唯一の永続資産(設計書 §8)。
##
## ただし**店の外では無価値**。現金に戻せないので、いくら貯まっても貯金にはならず、
## §6 の「貯まらない経済」と両立する。ここに現金へ換える口は絶対に作らない(§6.1)。
##
## 3 つの仕様はそれぞれ狙いが違うので、混ぜて調整しないこと。
## - **失効**: 貯めること自体が目的化するのを防ぐ
## - **ケース上限**: 増えるのを金額ではなく物理的なかさばりとして見せる
## - **ケースの名前**: 所属感。ゲームセンターの気持ち良さの半分(§8)
##
## 注意(§8): 預かりが潤沢だと購入画面に行かなくなり、段階レート表が死ぬ。
## 対策の曜日限定ボーナスは購入画面(MedalShop)の側で入れる。

signal stored_changed(total: int)
## 札の名前が変わった。保存の合図。
signal case_name_changed(case_name: String)

## 1 ケースに入る枚数。超えたら 2 ケース目(§8)。
##
## ドル箱 1 杯がおおむね 1,000 枚。ケースの数がそのまま「かさばり」として見えるよう、
## 序盤の購入 1 回(最大 1,700 枚)で 2 ケースに届く大きさにしてある。
const CASE_CAPACITY := 1000

## 最終来店からこの日数を**過ぎたら**失効する。ちょうどの日はまだ有効。
##
## 設計書 §8 は「半年〜1年」。目的化を防ぐのが狙いなので短いほうの端に置いた。
const EXPIRY_DAYS := 180

## ケースの札に書ける名前の長さ。
const NAME_MAX_LENGTH := 12

## ケースの札に書く名前。
var case_name := ""

var _total := 0


static func from_state(state: PlayerState) -> MedalStorage:
	var storage := MedalStorage.new()
	storage._total = state.stored_medals
	storage.set_case_name(state.stored_case_name)
	return storage


func write_to(state: PlayerState) -> void:
	state.stored_medals = _total
	state.stored_case_name = case_name


func total() -> int:
	return _total


## 手持ちから count 枚を預ける。手持ちが足りなければ何も動かさず false。
func deposit(wallet: PlayerWallet, count: int) -> bool:
	if not wallet.take_medals(count):
		return false
	_set_total(_total + count)
	return true


## 手持ちを全部預ける。預けた枚数を返す。
func deposit_all(wallet: PlayerWallet) -> int:
	var count := wallet.medals()
	if not deposit(wallet, count):
		return 0
	return count


## count 枚を手持ちに戻す。預かりが足りなければあるだけ。実際に戻した枚数を返す。
func withdraw(wallet: PlayerWallet, count: int) -> int:
	var amount := mini(count, _total)
	if amount <= 0:
		return 0
	_set_total(_total - amount)
	wallet.add_medals(amount)
	return amount


## いくつのケースに分かれているか。空なら 0。
func case_count() -> int:
	return ceili(float(_total) / CASE_CAPACITY)


## ケースごとの中身。1 番のケースから満たす。添字 + 1 がケース番号。
func case_contents() -> Array[int]:
	var contents: Array[int] = []
	var left := _total
	while left > 0:
		var fill := mini(left, CASE_CAPACITY)
		contents.append(fill)
		left -= fill
	return contents


## 最終来店からの経過日数で失効を判定する。失効した枚数を返す。
##
## 日数は PlayerState.days_since_visit() の値をそのまま渡す。**来店を記録する前に**呼ぶこと。
## 失効したメダルはどこにも行かない。現金にも景品にも換えない。
func expire_if_due(days_since_visit: int) -> int:
	if days_since_visit <= EXPIRY_DAYS:
		return 0
	var lost := _total
	_set_total(0)
	return lost


func set_case_name(text: String) -> void:
	var next := text.strip_edges().left(NAME_MAX_LENGTH)
	if next == case_name:
		return
	case_name = next
	case_name_changed.emit(case_name)


func _set_total(value: int) -> void:
	if value == _total:
		return
	_total = value
	stored_changed.emit(_total)
