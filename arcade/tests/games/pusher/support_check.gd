class_name SupportCheck
extends RefCounted

## 部品どうしが触れ合って、anchor までつながっているかを調べる。
## 外接箱で見るので、斜めの部品には甘い。


## anchor につながっていない部品の名前。
static func floating(root: Node3D, anchor: Node) -> PackedStringArray:
	var boxes := {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var visual := node as MeshInstance3D
		boxes[visual] = (visual.global_transform * visual.get_aabb()).grow(0.02)
	var reached := {anchor: true}
	var queue := [anchor]
	while not queue.is_empty():
		var here: AABB = boxes[queue.pop_back()]
		for other: Node in boxes:
			if not reached.has(other) and here.intersects(boxes[other]):
				reached[other] = true
				queue.append(other)
	var out := PackedStringArray()
	for node: Node in boxes:
		if not reached.has(node):
			out.append(str(root.get_path_to(node)))
	return out
