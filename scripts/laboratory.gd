extends Node2D

const TILE_W := 94.0
const TILE_H := 47.0
var machines: Array = []
var selected := ""
var sprite_nodes: Dictionary = {}
var sprite_home_positions: Dictionary = {}
var LAB_BACKGROUND: Texture2D
var background_sprite: Sprite2D
var SPRITES: Dictionary = {}
var sprite_base_scales: Dictionary = {}
var ambient_effects: Dictionary = {}
var activity_states: Dictionary = {}
var particle_texture: Texture2D
var animation_clock := 0.0
var summoning_ambient_active := false
# Final sprite heights in world pixels. Adjust each value independently to resize a machine.
const SPRITE_HEIGHTS := {
    "Reactor": 552.0,
    "SynthesisChamber": 307.5,
    "Summoner": 330.0
}

# Machine positions are defined centrally in main.gd.
func _machine_position(item: Dictionary) -> Vector2:
    return item.get("position", iso(item["cell"]))

func _ready() -> void:
    _load_machine_textures()
    _setup_background()
    queue_redraw()


func play_completion_burst(kind: String, tint: Color) -> void:
    if not sprite_nodes.has(kind):
        return
    var burst := CPUParticles2D.new()
    burst.name = "%sCompletionBurst" % kind
    burst.texture = _get_particle_texture()
    burst.one_shot = true
    burst.explosiveness = 0.92
    burst.amount = 42
    burst.lifetime = 0.85
    burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
    burst.emission_sphere_radius = 22.0
    burst.direction = Vector2(0.0, -1.0)
    burst.spread = 180.0
    burst.gravity = Vector2(0.0, 24.0)
    burst.initial_velocity_min = 48.0
    burst.initial_velocity_max = 118.0
    burst.scale_amount_min = 0.55
    burst.scale_amount_max = 1.45
    burst.color = tint
    burst.position = sprite_nodes[kind].position
    burst.z_index = 20
    add_child(burst)
    burst.finished.connect(burst.queue_free)
    burst.emitting = true

    var sprite: Sprite2D = sprite_nodes[kind]
    var base_scale: Vector2 = sprite_base_scales.get(kind, sprite.scale)
    var punch := create_tween()
    punch.tween_property(sprite, "scale", base_scale * 1.035, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    punch.tween_property(sprite, "scale", base_scale, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _get_particle_texture() -> Texture2D:
    if particle_texture != null:
        return particle_texture
    var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
    var center := Vector2(15.5, 15.5)
    for y in range(32):
        for x in range(32):
            var distance := center.distance_to(Vector2(x, y)) / 15.5
            var alpha := clampf(1.0 - distance, 0.0, 1.0)
            alpha = pow(alpha, 1.8)
            image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
    particle_texture = ImageTexture.create_from_image(image)
    return particle_texture


func _make_ambient_particles(kind: String, sprite: Sprite2D) -> CPUParticles2D:
    var particles := CPUParticles2D.new()
    particles.name = "%sAmbientParticles" % kind
    particles.texture = _get_particle_texture()
    particles.amount = 18 if kind == "Reactor" else 12
    particles.lifetime = 2.8 if kind == "Reactor" else 3.6
    particles.preprocess = 1.2
    particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    particles.emission_rect_extents = Vector2(34.0, 30.0) if kind == "Reactor" else Vector2(42.0, 38.0)
    particles.direction = Vector2(0.0, -1.0)
    particles.spread = 22.0 if kind != "Summoner" else 38.0
    particles.gravity = Vector2(0.0, -4.0)
    particles.initial_velocity_min = 5.0
    particles.initial_velocity_max = 15.0 if kind == "Reactor" else 10.0
    particles.scale_amount_min = 0.28
    particles.scale_amount_max = 0.72
    particles.color = Color("75e8d0") if kind == "Reactor" else (Color("c49aff") if kind == "Summoner" else Color("b58bea"))
    particles.z_index = 8

    particles.position = sprite.position + Vector2(0.0, 30.0 if kind == "Reactor" else 8.0)
    add_child(particles)
    return particles


func _setup_reactor_effects() -> void:
    for effect in ambient_effects.values():
        if is_instance_valid(effect):
            effect.queue_free()
    ambient_effects.clear()
    sprite_base_scales.clear()
    for kind_variant in sprite_nodes.keys():
        var kind := str(kind_variant)
        var sprite: Sprite2D = sprite_nodes[kind]
        sprite_base_scales[kind] = sprite.scale
        var particles := _make_ambient_particles(kind, sprite)
        ambient_effects[kind] = particles
        particles.emitting = kind == "Reactor" or kind == "Summoner"
        activity_states[kind] = {
            "active": kind == "Reactor",
            "color": Color("75e8d0") if kind == "Reactor" else Color("b58bea"),
            "completion": 0.0
        }


func set_reactor_life(active: bool) -> void:
    if ambient_effects.has("Reactor"):
        var particles: CPUParticles2D = ambient_effects["Reactor"]
        particles.emitting = active
    if activity_states.has("Reactor"):
        activity_states["Reactor"]["active"] = active

func _load_png_texture(path: String) -> Texture2D:
    # Direct PNG decoding avoids depending on generated .godot/imported files.
    var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
    if image == null or image.is_empty():
        push_warning("Unable to load PNG texture: " + path)
        return null
    return ImageTexture.create_from_image(image)


func _load_machine_textures() -> void:
    var paths := {
        "Reactor": "res://assets/lab/reactor.png",
        "SynthesisChamber": "res://assets/machines/synthesis_chamber.png",
        "Summoner": "res://assets/machines/summoner.png"
    }
    for kind in paths:
        var texture: Texture2D = _load_png_texture(str(paths[kind]))
        if texture == null:
            continue
        SPRITES[kind] = texture
    LAB_BACKGROUND = _load_png_texture("res://assets/lab/bg_reactor.png")


func _setup_background() -> void:
    background_sprite = Sprite2D.new()
    background_sprite.name = "LaboratoryBackground"
    background_sprite.texture = LAB_BACKGROUND
    if LAB_BACKGROUND == null:
        return
    background_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    background_sprite.centered = true
    background_sprite.position = Vector2.ZERO
    background_sprite.z_index = -100
    add_child(background_sprite)
    move_child(background_sprite, 0)
    _fit_background()


func _fit_background() -> void:
    if LAB_BACKGROUND == null or background_sprite == null:
        return
    # Preserve the source aspect ratio. Scale uniformly to cover the game
    # viewport; any excess is cropped by the viewport instead of stretching
    # the artwork or leaving empty bands around it.
    var visible_world_size := get_viewport_rect().size
    if visible_world_size.x <= 0.0 or visible_world_size.y <= 0.0:
        visible_world_size = Vector2(720.0, 440.0)
    var scale_x := visible_world_size.x / float(LAB_BACKGROUND.get_width())
    var scale_y := visible_world_size.y / float(LAB_BACKGROUND.get_height())
    var uniform_scale := maxf(scale_x, scale_y)
    background_sprite.scale = Vector2.ONE * uniform_scale
    # The laboratory Camera2D is centered at world origin (0, 0).
    # Keep the background centered on that same origin.
    background_sprite.position = Vector2.ZERO


func set_room_background(path: String) -> void:
    summoning_ambient_active = path.to_lower().contains("summon")
    queue_redraw()
    # Some room artworks are still being prepared. Check paths before loading:
    # Image.load_from_file() logs an engine error for a missing file.
    var selected_path := path
    if not FileAccess.file_exists(selected_path):
        selected_path = "res://assets/lab/bg_lab.png"
    if not FileAccess.file_exists(selected_path):
        push_warning("No available room background for: " + path)
        return
    var texture: Texture2D = _load_png_texture(selected_path)
    if texture == null:
        return
    if background_sprite != null and background_sprite.texture != null:
        var previous := Sprite2D.new()
        previous.texture = background_sprite.texture
        previous.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        previous.centered = true
        previous.position = background_sprite.position
        previous.scale = background_sprite.scale
        previous.z_index = background_sprite.z_index + 1
        previous.modulate.a = 0.82
        add_child(previous)
        var fade := create_tween()
        fade.tween_property(previous, "modulate:a", 0.0, 0.22)
        fade.tween_callback(previous.queue_free)
    LAB_BACKGROUND = texture
    if background_sprite != null:
        background_sprite.texture = LAB_BACKGROUND
        _fit_background()
        background_sprite.modulate.a = 0.0
        var reveal := create_tween()
        reveal.tween_property(background_sprite, "modulate:a", 1.0, 0.24)

func set_machines(value:Array) -> void:
    machines=value
    for node in sprite_nodes.values():
        node.queue_free()
    sprite_nodes.clear()
    sprite_home_positions.clear()
    var sorted := machines.duplicate()
    sorted.sort_custom(func(a,b): return _machine_position(a).y < _machine_position(b).y)
    for item in sorted:
        var kind: String = item["id"]
        if not SPRITES.has(kind):
            continue
        var texture: Texture2D = SPRITES[kind]
        var h: float = SPRITE_HEIGHTS[kind]
        var scale_factor: float = h / float(texture.get_height())
        var sprite := Sprite2D.new()
        sprite.texture = texture
        sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        sprite.scale = Vector2(scale_factor,scale_factor)
        sprite.position = _machine_position(item) + Vector2(0,15.0-h*0.5)
        sprite_home_positions[kind] = sprite.position
        add_child(sprite)
        sprite_nodes[kind] = sprite
    _setup_reactor_effects()
    _refresh_selection_glow()
    queue_redraw()


func move_machine(kind: String, new_position: Vector2) -> void:
    var found := false
    for i in range(machines.size()):
        if str(machines[i].get("id", "")) == kind:
            machines[i]["position"] = new_position
            found = true
            break
    if not found or not sprite_nodes.has(kind):
        return
    var height := float(SPRITE_HEIGHTS.get(kind, 150.0))
    var sprite: Sprite2D = sprite_nodes[kind]
    sprite.position = new_position + Vector2(0, 15.0 - height * 0.5)
    sprite_home_positions[kind] = sprite.position
    queue_redraw()


func select_machine(value:String) -> void:
    selected = value
    _refresh_selection_glow()


func _machine_glow_color(kind: String) -> Color:
    match kind:
        "Reactor":
            return Color("4d8dff")
        "Summoner":
            return Color("ff3434")
        "SynthesisChamber":
            return Color("b66bff")
    return Color("ffffff")


func _refresh_selection_glow() -> void:
    for kind_variant in sprite_nodes.keys():
        var kind := str(kind_variant)
        var sprite: Sprite2D = sprite_nodes[kind]
        if kind != selected:
            sprite.material = null
            continue
        var glow_shader := Shader.new()
        glow_shader.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform sampler2D machine_texture;\nuniform vec2 texture_pixel_size = vec2(0.001, 0.001);\nuniform vec4 outline_color : source_color = vec4(0.3, 1.0, 0.6, 1.0);\nuniform float outline_width = 9.0;\nuniform float outer_width = 17.0;\nfloat alpha_at(vec2 uv) { return texture(machine_texture, uv).a; }\nvoid fragment() {\n    vec4 texel = texture(machine_texture, UV) * COLOR;\n    vec2 step_uv = texture_pixel_size;\n    float inner_alpha = 0.0;\n    float outer_alpha = 0.0;\n    for (int i = 0; i < 16; i++) {\n        float angle = 6.2831853 * float(i) / 16.0;\n        vec2 direction = vec2(cos(angle), sin(angle));\n        inner_alpha = max(inner_alpha, alpha_at(UV + direction * step_uv * outline_width));\n        outer_alpha = max(outer_alpha, alpha_at(UV + direction * step_uv * outer_width));\n    }\n    float halo = max(inner_alpha * 0.95, outer_alpha * 0.38);\n    if (texel.a < 0.05 && halo > 0.02) {\n        COLOR = vec4(outline_color.rgb, outline_color.a * halo);\n    } else {\n        COLOR = texel;\n    }\n}"
        var glow_material := ShaderMaterial.new()
        glow_material.shader = glow_shader
        glow_material.set_shader_parameter("machine_texture", sprite.texture)
        glow_material.set_shader_parameter("texture_pixel_size", Vector2(1.0 / float(sprite.texture.get_width()), 1.0 / float(sprite.texture.get_height())))
        glow_material.set_shader_parameter("outline_color", _machine_glow_color(kind))
        glow_material.set_shader_parameter("outline_width", 10.0)
        glow_material.set_shader_parameter("outer_width", 19.0)
        sprite.material = glow_material


func set_machine_activity(kind: String, active: bool, activity_color: Color, completion: float = 0.0) -> void:
    activity_states[kind] = {
        "active": active,
        "color": activity_color,
        "completion": clampf(completion, 0.0, 1.0)
    }
    if ambient_effects.has(kind):
        var particles: CPUParticles2D = ambient_effects[kind]
        if kind == "SynthesisChamber":
            particles.emitting = active
            particles.color = activity_color
        elif kind == "Summoner":
            particles.color = activity_color


func test_machine_effect(kind: String, tint: Color) -> void:
    play_completion_burst(kind, tint)


func _process(delta: float) -> void:
    animation_clock += delta
    if summoning_ambient_active:
        queue_redraw()
    for kind_variant in sprite_nodes.keys():
        var kind := str(kind_variant)
        var sprite: Sprite2D = sprite_nodes[kind]
        var base_scale: Vector2 = sprite_base_scales.get(kind, sprite.scale)
        var base_position: Vector2 = sprite_home_positions.get(kind, sprite.position)
        var phase := animation_clock
        var breathing := 0.0
        var drift := 0.0
        match kind:
            "Reactor":
                breathing = sin(phase * 1.35) * 0.006
                drift = sin(phase * 0.9) * 1.1
            "SynthesisChamber":
                breathing = sin(phase * 0.82 + 1.2) * 0.009
                drift = sin(phase * 0.68) * 1.5
            "Summoner":
                breathing = sin(phase * 0.72 + 2.1) * 0.007
                drift = sin(phase * 0.55) * 1.8
        var state: Dictionary = activity_states.get(kind, {})
        var completion_pulse := float(state.get("completion", 0.0)) * 0.012
        sprite.scale = base_scale * (1.0 + breathing + completion_pulse)
        sprite.position = base_position + Vector2(0.0, drift)

        if ambient_effects.has(kind):
            var particles: CPUParticles2D = ambient_effects[kind]
            particles.position = sprite.position + Vector2(0.0, 30.0 if kind == "Reactor" else 8.0)

func iso(cell:Vector2i)->Vector2:
    return Vector2((cell.x-cell.y)*TILE_W*0.5,(cell.x+cell.y)*TILE_H*0.5)

func machine_at(p:Vector2)->String:
    var sorted := machines.duplicate()
    sorted.sort_custom(func(a,b): return _machine_position(a).y > _machine_position(b).y)
    for m in sorted:
        var kind: String = m["id"]
        if not SPRITES.has(kind):
            continue
        var texture: Texture2D = SPRITES[kind]
        var h: float = SPRITE_HEIGHTS[kind]
        var w: float = h * float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
        var origin: Vector2
        origin = _machine_position(m)
        var rect := Rect2(origin + Vector2(-w * 0.5, -h + 15.0), Vector2(w,h))
        if rect.has_point(p):
            return kind
    return ""

func _draw() -> void:
    # The Summoning room has a few quiet environmental events. They are drawn
    # over the room artwork and kept deliberately small so the machine remains
    # the visual focus.
    if not summoning_ambient_active:
        return

    var t := animation_clock

    # A pair of cautious rats briefly crossing the lower edges of the room.
    var rat_a_phase := fposmod(t + 2.0, 18.0)
    if rat_a_phase < 5.2:
        var rat_a_x := lerpf(-340.0, -235.0, rat_a_phase / 5.2)
        _draw_ambient_rat(Vector2(rat_a_x, 164.0 + sin(t * 2.0) * 1.5), 0.72)
    var rat_b_phase := fposmod(t + 10.0, 23.0)
    if rat_b_phase < 4.0:
        var rat_b_x := lerpf(345.0, 255.0, rat_b_phase / 4.0)
        _draw_ambient_rat(Vector2(rat_b_x, 176.0 + sin(t * 2.4) * 1.3), -0.62)

    # A soft steam leak from an unseen pipe, rising and fading in cycles.
    var steam_phase := fposmod(t + 1.5, 8.5) / 8.5
    var steam_alpha := sin(steam_phase * PI) * 0.24
    for puff in range(3):
        var puff_y := -116.0 - steam_phase * 30.0 - float(puff) * 13.0
        var puff_x := -252.0 + sin(t * 1.1 + float(puff)) * 4.0
        var puff_alpha := steam_alpha * (1.0 - float(puff) * 0.22)
        draw_circle(Vector2(puff_x, puff_y), 4.0 + float(puff) * 1.3, Color(0.72, 0.83, 0.88, puff_alpha))

    # A tiny electrical discharge: a quick, irregular violet-blue filament.
    var spark_phase := fposmod(t + 4.0, 11.0)
    if spark_phase < 0.32:
        var flash := 1.0 - spark_phase / 0.32
        var points := PackedVector2Array([
            Vector2(262.0, -145.0), Vector2(270.0, -132.0),
            Vector2(264.0, -125.0), Vector2(278.0, -108.0),
            Vector2(273.0, -98.0)
        ])
        for i in range(points.size() - 1):
            draw_line(points[i], points[i + 1], Color(0.58, 0.78, 1.0, flash * 0.72), 2.0, true)
            draw_line(points[i], points[i + 1], Color(0.72, 0.88, 1.0, flash * 0.28), 5.0, true)
        draw_circle(points[0], 3.0, Color(0.72, 0.88, 1.0, flash * 0.8))

    # Almost-hidden runic glimmers that blink at different intervals.
    for i in range(4):
        var rune_x := -170.0 + float(i) * 112.0
        var rune_y := -188.0 + sin(t * 0.7 + float(i) * 1.7) * 3.0
        var blink := maxf(0.0, sin(t * (0.55 + float(i) * 0.08) + float(i) * 2.1))
        if blink > 0.78:
            draw_circle(Vector2(rune_x, rune_y), 1.8, Color(0.72, 0.47, 0.94, (blink - 0.78) * 1.4))


func _draw_ambient_rat(center: Vector2, facing: float) -> void:
    var fur := Color(0.105, 0.09, 0.13, 0.88)
    var body := PackedVector2Array([
        center + Vector2(-9.0, 1.0), center + Vector2(-5.0, -5.0),
        center + Vector2(3.0, -5.0), center + Vector2(9.0, 0.0),
        center + Vector2(6.0, 5.0), center + Vector2(-6.0, 5.0)
    ])
    draw_colored_polygon(body, fur)
    var head := center + Vector2(8.0 * facing, -2.0)
    draw_circle(head, 4.2, fur)
    draw_circle(head + Vector2(-1.5 * facing, -3.2), 2.1, fur)
    draw_circle(head + Vector2(1.0 * facing, 0.0), 0.85, Color("d18a9a"))
    draw_line(center + Vector2(-8.0, 1.0), center + Vector2(-17.0, -2.0), Color(0.35, 0.25, 0.31, 0.78), 1.3, true)

func _pipe(a:Vector2,b:Vector2,c:Color)->void:
    draw_line(a,b,Color("17141c"),14)
    draw_line(a,b,c,8)

