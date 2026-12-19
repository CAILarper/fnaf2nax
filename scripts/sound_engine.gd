extends Node

# Real WAV audio asset player with layered ambient loops + random night dread SFX
var muted: bool = false
var volume: float = 0.85
var ambient_volume: float = 0.85

var _streams: Dictionary = {}
var _ac_player: AudioStreamPlayer
var _vent_player: AudioStreamPlayer
var _hum_player: AudioStreamPlayer
var _menu_music_player: AudioStreamPlayer
var _sfx_pool: Array = []
var _sfx_cursor: int = 0

var _ac_target: float = 0.0
var _vent_target: float = 0.0
var _hum_target: float = 0.0
var _menu_music_target: float = 0.0
var _hover_cd: float = 0.0

const POOL_SIZE: int = 16
const SOUND_FILES: Array = [
	"ambient_ac", "ambient_vent", "ambient_hum", "menu_horror_music",
	"ui_hover", "ui_click",
	"amb_creak", "amb_sub_rumble", "amb_glass_tap", "amb_wind_howl", "amb_whisper", "amb_footstep_far",
	"amb_pipe_clang", "amb_static_burst", "amb_door_rattle",
	"vis_ded_cough", "vis_ussr_grunt", "vis_tumba_thud", "vis_mom_sigh",
	"scanner", "give", "notify", "footstep_heavy", "footstep_light",
	"heartbeat", "cam_click", "lure_chime", "error_alarm", "reboot_done",
	"gazyava_sip", "banish", "phone_beep", "victory", "fired_ending",
	"screamer_ded", "screamer_carriers", "screamer_ussr",
	"screamer_tumba", "screamer_mom", "screamer_platon", "screamer_cola",
]

const AMBIENT_EVENTS_DESK: Array = [
	"amb_creak", "amb_sub_rumble", "amb_glass_tap", "amb_wind_howl", "amb_whisper", "amb_footstep_far",
	"amb_pipe_clang", "amb_static_burst", "amb_door_rattle",
]
const AMBIENT_EVENTS_WAREHOUSE: Array = [
	"amb_creak", "amb_sub_rumble", "amb_wind_howl", "amb_whisper", "amb_pipe_clang", "amb_door_rattle",
]

func _ready() -> void:
	muted = bool(SaveManager.settings.get("muted", false))
	volume = float(SaveManager.settings.get("volume", 0.85))
	ambient_volume = float(SaveManager.settings.get("ambient_volume", 0.85))

	for sname in SOUND_FILES:
		var path: String = "res://assets/audio/%s.wav" % str(sname)
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path) as AudioStream
			if st != null:
				_streams[str(sname)] = st

	_ac_player = _make_loop_player("ambient_ac")
	_vent_player = _make_loop_player("ambient_vent")
	_hum_player = _make_loop_player("ambient_hum")
	_menu_music_player = _make_loop_player("menu_horror_music")

	for _i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

func _make_loop_player(sname: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	if _streams.has(sname):
		var st: AudioStream = _streams[sname]
		if st is AudioStreamWAV:
			var wav: AudioStreamWAV = st.duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
			p.stream = wav
		else:
			p.stream = st
		p.volume_db = -80.0
		p.play()
	return p

func _process(delta: float) -> void:
	if _hover_cd > 0.0:
		_hover_cd = maxf(0.0, _hover_cd - delta)
	var master: float = 0.0 if muted else clampf(volume, 0.0, 1.0)
	var amb: float = master * clampf(ambient_volume, 0.0, 1.0)
	_update_loop_vol(_ac_player, _ac_target * 0.56 * amb, delta)
	_update_loop_vol(_vent_player, _vent_target * 0.52 * amb, delta)
	_update_loop_vol(_hum_player, _hum_target * 0.48 * amb, delta)
	_update_loop_vol(_menu_music_player, _menu_music_target * 0.68 * master, delta)

func _update_loop_vol(p: AudioStreamPlayer, linear_target: float, delta: float) -> void:
	if p == null or p.stream == null:
		return
	var target_db: float = -80.0 if linear_target <= 0.002 else linear_to_db(linear_target)
	p.volume_db = lerpf(p.volume_db, target_db, clampf(delta * 4.0, 0.0, 1.0))

func apply_volume(is_muted: bool, vol: float, amb_vol: float = -1.0) -> void:
	muted = is_muted
	volume = clampf(vol, 0.0, 1.0)
	if amb_vol >= 0.0:
		ambient_volume = clampf(amb_vol, 0.0, 1.0)

func set_ambient(ac_lvl: float, vent_lvl: float, hum_lvl: float) -> void:
	_ac_target = clampf(ac_lvl, 0.0, 1.0)
	_vent_target = clampf(vent_lvl, 0.0, 1.0)
	_hum_target = clampf(hum_lvl, 0.0, 1.0)

func set_menu_music(active: bool, level: float = 1.0) -> void:
	_menu_music_target = clampf(level, 0.0, 1.0) if active else 0.0

func play_random_ambience(in_warehouse: bool = false) -> void:
	if muted or ambient_volume <= 0.02:
		return
	var pool: Array = AMBIENT_EVENTS_WAREHOUSE if in_warehouse else AMBIENT_EVENTS_DESK
	var pick: String = str(pool[randi() % pool.size()])
	var pitch: float = 0.85 + randf() * 0.30
	var lv: float = (0.36 + randf() * 0.32) * ambient_volume
	_play_sfx(pick, lv, pitch)

func _play_sfx(sname: String, linear_vol: float = 1.0, pitch: float = 1.0) -> void:
	if muted or not _streams.has(sname) or _sfx_pool.size() == 0:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	p.stream = _streams[sname]
	p.pitch_scale = maxf(0.2, pitch)
	var amp: float = clampf(volume * linear_vol, 0.001, 1.5)
	p.volume_db = linear_to_db(amp)
	p.play()

func tone(_freq: float, _dur: float, _kind: String = "sine", vol: float = 0.14, _pan: float = 0.0, _end_freq: float = -1.0, _delay: float = 0.0) -> void:
	_play_sfx("notify", clampf(vol * 2.5, 0.15, 0.8), clampf(_freq / 880.0, 0.4, 1.8))

func noise_burst(_dur: float, vol: float = 0.12, _filter_freq: float = 1200.0, _pan: float = 0.0, _delay: float = 0.0) -> void:
	_play_sfx("cam_click", clampf(vol * 2.5, 0.15, 0.7))

func scanner() -> void:
	_play_sfx("scanner", 0.9)

func give() -> void:
	_play_sfx("give", 0.95)

func notify(_pan: float = 0.0) -> void:
	_play_sfx("notify", 0.85)

func footstep(heavy: bool = false, muted_by_dressing: bool = false, _pan: float = 0.0) -> void:
	var mult: float = 0.3 if muted_by_dressing else 1.0
	_play_sfx("footstep_heavy" if heavy else "footstep_light", 0.9 * mult)

func ded_cough() -> void:
	_play_sfx("vis_ded_cough", 0.78, 0.92 + randf() * 0.16)

func ussr_grunt() -> void:
	_play_sfx("vis_ussr_grunt", 0.82, 0.90 + randf() * 0.18)

func tumba_thud() -> void:
	_play_sfx("vis_tumba_thud", 0.88, 0.92 + randf() * 0.14)

func mom_sigh() -> void:
	_play_sfx("vis_mom_sigh", 0.76, 0.94 + randf() * 0.14)

func heartbeat(intensity: float = 0.7) -> void:
	_play_sfx("heartbeat", clampf(0.45 + intensity * 0.55, 0.4, 1.0))

func cam_click() -> void:
	_play_sfx("cam_click", 0.75)

func ui_hover() -> void:
	if _hover_cd > 0.0:
		return
	_hover_cd = 0.045
	_play_sfx("ui_hover", 0.36, 0.94 + randf() * 0.14)

func ui_click() -> void:
	_play_sfx("ui_click", 0.56, 0.96 + randf() * 0.08)

func lure_chime(_pan: float = 0.35) -> void:
	_play_sfx("lure_chime", 0.9)

func error_alarm() -> void:
	_play_sfx("error_alarm", 0.85)

func reboot_done() -> void:
	_play_sfx("reboot_done", 0.9)

func gazyava_sip() -> void:
	_play_sfx("gazyava_sip", 0.9)

func banish() -> void:
	_play_sfx("banish", 0.95)

func phone_beep() -> void:
	_play_sfx("phone_beep", 0.7)

func screamer(who: String = "ded") -> void:
	var key: String = "screamer_%s" % who
	if not _streams.has(key):
		key = "screamer_ded"
	_play_sfx(key, 1.15)

func victory() -> void:
	_play_sfx("victory", 0.95)

func fired_ending() -> void:
	_play_sfx("fired_ending", 0.95)
