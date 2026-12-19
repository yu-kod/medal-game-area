class_name MachineStake
extends RefCounted

## 台の 1 回あたりのレート(設計書 §12 の MachineConfig.denomination)。
##
## 1 回の投入で value 枚を払い、払い出し 1 枚ごとに value 枚を受け取る。
## 盤面に落ちるメダルは 1 枚のままなので、物理も形状も変わらない。
## 還元率(払い出し / 投入)も変わらない。変わるのは数字の大きさと、溶ける速さだけ。
##
## XP の段で上がる(§7.3「同じ倍率で高レートの台に自然と移行させる」)。
## 店内移動(Phase 3)で台が増えたら、台ごとのレートとしてここを持たせる。

## 1 回あたりの枚数。1 未満にはしない。
var value := 1:
	set(next):
		value = maxi(1, next)


## 1 回ぶんを手持ちから取る。足りなければ 1 枚も取らずに false。
func charge(wallet: PlayerWallet) -> bool:
	return wallet.take_medals(value)


## 払い出し count 枚ぶんを手持ちに足す。
func credit(wallet: PlayerWallet, count: int) -> void:
	wallet.add_medals(count * value)
