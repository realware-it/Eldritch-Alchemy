shader_type canvas_item;
render_mode blend_mix;

uniform bool selected = false;
uniform vec4 outline_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform float thickness = 3.5;
uniform float glow_radius = 9.0;
uniform float pulse_speed = 2.2;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    if (!selected) {
        COLOR = base;
    } else {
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
        float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed);
        float effect_alpha = clamp((rim * 0.95 + soft_glow * 0.30) * pulse, 0.0, 1.0);
        COLOR = vec4(mix(outline_color.rgb, base.rgb, base.a), max(base.a, effect_alpha));
    }
}