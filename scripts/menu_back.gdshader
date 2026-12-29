// The picture behind a menu page (menu_frame.gd): what is drawn so far, moved, nearer, blurred, darker, with heaven's blue on the left and
// hell's red on the right.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 look = vec3(0.0, 0.0, 1.0);   // moved by (shares of the screen), how near
uniform float blur = 0.0;                  // its radius, in screen heights
uniform float light = 1.0;
uniform vec3 shade = vec3(0.0);            // main, doors, page: how much of each

vec3 over(vec3 c, vec3 with, float a) {
	return mix(c, with, clamp(a, 0.0, 1.0));
}

void fragment() {
	vec2 at = (SCREEN_UV - 0.5 - look.xy) / look.z + 0.5;
	vec3 c;
	if (blur < 0.0005) {
		c = textureLod(screen, clamp(at, 0.0, 1.0), 0.0).rgb;
	} else {
		vec2 px = SCREEN_PIXEL_SIZE;
		float r = blur / px.y / look.z;                // (in pixels of what is looked at)
		float lod = max(log2(r * 0.42), 0.0);
		c = vec3(0.0);
		float sum = 0.0;
		for (int i = 0; i < 20; i++) {
			float k = sqrt((float(i) + 0.5) / 20.0);
			float a = float(i) * 2.399963;
			float w = 1.0 - 0.6 * k * k;
			c += textureLod(screen, clamp(at + vec2(cos(a), sin(a)) * k * r * 1.6 * px, 0.001, 0.999), lod).rgb * w;
			sum += w;
		}
		c /= sum;
	}
	c *= light;
	float bright = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 side = mix(vec3(0.42, 0.5, 1.25), vec3(1.3, 0.4, 0.34), smoothstep(0.2, 0.8, SCREEN_UV.x));
	float deep = 1.2 * mix(1.0, bright * 1.6, 0.7 * smoothstep(0.0, 0.4, bright));   // (bright things apart from less bright ones, or a chapel before the evening sky is gone)
	c = mix(c, mix(vec3(bright), c, 0.25) * side * deep * 0.6 / (0.55 + bright), shade.z);   // (a page: what is behind it, a map in bright daylight or a cellar, only faintly there)
	float x = SCREEN_UV.x;
	float y = SCREEN_UV.y;
	vec3 night = vec3(0.039, 0.024, 0.063);
	c = over(c, night, shade.x * 0.72 * smoothstep(0.58, 1.0, y));
	c = over(c, night, shade.y * 0.6 * (1.0 - smoothstep(0.0, 0.26, y)));
	c = over(c, night, shade.y * 0.78 * smoothstep(0.55, 1.0, y));
	vec3 wash = x < 0.5 ? mix(vec3(0.063, 0.078, 0.22), vec3(0.047, 0.031, 0.078), min(x / 0.45, 1.0)) : mix(vec3(0.047, 0.031, 0.078), vec3(0.235, 0.055, 0.039), max((x - 0.55) / 0.45, 0.0));
	c = over(c, wash, shade.z * 1.2 * (x < 0.5 ? mix(0.42, 0.6, min(x / 0.45, 1.0)) : mix(0.6, 0.4, max((x - 0.55) / 0.45, 0.0))));
	COLOR = vec4(c, 1.0);
}
