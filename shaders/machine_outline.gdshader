shader_type canvas_item;
render_mode blend_mix;

uniform bool selected = false;
uniform float activity = 0.0;
uniform float completion = 0.0;
uniform int effect_type = 0;
uniform vec4 outline_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform vec4 activity_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform float thickness = 3.5;
uniform float glow_radius = 9.0;
uniform float pulse_speed = 2.2;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);

    vec2 sparkle_grid = UV * vec2(17.0, 23.0);
    vec2 cell = floor(sparkle_grid);
    vec2 local_uv = fract(sparkle_grid) - vec2(0.5);
    float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
    float twinkle = 0.5 + 0.5 * sin(TIME * (2.0 + seed * 2.0) + seed * 31.0);
    float sparkle = (1.0 - smoothstep(0.025, 0.075, length(local_uv)))
        * step(0.992, seed) * twinkle * base.a;
    vec3 surface_rgb = base.rgb + vec3(0.55, 0.72, 0.68) * sparkle * 0.42;

    float animated = 0.0;
    if (activity > 0.5) {
        if (effect_type == 1) {
            animated = 0.10 + 0.10 * (0.5 + 0.5 * sin(TIME * 2.4));
        } else if (effect_type == 2) {
            float scan = fract(UV.y * 5.0 - TIME * 0.42);
            animated = (1.0 - smoothstep(0.0, 0.12, abs(scan - 0.5))) * 0.22;
        } else if (effect_type == 3) {
            float bubbles = sin(UV.y * 35.0 - TIME * 3.0 + sin(UV.x * 18.0) * 2.0);
            animated = max(bubbles, 0.0) * 0.13;
        } else if (effect_type == 4) {
            float rune = sin(UV.x * 38.0 + TIME * 1.7) * cos(UV.y * 31.0 - TIME * 1.2);
            animated = smoothstep(0.65, 0.95, rune) * 0.28;
        }
    }
    float completion_glint = clamp(completion, 0.0, 1.0) * (0.18 + 0.18 * pulse);
    surface_rgb += activity_color.rgb * (animated + completion_glint) * base.a;

    float edge = 0.0;
    float halo = 0.0;
    for (int i = 0; i < 16; i++) {
        float angle = float(i) * 6.2831853 / 16.0;
        vec2 direction = vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE;
        edge = max(edge, texture(TEXTURE, UV + direction * thickness).a);
        halo = max(halo, texture(TEXTURE, UV + direction * glow_radius).a);
    }
    float transparent_pixel = 1.0 - smoothstep(0.05, 0.3, base.a);
    float rim = transparent_pixel * smoothstep(0.08, 0.45, edge);
    float soft_glow = transparent_pixel * smoothstep(0.05, 0.5, halo) * (1.0 - rim);
    float selected_glow = selected ? (rim * 0.82 + soft_glow * 0.42) * pulse : 0.0;
    vec3 glow_rgb = outline_color.rgb;
    COLOR = vec4(mix(glow_rgb, surface_rgb, base.a), max(base.a, selected_glow));
}
