# The Plague Doctor's paint (plague_doctor.gd, plague_doctor_head.gd, plague_doctor_censer.gd): his palette, part ids and
# the one shader that paints every part of him but his wings and the censer's smoke, from the rest position (CUSTOM0.xyz),
# the part id (CUSTOM0.w), COLOR (rgb a few numbers per part, a the part's sub-kind) and the UVs.
#   - black leather (the coat, its sleeves, collar and lapels; a sheen, grain, scuffs and seams), its back faces the red
#     satin lining; the skirt's hem torn ragged (cut in the shader);
#   - the red waistcoat in the coat's open front (painted where the front opens: open_w), a black cravat at the throat;
#   - the cracked bone-white beak mask: hairline cracks with a faint red glow deep in them, stitching round its rim, the
#     beak's breathing slits and its jagged mouth; the two red lenses glowing; tarnished brass;
#   - the raggedy hat: worn black felt, a patch, its brim's edge bitten ragged, the torn holes his horns come up through
#     (cut here, so they are there whether his horns are worn or not), a dark red band, a crow feather;
#   - iron (buckles, studs, the censer), pewter buttons, horn-black claws, the censer's coals.
# Colours are written as seen (PALETTE) and turned linear once here. Noise from integer hashes.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const PALETTE := {
	"skin": "#9c8f8c",
	"coat": "#1d1b1f", "coat_hi": "#57525e", "lining": "#9a1a1f", "lining_dark": "#4a0a0e",
	"vest": "#7c1419", "vest_dark": "#3e080b", "cravat": "#141215",
	"leather": "#231f20", "glove": "#161417", "boot": "#121113", "sole": "#7d1519",
	"trouser": "#232127", "stripe": "#5a1418",
	"hood": "#1f1b1c", "strap": "#3a2c26",
	"bone": "#ebe2cd", "bone_shade": "#a8997f", "crack": "#2d211c", "glow": "#ff2a14",
	"lens": "#ff2412", "lens_deep": "#5a0306", "brass": "#a5803f", "brass_dark": "#4d3a1d",
	"hat": "#1c1a1e", "hat_worn": "#3b3740", "band": "#6a1015",
	"iron": "#3a393e", "iron_hi": "#8a8a92", "pewter": "#a3a1a8", "claw": "#2a2224",
	"horn": "#e2d6bd", "horn_tip": "#1e1a1c", "ember": "#ff5a18",
	"feather": "#141318", "sheen": "#3a4a7a",
}

# Part ids (CUSTOM0.w). COLOR.a picks a sub-kind within a part.
const P_SKIN := 0.0
const P_COAT := 1.0        # a: 1 the body (the waistcoat painted in its open front), 0.8 the skirt (UV.x metres round from
                           # its right front edge, UV2.x the row's length), 0.7 the red piping, 0.6 a sleeve, 0.5 the
                           # collar, 0.4 a lapel, 0.3 a cuff
const P_LEATHER := 2.0     # a: 1 the belt, 0.7 a glove, 0.5 a boot, 0.3 a sole, 0.15 the pouch
const P_IRON := 3.0        # a: 1 iron, 0.6 pewter, 0.3 a claw
const P_TROUSER := 4.0
const P_HOOD := 5.0
const P_MASK := 6.0        # a: 1 the mask (COLOR.r shade, COLOR.g 0 on its rim), 0.5 the beak (UV2 (along, round)),
                           # 0.2 inside the beak
const P_LENS := 7.0        # UV: across the lens (-1..1)
const P_BRASS := 8.0
const P_HAT := 9.0         # a: 1 the crown, 0.8 the brim (COLOR.r 1 at its edge), 0.5 the band, 0.3 the feather
const P_HORN := 10.0       # COLOR.r: 0 at the root .. 1 the tip
const P_EMBER := 11.0
const P_BUTTON := 12.0     # the waistcoat's buttons (pewter domes)

# The coat's open front: its half width at height y (the waistcoat shows between; the lapels lie along its edges).
const HEM_Y := 0.32           # the coat skirt's hem (before its tatters are torn off it)
const OPEN_LO := 1.42
const OPEN_HI := 1.86
const OPEN_W0 := 0.028
const OPEN_W1 := 0.11


static func open_w(y: float) -> float:
	return OPEN_W0 + (OPEN_W1 - OPEN_W0) * smoothstep(OPEN_LO, OPEN_HI, y)


static func _v3(c: Color) -> String:
	return "vec3(%.4f, %.4f, %.4f)" % [c.r, c.g, c.b]


static func consts() -> String:
	var s := ""
	for k in PALETTE:
		if k != "skin":
			s += "const vec3 C_%s = %s;\n" % [str(k).to_upper(), _v3(Color(PALETTE[k]))]
	s += "const float OPEN_LO = %.4f;\nconst float OPEN_HI = %.4f;\nconst float OPEN_W0 = %.4f;\nconst float OPEN_W1 = %.4f;\n" % [
			OPEN_LO, OPEN_HI, OPEN_W0, OPEN_W1]
	return s


# The material for every part but the wings (two_sided: the skirt, collar, hat and beak, whose insides show).
# holes: the hat's horn holes (model space centres, radius), from the head file.
static func material(skin: String, two_sided: bool, holes: Array) -> ShaderMaterial:
	var code := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	var h := ""
	for i in 2:
		var e: Array = holes[i]
		h += "const vec3 HOLE%d = vec3(%.5f, %.5f, %.5f);\n" % [i, (e[0] as Vector3).x, (e[0] as Vector3).y, (e[0] as Vector3).z]
	h += "const float HOLE_R = %.5f;\n" % float(holes[0][1])
	code += consts() + h + NOISE + SHADER.replace("$HEM", "%.4f" % HEM_Y)
	# (a Color reaches a vec3 uniform linear: sent as seen, so the shader turns it linear once like the rest)
	return K.material("plague_doctor" + ("2" if two_sided else ""), code, {"skin_col": Color(skin).linear_to_srgb()})


# Integer-hash lattice noise and Voronoi edges (never the sin hash).
const NOISE := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
// about how far to the nearest edge between Voronoi cells
float edge(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				float d = length(vec3(c) + hv(i + c) - f);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return d2 - d1;
}
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
// a dashed stitch line along `along`, d from its middle
float stitch(float d, float along, float per, float w) {
	float dash = smoothstep(0.15, 0.3, fract(along / per)) * smoothstep(0.85, 0.7, fract(along / per));
	dash = mix(dash, 0.5, smoothstep(0.3, 0.9, fwidth(along / per)));
	return band(d, w) * dash;
}
"""

const SHADER := """
uniform vec3 skin_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}

float open_w(float y) { return OPEN_W0 + (OPEN_W1 - OPEN_W0) * smoothstep(OPEN_LO, OPEN_HI, y); }

// black leather: grain, soft scuffs where it rubs, a cool sheen toward the edges of what faces you
vec3 leather(vec3 base, vec3 p, float facing, vec3 wn, float wear) {
	float gs = 380.0;
	float grain = 0.6 * n3(p * gs) + 0.4 * n3(p * gs * 2.7);
	grain = mix(grain, 0.5, smoothstep(0.4, 1.2, fwidth(p.y * gs)));
	vec3 c = base * (0.86 + 0.28 * grain);
	float scuff = smoothstep(0.6, 0.85, n3(p * 14.0) * 0.7 + n3(p * 47.0) * 0.3) * wear;
	c = mix(c, base * 2.0 + vec3(0.03), scuff * 0.45);
	c *= 0.85 + 0.15 * smoothstep(-0.7, 0.7, wn.y);
	c += C_COAT_HI * 0.16 * pow(max(1.0 - facing, 0.0), 2.5);
	return c;
}

// red satin (the lining): a sheen along its folds
vec3 satin(vec3 p, float facing) {
	float fold = n3(vec3(p.x * 9.0, p.y * 2.5, p.z * 9.0));
	return mix(C_LINING_DARK, C_LINING, 0.45 + 0.4 * fold + 0.35 * pow(max(1.0 - facing, 0.0), 1.5));
}

// the waistcoat: deep red wool, a faint damask lattice
vec3 vest(vec3 p, float facing) {
	vec2 q = vec2(p.x, p.y) * 70.0;
	vec2 dq = vec2(q.x + q.y, q.x - q.y);
	float lat = min(abs(fract(dq.x) - 0.5), abs(fract(dq.y) - 0.5));
	lat = mix(smoothstep(0.0, 0.12, lat), 0.7, smoothstep(0.2, 0.8, fwidth(dq.x)));
	float dot_ = 1.0 - smoothstep(0.0, 0.18, length(fract(q) - 0.5));
	dot_ *= 1.0 - smoothstep(0.2, 0.8, fwidth(q.x));
	vec3 c = mix(C_VEST_DARK, C_VEST, 0.72 + 0.2 * lat + 0.12 * dot_);
	return mix(c * 0.7, c, 0.5 + 0.5 * pow(max(facing, 0.0), 0.6));
}

// a crow's black feather: blue-violet sheen where the light glances off it
vec3 crowf(vec3 base, float facing) {
	return base + C_SHEEN * 0.35 * pow(abs(1.0 - facing), 2.0);
}

float hole_d(vec3 p, vec3 c) {
	vec3 d = p - c;
	float a = atan(d.y, d.z);
	float rag = 1.0 + 0.2 * (n2(vec2(a * 2.2, c.x * 10.0)) - 0.5) + 0.12 * sin(a * 5.0 + c.x * 40.0);
	return length(d) - HOLE_R * rag;
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	float a = vc.a;
	vec3 c = vec3(0.5);
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.15;
	float rim_tint = 0.5;
	if (part < 0.5) {
		c = skin_col * (0.95 + 0.08 * n3(rp * 120.0));
		rough = 0.55;
		back = skin_col * vec3(0.5, 0.2, 0.15) * 0.3;
	} else if (part < 1.5) {
		// ---- the coat
		if (!FRONT_FACING && a > 0.45 && a < 0.85) {
			c = satin(rp, facing);
			rough = 0.38;
			spec = 0.5;
			back = C_LINING * 0.2;
		} else if (a > 0.65 && a < 0.75) {
			// red piping rolled along its edges
			c = satin(rp * 3.0, facing) * 1.05;
			rough = 0.4;
			spec = 0.5;
		} else {
			float wear = 1.0;
			c = leather(C_COAT, rp, facing, wn, wear);
			rough = 0.5;
			spec = 0.5;
			rim = 0.25;
			if (a > 0.9) {
				float ax = abs(rp.x);
				float front = smoothstep(0.02, 0.06, rp.z);
				float ow = open_w(rp.y);
				float op = inside(ax - ow) * front * step(1.3, rp.y);
				if (op > 0.0) {
					vec3 v = vest(rp, facing);
					// a black cravat at his throat, falling in a soft knot; a red stone pinned in it
					float cw = 0.03 * smoothstep(1.64, 1.86, rp.y) + 0.004;
					float cr = inside(ax - cw) * step(1.66, rp.y);
					vec3 cv = C_CRAVAT * (0.9 + 0.25 * pow(1.0 - facing, 1.5) + 0.1 * n3(rp * vec3(40.0, 200.0, 40.0)));
					v = mix(v, cv, cr);
					float pin = inside(length(vec2(rp.x, rp.y - 1.775)) - 0.008);
					v = mix(v, C_GLOW * 0.8, pin);
					emit += L(C_GLOW) * pin * 0.6;
					// the waistcoat's edges piped, and its own V opening at the top
					float ve = inside(ax - 0.045 * smoothstep(1.62, 1.8, rp.y));
					v = mix(v, C_CRAVAT * 1.3, ve * (1.0 - cr) * step(1.62, rp.y));
					c = mix(c, v, op);
					rough = mix(rough, 0.8, op);
					spec = mix(spec, 0.3, op);
					rim = mix(rim, 0.1, op);
				}
				// seams: down his back, and down each side
				c *= 1.0 - 0.35 * band(rp.x, 0.0008) * step(rp.z, -0.03);
				float sd = abs(abs(rp.x) - 0.19) ;
				c *= 1.0 - 0.25 * band(sd, 0.0007) * smoothstep(0.03, -0.01, abs(rp.z) - 0.02) * step(rp.y, 1.62);
			} else if (a > 0.75) {
				// the skirt: its hem torn ragged in long tatters, a few slits torn up from it
				float L = UV2.x;
				float u = UV.x;
				float rag = 0.05 * n2(vec2(u * 9.0, 1.3)) + 0.03 * n2(vec2(u * 31.0, 5.0)) + 0.012 * n2(vec2(u * 80.0, 2.0));
				float slit = 0.0;
				for (int k = 0; k < 5; k++) {
					float at = L * (0.12 + 0.19 * float(k)) + 0.03 * sin(float(k) * 7.0);
					float w = 0.006 + 0.004 * float(k % 2);
					float tall = 0.07 + 0.05 * float((k * 3) % 4) / 3.0;
					slit = max(slit, (1.0 - smoothstep(w * 0.4, w, abs(u - at))) * smoothstep(tall, 0.0, rp.y - $HEM));
				}
				float cut = (rp.y - $HEM) - rag;
				if (cut < 0.0 || slit > 0.5) {
					discard;
				}
				// frayed and worn pale near the tears
				float near = 1.0 - smoothstep(0.0, 0.05, cut);
				c = mix(c, C_COAT_HI * 0.8, near * 0.35);
				// soft folds hanging down it
				c *= 1.0 - 0.1 * smoothstep(0.3, 1.0, sin(u * 34.0 + 1.3)) * smoothstep(1.25, 0.6, rp.y);
				// a seam down the back
				c *= 1.0 - 0.35 * band(u - L * 0.5, 0.0009);
			} else if (a > 0.55) {
				// a sleeve: creases in the crook of the elbow
				float ex = abs(rp.x) - 0.629;
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += exp(-pow(abs((ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk) / 0.004), 2.0)) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.25 * f * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(abs(ex / 0.05), 2.0));
				c *= 1.0 - 0.35 * band(rp.z + 0.035, 0.0007) * step(rp.y, 1.82);
			} else if (a > 0.45) {
				// the collar's outside: stitched along its top
				c *= 1.0 - 0.3 * stitch(vc.r - 0.92, rp.x * 3.0 + rp.z * 3.0, 0.006, 0.012);
			} else if (a > 0.35) {
				// a lapel: stitched round its edge
				c *= 1.0 - 0.35 * stitch(vc.r - 0.85, rp.y, 0.006, 0.02);
			} else {
				// a cuff: two straps round it
				float st = band(vc.r - 0.35, 0.09) + band(vc.r - 0.72, 0.09);
				c = mix(c, leather(C_LEATHER, rp * 1.3, facing, wn, 1.0) * 1.2, min(st, 1.0));
				c *= 1.0 - 0.3 * stitch(vc.r - 0.5, rp.y * 3.0 + rp.z * 3.0, 0.006, 0.03);
			}
		}
	} else if (part < 2.5) {
		// ---- leather: the belt, gloves, boots, soles, the pouch
		if (a > 0.85) {
			c = leather(C_LEATHER, rp, facing, wn, 1.0);
			c *= 1.0 - 0.35 * (stitch(rp.y - 1.329, rp.x * 3.0 + rp.z * 3.0, 0.007, 0.0012) + stitch(rp.y - 1.391, rp.x * 3.0 + rp.z * 3.0, 0.007, 0.0012));
			rough = 0.5;
		} else if (a > 0.6) {
			c = leather(C_GLOVE, rp * 1.5, facing, wn, 0.4);
			// seams down the backs of the fingers
			c *= 1.0 - 0.3 * band(fract(rp.z * 36.0 + 0.5) - 0.5, 0.03) * step(1.08, abs(rp.x)) * smoothstep(0.0, 0.01, rp.y - 1.81);
			rough = 0.32;
			spec = 0.6;
			rim = 0.3;
		} else if (a > 0.4) {
			c = leather(C_BOOT, rp * 1.2, facing, wn, 0.6);
			c += vec3(0.1) * pow(1.0 - facing, 3.0);
			rough = 0.25;
			spec = 0.65;
		} else if (a > 0.2) {
			c = C_SOLE * (0.9 + 0.1 * n3(rp * 200.0));
			rough = 0.7;
		} else {
			c = leather(C_STRAP, rp, facing, wn, 1.0);
			c *= 1.0 - 0.35 * stitch(vc.r - 0.9, rp.x * 3.0 + rp.y * 3.0, 0.006, 0.02);
			rough = 0.55;
		}
	} else if (part < 3.5) {
		// ---- metal
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.8, rv.y);
		if (a > 0.8) {
			float rust = smoothstep(0.55, 0.8, n3(rp * 90.0));
			c = mix(C_IRON * (0.7 + 0.6 * sky), C_IRON_HI, fres * 0.35);
			c = mix(c, vec3(0.32, 0.15, 0.08), rust * 0.45);
			rough = mix(0.38, 0.8, rust);
			metal = mix(0.75, 0.1, rust);
			spec = 0.6;
			if (a < 0.9) {
				// the censer's lid: slots cut round it, the coals glowing through them
				float sx = fract(UV.x * 10.0) - 0.5;
				float sy2 = (UV.y - 0.45) / 0.22;
				float slot = inside(max(abs(sx) - 0.13, abs(sy2) - 1.0 + 0.4 * abs(sx)));
				slot *= 1.0 - smoothstep(0.1, 0.5, fwidth(UV.x * 10.0));
				float fl = 0.75 + 0.25 * sin(TIME * 4.3 + UV.x * 40.0) * sin(TIME * 2.9 + UV.y * 9.0);
				c = mix(c, C_EMBER * 0.5, slot);
				emit = L(C_EMBER) * slot * 2.2 * fl;
				metal *= 1.0 - slot;
			}
		} else if (a > 0.45) {
			c = mix(C_PEWTER * 0.55, C_PEWTER, 0.35 + 0.65 * sky) + vec3(0.2) * fres;
			rough = 0.3;
			metal = 0.6;
		} else {
			// a claw: black horn, glossy, paler at its point
			float tip = vc.r;
			c = mix(C_CLAW, vec3(0.42, 0.36, 0.36), smoothstep(0.6, 1.0, tip)) + vec3(0.12) * fres;
			rough = 0.22;
			spec = 0.7;
		}
	} else if (part < 4.5) {
		// ---- trousers: dark wool, a thin dark-red pinstripe
		float tw = 0.5 + 0.5 * sin((rp.y * 0.7 + (rp.x + rp.z) * 0.7) * 2400.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 1700.0)));
		c = C_TROUSER * (0.93 + 0.08 * tw + 0.05 * n3(rp * 30.0));
		float ang = atan(rp.z - 0.0, abs(rp.x) - 0.145);
		float st = band(fract(ang * 4.5) - 0.5, 0.04);
		st = mix(st, 0.08, smoothstep(0.02, 0.08, fwidth(ang * 4.5)));
		c = mix(c, C_STRIPE, st * 0.6);
		c = mix(C_TROUSER * 0.6, c, 0.6 + 0.4 * pow(facing, 0.5));
		rough = 0.85;
		spec = 0.25;
	} else if (part < 5.5) {
		// ---- the hood: dark leather, a seam over his crown, the mask's strap round the back of his head
		c = leather(C_HOOD, rp, facing, wn, 0.7);
		rough = 0.5;
		c *= 1.0 - 0.35 * band(rp.x, 0.0008) * step(rp.z, 0.08) * step(1.98, rp.y);
		float sy = rp.y - 2.1 + 0.03 * smoothstep(0.0, -0.12, rp.z);
		float strap = inside(abs(sy) - 0.012) * smoothstep(0.1, 0.06, rp.z);
		vec3 sc = leather(C_STRAP, rp * 1.3, facing, wn, 1.0);
		sc *= 1.0 - 0.4 * stitch(abs(sy) - 0.008, rp.x * 3.0 + rp.z * 3.0, 0.006, 0.0008);
		c = mix(c, sc, strap);
		// its buckle at the back
		vec2 bq = vec2(rp.x, sy);
		float bk = band(max(abs(bq.x) - 0.014, abs(bq.y) - 0.014), 0.0022) * step(rp.z, -0.05);
		c = mix(c, C_IRON_HI * 0.8, bk);
		metal = 0.6 * bk;
		rough = mix(rough, 0.35, bk);
	} else if (part < 6.5) {
		// ---- the mask: cracked bone-white, stitched to its leather round its rim; the beak; the dark inside
		if (a < 0.35 || !FRONT_FACING) {
			// inside the beak: black, a dull red glow deep in its throat
			float deep = clamp(1.0 - UV2.x * 1.2, 0.0, 1.0);
			c = mix(vec3(0.05, 0.02, 0.02), vec3(0.25, 0.03, 0.02), deep);
			emit = L(C_GLOW) * deep * deep * 0.5 * (0.8 + 0.2 * sin(TIME * 2.3));
			rough = 0.6;
		} else {
			float sh = a > 0.75 ? vc.r : 1.0;
			c = mix(C_BONE_SHADE, C_BONE, 0.55 + 0.45 * sh);
			c *= 0.94 + 0.08 * n3(rp * 160.0) + 0.04 * n3(rp * 40.0);
			// grime gathered in its hollows and toward its edges
			c = mix(c, C_BONE_SHADE * 0.75, (1.0 - sh) * 0.4);
			// fine cracks, a few glowing faintly red deep inside
			float e = edge(rp * 34.0);
			float fw = max(fwidth(e), 1e-4);
			float cr = 1.0 - smoothstep(0.03 - fw, 0.03 + fw, e);
			float kt = a > 0.75 ? 0.55 : 0.64;
			float keep = smoothstep(kt, kt + 0.06, n3(rp * 9.0 + 3.0));
			cr *= keep;
			float e2 = edge(rp * 90.0 + 7.0);
			float cr2 = (1.0 - smoothstep(0.03 - fwidth(e2), 0.03 + fwidth(e2), e2)) * keep * 0.5;
			cr = max(cr, cr2);
			cr *= 1.0 - smoothstep(0.4, 1.2, fw * 30.0);
			c = mix(c, C_CRACK, cr * 0.85);
			float pulse = 0.7 + 0.3 * sin(TIME * 1.6 + rp.x * 30.0);
			emit = L(C_GLOW) * (1.0 - smoothstep(0.03 - fw, 0.03 + fw, e)) * keep * 0.3 * pulse;
			rough = 0.45;
			spec = 0.45;
			if (a > 0.75) {
				// stitching round its rim (COLOR.g is 0 on the rim)
				float st = stitch(vc.g - 0.06, rp.y * 2.0 + rp.x * 2.0, 0.007, 0.02);
				c = mix(c, C_CRACK * 1.3, st);
			} else {
				// the beak: two breathing slits each side near its root, its jagged mouth along the lower edge,
				// rivets where it meets the mask
				float t = UV2.x;
				float r = UV2.y;
				float sl = 0.0;
				for (int k = 0; k < 2; k++) {
					float tc = 0.16 + 0.07 * float(k);
					sl = max(sl, inside(length(vec2((t - tc) / 0.022, (abs(r - 0.5) - 0.24) / 0.05)) - 1.0));
				}
				c = mix(c, vec3(0.06, 0.02, 0.02), sl);
				emit += L(C_GLOW) * sl * 0.35;
				// the mouth: a black line with ragged teeth along the beak's cut edge (r 0 / 1 there)
				float edge_d = min(r, 1.0 - r);
				float saw = abs(fract(t * 22.0) - 0.5) * 2.0;
				float teeth = inside(edge_d - (0.03 + 0.05 * saw) * step(0.06, t) * step(t, 0.9));
				c = mix(c, vec3(0.04, 0.015, 0.015), teeth * 0.95);
				float riv = inside(length(vec2((t - 0.035) / 0.012, (fract(r * 6.0) - 0.5) / 0.08)) - 1.0);
				c = mix(c, C_BRASS, riv);
				metal = 0.5 * riv;
			}
		}
	} else if (part < 7.5) {
		// ---- a lens: red glass glowing from within, a dark ring, a hot heart, the sky caught in it
		float r = length(UV);
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(0.2, 0.9, rv.y);
		float pulse = 0.85 + 0.15 * sin(TIME * 1.3 + rp.x * 20.0);
		vec3 g = mix(C_LENS, vec3(1.0, 0.75, 0.45), smoothstep(0.35, 0.0, r));
		g = mix(C_LENS_DEEP, g, smoothstep(0.95, 0.55, r));
		g *= 1.0 - 0.45 * band(r - 0.62, 0.05);
		c = g * 0.5 + vec3(0.25) * sky * 0.4;
		emit = L(g) * (0.9 + 1.6 * smoothstep(0.5, 0.0, r)) * pulse;
		rough = 0.05;
		spec = 0.8;
	} else if (part < 8.5) {
		// ---- tarnished brass
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.8, rv.y);
		c = mix(C_BRASS_DARK, C_BRASS, 0.3 + 0.7 * sky) * (0.85 + 0.25 * n3(rp * 200.0));
		c += vec3(0.08, 0.06, 0.03) * fres;
		metal = 0.6;
		rough = 0.35;
		spec = 0.6;
		emit = L(C_BRASS) * 0.04;
	} else if (part < 9.5) {
		// ---- the hat
		if (a > 0.9) {
			// the crown: torn through where his horns come up; a sewn patch on its front
			if (min(hole_d(rp, HOLE0), hole_d(rp, HOLE1)) < 0.0) {
				discard;
			}
		}
		if (a < 0.4) {
			// the crow feather in its band
			c = crowf(C_FEATHER, facing);
			float v = UV.x * 2.0 - 1.0;
			float rach = band(v, 0.06) * step(UV.y, 0.92);
			float barbs = 0.5 + 0.5 * sin((UV.y * 0.2 - abs(v) * 0.03) * 900.0);
			barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(UV.y * 140.0)));
			c *= 0.9 + 0.2 * barbs;
			c = mix(c, C_LINING * 0.7, rach);
			// ragged: notches bitten out of its vane
			float nb = n2(vec2(UV.y * 14.0, v > 0.0 ? 1.0 : 5.0));
			if (abs(v) > 0.55 + 0.45 * smoothstep(0.35, 0.75, nb) && UV.y > 0.25) {
				discard;
			}
			rough = 0.4;
			spec = 0.55;
		} else if (a < 0.65) {
			// the band: dark red, stitched
			c = satin(rp * 2.0, facing) * 0.75;
			c = mix(c, C_BAND, 0.5);
			c *= 1.0 - 0.3 * stitch(rp.y - 2.2, atan(rp.x, rp.z) * 0.13, 0.006, 0.001);
			rough = 0.6;
		} else {
			float wear = a > 0.9 ? smoothstep(2.3, 2.42, rp.y) * 0.6 + 0.3 : 0.4 + 0.6 * vc.r;
			c = leather(C_HAT, rp * 0.7, facing, wn, wear) ;
			c = mix(c, C_HAT_WORN, 0.25 * smoothstep(0.5, 0.9, n3(rp * 11.0)));
			rough = 0.72;
			spec = 0.3;
			if (a > 0.9) {
				vec2 pq = vec2(rp.x - 0.035, rp.y - 2.29);
				float pd = max(abs(pq.x) - 0.034, abs(pq.y) - 0.028);
				float patch = inside(pd) * step(0.05, rp.z);
				c = mix(c, C_HAT_WORN * 0.85 * (0.9 + 0.2 * n3(rp * 300.0)), patch);
				c *= 1.0 - 0.45 * stitch(pd + 0.004, (pq.x + pq.y) * 3.0, 0.006, 0.0012) * step(0.05, rp.z);
				// a crease round the crown near its top
				c *= 1.0 - 0.12 * band(rp.y - 2.375 - 0.01 * sin(atan(rp.x, rp.z) * 3.0), 0.004);
			} else {
				// the brim: its edge frayed, bitten out here and there
				float fr = vc.r;
				float bite = n2(vec2(atan(rp.x, rp.z) * 30.0, 2.0));
				if (fr > 0.985 - 0.06 * smoothstep(0.55, 0.85, bite)) {
					discard;
				}
				c = mix(c, C_HAT_WORN * 1.2, smoothstep(0.85, 1.0, fr) * 0.5);
			}
			if (!FRONT_FACING) {
				c *= 0.45;
			}
		}
	} else if (part < 10.5) {
		// ---- horn: bone at the root darkening to a black point, ringed
		float t = vc.r;
		c = mix(C_HORN, C_HORN_TIP, smoothstep(0.35, 0.95, t));
		float ring = 0.5 + 0.5 * sin(t * 70.0);
		ring = mix(ring, 0.5, smoothstep(0.3, 0.9, fwidth(t * 70.0) * 2.0));
		c *= 0.88 + 0.16 * ring * (1.0 - t);
		c *= 0.92 + 0.1 * n3(rp * 260.0);
		c += vec3(0.08) * fres * t;
		rough = mix(0.5, 0.2, t);
		spec = 0.55;
	} else if (part < 11.5) {
		// ---- the censer's coals
		float fl = n3(rp * 160.0 + vec3(0.0, -TIME * 0.7, 0.0));
		float hot = 0.55 + 0.45 * fl;
		c = C_EMBER * 0.6;
		emit = L(mix(C_EMBER, vec3(1.0, 0.82, 0.45), hot * 0.5)) * (1.4 + 1.2 * hot) * (0.85 + 0.15 * sin(TIME * 5.0 + rp.y * 90.0));
		rough = 0.9;
	} else {
		// ---- a pewter button: a domed face, a ring round it
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.8, rv.y);
		c = mix(C_PEWTER * 0.5, C_PEWTER, 0.3 + 0.7 * sky) + vec3(0.2) * fres;
		rough = 0.3;
		metal = 0.6;
		spec = 0.6;
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = L(back);
	RIM = rim;
	RIM_TINT = rim_tint;
}
"""
