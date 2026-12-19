class_name PlayerState
extends RefCounted

## セッションを跨いで残るもの(設計書 §12)。
##
## **手持ちのメダルはここに入れない。** 設計書 §12 の PlayerState に項目が無く、
## §8 が「セッションを跨いで残る唯一の永続資産」は預かりメダルだと定めている。
## 手持ちが毎回消えることが、預かりと失効という仕組みが要る理由そのもの。
## §7.3 の「残高は常にゼロ付近を推移する」もここに乗っている。
##
## いま実際に持っているのは現金・来店日・今日のシフト・預かりメダル・XP・景品。
## 項目はそれぞれの担当チケットで足す。**項目が増えても古いセーブは読める**ように、
## 欠けている項目は既定値で埋める。

## セーブ形式の版。形を変えたときに古いセーブだと気づけるようにする。
const VERSION := 1

const SECONDS_PER_DAY := 86400

## クリッカーで稼いだ現金。
var cash := 0
## 最終来店の Unix 時刻。0 は未訪問。預かりメダルの失効判定に使う。
var stored_last_visit := 0
## 今日のシフトであと何円稼げるか(WorkShift)。
var daily_work_remaining := 0
## daily_work_remaining がどの日のものか。WorkShift.day_of() の値。0 は未就労。
var daily_work_date := 0
## 通算の XP(Experience)。台に入れた枚数。
var xp := 0
## XP から決まる段。読み込みでは使わず XP から出し直す(書き換え対策)。記録として残す。
var xp_tier := 0
## 預かりメダルの枚数(MedalStorage)。
var stored_medals := 0
## 預かりケースの札に書く名前。
var stored_case_name := ""
## 取った景品の id。同じ景品を 2 つ取れば 2 つ並ぶ。飾るだけで、何の効果も持たない(設計書 9 章)。
var prizes: Array[String] = []


## 書き出す形。**手持ちメダルの項目は作らない。**
func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"cash": cash,
		"stored_last_visit": stored_last_visit,
		"daily_work_remaining": daily_work_remaining,
		"daily_work_date": daily_work_date,
		"xp": xp,
		"xp_tier": xp_tier,
		"stored_medals": stored_medals,
		"stored_case_name": stored_case_name,
		"prizes": prizes,
	}


## 読み込む。外から来た壊れたデータが相手なので、何を渡されても落ちない。
##
## 起動できないより初期値で始まるほうがましなので、
## 読めない項目は黙って既定値にする。
static func from_dict(data: Dictionary) -> PlayerState:
	var state := PlayerState.new()
	state.cash = _read_int(data, "cash")
	state.stored_last_visit = _read_int(data, "stored_last_visit")
	state.daily_work_remaining = _read_int(data, "daily_work_remaining")
	state.daily_work_date = _read_int(data, "daily_work_date")
	state.xp = _read_int(data, "xp")
	state.xp_tier = _read_int(data, "xp_tier")
	state.stored_medals = _read_int(data, "stored_medals")
	state.stored_case_name = _read_string(data, "stored_case_name")
	state.prizes = _read_strings(data, "prizes")
	return state


## 来店を記録する。**時刻は外から渡す。**
## Time を直接呼ぶと日付の絡む挙動を決定的にテストできなくなる。
func stamp_visit(now_unix: int) -> void:
	stored_last_visit = now_unix


## 最終来店からの経過日数。
##
## 未訪問(0)は 0 日として扱う。1970 年からの経過日数にすると、
## 初回起動でいきなり失効判定が走ってしまう。
## 時計が巻き戻された場合も負にはしない。
func days_since_visit(now_unix: int) -> int:
	if stored_last_visit <= 0:
		return 0
	return maxi(0, (now_unix - stored_last_visit) / SECONDS_PER_DAY)


## 数値として読めるものだけ受け取る。負の値は 0 に丸める。
##
## JSON.parse_string は数値をすべて float で返すので int を通す。
## 文字列や null が入っていても既定値に倒す。
static func _read_int(data: Dictionary, key: String) -> int:
	if not data.has(key):
		return 0
	var value: Variant = data[key]
	if not (value is int or value is float):
		return 0
	return maxi(0, int(value))


## 文字列として読めるものだけ受け取る。それ以外は空にする。
static func _read_string(data: Dictionary, key: String) -> String:
	var value: Variant = data.get(key, "")
	if not value is String:
		return ""
	return value


## 文字列の並び。配列でなければ空、空や文字列でない要素は読み飛ばす。
static func _read_strings(data: Dictionary, key: String) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get(key, [])
	if not value is Array:
		return result
	for item: Variant in value:
		if item is String and not item.is_empty():
			result.append(item)
	return result
