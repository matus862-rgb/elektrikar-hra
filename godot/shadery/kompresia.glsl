#[compute]
#version 450
// Kompresia textúr pre grafickú kartu (BC1, BC3, BC4, BC5) – počíta ju sama grafická karta.
// Vydaná hra kompresiu z Godotu nemá (tá je len v editore), preto má Elektrikár vlastnú.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict readonly buffer Vstup { uint px[]; };
layout(set = 0, binding = 1, std430) restrict writeonly buffer Vystup { uint von[]; };
layout(push_constant, std430) uniform Param {
	uint od;      // prvý pixel mipmapy vo vstupe
	uint kam;     // prvé slovo mipmapy vo výstupe
	uint w; uint h;
	uint bw; uint bh;   // počet blokov 4 × 4
	uint druh;    // 0 = BC1, 1 = BC3, 2 = BC4, 3 = BC5
	uint nic;
} p;

// najlepšie dvojice koncov pre jednofarebné bloky (po dve v jednom slove)
const uint T5[128] = uint[128](0u,16777472u,65537u,16842753u,16843009u,33620481u,16908801u,33685762u,33686018u,50463490u,33751810u,50529282u,50529027u,67306499u,84083204u,50594564u,67372036u,50660356u,84149508u,67437573u,84215045u,100992261u,100992517u,84280582u,101058054u,117835270u,117835526u,134612487u,117901063u,134678279u,101189639u,117967111u,134743816u,134744072u,151521033u,134809864u,151586825u,151587081u,168364553u,151652873u,168429834u,168430090u,185207562u,168495882u,185273354u,185273099u,202050571u,218827276u,185338636u,202116108u,185404428u,218893580u,202181645u,218959117u,235736333u,235736589u,219024654u,235802126u,252579342u,252579598u,269356559u,252645135u,269422351u,235933711u,252711183u,269487888u,269488144u,286265105u,269553936u,286330897u,286331153u,303108625u,286396945u,303173906u,303174162u,319951634u,303239954u,320017426u,320017171u,336794643u,353571348u,320082708u,336860180u,320148500u,353637652u,336925717u,353703189u,370480405u,370480661u,353768726u,370546198u,387323414u,387323670u,404100631u,387389207u,404166423u,370677783u,387455255u,404231960u,404232216u,421009177u,404298008u,421074969u,421075225u,437852697u,421141017u,437917978u,437918234u,454695706u,437984026u,454761498u,454761243u,471538715u,488315420u,454826780u,471604252u,454892572u,488381724u,471669789u,488447261u,505224477u,505224733u,488512798u,505290270u,522067486u,522067742u,505355807u,522133279u);
const uint T6[128] = uint[128](16777216u,65537u,33620225u,16908801u,50463234u,33751810u,67306243u,50594819u,84149252u,67437828u,100992261u,84280837u,117835270u,101123846u,134678279u,117966855u,151521288u,134809864u,168364297u,151652873u,185207306u,168495882u,202050315u,185338891u,218893324u,202181900u,235736333u,219024909u,252579342u,269355792u,219156239u,286199312u,269488655u,336531217u,286330897u,303108625u,303173906u,319951634u,320016915u,336794643u,336859924u,353637652u,353702933u,370480661u,370545942u,387323670u,387388951u,404166679u,404231960u,421009688u,421074969u,437852697u,437917978u,454695706u,454760987u,471538715u,471603996u,488381724u,488447005u,505224733u,505290014u,455089950u,522133534u,505421088u,572465439u,522264608u,539042847u,572596513u,555885089u,589439522u,572728098u,606282531u,589571107u,623125540u,606414116u,639968549u,623257125u,656811558u,640100134u,673654567u,656943143u,690497576u,673786152u,707340585u,690629161u,724183594u,707472170u,741026603u,724315179u,757869612u,741158188u,774712621u,758001197u,791555630u,808332080u,758132527u,825175600u,808464943u,875507505u,825307185u,842084913u,842150194u,858927922u,858993203u,875770931u,875836212u,892613940u,892679221u,909456949u,909522230u,926299958u,926365239u,943142967u,943208248u,959985976u,960051257u,976828985u,976894266u,993671994u,993737275u,1010515003u,1010580284u,1027358012u,1027423293u,1044201021u,1044266302u,1061044030u,1061109311u);

uint dvojica5(uint c) { return (T5[c >> 1] >> ((c & 1u) * 16u)) & 0xffffu; }
uint dvojica6(uint c) { return (T6[c >> 1] >> ((c & 1u) * 16u)) & 0xffffu; }

vec3 rozbal(uint c) {
	uint r = (c >> 11) & 31u, g = (c >> 5) & 63u, b = c & 31u;
	return vec3(float((r << 3) | (r >> 2)), float((g << 2) | (g >> 4)), float((b << 3) | (b >> 2)));
}

uint zabal(vec3 c) {
	uvec3 q = uvec3(clamp(c, 0.0, 255.0) * vec3(31.0, 63.0, 31.0) / 255.0 + 0.5);
	return (q.r << 11) | (q.g << 5) | q.b;
}

// indexy a chyba pre dané konce; chyba je vážená podľa citlivosti oka
float vyhodnot(vec3 c[16], uint c0, uint c1, out uint idx) {
	const vec3 VAHA = vec3(0.35, 0.5, 0.15);
	vec3 a = rozbal(c0), b = rozbal(c1);
	vec3 pal[4];
	pal[0] = a; pal[1] = b;
	pal[2] = floor((2.0 * a + b) / 3.0); pal[3] = floor((a + 2.0 * b) / 3.0);
	float spolu = 0.0;
	idx = 0u;
	for (int i = 0; i < 16; i++) {
		float naj = 1e30; uint k = 0u;
		for (uint j = 0u; j < 4u; j++) {
			vec3 d = c[i] - pal[j];
			float e = dot(d * d, VAHA);
			if (e < naj) { naj = e; k = j; }
		}
		spolu += naj;
		idx |= k << (uint(i) * 2u);
	}
	return spolu;
}

uvec2 bc1(vec3 c[16]) {
	vec3 mn = c[0], mx = c[0], str = vec3(0.0);
	for (int i = 0; i < 16; i++) { mn = min(mn, c[i]); mx = max(mx, c[i]); str += c[i]; }
	str /= 16.0;
	uint c0, c1, idx;
	if (all(lessThan(mx - mn, vec3(1.5)))) {
		// jednofarebný blok: všetko je na 1/3 medzi dvoma koncami, tak sa farba trafí najpresnejšie
		uvec3 s = uvec3(str + 0.5);
		uint r = dvojica5(s.r), g = dvojica6(s.g), b = dvojica5(s.b);
		c0 = ((r & 255u) << 11) | ((g & 255u) << 5) | (b & 255u);
		c1 = ((r >> 8) << 11) | ((g >> 8) << 5) | (b >> 8);
		idx = 0xaaaaaaaau;
	} else {
		// hlavný smer farieb v bloku
		float xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
		for (int i = 0; i < 16; i++) {
			vec3 d = c[i] - str;
			xx += d.x * d.x; xy += d.x * d.y; xz += d.x * d.z; yy += d.y * d.y; yz += d.y * d.z; zz += d.z * d.z;
		}
		vec3 v = mx - mn;
		if (xy < 0.0 && yy >= xx) v.x = -v.x; else if (xy < 0.0) v.y = -v.y;
		if ((yy >= xx ? yz : xz) < 0.0) v.z = -v.z;
		for (int i = 0; i < 8; i++) {
			v = vec3(xx * v.x + xy * v.y + xz * v.z, xy * v.x + yy * v.y + yz * v.z, xz * v.x + yz * v.y + zz * v.z);
			float m = max(max(abs(v.x), abs(v.y)), abs(v.z));
			if (m < 1e-6) { v = vec3(0.35, 0.5, 0.15); break; }
			v /= m;
		}
		v = normalize(v);
		float t0 = 1e30, t1 = -1e30;
		for (int i = 0; i < 16; i++) { float t = dot(c[i] - str, v); t0 = min(t0, t); t1 = max(t1, t); }
		c0 = zabal(str + v * t1);
		c1 = zabal(str + v * t0);
		float ch = vyhodnot(c, c0, c1, idx);
		// ten istý smer s koncami trochu dnu – pri väčšine blokov presnejšie
		float dnu = (t1 - t0) / 16.0;
		uint d0 = zabal(str + v * (t1 - dnu)), d1 = zabal(str + v * (t0 + dnu)), didx;
		float dch = vyhodnot(c, d0, d1, didx);
		if (dch < ch) { ch = dch; c0 = d0; c1 = d1; idx = didx; }
		// spresnenie koncov metódou najmenších štvorcov
		for (int kolo = 0; kolo < 4; kolo++) {
			float aa = 0.0, ab = 0.0, bb = 0.0; vec3 ax = vec3(0.0), bx = vec3(0.0);
			for (int i = 0; i < 16; i++) {
				uint k = (idx >> (uint(i) * 2u)) & 3u;
				float a = k == 0u ? 1.0 : (k == 1u ? 0.0 : (k == 2u ? 2.0 / 3.0 : 1.0 / 3.0)), b = 1.0 - a;
				aa += a * a; ab += a * b; bb += b * b; ax += a * c[i]; bx += b * c[i];
			}
			float det = aa * bb - ab * ab;
			if (abs(det) < 1e-4) break;
			uint n0 = zabal((ax * bb - bx * ab) / det), n1 = zabal((bx * aa - ax * ab) / det), nidx;
			if (n0 == c0 && n1 == c1) break;
			float nch = vyhodnot(c, n0, n1, nidx);
			if (nch >= ch) break;
			ch = nch; c0 = n0; c1 = n1; idx = nidx;
		}
	}
	// štvorfarebný režim chce prvý koniec väčší
	if (c0 < c1) { uint x = c0; c0 = c1; c1 = x; idx ^= 0x55555555u; }
	else if (c0 == c1) idx = 0u;
	return uvec2(c0 | (c1 << 16), idx);
}

uvec2 bc4(float v[16]) {
	float mn = v[0], mx = v[0];
	for (int i = 1; i < 16; i++) { mn = min(mn, v[i]); mx = max(mx, v[i]); }
	uint a0 = uint(mx + 0.5), a1 = uint(mn + 0.5);
	uvec2 o = uvec2(a0 | (a1 << 8), 0u);
	if (a0 == a1) return o;
	float f = 7.0 / float(a0 - a1);
	for (int i = 0; i < 16; i++) {
		uint k = uint(clamp((float(a0) - v[i]) * f + 0.5, 0.0, 7.0));
		uint idx = k == 0u ? 0u : (k == 7u ? 1u : k + 1u);
		uint kde = 16u + 3u * uint(i);
		if (kde < 32u) { o.x |= idx << kde; if (kde > 29u) o.y |= idx >> (32u - kde); }
		else o.y |= idx << (kde - 32u);
	}
	return o;
}

void main() {
	uvec2 b = gl_GlobalInvocationID.xy;
	if (b.x >= p.bw || b.y >= p.bh) return;
	vec3 c[16]; float r[16]; float g[16]; float a[16];
	for (uint i = 0u; i < 16u; i++) {
		uint x = min(b.x * 4u + (i & 3u), p.w - 1u), y = min(b.y * 4u + (i >> 2), p.h - 1u);
		vec4 q = floor(unpackUnorm4x8(px[p.od + y * p.w + x]) * 255.0 + 0.5);
		c[i] = q.rgb; r[i] = q.r; g[i] = q.g; a[i] = q.a;
	}
	uint n = b.y * p.bw + b.x;
	if (p.druh == 0u) {
		uvec2 o = bc1(c); uint k = p.kam + n * 2u;
		von[k] = o.x; von[k + 1u] = o.y;
	} else if (p.druh == 1u) {
		uvec2 oa = bc4(a), o = bc1(c); uint k = p.kam + n * 4u;
		von[k] = oa.x; von[k + 1u] = oa.y; von[k + 2u] = o.x; von[k + 3u] = o.y;
	} else if (p.druh == 2u) {
		uvec2 o = bc4(r); uint k = p.kam + n * 2u;
		von[k] = o.x; von[k + 1u] = o.y;
	} else {
		uvec2 o = bc4(r), q = bc4(g); uint k = p.kam + n * 4u;
		von[k] = o.x; von[k + 1u] = o.y; von[k + 2u] = q.x; von[k + 3u] = q.y;
	}
}
