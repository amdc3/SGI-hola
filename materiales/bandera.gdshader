// Tela de la bandera: ondea con el viento. El desplazamiento crece desde el mástil (UV.x = 0)
// hasta la punta. Si hay textura de la bandera de la UA (assets/modelos/bandera_ua.png) se usa;
// si no, se muestra la tela lisa del color indicado.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform bool usar_textura = false;
uniform vec4 color_tela : source_color = vec4(0.92, 0.92, 0.95, 1.0);
uniform float amplitud = 0.025;
uniform float velocidad = 4.0;
uniform float longitud_onda = 7.0;
uniform float intensidad_viento = 1.0;

void vertex() {
	float x = UV.x;
	float onda = sin(TIME * velocidad - x * longitud_onda) + 0.4 * sin(TIME * velocidad * 1.7 - x * longitud_onda * 1.9);
	VERTEX.z += onda * amplitud * x * intensidad_viento;
	VERTEX.y += cos(TIME * velocidad * 0.8 - x * longitud_onda) * amplitud * 0.3 * x * intensidad_viento;
	// Normal aproximada para que la luz marque los pliegues.
	float d = cos(TIME * velocidad - x * longitud_onda) * (-longitud_onda) * amplitud * x * intensidad_viento;
	NORMAL = normalize(NORMAL + vec3(-d * 8.0, 0.0, 0.0));
}

void fragment() {
	vec3 c = usar_textura ? texture(textura, UV).rgb : color_tela.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
