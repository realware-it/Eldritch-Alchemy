extends PanelContainer

var economy: RefCounted
var listing: VBoxContainer
var summary: Label
var selected_uid: int = -1

func setup(source:RefCounted) -> void:
    economy = source

func _ready() -> void:
    visible = false
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("141622")
    style.border_color = Color("83699d")
    style.set_border_width_all(3)
    style.set_content_margin_all(12)
    add_theme_stylebox_override("panel",style)
    var root := VBoxContainer.new()
    add_child(root)
    var header := HBoxContainer.new()
    root.add_child(header)
    var title := Label.new()
    title.text = "FORBIDDEN BESTIARY"
    title.add_theme_color_override("font_color",Color("e0bf87"))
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
    listing.add_theme_constant_override("separation",8)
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
    summary.text = "SPECIMENS %d  |  KNOWLEDGE %d  |  ESSENCE BONUS +%.0f%%" % [economy.specimens.size(),economy.knowledge,economy.resonance_bonus()*100.0]
    var slot_title := Label.new()
    slot_title.text = "RESONANCE SLOTS  (select a specimen below)"
    listing.add_child(slot_title)
    for slot in range(3):
        var row := HBoxContainer.new()
        listing.add_child(row)
        var label := Label.new()
        var uid: int = int(economy.resonance_slots[slot])
        label.text = "SLOT %d: %s" % [slot+1,_specimen_name(uid)]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var assign := Button.new()
        assign.text = "ASSIGN"
        assign.disabled = selected_uid < 0
        assign.pressed.connect(_assign.bind(slot))
        row.add_child(assign)
        var clear := Button.new()
        clear.text = "CLEAR"
        clear.disabled = uid < 0
        clear.pressed.connect(_clear.bind(slot))
        row.add_child(clear)
    var heading := Label.new()
    heading.text = "COLLECTION  (tap to select)"
    listing.add_child(heading)
    if economy.specimens.is_empty():
        var empty := Label.new()
        empty.text = "No specimens yet. Synthesize your first creature!"
        listing.add_child(empty)
    for specimen in economy.specimens:
        var uid: int = int(specimen.get("uid",-1))
        var entry := Button.new()
        entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
        entry.text = "%s #%d  |  %s  |  POWER %d\nTRAIT: %s" % [specimen.get("name","Unknown"),uid,specimen.get("rarity","Common"),int(specimen.get("power",0)),specimen.get("trait","")]
        entry.modulate = _rarity_color(str(specimen.get("rarity","Common")))
        if uid == selected_uid:
            entry.text = "[SELECTED] " + entry.text
        entry.pressed.connect(_select.bind(uid))
        listing.add_child(entry)

func _specimen_name(uid:int) -> String:
    for specimen in economy.specimens:
        if int(specimen.get("uid",-1)) == uid:
            return "%s #%d" % [specimen.get("name","Unknown"),uid]
    return "EMPTY"

func _rarity_color(rarity:String) -> Color:
    match rarity:
        "Uncommon": return Color("9fe6aa")
        "Rare": return Color("8bbcff")
        "Legendary": return Color("f4c17d")
    return Color.WHITE

func _select(uid:int) -> void:
    selected_uid = uid
    refresh()

func _assign(slot:int) -> void:
    if economy.assign_resonance(selected_uid,slot):
        refresh()

func _clear(slot:int) -> void:
    economy.clear_resonance(slot)
    refresh()
