shader_type canvas_item;
render_mode blend_mix;

uniform bool selected = false;
uniform vec4 outline_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform float thickness = 3.5;
uniform float glow_radius = 9.0;
uniform float pulse_speed = 2.2;
uniform float activity = 0.0;
uniform vec4 activity_color : source_color = vec4(0.25, 0.9, 0.65, 1.0);
uniform float completion = 0.0;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed);
    vec3 tinted = mix(base.rgb, activity_color.rgb, clamp(activity * 0.16 + completion * 0.32, 0.0, 0.48));

    if (!selected && activity <= 0.001 && completion <= 0.001) {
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
        float selected_pulse = selected ? pulse : 1.0;
        float selected_glow = selected ? rim * 0.95 * selected_pulse + soft_glow * 0.30 * selected_pulse : 0.0;
        float active_glow = soft_glow * activity * (0.32 + 0.16 * pulse);
        float completion_glow = soft_glow * completion * 0.95;
        float effect_alpha = clamp(selected_glow + active_glow + completion_glow, 0.0, 1.0);
        vec3 glow_color = activity_color.rgb;
        if (selected) {
            glow_color = mix(activity_color.rgb, outline_color.rgb, 0.65);
        }
        COLOR = vec4(mix(glow_color, tinted, base.a), max(base.a, effect_alpha));
    }
}
