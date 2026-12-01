// Fuego de la hoguera: sustituye al material "fire" del .glb (albedo negro + emisión blanca,
// que se veía como un óvalo blanco). Degradado de rojo a amarillo según la altura, llamas que
// se mueven con el tiempo y brillo aditivo.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color_base : source_color = vec4(1.0, 0.25, 0.03, 1.0);
uniform vec4 color_punta : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float intensidad = 1.4;
uniform float y_min = -1.2;
uniform float y_max = 3.3;

varying float altura;

void vertex() {
	altura = clamp((VERTEX.y - y_min) / (y_max - y_min), 0.0, 1.0);
	float ondas = sin(TIME * 9.0 + VERTEX.y * 3.0) * 0.08 + sin(TIME * 14.0 + VERTEX.x * 4.0) * 0.05;
	VERTEX.xz *= 1.0 + ondas * altura;
	VERTEX.x += sin(TIME * 6.0 + VERTEX.y * 2.0) * 0.15 * altura * altura;
}

void fragment() {
	vec3 c = mix(color_base.rgb, color_punta.rgb, pow(1.0 - altura, 1.5));
	float parpadeo = 0.8 + 0.2 * sin(TIME * 17.0 + altura * 8.0);
	float borde = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.8);
	ALBEDO = c * intensidad * parpadeo * mix(0.35, 1.0, borde) * (1.0 - altura * 0.6);
}
