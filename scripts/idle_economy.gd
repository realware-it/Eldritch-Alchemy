extends RefCounted
class_name IdleEconomy

const SAVE_PATH := "user://eldritch_save.json"
const BASE_RATE := 5.0
const RATE_GROWTH := 1.18
const COST_GROWTH := 1.35
const OFFLINE_CAP := 28800.0

var essence: float = 0.0
var extractor_level: int = 1
var lifetime_essence: float = 0.0
var offline_earned: float = 0.0
var autosave_elapsed: float = 0.0
const REAGENTS := {
    "void_ichor": {"name":"Void Ichor", "cost":100.0, "seconds":15.0},
    "sepulchral_salts": {"name":"Sepulchral Salts", "cost":150.0, "seconds":20.0},
    "astral_residue": {"name":"Astral Residue", "cost":250.0, "seconds":30.0}
}
var inventory: Dictionary = {"void_ichor":0, "sepulchral_salts":0, "astral_residue":0}
var refining_id: String = ""
var refining_remaining: float = 0.0

func start_refining(id:String) -> bool:
    if refining_id != "" or not REAGENTS.has(id):
        return false
    var recipe: Dictionary = REAGENTS[id]
    if essence < float(recipe["cost"]):
        return false
    essence -= float(recipe["cost"])
    refining_id = id
    refining_remaining = float(recipe["seconds"])
    save_game()
    return true

func advance_refining(seconds:float) -> void:
    if refining_id == "":
        return
    refining_remaining -= seconds
    if refining_remaining <= 0.0:
        inventory[refining_id] = int(inventory.get(refining_id,0)) + 1
        refining_id = ""
        refining_remaining = 0.0


func production_rate() -> float:
    return BASE_RATE * pow(RATE_GROWTH, extractor_level - 1)

func upgrade_cost() -> int:
    return maxi(1, int(ceil(25.0 * pow(COST_GROWTH, extractor_level - 1))))

func buy_upgrade() -> bool:
    var price := upgrade_cost()
    if essence < price:
        return false
    essence -= price
    extractor_level += 1
    save_game()
    return true

func tick(delta: float) -> void:
    var gained := production_rate() * delta
    essence += gained
    lifetime_essence += gained
    advance_refining(delta)
    autosave_elapsed += delta
    if autosave_elapsed >= 15.0:
        autosave_elapsed = 0.0
        save_game()

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not (parsed is Dictionary):
        return
    var data: Dictionary = parsed
    if int(data.get("version", 0)) != 1:
        return
    essence = maxf(0.0, float(data.get("essence", 0.0)))
    extractor_level = clampi(int(data.get("extractor_level", 1)), 1, 10000)
    lifetime_essence = maxf(essence, float(data.get("lifetime_essence", essence)))
    var saved_inventory: Variant = data.get("inventory", {})
    if saved_inventory is Dictionary:
        for id in REAGENTS:
            inventory[id] = maxi(0,int(saved_inventory.get(id,0)))
    refining_id = str(data.get("refining_id",""))
    if not REAGENTS.has(refining_id):
        refining_id = ""
    refining_remaining = maxf(0.0,float(data.get("refining_remaining",0.0)))
    var saved_at := int(data.get("saved_at", Time.get_unix_time_from_system()))
    var elapsed := clampf(float(int(Time.get_unix_time_from_system()) - saved_at), 0.0, OFFLINE_CAP)
    offline_earned = production_rate() * elapsed
    essence += offline_earned
    lifetime_essence += offline_earned
    advance_refining(elapsed)
    save_game()

func save_game() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Unable to save: " + SAVE_PATH)
        return
    file.store_string(JSON.stringify({
        "version": 1,
        "essence": essence,
        "extractor_level": extractor_level,
        "lifetime_essence": lifetime_essence,
        "inventory": inventory,
        "refining_id": refining_id,
        "refining_remaining": refining_remaining,
        "saved_at": int(Time.get_unix_time_from_system())
    }))
