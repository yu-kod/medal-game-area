class_name LightPalette
extends RefCounted

## 光る樹脂と、角度で色の変わる箔。どちらも SurfacePalette の素材では出せない見え方。
##
## 実機のプッシャーは、電球の粒ではなく、砕いた氷のような樹脂の筒や板が
## 内側から光っている。印刷パネルは虹色の箔の上に刷ってあり、見る角度で色が変わる。

static var _cache := {}

const CELLS := """
vec2 cell_random(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}
// 一番近い粒の乱数(xy)と、粒の境目までの近さ(z)。
vec3 crushed(vec2 at) {
	vec2 home = floor(at);
	vec2 inside = fract(at);
	float first = 8.0;
	float second = 8.0;
	vec2 nearest = home;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_to = vec2(float(x), float(y));
			float far = length(step_to + cell_random(home + step_to) - inside);
			if (far < first) {
				second = first;
				first = far;
				nearest = home + step_to;
			} else if (far < second) {
				second = far;
			}
		}
	}
	return vec3(cell_random(nearest + 17.0), second - first);
}
vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
"""

const ICE_CODE := """
shader_type spatial;
render_mode shadows_disabled;
uniform vec3 near_color;
uniform vec3 far_color;
uniform float energy;
uniform vec2 grain;
uniform float span;
%s
void fragment() {
	vec3 ice = crushed(UV * grain);
	vec3 tint = mix(near_color, far_color, clamp(UV.y / span, 0.0, 1.0));
	// 粒ごとに向きが違うので、明るさもばらつく。ごく一部だけが白く光る。
	float glint = 0.30 + 0.55 * ice.x + 2.2 * pow(ice.y, 9.0);
	// 奥にある灯りの芯。樹脂の中ほどが明るく、縁へ向かって落ちる。
	glint *= 0.45 + 0.9 * sin(3.14159 * UV.x);
	float breath = 0.88 + 0.12 * sin(TIME * 2.2 - UV.y / span * 6.0);
	ALBEDO = tint * 0.2;
	ROUGHNESS = 0.15;
	EMISSION = mix(tint, vec3(1.0), 0.25 * pow(ice.y, 6.0)) * glint * breath * energy;
}
"""

const FOIL_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform float glow;
uniform float grain;
%s
void fragment() {
	vec4 ink = texture(art, UV);
	vec3 flake = crushed(UV * grain);
	// 箔の粒は 1 つずつ傾きが違い、見る向きが変わると別の色を返す。
	float turn = dot(VIEW, normalize(vec3(flake.xy - 0.5, 0.35)));
	vec3 rainbow = hue(turn * 2.4 + flake.x);
	float flash = pow(fract(turn * 5.0 + flake.y), 5.0);
	ALBEDO = ink.rgb;
	METALLIC = 0.55;
	ROUGHNESS = mix(0.24, 0.42, ink.a);
	EMISSION = ink.rgb * glow + rainbow * flash * ink.a * ink.a * 0.16;
}
"""


## 内側から光る、砕いた氷のような樹脂。grain は UV 1 あたりの粒の数、
## span は色が near から far へ移りきる UV の長さ。
static func ice(near: Color, far: Color, energy: float, grain: Vector2, span: float) -> Material:
	var key := "ice%s%s%s%s%s" % [near, far, energy, grain, span]
	if not _cache.has(key):
		_cache[key] = _shader(
			ICE_CODE,
			{
				"near_color": Vector3(near.r, near.g, near.b),
				"far_color": Vector3(far.r, far.g, far.b),
				"energy": energy,
				"grain": grain,
				"span": span,
			}
		)
	return _cache[key]


## 箔の印刷パネル。絵のアルファが箔の強さ(0 は普通の印刷)。
static func foil(path: String, glow: float, grain := 70.0) -> Material:
	var key := "foil%s%s%s" % [path, glow, grain]
	if not _cache.has(key):
		_cache[key] = _shader(FOIL_CODE, {"art": load(path), "glow": glow, "grain": grain})
	return _cache[key]


static func _shader(code: String, values: Dictionary) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code % CELLS
	var material := ShaderMaterial.new()
	material.shader = shader
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material
