extends PanelContainer

signal summon_selection_confirmed(target_species: String, selected_uids: Array)
signal summon_selection_cancelled
signal economy_changed

# Economy is a project-specific RefCounted script; keep this dynamic so its API remains callable.
var economy: Variant
var listing: VBoxContainer
var summary: Label
var heading: Label
var selected_uid: int = -1
var selection_mode: String = ""
var selection_target: String = ""
var fusion_target_uid: int = -1
var selected_for_action: Array[int] = []
var page_tabs: HBoxContainer
var page_buttons: Dictionary = {}
var current_page := "bestiary"
var detail_overlay: ColorRect
var detail_title: Label
var detail_subtitle: Label
var detail_art: TextureRect
var detail_body: VBoxContainer

const SPECIES_ORDER := ["vhor_keth", "omm_raal", "thul_vess"]
var creature_textures: Dictionary = {}
var species_icon_textures: Dictionary = {}
var occult_card_frame_texture: Texture2D
const SPECIES_META := {
    "vhor_keth": {
        "symbol":"◈", "color":Color("69d9c8"),
        "description":"The first entity drawn from the primordial reagents.",
        "lore":"The first successful vessel was not truly created. It gathered itself from the residue left behind by the earliest experiments. Vhor'Keth's body continually rearranges, as though remembering shapes it has never possessed. Its presence makes nearby glass tremble, and its darkened veins pulse in time with the reactor."
    },
    "omm_raal": {
        "symbol":"✧", "color":Color("b58bea"),
        "description":"A buried intelligence awakened by Astral Residue.",
        "lore":"Omm'Raal was found in the silence between two observations of the same sample. Its translucent tissue contains structures resembling sealed eyes and folded pages. It reacts to names spoken near the containment vessel, especially names that have never been recorded. The oldest notes describe it as a memory that learned to breathe."
    },
    "thul_vess": {
        "symbol":"✹", "color":Color("e47783"),
        "description":"A powerful presence formed from the rarest refined substances.",
        "lore":"Thul'Vess emerged only when the refined substances were brought together without hesitation. Its mass is dense, deliberate, and disturbingly still. Beneath its outer membrane, pale structures move like limbs searching for a door. The laboratory instruments register a second heartbeat whenever it is observed."
    }
}

func setup(source: Variant) -> void:
    economy = source

func _ready() -> void:
    _load_art_assets()
    visible = false
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("141622")
    style.border_color = Color("83699d")
    style.set_border_width_all(3)
    style.set_content_margin_all(12)
    add_theme_stylebox_override("panel", style)

    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 8)
    add_child(root)

    var header := HBoxContainer.new()
    root.add_child(header)
    heading = Label.new()
    heading.text = "FORBIDDEN BESTIARY"
    heading.add_theme_color_override("font_color", Color("e0bf87"))
    heading.add_theme_font_size_override("font_size", 20)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(heading)

    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(_close_panel)
    header.add_child(close)

    page_tabs = HBoxContainer.new()
    page_tabs.add_theme_constant_override("separation", 6)
    root.add_child(page_tabs)
    var page_definitions := [
        {"id":"bestiary", "label":"BESTIARY"},
        {"id":"collection", "label":"COLLECTION"}
    ]
    for page_definition in page_definitions:
        var page_id: String = str(page_definition["id"])
        var tab := Button.new()
        tab.text = str(page_definition["label"])
        tab.custom_minimum_size = Vector2(0, 34)
        tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tab.add_theme_font_size_override("font_size", 11)
        tab.focus_mode = Control.FOCUS_NONE
        _style_page_tab(tab)
        tab.pressed.connect(_set_page.bind(page_id))
        page_tabs.add_child(tab)
        page_buttons[page_id] = tab

    summary = Label.new()
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_color_override("font_color", Color("c9bfd4"))
    root.add_child(summary)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(scroll)
    listing = VBoxContainer.new()
    listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.add_theme_constant_override("separation", 10)
    scroll.add_child(listing)
    _build_detail_overlay()

func _load_art_assets() -> void:
    occult_card_frame_texture = _load_png_texture("res://assets/ui/occult_card_frame.png")
    creature_textures = {
        "vhor_keth": _load_png_texture("res://assets/creatures/portraits/vhor_keth.png"),
        "omm_raal": _load_png_texture("res://assets/creatures/portraits/omm_raal.png"),
        "thul_vess": _load_png_texture("res://assets/creatures/portraits/thul_vess.png")
    }
    species_icon_textures = {
        "vhor_keth": _load_png_texture("res://assets/icons/vhor_keth_icon.png"),
        "omm_raal": _load_png_texture("res://assets/icons/omm_raal_icon.png"),
        "thul_vess": _load_png_texture("res://assets/icons/thul_vess_icon.png")
    }


func _load_png_texture(path: String) -> Texture2D:
    var texture := ResourceLoader.load(path) as Texture2D
    if texture == null:
        push_warning("Unable to load imported texture asset: " + path)
    return texture


func _style_page_tab(tab: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("211d2b")
    normal.border_color = Color("594b65")
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(5)
    normal.set_content_margin_all(5)

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("30283a")
    hover.border_color = Color("a98ac0")

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("3b3048")
    pressed.border_color = Color("b58bea")

    var active := normal.duplicate() as StyleBoxFlat
    active.bg_color = Color("403348")
    active.border_color = Color("e0bf87")
    active.set_border_width_all(2)

    tab.add_theme_stylebox_override("normal", normal)
    tab.add_theme_stylebox_override("hover", hover)
    tab.add_theme_stylebox_override("pressed", pressed)
    tab.add_theme_stylebox_override("disabled", active)
    tab.add_theme_color_override("font_color", Color("d8cde0"))
    tab.add_theme_color_override("font_hover_color", Color("ffffff"))
    tab.add_theme_color_override("font_pressed_color", Color("ffffff"))
    tab.add_theme_color_override("font_disabled_color", Color("ffe4b2"))


func open_bestiary() -> void:
    _clear_selection_mode()
    current_page = "bestiary"
    visible = true
    refresh()

func _set_page(page_id: String) -> void:
    if not ["bestiary", "collection"].has(page_id):
        return
    _clear_selection_mode()
    current_page = page_id
    refresh()

func _refresh_page_tabs() -> void:
    page_tabs.visible = selection_mode == ""
    for page_id in page_buttons:
        var tab: Button = page_buttons[page_id]
        tab.disabled = page_id == current_page

func begin_summon_selection(target_species: String) -> void:
    if not economy.RECIPES.has(target_species):
        return
    selection_mode = "summon"
    selection_target = target_species
    fusion_target_uid = -1
    selected_for_action.clear()
    visible = true
    refresh()

func begin_fusion_selection(target_uid: int) -> void:
    var target := _find_specimen(target_uid)
    if target.is_empty():
        return
    selection_mode = "fusion"
    selection_target = str(target.get("species", ""))
    fusion_target_uid = target_uid
    selected_for_action.clear()
    visible = true
    refresh()

func _clear_selection_mode() -> void:
    selection_mode = ""
    selection_target = ""
    fusion_target_uid = -1
    selected_for_action.clear()

func _close_panel() -> void:
    var was_summon := selection_mode == "summon"
    _close_species_detail()
    _clear_selection_mode()
    visible = false
    if was_summon:
        summon_selection_cancelled.emit()

func _make_section_title(value: String) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 15)
    label.add_theme_color_override("font_color", Color("e0bf87"))
    listing.add_child(label)
    return label

func _make_card(accent: Color) -> VBoxContainer:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("201d2b")
    style.border_color = accent.darkened(0.25)
    style.set_border_width_all(2)
    style.set_corner_radius_all(6)
    style.set_content_margin_all(10)
    panel.add_theme_stylebox_override("panel", style)
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.add_child(panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 4)
    panel.add_child(content)
    return content

func _add_card_label(parent: Control, value: String, size: int, color: Color, is_bold: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    if parent == detail_body:
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if is_bold:
        label.add_theme_color_override("font_shadow_color", Color("000000"))
    parent.add_child(label)
    return label

func _rarity_color(rarity: String) -> Color:
    var colors := {
        "Garbage": Color("77727c"),
        "Common": Color("c1c1c8"),
        "Uncommon": Color("79c98b"),
        "Rare": Color("65a9f5"),
        "Epic": Color("ad78ed"),
        "Legendary": Color("f0bd58"),
        "Mythic": Color("ed78b0"),
        "Unique": Color("f18452"),
        "Divine": Color("f5e6a1"),
        "Omniversal": Color("75e8e4")
    }
    return colors.get(rarity, Color("c1c1c8"))


func _unlock_storage(species_id: String) -> void:
    if economy.unlock_storage_slot(species_id):
        economy_changed.emit()
        refresh()


func _select(uid: int) -> void:
    selected_uid = -1 if selected_uid == uid else uid
    refresh()


func refresh() -> void:
    if listing == null or economy == null:
        return
    for child in listing.get_children():
        listing.remove_child(child)
        child.queue_free()

    _refresh_page_tabs()
    if selection_mode != "":
        _refresh_selection_mode()
        return

    var discovered_count: int = 0
    for species_id in SPECIES_ORDER:
        if economy.has_discovered(species_id):
            discovered_count += 1
    summary.text = "DISCOVERED %d/3 SPECIES  •  STORED SPECIMENS %d  •  FORBIDDEN KNOWLEDGE %d" % [
        discovered_count, economy.specimens.size(), economy.knowledge
    ]

    match current_page:
        "bestiary":
            heading.text = "FORBIDDEN CODEX  /  BESTIARY"
            _refresh_bestiary_page()
        "collection":
            heading.text = "FORBIDDEN CODEX  /  COLLECTION"
            _refresh_collection_page()


func _refresh_bestiary_page() -> void:
    _make_section_title("SPECIES ARCHIVE  •  DISCOVERIES ARE PERMANENT")
    for record_index in range(SPECIES_ORDER.size()):
        var species_id: String = SPECIES_ORDER[record_index]
        var discovered: bool = economy.has_discovered(species_id)
        var count: int = int(economy.specimen_count(species_id))
        var best_power: int = 0
        for specimen in economy.specimens:
            if str(specimen.get("species", "")) == species_id:
                best_power = maxi(best_power, int(specimen.get("power", 0)))
        _make_creature_record_card(species_id, discovered, count, best_power, record_index + 1)
    _add_card_label(listing, "A discovered species remains in this archive even when every specimen has been sacrificed.", 12, Color("c9bfd4"))

func _make_creature_record_card(species_id: String, discovered: bool, count: int, best_power: int, record_number: int) -> void:
    var meta: Dictionary = SPECIES_META[species_id]
    var accent: Color = meta["color"] if discovered else Color("625d6b")
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    panel.gui_input.connect(_on_species_record_input.bind(species_id))
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("201d2b")
    panel_style.border_color = accent.darkened(0.25)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(7)
    panel_style.set_content_margin_all(9)
    panel.add_theme_stylebox_override("panel", panel_style)
    listing.add_child(panel)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(row)

    var art := PanelContainer.new()
    art.custom_minimum_size = Vector2(92, 112)
    art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var art_style := StyleBoxFlat.new()
    art_style.bg_color = Color("111923")
    art_style.border_color = accent.darkened(0.15)
    art_style.set_border_width_all(1)
    art_style.set_corner_radius_all(5)
    art.add_theme_stylebox_override("panel", art_style)
    row.add_child(art)

    if discovered:
        var creature_art := TextureRect.new()
        creature_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        creature_art.offset_left = 4
        creature_art.offset_top = 4
        creature_art.offset_right = -4
        creature_art.offset_bottom = -4
        creature_art.texture = creature_textures.get(species_id)
        creature_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        creature_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        creature_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        creature_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        art.add_child(creature_art)
    else:
        var sigil := Label.new()
        sigil.text = "?"
        sigil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        sigil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        sigil.add_theme_font_size_override("font_size", 48)
        sigil.add_theme_color_override("font_color", accent)
        art.add_child(sigil)

    var details := VBoxContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_theme_constant_override("separation", 4)
    row.add_child(details)

    var record_label := Label.new()
    record_label.text = "ARCHIVE RECORD  %02d" % record_number
    record_label.add_theme_font_size_override("font_size", 10)
    record_label.add_theme_color_override("font_color", Color("a99bb5"))
    details.add_child(record_label)

    var creature_name: String = str(economy.RECIPES[species_id]["name"]).to_upper() if discovered else "UNKNOWN ENTITY"
    _add_card_label(details, creature_name, 17, accent, true)
    var status_text: String = "DISCOVERED  •  %d SPECIMEN(S) HELD" % count if discovered else "UNDISCOVERED"
    _add_card_label(details, status_text, 10, Color("f0dfb8") if discovered else Color("a99bb5"), true)

    if discovered:
        _add_card_label(details, str(meta["description"]), 11, Color("c9bfd4"))
        _add_card_label(details, "BEST POWER  %d" % best_power, 11, Color("f0dfb8"), true)
        if count == 0:
            _add_card_label(details, "No specimens held. The discovery record is permanent.", 10, Color("a99bb5"))
    else:
        _add_card_label(details, "No record recovered. Synthesize this entity to reveal its entry.", 11, Color("a99bb5"))

    var requirements: Dictionary = economy.summon_requirements(species_id)
    var summon_text := "SUMMON COST  •  REAGENTS ONLY"
    if not requirements.is_empty():
        var parts: Array[String] = []
        for required_species_id in requirements:
            parts.append("%d × %s" % [int(requirements[required_species_id]), economy.RECIPES[required_species_id]["name"]])
        summon_text = "SUMMON COST  •  " + ", ".join(parts)
    _add_card_label(details, summon_text, 10, accent, true)
    _set_mouse_filter_recursive(row)


func _build_detail_overlay() -> void:
    detail_overlay = ColorRect.new()
    detail_overlay.color = Color(0.015, 0.012, 0.025, 0.90)
    detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    detail_overlay.visible = false
    detail_overlay.z_index = 100
    add_child(detail_overlay)

    var scroll := ScrollContainer.new()
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scroll.offset_left = 8
    scroll.offset_top = 8
    scroll.offset_right = -8
    scroll.offset_bottom = -8
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    detail_overlay.add_child(scroll)

    var center := CenterContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    center.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    scroll.add_child(center)

    var content := VBoxContainer.new()
    content.custom_minimum_size.x = 361
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 5)
    center.add_child(content)

    var header := HBoxContainer.new()
    content.add_child(header)
    var eyebrow := Label.new()
    eyebrow.text = "FORBIDDEN CODEX  /  SPECIMEN RECORD"
    eyebrow.add_theme_font_size_override("font_size", 10)
    eyebrow.add_theme_color_override("font_color", Color("c2a16b"))
    eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    eyebrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(eyebrow)

    var close := Button.new()
    close.text = "✕"
    close.custom_minimum_size = Vector2(38, 34)
    close.pressed.connect(_close_species_detail)
    header.add_child(close)

    # Name and rarity intentionally sit OUTSIDE the illustrated card.
    detail_title = Label.new()
    detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_title.add_theme_font_size_override("font_size", 23)
    detail_title.add_theme_color_override("font_color", Color("f0dfb8"))
    content.add_child(detail_title)

    detail_subtitle = Label.new()
    detail_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    detail_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_subtitle.add_theme_font_size_override("font_size", 13)
    detail_subtitle.add_theme_color_override("font_color", Color("c9bfd4"))
    content.add_child(detail_subtitle)

    # Card reduced by 15%; only the creature portrait is enlarged below.
    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(361, 595)
    card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    var card_style := StyleBoxFlat.new()
    card_style.bg_color = Color("11101a")
    card_style.border_color = Color("c2a16b")
    card_style.set_border_width_all(2)
    card_style.set_corner_radius_all(8)
    card_style.set_content_margin_all(0)
    card.add_theme_stylebox_override("panel", card_style)
    content.add_child(card)

    var surface := Control.new()
    surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(surface)

    var frame := TextureRect.new()
    frame.texture = occult_card_frame_texture
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    frame.stretch_mode = TextureRect.STRETCH_SCALE
    frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    surface.add_child(frame)

    # Keep the portrait's layout footprint and enlarge only its rendered creature by 35%.
    var portrait_center := CenterContainer.new()
    portrait_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    portrait_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    surface.add_child(portrait_center)

    detail_art = TextureRect.new()
    detail_art.custom_minimum_size = Vector2(280, 212)
    detail_art.scale = Vector2(1.35, 1.35)
    detail_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    detail_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    detail_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    detail_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait_center.add_child(detail_art)

    content.add_child(HSeparator.new())

    # Descriptions and specimen data live below the card, outside its frame.
    detail_body = VBoxContainer.new()
    detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_body.add_theme_constant_override("separation", 3)
    content.add_child(detail_body)


func _set_portrait_outline(accent: Color) -> void:
    var outline_shader := Shader.new()
    outline_shader.code = """
shader_type canvas_item;
uniform vec4 outline_color : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform float outline_width = 2.0;
void fragment() {
    vec4 texel = texture(TEXTURE, UV);
    if (texel.a > 0.01) {
        COLOR = texel;
    } else {
        float a = 0.0;
        vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
        a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
        a = max(a, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
        a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
        a = max(a, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
        a = max(a, texture(TEXTURE, UV + vec2(px.x, px.y)).a);        a = max(a, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);        a = max(a, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
        a = max(a, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);
        COLOR = vec4(outline_color.rgb, outline_color.a * step(0.01, a));
    }
}
"""
    var outline_material := ShaderMaterial.new()
    outline_material.shader = outline_shader
    outline_material.set_shader_parameter("outline_color", accent)
    outline_material.set_shader_parameter("outline_width", 2.0)
    detail_art.material = outline_material


func _set_mouse_filter_recursive(control: Control) -> void:
    for child in control.get_children():
        if child is Control:
            child.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _set_mouse_filter_recursive(child)


func _on_species_record_input(event: InputEvent, species_id: String) -> void:
    if event is InputEventMouseButton:
        var mouse_event := event as InputEventMouseButton
        if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
            _show_species_detail(species_id)
            accept_event()


func _add_info_row(parent: VBoxContainer, field_name: String, info: String, value_color: Color = Color("e2d9e8"), font_size: int = 15) -> void:
    var row := HBoxContainer.new()
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_theme_constant_override("separation", 8)
    parent.add_child(row)

    var field := Label.new()
    field.text = field_name.to_upper() + ":"
    field.custom_minimum_size.x = 118
    field.add_theme_font_size_override("font_size", font_size)
    field.add_theme_color_override("font_color", Color("c2a16b"))
    field.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    row.add_child(field)

    var value := Label.new()
    value.text = info
    value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    value.add_theme_font_size_override("font_size", font_size)
    value.add_theme_color_override("font_color", value_color)
    row.add_child(value)


func _add_lore_block(parent: VBoxContainer, lore: String) -> void:
    var label := Label.new()
    label.text = lore
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", 14)
    label.add_theme_color_override("font_color", Color("c9bfd4"))
    parent.add_child(label)


func _show_species_detail(species_id: String) -> void:
    if not SPECIES_META.has(species_id) or not economy.has_discovered(species_id):
        return

    var meta: Dictionary = SPECIES_META[species_id]
    var recipe: Dictionary = economy.RECIPES.get(species_id, {})
    var accent: Color = meta["color"]
    var count: int = int(economy.specimen_count(species_id))
    var best_power := 0
    var best_specimen: Dictionary = {}
    var best_rarity := "Undiscovered"

    for specimen in economy.specimens:
        if str(specimen.get("species", "")) != species_id:
            continue
        var power := int(specimen.get("power", 0))
        if best_specimen.is_empty() or power > best_power:
            best_power = power
            best_rarity = str(specimen.get("rarity", "Common"))
            best_specimen = specimen

    detail_title.text = str(recipe.get("name", "UNKNOWN ENTITY")).to_upper()
    detail_title.add_theme_color_override("font_color", _rarity_color(best_rarity))
    detail_subtitle.text = "ARCHIVE RECORD  •  %d SPECIMEN(S) HELD  •  %s" % [count, best_rarity.to_upper()]
    detail_subtitle.add_theme_color_override("font_color", _rarity_color(best_rarity))
    detail_art.texture = creature_textures.get(species_id)
    detail_art.visible = detail_art.texture != null
    _set_portrait_outline(_rarity_color(best_rarity))

    for child in detail_body.get_children():
        detail_body.remove_child(child)
        child.queue_free()

    _add_info_row(detail_body, "Descrizione", str(meta["description"]), accent, 15)
    _add_info_row(detail_body, "Potenza base", str(int(recipe.get("power", 0))), Color("f0dfb8"), 15)
    _add_info_row(detail_body, "Tempo sintesi", "%.0f s" % float(recipe.get("seconds", 0.0)), Color("f0dfb8"), 15)
    _add_info_row(detail_body, "Miglior potenza", str(best_power), Color("f0dfb8"), 15)
    if not best_specimen.is_empty():
        _add_info_row(detail_body, "Rarità record", best_rarity, _rarity_color(best_rarity), 15)
        var best_trait := str(best_specimen.get("trait", "Unknown"))
        _add_info_row(detail_body, "Tratto", best_trait + " — " + economy.trait_description(best_trait), accent, 14)

    var trait_pool: Array = economy.SPECIES_TRAITS.get(species_id, [])
    var trait_names := ", ".join(trait_pool)
    _add_info_row(detail_body, "Tratti noti", trait_names, accent, 14)

    var needs: Dictionary = recipe.get("needs", {})
    var reagent_parts: Array[String] = []
    for reagent_id in needs:
        var reagent_name := str(economy.REAGENTS.get(reagent_id, {}).get("name", reagent_id))
        reagent_parts.append("%d × %s" % [int(needs[reagent_id]), reagent_name])
    _add_info_row(detail_body, "Reagenti", "  •  ".join(reagent_parts), Color("c9bfd4"), 14)
    _add_lore_block(detail_body, str(meta["lore"]))

    detail_overlay.visible = true
    detail_overlay.modulate.a = 0.0
    var reveal := create_tween()
    reveal.tween_property(detail_overlay, "modulate:a", 1.0, 0.16)


func _show_specimen_detail(uid: int) -> void:
    var specimen: Dictionary = {}
    for entry in economy.specimens:
        if int(entry.get("uid", -1)) == uid:
            specimen = entry
            break
    if specimen.is_empty():
        return

    var species_id := str(specimen.get("species", ""))
    var recipe: Dictionary = economy.RECIPES.get(species_id, {})
    var rarity := str(specimen.get("rarity", "Common"))
    var accent := _rarity_color(rarity)
    var trait_name := str(specimen.get("trait", "Unknown"))

    detail_title.text = str(specimen.get("name", "UNKNOWN ENTITY")).to_upper()
    detail_title.add_theme_color_override("font_color", accent)
    detail_subtitle.text = "%s  •  SPECIMEN #%d" % [rarity.to_upper(), uid]
    detail_subtitle.add_theme_color_override("font_color", accent)
    detail_art.texture = creature_textures.get(species_id)
    detail_art.visible = detail_art.texture != null
    _set_portrait_outline(accent)

    for child in detail_body.get_children():
        detail_body.remove_child(child)
        child.queue_free()

    _add_info_row(detail_body, "Potenza", str(int(specimen.get("power", 0))), Color("f0dfb8"), 15)
    _add_info_row(detail_body, "Fusioni", "%d / %d" % [int(specimen.get("fusions", 0)), economy.MAX_FUSIONS], Color("f0dfb8"), 15)
    _add_info_row(detail_body, "Rarità", rarity, accent, 15)
    _add_info_row(detail_body, "Tratto", trait_name + " — " + economy.trait_description(trait_name), accent, 14)
    var meta: Dictionary = SPECIES_META.get(species_id, {})
    _add_info_row(detail_body, "Descrizione", str(meta.get("description", "No field notes available.")), Color("c9bfd4"), 15)
    _add_info_row(detail_body, "Potenza specie", str(int(recipe.get("power", 0))), Color("b9a9c8"), 14)
    _add_lore_block(detail_body, str(meta.get("lore", "")))

    detail_overlay.visible = true
    detail_overlay.modulate.a = 0.0
    var reveal := create_tween()
    reveal.tween_property(detail_overlay, "modulate:a", 1.0, 0.16)


func _close_species_detail() -> void:
    if detail_overlay == null or not detail_overlay.visible:
        return
    var hide_tween := create_tween()
    hide_tween.tween_property(detail_overlay, "modulate:a", 0.0, 0.12)
    hide_tween.tween_callback(func(): detail_overlay.visible = false)


func _refresh_collection_page() -> void:
    _make_section_title("SPECIMEN STORAGE  •  CAPACITY PER SPECIES")
    var discovered_count: int = 0
    for species_id in SPECIES_ORDER:
        if not economy.has_discovered(species_id):
            continue
        discovered_count += 1
        var meta: Dictionary = SPECIES_META[species_id]
        var count: int = int(economy.specimen_count(species_id))
        var capacity: int = int(economy.specimen_capacity(species_id))
        var card: VBoxContainer = _make_card(meta["color"])
        _add_card_label(card, "%s  •  %d/%d" % [economy.RECIPES[species_id]["name"], count, capacity], 16, meta["color"], true)
        var best_power: int = 0
        for specimen in economy.specimens:
            if str(specimen.get("species", "")) == species_id:
                best_power = maxi(best_power, int(specimen.get("power", 0)))
        _add_card_label(card, "BEST POWER: %d  •  FREE SPACE: %d" % [best_power, capacity - count], 12, Color("f0dfb8"))
        var storage_meter := HBoxContainer.new()
        storage_meter.add_theme_constant_override("separation", 4)
        card.add_child(storage_meter)
        for slot_index in range(capacity):
            var pip := ColorRect.new()
            pip.custom_minimum_size = Vector2(22, 7)
            pip.color = meta["color"] if slot_index < count else Color("484250")
            pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
            storage_meter.add_child(pip)
        var cost: int = int(economy.storage_slot_cost(species_id))
        if cost >= 0:
            var expand := Button.new()
            expand.text = "UNLOCK +1 STORAGE SLOT  •  %d KNOWLEDGE" % cost
            expand.disabled = economy.knowledge < cost
            expand.pressed.connect(_unlock_storage.bind(species_id))
            card.add_child(expand)
        else:
            _add_card_label(card, "MAX STORAGE REACHED", 11, Color("a99bb5"))

    if discovered_count == 0:
        _add_card_label(listing, "No specimens yet. Synthesize Vhor'Keth to begin your collection.", 13, Color("c9bfd4"))

    _make_section_title("YOUR SPECIMENS  •  SELECT ONE TO MANAGE")
    if economy.specimens.is_empty():
        _add_card_label(listing, "No specimens currently stored. Discovered species remain in the Bestiary.", 13, Color("c9bfd4"))
    for specimen in economy.specimens:
        _make_specimen_collection_card(specimen)

    var selected: Dictionary = _get_selected_specimen()
    if not selected.is_empty():
        _make_section_title("SELECTED SPECIMEN")
        var fusion := Button.new()
        fusion.text = "CHOOSE 2 DUPLICATES TO FUSE  •  +5% POWER"
        fusion.disabled = int(selected.get("fusions", 0)) >= economy.MAX_FUSIONS or _available_duplicate_count(selected_uid) < economy.FUSION_DUPLICATES_REQUIRED
        fusion.tooltip_text = "Select exactly two other specimens of the same species. The target plus two duplicates fit the initial three storage slots."
        fusion.pressed.connect(func(): begin_fusion_selection(selected_uid))
        listing.add_child(fusion)

        var fusion_note := Label.new()
        fusion_note.text = "Fusion consumes two selected duplicates and increases this specimen's power by 5%. Power has no combat effect yet."
        fusion_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        fusion_note.add_theme_color_override("font_color", Color("c9bfd4"))
        listing.add_child(fusion_note)


func _make_specimen_collection_card(specimen: Dictionary) -> void:
    var uid: int = int(specimen.get("uid", -1))
    var species_id := str(specimen.get("species", ""))
    var rarity := str(specimen.get("rarity", "Common"))
    var accent := _rarity_color(rarity)
    var selected := uid == selected_uid

    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("1b1926")
    panel_style.border_color = Color("e0bf87") if selected else accent.darkened(0.18)
    panel_style.set_border_width_all(3 if selected else 2)
    panel_style.set_corner_radius_all(8)
    panel_style.set_content_margin_all(9)
    panel_style.shadow_color = Color(accent.r, accent.g, accent.b, 0.22)
    panel_style.shadow_size = 8 if selected else 3
    panel.add_theme_stylebox_override("panel", panel_style)
    listing.add_child(panel)

    var layout := HBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    panel.add_child(layout)

    var portrait_frame := PanelContainer.new()
    portrait_frame.custom_minimum_size = Vector2(112, 142)
    portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var portrait_style := StyleBoxFlat.new()
    portrait_style.bg_color = Color("0d1019")
    portrait_style.border_color = accent
    portrait_style.set_border_width_all(2)
    portrait_style.set_corner_radius_all(5)
    portrait_style.set_content_margin_all(3)
    portrait_frame.add_theme_stylebox_override("panel", portrait_style)
    layout.add_child(portrait_frame)

    var portrait := TextureRect.new()
    portrait.custom_minimum_size = Vector2(102, 132)
    portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
    portrait.texture = creature_textures.get(species_id)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    portrait_frame.add_child(portrait)

    var details := VBoxContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_theme_constant_override("separation", 5)
    layout.add_child(details)

    var rarity_label := Label.new()
    rarity_label.text = rarity.to_upper() + ("  •  SELECTED" if selected else "")
    rarity_label.add_theme_font_size_override("font_size", 11)
    rarity_label.add_theme_color_override("font_color", accent)
    details.add_child(rarity_label)

    var specimen_name := Label.new()
    specimen_name.text = str(specimen.get("name", "Unknown Entity")).to_upper()
    specimen_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    specimen_name.add_theme_font_size_override("font_size", 18)
    specimen_name.add_theme_color_override("font_color", Color("f0dfb8"))
    details.add_child(specimen_name)

    var power_label := Label.new()
    power_label.text = "POWER  %d" % int(specimen.get("power", 0))
    power_label.add_theme_font_size_override("font_size", 15)
    power_label.add_theme_color_override("font_color", accent)
    details.add_child(power_label)

    var trait_name := str(specimen.get("trait", "Unknown"))
    _add_card_label(details, "GENETIC TRAIT", 9, Color("a99bb5"), true)
    _add_card_label(details, trait_name, 12, Color("e2d9e8"), true)
    _add_card_label(details, economy.trait_description(trait_name), 10, Color("bdb2c9"))

    var fusion_label := Label.new()
    fusion_label.text = "FUSION  %d / %d" % [int(specimen.get("fusions", 0)), economy.MAX_FUSIONS]
    fusion_label.add_theme_font_size_override("font_size", 10)
    fusion_label.add_theme_color_override("font_color", Color("b9a9c8"))
    details.add_child(fusion_label)

    var select_button := Button.new()
    select_button.text = "SELECT SPECIMEN  #%d" % uid if not selected else "SPECIMEN SELECTED  #%d" % uid
    select_button.custom_minimum_size.y = 34
    select_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    select_button.pressed.connect(_select.bind(uid))
    details.add_child(select_button)

    var inspect_button := Button.new()
    inspect_button.text = "INSPECT SPECIMEN"
    inspect_button.custom_minimum_size.y = 30
    inspect_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inspect_button.pressed.connect(_show_specimen_detail.bind(uid))
    details.add_child(inspect_button)


func _refresh_selection_mode() -> void:
    var target_recipe: Dictionary = economy.RECIPES.get(selection_target, {})
    var target_name := str(target_recipe.get("name", "SPECIMEN"))
    var summon_requirements: Dictionary = economy.summon_requirements(selection_target)
    summary.add_theme_color_override("font_color", Color("f0dfb8"))
    if selection_mode == "summon":
        heading.text = "SELECT SUMMON SACRIFICE"
        var requirement_parts: Array[String] = []
        for required_species_id in summon_requirements:
            requirement_parts.append("%d × %s" % [int(summon_requirements[required_species_id]), economy.RECIPES[required_species_id]["name"]])
        var required_total := 0
        for required_species_id in summon_requirements:
            required_total += int(summon_requirements[required_species_id])
        summary.text = "To summon %s, select %d specimen(s): %s." % [
            target_name, required_total, ", ".join(requirement_parts)
        ]
        _make_section_title("CHOOSE THE EXACT SPECIMENS TO CONSUME")
    else:
        heading.text = "SELECT FUSION DUPLICATES"
        summary.text = "Choose exactly %d unassigned duplicate(s) matching the selected specimen. The selected target will be kept." % economy.FUSION_DUPLICATES_REQUIRED
        _make_section_title("FUSION TARGET: %s #%d" % [target_name, fusion_target_uid])

    for specimen in economy.specimens:
        var uid := int(specimen.get("uid", -1))
        var species_id := str(specimen.get("species", ""))
        var eligible := false
        if selection_mode == "summon":
            eligible = summon_requirements.has(species_id)
        else:
            eligible = species_id == selection_target and uid != fusion_target_uid

        var chosen := selected_for_action.has(uid)
        var card := _make_card(_rarity_color(str(specimen.get("rarity", "Common"))))
        var pick := Button.new()
        pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
        pick.custom_minimum_size.y = 44
        var marker := "✓ SELECTED" if chosen else "SELECT"
        pick.text = "%s  #%d  •  %s  •  POWER %d  •  %s" % [
            specimen.get("name", "Unknown"), uid, specimen.get("rarity", "Common"), int(specimen.get("power", 0)), marker
        ]
        pick.disabled = not eligible and not chosen
        pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        pick.pressed.connect(_toggle_action_selection.bind(uid))
        var pick_row := HBoxContainer.new()
        pick_row.add_theme_constant_override("separation", 8)
        card.add_child(pick_row)
        var pick_icon := TextureRect.new()
        pick_icon.texture = creature_textures.get(species_id)
        pick_icon.custom_minimum_size = Vector2(52, 60)
        pick_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        pick_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        pick_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        pick_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pick_row.add_child(pick_icon)
        pick_row.add_child(pick)
        if not eligible and not chosen:
            var reason := "Not required for this summon"
            if selection_mode == "fusion" and species_id == selection_target:
                reason = "This is the fusion target"
            _add_card_label(card, reason, 11, Color("a99bb5"))
        _add_card_label(card, "TRAIT: %s" % str(specimen.get("trait", "")), 11, Color("c9bfd4"))

    var footer := VBoxContainer.new()
    footer.add_theme_constant_override("separation", 6)
    listing.add_child(footer)
    _add_card_label(footer, "SELECTED: %s" % _selection_count_text(), 13, Color("f0dfb8"), true)

    var confirm := Button.new()
    if selection_mode == "summon":
        confirm.text = "CONFIRM SACRIFICE AND SUMMON"
        confirm.disabled = not _summon_selection_complete()
        confirm.pressed.connect(_confirm_summon_selection)
    else:
        confirm.text = "FUSE SELECTED DUPLICATES"
        confirm.disabled = selected_for_action.size() != economy.FUSION_DUPLICATES_REQUIRED
        confirm.pressed.connect(_confirm_fusion_selection)
    footer.add_child(confirm)

    var cancel := Button.new()
    cancel.text = "CANCEL"
    cancel.pressed.connect(_close_panel)
    footer.add_child(cancel)

func _selection_count_text() -> String:
    if selection_mode == "fusion":
        return "%d/%d duplicates" % [selected_for_action.size(), economy.FUSION_DUPLICATES_REQUIRED]
    var requirements: Dictionary = economy.summon_requirements(selection_target)
    var parts: Array[String] = []
    for species_id in requirements:
        var count := 0
        for uid in selected_for_action:
            if _specimen_species(uid) == species_id:
                count += 1
        parts.append("%s %d/%d" % [economy.RECIPES[species_id]["name"], count, int(requirements[species_id])])
    return ", ".join(parts)

func _summon_selection_complete() -> bool:
    var requirements: Dictionary = economy.summon_requirements(selection_target)
    var required_total := 0
    for species_id in requirements:
        var count := 0
        required_total += int(requirements[species_id])
        for uid in selected_for_action:
            if _specimen_species(uid) == species_id:
                count += 1
        if count != int(requirements[species_id]):
            return false
    return selected_for_action.size() == required_total

func _toggle_action_selection(uid: int) -> void:
    if selected_for_action.has(uid):
        selected_for_action.erase(uid)
        refresh()
        return

    var specimen := _find_specimen(uid)
    if specimen.is_empty():
        return
    var species_id := str(specimen.get("species", ""))
    if selection_mode == "summon":
        var requirements: Dictionary = economy.summon_requirements(selection_target)
        if not requirements.has(species_id):
            return
        var already_selected := 0
        for selected_id in selected_for_action:
            if _specimen_species(selected_id) == species_id:
                already_selected += 1
        if already_selected >= int(requirements[species_id]):
            return
    else:
        if species_id != selection_target or uid == fusion_target_uid:
            return
        if selected_for_action.size() >= economy.FUSION_DUPLICATES_REQUIRED:
            return
    selected_for_action.append(uid)
    refresh()

func _confirm_summon_selection() -> void:
    if not _summon_selection_complete():
        return
    var target := selection_target
    var chosen := selected_for_action.duplicate()
    _clear_selection_mode()
    visible = false
    summon_selection_confirmed.emit(target, chosen)

func _confirm_fusion_selection() -> void:
    if selection_mode != "fusion" or selected_for_action.size() != economy.FUSION_DUPLICATES_REQUIRED:
        return
    if economy.fuse_specimen(fusion_target_uid, selected_for_action):
        _clear_selection_mode()
        economy_changed.emit()
        refresh()
    else:
        _add_card_label(listing, "Fusion could not be completed. Check specimen selection.", 12, Color("ed8a8a"))

func _get_selected_specimen() -> Dictionary:
    return _find_specimen(selected_uid)

func _find_specimen(uid: int) -> Dictionary:
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) == uid:
            return specimen
    return {}

func _specimen_species(uid: int) -> String:
    var specimen := _find_specimen(uid)
    return str(specimen.get("species", ""))

func _available_duplicate_count(target_uid: int) -> int:
    var target := _find_specimen(target_uid)
    if target.is_empty():
        return 0
    var species_id := str(target.get("species", ""))
    var count := 0
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) != target_uid and str(specimen.get("species", "")) == species_id:
            count += 1
    return count
