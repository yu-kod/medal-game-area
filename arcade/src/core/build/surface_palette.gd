class_name SurfacePalette
extends RefCounted

## 筐体に使う素材の一覧。
##
## 設計書 11 章の「リアルさの 9 割は音と光」に対応する側。
## 暗い店内に自発光の面がいくつも浮かぶ、という絵を作るための色を集めてある。
## 個々のビルダーが好き勝手に Color を書くと画面全体の統一が崩れるので、必ずここを通す。

## 生成のたびに新しい Material を作るとドローコールが分かれる。名前で使い回す。
static var _cache := {}

const LED_CHASE_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying flat float phase;
void vertex() {
	phase = float(INSTANCE_ID) * 0.45;
}
void fragment() {
	float wave = pow(0.5 + 0.5 * sin(phase - TIME * 5.0), 3.0);
	vec3 rest = vec3(1.0, 0.55, 0.16) * 1.1;
	vec3 peak = vec3(1.0, 0.93, 0.78) * 3.6;
	ALBEDO = mix(rest, peak, wave);
}
"""


## 筐体の外装。艶のある濃紺の樹脂。
static func cabinet_body() -> StandardMaterial3D:
	return _opaque(&"cabinet_body", Color(0.07, 0.08, 0.12), 0.38, 0.0)


## 筐体の外装。艶のある白い樹脂。実機の新しい台は白と金が多く、暗い店内でも形が読める。
static func pearl() -> StandardMaterial3D:
	var material := _opaque(&"pearl", Color(0.80, 0.78, 0.76), 0.28, 0.0)
	material.clearcoat_enabled = true
	material.clearcoat = 0.8
	material.clearcoat_roughness = 0.08
	return material


## 金の縁取り。めっきした樹脂。
static func gold() -> StandardMaterial3D:
	return _opaque(&"gold", Color(1.0, 0.70, 0.27), 0.24, 1.0)


## 投入口や蹴込みの金物。
static func chrome() -> StandardMaterial3D:
	return _opaque(&"chrome", Color(0.86, 0.88, 0.92), 0.14, 1.0)


## 画面のまわりの地。印刷パネルの紫の濃いところと揃える。
static func backdrop() -> StandardMaterial3D:
	return _opaque(&"backdrop", Color(0.13, 0.03, 0.22), 0.30, 0.2)


## 台内の天井の内照パネル。鏡面の内壁とメダルに映り込む白い面で、これが無いと金物が黒く沈む。
static func ceiling_panel() -> StandardMaterial3D:
	return _emissive(&"ceiling_panel", Color(1.0, 0.95, 0.86), 2.4)


## 操作台の丸いボタン。内側から光る。
static func button_lens() -> StandardMaterial3D:
	return _emissive(&"button_lens", Color(1.0, 0.16, 0.10), 1.3)


## 印刷パネル。glow は内照の強さで、0 なら光を受けるだけの印刷。
static func art(path: String, glow: float) -> StandardMaterial3D:
	var key := StringName("%s@%s" % [path, glow])
	if _cache.has(key):
		return _cache[key]
	var texture := load(path) as Texture2D
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.roughness = 0.25
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_texture = texture
		material.emission_energy_multiplier = glow
	_cache[key] = material
	return material


## 流れる LED。粒の番号ごとに位相をずらし、光の山が列を走る。
static func led_chase() -> ShaderMaterial:
	var key := &"led_chase"
	if _cache.has(key):
		return _cache[key]
	var shader := Shader.new()
	shader.code = LED_CHASE_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	_cache[key] = material
	return material


## 筐体の縁・フレーム。梨地のガンメタ。
static func cabinet_frame() -> StandardMaterial3D:
	return _opaque(&"cabinet_frame", Color(0.14, 0.14, 0.16), 0.55, 0.7)


## フィールドの床。メダルが金色に見えるよう、明るく彩度の低い面にする。
## ここを暗くするとメダルとの明度差が消えて山の形が読めなくなる。
static func playfield() -> StandardMaterial3D:
	return _opaque(&"playfield", Color(0.50, 0.51, 0.55), 0.62, 0.0)


## プッシャー盤の上面。フィールドよりわずかに暗くして境目を見せる。
static func pusher_plate() -> StandardMaterial3D:
	return _opaque(&"pusher_plate", Color(0.46, 0.47, 0.51), 0.55, 0.1)


## 側壁・後壁。実機の台の中と同じ、磨いたステンレス。
## 粗さを 0 近くまで下げると映り込む物が無い暗い店内では黒く沈むので、少し曇らせる。
static func inner_wall() -> StandardMaterial3D:
	return _opaque(&"inner_wall", Color(0.72, 0.74, 0.78), 0.22, 0.9)


## 払い出しシュートと受け皿。使い込まれたステンレス。
## 鏡面にすると台内の照明を拾って白い塊になる。実機のシュートも
## メダルに擦られて曇っているので、粗さを上げるほうが正しい。
static func steel() -> StandardMaterial3D:
	return _opaque(&"steel", Color(0.44, 0.46, 0.50), 0.70, 0.45)


## 前面ガラス。映り込みのために少しだけ着色する。
static func glass() -> StandardMaterial3D:
	var key := &"glass"
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.72, 0.78, 0.82, 0.05)
	material.roughness = 0.05
	material.metallic = 0.0
	material.metallic_specular = 0.9
	# 裏面も描かないとガラスの厚みが消えて板に見える。
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# 半透明面が山の手前に来ると並び替えが暴れるので、深度書き込みは切る。
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_cache[key] = material
	return material


## マーキーの発光面。店内で最初に目に入る色。
static func marquee_glow() -> StandardMaterial3D:
	return _emissive(&"marquee_glow", Color(0.95, 0.36, 0.18), 2.6)


## 台の縁を走るラインライト。
static func accent_glow() -> StandardMaterial3D:
	return _emissive(&"accent_glow", Color(0.28, 0.72, 1.00), 2.2)


## モニターの額縁。艶のある黒樹脂。
## 画面より暗くないと枠が勝って、画面が窪んで見えない。
static func screen_bezel() -> StandardMaterial3D:
	return _opaque(&"screen_bezel", Color(0.030, 0.032, 0.038), 0.30, 0.0)


## 7 セグ表示の消灯セグメント。点灯していない桁も薄く見えるのが実機。
static func segment_off() -> StandardMaterial3D:
	return _emissive(&"segment_off", Color(0.35, 0.05, 0.03), 0.12)


## 7 セグ表示の点灯セグメント。赤 LED。
static func segment_on() -> StandardMaterial3D:
	return _emissive(&"segment_on", Color(1.00, 0.16, 0.08), 5.0)


static func _opaque(
	key: StringName, albedo: Color, roughness: float, metallic: float
) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.roughness = roughness
	material.metallic = metallic
	_cache[key] = material
	return material


static func _emissive(key: StringName, color: Color, energy: float) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color * 0.4
	material.roughness = 0.4
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_cache[key] = material
	return material
