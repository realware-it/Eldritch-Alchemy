extends Node2D

const TILE_W := 94.0
const TILE_H := 47.0
var machines: Array = []
var selected := "Reactor"
var total_time := 0.0
var sprite_nodes: Dictionary = {}
var sprite_home_positions: Dictionary = {}
var sprite_home_scales: Dictionary = {}
var LAB_BACKGROUND: Texture2D
var background_sprite: Sprite2D
var SPRITES: Dictionary = {}
const SPRITE_HEIGHTS := {"Reactor": 230.0, "Extractor": 155.0, "Tank": 170.0}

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

func _load_machine_textures() -> void:
    # Load PNGs from disk at runtime: direct preload() can fail on clean checkouts
    # when Godot has not generated its imported resource cache yet.
    var paths := {
        "Reactor": "res://assets/lab/reactor.png",
        "Extractor": "res://assets/machines/essence_refinery.png",
        "Tank": "res://assets/machines/summoner.png"
    }
    for kind in paths:
        var image := Image.load_from_file(paths[kind])
        if image == null or image.is_empty():
            push_warning("Unable to load machine image: " + paths[kind])
            continue
        SPRITES[kind] = ImageTexture.create_from_image(image)
    var bg_image := Image.load_from_file("res://assets/lab/bg_reactor.png")
    if bg_image != null and not bg_image.is_empty():
        LAB_BACKGROUND = ImageTexture.create_from_image(bg_image)
    else:
        push_warning("Unable to load laboratory background image.")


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
    var image := Image.load_from_file(selected_path)
    if image == null or image.is_empty():
        push_warning("Unable to load room background: " + selected_path)
        return
    LAB_BACKGROUND = ImageTexture.create_from_image(image)
    if background_sprite != null:
        background_sprite.texture = LAB_BACKGROUND
        _fit_background()

func set_machines(value:Array) -> void:
    machines=value
    for node in sprite_nodes.values():
        node.queue_free()
    sprite_nodes.clear()
    sprite_home_positions.clear()
    sprite_home_scales.clear()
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
        sprite_home_scales[kind] = sprite.scale
        add_child(sprite)
        sprite_nodes[kind] = sprite
    _setup_reactor_effects()
    queue_redraw()


func _selection_color(kind:String) -> Color:
    match kind:
        "Reactor": return Color("39ffe2")
        "Extractor": return Color("a6ff67")
        "Tank": return Color("c68aff")
        "Grimoire": return Color("ff668f")
    return Color.WHITE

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
    if kind == "Reactor":
        if reactor_glow != null:
            reactor_glow.position = sprite.position + Vector2(0, -4)
        if reactor_bubbles != null:
            reactor_bubbles.position = sprite.position + Vector2(0, 2)
    queue_redraw()


func select_machine(value:String) -> void:
    selected = value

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

func _draw_machine(item:Dictionary)->void:
    var p := iso(item["cell"])
    var kind:String=item["id"]
    var color:Color=item["color"]
    draw_set_transform(p)
    if SPRITES.has(kind):
        var texture: Texture2D = SPRITES[kind]
        var h: float = SPRITE_HEIGHTS[kind]
        var w: float = h * float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
        draw_texture_rect(texture, Rect2(-w * 0.5, -h + 15.0, w, h), false)
        if kind == selected:
            var pulse: float = 0.65 + 0.25 * sin(total_time * 2.6)
            draw_set_transform(Vector2(-w * 0.5, -h + 15.0))
            draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(w,h)), false, Color(0.7, 1.0, 0.94, 0.12 + pulse * 0.12))
            draw_set_transform(p)
        draw_set_transform(Vector2.ZERO)
        return
    draw_ellipse_placeholder(Vector2(0,4),47,20,Color("131821"))
    draw_rect(Rect2(-38,-15,76,25),Color("5b5361"))
    draw_rect(Rect2(-33,-26,66,14),Color("a08a77"))
    match kind:
        "Reactor":
            draw_rect(Rect2(-32,-115,64,90),Color("647979"))
            draw_rect(Rect2(-25,-105,50,72),Color("31744e"))
            draw_rect(Rect2(-22,-100,44,61),Color(0.34,0.85,0.56,0.67+0.12*sin(total_time*2)))
            draw_circle(Vector2(0,-68),16,Color("234e41"))
            draw_circle(Vector2(0,-72),8,Color("e1e3ab"))
            draw_circle(Vector2(1,-72),4,Color("172d2b"))
            for i in range(6):
                var pos := Vector2(-18+(i*13)%39,-45-(i*17)%48)
                draw_circle(pos+Vector2(0,-fmod(total_time*12+i*11,25)),2,Color("c1f0cb"))
            draw_rect(Rect2(-37,-123,74,10),Color("b69a7d"))
            draw_rect(Rect2(-37,-33,74,9),Color("b69a7d"))
            draw_line(Vector2(-30,-118),Vector2(-30,-30),Color("c2a47f"),6)
            draw_line(Vector2(30,-118),Vector2(30,-30),Color("c2a47f"),6)
        "Extractor":
            draw_rect(Rect2(-24,-70,48,47),Color("658773"))
            draw_rect(Rect2(-18,-64,36,32),Color("63d7a3"))
            draw_rect(Rect2(-30,-79,60,14),Color("9d8472"))
            draw_circle(Vector2(0,-85),12,Color("9caa97"))
            draw_circle(Vector2(0,-85),6,Color("5bd28e"))
        "Tank":
            draw_rect(Rect2(-25,-104,50,78),Color("74698c"))
            draw_rect(Rect2(-18,-97,36,62),Color("8557b6"))
            draw_circle(Vector2(0,-71+2*sin(total_time*2)),12,Color("42264b"))
            draw_circle(Vector2(2,-74),5,Color("e6d7ec"))
            draw_rect(Rect2(-30,-112,60,10),Color("bc9c7e"))
        "Research":
            draw_rect(Rect2(-40,-44,80,35),Color("76513b"))
            draw_rect(Rect2(-43,-56,86,16),Color("bd9162"))
            draw_rect(Rect2(-18,-61,35,5),Color("c5b8a6"))
            draw_circle(Vector2(24,-64),8,Color("ac85d9"))
    draw_set_transform(Vector2.ZERO)

func draw_ellipse_placeholder(center:Vector2,rx:float,ry:float,c:Color)->void:
    var pts:=PackedVector2Array()
    for i in range(33):
        var theta:=float(i)/32.0*TAU
        pts.append(center+Vector2(cos(theta)*rx,sin(theta)*ry))
    draw_colored_polygon(pts,c)
