class_name PrizeShelf
extends RefCounted

## 取った景品(#78、設計書 9 章)。受付でメダルと交換する。
##
## 景品は飾るだけで、効率や配当には何の効果も持たない。
## 換えるのは手持ちのメダルだけ。現金では換えない(メダルゲームコーナーの景品なので)。
## 景品からメダルや現金に戻す口は作らない(設計書 6.1 と同じ一方通行)。

## 中身が変わった。セーブの合図。
signal changed

## 交換できる景品。上から安い順。枚数は暫定で、遊んでみて詰める。
const CATALOG: Array[Dictionary] = [
	{"id": "keychain", "name": "キーホルダー", "medals": 300},
	{"id": "plush_small", "name": "ぬいぐるみ(小)", "medals": 1000},
	{"id": "plush_big", "name": "ぬいぐるみ(大)", "medals": 5000},
	{"id": "figure", "name": "フィギュア", "medals": 15000},
]

## 取った景品の id。同じものを 2 つ取れば 2 つ並ぶ。品揃えから外れたものも残す。
var ids: Array[String] = []


static func from_state(state: PlayerState) -> PrizeShelf:
	var shelf := PrizeShelf.new()
	shelf.ids = state.prizes.duplicate()
	return shelf


func write_to(state: PlayerState) -> void:
	state.prizes = ids.duplicate()


## 手持ちのメダルで CATALOG[index] と換える。足りなければ何も動かさずに false。
func exchange(wallet: PlayerWallet, index: int) -> bool:
	if index < 0 or index >= CATALOG.size():
		return false
	if not wallet.take_medals(CATALOG[index]["medals"]):
		return false
	ids.append(CATALOG[index]["id"])
	changed.emit()
	return true


func count_of(id: String) -> int:
	return ids.count(id)
