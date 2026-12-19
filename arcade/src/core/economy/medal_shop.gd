class_name MedalShop
extends RefCounted

## メダル購入の段階レート(設計書 §6.2)。
##
## 連続レートではなく離散的な購入オプションとして出す。これにより
## 「金がない者ほど単価が高い」状況が自然に生まれる。
##
## **1200 円の段が設計上の核心。**
## 端数かつ追加分の単価が突出して安いため、1000 円を選ぼうとした瞬間に強い引力が働く。
## 実際のメダルコーナーにもこうした歪んだ段が必ず存在するので、リアリティも同時に満たす。
## この歪みが消えると購入画面は体験装置として死ぬ。
## medal_shop_test.gd の test_the_1200_yen_step_is_the_sweetest_deal が見張っている。
##
## **画面には金額と枚数しか出さないこと。** 単価も追加分単価も表示しない。
## プレイヤーが自分で割り算に気づくのが正しい(設計書 §6.2)。

## 購入できる段。調整はここだけでやる。UI 側に数値を書かない。
const OPTIONS := [
	{"yen": 100, "medals": 15},
	{"yen": 500, "medals": 90},
	{"yen": 1000, "medals": 200},
	# ↓ 追加分 200 円で 100 枚。1 枚あたり 2.0 円で全段中もっとも安い。
	{"yen": 1200, "medals": 300},
	{"yen": 3000, "medals": 900},
	{"yen": 5000, "medals": 1700},
]

# --- 曜日限定ボーナス(設計書 §8 注意点) ---
#
# 預かりが潤沢だと購入画面に行かなくなり、段階レート表が死ぬ。
# 特定の曜日だけ 1200 円の段を厚くして、足を運ぶ理由を作る。
# プレイヤーは得したつもりで、実際は普段より多く現金を落とす。
#
# 厚くするのは 1200 円の段だけ。歪みの向き(1200 円の段が最も得)は変えない。
# medal_shop_bonus_test.gd が見張る。

## ボーナスの曜日。0 が日曜。実機でよく見る「水曜サービスデー」に合わせた。
const BONUS_WEEKDAY := 3
## ボーナスの日の 1200 円の段の枚数。設計書 §8 の例のまま。
const BONUS_MEDALS := 350
const BONUS_YEN := 1200


## その曜日の段。ボーナスの曜日以外は OPTIONS そのもの。
static func options_on(weekday: int) -> Array:
	if weekday != BONUS_WEEKDAY:
		return OPTIONS
	var table := []
	for option in OPTIONS:
		if int(option["yen"]) == BONUS_YEN:
			table.append({"yen": BONUS_YEN, "medals": BONUS_MEDALS})
		else:
			table.append(option)
	return table


## その時刻のその土地での曜日(0 が日曜)。時刻は外から渡す。
static func weekday_of(now_unix: float, utc_offset_sec := 0) -> int:
	return Time.get_datetime_dict_from_unix_time(int(now_unix) + utc_offset_sec)["weekday"]


## 1 段ぶん買う。買えなければ何も動かさずに false。
##
## 現金とメダルは**必ず両方**動くか、どちらも動かないかのどちらか。
## 片方だけ動く状態を作らない。
##
## weekday を省くと普段の段で買う。
static func purchase(wallet: PlayerWallet, option_index: int, weekday := -1) -> bool:
	var table := options_on(weekday)
	if option_index < 0 or option_index >= table.size():
		return false
	var option: Dictionary = table[option_index]
	if not wallet.spend_cash(option["yen"]):
		return false
	wallet.add_medals(option["medals"])
	return true


## いまの所持金で買える段の添字。UI の出し分けに使う。
static func affordable_indices(cash: int) -> Array[int]:
	var indices: Array[int] = []
	for index in OPTIONS.size():
		if int(OPTIONS[index]["yen"]) <= cash:
			indices.append(index)
	return indices
