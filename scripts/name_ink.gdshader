shader_type canvas_item;
// Phase 67: colors the letters on nameplates and makes them wave. The same shader is used for the outline, so both
// move together. name_art.gd sets the values.
uniform vec4 inks[6];
uniform int ink_count = 2;
uniform bool across = false;
uniform float high = 0.0;
uniform float low = 1.0;
uniform float stretch = 260.0;
uniform float flow_by = 0.0;
uniform float wave = 0.0;
uniform float wave_by = 0.0;
uniform float shine_at = -1000.0;
varying vec2 spot;

void vertex() {
    spot = VERTEX;
    VERTEX.y += sin(spot.x / stretch * 16.0 - wave_by) * wave;
}

void fragment() {
    float part = across ? fract(spot.x / stretch - flow_by) * float(ink_count) : clamp((spot.y - high) / max(low - high, 1.0), 0.0, 1.0) * float(ink_count - 1);
    int first = int(floor(part));
    int second = across ? (first + 1) % ink_count : min(first + 1, ink_count - 1);
    vec3 ink = mix(inks[first % ink_count].rgb, inks[second].rgb, fract(part));
    float shine = 1.0 - smoothstep(0.0, stretch * 0.05, abs(spot.x + spot.y * 0.5 - shine_at));
    COLOR.rgb *= mix(ink, vec3(1.0), shine * 0.9);
}
