class_name Sfx
extends Node
## Every sound is made from maths at start-up, so there are no audio files.

const RATE := 22050

var muted := false
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}


func _ready() -> void:
	_make("clang", 0.16, func(t: float) -> float: return (sin(t * 5200.0) * 0.4 + sin(t * 8130.0) * 0.3 + _noise() * 0.25) * exp(-t * 32.0))
	_make("twang", 0.2, func(t: float) -> float: return sin(t * (900.0 - t * 1800.0)) * exp(-t * 26.0) * 0.6)
	_make("beam", 0.22, func(t: float) -> float: return (sin(t * 4200.0 + sin(t * 260.0) * 3.0)) * 0.16 * minf(1.0, t * 60.0) * exp(-t * 9.0))
	_make("boom", 0.8, func(t: float) -> float: return (_noise() * exp(-t * 7.0) + sin(t * (420.0 - t * 300.0)) * 1.2 * exp(-t * 5.0)) * 0.8)
	_make("build", 0.3, func(t: float) -> float: return (sin(t * 760.0) * exp(-t * 26.0) + (sin(t * 1020.0) * exp(-(t - 0.12) * 30.0) if t > 0.12 else 0.0) + _noise() * 0.2 * exp(-t * 40.0)) * 0.8)
	_make("fall", 0.7, func(t: float) -> float: return _noise() * exp(-t * 5.0) * (0.6 + 0.4 * sin(t * 90.0)) * 0.8)
	_make("whoosh", 0.35, func(t: float) -> float: return _noise() * minf(1.0, t * 18.0) * exp(-t * 11.0) * 0.6)
	_make("hex", 0.3, func(t: float) -> float: return sin(t * 1900.0 + sin(t * 95.0) * 7.0) * exp(-t * 11.0) * 0.35)
	_make("roar", 1.1, func(t: float) -> float: return (sin(t * (520.0 - t * 260.0) + sin(t * 190.0) * 4.0) * 0.5 * exp(-t * 3.0) + _noise() * 0.75 * minf(1.0, t * 9.0) * exp(-t * 3.6)) * minf(1.0, t * 30.0))
	_make("great_roar", 2.2, func(t: float) -> float: return (sin(t * (300.0 - t * 70.0) + sin(t * 118.0) * 5.0) * 0.7 + sin(t * (151.0 - t * 30.0)) * 0.5 + _noise() * 0.5 * exp(-t * 1.4)) * minf(1.0, t * 7.0) * minf(1.0, (2.2 - t) * 1.6) * 0.85)
	_make("thud", 0.5, func(t: float) -> float: return (sin(t * (360.0 - t * 300.0)) * 1.1 * exp(-t * 9.0) + _noise() * 0.5 * exp(-t * 16.0)) * 0.9)
	_make("creak", 0.45, func(t: float) -> float: return (sin(t * 620.0 + sin(t * 74.0) * 6.0) * 0.3 * exp(-t * 5.0) + (_noise() * 0.5 * exp(-(t - 0.3) * 16.0) if t > 0.3 else 0.0)) * minf(1.0, t * 40.0) * 0.8)
	_make("boing", 0.32, func(t: float) -> float: return sin(t * (1500.0 + t * 2600.0) + sin(t * 170.0) * 2.2) * exp(-t * 9.0) * 0.45 * minf(1.0, t * 80.0))
	_make("tap", 0.07, func(t: float) -> float: return sin(t * 3300.0) * exp(-t * 70.0) * 0.4)
	_make("horn", 1.3, func(t: float) -> float:
		var f := 740.0 if t < 0.35 else 987.0
		return (sin(t * f) + sin(t * f * 2.0) * 0.5 + sin(t * f * 3.0) * 0.3) * 0.28 * minf(1.0, t * 14.0) * minf(1.0, (1.3 - t) * 3.0))
	_make("baa", 0.55, func(t: float) -> float: return sin(t * 2500.0 + sin(t * 52.0) * 5.0) * (0.6 + 0.4 * sin(t * 52.0)) * 0.4 * minf(1.0, t * 20.0) * minf(1.0, (0.55 - t) * 6.0))
	_make("win", 1.4, func(t: float) -> float:
		var notes: Array[float] = [1642.0, 2069.0, 2460.0, 3284.0]
		var i := mini(3, int(t / 0.17))
		return (sin(t * notes[i]) + sin(t * notes[i] * 2.0) * 0.3) * 0.35 * exp(-(t - i * 0.17) * 3.0))
	_make("lose", 1.4, func(t: float) -> float:
		var notes: Array[float] = [1232.0, 1036.0, 821.0]
		var i := mini(2, int(t / 0.3))
		return (sin(t * notes[i]) + sin(t * notes[i] * 2.0) * 0.4) * 0.35 * exp(-(t - i * 0.3) * 2.6))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _noise() -> float:
	return randf() * 2.0 - 1.0


func _make(sound_name: String, seconds: float, wave: Callable) -> void:
	var bytes := PackedByteArray()
	var n := int(seconds * RATE)
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE), -1.0, 1.0) * 24000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	_sounds[sound_name] = s


## The same sound never piles up: at most one every `gap` seconds.
func play(sound_name: String, volume := 0.0, gap := 0.06) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if muted or now - _last.get(sound_name, -9.0) < gap:
		return
	_last[sound_name] = now
	for p in _players:
		if not p.playing:
			p.stream = _sounds[sound_name]
			p.volume_db = volume
			p.pitch_scale = randf_range(0.93, 1.07)
			p.play()
			return


func on_events(list: Array) -> void:
	for e: Dictionary in list:
		match str(e.e):
			"swing":
				play("clang", -15.0, 0.09)
				if e.get("boing", false):
					play("boing", -13.0, 0.22)
			"shot":
				match str(e.k):
					"fire": play("whoosh", -12.0, 0.1)
					"hex": play("hex", -16.0, 0.12)
					"rock": play("tap", -12.0, 0.1)
					"boulder", "comet":
						play("creak", -7.0, 0.1)
						get_tree().create_timer(float(e.t)).timeout.connect(func() -> void: play("thud", -5.0, 0.08))
					"pot": play("whoosh", -14.0, 0.12)
					"bolt": play("twang", -11.0, 0.08)
					_: play("twang", -16.0, 0.08)
			"block": play("tap", -13.0, 0.1)
			"geared", "upgraded": play("build", -5.0)
			"foom": play("roar", -3.0) if float(e.r) > 1.0 else play("whoosh", -9.0, 0.1)
			"downed": play("fall", -4.0)
			"hatched": play("roar", -7.0)
			"roar", "mother": play("great_roar", -1.0, 0.5)
			"mother_lands": play("boom", -2.0)
			"calmed": play("win", -5.0)
			"aim": get_tree().create_timer(float(e.wait)).timeout.connect(func() -> void: play("boom", -4.0, 0.1))
			"shift", "swap": play("hex", -5.0, 0.1)
			"fox": play("win", -12.0)
			"fox_caught": play("win", -5.0)
			"burrow", "bump": play("thud", -9.0, 0.1)
			"hop": play("tap", -16.0, 0.1)
			"dust": play("whoosh", -7.0, 0.1)
			"kraken_grab":
				play("great_roar", -9.0, 0.5)
				for i in 3:
					get_tree().create_timer(0.7 + i * 0.7).timeout.connect(func() -> void: play("creak", -5.0, 0.1))
				if not e.get("holds", false):
					get_tree().create_timer(float(e.t) * 0.6).timeout.connect(func() -> void: play("fall", -2.0))
			"swam": play("fall", -8.0)
			"kraken_peek": play("whoosh", -17.0, 1.0)
			"slam": play("fall", -5.0, 0.1)
			"pool", "kraken_caged": play("win", -4.0)
			"kraken_ready": play("great_roar", -8.0, 0.5)
			"bubbles": play("whoosh", -12.0, 0.2)
			"rustled", "sheep_back", "lamb", "unmasked": play("baa", -7.0, 0.1)
			"meadow": play("baa", -10.0, 0.3)
			"hushed": play("whoosh", -11.0, 0.3)
			"huffed": play("great_roar", -6.0, 0.3)
			"crumbled": play("thud", -4.0, 0.1)
			"crystal_grows": play("win", -5.0, 0.2)
			"mended", "crops_grow": play("win", -9.0, 0.1)
			"climbed": play("creak", -5.0, 0.1)
			"grave", "risen", "digs": play("thud", -17.0, 0.2)
			"roll", "stomp", "giant_calm": play("boom", -3.0, 0.1)
			"giant": play("great_roar", -5.0, 0.5)
			"giant_tired": play("creak", -4.0)
			"giant_helps": play("win", -4.0)
			"spring", "crash": play("build", -5.0, 0.1)
			"bell": play("clang", -2.0, 0.5)
			"ambush": play("horn", -4.0)
			"ram_hit", "kings_stone", "gate_down": play("boom" if e.e != "ram_hit" else "thud", -2.0, 0.1)
			"sally": play("horn", -9.0, 0.6)
			"tower_taken", "rises", "grail_taken": play("win", -6.0, 0.2)
			"grail", "grail_given":
				play("win", -1.0)
				get_tree().create_timer(0.9).timeout.connect(func() -> void: play("win", -3.0))
			"kneels": play("lose", -7.0)
			"lance": play("horn", -5.0, 0.3)
			"charge": play("creak", -5.0, 0.1)
			"freed", "aboard", "ship_grows", "wood_grows", "fort_taken": play("win", -5.0)
			"timber":
				play("creak", -2.0)
				get_tree().create_timer(float(e.t)).timeout.connect(func() -> void: play("boom", -3.0, 0.1))
			"boat_hit": play("thud", -12.0, 0.1)
			"boat_sunk": play("fall", -3.0)
			"cast_off": play("horn", -9.0)
			"gunboat": play("horn", -5.0)
			"hammer": play("tap", -13.0, 0.4)
			"alight": play("whoosh", -5.0)
			"ashore":
				play("fall", -8.0)
				play("horn", -7.0)
			"lucky": play("win", -5.0)
			"ship": play("horn", -2.0)
			"net": play("whoosh", -6.0)
			"unnet", "egg_back": play("build", -6.0)
			"egg_taken": play("hex", -8.0)
			"egg_gone": play("lose", -10.0)
			"sunk": play("fall", -6.0)
			"repaired", "sold", "claimed": play("build", -9.0)
			"sheltered": play("build", -9.0)
			"relic", "found": play("win", -9.0)
			"level": play("win", -14.0, 0.6)
			"loot": play("build", -12.0, 0.1)
			"beam": play("beam", -15.0, 0.17)
			"boom": play("boom", -4.0)
			"built", "recruit": play("build", -6.0)
			"fell": play("fall", -5.0)
			"boat": play("horn", -13.0, 2.0)
			"sheep": play("baa", -9.0)
			"cleared", "won": play("win", -9.0)
			"lost": play("lose", -8.0)
