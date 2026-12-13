extends Node2D

const TILE_W := 94.0
const TILE_H := 47.0
var machines: Array = []
var selected := "Reactor"
var sprite_nodes: Dictionary = {}
var sprite_home_positions: Dictionary = {}
var LAB_BACKGROUND: Texture2D
var background_sprite: Sprite2D
var SPRITES: Dictionary = {}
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


func play_completion_burst(_kind: String, _tint: Color) -> void:
    pass


func _setup_reactor_effects() -> void:
    pass


func set_reactor_life(_active: bool) -> void:
    pass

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
    LAB_BACKGROUND = texture
    if background_sprite != null:
        background_sprite.texture = LAB_BACKGROUND
        _fit_background()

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
            return Color("42ff9b")
        "SynthesisChamber":
            return Color("ff477e")
        "Summoner":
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
        glow_material.set_shader_parameter("machine_texture", sprite.texture)\n        glow_material.set_shader_parameter("texture_pixel_size", Vector2(1.0 / float(sprite.texture.get_width()), 1.0 / float(sprite.texture.get_height())))\n        glow_material.set_shader_parameter("outline_color", _machine_glow_color(kind))
        glow_material.set_shader_parameter("outline_width", 10.0)
        glow_material.set_shader_parameter("outer_width", 19.0)
        sprite.material = glow_material


func set_machine_activity(_kind: String, _active: bool, _activity_color: Color, _completion: float = 0.0) -> void:
    pass


func test_machine_effect(_kind: String, _tint: Color) -> void:
    pass

func _process(_delta:float) -> void:
    pass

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
    # The generated laboratory artwork replaces the procedural checkerboard floor.
    pass

func _pipe(a:Vector2,b:Vector2,c:Color)->void:
    draw_line(a,b,Color("17141c"),14)
    draw_line(a,b,c,8)

