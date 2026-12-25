class_name TubeMesh
extends RefCounted

## 折れ線に沿った丸い管。光る樹脂の筒と、曲げた針金のレールに使う。
##
## UV は x が周(0〜1)、y が道のりを半径で割った長さ。太さが違っても模様の目が揃う。

const SIDES := 12


## points は 2 点以上。半径は途中で変わらない。
static func mesh(points: PackedVector3Array, radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var frame := Basis.looking_at(points[1] - points[0], _side_hint(points[1] - points[0]))
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		# 前の輪の向きを引き継ぐ。毎回決め直すと、向きが変わる所で管がねじれる。
		frame = Basis.looking_at(ahead, frame.y)
		if i > 0:
			along += points[i].distance_to(points[i - 1]) / radius
		for side in SIDES + 1:
			var angle := TAU * side / SIDES
			var out := frame.x * cos(angle) + frame.y * sin(angle)
			tool.set_normal(out)
			tool.set_uv(Vector2(float(side) / SIDES, along))
			tool.add_vertex(points[i] + out * radius)
	for i in points.size() - 1:
		for side in SIDES:
			var a := i * (SIDES + 1) + side
			var b := a + SIDES + 1
			for index: int in [a, a + 1, b, b, a + 1, b + 1]:
				tool.add_index(index)
	return tool.commit()


## from から to へ、control に引かれて曲がる点の列(2 次ベジエ)。
static func bend(from: Vector3, control: Vector3, to: Vector3, steps := 12) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		out.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	return out


static func _side_hint(direction: Vector3) -> Vector3:
	return Vector3.RIGHT if absf(direction.normalized().y) > 0.9 else Vector3.UP
