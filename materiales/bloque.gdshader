// Material de los bloques del nivel: proyecta la textura según la posición en el mundo
// (los bloques del MultiMesh quedan continuos) y oscurece los bordes de cada casilla de 1x1.
shader_type spatial;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tinte : source_color = vec4(1.0);
uniform float escala_textura = 0.5;
uniform float anchura_borde = 0.07;
uniform float oscuridad_borde = 0.45;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(normal_mundo);
	vec2 uv = n.x > 0.5 ? pos_mundo.zy : (n.y > 0.5 ? pos_mundo.xz : pos_mundo.xy);
	vec3 color = texture(textura, uv * escala_textura).rgb * tinte.rgb;
	vec2 f = fract(uv);
	float d = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float borde = smoothstep(0.0, anchura_borde, d);
	ALBEDO = color * mix(1.0 - oscuridad_borde, 1.0, borde);
	ROUGHNESS = 0.9;
}
