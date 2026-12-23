# What The Griefer's clothes and gear are made of (theo_demon.gd, theo_demon_gear.gd): one shader for all of it.
# CUSTOM0 = the rest position and the part it belongs to; COLOR.r = how much light reaches it (folds, the shade under the
# coat's edge), g and b as noted by each part. Satin (the coat, the lapels, the waistcoat) has a sheen of its own on top
# of the scene's lights: a soft band where the cloth faces halfway between the eye and the sky, so it slides over the
# folds as he moves.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")

const COAT := 0.0        # UV: metres in from the coat's front edge, height; COLOR.b 0 at the torn hem .. 1; back faces its lining
const PURPLE := 1.0      # lapels, collar, cuffs, flaps: UV, UV2 metres (a stitched line inside the edge where UV2.x > 0)
const VEST := 2.0        # brocade; UV metres
const SHIRT := 3.0
const SLEEVE := 4.0      # the coat's cloth again, with no edge
const TROUSER := 5.0     # UV.x in stripes, UV.y metres along
const LEATHER := 7.0     # belts; COLOR.g 1 stitched edges (UV, UV2 metres)
const BOOT := 8.0        # COLOR.g 1 the sole
const GLOVE := 9.0
const GOLD := 10.0
const STEEL := 11.0
const WOOD := 12.0
const ROSE := 16.0       # COLOR.g along the petal
const LEAF := 17.0
const VIAL := 19.0       # COLOR.g 0 purple, 1 green
const MEDAL := 23.0      # UV -1..1


static func solid(two := false) -> ShaderMaterial:
	return K.material("theo_demon_gear" + ("2" if two else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two else "") + G.GLSL + SHADER)


const SHADER := """
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

float weave(vec3 p, float k) {
	float w = sin((p.x + p.z * 0.7) * k) * sin(p.y * k);
	return w * (1.0 - smoothstep(0.4, 1.4, length(fwidth(p)) * k));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float edge(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, d); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-9 ? 1e-9 : x); }

// brocade: a trellis of two crossing vines, a round flower with leaves in every opening (0 cloth .. 1 the raised thread)
float brocade(vec2 p) {
	p /= vec2(0.046, 0.066);
	float w = 0.25 * sin(p.y * 6.28318);
	float a = abs(fract(p.x + w * 0.96) - 0.5);
	float b = abs(fract(p.x - w * 0.96) - 0.5);
	float d = 0.5 - max(a, b) - 0.035;
	for (int i = 0; i < 2; i++) {
		vec2 c = i == 0 ? vec2(0.0, 0.25) : vec2(0.5, 0.75);
		vec2 q = fract(p - c + 0.5) - 0.5;
		q.x *= 0.72;
		float r = length(q);
		float petals = r - 0.115 - 0.045 * cos(at2(q.y, q.x) * 6.0);
		d = min(d, max(petals, 0.045 - r));
		d = min(d, r - 0.024);
		vec2 u = abs(q) - vec2(0.075, 0.235);
		u = vec2(u.x * 0.86 + u.y * 0.5, -u.x * 0.5 + u.y * 0.86);
		d = min(d, length(u * vec2(1.9, 0.8)) - 0.062);
	}
	float f = max(fwidth(d), 0.012);
	return mix(1.0 - smoothstep(-f, f, d), 0.4, smoothstep(0.25, 0.7, fwidth(p.x)));
}

// gold thread along the coat's lower front edges: a plain plait of two strands with a dot in every opening
float plait(vec2 p) {
	p /= 0.05;
	float y = p.y * 3.14159;
	float d = min(abs(p.x - 0.5 - 0.27 * sin(y)), abs(p.x - 0.5 + 0.27 * sin(y))) - 0.05;
	d = min(d, length(vec2(p.x - 0.5, fract(p.y) - 0.5)) - 0.085);
	float f = max(fwidth(d), 0.02);
	return 1.0 - smoothstep(-f, f, d);
}

// GRIEFER in plain capitals across the middle: x to the right as you look at him, each letter 0.38 high
float word(vec2 p) {
	if (abs(p.y) > 0.26 || abs(p.x) > 0.78) { return 9.0; }
	float d = 9.0;
	float r = 0.19;
	vec2 q = p - vec2(-0.6, 0.0);                       // G
	d = min(d, seg(q, vec2(0.085, 0.115), vec2(0.04, r)));
	d = min(d, seg(q, vec2(0.04, r), vec2(-0.04, r)));
	d = min(d, seg(q, vec2(-0.04, r), vec2(-0.09, 0.11)));
	d = min(d, seg(q, vec2(-0.09, 0.11), vec2(-0.09, -0.11)));
	d = min(d, seg(q, vec2(-0.09, -0.11), vec2(-0.04, -r)));
	d = min(d, seg(q, vec2(-0.04, -r), vec2(0.04, -r)));
	d = min(d, seg(q, vec2(0.04, -r), vec2(0.085, -0.12)));
	d = min(d, seg(q, vec2(0.085, -0.12), vec2(0.085, -0.02)));
	d = min(d, seg(q, vec2(0.085, -0.02), vec2(0.015, -0.02)));
	for (int i = 0; i < 2; i++) {                       // the two Rs
		q = p - vec2(i == 0 ? -0.37 : 0.615, 0.0);
		d = min(d, seg(q, vec2(-0.075, -r), vec2(-0.075, r)));
		d = min(d, seg(q, vec2(-0.075, r), vec2(0.03, r)));
		d = min(d, seg(q, vec2(0.03, r), vec2(0.075, 0.14)));
		d = min(d, seg(q, vec2(0.075, 0.14), vec2(0.075, 0.055)));
		d = min(d, seg(q, vec2(0.075, 0.055), vec2(0.03, 0.005)));
		d = min(d, seg(q, vec2(0.03, 0.005), vec2(-0.075, 0.005)));
		d = min(d, seg(q, vec2(0.005, 0.005), vec2(0.085, -r)));
	}
	d = min(d, seg(p, vec2(-0.205, -r), vec2(-0.205, r)));   // I
	for (int i = 0; i < 2; i++) {                       // the two Es
		q = p - vec2(i == 0 ? -0.045 : 0.395, 0.0);
		d = min(d, seg(q, vec2(-0.07, -r), vec2(-0.07, r)));
		d = min(d, seg(q, vec2(-0.07, r), vec2(0.07, r)));
		d = min(d, seg(q, vec2(-0.07, 0.0), vec2(0.045, 0.0)));
		d = min(d, seg(q, vec2(-0.07, -r), vec2(0.07, -r)));
	}
	q = p - vec2(0.18, 0.0);                            // F
	d = min(d, seg(q, vec2(-0.07, -r), vec2(-0.07, r)));
	d = min(d, seg(q, vec2(-0.07, r), vec2(0.07, r)));
	d = min(d, seg(q, vec2(-0.07, 0.0), vec2(0.045, 0.0)));
	return d;
}

vec3 coat_cloth(out float h) {
	float mot = fbm(rp * 14.0);
	float wool = fbm(rp * vec3(30.0, 5.0, 30.0) + 3.0);
	vec3 c = mix(vec3(0.03, 0.17, 0.09), vec3(0.075, 0.345, 0.175), 0.1 + 0.45 * mot + 0.45 * wool);
	c *= 0.95 + 0.08 * weave(rp, 1700.0);
	h = 0.0014 * fbm(rp * vec3(46.0, 20.0, 46.0));
	return c;
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.7; float spec = 0.35; float metal = 0.0; float rim = 0.0;
	vec3 emit = vec3(0.0);
	float ao = vc.r;
	float px = length(fwidth(VERTEX));      // how much of him one pixel covers, in metres
	float h = 0.0;            // a painted height (metres), bends the light
	float satin = 0.0;        // how much of the sheen it takes
	vec3 satin_c = vec3(1.0);
	float mot = fbm(rp * 14.0);
	if (part < 0.5 || (part > 3.5 && part < 4.5)) {
		if (FRONT_FACING || part > 1.0) {
			c = coat_cloth(h);
			satin = 2.1;
			satin_c = vec3(0.36, 0.84, 0.5);
			rough = 0.5; spec = 0.2; rim = 0.12;
			if (part < 0.5) {
				// worn pale and yellow at the torn hem
				float low = smoothstep(0.2, 0.0, vc.b);
				c = mix(c, vec3(0.3, 0.37, 0.13), low * 0.55 * (0.4 + 0.8 * vn(rp * 40.0)));
				satin *= 1.0 - 0.6 * low;
				// a line of gold thread inside its edge, the plait toward its lower corners
				float e = UV.x;
				float th = edge(abs(e - 0.022), 0.002) * smoothstep(1.4, 1.36, rp.y);
				float sc = plait(vec2(e - 0.028, UV.y)) * smoothstep(0.075, 0.07, e) * smoothstep(0.03, 0.036, e) * smoothstep(0.8, 0.72, UV.y);
				float au = max(th, sc);
				c = mix(c, vec3(0.72, 0.52, 0.2) * (0.7 + 0.5 * vn(rp * 260.0)), au);
				metal = au * 0.35;
				rough = mix(rough, 0.42, au);
				h += au * 0.001;
				// the seam down the middle of his back
				float sm = edge(abs(rp.x), 0.0016) * step(rp.z, -0.02) * smoothstep(1.9, 1.88, rp.y);
				c *= 1.0 - 0.5 * sm;
			}
		} else {
			c = mix(vec3(0.12, 0.045, 0.15), vec3(0.27, 0.11, 0.3), mot);
			ao = (1.3 - 0.6 * ao) * (0.5 + 0.5 * smoothstep(1.25, 0.5, rp.y));
			rough = 0.5;
			satin = 0.3;
			satin_c = vec3(0.6, 0.35, 0.7);
		}
		if (part < 0.5) {
			// a few moth holes low down
			float hole = vn(vec3(rp.x * 24.0, rp.y * 11.0, rp.z * 21.0) + 5.0);
			if (rp.y < 0.85 && vc.b < 0.42 && hole > 0.84) { discard; }
		}
	} else if (part < 1.5) {
		// purple satin
		bool vest = vc.g > 0.25 && vc.g < 0.75;
		c = mix(vec3(0.25, 0.08, 0.35), vec3(0.4, 0.15, 0.52), 0.35 + 0.3 * mot);
		if (vest) { c = mix(vec3(0.125, 0.05, 0.205), vec3(0.225, 0.095, 0.34), 0.35 + 0.3 * mot); }
		c *= 0.96 + 0.06 * weave(rp, 2200.0);
		vec2 e2 = min(UV, UV2 - UV);
		float e = min(e2.x, e2.y);
		float st = edge(abs(e - 0.0125), 0.0011) * step(0.35, fract((UV.x + UV.y) * 90.0)) * step(0.02, UV2.x) * step(UV2.y, 5.0);
		c = mix(c, vec3(0.6, 0.38, 0.56), st * 0.5);
		rough = 0.38; spec = 0.35; rim = 0.2;
		satin = 1.0;
		satin_c = vest ? vec3(0.54, 0.36, 0.78) : vec3(0.76, 0.46, 0.95);
		h = st * 0.0005;      // (smooth: any lump in it breaks the sheen into stains)
	} else if (part < 2.5) {
		// the waistcoat: a deeper violet than the lapels, its raised thread catching the light
		float br = brocade(UV);
		c = mix(vec3(0.125, 0.05, 0.205), vec3(0.33, 0.16, 0.45), br * 0.65 + 0.25 * mot);
		c *= 0.94 + 0.09 * weave(rp, 2400.0) * (1.0 - br);
		// (nothing glints in the lapels' shadow)
		float lit = smoothstep(0.1, 0.8, ao);
		rough = mix(0.8, mix(0.42, 0.28, br), lit); spec = 0.55 * lit; rim = 0.15 * lit;
		satin = (0.75 + 0.7 * br) * lit;
		satin_c = vec3(0.58, 0.37, 0.84);
		h = br * 0.0009 * (1.0 - smoothstep(0.0006, 0.002, px));      // (its thread is too fine to catch the light from afar)
	} else if (part < 3.5) {
		c = mix(vec3(0.57, 0.51, 0.39), vec3(0.79, 0.73, 0.59), 0.25 + 0.7 * mot) * (0.96 + 0.05 * weave(rp, 2000.0));
		c = mix(c, vec3(0.52, 0.43, 0.3), smoothstep(0.62, 0.85, fbm(rp * 30.0 + 9.0)) * 0.35);
		rough = 0.85;
		h = 0.0018 * fbm(rp * 45.0);
	} else if (part < 5.5) {
		// pinstripes, no patches: only the faintest worn places, a shade darker, at the knees and one thigh
		c = mix(vec3(0.12, 0.09, 0.15), vec3(0.235, 0.18, 0.275), 0.1 + 0.8 * mot);
		float s = abs(fract(UV.x) - 0.5);
		float w = max(fwidth(UV.x), 1e-4);
		float fade = 1.0 - smoothstep(0.3, 0.8, w);
		c = mix(c, vec3(0.47, 0.4, 0.5), (1.0 - smoothstep(0.045 - w * 0.5, 0.075 + w, s)) * 0.6 * fade);
		float s2 = abs(fract(UV.x + 0.5) - 0.5);
		c = mix(c, vec3(0.1, 0.06, 0.14), (1.0 - smoothstep(0.03, 0.1 + w, s2)) * 0.5 * fade);
		c *= 0.95 + 0.1 * weave(rp, 1900.0);
		vec2 k1 = (vec2(abs(rp.x) - 0.15, rp.y - 0.615)) / vec2(0.05, 0.062);
		c *= 1.0 - 0.1 * smoothstep(1.15, 0.85, max(abs(k1.x), abs(k1.y))) * step(0.0, rp.z);
		rough = 0.75; rim = 0.12;
		h = 0.002 * fbm(rp * vec3(38.0, 60.0, 38.0));
	} else if (part < 7.5) {
		c = mix(vec3(0.17, 0.09, 0.05), vec3(0.38, 0.225, 0.125), 0.15 + 0.8 * mot);
		c *= 0.85 + 0.25 * vn(rp * 190.0);
		if (vc.g > 0.5) {
			float e = min(UV.y, UV2.y - UV.y);
			float st = edge(abs(e - 0.007), 0.0011) * step(0.3, fract(UV.x * 85.0));
			c = mix(c, vec3(0.72, 0.56, 0.34), st * 0.7);
			c = mix(c, vec3(0.55, 0.36, 0.2), smoothstep(0.0035, 0.0, e) * 0.6);
			h = st * 0.0008;
		}
		h += 0.0014 * vn(rp * 130.0) + 0.002 * mot;
		rough = 0.5; spec = 0.45; rim = 0.12;
	} else if (part < 8.5) {
		c = mix(vec3(0.085, 0.07, 0.06), vec3(0.27, 0.22, 0.17), 0.1 + 0.75 * mot);
		c = mix(c, vec3(0.42, 0.34, 0.25), smoothstep(0.6, 0.85, fbm(rp * 40.0 + 2.0)) * 0.45);
		c = mix(c, vec3(0.045, 0.04, 0.04), step(0.5, vc.g));
		rough = 0.5; spec = 0.42; rim = 0.15;
		h = 0.0022 * fbm(rp * vec3(24.0, 34.0, 24.0));
	} else if (part < 9.5) {
		c = mix(vec3(0.16, 0.055, 0.24), vec3(0.34, 0.14, 0.45), 0.12 + 0.75 * mot);
		rough = 0.46; spec = 0.4; rim = 0.25;
		h = 0.002 * fbm(rp * 90.0);
	} else if (part < 10.5) {
		c = mix(vec3(0.42, 0.28, 0.1), vec3(0.86, 0.66, 0.31), 0.2 + 0.75 * fbm(rp * 60.0));
		c *= mix(0.55, 1.0, ao);
		metal = 0.45; rough = 0.34; spec = 0.6;
	} else if (part < 11.5) {
		c = vec3(0.48, 0.48, 0.5) * (0.7 + 0.5 * fbm(rp * 60.0));
		metal = 0.45; rough = 0.36;
	} else if (part < 12.5) {
		c = mix(vec3(0.13, 0.045, 0.035), vec3(0.34, 0.13, 0.085), fbm(rp * vec3(140.0, 9.0, 140.0)));
		rough = 0.32; spec = 0.55; rim = 0.15;
	} else if (part < 16.5) {
		c = mix(vec3(0.16, 0.36, 0.1), vec3(0.74, 0.93, 0.42), vc.g) * (0.9 + 0.2 * vn(rp * 150.0));
		emit += L(vec3(0.3, 0.62, 0.16)) * vc.g * 0.3;
		rough = 0.5; rim = 0.25;
	} else if (part < 17.5) {
		c = mix(vec3(0.07, 0.2, 0.08), vec3(0.22, 0.44, 0.15), vc.g);
		rough = 0.5;
	} else if (part < 19.5) {
		c = vc.g > 0.5 ? vec3(0.27, 0.68, 0.2) : vec3(0.42, 0.17, 0.56);
		emit += L(c) * 0.16;
		rough = 0.15; spec = 0.7;
	} else {
		// the medallion: a rim, his name across the middle between two bars, dots round the rest
		float r = length(UV);
		float d = word(UV) - 0.026;
		float lt = edge(d, 0.0);
		float k = max(edge(abs(r - 0.86), 0.022), edge(abs(abs(UV.y) - 0.3), 0.014) * step(r, 0.84));
		float a = at2(UV.y, UV.x);
		vec2 q = vec2(r - 0.66, (fract(a / 6.28318 * 24.0) - 0.5) * 0.26 * r);
		k = max(k, edge(length(q), 0.036) * step(0.36, abs(UV.y)));
		k = max(k, edge(abs(length(vec2(UV.x, abs(UV.y) - 0.44)) - 0.075), 0.016) * step(0.32, abs(UV.y)));
		c = mix(vec3(0.62, 0.45, 0.19), vec3(0.95, 0.75, 0.38), 0.25 + 0.6 * fbm(rp * 70.0));
		c = mix(c, vec3(0.3, 0.18, 0.06), k * 0.7);
		c = mix(c, vec3(0.13, 0.065, 0.02), lt);
		h = -max(k * 0.6, lt) * 0.0012;
		metal = 0.4 * (1.0 - lt); rough = mix(0.36, 0.6, lt); spec = 0.55;
	}
	c *= mix(0.22, 1.0, clamp(ao, 0.0, 1.2));
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.6 * smoothstep(0.0015, 0.006, px));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	if (satin > 0.0) {
		vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : 1.0);
		vec3 v = normalize(VIEW);
		vec3 l1 = normalize((VIEW_MATRIX * vec4(0.35, 0.75, 0.55, 0.0)).xyz);
		vec3 l2 = normalize((VIEW_MATRIX * vec4(-0.75, 0.45, 0.2, 0.0)).xyz);
		float s1 = pow(max(dot(n, normalize(v + l1)), 0.0), 26.0);
		float s2 = pow(max(dot(n, normalize(v + l2)), 0.0), 14.0);
		// (and along the folds: cloth that hangs straight shines in long bands up and down, which slide as he turns)
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		vec3 nh = normalize(n - up * dot(n, up) + vec3(0.0, 0.0, 1e-4));
		vec3 hh1 = v + l1; hh1 -= up * dot(hh1, up);
		float s3 = pow(max(dot(nh, normalize(hh1 + vec3(0.0, 0.0, 1e-4))), 0.0), 60.0) * (1.0 - abs(dot(n, up)));
		lin += L(satin_c) * (s1 * 0.4 + s2 * 0.2 + s3 * 0.22) * satin * clamp(ao, 0.0, 1.0) * clamp(ao, 0.0, 1.0);
	}
	ALBEDO = lin;
	AO = clamp(ao, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	RIM = rim;
	RIM_TINT = 0.6;
	EMISSION = emit;
}
"""
