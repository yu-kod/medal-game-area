class_name Experience
extends RefCounted

## XP と段(設計書 §7)。メダルゲームを遊ぶと貯まり、クリッカーの効率が上がる。
##
## 一見すると自己増殖ループだが、メダルは現金に戻せない(§6.1)ので、
## ループは必ず現金と労働時間を経由する。**逆両替を足すとここから経済が崩れる。**
##
## 守っていること(どれも experience_test.gd が見張る):
## - **連続的に伸ばさない**(§7.2)。段の中では効率が一定で、閾値を越えた瞬間だけ上がる。
##   「ある日突然、今まで届かなかった枚数が買えるようになる瞬間」を作るため
## - **収入と消費を同じ倍率で上げる**(§7.3)。収入だけ伸ばすと即座にインクリメンタルになる。
##   「数字は増えるが、残高は常にゼロ付近を推移する」
## - **段は下がらない**
##
## §7.4 の「知識」(台の緩さ・山の見極め・抽選の周期)はプレイヤーの頭の中で伸びるもので、
## ここでは扱わない。段も倍率も**画面に数値として出さない**。

signal tier_changed(tier: int)

## 段の表。調整はここだけでやる。
##
## - xp: その段に上がる閾値。XP は台に入れたメダルの枚数で数える
## - income: 収入の倍率(働いて得る額)
## - stake: 消費の倍率(台の 1 回あたりのレート)。**income と必ず同じ値にする**
##
## 閾値は消費速度の基準(毎分 8〜12 枚、§6.4)から逆算した暫定値。
## 最初の段まで約 3 時間、最後の段まで延べ数十時間。
## 最後の段の x5 は §7.3 の「終盤: 500 枚を 10 分で溶かす」(毎分 50 枚 ≒ 基準の 5 倍)から。
const TIERS := [
	{"xp": 0, "income": 1, "stake": 1},
	{"xp": 2000, "income": 2, "stake": 2},
	{"xp": 6000, "income": 3, "stake": 3},
	{"xp": 15000, "income": 4, "stake": 4},
	{"xp": 40000, "income": 5, "stake": 5},
]

## 通算の XP。減らない。
var xp := 0

var _tier := 0
var _shift: WorkShift
var _stake: MachineStake


## セーブから復元する。段は XP から出し直す。セーブの段だけを書き換えても上がらない。
static func from_state(state: PlayerState) -> Experience:
	var experience := Experience.new()
	experience.xp = state.xp
	experience._tier = _tier_for(state.xp)
	return experience


func write_to(state: PlayerState) -> void:
	state.xp = xp
	state.xp_tier = _tier


## いまの段の倍率を、働く額と台のレートに**同時に**入れる(§7.3)。
func apply(shift: WorkShift, stake: MachineStake) -> void:
	shift.income_multiplier = income_multiplier()
	stake.value = stake_multiplier()


## 段が上がるたびに apply() する。いまの段もその場で入れる。
##
## 収入と消費を別々に繋ぐ口は作らない。片方だけ上がる瞬間ができると §7.3 が崩れる。
func link(shift: WorkShift, stake: MachineStake) -> void:
	_shift = shift
	_stake = stake
	apply(shift, stake)


func tier() -> int:
	return _tier


## 台に入れたぶんを受け取る。0 以下は無視する(XP は減らない)。
func gain(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var reached := _tier_for(xp)
	if reached > _tier:
		_tier = reached
		if _shift != null and _stake != null:
			apply(_shift, _stake)
		tier_changed.emit(_tier)


func income_multiplier() -> int:
	return int(TIERS[_tier]["income"])


func stake_multiplier() -> int:
	return int(TIERS[_tier]["stake"])


static func _tier_for(value: int) -> int:
	var reached := 0
	for index in TIERS.size():
		if value >= int(TIERS[index]["xp"]):
			reached = index
	return reached
