class_name DevHud
extends CanvasLayer

## 開発中に台の内部状態を見るための計器。
##
## 設計書 1 章が排除している「演出 UI」ではなく検証用の計器なので、
## `--debug` を付けたときだけ現れる。製品の画面には絶対に載せない。

const TEXT_ORIGIN := Vector2(24.0, 52.0)

var machine: PusherStation
## 今日のシフト。main.gd が渡す。無ければ現金の行を出さない。
var work_shift: WorkShift
## 預かりメダル。main.gd が渡す。無ければ預かりの行を出さない。
var storage: MedalStorage
## XP と台のレート。main.gd が渡す。無ければ XP の行を出さない。
## 段も倍率も製品の画面には出さない(設計書 §7.4)。ここは検証用の計器だけ。
var experience: Experience
var stake: MachineStake

var _label: Label
var _elapsed := 0.0
var _worst_frame := 0.0


## ラベルはツリーに入る前にここで組む。_ready() 内で add_child すると描画されない。
static func create(target: PusherStation) -> DevHud:
	var hud := DevHud.new()
	hud.name = "DevHud"
	hud.machine = target

	var label := Label.new()
	label.name = "Readout"
	label.offset_left = TEXT_ORIGIN.x
	label.offset_top = TEXT_ORIGIN.y
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	hud.add_child(label)
	hud._label = label

	return hud


func _process(delta: float) -> void:
	_elapsed += delta
	_worst_frame = maxf(_worst_frame, delta)
	# 成績は投入枚数で正規化する。時間あたりにすると、手で遊んだときの
	# 投入ペースの揺れと手を止めている時間が混ざって台の性質が読めなくなる。
	_label.text = (
		(
			"%.0f 秒 (物理 %.0f 秒 / 自動投入 %d 回)  fps %d (最悪 %.1f ms)\n"
			+ "場 %d 枚  手持ち %d 枚\n"
			+ "投入 %d  払い出し %d  サイド落下 %d  逸脱 %d\n"
			+ "払出率  通算 %.0f%%  直近%d枚 %.0f%%\n"
			+ "チェッカー %d  保留 %d  抽選当たり %d 枚(未払出 %d)"
		)
		% [
			_elapsed,
			machine.physics_seconds,
			machine.demo_fires,
			Engine.get_frames_per_second(),
			_worst_frame * 1000.0,
			machine.active_count(),
			machine.wallet.medals(),
			machine.insert_count,
			machine.payout_count,
			machine.side_loss_count,
			machine.void_count,
			machine.lifetime_payout_ratio() * 100.0,
			PusherStation.RTP_WINDOW,
			machine.recent_payout_ratio() * 100.0,
			machine.chucker_count,
			machine.roulette.stock if machine.roulette != null else 0,
			machine.lottery_reward,
			machine.hopper.pending() if machine.hopper != null else 0,
		]
	)
	_label.text += "\n" + machine.mechanism_line()
	if work_shift != null:
		_label.text += (
			"\n現金 %d 円  今日あと %d 円  [W] 働く"
			% [
				machine.wallet.cash(),
				work_shift.remaining_today(
					Time.get_unix_time_from_system(), WorkControls.local_utc_offset_sec()
				),
			]
		)
	if experience != null and stake != null and work_shift != null:
		_label.text += "\n" + experience_line(experience, stake, work_shift)
	if storage != null:
		_label.text += (
			"\n預かり %d 枚(%d ケース)  [K] 全部預ける  [R] 1 ケース引き出す" % [storage.total(), storage.case_count()]
		)


## XP の行。段・次の閾値・台のレートと働く倍率(この 2 つは常に同じはず)。
static func experience_line(progress: Experience, rate: MachineStake, shift: WorkShift) -> String:
	var line := "XP %d  段 %d" % [progress.xp, progress.tier()]
	if progress.tier() + 1 < Experience.TIERS.size():
		line += "(次 %d)" % int(Experience.TIERS[progress.tier() + 1]["xp"])
	line += "  レート x%d  働く x%d" % [rate.value, shift.income_multiplier]
	return line
