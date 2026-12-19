class_name StoreAmbience
extends Node3D

## 店の環境音(#92)。隣の台からメダルの音がときどき漏れ聞こえる。
##
## 設計書 §3 Phase 3 の「環境音」の最初の一歩。§11「リアルさの 9 割は音」。
## 素材は台と同じメダル音(MedalSoundPicker)。BGM と音ゲーの漏れ音は素材が無いので、まだ無い。
## 隣の台ごとに 3D の音源を置き、距離で減衰させる。鳴る間隔・台・枚数は種を指定した乱数で散らす。
## 決まった周期で鳴ると、すぐに作り物だと分かる。

## 何か鳴った。テストはここを見る(MachineAudio と同じ形)。spot は隣の台の番号。
signal sound_requested(path: String, spot: int)

## 次に鳴るまでの間隔。店のどこかで、数秒に 1 回は何かが落ちている。
const GAP_MIN_SEC := 0.6
const GAP_MAX_SEC := 3.5
## 1 回に落ちる枚数の上限。ほとんどは数枚で、たまに山が崩れる。
const MAX_COUNT := 12
## 自分の台の音を消さない控えめな音量。距離の減衰がさらに乗る。
const VOLUME_DB := -12.0
## 減衰の基準距離(10 倍スケール)。隣の島(15 単位ほど先)で、はっきり遠く聞こえる。
const UNIT_SIZE := 6.0

## false にすると音は鳴らさず、合図だけ出す。テスト用。
var plays_audio := true

var _picker: MedalSoundPicker
var _voices: Array[AudioStreamPlayer3D] = []
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


static func create(
	spots: Array[Vector3], picker: MedalSoundPicker, seed_value: int = 20261219
) -> StoreAmbience:
	var ambience := StoreAmbience.new()
	ambience.name = "StoreAmbience"
	ambience._picker = picker
	ambience._rng.seed = seed_value
	for index in spots.size():
		var voice := AudioStreamPlayer3D.new()
		voice.name = "Neighbour%d" % index
		voice.position = spots[index]
		voice.volume_db = VOLUME_DB
		voice.unit_size = UNIT_SIZE
		ambience.add_child(voice)
		ambience._voices.append(voice)
	ambience._wait = ambience._next_gap()
	return ambience


## 隣の台ごとの音源。spots と同じ並び。
func voices() -> Array[AudioStreamPlayer3D]:
	return _voices


## 時間を進める。間隔が来たら、どこかの台で 1 回鳴らす。
func advance(delta: float) -> void:
	if _voices.is_empty():
		return
	_wait -= delta
	while _wait <= 0.0:
		_play_one()
		_wait += _next_gap()


func _process(delta: float) -> void:
	advance(delta)


func _play_one() -> void:
	var spot := _rng.randi_range(0, _voices.size() - 1)
	# 小さい枚数ほど起きやすい。2 回振った小さいほうを取る。
	var count := mini(_rng.randi_range(1, MAX_COUNT), _rng.randi_range(1, MAX_COUNT))
	var path := _picker.pick(count)
	if path.is_empty():
		return
	sound_requested.emit(path, spot)
	if plays_audio:
		_voices[spot].stream = load(path)
		_voices[spot].play()


func _next_gap() -> float:
	return _rng.randf_range(GAP_MIN_SEC, GAP_MAX_SEC)
