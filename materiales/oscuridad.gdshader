// Velo de oscuridad en pantalla. Cada fuente de luz abre un círculo con borde suave.
// luces[i] = (x, y, radio, intensidad) en píxeles de la vista.
shader_type canvas_item;

const int MAX_LUCES = 24;
uniform int num_luces = 0;
uniform vec4 luces[24];
uniform vec2 tam_vista = vec2(1280.0, 720.0);
uniform float oscuridad : hint_range(0.0, 1.0) = 0.94;
uniform vec3 color_noche : source_color = vec3(0.0, 0.01, 0.035);

void fragment() {
	vec2 p = SCREEN_UV * tam_vista;
	float luz = 0.0;
	for (int i = 0; i < MAX_LUCES; i++) {
		if (i >= num_luces) {
			break;
		}
		vec4 l = luces[i];
		float d = distance(p, l.xy);
		float f = 1.0 - smoothstep(l.z * 0.45, l.z, d);
		luz = max(luz, f * l.w);
	}
	// Grano muy suave para que el negro no quede plano.
	float grano = fract(sin(dot(p + TIME, vec2(12.9898, 78.233))) * 43758.5453) * 0.02;
	COLOR = vec4(color_noche, clamp(oscuridad * (1.0 - luz) - grano, 0.0, 1.0));
}
