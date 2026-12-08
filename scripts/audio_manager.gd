extends Node

const SAMPLE_RATE := 22050
const PLAYER_COUNT := 8
var players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var volume_db := -8.0
var muted := false
var next_player := 0

func _ready() -> void:
    for i in range(PLAYER_COUNT):
        var player := AudioStreamPlayer.new()
        player.name = "SFXPlayer%d" % i
        add_child(player)
        players.append(player)
    _build_sounds()

func _build_sounds() -> void:
    sounds["click"] = _make_tone(620.0, 0.055, 0.0, 0.16, 0.0)
    sounds["select"] = _make_tone(420.0, 0.12, 180.0, 0.12, 0.0)
    sounds["start"] = _make_tone(260.0, 0.22, 520.0, 0.18, 0.0)
    sounds["refine"] = _make_tone(480.0, 0.34, 720.0, 0.16, 0.0)
    sounds["synthesis"] = _make_tone(190.0, 0.52, 620.0, 0.2, 0.0)
    sounds["discovery"] = _make_chime()
    sounds["upgrade"] = _make_tone(330.0, 0.42, 880.0, 0.18, 0.0)
    sounds["error"] = _make_tone(180.0, 0.16, 110.0, 0.15, 0.0)

func _make_tone(start_hz: float, duration: float, end_hz: float, amplitude: float, noise_amount: float) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = SAMPLE_RATE
    wav.stereo = false
    var count := int(SAMPLE_RATE * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(SAMPLE_RATE)
        var progress := float(i) / maxf(1.0, float(count - 1))
        var frequency := lerpf(start_hz, end_hz, progress)
        var envelope := pow(1.0 - progress, 1.65) * minf(1.0, t * 70.0)
        var wave := sin(TAU * frequency * t) * 0.78 + sin(TAU * frequency * 2.01 * t) * 0.22
        var sample := clampf(wave * envelope * amplitude, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    wav.data = bytes
    return wav

func _make_chime() -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = SAMPLE_RATE
    wav.stereo = false
    var duration := 0.95
    var count := int(SAMPLE_RATE * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(SAMPLE_RATE)
        var envelope := exp(-t * 3.8) * minf(1.0, t * 45.0)
        var wave := sin(TAU * 523.25 * t) * 0.55
        wave += sin(TAU * 659.25 * t) * 0.38
        wave += sin(TAU * 783.99 * t) * 0.25
        var sample := clampf(wave * envelope * 0.18, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    wav.data = bytes
    return wav

func play_event(event_name: String) -> void:
    if muted or not sounds.has(event_name):
        return
    var player := players[next_player]
    next_player = (next_player + 1) % players.size()
    player.stop()
    player.stream = sounds[event_name]
    player.volume_db = volume_db
    player.play()

func set_volume(value: float) -> void:
    volume_db = clampf(value, -30.0, 0.0)

func set_muted(value: bool) -> void:
    muted = value
