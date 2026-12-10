shader_type sky;

// Color Palettes for the layers
uniform vec4 base_color : source_color = vec4(0.01, 0.03, 0.08, 1.0);
uniform vec4 cloud_layer_1_color : source_color = vec4(0.08, 0.25, 0.45, 1.0);
uniform vec4 cloud_layer_2_color : source_color = vec4(0.55, 0.2, 0.35, 1.0);
uniform vec4 horizon_glow_color : source_color = vec4(0.8, 0.4, 0.2, 1.0);

// Independent movement controls for each layer
uniform float speed_layer_1 : hint_range(-0.4, 0.4) = 0.015;   // Rotates clockwise slowly
uniform float speed_layer_2 : hint_range(-0.4, 0.4) = -0.02;  // Rotates counter-clockwise
uniform float scale_layer_1 : hint_range(0.5, 10.0) = 2.5;
uniform float scale_layer_2 : hint_range(0.5, 10.0) = 5.0;

// Fast pseudo-random hash
float hash(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Lightweight 2D smooth noise
float noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 2D Rotation matrix function for independent layer spinning
vec2 rotate(vec2 uv, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c)) * uv;
}

void sky() {
	vec3 dir = EYEDIR;
	
	// Project 3D view direction onto a panoramic horizon coordinate system
	vec2 uv = dir.xz / (abs(dir.y) + 0.3);
	
	// Independent time steps for each layer
	float t1 = TIME * speed_layer_1;
	float t2 = TIME * speed_layer_2;
	
	// --- LAYER 1: Deep Background Clouds (Rotates clockwise with scale 1) ---
	vec2 uv1 = rotate(uv * scale_layer_1, t1) + vec2(t1 * 0.2, 0.0);
	float n1 = noise(uv1);
	// Add secondary octave for texture detail
	n1 += noise(uv1 * 2.0 - t1 * 0.5) * 0.5;
	n1 /= 1.5;

	// --- LAYER 2: Overlay Foreground Clouds (Rotates counter-clockwise, different offset seed) ---
	vec2 uv2 = rotate(uv * scale_layer_2 + vec2(43.12, 17.89), t2) + vec2(0.0, t2 * 0.3);
	float n2 = noise(uv2);
	n2 += noise(uv2 * 2.0 + t2 * 0.2) * 0.5;
	n2 /= 1.5;
	
	// Vertical gradient fading (richer at the zenith, darker/thinner at the horizon)
	float height_fade = clamp(dir.y * 0.6 + 0.4, 0.0, 1.0);
	
	// --- BLENDING LAYERS (Covering effect) ---
	vec3 final_color = base_color.rgb;
	
	// Blend first layer over base
	vec3 layer1_mix = mix(final_color, cloud_layer_1_color.rgb, n1 * height_fade);
	
	// Blend second layer over the first (creates the shifting overlay look)
	final_color = mix(layer1_mix, cloud_layer_2_color.rgb, n2 * height_fade * 0.75);
	
	// Atmospheric horizon sunset/glow band
	float horizon_band = pow(1.0 - abs(dir.y), 4.0);
	final_color += horizon_glow_color.rgb * horizon_band * 0.5;
	
	COLOR = final_color;
}