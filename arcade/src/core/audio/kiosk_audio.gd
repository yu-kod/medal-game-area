class_name KioskAudio
extends Node

## 店の機械(貸機・受付カウンター)でメダルが動いたときの音(#52)。
##
## 貸機からカップへ流れ出る音、ケースへ流し込む音。設計書 §11 の「リアルさの 9 割は音」。
## 素材は台と同じメダル音(MedalSoundPicker)の枚数別の系統をそのまま使う。
##
## 機械の前に立っている前提なので、位置を持たない AudioStreamPlayer で鳴らす。

## 鳴らす音を決めた。テストはここを見る(MachineAudio と同じ形)。
signal sound_requested(path: String)

## 台の音より少し控えめ。目の前の盤面の音を消さない。
const VOLUME_DB := -6.0

var _picker: MedalSoundPicker
var _player: AudioStreamPlayer


func _ready() -> void:
	_picker = MedalSoundPicker.from_assets(20261219)
	_player = AudioStreamPlayer.new()
	_player.name = "Voice"
	_player.volume_db = VOLUME_DB
	add_child(_player)


## count 枚が動いた音。0 枚以下は鳴らさない。
func play_medals(count: int) -> void:
	if count <= 0:
		return
	var path := _picker.pick(count)
	if path.is_empty():
		return
	sound_requested.emit(path)
	_player.stream = load(path)
	_player.play()
