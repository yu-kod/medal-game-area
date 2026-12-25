class_name SurfacePalette
extends RefCounted

## 筐体に使う素材の一覧。
##
## 設計書 11 章の「リアルさの 9 割は音と光」に対応する側。
## 暗い店内に自発光の面がいくつも浮かぶ、という絵を作るための色を集めてある。
## 個々のビルダーが好き勝手に Color を書くと画面全体の統一が崩れるので、必ずここを通す。

## 生成のたびに新しい Material を作るとドローコールが分かれる。名前で使い回す。
static var _cache := {}

const METAL := "res://assets/textures/metal/"

const LED_CHASE_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying flat float phase;
void vertex() {
	phase = float(INSTANCE_ID) * 0.45;
}
void fragment() {
	float wave = pow(0.5 + 0.5 * sin(phase - TIME * 5.0), 3.0);
	vec3 rest = vec3(0.30, 0.42, 1.0) * 1.2;
	vec3 peak = vec3(0.86, 0.93, 1.0) * 3.4;
	ALBEDO = mix(rest, peak, wave);
}
"""


## 金の縁取り。めっきした樹脂。
static func gold() -> StandardMaterial3D:
	var material := _opaque(&"gold", Color(1.0, 0.70, 0.27), 0.26, 0.85)
	# 暗い店内では、映る物の無い向きの金が真っ黒に落ちる。わずかに自発光させて地の色を残す。
	material.emission_enabled = true
	material.emission = Color(1.0, 0.52, 0.12)
	material.emission_energy_multiplier = 0.05
	return material


## 無塗装のステンレス、ヘアライン仕上げ。操作台や柱など、手の触れる板金はこれ。
static func chrome() -> StandardMaterial3D:
	return _metal(&"chrome", Color(0.74, 0.73, 0.71), "hairline", 1.0)


## 画面のまわりと機械室の地。光る部品を浮かせるための、ほぼ黒。
static func backdrop() -> StandardMaterial3D:
	return _opaque(&"backdrop", Color(0.022, 0.018, 0.034), 0.35, 0.2)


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


## 裏から照らした透明板の印刷。外の灯りの影響を受けない。
static func backlit(path: String) -> StandardMaterial3D:
	var key := StringName("lit:%s" % path)
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(path)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_cache[key] = material
	return _cache[key]


## 抜き型の印刷(PNG の透明な所は抜ける)。flip で左右を返す。
static func cutout(path: String, glow: float, flip := false) -> StandardMaterial3D:
	var key := StringName("cut:%s%s" % [path, flip])
	if not _cache.has(key):
		var material := art(path, glow).duplicate() as StandardMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.4
		if flip:
			material.uv1_scale.x = -1.0
		material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = material
	return _cache[key]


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


## フィールドの床。メダルに擦られて曇ったステンレス。
static func playfield() -> StandardMaterial3D:
	return _metal(&"playfield", Color(0.36, 0.355, 0.35), "hairline", 1.0)


## プッシャー盤。無塗装のステンレスで、フィールドより明るい。
static func pusher_plate() -> StandardMaterial3D:
	return _metal(&"pusher_plate", Color(0.66, 0.65, 0.63), "hairline", 0.9)


## 側壁・後壁。鏡面に磨いたステンレス。メダルが映り込む。擦り傷は粗さの絵が持つ。
static func inner_wall() -> StandardMaterial3D:
	return _metal(&"inner_wall", Color(0.76, 0.75, 0.73), "mirror", 1.0)


## 払い出しシュートと受け皿。使い込まれたステンレス。
## 鏡面にすると台内の照明を拾って白い塊になる。実機のシュートも
## メダルに擦られて曇っているので、粗さを上げるほうが正しい。
static func steel() -> StandardMaterial3D:
	return _metal(&"steel", Color(0.52, 0.51, 0.49), "hairline", 1.15)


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


## 無塗装の金属。模様は 3 方向から貼るので、箱にも曲げ板にも UV なしで載る。1 枚が 100mm 四方。
static func _metal(
	key: StringName, albedo: Color, finish: String, roughness: float
) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var material := _opaque(key, albedo, roughness, 0.82)
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 8.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness_texture = load(METAL + finish + "_rough.jpg")
	if finish == "hairline":
		material.normal_enabled = true
		material.normal_texture = load(METAL + "hairline_normal.png")
		material.normal_scale = 0.6
	return material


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
