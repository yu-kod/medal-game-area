class_name StartingHand
extends RefCounted

## 来店したときの手持ち(#56)。
##
## 手持ちはセッションを跨がない(設計書 §8 / §12)。跨いで残るのは預かりだけ。
## 来店のたびにメダルが湧くと、貸機・働く・預かりのどれも使う理由が無くなる。
##
## 配るのは**初めての来店だけ**。遊び方に触れられる最小の量にしてある。
## 2 回目からは 0 枚で、メダルは貸機・預かり・働くで得る。
##
## `--credit=N` は検証用。指定があれば初回かどうかに関係なくそれを使う。
## `--demo`(自動投入の放置観察)は、指定が無ければ従来どおり DEMO_MEDALS から始める。

## 初めての来店で配る枚数。§7.3「序盤: 10枚が全財産。1枚の投入を悩む」。
const FIRST_VISIT_MEDALS := 10
## 放置観察(--demo)の手持ち。以前の既定値。尽きると投入が止まって台の挙動が見られない。
const DEMO_MEDALS := 900


## state は**来店を記録する前**のものを渡す。記録した後だと初回が判定できない。
static func medals_for(state: PlayerState, options: Dictionary) -> int:
	if options.has("credit"):
		var value: Variant = options["credit"]
		if value is String and value.is_valid_int():
			return maxi(0, value.to_int())
		return 0
	if options.has("demo"):
		return DEMO_MEDALS
	if state.stored_last_visit <= 0:
		return FIRST_VISIT_MEDALS
	return 0
