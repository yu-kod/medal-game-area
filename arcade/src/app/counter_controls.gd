class_name CounterControls
extends Node

## 検証用の「預ける・引き出す」キー。`--debug` のときだけ置く。
##
## 本番の受付カウンターができるまで、預かりメダル(#6)の出し入れを
## 手で確かめるためのもの。台の操作(MachineControls)には混ぜない。

## 手持ちを全部預ける。
## D は台の右の口(MachineControls)なので使わない。K は keep の K。
const DEPOSIT_KEY := KEY_K
## 1 ケースぶん引き出す。実機でもケース単位で受け取るので、1 枚ずつの操作は作らない。
const WITHDRAW_KEY := KEY_R

var wallet: PlayerWallet
var storage: MedalStorage


static func create(target_wallet: PlayerWallet, target_storage: MedalStorage) -> CounterControls:
	var controls := CounterControls.new()
	controls.name = "CounterControls"
	controls.wallet = target_wallet
	controls.storage = target_storage
	return controls


func _unhandled_input(event: InputEvent) -> void:
	# キーリピートは弾く。押しっぱなしで何ケースも出てこないように。
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		DEPOSIT_KEY:
			storage.deposit_all(wallet)
		WITHDRAW_KEY:
			storage.withdraw(wallet, MedalStorage.CASE_CAPACITY)
