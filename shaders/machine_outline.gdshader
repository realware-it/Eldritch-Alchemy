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
uniform int effect_type = 0;

float rising_bubble(vec2 uv, float x, float phase, float radius) {
    float travel = fract(TIME * 0.13 + phase);
    float y = 0.82 - travel * 0.62;
    float wobble_x = x + sin(TIME * 1.8 + phase * 9.0) * 0.018;
    float d = distance(uv, vec2(wobble_x, y));
    float ring = 1.0 - smoothstep(radius * 0.55, radius, abs(d - radius));
    float highlight = 1.0 - smoothstep(radius * 0.08, radius * 0.38, distance(uv, vec2(wobble_x - radius * 0.28, y - radius * 0.28)));
    return max(ring * 0.72, highlight * 0.5);
}

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    float pulse = 0.78 + 0.22 * sin(TIME * pulse_speed);
    vec3 tinted = mix(base.rgb, activity_color.rgb, clamp(activity * 0.16 + completion * 0.32, 0.0, 0.48));
    float idle_glow = 0.055 + 0.035 * pulse;
    vec3 powered_color = mix(tinted, activity_color.rgb, idle_glow * base.a);
    float sweep_y = 0.22 + fract(TIME * 0.075) * 0.58;
    float energy_sweep = exp(-pow((UV.y - sweep_y) * 34.0, 2.0)) * base.a;
    powered_color += activity_color.rgb * energy_sweep * 0.10;
    float bubbles = 0.0;
    if (effect_type == 1) {
        bubbles += rising_bubble(UV, 0.39, 0.02, 0.025);
        bubbles += rising_bubble(UV, 0.53, 0.31, 0.019);
        bubbles += rising_bubble(UV, 0.64, 0.57, 0.022);
        bubbles += rising_bubble(UV, 0.46, 0.76, 0.014);
    } else if (effect_type == 3) {
        bubbles += rising_bubble(UV, 0.43, 0.16, 0.018);
        bubbles += rising_bubble(UV, 0.59, 0.55, 0.015);
    }
    powered_color += activity_color.rgb * bubbles * base.a * 0.75;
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
    vec3 final_rgb = mix(glow_color, powered_color, base.a);
    COLOR = vec4(final_rgb, max(base.a, effect_alpha));
}
