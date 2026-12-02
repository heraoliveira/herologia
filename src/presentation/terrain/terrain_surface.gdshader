// Chão procedural (ADR 0014, docs/ARTE.md).
// Desenha grama, terra e pedra a partir do material de cada célula do TerrainMap,
// com ruído no espaço do mundo: sem grade aparente, quantizado em paletas por material.
// Roda na resolução-base (640 × 360): cada fragmento é um pixel de arte.
shader_type canvas_item;

// Material por célula no canal R (0 grama, 1 grama com flores, 2 terra, 3 pedra).
uniform sampler2D cell_map : filter_nearest;
uniform vec2 map_size = vec2(26.0, 26.0);
// Quantos pixels a superfície está acima do chão (topo do platô, rampas).
uniform float height_offset = 0.0;
// Nos blocos do terreno elevado, só os pixels marcados (magenta = topo, ciano = rampa) viram chão.
uniform bool use_markers = false;
uniform float ramp_offset = 8.0;
// Clareia o topo do platô (tons a mais na paleta) para ele se destacar do chão de baixo.
uniform float top_tone_bias = 0.7;

const vec3 GRASS[6] = vec3[](
	vec3(0.110, 0.227, 0.212), vec3(0.157, 0.329, 0.212), vec3(0.239, 0.447, 0.204),
	vec3(0.345, 0.557, 0.204), vec3(0.494, 0.667, 0.235), vec3(0.682, 0.776, 0.318));
const vec3 DIRT[5] = vec3[](
	vec3(0.290, 0.196, 0.157), vec3(0.416, 0.286, 0.196), vec3(0.541, 0.384, 0.247),
	vec3(0.659, 0.494, 0.318), vec3(0.757, 0.612, 0.408));
const vec3 STONE[5] = vec3[](
	vec3(0.216, 0.220, 0.267), vec3(0.314, 0.322, 0.361), vec3(0.427, 0.427, 0.459),
	vec3(0.553, 0.545, 0.553), vec3(0.682, 0.667, 0.651));
const vec3 FLOWERS[4] = vec3[](
	vec3(0.918, 0.384, 0.345), vec3(0.957, 0.820, 0.396), vec3(0.937, 0.933, 0.886), vec3(0.690, 0.506, 0.878));

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		value += amplitude * value_noise(p);
		p = p * 2.03 + vec2(11.7, 5.3);
		amplitude *= 0.5;
	}
	return value;
}

// Coordenadas no plano do chão: desfaz o achatamento 2:1 para manchas e tufos ficarem redondos no chão.
vec2 plane(vec2 px) {
	return vec2(px.x, px.y * 2.0);
}

vec2 to_cell(vec2 p) {
	float d = p.x / 16.0;
	float s = p.y / 8.0;
	return vec2((s + d) * 0.5, (s - d) * 0.5);
}

int material_at(vec2 px) {
	vec2 warp = vec2(fbm(plane(px) * 0.03), fbm(plane(px) * 0.03 + vec2(31.7, 17.3))) - 0.5;
	vec2 cell = floor(to_cell(px + 0.5) + warp * 0.45 + 0.5);
	if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= map_size.x || cell.y >= map_size.y) {
		return -1;
	}
	return int(texelFetch(cell_map, ivec2(cell), 0).r * 255.0 + 0.5);
}

// Nível da célula sob o pixel (canal G), sem deformação de borda; -1 fora do mapa.
float level_at(vec2 px) {
	vec2 cell = floor(to_cell(px + 0.5) + 0.5);
	if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= map_size.x || cell.y >= map_size.y) {
		return -1.0;
	}
	return floor(texelFetch(cell_map, ivec2(cell), 0).g * 255.0 + 0.5);
}

// Tufos: aglomerados redondos no chão. Devolve +1 no topo iluminado, -1 na sombra logo abaixo.
float tuft(vec2 px, float scale, float radius) {
	vec2 g = plane(px) / scale;
	vec2 base = floor(g);
	float best = 10.0;
	vec2 best_vector = vec2(0.0);
	vec2 best_cell = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = base + vec2(float(x), float(y));
			vec2 to_center = cell + 0.15 + hash22(cell) * 0.7 - g;
			float distance = length(to_center);
			if (distance < best) {
				best = distance;
				best_vector = to_center;
				best_cell = cell;
			}
		}
	}
	// Só parte das células tem tufo: aglomerados soltos, não um padrão regular.
	if (hash12(best_cell + 3.0) < 0.5) {
		return 0.0;
	}
	float r = radius * (0.8 + 0.4 * hash12(best_cell + 7.0));
	if (best < r) {
		return best_vector.y > r * 0.25 ? 1.0 : 0.0;
	}
	if (best < r + 0.16 && best_vector.y < -r * 0.2) {
		return -1.0;
	}
	return 0.0;
}

vec3 grass_color(vec2 px, float flower_density, float bias) {
	float patch = fbm(plane(px) * 0.012);
	float tone = 2.0 + bias;
	if (patch > 0.58) tone += 1.0;
	if (patch < 0.40) tone -= 1.0;
	tone += tuft(px, 11.0, 0.36);
	float grain = hash12(px);
	if (grain < 0.015) tone += 1.0;
	if (grain > 0.99) tone -= 1.0;
	float detail = hash12(floor(px) + 19.0);
	if (detail < flower_density && patch > 0.45) {
		return FLOWERS[int(hash12(px + 5.0) * 4.0)];
	}
	if (hash12(px - vec2(0.0, 1.0) + 19.0) < flower_density && patch > 0.45) {
		return GRASS[0];
	}
	if (detail > 0.9985) {
		return STONE[4];
	}
	return GRASS[int(clamp(round(tone), 0.0, 5.0))];
}

vec3 dirt_color(vec2 px) {
	float patch = fbm(plane(px) * 0.03);
	float tone = patch > 0.55 ? 3.0 : (patch < 0.42 ? 1.0 : 2.0);
	tone += 0.6 * tuft(px, 6.0, 0.22);
	float grain = hash12(px + 3.0);
	if (grain < 0.04) tone += 1.0;
	if (grain > 0.965) tone -= 1.0;
	// Borda: a grama acima projeta sombra sobre a terra.
	if (material_at(px + vec2(0.0, -2.0)) < 2 || material_at(px + vec2(0.0, -1.0)) < 2) tone -= 1.5;
	return DIRT[int(clamp(round(tone), 0.0, 4.0))];
}

vec3 stone_color(vec2 px) {
	vec2 g = plane(px) / 7.0;
	vec2 base = floor(g);
	float f1 = 10.0;
	float f2 = 10.0;
	vec2 nearest = vec2(0.0);
	vec2 nearest_vector = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = base + vec2(float(x), float(y));
			vec2 v = cell + hash22(cell) - g;
			float d = length(v);
			if (d < f1) { f2 = f1; f1 = d; nearest = cell; nearest_vector = v; }
			else if (d < f2) { f2 = d; }
		}
	}
	if (f2 - f1 < 0.1) return STONE[0];
	float tone = 2.0 + floor(hash12(nearest) * 2.0 - 0.5);
	if (nearest_vector.y > 0.18 && nearest_vector.x > 0.0) tone += 1.0;
	if (nearest_vector.y < -0.2) tone -= 1.0;
	return STONE[int(clamp(tone, 0.0, 4.0))];
}

vec3 surface_color(vec2 px, int material, float bias) {
	if (material == 2) return dirt_color(px);
	if (material == 3) return stone_color(px);
	vec3 color = grass_color(px, material == 1 ? 0.012 : 0.0025, bias);
	// Franja: grama logo acima da terra ganha pontas escuras caindo sobre a borda.
	if (material_at(px + vec2(0.0, 1.0)) == 2 && hash12(px + 11.0) < 0.55) color = GRASS[1];
	return color;
}

void fragment() {
	vec2 px = floor(world_pos);
	if (use_markers) {
		vec4 texel = texture(TEXTURE, UV);
		bool top = texel.r > 0.9 && texel.g < 0.1 && texel.b > 0.9;
		bool ramp = texel.r < 0.1 && texel.g > 0.9 && texel.b > 0.9;
		if (top || ramp) {
			vec2 ground = px + vec2(0.0, top ? height_offset : ramp_offset);
			int material = ramp ? 2 : max(material_at(ground), 0);
			vec3 color = surface_color(ground, material, top ? top_tone_bias : 0.0);
			if (top && material < 2) {
				// Aresta de trás do platô: um fio de luz onde o topo acaba.
				// Calculado no mundo, não no atlas: as bordas entre blocos vizinhos não contam.
				float level = level_at(ground);
				if (level_at(ground - vec2(0.0, 1.0)) < level) color = GRASS[5];
				else if (level_at(ground - vec2(0.0, 2.0)) < level) color = GRASS[4];
			}
			COLOR = vec4(color, 1.0);
		} else {
			COLOR = texel;
		}
	} else {
		vec2 ground = px + vec2(0.0, height_offset);
		int material = material_at(ground);
		if (material < 0) {
			COLOR = vec4(0.0);
		} else {
			vec3 color = surface_color(ground, material, 0.0);
			// Sombra do terreno mais alto, projetada para baixo e para a direita (luz do alto à esquerda).
			float here = level_at(ground);
			if (level_at(ground + vec2(-12.0, -8.0)) > here || level_at(ground + vec2(-4.0, -12.0)) > here) {
				color *= 0.72;
			}
			COLOR = vec4(color, 1.0);
		}
	}
}
