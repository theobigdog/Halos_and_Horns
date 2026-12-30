# The full-set aura of the Sugarwing Seraph (set_auras.gd; Dec 17, Ted: "for her now-eligible particle effect, can she
# have sprinkles that frequently fall off her wings and trail behind her?"). Looks only: no light, no sound, no
# gameplay. Built from her own look (sugarwing_seraph.gd: a pastry-chef angel in a pink chef's jacket, her wings iced
# along the top with pink icing #f7a6c7, drips and rainbow sprinkles on it, WING_SHADER's sprinkles(): little rods in
# six candy colours):
#   - 0 rainbow sprinkles shaken off the icing along the tops of her wings, tumbling end over end as they fall (light
#     things: they flutter down in a bit over a second rather than drop), then lying where they land a moment and
#     fading. Each one stays where it fell off, so when she runs they are left behind her in a sprinkled trail;
#   - 1 a few tiny sugar sparkles drifting down off her wings with them, a slow, shallow twinkle (0.5 Hz).
# Her wings hang from her chest bone just behind her shoulders (characters.gd _mount_wings; season_summer.gd WING_ROOT,
# their kit): the sprinkles start along their iced tops, about 1.25-1.6 m up and 0.2-0.8 m out to each side, behind
# her. Sizes, counts and speeds are first guesses, by eye (the sprinkles are drawn a few times bigger than real ones,
# about 5 cm, or they would vanish at playing distance).
#
# How an aura file works. set_auras.gd builds one shader per aura from its SHADER, with this file's code pasted into
# its LOOK 100 branch (vertex and fragment) and HELPERS before vertex(). One MultiMesh of camera-facing quads per body;
# each quad's part is its place in PARTS (PARTS = how many sprites of each part; Low graphics keeps about 55%).
#   VERTEX: in scope c (INSTANCE_CUSTOM), part (int), s1 its phase 0..1 spread evenly through its part, s2 and s3 its
#     own random numbers, tm (TIME). Set: pc (its middle, rig metres: feet at 0, about 1.84 m tall, facing -z), sz (its
#     size in m), asp (width and height, times sz), age (0..1 through this life), rnd (a random number for this life),
#     ex (anything else, reaches the fragment as md.z), fade (how much shows, 0..1). P, t, cy are declared for the
#     usual life loop: P = seconds a life; t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3).
#   Left behind (Dec 17): a sprite with a life is drawn where the body was when it was born (set_auras.gd header).
#     VERTEX may set ago (seconds since born) or trail = 0.0 (no life of its own, an orbit: standing it stays round the
#     body as built, moving it is shed along the path in lives of `shed` s) or trail = -1.0 (placed by hand: nothing
#     moves it); ground = 1.0 (lies on or comes out of the ground: only where the body stood on the ground then);
#     patch = R (a patch of radius R lying flat on the ground at pc). aura_ground(ago) 1 on the ground then, 0 in the
#     air; aura_speed(ago) and cur_speed are how fast the body went then / goes now (m/s).
#   FRAGMENT: in scope p (-1..1 across the sprite, y up), age, rnd, md (md.z = ex), tm, r2 = dot(p, p). Set a (its
#     coverage), col (its colour, linear; hexes through lin()), glow (the share that adds light, 0..1). The shader
#     fades every sprite to nothing by the square's edge, into what it touches and past ~35 m, and never lets it
#     shrink under ~2 px.
#   Shared helpers: ih, hf(cy, s), h3(vec3), vnoise(vec3), lin(vec3), spectrum(t), prism_ramp, dragon_ramp,
#     magma_ramp, frost_ramp, cells(vec2), tongue(p, rnd, tt, age, fork). Name any function of your own with a
#     prefix of this aura's (no clashes). No sin hash for noise; no flashes (anything that brightens does it over a
#     good part of a second, under 1 Hz).
extends RefCounted

const LABEL := "Sprinkles"
const PARTS := [34, 8]   # sprinkles, sugar sparkles (42)

const HELPERS := """
// her wings' six sprinkle colours, as seen (sugarwing_seraph.gd WING_SHADER sprinkles())
const vec3 SW_SPRINKLE[6] = vec3[6](vec3(0.91, 0.29, 0.36), vec3(0.96, 0.6, 0.24), vec3(0.97, 0.85, 0.29),
		vec3(0.36, 0.77, 0.43), vec3(0.31, 0.56, 0.88), vec3(0.64, 0.42, 0.84));
vec3 sw_sprinkle(float i) { return lin(SW_SPRINKLE[int(mod(floor(i + 0.5), 6.0))]); }
// where a sprinkle or a sparkle leaves her wings: along one wing's iced top edge (u 0 by her shoulder, ~1.5 m up ..
// 1 its top corner, ~0.55 m out and 2.2 m up, as the standing preview shows them), or a little down the drips over
// the feathers below it (h), behind her shoulders (+z her back)
vec3 sw_wing_top(float side, float u, float h) {
	return vec3(side * (0.14 + 0.42 * u + 0.12 * h), 1.48 + 0.72 * u - 0.22 * h, 0.18 + 0.1 * u);
}
"""

const VERTEX := """
		if (part == 0) {
			// a sprinkle shaken off the icing on one of her wings, fluttering down end over end, lying where it lands a
			// moment and fading
			P = mix(2.1, 2.8, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = hf(cy, s3 + 0.1) < 0.5 ? -1.0 : 1.0;
			vec3 at = sw_wing_top(side, hf(cy, s3 + 0.2), hf(cy, s3 + 0.3));
			float tt = age * P;
			float tl = 1.05 + 0.35 * hf(cy, s3 + 0.4);   // how long it falls
			float k = min(tt / tl, 1.0);
			float fall = k * k * (1.6 - 0.6 * k);        // (slow off the icing, then steadily down: light, it drifts)
			float tc = min(tt, tl);
			pc = vec3(at.x + side * 0.12 * k + 0.03 * sin(tc * 5.0 + rnd * 9.0), mix(at.y, 0.02, fall), at.z + 0.1 * k);
			sz = 0.056 + 0.014 * hf(cy, s3 + 0.5);
			// tumbling end over end as it falls: its turn on screen, and how long it looks (foreshortened as it turns
			// toward you); once down it lies still, nearly flat
			float spin = (rnd < 0.5 ? -1.0 : 1.0) * (3.0 + 2.0 * hf(cy, s3 + 0.6));
			float ang = rnd * 6.2832 + tc * spin;
			float lf = 0.4 + 0.6 * abs(cos(rnd * 11.0 + tc * 4.3));
			float down = smoothstep(0.0, 0.12, tt - tl);
			ang = mix(ang, atan(sin(ang) * 0.3, cos(ang)), down);
			lf = mix(lf, max(lf, 0.75), down);
			float ci = floor(hf(cy, s3 + 0.9) * 5.999);
			// (packed: its colour * 64 + its length in 64ths, and its turn in the fraction, kept off the whole numbers)
			ex = ci * 64.0 + floor(lf * 63.0 + 0.5) + 0.05 + 0.9 * fract(ang / 6.2832);
			fade = smoothstep(0.0, 0.08, tt) * (1.0 - smoothstep(tl + 0.4, P - 0.05, tt));
			fade *= mix(1.0 - smoothstep(tl - 0.35, tl, tt), 1.0, aura_ground(tt));   // (shaken off in the air: gone before it would lie on nothing)
		} else {
			// a tiny sugar sparkle drifting down off her wings, twinkling slowly
			P = mix(2.8, 3.8, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = hf(cy, s3 + 0.1) < 0.5 ? -1.0 : 1.0;
			vec3 at = sw_wing_top(side, hf(cy, s3 + 0.2), hf(cy, s3 + 0.3));
			pc = vec3(at.x + side * 0.15 * age + 0.04 * sin(age * 6.0 + rnd * 9.0), at.y - age * 1.0, at.z + 0.12 * age);
			sz = 0.04 + 0.015 * hf(cy, s3 + 0.5);
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.75 + 0.25 * sin(tm * 3.1 + rnd * 30.0));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a sprinkle: a little rounded rod of candy, a glossy streak along it
			float pk = floor(md.z);
			float ci = floor(pk / 64.0 + 0.001);
			float lf = (pk - ci * 64.0) / 63.0;
			float an = (fract(md.z) - 0.05) / 0.9 * 6.2832;
			vec2 q = vec2(p.x * cos(an) + p.y * sin(an), -p.x * sin(an) + p.y * cos(an));
			float d = length(vec2(max(abs(q.x) - 0.6 * lf, 0.0), q.y)) - 0.26;
			a = 1.0 - smoothstep(-0.07, 0.07, d);
			float sh = exp(-pow(abs((q.y - 0.09) / 0.07), 2.0)) * (1.0 - smoothstep(0.45 * lf, 0.6 * lf + 0.1, abs(q.x)));
			col = sw_sprinkle(ci) * (0.95 - 0.3 * smoothstep(0.0, 0.26, -q.y)) + vec3(0.6) * sh;
			glow = 0.2;
		} else {
			// a sugar sparkle: a soft white point, four short rays, the faintest pink
			a = exp(-r2 * 9.0) * 0.25 + exp(-r2 * 45.0) + (exp(-abs(p.x) * 18.0 - abs(p.y) * 3.0) + exp(-abs(p.y) * 18.0 - abs(p.x) * 3.0)) * 0.5;
			a = min(a, 1.0);
			col = mix(lin(vec3(0.99, 0.89, 0.93)) * 1.4, vec3(2.0), exp(-r2 * 30.0));
			glow = 0.85;
		}
"""
