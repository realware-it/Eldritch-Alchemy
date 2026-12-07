extends PanelContainer

var economy: RefCounted
var listing: VBoxContainer
var summary: Label
var selected_uid: int = -1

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
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close := Button.new()
    close.text = "X"
    close.pressed.connect(func(): visible = false)
    header.add_child(close)
    summary = Label.new()
    root.add_child(summary)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(scroll)
    listing = VBoxContainer.new()
    listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.add_theme_constant_override("separation", 8)
    scroll.add_child(listing)

func open_bestiary() -> void:
    visible = true
    refresh()

func refresh() -> void:
    if listing == null:
        return
    for child in listing.get_children():
        child.queue_free()
        listing.remove_child(child)
    var bonus_text := "RESONANCE LOCKED — discover Omm'Raal"
    if economy.resonance_unlocked():
        bonus_text = "BONUSES  •  ESSENCE +%.0f%%  |  REFINING -%.0f%%  |  SYNTHESIS -%.0f%%" % [
            economy.resonance_bonus() * 100.0,
            economy.refining_speed_bonus() * 100.0,
            economy.synthesis_speed_bonus() * 100.0
        ]
    summary.text = "SPECIMENS %d  |  KNOWLEDGE %d\n%s" % [economy.specimens.size(), economy.knowledge, bonus_text]

    var slot_title := Label.new()
    slot_title.text = "RESONANCE SLOTS"
    listing.add_child(slot_title)
    for slot in range(3):
        var row := HBoxContainer.new()
        listing.add_child(row)
        var label := Label.new()
        var uid: int = int(economy.resonance_slots[slot])
        label.text = "SLOT %d: %s" % [slot + 1, _specimen_name(uid)]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var assign := Button.new()
        assign.text = "ASSIGN"
        assign.disabled = selected_uid < 0 or not economy.resonance_unlocked()
        assign.tooltip_text = "Discover Omm'Raal to unlock resonance."
        assign.pressed.connect(_assign.bind(slot))
        row.add_child(assign)
        var clear := Button.new()
        clear.text = "CLEAR"
        clear.disabled = uid < 0 or not economy.resonance_unlocked()
        clear.pressed.connect(_clear.bind(slot))
        row.add_child(clear)

    var heading := Label.new()
    heading.text = "COLLECTION  •  SELECT A SPECIMEN"
    listing.add_child(heading)
    if economy.specimens.is_empty():
        var empty := Label.new()
        empty.text = "No specimens yet. Synthesize Vhor'Keth first."
        listing.add_child(empty)

    for specimen in economy.specimens:
        var uid: int = int(specimen.get("uid", -1))
        var trait_name := str(specimen.get("trait", ""))
        var entry := Button.new()
        entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
        entry.text = "%s #%d  |  %s  |  POWER %d  |  FUSIONS %d/%d\nTRAIT: %s — %s" % [
            specimen.get("name", "Unknown"), uid, specimen.get("rarity", "Common"),
            int(specimen.get("power", 0)), int(specimen.get("fusions", 0)),
            economy.MAX_FUSIONS, trait_name, economy.trait_description(trait_name)
        ]
        entry.modulate = _rarity_color(str(specimen.get("rarity", "Common")))
        if uid == selected_uid:
            entry.text = "[SELECTED] " + entry.text
        entry.pressed.connect(_select.bind(uid))
        listing.add_child(entry)

    var selected := _get_selected_specimen()
    if not selected.is_empty():
        var fusion := Button.new()
        fusion.text = "FUSE 3 DUPLICATES  •  +5% POWER"
        fusion.disabled = not economy.can_fuse(selected_uid)
        fusion.tooltip_text = "Consumes three other copies of this species. Maximum five fusions per specimen."
        fusion.pressed.connect(_fuse_selected)
        listing.add_child(fusion)
        var fusion_note := Label.new()
        fusion_note.text = "Fusion consumes 3 additional specimens of the selected species."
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
    return Color.WHITE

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
