class_name PusherIsland
extends ArcadeMachine

## プッシャーの島。中央のタワーを 4 席または 6 席が囲む、日本のメダルコーナーの標準形。
##
## 席(PusherStation)は完全に独立していて、フィールドもプッシャー盤も払い出しも別々。
## 島が持っているのは中央塔と基壇、つまり見た目と、いずれ載るジャックポットだけ。
##
## 物理を回すのはプレイヤーが座っている 1 席だけ。残りは見た目の山を置く。
## 全席で回すと 1 席 300 枚 × 6 = 1800 剛体になって成立しない。
##
## ArcadeMachine の契約(insert_medal / medals_paid_out)はプレイヤーの席へ素通しする。
## 店内から見れば島がひとつの「台」で、席はその内部構造という扱い。

## 席数。4 と 6 のどちらでも組める。
var station_count := PusherSpec.DEFAULT_STATION_COUNT
## プレイヤーが座っている席。ここだけ物理を回す。
var player_index := 0
var wallet: PlayerWallet
## 台の 1 回あたりのレート。プレイヤーの席にだけ渡す。XP の段で上がる(MachineStake)。
var stake: MachineStake
var demo_running := false

var stations: Array[PusherStation] = []

## 席を移った。新しく物理で回り始めた席を渡す。つなぎ直しの合図。
signal seat_changed(station: PusherStation)


func _ready() -> void:
	machine_name = "PUSHER"
	if wallet == null:
		wallet = PlayerWallet.new()

	for index in station_count:
		stations.append(_make_station(index))

	PusherTower.build(self, station_count)
	PusherCorner.build(self, station_count)


## 島を step 席ぶん回った先の席。島は輪なので端は反対側につながる。
static func neighbor_seat(index: int, step: int, count: int) -> int:
	return posmod(index + step, count)


## 別の席へ移る。元の席は見た目だけに戻し、移った先を物理で回す。
## 元の盤面は置いていく。物理を回せるのは 1 席だけなので、持ち越す先が無い。
func move_to_seat(index: int) -> void:
	if index == player_index:
		return
	var previous := player_index
	player_index = index
	for seat in [previous, index]:
		var old := stations[seat]
		remove_child(old)
		old.free()
		stations[seat] = _make_station(seat)
	seat_changed.emit(player_station())


func _make_station(index: int) -> PusherStation:
	var station := PusherStation.new()
	station.name = "Station%d" % index
	station.station_index = index
	station.simulated = index == player_index
	station.transform = PusherSpec.station_transform(index, station_count)
	if station.simulated:
		station.wallet = wallet
		station.stake = stake
		station.demo_running = demo_running
	add_child(station)
	return station


## プレイヤーが座っている席。
func player_station() -> PusherStation:
	return stations[player_index]


## 島の原点から見たプレイヤーの目線。
func view_anchor() -> Transform3D:
	var station := player_station()
	return station.transform * station.view_anchor()


func insert_medal(lane := 0.0) -> bool:
	return player_station().insert_medal(lane)
