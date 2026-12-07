extends PanelContainer

var economy: RefCounted
var listing: VBoxContainer
var summary: Label
var selected_uid: int = -1

const SPECIES_META := {
    "vhor_keth": {"symbol":"◈", "color":Color("69d9c8"), "description":"The first entity drawn from the primordial reagents."},
    "omm_raal": {"symbol":"✧", "color":Color("b58bea"), "description":"A buried intelligence awakened by Astral Residue."},
    "thul_vess": {"symbol":"✹", "color":Color("e47783"), "description":"A powerful presence formed from the rarest refined substances."}
}

func setup(source: RefCounted) -> void:
    economy = source

func _ready() -> void:
    visible = false
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("141622")
    style.border_color = Color("83699d")
    style.set_border_width_all(3)
    style.set_content_margin_all(12)
    add_theme_stylebox_override("panel", style)
    var root := VBoxContainer.new()
    add_child(root)
    var header := HBoxContainer.new()
    root.add_child(header)
    var title := Label.new()
    title.text = "FORBIDDEN BESTIARY"
    title.add_theme_color_override("font_color", Color("e0bf87"))
    title.add_theme_font_size_override("font_size", 20)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(func(): visible = false)
    header.add_child(close)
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

func open_bestiary() -> void:
    visible = true
    refresh()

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
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if is_bold:
        label.add_theme_color_override("font_shadow_color", Color("000000"))
    parent.add_child(label)
    return label

func refresh() -> void:
    if listing == null:
        return
    for child in listing.get_children():
        listing.remove_child(child)
        child.queue_free()

    var discovered_count := 0
    for species_id in ["vhor_keth", "omm_raal", "thul_vess"]:
        if economy.has_discovered(species_id):
            discovered_count += 1
    var bonus_text := "RESONANCE LOCKED — discover Omm'Raal"
    if economy.resonance_unlocked():
        bonus_text = "ACTIVE BONUSES  •  ESSENCE +%.0f%%  |  REFINING -%.0f%%  |  SYNTHESIS -%.0f%%" % [
            economy.resonance_bonus() * 100.0,
            economy.refining_speed_bonus() * 100.0,
            economy.synthesis_speed_bonus() * 100.0
        ]
    summary.text = "DISCOVERED %d/3 SPECIES  •  SPECIMENS %d  •  KNOWLEDGE %d\n%s" % [
        discovered_count, economy.specimens.size(), economy.knowledge, bonus_text
    ]

    _make_section_title("DISCOVERED CREATURES")
    for species_id in ["vhor_keth", "omm_raal", "thul_vess"]:
        if not economy.has_discovered(species_id):
            continue
        var meta: Dictionary = SPECIES_META[species_id]
        var first: Dictionary = {}
        var count := 0
        var best_power := 0
        for specimen in economy.specimens:
            if str(specimen.get("species", "")) == species_id:
                count += 1
                if first.is_empty():
                    first = specimen
                best_power = maxi(best_power, int(specimen.get("power", 0)))
        var card := _make_card(meta["color"])
        var art := PanelContainer.new()
        art.custom_minimum_size = Vector2(0, 76)
        var art_style := StyleBoxFlat.new()
        art_style.bg_color = Color("111923")
        art_style.border_color = meta["color"].darkened(0.2)
        art_style.set_border_width_all(1)
        art_style.set_corner_radius_all(5)
        art.add_theme_stylebox_override("panel", art_style)
        card.add_child(art)
        var sigil := Label.new()
        sigil.text = meta["symbol"]
        sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        sigil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        sigil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        sigil.add_theme_font_size_override("font_size", 42)
        sigil.add_theme_color_override("font_color", meta["color"])
        art.add_child(sigil)
        _add_card_label(card, str(first.get("name", "UNKNOWN")).to_upper(), 19, meta["color"], true)
        _add_card_label(card, str(meta["description"]), 12, Color("c9bfd4"))
        _add_card_label(card, "DISCOVERED  •  %d SPECIMENS" % count, 12, Color("f0dfb8"), true)
        _add_card_label(card, "BEST POWER: %d" % best_power, 13, Color("f0dfb8"), true)

    if discovered_count == 0:
        _add_card_label(listing, "No creatures discovered yet. Synthesize Vhor'Keth to begin your collection.", 13, Color("c9bfd4"))

    _make_section_title("RESONANCE SLOTS")
    for slot in range(3):
        var row := HBoxContainer.new()
        listing.add_child(row)
        var uid: int = int(economy.resonance_slots[slot])
        var label := Label.new()
        label.text = "SLOT %d: %s" % [slot + 1, _specimen_name(uid)]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.add_theme_color_override("font_color", Color("e2d9e8"))
        row.add_child(label)
        var assign := Button.new()
        assign.text = "ASSIGN"
        assign.disabled = selected_uid < 0 or not economy.resonance_unlocked()
        assign.pressed.connect(_assign.bind(slot))
        row.add_child(assign)
        var clear := Button.new()
        clear.text = "CLEAR"
        clear.disabled = uid < 0 or not economy.resonance_unlocked()
        clear.pressed.connect(_clear.bind(slot))
        row.add_child(clear)

    _make_section_title("SPECIMEN COLLECTION  •  SELECT ONE TO MANAGE")
    if economy.specimens.is_empty():
        _add_card_label(listing, "No specimens yet.", 13, Color("c9bfd4"))
    for specimen in economy.specimens:
        var uid: int = int(specimen.get("uid", -1))
        var trait_name := str(specimen.get("trait", ""))
        var rarity := str(specimen.get("rarity", "Common"))
        var accent := _rarity_color(rarity)
        var card := _make_card(accent)
        var entry := Button.new()
        entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
        entry.custom_minimum_size.y = 42
        entry.text = "%s  #%d   •   %s   •   POWER %d" % [
            specimen.get("name", "Unknown"), uid, rarity, int(specimen.get("power", 0))
        ]
        entry.add_theme_color_override("font_color", accent)
        entry.pressed.connect(_select.bind(uid))
        card.add_child(entry)
        _add_card_label(card, "TRAIT: %s — %s" % [trait_name, economy.trait_description(trait_name)], 12, Color("c9bfd4"))
        _add_card_label(card, "FUSIONS: %d/%d" % [int(specimen.get("fusions", 0)), economy.MAX_FUSIONS], 11, Color("b9a9c8"))

    var selected := _get_selected_specimen()
    if not selected.is_empty():
        _make_section_title("SELECTED SPECIMEN")
        var fusion := Button.new()
        fusion.text = "FUSE 3 DUPLICATES  •  +5% POWER"
        fusion.disabled = not economy.can_fuse(selected_uid)
        fusion.tooltip_text = "Consumes three other copies of this species. Maximum five fusions per specimen."
        fusion.pressed.connect(_fuse_selected)
        listing.add_child(fusion)
        var fusion_note := Label.new()
        fusion_note.text = "Requires 3 additional specimens of the same species. Fusion increases power only; it has no combat use yet."
        fusion_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        fusion_note.add_theme_color_override("font_color", Color("c9bfd4"))
        listing.add_child(fusion_note)

func _get_selected_specimen() -> Dictionary:
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) == selected_uid:
            return specimen
    return {}

func _specimen_name(uid: int) -> String:
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) == uid:
            return "%s #%d" % [specimen.get("name", "Unknown"), uid]
    return "EMPTY"

func _rarity_color(rarity: String) -> Color:
    match rarity:
        "Uncommon": return Color("9fe6aa")
        "Rare": return Color("8bbcff")
        "Legendary": return Color("f4c17d")
    return Color("f0eaf4")

func _select(uid: int) -> void:
    selected_uid = uid
    refresh()

func _assign(slot: int) -> void:
    if economy.assign_resonance(selected_uid, slot):
        refresh()

func _clear(slot: int) -> void:
    economy.clear_resonance(slot)
    refresh()

func _fuse_selected() -> void:
    if economy.fuse_specimen(selected_uid):
        refresh()
