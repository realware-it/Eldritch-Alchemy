shader_type canvas_item;
render_mode blend_mix;

uniform bool selected = false;
uniform vec4 outline_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform float thickness = 3.5;
uniform float glow_radius = 9.0;
uniform float pulse_speed = 2.2;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);

    // Small, restrained glints on the machine artwork; no full-surface tint.
    vec2 sparkle_grid = UV * vec2(17.0, 23.0);
    vec2 cell = floor(sparkle_grid);
    vec2 local_uv = fract(sparkle_grid) - vec2(0.5);
    float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
    float twinkle = 0.5 + 0.5 * sin(TIME * (2.0 + seed * 2.0) + seed * 31.0);
    float sparkle = (1.0 - smoothstep(0.025, 0.075, length(local_uv)))
        * step(0.992, seed) * twinkle * base.a;
    vec3 surface_rgb = base.rgb + vec3(0.55, 0.72, 0.68) * sparkle * 0.42;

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

    // The same soft selection glow is applied to every machine.
    float selected_glow = selected
        ? (rim * 0.82 + soft_glow * 0.42) * pulse
        : 0.0;
    vec3 glow_rgb = outline_color.rgb;
    COLOR = vec4(mix(glow_rgb, surface_rgb, base.a), max(base.a, selected_glow));
}
