class_name RoundedBox
extends RefCounted

## 角を丸めた箱のメッシュ。
##
## 筐体が作り物に見える一番の原因は、直角の角だった。実物の樹脂や金物は必ず角が丸く、
## そこに照明の細い照り返しが走る。BoxMesh には丸みを付ける口が無いので、ここで作る。

## 角 1 つを何分割するか。遠目に円く見える最小限。
const CORNER_STEPS := 4


## size は外寸。radius は薄い辺の半分までに抑える。
static func mesh(size: Vector3, radius: float) -> ArrayMesh:
	var half := size * 0.5
	var r := minf(radius, minf(half.x, minf(half.y, half.z)))
	var core := half - Vector3.ONE * r

	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()

	for axis in 3:
		for direction in [-1.0, 1.0]:
			# 面の横と縦。axis から順に回すと、向きが + のとき右手系になる。
			var u_axis := (axis + 1) % 3
			var v_axis := (axis + 2) % 3
			var us := _stops(half[u_axis], core[u_axis])
			var vs := _stops(half[v_axis], core[v_axis])
			var start := points.size()
			for v in vs:
				for u in us:
					var p := Vector3.ZERO
					p[axis] = direction * half[axis]
					p[u_axis] = u
					p[v_axis] = v
					# 芯の箱に落とした点から、r だけ外へ押し出す。
					var inner := p.clamp(-core, core)
					var normal := (p - inner).normalized()
					points.append(inner + normal * r)
					normals.append(normal)
			var columns := us.size()
			for row in vs.size() - 1:
				for column in columns - 1:
					var a := start + row * columns + column
					var b := a + 1
					var c := a + columns
					var d := c + 1
					if direction > 0.0:
						indices.append_array([a, c, b, b, c, d])
					else:
						indices.append_array([a, b, c, b, d, c])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


## 辺に沿った刻み。平らな所は割らず、角の丸みだけを細かくする。
## 立方体の面から押し出すので、45° までの正接で刻むと角が等間隔になる。
static func _stops(half: float, core: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var r := half - core
	for i in CORNER_STEPS + 1:
		out.append(-core - r * tan(PI * 0.25 * (1.0 - float(i) / CORNER_STEPS)))
	for i in CORNER_STEPS + 1:
		out.append(core + r * tan(PI * 0.25 * float(i) / CORNER_STEPS))
	return out
