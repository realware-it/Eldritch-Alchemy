extends Node2D

const TILE_W := 94.0
const TILE_H := 47.0
var machines: Array = []
var selected := "Reactor"
var total_time := 0.0
var sprite_nodes: Dictionary = {}
var sprite_home_positions: Dictionary = {}
var sprite_home_scales: Dictionary = {}
const OUTLINE_SHADER = preload("res://shaders/machine_outline.gdshader")
const LAB_BACKGROUND: Texture2D = preload("res://assets/lab/bg_lab.png")
var background_sprite: Sprite2D
var completion_particles: CPUParticles2D
const SPRITES := {
    "Reactor": preload("res://assets/machines/primordial_reactor.png"),
    "Extractor": preload("res://assets/machines/essence_refinery.png"),
    "Tank": preload("res://assets/machines/synthesis_chamber.png"),
    "Grimoire": preload("res://assets/machines/grimoire_abstractor.png")
}
const SPRITE_HEIGHTS := {"Reactor": 215.0, "Extractor": 155.0, "Tank": 170.0, "Grimoire": 170.0}

# Machine positions are defined centrally in main.gd.
func _machine_position(item: Dictionary) -> Vector2:
    return item.get("position", iso(item["cell"]))

func _ready() -> void:
    _setup_background()
    _setup_completion_particles()
    queue_redraw()


func _setup_completion_particles() -> void:
    completion_particles = CPUParticles2D.new()
    completion_particles.name = "MachineCompletionParticles"
    completion_particles.emitting = false
    completion_particles.one_shot = true
    completion_particles.amount = 34
    completion_particles.lifetime = 0.9
    completion_particles.explosiveness = 0.92
    completion_particles.direction = Vector2(0, -1)
    completion_particles.spread = 180.0
    completion_particles.gravity = Vector2(0, 24)
    completion_particles.initial_velocity_min = 38.0
    completion_particles.initial_velocity_max = 118.0
    completion_particles.scale_amount_min = 1.2
    completion_particles.scale_amount_max = 3.0
    completion_particles.z_index = 100
    add_child(completion_particles)


func play_completion_burst(kind: String, tint: Color) -> void:
    if completion_particles == null:
        return
    for item in machines:
        if str(item.get("id", "")) == kind:
            completion_particles.position = _machine_position(item) + Vector2(0, -72)
            completion_particles.color = tint
            completion_particles.restart()
            completion_particles.emitting = true
            return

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
        var mat := ShaderMaterial.new()
        mat.shader = OUTLINE_SHADER
        mat.set_shader_parameter("selected",kind == selected)
        mat.set_shader_parameter("activity", false)
        mat.set_shader_parameter("outline_color",_selection_color(kind))
        mat.set_shader_parameter("activity_color",_selection_color(kind))
        mat.set_shader_parameter("effect_type", {"Reactor":1, "Extractor":2, "Tank":3, "Grimoire":4}.get(kind, 0))
        sprite.material = mat
        add_child(sprite)
        sprite_nodes[kind] = sprite
    queue_redraw()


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
    for kind in sprite_nodes:
        var sprite: Sprite2D = sprite_nodes[kind]
        var home: Vector2 = sprite_home_positions[kind]
        var home_scale: Vector2 = sprite_home_scales[kind]
        sprite.position = home
        sprite.scale = home_scale
        sprite.rotation = 0.0
        match kind:
            "Reactor":
                var breath := 1.0 + sin(total_time * 2.0) * 0.004
                sprite.scale = home_scale * breath
            "Extractor":
                sprite.position.y += sin(total_time * 3.2) * 0.45
            "Tank":
                sprite.position.y += sin(total_time * 1.65) * 0.85
            "Grimoire":
                sprite.position.y += sin(total_time * 1.1) * 1.6
                sprite.rotation = sin(total_time * 0.7) * 0.008
    queue_redraw()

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
