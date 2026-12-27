// Schnee im Winter (seit dem 22.12.2026, .scratch/winter; Wunsch der Entwicklerin: dicke Schneedecke wie im Wintermärchen).
// Für storybook.gdshaderinc (Häuser, Möbel, Pflanzen, Straßenmöbel) und storybook_ground (Straße, Gehwege, Treppen).
//
// Schnee liegt, wo eine Fläche nach oben zeigt (snow_slope) und nichts Festes darüber ist. Das weiß die Schnee-Höhenkarte
// (SnowMap, einmal von oben aufgenommen): je Stelle die Höhe der obersten festen Fläche (r) und dieselbe mit etwas Reichweite
// unter Kanten (g: so kommen Fensterbänke unter der Traufe auch zu Schnee). Nie in Innenräumen (season_inside). Außerhalb der
// Karte (ferne Landschaft) liegt Schnee auf allem, was nach oben zeigt. Spuren (snow_trail_map, gleiche Fläche wie die Karte):
// r = Fahrspuren der Autos, g = festgetretene Wege. Werte: GameConfig.snow_* (SnowMap setzt sie), snow_cover setzt Season.
// Kann mehrfach eingebunden werden (Schutz unten).
#ifndef SNOW_INC
#define SNOW_INC
#include "res://assets/shaders/season.gdshaderinc"

global uniform float snow_cover;
global uniform sampler2D snow_height_map : filter_linear, repeat_disable;
global uniform sampler2D snow_trail_map : filter_linear, repeat_disable;
// Lage der Karten in der Welt: x, z (Ecke), Breite, Tiefe in m (Breite 0 = noch keine Karte)
global uniform vec4 snow_map_rect;
// Höhen in der Karte: y bei 0 und Spanne bis 1 (m)
global uniform vec2 snow_map_heights;
global uniform vec4 snow_color : source_color;
// Ab welcher Neigung (y der Flächen-Normalen) Schnee liegen bleibt: von – bis (weich)
global uniform vec2 snow_slope;
// Glitzern in der Sonne (0 = keins); Richtung zur Sonne und ihre Stärke setzt DayCycle (sun_glint, auch für den Bach)
global uniform float snow_sparkle;
global uniform vec4 sun_glint;
// Wie fest getreten der Schnee auf den Wegen ist (0 = gar nicht … 1 = ganz; GameConfig.snow_trodden)
global uniform float snow_trodden;
// Wie weit Schnee unter Kanten weht (GameConfig.snow_reach: kurz, weit, je Meter Höhe, Mindesthöhe für weit)
global uniform vec4 snow_reach;
// Frost (0–1, setzt Weather: an klaren Wintermorgen am stärksten) – dann glitzert der Schnee mehr
global uniform float weather_frost;

float snow_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 snow_hash3(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	p3 += dot(p3, p3.yxz + 33.33);
	return fract((p3.xxy + p3.yzz) * p3.zyx);
}

float snow_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(snow_hash(i), snow_hash(i + vec2(1.0, 0.0)), f.x),
		mix(snow_hash(i + vec2(0.0, 1.0)), snow_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Stelle in den Karten (0–1; außerhalb < 0 oder > 1)
vec2 snow_map_uv(vec3 wpos) {
	return (wpos.xz - snow_map_rect.xy) / snow_map_rect.zw;
}

bool snow_in_map(vec2 uv) {
	return snow_map_rect.z > 0.0 && uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0;
}

// Ist über dieser Stelle frei (1), oder liegt etwas Festes darüber (0)? Außerhalb der Karte immer frei.
// Karte: r = Höhe der obersten Fläche, g = die niedrigste oberste Fläche im Umkreis der kurzen Reichweite, b = der weiten
// (snow_reach). Unter einer Kante weht schräger Schnee noch etwas hinein – je höher das Dach über der Stelle, desto weiter.
float snow_open(vec3 wpos) {
	vec2 uv = snow_map_uv(wpos);
	if (!snow_in_map(uv)) {
		return 1.0;
	}
	vec3 m = snow_map_heights.x + texture(snow_height_map, uv).rgb * snow_map_heights.y;
	float open = smoothstep(-0.08, -0.025, wpos.y - m.r);
	// so weit (m) weht Schnee unter das, was über der Stelle liegt
	float drift = max(m.r - wpos.y, 0.0) * snow_reach.z;
	float near = smoothstep(-0.08, -0.025, wpos.y - m.g) * smoothstep(0.5, 1.0, drift / snow_reach.x);
	float far = smoothstep(-0.08, -0.025, wpos.y - m.b) * smoothstep(0.5, 1.0, drift / snow_reach.y)
		* smoothstep(snow_reach.w - 0.5, snow_reach.w, m.r - wpos.y);
	return max(open, max(near, far));
}

// Spuren an der Stelle: x = Fahrspur (0–1), y = festgetreten (0–1).
vec2 snow_trails(vec3 wpos) {
	vec2 uv = snow_map_uv(wpos);
	if (!snow_in_map(uv)) {
		return vec2(0.0);
	}
	return texture(snow_trail_map, uv).rg;
}

// Wie viel Schnee liegt hier (0–1)? wnormal = Flächen-Normale in der Welt (ohne Relief). open = snow_open (oder 1, wenn die
// Karte nicht gilt, z. B. bei Dingen, die sich bewegen). Am Rand der Schneefläche unruhig wie gewachsen; liegt weniger Schnee
// (beim Umschalten der Jahreszeit), bleiben zuerst Flecken frei, statt dass alles grau durchscheint.
float snow_amount(vec3 wpos, vec3 wnormal, float open) {
	if (snow_cover <= 0.001 || open <= 0.0) {
		return 0.0;
	}
	float edge = snow_noise(wpos.xz * 2.3 + vec2(wpos.y * 1.7)) * 0.6 + snow_noise(wpos.xz * 9.0 - vec2(wpos.y * 3.1)) * 0.4;
	float up = smoothstep(snow_slope.x, snow_slope.y, wnormal.y + (edge - 0.5) * 0.3);
	if (up <= 0.0) {
		return 0.0;
	}
	float patches = smoothstep(edge * 0.8, edge * 0.8 + 0.2, snow_cover);
	return up * open * patches;
}

// Farbe des Schnees: weich und ganz leicht wolkig, aus der Nähe feine Körnung (px = Größe eines Bildpunkts in m).
vec3 snow_albedo(vec3 wpos, float px) {
	float cloud = snow_noise(wpos.xz * 0.55 + vec2(3.0)) * 0.6 + snow_noise(wpos.xz * 2.4 + vec2(wpos.y)) * 0.4;
	vec3 c = snow_color.rgb * mix(0.95, 1.02, cloud);
	float near = 1.0 - smoothstep(0.004, 0.016, px);
	c *= 1.0 - 0.045 * snow_noise(wpos.xz * 46.0 + vec2(wpos.y * 13.0)) * near;
	return c;
}

// Wie snow_noise, aber nur die Steigung (Ableitung nach x und y) – gleich mitgerechnet statt aus Nachbarwerten (spart Arbeit).
vec2 snow_noise_slope(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = snow_hash(i);
	float b = snow_hash(i + vec2(1.0, 0.0));
	float c = snow_hash(i + vec2(0.0, 1.0));
	float d = snow_hash(i + vec2(1.0, 1.0));
	float k = a - b - c + d;
	return du * vec2(b - a + k * u.y, c - a + k * u.x);
}

// Sanfte Wellen der Schneedecke als Steigung (Höhe je m in x und z): große Wehen und kleine Buckel, nie ganz glatt.
vec2 snow_slope_xz(vec3 wpos) {
	return snow_noise_slope(wpos.xz * 0.45) * (0.45 * 0.09) + snow_noise_slope(wpos.xz * 1.9 + vec2(5.0)) * (1.9 * 0.012);
}

// Glitzern: winzige Eiskristalle blitzen auf, wenn die Sonne genau in sie hineinscheint – je nach Blickwinkel andere (nur aus der
// Nähe, nur bei Sonne). view_w = Richtung zur Kamera in der Welt.
float snow_glitter(vec3 wpos, vec3 view_w, float px) {
	if (snow_sparkle <= 0.0 || sun_glint.w <= 0.0) {
		return 0.0;
	}
	float near = 1.0 - smoothstep(0.003, 0.009, px);
	if (near <= 0.0) {
		return 0.0;
	}
	vec2 cell = floor(wpos.xz / 0.035 + vec2(wpos.y * 7.0));
	vec3 r = snow_hash3(cell);
	float frost = clamp(weather_frost, 0.0, 1.0);
	if (r.x > 0.22 + 0.14 * frost) {
		return 0.0;
	}
	vec3 facet = normalize(vec3(r.y - 0.5, 1.2, r.z - 0.5));
	vec3 half_v = normalize(normalize(sun_glint.xyz) + view_w);
	float flash = smoothstep(0.985, 0.998, dot(facet, half_v));
	return flash * near * snow_sparkle * (1.0 + 0.6 * frost) * clamp(sun_glint.w * 4.0, 0.0, 1.0);
}

#endif
