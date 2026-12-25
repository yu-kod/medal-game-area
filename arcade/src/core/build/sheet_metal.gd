class_name SheetMetal
extends RefCounted

## 板から作れる形だけを作る。
##
## 実機の金物はほとんどが、一定の厚みの板を切って曲げた物でできている。
## ここを通せば、厚みの無い板や、曲げでは作れない形にはならない。


## 曲げ板。profile(xy 平面の折れ線)の角を bend の半径で丸め、厚みを付けて z へ length 伸ばす。
## 中心は z = 0。profile は板厚の真ん中を通る線。
static func folded(
	profile: PackedVector2Array, length: float, thickness: float, bend: float
) -> ArrayMesh:
	var line := _rounded(profile, bend)
	var half := thickness * 0.5
	var z := length * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		var out_a: Vector2 = a[1]
		var out_b: Vector2 = b[1]
		var a_out: Vector2 = a[0] + out_a * half
		var a_in: Vector2 = a[0] - out_a * half
		var b_out: Vector2 = b[0] + out_b * half
		var b_in: Vector2 = b[0] - out_b * half
		_wall(tool, a_out, b_out, z, out_a, out_b)
		_wall(tool, b_in, a_in, z, -out_b, -out_a)
		# 木口。
		_face(tool, [a_out, b_out, b_in, a_in], z)
		_face(tool, [a_in, b_in, b_out, a_out], -z)
	# 板の始まりと終わりの縁。
	for end: Array in [[line[0], -1.0], [line[-1], 1.0]]:
		var at: Vector2 = end[0][0]
		var out: Vector2 = end[0][1]
		var ahead := Vector2(out.y, -out.x) * float(end[1])
		var first: Vector2 = at + out * half * float(end[1])
		var last: Vector2 = at - out * half * float(end[1])
		_wall(tool, first, last, z, ahead, ahead)
	return tool.commit()


## 切り抜いた平らな板。outline は xy 平面で反時計回り。中心は z = 0。
## 面 0 が表と裏、面 1 が切り口。透明樹脂は切り口だけが光るので、素材を分けられるようにする。
static func cut_plate(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	var low := outline[0]
	var high := outline[0]
	for point in outline:
		low = low.min(point)
		high = high.max(point)
	var size := high - low
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := Geometry2D.triangulate_polygon(outline)
	for side in [1.0, -1.0]:
		faces.set_normal(Vector3(0.0, 0.0, side))
		for i in range(0, index.size(), 3):
			var corners := [outline[index[i]], outline[index[i + 1]], outline[index[i + 2]]]
			var turn: float = (corners[1] - corners[0]).cross(corners[2] - corners[0])
			# Godot の表は時計回り。
			if turn * side > 0.0:
				corners.reverse()
			for corner: Vector2 in corners:
				faces.set_uv(Vector2((corner.x - low.x) / size.x, (high.y - corner.y) / size.y))
				faces.add_vertex(Vector3(corner.x, corner.y, side * thickness * 0.5))
	var result := faces.commit()
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var along := (b - a).normalized()
		var out := Vector2(along.y, -along.x)
		_wall(rim, b, a, thickness * 0.5, out, out)
	return rim.commit(result)


## 四角い板の輪郭。cut は四隅を落とす量。
static func rect(half: Vector2, cut := 0.0) -> PackedVector2Array:
	if cut <= 0.0:
		return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	return PackedVector2Array(
		[
			Vector2(-half.x + cut, -half.y),
			Vector2(half.x - cut, -half.y),
			Vector2(half.x, -half.y + cut),
			Vector2(half.x, half.y - cut),
			Vector2(half.x - cut, half.y),
			Vector2(-half.x + cut, half.y),
			Vector2(-half.x, half.y - cut),
			Vector2(-half.x, -half.y + cut),
		]
	)


## 折れ線を [位置, 外向き] の列にする。曲げの所は円弧に置き換える。
static func _rounded(profile: PackedVector2Array, bend: float) -> Array:
	var out := []
	var last := profile.size() - 1
	for i in last + 1:
		var before := (profile[i] - profile[maxi(i - 1, 0)]).normalized()
		var after := (profile[mini(i + 1, last)] - profile[i]).normalized()
		if i == 0:
			out.append([profile[i], Vector2(-after.y, after.x)])
			continue
		if i == last:
			out.append([profile[i], Vector2(-before.y, before.x)])
			continue
		var turn := before.angle_to(after)
		var back := bend * tan(absf(turn) * 0.5)
		var from := profile[i] - before * back
		var side := signf(turn)
		var center := from + Vector2(-before.y, before.x) * side * bend
		for step in 5:
			var angle := turn * step / 4.0
			var out_dir := Vector2(-before.y, before.x).rotated(angle)
			out.append([center - out_dir * side * bend, out_dir])
	return out


## a から b への線を z 方向に立てた帯。進む向きの左が表。
static func _wall(
	tool: SurfaceTool, a: Vector2, b: Vector2, z: float, out_a: Vector2, out_b: Vector2
) -> void:
	var points := [[a, z, out_a], [a, -z, out_a], [b, -z, out_b], [b, z, out_b]]
	for index: int in [0, 1, 2, 0, 2, 3]:
		var point: Array = points[index]
		var at: Vector2 = point[0]
		var out: Vector2 = point[2]
		tool.set_normal(Vector3(out.x, out.y, 0.0))
		tool.add_vertex(Vector3(at.x, at.y, point[1]))


static func _face(tool: SurfaceTool, corners: Array, z: float) -> void:
	tool.set_normal(Vector3(0.0, 0.0, signf(z)))
	for index: int in [0, 1, 2, 0, 2, 3]:
		var at: Vector2 = corners[index]
		tool.add_vertex(Vector3(at.x, at.y, z))
