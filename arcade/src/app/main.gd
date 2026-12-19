extends Node3D

## エントリポイント。部屋を建てて、台を 1 台置いて、カメラを台の前に据える。
##
## 台を増やすときはここに並べる。ArcadeRoom.bay_origin(index) が設置位置を返す。
##
## 起動オプション(`--` の後ろに付ける):
##   --credit=N        手持ちメダルの初期値(検証用。無ければ初回だけ 10 枚、以降は 0 枚)
##   --stations=4|6    島の席数
##   --demo            自動投入を回す(放置して挙動を見るとき)
##   --debug           検証用の計器を出す
##   --shots=DIR       スクリーンショットの出力先(絶対パス)
##   --shot-at=2,10,30 撮影する経過秒
##   --seconds=N       N 秒で自動終了

## XP は投入ごとに増えるので、毎回は書かない。この枚数ごとに書き出す。
## 落ちたときに失うのは最大でこのぶんだけ。終了時と段が上がったときにも書く。
const XP_SAVE_EVERY := 50
## 立ち位置の間を移る時間。店の端から端まで数歩。
const WALK_SEC := 0.8

var room: ArcadeRoom
var island: PusherIsland
var wallet: PlayerWallet
var camera: Camera3D
var save_state: PlayerState
var work_shift: WorkShift
var storage: MedalStorage
var experience: Experience
## 台の 1 回あたりのレート。XP の段で、働く額と同じ倍率に揃えて上がる。
var stake: MachineStake
## 取った景品(#78)。受付でメダルと交換する。
var prize_shelf: PrizeShelf
var machine_controls: MachineControls
var shop_panel: MedalShopPanel
var counter_panel: CounterPanel
var work_panel: WorkPanel
var race_panel: RacePanel
var store_walk: StoreWalk
## 台の前の視点。店内を歩いて戻ってくるときの行き先。
var _machine_view: Transform3D
## 席から見た目線。席を移ったら、新しい席にこれを当てる。
var _seat_view: Transform3D
var _hud: DevHud
var _curtain: LoadingCurtain
var _walk_tween: Tween
## 直前にいたのが店の外か。店の外との行き来は歩いて見せず、視点を切り替える。
var _left_outside := false


func _ready() -> void:
	var options := _parse_user_args()

	SceneEnvironment.build(self)

	room = ArcadeRoom.create()
	add_child(room)

	# 前回の続きを読む。壊れていても無くても初期状態で始まるだけで、起動は止まらない。
	save_state = SaveStore.load_state()
	var now_unix := int(Time.get_unix_time_from_system())
	# 手持ちは来店を記録する前に決める。記録した後だと初回が判定できない。
	var starting_medals := StartingHand.medals_for(save_state, options)
	save_state.cash += StartingHand.cash_for(save_state)
	# 預かりの失効は「前回の来店から」で見る。来店を記録する前に判定しないと、
	# 経過日数が常に 0 になって何年空けても失効しない。
	storage = MedalStorage.from_state(save_state)
	var expired := storage.expire_if_due(save_state.days_since_visit(now_unix))
	if expired > 0:
		print(
			(
				"[storage] 前回の来店から %d 日。預かり %d 枚が失効した"
				% [save_state.days_since_visit(now_unix), expired]
			)
		)
	storage.write_to(save_state)
	save_state.stamp_visit(now_unix)
	SaveStore.save(save_state)

	wallet = PlayerWallet.new()
	# 現金はセッションを跨いで残る。
	wallet.add_cash(save_state.cash)
	# 手持ちメダルは残らない。設計書 §12 の PlayerState に項目が無く、
	# §8 のとおり跨いで残る資産は預かりメダルだけ。初回だけ少し配る(StartingHand)。
	wallet.add_medals(starting_medals)
	wallet.cash_changed.connect(_on_cash_changed)
	storage.stored_changed.connect(_on_stored_changed)
	storage.case_name_changed.connect(_save.unbind(1))
	# 今日のシフト。再起動しても上限は戻らない。
	work_shift = WorkShift.from_state(save_state)
	# XP の段を、働く額と台のレートに同時に効かせる(設計書 §7.3)。
	# 片方だけ繋ぐ口は無い。収入だけ伸びると即座にインクリメンタルになる。
	experience = Experience.from_state(save_state)
	stake = MachineStake.new()
	experience.link(work_shift, stake)
	experience.tier_changed.connect(_save.unbind(1))

	island = PusherIsland.new()
	island.name = "PusherIsland"
	island.wallet = wallet
	island.stake = stake
	island.station_count = int(options.get("stations", PusherSpec.DEFAULT_STATION_COUNT))
	island.demo_running = options.has("demo")
	# 席ごとの癖を測るときに、最初からその席に座る。
	island.player_index = posmod(int(options.get("seat", 0)), island.station_count)
	# プレイヤーの席が島の設置位置に来るよう、島ごとずらす。
	# 席は島の中心から半径ぶん外にあるので、その分だけ引く。
	island.position = (
		ArcadeRoom.bay_origin(0)
		- PusherSpec.station_transform(island.player_index, island.station_count).origin
	)
	add_child(island)

	island.player_station().medal_inserted.connect(_on_medal_inserted)

	camera = Camera3D.new()
	camera.name = "PlayerView"
	camera.near = 0.05
	_place_camera(options)
	add_child(camera)

	machine_controls = MachineControls.create(island)
	add_child(machine_controls)
	# 店の機械の画面。貸機と受付は、その前に立つと開く(StoreWalk)。
	# B: 貸機の前へ / C: 受付の前へ / H: 競馬の前へ / Esc: 台の前へ戻る。働く(J)は店の外なので画面の開閉だけ。
	# 店ではどれか 1 台の前にしか立てないので、同時に 1 つだけ開く。
	shop_panel = MedalShopPanel.create(wallet)
	prize_shelf = PrizeShelf.from_state(save_state)
	prize_shelf.changed.connect(_save)
	counter_panel = CounterPanel.create(wallet, storage, prize_shelf)
	shop_panel.uses_toggle_key = false
	counter_panel.uses_toggle_key = false
	# 働くのは店の外の職場(#82)。J で出かけると画面が開く。
	work_panel = WorkPanel.create(wallet, work_shift)
	work_panel.uses_toggle_key = false
	add_child(WorkSite.new())
	# メダル競馬(#88)。H で筐体の前へ歩くと画面が開く。
	# 種は起動時刻から。固定にすると、毎回同じ出走表と勝ち馬になって覚えられてしまう。
	race_panel = RacePanel.create(wallet, HorseRace.new(int(Time.get_unix_time_from_system())))
	race_panel.uses_toggle_key = false
	var kiosks: Array[KioskPanel] = [
		shop_panel,
		work_panel,
		counter_panel,
		race_panel,
	]
	for kiosk in kiosks:
		add_child(kiosk)
	KioskPanel.make_exclusive(kiosks)
	var kiosk_audio := KioskAudio.new()
	kiosk_audio.name = "KioskAudio"
	add_child(kiosk_audio)
	KioskPanel.connect_audio(kiosks, kiosk_audio)
	# 隣の台から漏れ聞こえるメダルの音(#92)。
	add_child(
		StoreAmbience.create(
			ArcadeRoom.neighbour_sound_spots(), MedalSoundPicker.from_assets(20261220)
		)
	)
	_build_store_walk()
	_hide_until_warm()

	# 台と部屋が揃ってから焼く。メダルの金属感はこの映り込みで決まる。
	SceneEnvironment.add_reflection_probe(
		self, ArcadeRoom.bay_origin(0) + Vector3(0.0, -1.0, 0.0), Vector3(18.0, 26.0, 22.0)
	)

	if options.has("debug"):
		_hud = DevHud.create(island.player_station())
		_hud.work_shift = work_shift
		_hud.storage = storage
		_hud.experience = experience
		_hud.stake = stake
		add_child(_hud)
		# 本番の「働く」画面ができるまでの検証用。W キーで 1 回働く。
		add_child(WorkControls.create(wallet, work_shift))
		# 受付カウンターができるまでの検証用。K で全部預け、R で 1 ケース引き出す。
		add_child(CounterControls.create(wallet, storage))

	if options.has("shots"):
		add_child(
			ViewportCapture.create(
				str(options["shots"]), _parse_times(str(options.get("shot-at", "5")))
			)
		)

	if options.has("seconds"):
		_quit_after(float(options["seconds"]))


## 現金が動いたら書き出す。今日のシフトの残りも一緒に書く。
##
## 終了時だけに寄せると、落ちたときに丸ごと失う。変わった時点で書く。
## 働いて現金が増えるのは作業の間隔(WorkShift.TASK_INTERVAL_SEC、約 3.3 秒)に
## 1 回までなので、書き込みはそれ以上の頻度にならない。間引きは要らない。
func _on_cash_changed(cash: int) -> void:
	save_state.cash = cash
	_save()


## 預かりが動いたら書き出す。手持ちは保存しないので、預けた時点で残すしかない。
func _on_stored_changed(_total: int) -> void:
	_save()


## 台に入れた 1 回ぶんを XP にする。XP はレートに関係なく「投入 1 回」で数える。
## レートで数えると上の段ほど XP が速く貯まり、段の間隔を広げた意味が薄れる。
func _on_medal_inserted() -> void:
	experience.gain(1)
	if experience.xp % XP_SAVE_EVERY == 0:
		_save()


## 動いているものを全部セーブに写して書き出す。現金は wallet が持つので別に写す。
func _save() -> void:
	work_shift.write_to(save_state)
	storage.write_to(save_state)
	experience.write_to(save_state)
	prize_shelf.write_to(save_state)
	SaveStore.save(save_state)


## 終わるとき。XP は間引いて書いているので、端数をここで残す。
## 窓を閉じても --seconds で抜けても通る。
func _exit_tree() -> void:
	if save_state != null:
		_save()


## 店内の立ち位置をつなぐ(#58)。着いたらその機械の画面を開き、視点を移す。
func _build_store_walk() -> void:
	_machine_view = camera.transform
	store_walk = StoreWalk.new()
	store_walk.name = "StoreWalk"
	add_child(store_walk)
	store_walk.arrived.connect(_on_arrived)
	store_walk.left.connect(_on_left)
	store_walk.seat_requested.connect(
		func(step: int) -> void:
			island.move_to_seat(
				PusherIsland.neighbor_seat(island.player_index, step, island.station_count)
			)
	)
	island.seat_changed.connect(_on_seat_changed)
	# 画面を Esc で閉じたら台の前へ戻る。
	shop_panel.closed.connect(store_walk.step_back_from.bind(StoreWalk.Spot.LENDER))
	counter_panel.closed.connect(store_walk.step_back_from.bind(StoreWalk.Spot.COUNTER))
	work_panel.closed.connect(store_walk.step_back_from.bind(StoreWalk.Spot.WORK))
	race_panel.closed.connect(store_walk.step_back_from.bind(StoreWalk.Spot.RACE))


func _on_arrived(spot: int) -> void:
	# 台への投入は台の前でしか受け付けない。
	machine_controls.set_process_unhandled_input(spot == StoreWalk.Spot.MACHINE)
	match spot:
		StoreWalk.Spot.LENDER:
			_walk_camera(ArcadeRoom.lender_view(ArcadeRoom.PLAYER_SIDE))
			shop_panel.open()
		StoreWalk.Spot.COUNTER:
			_walk_camera(ArcadeRoom.counter_view(ArcadeRoom.PLAYER_SIDE))
			counter_panel.open()
		StoreWalk.Spot.WORK:
			_walk_camera(WorkSite.desk_view())
			work_panel.open()
		StoreWalk.Spot.RACE:
			_walk_camera(ArcadeRoom.race_view())
			race_panel.open()
		_:
			_walk_camera(_machine_view)


## 新しい席に、投入の XP・計器・視点をつなぎ直す(#60)。
## 盤面ができるまでは起動時と同じ幕で隠す。
## shortcut: 映り込み(ReflectionProbe)は最初の席の周りにしかない。席ごとの見え方がずれたら席ごとに置く。
func _on_seat_changed(station: PusherStation) -> void:
	station.medal_inserted.connect(_on_medal_inserted)
	if _hud != null:
		_hud.machine = station
	_machine_view = _view_from(station)
	if _walk_tween != null:
		_walk_tween.kill()
	camera.transform = _machine_view
	_hide_until_warm()


func _on_left(spot: int) -> void:
	_left_outside = StoreWalk.is_outside(spot)
	match spot:
		StoreWalk.Spot.LENDER:
			shop_panel.close()
		StoreWalk.Spot.COUNTER:
			counter_panel.close()
		StoreWalk.Spot.WORK:
			work_panel.close()
		StoreWalk.Spot.RACE:
			race_panel.close()


## 視点を歩く速さで移す。瞬間移動にすると、どこへ来たのかが分からない。
## 店の外との行き来は、歩いて見せると店の壁を突き抜けるので切り替える。
func _walk_camera(target: Transform3D) -> void:
	if _walk_tween != null:
		_walk_tween.kill()
	if _left_outside or StoreWalk.is_outside(store_walk.current):
		camera.transform = target
		return
	_walk_tween = create_tween()
	_walk_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walk_tween.tween_property(camera, "transform", target, WALK_SEC)


## 既定は台が決める観覧位置。`--cam` / `--look` / `--fov` で上書きできる。
## 画角合わせは実際の絵を見ながらでないと決まらないので、コードを触らずに振れるようにしてある。
func _place_camera(options: Dictionary) -> void:
	var eye := PusherSpec.VIEW_EYE
	var target := PusherSpec.VIEW_TARGET
	var fov := PusherSpec.VIEW_FOV
	if options.has("cam"):
		eye = _parse_vector(str(options["cam"]), eye)
	if options.has("look"):
		target = _parse_vector(str(options["look"]), target)
	if options.has("fov"):
		fov = float(options["fov"])
	camera.fov = fov
	# 目線は「プレイヤーの席のローカル座標」で書いてある。
	# 島が回転して置かれていても、席の変換を通せばそのまま効く。
	_seat_view = Transform3D(Basis.IDENTITY, eye).looking_at(target, Vector3.UP)
	camera.transform = _view_from(island.player_station())


func _view_from(station: PusherStation) -> Transform3D:
	return island.transform * station.transform * _seat_view


func _parse_vector(text: String, fallback: Vector3) -> Vector3:
	var parts := text.split(",", false)
	if parts.size() != 3:
		return fallback
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


## 盤面ができあがるまで画面を隠す。準備中であることと進み具合を出す(LoadingCurtain)。
## 席を移ると張り直す。前の幕は前の席の準備を待っていて、もう上がらないので外す。
func _hide_until_warm() -> void:
	if is_instance_valid(_curtain):
		_curtain.queue_free()
	var station := island.player_station()
	_curtain = LoadingCurtain.create()
	_curtain.source = station.warmup_progress
	add_child(_curtain)
	station.warmed_up.connect(_curtain.finish)


## 指定秒で成績を出して終了する。
##
## `--headless` と組み合わせると窓が無いので、手で投入して数字を汚す余地が無い。
## 形状だけの評価をしたいときはこの形で回す。
func _quit_after(seconds: float) -> void:
	var timer := get_tree().create_timer(seconds)
	timer.timeout.connect(
		func() -> void:
			var station := island.player_station()
			# 還元率は「払い出し / 投入」だけで足りる。
			#
			# 抽選の当たりはクレジットに足されず、ホッパーから盤面へ出るだけなので、
			# プレイヤーの手取りは前端から落ちた枚数がすべて。抽選ぶんもそこを通る。
			# 抽選の当たり枚数は還元率ではなく「盤面へいくら供給したか」として見る。
			#
			# ただしこの数字は収束が遅い。供給されたメダルが前端まで運ばれるには
			# 何往復もかかるので、短い試験では供給が場に溜まったまま終わる。
			print(
				(
					(
						"[soak] %.0f秒  場 %d枚  投入 %d  払い出し %d  横穴 %d  逸脱 %d\n"
						+ "       チェッカー %d  抽選当たり %d枚(未払出 %d)  還元率 %.0f%%"
					)
					% [
						seconds,
						station.active_count(),
						station.insert_count,
						station.payout_count,
						station.side_loss_count,
						station.void_count,
						station.chucker_count,
						station.lottery_reward,
						station.hopper.pending() if station.hopper != null else 0,
						station.lifetime_payout_ratio() * 100.0,
					]
				)
			)
			get_tree().quit()
	)


func _parse_times(text: String) -> Array[float]:
	var times: Array[float] = []
	for piece in text.split(",", false):
		times.append(float(piece))
	times.sort()
	return times


## `--key=value` と `--flag` の両方を受ける。
func _parse_user_args() -> Dictionary:
	var options := {}
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			continue
		var body := argument.substr(2)
		var separator := body.find("=")
		if separator == -1:
			options[body] = true
		else:
			options[body.left(separator)] = body.substr(separator + 1)
	return options
