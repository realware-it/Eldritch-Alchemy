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
    var saved_at := int(data.get("saved_at", Time.get_unix_time_from_system()))
    var elapsed := clampf(float(int(Time.get_unix_time_from_system()) - saved_at), 0.0, OFFLINE_CAP)
    offline_earned = production_rate() * elapsed
    essence += offline_earned
    lifetime_essence += offline_earned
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
        "saved_at": int(Time.get_unix_time_from_system())
    }))
