extends Node2D

const LAYOUT_SAVE_PATH := "user://eldritch_lab_layout.json"
const TILE_W := 94.0
const TILE_H := 47.0
var machines: Array = []
var selected := "Reactor"
var total_time := 0.0
var sprite_nodes: Dictionary = {}
const OUTLINE_SHADER = preload("res://shaders/machine_outline.gdshader")
const LAB_BACKGROUND: Texture2D = preload("res://assets/lab/bg_lab.png")
var background_sprite: Sprite2D
var dragging_machine := ""
var drag_grab_offset := Vector2.ZERO
var saved_machine_positions: Dictionary = {}
const SPRITES := {
    "Reactor": preload("res://assets/machines/primordial_reactor.png"),
    "Extractor": preload("res://assets/machines/essence_refinery.png"),
    "Tank": preload("res://assets/machines/synthesis_chamber.png"),
    "Grimoire": preload("res://assets/machines/grimoire_abstractor.png")
}
const SPRITE_HEIGHTS := {"Reactor": 215.0, "Extractor": 155.0, "Tank": 170.0, "Grimoire": 170.0}

# Manual per-machine position adjustments, editable from the Laboratory Inspector.
@export var reactor_offset := Vector2.ZERO
@export var refinery_offset := Vector2.ZERO
@export var synthesis_offset := Vector2.ZERO
@export var grimoire_offset := Vector2.ZERO

func _machine_offset(kind: String) -> Vector2:
    match kind:
        "Reactor": return reactor_offset
        "Extractor": return refinery_offset
        "Tank": return synthesis_offset
        "Grimoire": return grimoire_offset
    return Vector2.ZERO

func _machine_position(kind: String, cell: Vector2i) -> Vector2:
    return iso(cell) + _machine_offset(kind)

func _ready() -> void:
    _load_machine_layout()
    _setup_background()
    queue_redraw()

func _load_machine_layout() -> void:
    if not FileAccess.file_exists(LAYOUT_SAVE_PATH):
        return
    var file := FileAccess.open(LAYOUT_SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not (parsed is Dictionary):
        return
    var data: Dictionary = parsed
    # Version 2 stores each machine's final world position, avoiding offset
    # recalculation and cumulative drift when the project is reopened.
    var positions: Variant = data.get("positions", {})
    if positions is Dictionary:
        saved_machine_positions = positions
    # Backward compatibility with the previous offset-based save format.
    reactor_offset = _read_layout_offset(data, "Reactor", reactor_offset)
    refinery_offset = _read_layout_offset(data, "Extractor", refinery_offset)
    synthesis_offset = _read_layout_offset(data, "Tank", synthesis_offset)
    grimoire_offset = _read_layout_offset(data, "Grimoire", grimoire_offset)

func _read_layout_offset(data: Dictionary, key: String, fallback: Vector2) -> Vector2:
    var value: Variant = data.get(key, [])
    if value is Array and value.size() == 2:
        return Vector2(float(value[0]), float(value[1]))
    return fallback

func _save_machine_layout() -> void:
    var file := FileAccess.open(LAYOUT_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Unable to save laboratory layout: " + LAYOUT_SAVE_PATH)
        return
    var positions := {}
    for kind in sprite_nodes:
        var sprite: Sprite2D = sprite_nodes[kind]
        positions[kind] = [sprite.position.x, sprite.position.y]
    file.store_string(JSON.stringify({
        "version": 2,
        "positions": positions
    }))

func _setup_background() -> void:
    background_sprite = Sprite2D.new()
    background_sprite.name = "LaboratoryBackground"
    background_sprite.texture = LAB_BACKGROUND
    background_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    background_sprite.centered = true
    background_sprite.position = Vector2.ZERO
    # Fit the portrait artwork to the visible isometric play area.
    # The camera currently uses zoom 1.55 and the SubViewport is 720x850.
    var visible_world_size := Vector2(720.0, 850.0) / 1.55
    var scale_x := visible_world_size.x / float(LAB_BACKGROUND.get_width())
    var scale_y := visible_world_size.y / float(LAB_BACKGROUND.get_height())
    var fit_scale := maxf(scale_x, scale_y)
    background_sprite.scale = Vector2.ONE * fit_scale
    background_sprite.z_index = -100
    add_child(background_sprite)
    move_child(background_sprite, 0)

func set_machines(value:Array) -> void:
    machines=value
    for node in sprite_nodes.values():
        node.queue_free()
    sprite_nodes.clear()
    var sorted := machines.duplicate()
    sorted.sort_custom(func(a,b): return iso(a["cell"]).y < iso(b["cell"]).y)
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
        var default_position := _machine_position(kind, item["cell"]) + Vector2(0,15.0-h*0.5)
        var saved_position: Variant = saved_machine_positions.get(kind, [])
        if saved_position is Array and saved_position.size() == 2:
            sprite.position = Vector2(float(saved_position[0]), float(saved_position[1]))
        else:
            sprite.position = default_position
        var mat := ShaderMaterial.new()
        mat.shader = OUTLINE_SHADER
        mat.set_shader_parameter("selected",kind == selected)
        mat.set_shader_parameter("outline_color",_selection_color(kind))
        sprite.material = mat
        add_child(sprite)
        sprite_nodes[kind] = sprite
    # Migrate legacy offset saves to absolute version-2 positions immediately.
    _save_machine_layout()
    queue_redraw()


func begin_machine_drag(kind: String, world_pos: Vector2) -> bool:
    if not sprite_nodes.has(kind):
        return false
    dragging_machine = kind
    var sprite: Sprite2D = sprite_nodes[kind]
    drag_grab_offset = sprite.position - world_pos
    return true

func drag_machine_to(world_pos: Vector2) -> void:
    if dragging_machine == "" or not sprite_nodes.has(dragging_machine):
        return
    var sprite: Sprite2D = sprite_nodes[dragging_machine]
    sprite.position = world_pos + drag_grab_offset
    # Save the final sprite coordinates directly. Do not recalculate offsets:
    # this prevents position drift between sessions.
    _save_machine_layout()

func end_machine_drag() -> void:
    if dragging_machine != "":
        _save_machine_layout()
    dragging_machine = ""

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
        _save_machine_layout()

func _selection_color(kind:String) -> Color:
    match kind:
        "Reactor": return Color("39ffe2")
        "Extractor": return Color("a6ff67")
        "Tank": return Color("c68aff")
        "Grimoire": return Color("ff668f")
    return Color.WHITE

func select_machine(value:String) -> void:
    selected=value
    for kind in sprite_nodes:
        var sprite: Sprite2D = sprite_nodes[kind]
        var mat: ShaderMaterial = sprite.material
        mat.set_shader_parameter("selected",kind == selected)

func set_machine_activity(kind: String, active: bool, activity_color: Color, completion: float = 0.0) -> void:
    if not sprite_nodes.has(kind):
        return
    var sprite: Sprite2D = sprite_nodes[kind]
    var mat: ShaderMaterial = sprite.material
    mat.set_shader_parameter("activity", 1.0 if active else 0.0)
    mat.set_shader_parameter("activity_color", activity_color)
    mat.set_shader_parameter("completion", clampf(completion, 0.0, 1.0))

func _process(delta:float) -> void:
    total_time += delta
    queue_redraw()

func iso(cell:Vector2i)->Vector2:
    return Vector2((cell.x-cell.y)*TILE_W*0.5,(cell.x+cell.y)*TILE_H*0.5)

func machine_at(p:Vector2)->String:
    var sorted := machines.duplicate()
    sorted.sort_custom(func(a,b): return iso(a["cell"]).y > iso(b["cell"]).y)
    for m in sorted:
        var kind: String = m["id"]
        if not SPRITES.has(kind):
            continue
        var texture: Texture2D = SPRITES[kind]
        var h: float = SPRITE_HEIGHTS[kind]
        var w: float = h * float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
        var origin: Vector2
        if sprite_nodes.has(kind):
            var sprite: Sprite2D = sprite_nodes[kind]
            origin = sprite.position - Vector2(0, 15.0 - h * 0.5)
        else:
            origin = _machine_position(kind, m["cell"])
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
