shader_type canvas_item;
// The block look of the HTML version, done on the graphics chip: 3 px blocks fixed to the ground.

uniform sampler2D cells : filter_nearest;            // one texel per rock cell: rgb colour, a = how solid
uniform sampler2D grain : filter_nearest;            // r = brightness grain, g = edge wobble
uniform float cam;
uniform float top_row;
uniform bool soft = false;  // the Smooth look: no block steps or seams

void fragment() {
	ivec2 size = textureSize(cells, 0);
	vec2 p = UV * vec2(300.0, 640.0);
	float world_y = p.y + cam;
	float bx = soft ? p.x / 3.0 - 0.5 : floor(p.x / 3.0);
	float by = soft ? world_y / 3.0 - 0.5 : floor(world_y / 3.0);
	float fy = ((by + 0.5) * 3.0) / 9.0 - 0.5 - top_row;
	float fx = ((bx + 0.5) * 3.0 + 3.0) / 9.0 + 0.5;
	int i = int(floor(fx));
	int j = int(floor(fy));
	float u = fx - floor(fx);
	float v = fy - floor(fy);
	if (j < 0 || j >= size.y - 1 || i < 0 || i >= size.x - 1) {
		discard;
	}
	vec4 A = texelFetch(cells, ivec2(i, j), 0);
	vec4 B = texelFetch(cells, ivec2(i + 1, j), 0);
	vec4 Q = texelFetch(cells, ivec2(i, j + 1), 0);
	vec4 G = texelFetch(cells, ivec2(i + 1, j + 1), 0);
	ivec2 n = ivec2(int(mod(bx, 64.0)), int(mod(by, 64.0)));
	vec2 gr = texelFetch(grain, n, 0).rg;
	if (soft) {  // blend the grain between blocks too, or its squares show through
		vec2 t = vec2(bx - floor(bx), by - floor(by));
		ivec2 e = ivec2((n.x + 1) % 64, (n.y + 1) % 64);
		gr = mix(mix(gr, texelFetch(grain, ivec2(e.x, n.y), 0).rg, t.x), mix(texelFetch(grain, ivec2(n.x, e.y), 0).rg, texelFetch(grain, e, 0).rg, t.x), t.y);
	}
	float z = (A.a * (1.0 - u) + B.a * u) * (1.0 - v) + (Q.a * (1.0 - u) + G.a * u) * v + (gr.g - 0.5) * 0.3;
	if (z < 0.5) {
		discard;
	}
	float wa = (1.0 - u) * (1.0 - v) * (A.a > 0.5 ? 1.0 : 0.04);
	float wb = u * (1.0 - v) * (B.a > 0.5 ? 1.0 : 0.04);
	float we = (1.0 - u) * v * (Q.a > 0.5 ? 1.0 : 0.04);
	float wg = u * v * (G.a > 0.5 ? 1.0 : 0.04);
	vec3 l = (A.rgb * wa + B.rgb * wb + Q.rgb * we + G.rgb * wg) / (wa + wb + we + wg);
	float lit = z < 0.68 ? 1.0 : (z < 0.84 ? 0.6 : (z < 0.95 ? 0.25 : 0.0));
	float m = 0.95 + (soft ? gr.r * 2.0 : floor(gr.r * 3.0)) * 0.045;
	vec3 col = (l * 1.15 + 16.0 / 255.0) * m + lit * (30.0 / 255.0 + l * 0.38);
	if (!soft && (p.x - bx * 3.0 > 2.5 || world_y - by * 3.0 > 2.5)) {
		col *= 0.86;  // thin seams between blocks
	}
	COLOR = vec4(min(col, vec3(1.0)), 1.0);
}
