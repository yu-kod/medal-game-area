extends GdUnitTestSuite

## クレーンの 3 本爪(#70)。実際に Jolt で景品を抱えて持ち上げるところまで通す。
##
## 見るのは「真ん中なら上がる / 外せば上がらない / 開いたままなら上がらない」だけ。
## 揺れ方や落ちる確率のような細かい挙動は固定しない。

const ORIGIN := Vector3(10.0, 5.0, 0.0)
## 持ち上げる高さ。
const LIFT := 3.0


func _floor() -> void:
	var body: StaticBody3D = auto_free(StaticBody3D.new())
	body.collision_layer = PhysicsLayers.FIELD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 0.2, 8)
	shape.shape = box
	body.add_child(shape)
	body.position = ORIGIN + Vector3(0, -0.1, 0)
	add_child(body)


func _prize() -> CranePrize:
	var prize: CranePrize = auto_free(CranePrize.create())
	prize.position = ORIGIN + Vector3(0, CranePrize.RADIUS, 0)
	add_child(prize)
	return prize


func _claw(offset_x: float) -> CraneClaw:
	var claw: CraneClaw = auto_free(CraneClaw.create())
	claw.position = ORIGIN + Vector3(offset_x, CraneClaw.GRAB_HEIGHT + LIFT, 0)
	add_child(claw)
	return claw


func _wait_physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


## 下ろす → (閉じる) → 上げる。動かすのは物理フレームごとに少しずつ。
func _play(claw: CraneClaw, close: bool) -> void:
	await _wait_physics(90)  # 景品が落ち着くのを待つ
	var steps := 180
	for i in steps:
		claw.position.y -= LIFT / steps
		await get_tree().physics_frame
	for i in steps:
		if close:
			claw.set_closure(float(i + 1) / steps)
		await get_tree().physics_frame
	for i in steps:
		claw.position.y += LIFT / steps
		await get_tree().physics_frame
	await _wait_physics(60)


func test_a_centered_grab_lifts_the_prize() -> void:
	_floor()
	var prize := _prize()
	var claw := _claw(0.0)
	await _play(claw, true)
	(
		assert_float(prize.position.y)
		. override_failure_message("真ん中でつかんだのに持ち上がらない: y=%.2f" % prize.position.y)
		. is_greater(ORIGIN.y + LIFT * 0.6)
	)


func test_a_far_miss_leaves_the_prize() -> void:
	_floor()
	var prize := _prize()
	var claw := _claw(CraneClaw.OPEN_REACH + CranePrize.RADIUS + 0.4)
	await _play(claw, true)
	assert_float(prize.position.y).is_less(ORIGIN.y + CranePrize.RADIUS * 2.0)


func test_an_open_claw_lifts_nothing() -> void:
	_floor()
	var prize := _prize()
	var claw := _claw(0.0)
	await _play(claw, false)
	assert_float(prize.position.y).is_less(ORIGIN.y + CranePrize.RADIUS * 2.0)
