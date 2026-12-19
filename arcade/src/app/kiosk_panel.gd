class_name KioskPanel
extends CanvasLayer

## 店の機械の前に立ったときの画面(貸機・働く・受付カウンター)に共通の開け閉め。
##
## - 決まったキーで開く / 閉じる。キーリピートは無視する
## - Esc で閉じる
## - make_exclusive() で束ねると、同時に 1 つしか開かない(店ではどれか 1 台の前にしか立てない)
##
## 店内移動(Phase 3)が入ったら、キーの代わりに「機械の前に立った」ことで open() を呼ぶ。

## 開いた。ほかの画面を閉じる合図にも使う。
signal opened
## メダルが実際に動いた(買えた・預けた・引き出した)。音を鳴らす合図。動いた枚数を渡す。
signal medals_moved(count: int)

## 前面に出す層。暗幕(LoadingCurtain、64)より下。
const LAYER := 10


## 店の機械の音を、束ねた画面ぜんぶにつなぐ。
static func connect_audio(panels: Array[KioskPanel], audio: KioskAudio) -> void:
	for panel in panels:
		panel.medals_moved.connect(audio.play_medals)


## 同時に 1 つしか開かないように束ねる。
static func make_exclusive(panels: Array[KioskPanel]) -> void:
	for panel in panels:
		panel.opened.connect(
			func() -> void:
				for other in panels:
					if other != panel:
						other.close()
		)


func open() -> void:
	if visible:
		return
	visible = true
	_on_opened()
	opened.emit()


func close() -> void:
	visible = false


## 開閉のキー。画面ごとに上書きする。
func _toggle_key() -> Key:
	return KEY_NONE


## 開いた直後に読み直したいものがあれば上書きする。
func _on_opened() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == _toggle_key():
		if visible:
			close()
		else:
			open()
	elif event.keycode == KEY_ESCAPE and visible:
		close()
