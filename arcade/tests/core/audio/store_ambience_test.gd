extends GdUnitTestSuite

## 店の環境音(#92)。隣の台からメダルの音がときどき漏れ聞こえる。
##
## 音の良し悪しは耳の領域なのでテストしない。鳴らす間隔と場所の散らばりを見る。


func _banks() -> Dictionary:
	return {
		MedalSoundPicker.Layer.SINGLE: ["one"],
		MedalSoundPicker.Layer.FEW: ["few"],
		MedalSoundPicker.Layer.MANY: ["many"],
	}


func _spots() -> Array[Vector3]:
	return [Vector3(-10, 0, 0), Vector3(10, 0, 0), Vector3(0, 0, -30)]


func _ambience(spots: Array[Vector3]) -> StoreAmbience:
	var ambience: StoreAmbience = auto_free(
		StoreAmbience.create(spots, MedalSoundPicker.new(_banks(), 5), 11)
	)
	ambience.plays_audio = false
	add_child(ambience)
	return ambience


func _record(ambience: StoreAmbience) -> Array[int]:
	var spots: Array[int] = []
	ambience.sound_requested.connect(func(_path: String, spot: int) -> void: spots.append(spot))
	return spots


func _run(ambience: StoreAmbience, seconds: float) -> void:
	var step := 0.1
	for i in int(seconds / step):
		ambience.advance(step)


func test_it_is_quiet_until_the_first_gap_passes() -> void:
	var ambience := _ambience(_spots())
	var heard := _record(ambience)
	ambience.advance(StoreAmbience.GAP_MIN_SEC * 0.5)
	assert_array(heard).is_empty()


func test_sounds_come_at_irregular_gaps_within_the_range() -> void:
	var ambience := _ambience(_spots())
	var heard := _record(ambience)
	var seconds := 120.0
	_run(ambience, seconds)
	assert_int(heard.size()).is_between(
		int(seconds / StoreAmbience.GAP_MAX_SEC), int(seconds / StoreAmbience.GAP_MIN_SEC) + 1
	)


func test_every_neighbour_is_heard_sooner_or_later() -> void:
	var ambience := _ambience(_spots())
	var heard := _record(ambience)
	_run(ambience, 120.0)
	for spot in _spots().size():
		assert_bool(heard.has(spot)).is_true()


func test_there_is_one_voice_per_neighbour() -> void:
	var ambience := _ambience(_spots())
	assert_int(ambience.voices().size()).is_equal(_spots().size())
	for index in _spots().size():
		assert_vector(ambience.voices()[index].position).is_equal(_spots()[index])


func test_no_neighbours_means_silence() -> void:
	var empty: Array[Vector3] = []
	var ambience := _ambience(empty)
	var heard := _record(ambience)
	_run(ambience, 20.0)
	assert_array(heard).is_empty()
