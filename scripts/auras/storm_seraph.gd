# The full-set aura of the Storm Seraph (set_auras.gd; Ted, Dec 16: every complete set gets one). Looks only: no light,
# no sound, no gameplay. Built from her own look (storm_seraph.gd: a gown of storm cloud from silver-white to slate,
# lightning veins in it, electric-blue glow #56b9ff with white-hot #e4f6ff; her halo a ring of lightning; her blessing
# storm_bolt, a crackling ball spitting blue-white sparks):
#   - 0 storm-cloud wisps rolling slowly round her hem, silver crowns and slate undersides; now and then one lights up
#     from inside, a soft blue glow swelling and fading over about a second (never a flash);
#   - 1 slow, soft arcs of lightning leaping between the wisps: each fades in over about a second, its kinks drifting
#     slowly (no flicker, no strobe), and fades away;
#   - 2 drizzle: little blue-white rain streaks drifting down round her from hand height;
#   - 3 static: a few tiny blue sparks wandering up off the cloud, a slow shallow twinkle (0.6 Hz);
#   - 4 (Ted, Dec 17: "keep all effects with clouds and occasional lightning between lingering clouds as she runs")
#     every part above has a life, so as she runs it is left behind where it was born (set_auras.gd): her clouds linger
#     in a trail behind her and thin away there (a cloud born while she runs shows at once, as her hem shed behind
#     her, rather than gathering over two seconds as it does round her standing; the little arcs of part 1 born while
#     she runs are dimmed to 40%, so the lightning in her trail is mostly the long arcs between clouds). Now and then a long, soft arc of lightning jumps between two clouds of
#     that trail that lie near each other: it fades in over about half a second, its kinks drifting slowly,
#     a soft blue glow in each cloud it touches, and fades away over most of a second. Only between clouds left behind
#     while she ran (aura_speed at each cloud's birth), so standing still nothing changes.
#     (To find the clouds, each cloud's life and place come from its slot, INSTANCE_ID: part 0 is the first part in
#     the MultiMesh, so cloud j is instance j. The arcs work out where clouds j are now the same way the clouds do.)
# Sizes, counts and speeds are first guesses, by eye.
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

const LABEL := "Gathering storm"
# cloud wisps, arcs, drizzle, static, arcs between the clouds left behind as she runs (50)
# (the trail arcs count on 18 clouds and on 46 sprites before them: 10 and 25 on Low graphics; see ss_count)
const PARTS := [18, 6, 15, 7, 4]

const HELPERS := """
// a soft arc of lightning across a sprite (q -1..1, y up), bowed up in the middle, six kinked strokes whose corners
// drift slowly with tt (never jumping): how far q is from its line
float ss_arc(vec2 q, float rnd, float tt) {
	float xx = clamp(q.x, -0.85, 0.85);
	float u = (xx + 0.85) / 1.7 * 6.0;
	float i = min(floor(u), 5.0);
	float f = u - i;
	float n0 = (vnoise(vec3(i * 1.37, rnd * 41.0, tt)) - 0.5) * (i < 0.5 ? 0.0 : 0.85);
	float n1 = (vnoise(vec3((i + 1.0) * 1.37, rnd * 41.0, tt)) - 0.5) * (i > 4.5 ? 0.0 : 0.85);
	float bow = 0.55 * (1.0 - (xx / 0.85) * (xx / 0.85)) - 0.25;
	float sl = (n1 - n0) * 6.0 / 1.7 - 1.1 * xx / (0.85 * 0.85);
	float d = abs(q.y - (mix(n0, n1, f) + bow)) / sqrt(1.0 + sl * sl);
	return d + max(abs(q.x) - 0.85, 0.0);
}
// the long arc between two clouds (part 4), q -1..1 across its sprite: six kinked strokes as in ss_arc, its ends at
// (+-0.6, 0) (room round them for their glow), a lower bow, and the true distance to each stroke (ss_arc's quick sum
// would light a box round a long arc)
float ss_arc_long(vec2 q, float sd, float tt) {
	float best = 9.0;
	vec2 a0 = vec2(-0.6, 0.0);
	for (int i = 1; i <= 6; i++) {
		float x = -0.6 + float(i) * 0.2;
		float n = i < 6 ? (vnoise(vec3(float(i) * 1.37, sd * 41.0, tt)) - 0.5) * 0.6 : 0.0;
		vec2 a1 = vec2(x, 0.5 * (n + 0.4 * (1.0 - (x / 0.6) * (x / 0.6))));
		vec2 ab = a1 - a0;
		float h = clamp(dot(q - a0, ab) / dot(ab, ab), 0.0, 1.0);
		best = min(best, length(q - a0 - ab * h));
		a0 = a1;
	}
	return best;
}
// cloud j's life at TIME tm (x its age 0..1, y which life, z seconds a life). Its phase and length come from its slot
// alone (golden-ratio spread, so 10 clouds on Low graphics are as evenly spread as 18), so the trail arcs can find it.
vec3 ss_life(float j, float tm) {
	float P = mix(5.5, 7.5, hf(j, 0.371));
	float t = tm / P + fract(j * 0.618034 + 0.11);
	return vec3(fract(t), floor(t), P);
}
// where cloud j is in life cy at age `age` (rig metres, about the place where it was born)
vec3 ss_cloud(float j, float cy, float age, float tm) {
	float sd = fract(j * 0.381966 + 0.137);
	float rnd = hf(cy, sd);
	float an = fract(j * 0.618034 + 0.11) * 6.2832 + tm * 0.1 + rnd * 0.8 + age * 0.55;
	float r = 0.66 + 0.18 * hf(cy, sd + 0.3) + 0.08 * age;
	return vec3(cos(an) * r, 0.1 + 0.12 * hf(cy, sd + 0.5) + 0.06 * age, sin(an) * r);
}
// how much of a cloud shows at age x (gone once its life is over, x >= 1); run 1 for one born while she ran: it
// shows at once (it is her own hem left behind), not over two seconds as it does round her standing
float ss_cfade(float x, float run) {
	return smoothstep(0.0, mix(0.3, 0.06, run), x) * (1.0 - smoothstep(0.62, 1.0, x));
}
// a point the body left behind (pc in rig metres about where the body was `ago` seconds back, turned as it was then)
// in view space now: the same sums set_auras.gd's shader does for every sprite with a life
vec3 ss_view(vec3 pc, float ago, mat4 mv, mat4 vw) {
	vec4 was = aura_was(ago);
	float dy = was.w - hist[0].w;
	float cd = cos(dy);
	float sn = sin(dy);
	vec3 q = vec3(pc.x * cd + pc.z * sn, pc.y, -pc.x * sn + pc.z * cd);
	return (mv * vec4(q, 1.0)).xyz + (vw * vec4(was.xyz - hist[0].xyz, 0.0)).xyz;
}
"""

const VERTEX := """
		if (part == 0) {
			// storm-cloud wisps rolling slowly round her hem, swelling as they go and thinning away (cloud j is instance
			// j: everything about it comes from that, so the trail arcs, part 4, can find it)
			float j = float(INSTANCE_ID);
			vec3 lf = ss_life(j, tm);
			age = lf.x; cy = lf.y; P = lf.z;
			float sd = fract(j * 0.381966 + 0.137);
			rnd = hf(cy, sd);
			pc = ss_cloud(j, cy, age, tm);
			sz = 0.48 + 0.14 * hf(cy, sd + 0.7) + 0.1 * age;
			asp = vec2(1.0, 0.6);
			ex = hf(cy, sd + 0.9);   // (above 0.5: it lights up inside once this life, at a time set by it)
			fade = ss_cfade(age, smoothstep(1.5, 3.0, aura_speed(age * P)));
		} else if (part == 1) {
			// slow, soft arcs of lightning leaping between the wisps round her hem
			P = mix(3.4, 4.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd * 1.2 + tm * 0.1;
			float r = 0.68 + 0.1 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.24 + 0.22 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.36 + 0.12 * hf(cy, s3 + 0.7);
			asp = vec2(1.0, 0.75);
			ex = (hf(cy, s3 + 0.9) - 0.5) * 1.3;   // its tilt
			fade = smoothstep(0.05, 0.35, age) * (1.0 - smoothstep(0.55, 0.92, age));
			fade *= 1.0 - 0.6 * smoothstep(1.5, 3.0, aura_speed(age * P));   // (dimmer when left behind running)
		} else if (part == 2) {
			// drizzle drifting down round her from hand height, a little wind in it
			P = mix(1.7, 2.3, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.5;
			float r = 0.6 + 0.3 * hf(cy, s3 + 0.3);
			float y0 = 1.0 + 0.35 * hf(cy, s3 + 0.5);
			pc = vec3(cos(an) * r + 0.08 * age, y0 - age * (y0 - 0.05), sin(an) * r);
			sz = 0.07 + 0.02 * hf(cy, s3 + 0.7);
			asp = vec2(0.24, 1.0);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.82, 1.0, age)) * 0.85;
		} else if (part == 3) {
			// static: tiny blue sparks wandering up off the cloud
			P = mix(2.6, 3.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 3.0 + age * 0.8;
			float r = 0.62 + 0.18 * hf(cy, s3 + 0.4);
			pc = vec3(cos(an) * r + sin(age * 4.0 + rnd * 9.0) * 0.05, 0.4 + age * 0.75 + 0.12 * hf(cy, s3 + 0.6), sin(an) * r);
			sz = 0.05 + 0.02 * hf(cy, s3 + 0.8);
			ex = rnd * 6.2832;
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.8 + 0.2 * sin(tm * 3.8 + rnd * 30.0));
		} else {
			// now and then a soft arc of lightning jumping between two clouds she left behind as she ran: at the start
			// of each life it picks a cloud born some 0.4-1.6 s before (a few metres back along her trail) and, of the
			// clouds born up to 1.2 s before that one, the nearest to it (as they lay then, so the pick never jumps),
			// and spans them as long as both last; it fades in over about half a second and out over most of a second
			// (no flash). Placed by hand in view space, so trail = -1.
			P = mix(2.4, 3.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			trail = -1.0;
			float tb = (cy - s1) * P;                       // (when this life began: the pair is picked as it was then)
			// how many clouds this body has: 18, or 10 on Low graphics, where this part starts at instance 25, not 46
			int ss_count = INSTANCE_ID >= 40 ? 18 : 10;
			float want = 0.4 + 1.2 * hf(cy, s3 + 0.2);
			float ja = 0.0;
			float best = 99.0;
			for (int i = 0; i < 18; i++) {
				if (i >= ss_count) {
					break;
				}
				vec3 lf = ss_life(float(i), tb);
				float dd = abs(lf.x * lf.z - want);
				if (dd < best) {
					best = dd;
					ja = float(i);
				}
			}
			vec3 la = ss_life(ja, tb);
			float dt = tm - tb;
			// (where a cloud lay at tb, in today's view: its age then, its birthplace `its age then + dt` seconds back)
			vec3 pa0 = ss_view(ss_cloud(ja, la.y, la.x, tb), la.x * la.z + dt, MODELVIEW_MATRIX, VIEW_MATRIX);
			float jb = -1.0;
			float bd = 99.0;
			for (int i = 0; i < 18; i++) {
				if (i >= ss_count) {
					break;
				}
				vec3 lf = ss_life(float(i), tb);
				float g = lf.x * lf.z - la.x * la.z;
				if (float(i) != ja && g > 0.08 && g < 1.2) {
					float dd = length(ss_view(ss_cloud(float(i), lf.y, lf.x, tb), lf.x * lf.z + dt, MODELVIEW_MATRIX, VIEW_MATRIX) - pa0);
					if (dd > 0.6 && dd < bd) {
						bd = dd;
						jb = float(i);
					}
				}
			}
			vec3 lb = ss_life(max(jb, 0.0), tb);
			float aa = la.x + dt / la.z;                    // (each cloud's age now, in the life it had then)
			float ab = lb.x + dt / lb.z;
			// (a little above each cloud's middle, in its upper billows)
			vec3 va = ss_view(ss_cloud(ja, la.y, aa, tm) + vec3(0.0, 0.1, 0.0), aa * la.z, MODELVIEW_MATRIX, VIEW_MATRIX);
			vec3 vb = ss_view(ss_cloud(jb, lb.y, ab, tm) + vec3(0.0, 0.1, 0.0), ab * lb.z, MODELVIEW_MATRIX, VIEW_MATRIX);
			// the sprite: a square over the two ends as seen, the arc along its x (ends at x = +-0.6), turned to match
			vec3 ss_upv = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
			vec2 ss_u = length(ss_upv.xy) > 1e-4 ? normalize(ss_upv.xy) : vec2(0.0, 1.0);
			vec2 ss_r = vec2(ss_u.y, -ss_u.x);
			float D = max(0.5 * (-va.z - vb.z), 0.1);
			vec2 na = va.xy / max(-va.z, 0.05) * D;
			vec2 nb = vb.xy / max(-vb.z, 0.05) * D;
			vec2 dv = nb - na;
			if (dot(dv, ss_r) < 0.0) {
				dv = -dv;                                   // (so it always bows upward)
			}
			float L = length(dv);
			float W = L / 0.6 + 0.1;
			pc = (inverse(MODELVIEW_MATRIX) * vec4((na + nb) * 0.5, -D, 1.0)).xyz;
			sz = W / max(length(MODEL_MATRIX[1].xyz), 1e-4);
			asp = vec2(1.0);
			ex = atan(dot(dv, ss_u), dot(dv, ss_r));          // its turn
			rnd = W;                                        // (its width, metres: the fragment keeps the line as thick however long)
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.3, 0.55, age));
			float runa = smoothstep(1.5, 3.0, aura_speed(aa * la.z));   // (born running)
			float runb = smoothstep(1.5, 3.0, aura_speed(ab * lb.z));
			fade *= min(ss_cfade(aa, runa), ss_cfade(ab, runb)) * step(0.0, jb) * runa * runb;
			fade *= smoothstep(0.2, 0.45, L) * (1.0 - smoothstep(3.6, 4.6, length(va - vb)));
			fade *= step(0.3, hf(cy, s3 + 0.6));          // (not every time: now and then)
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a storm cloud: a soft billow, lit from above (silver crowns, slate undersides), a blue glow deep inside
			// swelling and fading over about a second in about half of them
			// (three heaped lobes, a flatter underside, churning slowly)
			float b = vnoise(vec3(p * 1.5 + rnd * 20.0, tm * 0.25 + rnd * 3.0)) * 0.6 + vnoise(vec3(p * 3.4 + 11.0 + rnd * 5.0, tm * 0.4)) * 0.4;
			float sh = (rnd - 0.5) * 0.3;
			vec2 q = vec2(p.x, p.y < -0.1 ? (p.y + 0.1) * 1.6 - 0.1 : p.y);
			float lob = min(min(length(q - vec2(-0.38 + sh, -0.12)) / 0.5, length(q - vec2(0.36 + sh, -0.1)) / 0.52), length(q - vec2(-0.02 - sh, 0.12)) / 0.62);
			float e = lob * 0.82 + (b - 0.5) * 0.7;
			a = (1.0 - smoothstep(0.45, 0.95, e)) * 0.8;
			float top = clamp(0.4 + p.y * 0.6 + (b - 0.5) * 0.8, 0.0, 1.0);
			col = mix(lin(vec3(0.2, 0.23, 0.31)), lin(vec3(0.72, 0.76, 0.84)), top * top) * 0.8;
			float when = 0.32 + (md.z - 0.5) * 0.6;
			float gl = md.z > 0.5 ? exp(-pow(abs((age - when) / 0.085), 2.0)) : 0.0;
			float inner = (1.0 - smoothstep(0.0, 0.75, e)) * gl;
			col += lin(vec3(0.34, 0.73, 1.0)) * inner * 1.5;
			glow = 0.1 + 0.6 * inner;
		} else if (part == 1) {
			// an arc of lightning: a white-hot line in a soft electric-blue glow, its kinks drifting slowly
			float ca = cos(md.z);
			float sa = sin(md.z);
			vec2 q = vec2(p.x * ca + p.y * sa, -p.x * sa + p.y * ca);
			float d = ss_arc(q, rnd, tm * 0.45 + rnd * 7.0);
			float core = exp(-d * d * 700.0) * 0.85;
			float halo = exp(-d * 12.0) * 0.32;
			a = core + halo * (1.0 - core);
			col = mix(lin(vec3(0.34, 0.73, 1.0)) * 1.7, lin(vec3(0.78, 0.92, 1.0)) * 1.9, core / max(a, 0.001));
			glow = 0.95;
		} else if (part == 2) {
			// a rain streak, its drop at the bottom
			float y = p.y * 0.5 + 0.5;
			a = exp(-p.x * p.x * 5.0) * (1.0 - smoothstep(0.75, 1.0, abs(p.y))) * (0.3 + 0.7 * (1.0 - y)) * 0.6;
			col = lin(vec3(0.62, 0.8, 1.0)) * 1.1;
			glow = 0.7;
		} else if (part == 3) {
			// a spark: a white-hot point, three short blue kinks off it
			a = exp(-r2 * 30.0) + exp(-r2 * 8.0) * 0.3;
			for (int i = 0; i < 3; i++) {
				float an = md.z + float(i) * 2.094;
				vec2 dd = vec2(cos(an), sin(an));
				float al = dot(p, dd);
				float ac = dot(p, vec2(-dd.y, dd.x)) - 0.12 * sin(al * 9.0);
				a += exp(-abs(ac) * 20.0 - abs(al) * 3.6) * 0.5 * step(0.0, al);
			}
			a = min(a, 1.0);
			col = mix(lin(vec3(0.34, 0.73, 1.0)) * 1.8, lin(vec3(0.89, 0.96, 1.0)) * 2.2, exp(-r2 * 20.0));
			glow = 0.9;
		} else {
			// an arc between two lingering clouds: the same white-hot line in its soft electric-blue glow as part 1, its
			// bow halved (a long arc bows less), as thick in metres however long it is; a soft blue glow in the cloud at
			// each end, where it leaves and lands
			float W = rnd;
			float tl = md.z;
			float ca = cos(tl);
			float sa = sin(tl);
			vec2 q = vec2(p.x * ca + p.y * sa, -p.x * sa + p.y * ca);
			float d = ss_arc_long(q, fract(W * 3.7), tm * 0.45 + W * 2.0) * W * 0.5;   // (metres)
			float core = exp(-pow(abs(d / 0.022), 2.0)) * 0.85;
			float halo = exp(-pow(abs(d / 0.075), 2.0)) * 0.26;
			float e = min(length(q - vec2(-0.6, 0.0)), length(q - vec2(0.6, 0.0))) * W * 0.5;
			float ends = exp(-pow(abs(e / 0.15), 2.0)) * 0.3;
			a = min(core + halo * (1.0 - core) + ends, 1.0);
			col = mix(lin(vec3(0.34, 0.73, 1.0)) * 1.7, lin(vec3(0.78, 0.92, 1.0)) * 1.9, core / max(a, 0.001));
			glow = 0.95;
		}
"""
