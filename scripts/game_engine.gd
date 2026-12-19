class_name GameEngine
extends RefCounted

# Complete simulation and AI engine ported from src/game/engine.ts
var viewport_w: float = 1280.0
var viewport_h: float = 720.0

var phase: String = "menu" # menu | intro_newspaper | playing | paused | screamer | gameover | victory | ending
var ending_type: String = "fired" # fired | vkusno | fire
var night: int = 1
var is_custom_night: bool = false
var is_secret_night_7: bool = false
var last_custom_ai: Dictionary = {}
var ai: Dictionary = GameData.copy_ai(GameData.NIGHT_PRESETS[1])
var time_elapsed: float = 0.0
var ending_time: float = 0.0
var orders_this_night: int = 0
var lures_this_night: int = 0
var _ambient_event_timer: float = 9.0
var _secret_intro_pending: bool = false

var location: String = "desk" # desk | warehouse | underDesk
var dive_progress: float = 0.0
var target_dive: float = 0.0
var view_yaw: float = 0.0

var cameras_open: bool = false
var repair_open: bool = false
var active_cam: int = 1
var tablet_mode: String = "cams" # cams | service

var active_order: Dictionary = {} # {} if none, else {owner, shelf_index, code, picked_up}
var parcel_zones: Array = []

var mouse_x: float = 640.0
var mouse_y: float = 360.0
var mouse_down: bool = false
var flashlight_on: bool = false
var holding_tumba: bool = false
var hover_closet: bool = false
var hover_repair: bool = false

var battery: float = 100.0
var bat_lock: bool = false
var noise: float = 8.0
var vent_on: bool = false
var gazyava_charges: int = 1
var lure_cooldown: float = 0.0
var lure_active_cam: int = 0
var lure_active_timer: float = 0.0

var sys_error: Dictionary = {"cams": false, "vent": false, "power": false}
var sys_rebooting: String = "" # "" | cams | vent | power | all
var sys_reboot_prog: float = 0.0
var sys_error_cooldown: float = 24.0

var cam_glitch: float = 0.0
var cam_burst: float = 0.0
var cam_glitch_cd: float = 12.0
var last_cam_seen: int = 1
var hit_flash: float = 0.0
var screen_pulse: float = 0.0
var heartbeat_timer: float = 0.0

var stink: float = 0.0
var cold: float = 0.0
var speech_speaker: String = ""
var speech_text: String = ""
var speech_timer: float = 0.0
var speech_priority: int = 0

var screamer_who: String = ""
var screamer_timer: float = 0.0
var screamer_reason: String = ""

var phone_tip: Dictionary = {} # {} or {night, title, lines, timer, duration, dismissed}

var menu_idx: int = 0
var menu_switch_timer: float = 4.2
var menu_twitch_timer: float = 2.0
var menu_twitch_dur: float = 0.0
var menu_grimace: int = 0

var ded: Dictionary = {"state": "away", "timer": 8.0, "typed": 0.0, "scanned": false, "anim": 0.0}
var carriers: Dictionary = {"state": "away", "timer": 18.0, "stand_timer": 6.5, "exposed_timer": 0.0, "hide_elapsed": 0.0, "quote_timer": 0.0, "anim": 0.0}
var ussr: Dictionary = {"state": "away", "timer": 14.0, "scanned": false, "check_timer": 0.0, "praise_timer": 0.0, "angry_timer": 0.0, "anim": 0.0}
var tumba: Dictionary = {"state": "away", "timer": 22.0, "scanned": false, "carry_progress": 0.0, "patience": 15.0, "anim": 0.0}
var mom: Dictionary = {"state": "away", "timer": 16.0, "scanned": false, "items_total": 6, "items_given": 0, "dress_timer": 0.0, "noise_timer": 0.0, "will_be_angry": false, "redness": 0.0, "angry_timer": 0.0, "anim": 0.0, "fake_red_timer": 0.0}
var platon: Dictionary = {"time_since_warehouse": 0.0, "state": "idle", "side": 1, "stare_timer": 0.0, "appear_timer": 0.0, "anim": 0.0}

var cola_bottles: Array = []
var running_colas: Array = []
var cola_spawn_timer: float = 12.0
var spirit_timer: float = 18.0

var snow: Array = []
var end_title: String = ""
var end_reason: String = ""
var end_victory: bool = false

func _init() -> void:
	_init_snow()
	_reset_bottles()

func _init_snow() -> void:
	snow.clear()
	for _i in range(64):
		snow.append({
			"x": randf(),
			"y": randf(),
			"r": 1.4 + randf() * 2.8,
			"vy": 0.06 + randf() * 0.14,
		})

func _reset_bottles() -> void:
	cola_bottles = [
		{"present": true, "has_spirit": false, "spirit_prog": 0.0},
		{"present": true, "has_spirit": false, "spirit_prog": 0.0},
		{"present": true, "has_spirit": false, "spirit_prog": 0.0},
	]
	running_colas.clear()

func set_viewport(w: float, h: float) -> void:
	viewport_w = maxf(320.0, w)
	viewport_h = maxf(240.0, h)

func get_preset_for_night(night_num: int) -> Dictionary:
	var diff: String = str(SaveManager.settings.get("difficulty", "normal"))
	var base: Dictionary = GameData.copy_ai(GameData.NIGHT_PRESETS.get(clampi(night_num, 1, 5), GameData.NIGHT_PRESETS[1]))
	var mult: float = 1.0
	if diff == "easy":
		mult = 0.78
	elif diff == "hard":
		mult = 1.18
	for k in base.keys():
		var v: int = int(base[k])
		if v > 0:
			base[k] = clampi(int(round(float(v) * mult)), 1, 20)
	return base

func is_counter_empty() -> bool:
	var ded_busy: bool = ded["state"] == "approaching" or ded["state"] == "typing" or ded["state"] == "ready"
	var car_busy: bool = carriers["state"] == "outside" or carriers["state"] == "atDesk"
	var ussr_busy: bool = ussr["state"] == "approaching" or ussr["state"] == "waiting" or ussr["state"] == "checking" or ussr["state"] == "praising" or ussr["state"] == "angry"
	var tumba_busy: bool = tumba["state"] == "approaching" or tumba["state"] == "waiting" or tumba["state"] == "carrying"
	var mom_busy: bool = mom["state"] == "approaching" or mom["state"] == "waiting" or mom["state"] == "giving" or mom["state"] == "angry"
	return not (ded_busy or car_busy or ussr_busy or tumba_busy or mom_busy)

func show_speech(speaker: String, text: String, dur: float = 3.2, priority: int = 1) -> void:
	if speech_timer > 0.0 and priority < speech_priority:
		return
	speech_speaker = speaker
	speech_text = text
	speech_timer = dur
	speech_priority = priority

func start_intro_newspaper() -> void:
	phase = "intro_newspaper"
	cameras_open = false
	repair_open = false
	flashlight_on = false
	holding_tumba = false
	SoundEngine.set_ambient(0.0, 0.0, 0.08)
	SoundEngine.set_menu_music(true, 0.72)
	SoundEngine.cam_click()

func finish_intro_newspaper() -> void:
	start_night(1)

func start_secret_intro() -> void:
	is_secret_night_7 = false
	_secret_intro_pending = true
	phase = "screamer"
	screamer_who = "platon"
	screamer_reason = ""
	screamer_timer = 1.65
	cameras_open = false
	repair_open = false
	flashlight_on = false
	holding_tumba = false
	SoundEngine.set_ambient(0.0, 0.0, 0.0)
	SoundEngine.set_menu_music(false)
	SoundEngine.screamer("platon")

func start_secret_night_7() -> void:
	_secret_intro_pending = false
	is_secret_night_7 = true
	is_custom_night = false
	night = 7
	ai = GameData.make_night_7_ai()
	_reset_shift_state()
	show_speech("ПВЗ №404", "НОЧЬ 7 · ???", 3.5, 2)

func start_night(night_num: int, custom_ai: Dictionary = {}) -> void:
	_secret_intro_pending = false
	is_secret_night_7 = false
	night = clampi(night_num, 1, 5)
	is_custom_night = custom_ai.size() > 0
	if is_custom_night:
		last_custom_ai = GameData.copy_ai(custom_ai)
		ai = GameData.copy_ai(custom_ai)
	else:
		ai = get_preset_for_night(night)
	_reset_shift_state()
	show_speech("ПВЗ №404", "Ночная смена %d началась. Доживите до 06:00 AM!" % night, 3.0, 1)

func _reset_shift_state() -> void:
	phase = "playing"
	SoundEngine.set_menu_music(false)
	time_elapsed = 0.0
	orders_this_night = 0
	lures_this_night = 0
	_ambient_event_timer = 8.0 + randf() * 7.0

	location = "desk"
	dive_progress = 0.0
	target_dive = 0.0
	view_yaw = 0.0
	cameras_open = false
	repair_open = false
	active_cam = 1
	tablet_mode = "cams"
	active_order = {}
	flashlight_on = false
	holding_tumba = false

	battery = 100.0
	bat_lock = false
	noise = 8.0
	vent_on = false
	gazyava_charges = 1
	lure_cooldown = 0.0
	lure_active_cam = 0
	lure_active_timer = 0.0

	sys_error = {"cams": false, "vent": false, "power": false}
	sys_rebooting = ""
	sys_reboot_prog = 0.0
	sys_error_cooldown = maxf(16.0, 29.0 - float(night) * 2.4)

	cam_glitch = 0.0
	cam_burst = 0.25
	cam_glitch_cd = 12.0
	last_cam_seen = 1
	hit_flash = 0.0
	screen_pulse = 0.0
	heartbeat_timer = 0.0

	stink = 0.0
	cold = 0.0
	speech_timer = 0.0
	speech_priority = 0
	screamer_who = ""
	screamer_timer = 0.0
	screamer_reason = ""

	var lvl: int = 4 if is_custom_night else night
	ded = {"state": "away", "timer": maxf(4.5, 9.5 - float(ai["ded"]) * 0.25), "typed": 0.0, "scanned": false, "anim": 0.0}
	carriers = {"state": "away", "timer": maxf(11.0, 20.0 - float(ai["carriers"]) * 0.35), "stand_timer": 6.5, "exposed_timer": 0.0, "hide_elapsed": 0.0, "quote_timer": 0.0, "anim": 0.0}
	ussr = {"state": "away", "timer": maxf(8.5, 16.0 - float(ai["ussr"]) * 0.3), "scanned": false, "check_timer": 0.0, "praise_timer": 0.0, "angry_timer": 0.0, "anim": 0.0}
	tumba = {"state": "away", "timer": maxf(14.0, 24.0 - float(ai["tumba"]) * 0.38), "scanned": false, "carry_progress": 0.0, "patience": 15.0, "anim": 0.0}
	mom = {"state": "away", "timer": maxf(10.0, 18.0 - float(ai["mom"]) * 0.3), "scanned": false, "items_total": 6, "items_given": 0, "dress_timer": 0.0, "noise_timer": 0.0, "will_be_angry": false, "redness": 0.0, "angry_timer": 0.0, "anim": 0.0, "fake_red_timer": 0.0}
	platon = {"time_since_warehouse": 0.0, "state": "idle", "side": 1, "stare_timer": 0.0, "appear_timer": 0.0, "anim": 0.0}

	_reset_bottles()
	cola_spawn_timer = 11.0
	spirit_timer = maxf(12.0, 22.0 - float(ai["cola"]) * 0.45)

	if bool(SaveManager.settings.get("hints", true)) and not is_custom_night and GameData.NIGHT_TIPS.has(lvl):
		var tip: Dictionary = GameData.NIGHT_TIPS[lvl]
		phone_tip = {
			"night": lvl,
			"title": str(tip["title"]),
			"lines": tip["lines"],
			"timer": 11.0,
			"duration": 11.0,
			"dismissed": false,
		}
		SoundEngine.phone_beep()
	else:
		phone_tip = {}

	_update_ambient_audio()

func dismiss_phone_tip() -> void:
	if phone_tip.size() > 0:
		phone_tip["dismissed"] = true

func toggle_pause() -> void:
	if phase == "playing":
		phase = "paused"
		holding_tumba = false
		flashlight_on = false
		SoundEngine.set_ambient(0.0, 0.0, 0.0)
	elif phase == "paused":
		phase = "playing"
		_update_ambient_audio()

func go_menu() -> void:
	phase = "menu"
	cameras_open = false
	repair_open = false
	holding_tumba = false
	flashlight_on = false
	active_order = {}
	SoundEngine.set_ambient(0.05, 0.0, 0.25)
	SoundEngine.set_menu_music(true, 1.0)

func trigger_ending(kind: String = "fired", replay: bool = false) -> void:
	ending_type = kind
	phase = "ending"
	ending_time = 0.0
	cameras_open = false
	repair_open = false
	flashlight_on = false
	holding_tumba = false
	SoundEngine.set_ambient(0.0, 0.0, 0.0)
	SoundEngine.set_menu_music(false)
	if kind == "vkusno":
		SoundEngine.victory()
	elif kind == "fire":
		SoundEngine.fired_ending()
	else:
		SoundEngine.fired_ending()
	if not replay:
		SaveManager.save_all()

func trigger_screamer(who: String, reason: String) -> void:
	if phase == "screamer":
		return
	_secret_intro_pending = false
	phase = "screamer"
	screamer_who = who
	screamer_reason = reason
	screamer_timer = 1.45
	cameras_open = false
	repair_open = false
	flashlight_on = false
	holding_tumba = false
	SoundEngine.set_ambient(0.0, 0.0, 0.0)
	SoundEngine.set_menu_music(false)
	SoundEngine.screamer(who)

func _finish_screamer() -> void:
	if _secret_intro_pending:
		start_secret_night_7()
		return
	phase = "gameover"
	end_victory = false
	end_title = "ВЫ НЕ ДОЖИЛИ ДО 06:00 AM"
	end_reason = screamer_reason
	SaveManager.progress["deaths"] = int(SaveManager.progress.get("deaths", 0)) + 1
	SaveManager.save_all()

func _finish_victory() -> void:
	end_victory = true
	var p: Dictionary = SaveManager.progress
	if is_secret_night_7:
		p["secret_night_7_beaten"] = true
		SaveManager.save_all()
		trigger_ending("fire", false)
		return
	if is_custom_night:
		var sum_val: int = GameData.ai_sum(ai)
		if sum_val > int(p.get("best_custom_sum", 0)):
			p["best_custom_sum"] = sum_val
		if GameData.is_max_difficulty(ai):
			p["max_night_beaten"] = true
			SaveManager.save_all()
			trigger_ending("vkusno", false)
			return
		end_title = "06:00 AM · СВОЯ НОЧЬ ПРОЙДЕНА"
		end_reason = "Сумма ИИ: %d. Выдано заказов: %d." % [sum_val, orders_this_night]
	else:
		var done: Array = p.get("completed_nights", [])
		if not done.has(night):
			done.append(night)
			done.sort()
		p["completed_nights"] = done
		if night < 5 and int(p.get("unlocked_night", 1)) < night + 1:
			p["unlocked_night"] = night + 1
		if night == 5:
			p["game_beaten"] = true
			SaveManager.save_all()
			trigger_ending("fired", false)
			return
		end_title = "06:00 AM · НОЧЬ %d ПРОЙДЕНА" % night
		end_reason = "Выдано заказов: %d · Приманок: %d." % [orders_this_night, lures_this_night]
	phase = "victory"
	SoundEngine.set_ambient(0.0, 0.0, 0.0)
	SoundEngine.victory()
	SaveManager.save_all()

func go_warehouse() -> void:
	if phase != "playing" or sys_rebooting != "" or repair_open:
		return
	if location == "underDesk":
		target_dive = 0.0
		return
	if location == "warehouse":
		back_from_warehouse()
		return
	cameras_open = false
	flashlight_on = false
	holding_tumba = false
	location = "warehouse"
	SoundEngine.cam_click()
	_update_ambient_audio()

func back_from_warehouse() -> void:
	if phase != "playing" or location != "warehouse":
		return
	location = "desk"
	SoundEngine.cam_click()
	_update_ambient_audio()

func toggle_dive() -> void:
	if phase != "playing" or sys_rebooting != "" or repair_open:
		return
	if location == "warehouse":
		back_from_warehouse()
		return
	cameras_open = false
	if location == "desk":
		location = "underDesk"
		target_dive = 1.0
		holding_tumba = false
	else:
		location = "desk"
		target_dive = 0.0
		flashlight_on = false
	SoundEngine.cam_click()
	_update_ambient_audio()

func toggle_cameras(mode: String = "") -> void:
	if phase != "playing" or sys_rebooting != "" or location != "desk" or dive_progress > 0.2:
		return
	if bat_lock and not cameras_open:
		SoundEngine.error_alarm()
		show_speech("ПИТАНИЕ", "Заряд 0%! Выпейте Газяву или подождите подзарядки.", 2.2, 2)
		return
	repair_open = false
	cameras_open = not cameras_open
	if cameras_open and mode != "":
		tablet_mode = mode
	SoundEngine.cam_click()
	_update_ambient_audio()

func toggle_repair() -> void:
	if phase != "playing" or location != "desk" or dive_progress > 0.2:
		return
	if sys_rebooting != "":
		show_speech("СЕРВИС", "Идёт перезагрузка — выйти с монитора нельзя!", 1.8, 2)
		return
	cameras_open = false
	repair_open = not repair_open
	SoundEngine.cam_click()
	_update_ambient_audio()

func select_camera(cam: int) -> void:
	if phase != "playing":
		return
	active_cam = clampi(cam, 1, 4)
	cam_burst = 0.32
	SoundEngine.cam_click()

func toggle_vent() -> void:
	if phase != "playing" or location == "warehouse":
		return
	if bat_lock:
		SoundEngine.error_alarm()
		show_speech("ПИТАНИЕ", "Недостаточно заряда для вытяжки!", 1.8, 2)
		return
	if bool(sys_error["vent"]):
		SoundEngine.error_alarm()
		show_speech("ВЫТЯЖКА", "Вытяжка сломана! Почините на мониторе справа.", 2.4, 2)
		return
	vent_on = not vent_on
	SoundEngine.cam_click()
	_update_ambient_audio()

func use_gazyava() -> void:
	if phase != "playing":
		return
	if gazyava_charges <= 0:
		show_speech("ГОРШКОВ", "Газява на эту смену уже выпита!", 1.8, 0)
		return
	gazyava_charges -= 1
	battery = minf(100.0, battery + 42.0)
	bat_lock = false
	cold = maxf(0.0, cold - 28.0)
	stink = maxf(0.0, stink - 22.0)
	hit_flash = 0.28
	SoundEngine.gazyava_sip()
	show_speech("ГАЗЯВА OZON", "Освежился! +42% заряда, -28% холода, -22% вони!", 3.2, 2)

func trigger_audio_lure(cam: int = -1) -> void:
	if phase != "playing" or not cameras_open:
		return
	if bool(sys_error["cams"]):
		SoundEngine.error_alarm()
		show_speech("ПРИМАНКА", "Камеры зависли! Перезагрузите на мониторе сервиса.", 2.4, 2)
		return
	var target_cam: int = cam if cam == 3 or cam == 4 else (active_cam if active_cam == 3 or active_cam == 4 else 4)
	if lure_cooldown > 0.0:
		show_speech("ПРИМАНКА", "Перезарядка сигнала: %d сек." % int(ceil(lure_cooldown)), 1.6, 0)
		return
	lure_cooldown = 12.0
	lure_active_cam = target_cam
	lure_active_timer = 3.5
	lures_this_night += 1
	SaveManager.progress["lures_used"] = int(SaveManager.progress.get("lures_used", 0)) + 1
	battery = maxf(0.0, battery - 4.0)
	noise = minf(100.0, noise + 12.0)
	SoundEngine.lure_chime(0.5 if target_cam == 3 else -0.5)

	var affected: bool = false
	if carriers["state"] == "away" and float(carriers["timer"]) < 8.0:
		carriers["timer"] = float(carriers["timer"]) + 6.5
		affected = true
	elif carriers["state"] == "outside":
		carriers["state"] = "away"
		carriers["timer"] = maxf(8.0, 13.0 - float(ai["carriers"]) * 0.2)
		affected = true
	if ded["state"] == "approaching":
		ded["state"] = "away"
		ded["timer"] = 7.0
		affected = true
	if ussr["state"] == "approaching":
		ussr["state"] = "away"
		ussr["timer"] = 6.5
		affected = true
	if tumba["state"] == "approaching":
		tumba["state"] = "away"
		tumba["timer"] = 7.5
		affected = true
	show_speech("ПРИМАНКА · КАМ %d" % target_cam, "Угроза отвлечена!" if affected else "Сигнал прозвучал, но рядом никого.", 2.6, 1)

func start_reboot(target: String) -> void:
	if phase != "playing" or sys_rebooting != "":
		return
	if target != "all" and not bool(sys_error.get(target, false)):
		return
	if target == "all" and not bool(sys_error["cams"]) and not bool(sys_error["vent"]) and not bool(sys_error["power"]):
		return
	sys_rebooting = target
	sys_reboot_prog = 0.0
	SoundEngine.cam_click()

func _create_warehouse_order(owner: String) -> void:
	var shelf_idx: int = randi() % 6
	var code: String = GameData.make_order_code()
	active_order = {"owner": owner, "shelf_index": shelf_idx, "code": code, "picked_up": false}
	show_speech("СКЛАД", "Заказ #%s на полке %s. Зайдите на склад слева!" % [code, str(GameData.SHELF_LABELS[shelf_idx])], 3.8, 1)

func take_warehouse_order() -> bool:
	if phase != "playing" or location != "warehouse":
		return false
	if active_order.size() == 0 or bool(active_order["picked_up"]):
		return false
	active_order["picked_up"] = true
	noise = minf(100.0, noise + 9.0)
	hit_flash = 0.16
	SoundEngine.tone(660.0, 0.08, "triangle", 0.16, -0.1, 880.0)
	show_speech("СКЛАД", "Заказ #%s взят! Вернитесь за стойку и выдайте [E]." % str(active_order["code"]), 2.8, 1)
	return true

func do_interact() -> void:
	var mode: String = get_action_mode()
	if mode == "scanDed" or mode == "scanUssr" or mode == "scanMom" or mode == "scanTumba":
		do_scan()
	elif mode == "giveDed" or mode == "giveUssr" or mode == "giveMom":
		do_give()
	elif mode == "needWarehouse":
		show_speech("СКЛАД", "Повернитесь влево мышкой и перейдите на склад!", 2.2, 1)

func do_scan() -> void:
	if phase != "playing" or location != "desk" or cameras_open or repair_open:
		return
	var did: bool = false
	if ded["state"] == "ready" and not bool(ded["scanned"]):
		ded["scanned"] = true
		ded["timer"] = maxf(float(ded["timer"]), 14.0)
		_create_warehouse_order("ded")
		did = true
	elif ussr["state"] == "waiting" and not bool(ussr["scanned"]):
		ussr["scanned"] = true
		ussr["timer"] = maxf(float(ussr["timer"]), maxf(9.5, 13.0 - float(ai["ussr"]) * 0.14))
		_create_warehouse_order("ussr")
		did = true
	elif mom["state"] == "waiting" and not bool(mom["scanned"]):
		mom["scanned"] = true
		mom["state"] = "giving"
		mom["items_given"] = 0
		mom["timer"] = maxf(float(mom["timer"]), 17.0)
		_create_warehouse_order("mom")
		did = true
	elif tumba["state"] == "waiting" and not bool(tumba["scanned"]):
		tumba["scanned"] = true
		tumba["state"] = "carrying"
		tumba["carry_progress"] = 0.0
		tumba["patience"] = maxf(12.0, 18.0 - float(ai["tumba"]) * 0.25)
		did = true
		show_speech("ТУМБА", "Тащи крупногабарит! Зажми [R] или кнопку у стойки.", 3.2, 1)
	if did:
		noise = minf(100.0, noise + 14.0)
		hit_flash = 0.16
		SoundEngine.scanner()

func do_give() -> void:
	if phase != "playing" or location != "desk" or cameras_open or repair_open:
		return
	if ded["state"] == "ready" and bool(ded["scanned"]):
		if active_order.size() == 0 or str(active_order["owner"]) != "ded" or not bool(active_order["picked_up"]):
			show_speech("ДЕД", "Сперва принеси заказ со склада!", 2.4, 2)
			return
		SoundEngine.give()
		noise = minf(100.0, noise + 10.0)
		orders_this_night += 1
		SaveManager.progress["orders_served"] = int(SaveManager.progress.get("orders_served", 0)) + 1
		active_order = {}
		ded["state"] = "leaving"
		ded["timer"] = maxf(9.0, 21.0 - float(ai["ded"]) * 0.52) * (0.75 + randf() * 0.5)
		hit_flash = 0.2
		show_speech("ДЕД", "Ну, спасибо, бывай!", 2.2, 1)
	elif ussr["state"] == "waiting" and bool(ussr["scanned"]):
		if active_order.size() == 0 or str(active_order["owner"]) != "ussr" or not bool(active_order["picked_up"]):
			show_speech("РОЖДЁН В СССР", "Бегом на склад за заказом!", 2.4, 2)
			return
		SoundEngine.give()
		noise = minf(100.0, noise + 12.0)
		orders_this_night += 1
		SaveManager.progress["orders_served"] = int(SaveManager.progress.get("orders_served", 0)) + 1
		active_order = {}
		var angry_chance: float = 0.28 + float(ai["ussr"]) / 50.0
		if randf() < angry_chance:
			ussr["state"] = "checking"
			ussr["check_timer"] = 0.7 + randf() * 0.9
			show_speech("РОЖДЁН В СССР", "Так... Проверим качество по ГОСТу...", 1.6, 2)
		else:
			ussr["state"] = "praising"
			ussr["praise_timer"] = 3.8 + randf() * 1.4
			var q: String = str(GameData.USSR_PRAISE_QUOTES[randi() % GameData.USSR_PRAISE_QUOTES.size()])
			show_speech("РОЖДЁН В СССР", q, 4.0, 1)
	elif mom["state"] == "giving":
		if active_order.size() == 0 or str(active_order["owner"]) != "mom" or not bool(active_order["picked_up"]):
			show_speech("ЖЕНЩИНА С РЕБЁНКОМ", "Сперва принесите коробку со склада!", 2.4, 2)
			return
		mom["items_given"] = int(mom["items_given"]) + 1
		noise = minf(100.0, noise + 5.0)
		SoundEngine.tone(600.0 + float(mom["items_given"]) * 26.0, 0.06, "triangle", 0.13, 0.1)
		if int(mom["items_given"]) >= int(mom["items_total"]):
			orders_this_night += 1
			SaveManager.progress["orders_served"] = int(SaveManager.progress.get("orders_served", 0)) + 1
			active_order = {}
			mom["state"] = "dressing"
			mom["dress_timer"] = maxf(9.0, 13.5 - float(ai["mom"]) * 0.16) * (0.85 + randf() * 0.35)
			mom["noise_timer"] = 0.7
			mom["will_be_angry"] = randf() < (0.4 + float(ai["mom"]) * 0.015)
			mom["redness"] = 0.0
			mom["fake_red_timer"] = (2.5 + randf() * 2.5) if randf() < 0.35 else 0.0
			SoundEngine.mom_sigh()
			show_speech("ЖЕНЩИНА С РЕБЁНКОМ", "Пошли мерить, не шуми там за стойкой!", 2.8, 1)

func spawn_running_cola() -> void:
	var present_count: int = 0
	for b in cola_bottles:
		if bool(b["present"]):
			present_count += 1
	if present_count + running_colas.size() >= 3:
		return
	running_colas.append({"progress": 0.0, "speed": 0.17 + randf() * 0.05, "leg_phase": 0.0})
	SoundEngine.tone(680.0, 0.08, "sine", 0.12, -0.35)
	show_speech("КАМ 2", "Новая баклажка COLA 5L выбежала из Продуктового!", 2.2, 0)

func boost_running_colas() -> void:
	if running_colas.size() == 0:
		spawn_running_cola()
		return
	for rc in running_colas:
		rc["progress"] = minf(0.99, float(rc["progress"]) + 0.18)
	hit_flash = 0.12
	SoundEngine.tone(760.0, 0.07, "triangle", 0.13, -0.25, 980.0)

func _update_ambient_audio() -> void:
	if phase != "playing":
		SoundEngine.set_ambient(0.0, 0.0, 0.2 if phase == "menu" else 0.0)
		return
	var ac_lvl: float = 0.85 if location == "warehouse" else 0.25
	var vent_lvl: float = 0.9 if vent_on else 0.0
	var hum_lvl: float = 0.45 if cameras_open else 0.28
	SoundEngine.set_ambient(ac_lvl, vent_lvl, hum_lvl)

func update(dt_raw: float) -> void:
	var dt: float = clampf(dt_raw, 0.0, 0.08)

	# Snow animation
	for flake in snow:
		flake["y"] = float(flake["y"]) + float(flake["vy"]) * dt
		if float(flake["y"]) > 1.05:
			flake["y"] = -0.05
			flake["x"] = randf()

	if phase == "menu":
		menu_switch_timer -= dt
		if menu_switch_timer <= 0.0:
			menu_switch_timer = 4.2
			menu_idx = (menu_idx + 1) % GameData.MENU_CHARS.size()
		menu_twitch_timer -= dt
		if menu_twitch_timer <= 0.0:
			menu_twitch_timer = 1.6 + randf() * 2.4
			menu_twitch_dur = 0.14 + randf() * 0.2
			menu_grimace = randi() % 3
		if menu_twitch_dur > 0.0:
			menu_twitch_dur = maxf(0.0, menu_twitch_dur - dt)
		return

	if phase == "ending":
		ending_time += dt
		return

	if phase == "screamer":
		screamer_timer -= dt
		if screamer_timer <= 0.0:
			_finish_screamer()
		return

	if phase != "playing":
		return

	time_elapsed += dt
	if time_elapsed >= GameData.SHIFT_SECONDS:
		_finish_victory()
		return

	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - dt * 1.4)
	if speech_timer > 0.0:
		speech_timer = maxf(0.0, speech_timer - dt)
		if speech_timer <= 0.0:
			speech_priority = 0
	if lure_cooldown > 0.0:
		lure_cooldown = maxf(0.0, lure_cooldown - dt)
	if lure_active_timer > 0.0:
		lure_active_timer = maxf(0.0, lure_active_timer - dt)
		if lure_active_timer <= 0.0:
			lure_active_cam = 0

	if phone_tip.size() > 0 and not bool(phone_tip["dismissed"]):
		phone_tip["timer"] = float(phone_tip["timer"]) - dt
		if float(phone_tip["timer"]) <= 0.0:
			phone_tip["dismissed"] = true

	# Dive animation
	var diff_dive: float = target_dive - dive_progress
	if absf(diff_dive) > 0.001:
		dive_progress += diff_dive * minf(1.0, dt * 8.5)
	else:
		dive_progress = target_dive
	if location == "underDesk" and target_dive == 0.0 and dive_progress < 0.08:
		location = "desk"

	# Pan view (mouse only)
	if location == "desk" and not cameras_open and not repair_open and dive_progress < 0.2:
		if bool(SaveManager.settings.get("mouse_pan", true)):
			var sens: float = clampf(float(SaveManager.settings.get("mouse_sens", 1.0)), 0.5, 1.8)
			var norm_x: float = (mouse_x / maxf(1.0, viewport_w)) * 2.0 - 1.0
			view_yaw = lerpf(view_yaw, clampf(norm_x * 1.08 * sens, -1.0, 1.0), minf(1.0, dt * 4.5))
		hover_closet = view_yaw < -0.58
		hover_repair = view_yaw > 0.58
	else:
		hover_closet = false
		hover_repair = false

	# Flashlight under desk
	var want_flash: bool = mouse_down and location == "underDesk" and dive_progress > 0.65 and not bat_lock
	if want_flash and carriers["state"] == "atDesk":
		want_flash = false
		show_speech("ГОРШКОВ", "Перевозчики у стойки — светить нельзя!", 1.4, 2)
	flashlight_on = want_flash

	_update_systems_and_power(dt)
	if phase != "playing":
		return
	_update_ded(dt)
	if phase != "playing":
		return
	_update_carriers(dt)
	if phase != "playing":
		return
	_update_ussr(dt)
	if phase != "playing":
		return
	_update_tumba(dt)
	if phase != "playing":
		return
	_update_mom(dt)
	if phase != "playing":
		return
	_update_cold_and_platon(dt)
	if phase != "playing":
		return
	_update_cola(dt)
	if phase != "playing":
		return
	_ambient_event_timer -= dt
	if _ambient_event_timer <= 0.0:
		_ambient_event_timer = 7.5 + randf() * 9.5
		SoundEngine.play_random_ambience(location == "warehouse")
	_update_heartbeat(dt)
	_update_ambient_audio()

func _update_systems_and_power(dt: float) -> void:
	var lvl: int = 4 if is_custom_night else night
	var diff_str: String = str(SaveManager.settings.get("difficulty", "normal"))
	var diff_mult: float = 0.78 if diff_str == "easy" else (1.24 if diff_str == "hard" else 1.0)

	var base_noise: float = 6.0
	if vent_on:
		base_noise += 34.0
	if cameras_open:
		base_noise += 7.0
	if sys_rebooting != "":
		base_noise += 44.0
	if (holding_tumba or Input.is_key_pressed(KEY_R)) and tumba["state"] == "carrying":
		base_noise += 24.0
	noise += (base_noise - noise) * minf(1.0, dt * 2.2)
	noise = clampf(noise, 4.0, 100.0)

	if bool(sys_error["vent"]) and location != "warehouse":
		stink = minf(100.0, stink + dt * (3.6 + (1.0 if lvl >= 4 else 0.0)))
		if stink >= 100.0:
			trigger_screamer("ded", "Вытяжка сломалась — в ПВЗ накопилась невыносимая вонь!")
			return

	var rate: float = 0.9
	if cameras_open:
		rate -= (1.35 + float(lvl) * 0.24) * diff_mult
	if flashlight_on:
		rate -= 2.15 * diff_mult
	if vent_on:
		rate -= 1.05 * diff_mult
	if bool(sys_error["power"]):
		rate -= 0.95 * diff_mult
	battery = clampf(battery + rate * dt, 0.0, 100.0)

	if battery <= 0.0 and not bat_lock:
		bat_lock = true
		cameras_open = false
		flashlight_on = false
		vent_on = false
		SoundEngine.error_alarm()
		show_speech("ПИТАНИЕ", "Заряд 0%! Планшет отключён — ждите или выпейте газяву!", 3.5, 2)
	if bat_lock:
		flashlight_on = false
		if battery >= 20.0:
			bat_lock = false
			SoundEngine.reboot_done()
			show_speech("ПИТАНИЕ", "Питание восстановлено!", 2.0, 1)

	if lvl >= 2 or is_custom_night:
		sys_error_cooldown -= dt
		if sys_error_cooldown <= 0.0:
			sys_error_cooldown = maxf(16.0, 34.0 - float(lvl) * 3.4) * (0.72 + randf() * 0.56)
			var candidates: Array = []
			for k in ["cams", "vent", "power"]:
				if not bool(sys_error[k]):
					candidates.append(k)
			if candidates.size() > 0 and randf() < 0.5 + float(lvl) * 0.08:
				var picked: String = str(candidates[randi() % candidates.size()])
				sys_error[picked] = true
				if picked == "vent":
					vent_on = false
				SoundEngine.error_alarm()
				var labels: Dictionary = {"cams": "КАМЕРЫ", "vent": "ВЫТЯЖКА", "power": "ПИТАНИЕ"}
				show_speech("СБОЙ СИСТЕМЫ", "Ошибка «%s»! Откройте ремонт справа." % str(labels[picked]), 3.4, 2)

	if sys_rebooting != "":
		if location == "desk":
			repair_open = true
			cameras_open = false
		var speed: float = 0.28 if sys_rebooting == "all" else 0.52
		sys_reboot_prog += dt * speed
		if sys_reboot_prog >= 1.0:
			if sys_rebooting == "all":
				sys_error = {"cams": false, "vent": false, "power": false}
			else:
				sys_error[sys_rebooting] = false
			sys_rebooting = ""
			sys_reboot_prog = 0.0
			SoundEngine.reboot_done()
			show_speech("СЕРВИС", "Система успешно перезагружена!", 2.2, 1)

	if cam_burst > 0.0:
		cam_burst = maxf(0.0, cam_burst - dt)
	if cam_glitch > 0.0:
		cam_glitch = maxf(0.0, cam_glitch - dt)
	if cameras_open:
		if active_cam != last_cam_seen:
			last_cam_seen = active_cam
			cam_burst = 0.34
		if bool(sys_error["cams"]):
			cam_glitch = 0.5
		else:
			cam_glitch_cd -= dt
			if cam_glitch_cd <= 0.0:
				cam_glitch_cd = maxf(7.0, 22.0 - float(lvl) * 2.8) * (0.7 + randf() * 0.6)
				if lvl >= 2 and randf() < 0.3 + float(lvl) * 0.08:
					cam_glitch = 1.6 + randf() * 1.8

func _update_heartbeat(dt: float) -> void:
	var spirit_max: float = 0.0
	for b in cola_bottles:
		if bool(b["present"]) and bool(b["has_spirit"]):
			spirit_max = maxf(spirit_max, float(b["spirit_prog"]))
	var danger: float = 0.0
	if stink > 55.0:
		danger = maxf(danger, (stink - 55.0) / 45.0)
	if cold > 55.0:
		danger = maxf(danger, (cold - 55.0) / 45.0)
	if carriers["state"] == "atDesk":
		danger = maxf(danger, 0.85)
	if ussr["state"] == "angry" or mom["state"] == "angry":
		danger = 1.0
	if spirit_max > 0.35:
		danger = maxf(danger, spirit_max)
	screen_pulse += (danger - screen_pulse) * minf(1.0, dt * 4.0)
	if danger > 0.25:
		heartbeat_timer -= dt
		if heartbeat_timer <= 0.0:
			heartbeat_timer = maxf(0.42, 1.05 - danger * 0.58)
			SoundEngine.heartbeat(danger)

func _update_ded(dt: float) -> void:
	var lvl_ai: int = int(ai["ded"])
	if lvl_ai == 0:
		return
	ded["anim"] = float(ded["anim"]) + dt * 6.0
	var st: String = str(ded["state"])
	if st == "away":
		ded["timer"] = float(ded["timer"]) - dt
		if float(ded["timer"]) <= 0.0 and is_counter_empty():
			ded["state"] = "approaching"
			ded["timer"] = 2.0 + randf() * 1.4
			SoundEngine.footstep(true, mom["state"] == "dressing", -0.1)
	elif st == "approaching":
		ded["timer"] = float(ded["timer"]) - dt
		if float(ded["timer"]) <= 0.0:
			ded["state"] = "typing"
			ded["typed"] = 0.35 if randf() < 0.25 else 0.0
			ded["scanned"] = false
			SoundEngine.ded_cough()
			show_speech("ДЕД", "Щас, сынок, телефон тупит... Ищу QR-код...", 3.0, 1)
	elif st == "typing":
		var jitter: float = 0.35 if sin(float(ded["anim"]) * 0.7) > 0.72 else 1.0
		ded["typed"] = float(ded["typed"]) + dt * (0.14 + float(lvl_ai) * 0.004) * jitter
		if location != "warehouse":
			var vent_relief: float = 14.0 if vent_on else 0.0
			var d_stink: float = maxf(-5.0, 16.0 + float(lvl_ai) * 0.55 - vent_relief)
			stink = maxf(0.0, stink + dt * d_stink)
			if stink >= 100.0:
				trigger_screamer("ded", "Вонь Деда накрыла вас у стойки! Включайте вытяжку.")
				return
		else:
			stink = maxf(0.0, stink - dt * 30.0)
		if float(ded["typed"]) >= 1.0:
			ded["state"] = "ready"
			ded["timer"] = maxf(13.0, 18.0 - float(lvl_ai) * 0.24)
			SoundEngine.notify(0.0)
			show_speech("ДЕД", "О, натыкал, сынок! Пикай [E] и неси со склада!", 3.8, 2)
	elif st == "ready":
		if location == "desk" and dive_progress < 0.2:
			var vent_relief2: float = 10.0 if vent_on else 0.0
			stink = maxf(0.0, stink + dt * (5.5 - vent_relief2))
			if stink >= 100.0:
				trigger_screamer("ded", "Вы слишком долго задерживались у вонючего Деда.")
				return
		else:
			stink = maxf(0.0, stink - dt * 16.0)
		ded["timer"] = float(ded["timer"]) - dt
		if float(ded["timer"]) <= 0.0:
			if active_order.size() > 0 and str(active_order["owner"]) == "ded":
				active_order = {}
			trigger_screamer("ded", "Дед не дождался выдачи заказа со склада.")
			return
	elif st == "leaving":
		stink = maxf(0.0, stink - dt * 34.0)
		ded["timer"] = float(ded["timer"]) - dt
		if float(ded["timer"]) <= 0.0:
			ded["state"] = "away"
			ded["timer"] = maxf(9.0, 22.0 - float(lvl_ai) * 0.55) * (0.72 + randf() * 0.56)
	if ded["state"] == "away" and not bool(sys_error["vent"]):
		stink = maxf(0.0, stink - dt * (20.0 + (12.0 if vent_on else 0.0)))

func _update_carriers(dt: float) -> void:
	var lvl_ai: int = int(ai["carriers"])
	if lvl_ai == 0:
		return
	carriers["anim"] = float(carriers["anim"]) + dt * 6.5
	var st: String = str(carriers["state"])
	if st == "away":
		var n_factor: float = 1.65 if noise > 50.0 else (1.25 if noise > 30.0 else 1.0)
		carriers["timer"] = float(carriers["timer"]) - dt * n_factor
		var can_ambush: bool = is_counter_empty() or (ussr["state"] == "praising" and noise > 25.0)
		if float(carriers["timer"]) <= 0.0 and can_ambush and sys_rebooting == "":
			carriers["state"] = "outside"
			carriers["timer"] = 2.0 + randf() * 1.4
			SoundEngine.footstep(true, false, 0.0)
			show_speech("РАЦИЯ", "Шаги перевозчиков у двери! Прячьтесь под стол!", 2.8, 2)
	elif st == "outside":
		carriers["timer"] = float(carriers["timer"]) - dt
		if float(carriers["timer"]) <= 0.0:
			if noise < 18.0 and randf() < 0.18 and night < 5:
				carriers["state"] = "leaving"
				carriers["timer"] = 5.5 + randf() * 4.0
				show_speech("ПЕРЕВОЗЧИКИ", "Вроде тихо в ПВЗ... Проедем мимо.", 2.2, 0)
				return
			carriers["state"] = "atDesk"
			carriers["stand_timer"] = 5.6 + randf() * 2.8
			carriers["exposed_timer"] = 0.0
			carriers["hide_elapsed"] = 0.0
			carriers["quote_timer"] = 0.0
			flashlight_on = false
			SoundEngine.footstep(true, false, 0.0)
	elif st == "atDesk":
		flashlight_on = false
		carriers["quote_timer"] = float(carriers["quote_timer"]) - dt
		if float(carriers["quote_timer"]) <= 0.0:
			carriers["quote_timer"] = 2.4 + randf() * 0.8
			var q: String = str(GameData.CARRIER_QUOTES[randi() % GameData.CARRIER_QUOTES.size()])
			show_speech("ПЕРЕВОЗЧИКИ", q, 2.5, 2)
		var hidden: bool = location == "underDesk" and dive_progress > 0.72
		if hidden:
			carriers["exposed_timer"] = maxf(0.0, float(carriers["exposed_timer"]) - dt * 1.4)
			carriers["hide_elapsed"] = float(carriers["hide_elapsed"]) + dt
			if float(carriers["hide_elapsed"]) >= float(carriers["stand_timer"]):
				carriers["state"] = "leaving"
				carriers["timer"] = maxf(10.0, 22.0 - float(lvl_ai) * 0.52) * (0.7 + randf() * 0.6)
				show_speech("ПЕРЕВОЗЧИКИ", "Ладно, никого нет. Погнали дальше.", 2.6, 1)
		else:
			carriers["exposed_timer"] = float(carriers["exposed_timer"]) + dt
			carriers["stand_timer"] = float(carriers["stand_timer"]) - dt * 0.35
			if float(carriers["exposed_timer"]) >= 0.98:
				trigger_screamer("carriers", "Перевозчики заметили вас у стойки! Прячьтесь под стол.")
				return
	elif st == "leaving":
		carriers["timer"] = float(carriers["timer"]) - dt
		if float(carriers["timer"]) <= 0.0:
			carriers["state"] = "away"
			carriers["timer"] = maxf(9.0, 21.0 - float(lvl_ai) * 0.5) * (0.72 + randf() * 0.55)

func _update_ussr(dt: float) -> void:
	var lvl_ai: int = int(ai["ussr"])
	if lvl_ai == 0:
		return
	ussr["anim"] = float(ussr["anim"]) + dt * 9.0
	var st: String = str(ussr["state"])
	if st == "away":
		ussr["timer"] = float(ussr["timer"]) - dt
		if float(ussr["timer"]) <= 0.0 and is_counter_empty():
			ussr["state"] = "approaching"
			ussr["timer"] = 1.5 + randf()
			SoundEngine.footstep(false, mom["state"] == "dressing", 0.1)
	elif st == "approaching":
		ussr["timer"] = float(ussr["timer"]) - dt
		if float(ussr["timer"]) <= 0.0:
			ussr["state"] = "waiting"
			ussr["scanned"] = false
			ussr["timer"] = maxf(7.5, 10.5 - float(lvl_ai) * 0.12)
			SoundEngine.ussr_grunt()
			show_speech("РОЖДЁН В СССР", "По-пионерски! Быстро пикай и неси со склада!", 2.6, 2)
	elif st == "waiting":
		ussr["timer"] = float(ussr["timer"]) - dt
		if float(ussr["timer"]) <= 0.0:
			if active_order.size() > 0 and str(active_order["owner"]) == "ussr":
				active_order = {}
			trigger_screamer("ussr", "Мужик «Рождён в СССР» не любит медлительность!")
	elif st == "checking":
		ussr["check_timer"] = float(ussr["check_timer"]) - dt
		if float(ussr["check_timer"]) <= 0.0:
			if randf() < 0.25:
				ussr["state"] = "praising"
				ussr["praise_timer"] = 3.5 + randf() * 1.2
				var q: String = str(GameData.USSR_PRAISE_QUOTES[randi() % GameData.USSR_PRAISE_QUOTES.size()])
				show_speech("РОЖДЁН В СССР", q, 3.8, 1)
			else:
				ussr["state"] = "angry"
				ussr["angry_timer"] = maxf(2.3, 3.1 - float(lvl_ai) * 0.03)
				SoundEngine.ussr_grunt()
				show_speech("РОЖДЁН В СССР", "ЭТО ЧТО ЗА ХАЛТУРА?! ПРЯЧЬСЯ!", 2.6, 2)
	elif st == "praising":
		ussr["praise_timer"] = float(ussr["praise_timer"]) - dt
		if float(ussr["praise_timer"]) <= 0.0:
			ussr["state"] = "leaving"
			ussr["timer"] = maxf(10.0, 22.0 - float(lvl_ai) * 0.5) * (0.75 + randf() * 0.5)
	elif st == "angry":
		ussr["angry_timer"] = float(ussr["angry_timer"]) - dt
		var hidden: bool = location == "warehouse" or (location == "underDesk" and dive_progress > 0.65)
		if hidden and float(ussr["angry_timer"]) <= 0.8:
			ussr["state"] = "leaving"
			ussr["timer"] = maxf(11.0, 23.0 - float(lvl_ai) * 0.55)
			show_speech("РОЖДЁН В СССР", "Скрылся! Напишу жалобу!", 2.2, 1)
		elif not hidden and float(ussr["angry_timer"]) <= 0.0:
			trigger_screamer("ussr", "Мужик «Рождён в СССР» разозлился, а вы не спрятались!")
	elif st == "leaving":
		ussr["timer"] = float(ussr["timer"]) - dt
		if float(ussr["timer"]) <= 0.0:
			ussr["state"] = "away"
			ussr["timer"] = maxf(10.0, 22.0 - float(lvl_ai) * 0.52) * (0.72 + randf() * 0.56)

func _update_tumba(dt: float) -> void:
	var lvl_ai: int = int(ai["tumba"])
	if lvl_ai == 0:
		return
	tumba["anim"] = float(tumba["anim"]) + dt * 5.0
	var st: String = str(tumba["state"])
	if st == "away":
		tumba["timer"] = float(tumba["timer"]) - dt
		if float(tumba["timer"]) <= 0.0 and is_counter_empty():
			tumba["state"] = "approaching"
			tumba["timer"] = 2.6
			SoundEngine.footstep(true, mom["state"] == "dressing", 0.0)
	elif st == "approaching":
		tumba["timer"] = float(tumba["timer"]) - dt
		if float(tumba["timer"]) <= 0.0:
			tumba["state"] = "waiting"
			tumba["scanned"] = false
			tumba["carry_progress"] = 0.0
			tumba["patience"] = maxf(13.0, 19.0 - float(lvl_ai) * 0.2)
			SoundEngine.tumba_thud()
			show_speech("ТУМБА", "Здарова, мне 30, у меня огромная тумба. Пикай код [E].", 3.2, 1)
	elif st == "waiting":
		tumba["patience"] = float(tumba["patience"]) - dt
		if float(tumba["patience"]) <= 0.0:
			trigger_screamer("tumba", "Тумба не дождался сканирования кода.")
	elif st == "carrying":
		tumba["patience"] = float(tumba["patience"]) - dt
		var carrying_now: bool = location == "desk" and not cameras_open and dive_progress < 0.1 and (holding_tumba or Input.is_key_pressed(KEY_R))
		if carrying_now:
			tumba["carry_progress"] = float(tumba["carry_progress"]) + dt * 0.22
			tumba["patience"] = float(tumba["patience"]) + dt * 0.65
			if float(tumba["carry_progress"]) >= 1.0:
				SoundEngine.give()
				holding_tumba = false
				orders_this_night += 1
				SaveManager.progress["orders_served"] = int(SaveManager.progress.get("orders_served", 0)) + 1
				hit_flash = 0.24
				tumba["carry_progress"] = 0.0
				tumba["state"] = "leaving"
				tumba["timer"] = maxf(22.0, 42.0 - float(lvl_ai) * 0.75)
				show_speech("ТУМБА", "Отлично, тумба на месте! Потащил домой.", 2.8, 1)
				return
		if float(tumba["patience"]) <= 0.0:
			holding_tumba = false
			trigger_screamer("tumba", "Вы слишком долго несли товар для Тумбы!")
	elif st == "leaving":
		tumba["timer"] = float(tumba["timer"]) - dt
		if float(tumba["timer"]) <= 0.0:
			tumba["state"] = "away"
			tumba["timer"] = maxf(19.0, 40.0 - float(lvl_ai) * 0.72) * (0.72 + randf() * 0.55)

func _update_mom(dt: float) -> void:
	var lvl_ai: int = int(ai["mom"])
	if lvl_ai == 0:
		return
	mom["anim"] = float(mom["anim"]) + dt * 6.0
	var st: String = str(mom["state"])
	if st == "away":
		mom["timer"] = float(mom["timer"]) - dt
		if float(mom["timer"]) <= 0.0 and is_counter_empty():
			mom["state"] = "approaching"
			mom["timer"] = 2.4
			SoundEngine.footstep(false, false, 0.35)
	elif st == "approaching":
		mom["timer"] = float(mom["timer"]) - dt
		if float(mom["timer"]) <= 0.0:
			mom["state"] = "waiting"
			mom["scanned"] = false
			var total_items: int = 5 + (randi() % 5)
			mom["items_total"] = total_items
			mom["items_given"] = 0
			mom["timer"] = maxf(15.0, 22.0 - float(lvl_ai) * 0.25)
			SoundEngine.mom_sigh()
			show_speech("ЖЕНЩИНА С РЕБЁНКОМ", "Пикните код и принесите коробку (%d шт.)!" % total_items, 3.0, 1)
	elif st == "waiting" or st == "giving":
		mom["timer"] = float(mom["timer"]) - dt
		if float(mom["timer"]) <= 0.0:
			if active_order.size() > 0 and str(active_order["owner"]) == "mom":
				active_order = {}
			trigger_screamer("mom", "Не успели выдать все товары женщине с ребёнком.")
	elif st == "dressing":
		mom["dress_timer"] = float(mom["dress_timer"]) - dt
		mom["noise_timer"] = float(mom["noise_timer"]) - dt
		if float(mom["noise_timer"]) <= 0.0:
			mom["noise_timer"] = 0.95
			SoundEngine.tone(420.0 + randf() * 140.0, 0.2, "sawtooth", 0.08, 0.65)
		if noise > 52.0:
			mom["will_be_angry"] = true
			mom["redness"] = minf(1.0, float(mom["redness"]) + dt * 0.24)
		elif float(mom["fake_red_timer"]) > 0.0 and not bool(mom["will_be_angry"]):
			mom["fake_red_timer"] = float(mom["fake_red_timer"]) - dt
			mom["redness"] = minf(0.62, float(mom["redness"]) + dt * 0.28)
		elif bool(mom["will_be_angry"]) and float(mom["dress_timer"]) < 4.5:
			mom["redness"] = minf(1.0, (4.5 - float(mom["dress_timer"])) / 4.5)
		else:
			mom["redness"] = maxf(0.0, float(mom["redness"]) - dt * 0.35)
		if float(mom["dress_timer"]) <= 0.0:
			if bool(mom["will_be_angry"]):
				mom["state"] = "angry"
				mom["redness"] = 1.0
				mom["angry_timer"] = maxf(2.6, 3.5 - float(lvl_ai) * 0.05)
				SoundEngine.tone(140.0, 0.4, "sawtooth", 0.2, 0.5)
				show_speech("ЖЕНЩИНА С РЕБЁНКОМ", "ВЕЩИ УЖАСНЫЕ И ШУМНО! ПРЯЧЬСЯ!", 2.8, 2)
			else:
				mom["state"] = "leaving"
				mom["timer"] = maxf(12.0, 24.0 - float(lvl_ai) * 0.5) * (0.75 + randf() * 0.5)
				show_speech("ЖЕНЩИНА С РЕБЁНКОМ", "Всё подошло, забираем!", 2.4, 1)
	elif st == "angry":
		mom["angry_timer"] = float(mom["angry_timer"]) - dt
		var hidden: bool = location == "warehouse" or (location == "underDesk" and dive_progress > 0.65)
		if hidden and float(mom["angry_timer"]) <= 0.8:
			mom["state"] = "leaving"
			mom["redness"] = 0.0
			mom["timer"] = maxf(14.0, 26.0 - float(lvl_ai) * 0.55)
		elif not hidden and float(mom["angry_timer"]) <= 0.0:
			trigger_screamer("mom", "Женщина вышла злой из примерочной, а вы не спрятались!")
	elif st == "leaving":
		mom["timer"] = float(mom["timer"]) - dt
		if float(mom["timer"]) <= 0.0:
			mom["state"] = "away"
			mom["redness"] = 0.0
			mom["timer"] = maxf(14.0, 26.0 - float(lvl_ai) * 0.55)

func _update_cold_and_platon(dt: float) -> void:
	platon["anim"] = float(platon["anim"]) + dt * 3.2
	var lvl_ai: int = int(ai["platon"])
	if location == "warehouse":
		platon["time_since_warehouse"] = 0.0
		platon["stare_timer"] = 0.0
		if platon["state"] == "pvzFreeze":
			platon["state"] = "cooldown"
		cold += dt * (10.5 + float(lvl_ai) * 0.48)
		if cold >= 100.0:
			trigger_screamer("platon", "Холод на складе достиг 100% — Дух Платона заморозил вас!")
		return
	if lvl_ai <= 0:
		cold = maxf(0.0, cold - dt * 17.0)
		return

	platon["time_since_warehouse"] = float(platon["time_since_warehouse"]) + dt
	var freeze_delay: float = maxf(20.0, 35.0 - float(lvl_ai) * 0.58)
	var refreeze_delay: float = maxf(24.0, 40.0 - float(lvl_ai) * 0.58)
	var side: int = int(platon["side"])
	var looking: bool = location == "desk" and not cameras_open and not repair_open and dive_progress < 0.25 and ((side == -1 and view_yaw <= -0.24) or (side == 1 and view_yaw >= 0.24))

	if platon["state"] == "idle":
		cold = maxf(0.0, cold - dt * 17.0)
		if float(platon["time_since_warehouse"]) >= freeze_delay:
			platon["state"] = "pvzFreeze"
			platon["side"] = -1 if randf() < 0.5 else 1
			platon["stare_timer"] = 0.0
			SoundEngine.tone(185.0, 0.65, "sine", 0.14, float(platon["side"]) * 0.6, 82.0)
			show_speech("ДУХ ПЛАТОНА", "Холодно! Дух %s! Посмотрите мышью на него!" % ("слева" if int(platon["side"]) == -1 else "справа"), 3.4, 2)
	elif platon["state"] == "pvzFreeze":
		cold = minf(100.0, cold + dt * (5.6 + float(lvl_ai) * 0.26))
		if cold >= 100.0:
			trigger_screamer("platon", "Дух Платона заморозил вас прямо в ПВЗ!")
			return
		if looking:
			platon["stare_timer"] = float(platon["stare_timer"]) + dt
			if float(platon["stare_timer"]) >= 0.22:
				platon["state"] = "cooldown"
				platon["stare_timer"] = 0.0
				platon["time_since_warehouse"] = 0.0
				platon["appear_timer"] = 6.0 + randf() * 5.0
				hit_flash = 0.16
				SoundEngine.tone(420.0, 0.26, "triangle", 0.11, float(side) * 0.45, 160.0)
				show_speech("ДУХ ПЛАТОНА", "Вы поймали его взглядом — мороз отступил.", 2.4, 1)
		else:
			platon["stare_timer"] = maxf(0.0, float(platon["stare_timer"]) - dt * 0.5)
	elif platon["state"] == "cooldown":
		cold = maxf(0.0, cold - dt * 16.0)
		if float(platon["appear_timer"]) > 0.0:
			platon["appear_timer"] = float(platon["appear_timer"]) - dt
		if float(platon["time_since_warehouse"]) >= refreeze_delay:
			platon["state"] = "pvzFreeze"
			platon["side"] = -1 if randf() < 0.5 else 1
			platon["stare_timer"] = 0.0
			SoundEngine.tone(170.0, 0.65, "sine", 0.14, float(platon["side"]) * 0.6, 78.0)
			show_speech("ДУХ ПЛАТОНА", "Он снова морозит ПВЗ %s!" % ("слева" if int(platon["side"]) == -1 else "справа"), 3.2, 2)

func _update_cola(dt: float) -> void:
	var lvl_ai: int = int(ai["cola"])
	if lvl_ai == 0:
		return
	spirit_timer -= dt
	if spirit_timer <= 0.0:
		spirit_timer = maxf(15.0, 27.0 - float(lvl_ai) * 0.55)
		var free_bottles: Array = []
		for b in cola_bottles:
			if bool(b["present"]) and not bool(b["has_spirit"]):
				free_bottles.append(b)
		if free_bottles.size() > 0:
			var picked: Dictionary = free_bottles[randi() % free_bottles.size()]
			picked["has_spirit"] = true
			picked["spirit_prog"] = 0.06
			SoundEngine.tone(240.0, 0.25, "sawtooth", 0.08, 0.0, 120.0)

	var lit_radius: float = minf(viewport_w, viewport_h) * 0.26
	for i in range(cola_bottles.size()):
		var b: Dictionary = cola_bottles[i]
		if not bool(b["present"]) or not bool(b["has_spirit"]):
			continue
		var bx: float = viewport_w * (0.28 + float(i) * 0.22)
		var by: float = viewport_h * 0.66
		var dist: float = Vector2(mouse_x - bx, mouse_y - by).length()
		var lit: bool = location == "underDesk" and dive_progress > 0.72 and flashlight_on and dist < lit_radius
		if lit:
			b["spirit_prog"] = float(b["spirit_prog"]) - dt * 0.98
			if float(b["spirit_prog"]) <= 0.0:
				b["has_spirit"] = false
				b["spirit_prog"] = 0.0
				b["present"] = false
				hit_flash = 0.24
				SoundEngine.banish()
				show_speech("КОЛА 5Л", "Злой дух изгнан! Новая баклажка бежит на КАМ 2.", 3.0, 1)
		elif carriers["state"] != "atDesk":
			b["spirit_prog"] = float(b["spirit_prog"]) + dt * (0.028 + float(lvl_ai) * 0.0014)
			if float(b["spirit_prog"]) >= 1.0:
				trigger_screamer("cola", "Злой дух заразил баклажку COLA 5L!")
				return

	var alive: int = 0
	for b in cola_bottles:
		if bool(b["present"]):
			alive += 1
	if alive == 0 and running_colas.size() == 0:
		trigger_screamer("cola", "Все баклажки COLA 5L пропали!")
		return
	if alive + running_colas.size() < 3:
		cola_spawn_timer -= dt
		if cola_spawn_timer <= 0.0:
			spawn_running_cola()
			cola_spawn_timer = maxf(7.0, 12.0 - float(lvl_ai) * 0.2)

	var idx: int = running_colas.size() - 1
	while idx >= 0:
		var rc: Dictionary = running_colas[idx]
		rc["progress"] = float(rc["progress"]) + dt * float(rc["speed"])
		rc["leg_phase"] = float(rc["leg_phase"]) + dt * 15.0
		if float(rc["progress"]) >= 1.0:
			for b in cola_bottles:
				if not bool(b["present"]):
					b["present"] = true
					b["has_spirit"] = false
					b["spirit_prog"] = 0.0
					SoundEngine.tone(720.0, 0.09, "triangle", 0.14, 0.0)
					break
			running_colas.remove_at(idx)
		idx -= 1

func get_clock_text() -> String:
	var hour: int = int(floor((time_elapsed / GameData.SHIFT_SECONDS) * 6.0))
	if hour >= 6:
		return "06:00 AM"
	return "12:00 AM" if hour == 0 else "0%d:00 AM" % hour

func get_action_mode() -> String:
	if location != "desk" or cameras_open or repair_open or dive_progress > 0.2:
		return "none"
	if ded["state"] == "ready":
		if not bool(ded["scanned"]):
			return "scanDed"
		if active_order.size() > 0 and str(active_order["owner"]) == "ded" and bool(active_order["picked_up"]):
			return "giveDed"
		return "needWarehouse"
	if ussr["state"] == "waiting":
		if not bool(ussr["scanned"]):
			return "scanUssr"
		if active_order.size() > 0 and str(active_order["owner"]) == "ussr" and bool(active_order["picked_up"]):
			return "giveUssr"
		return "needWarehouse"
	if mom["state"] == "waiting":
		return "scanMom"
	if mom["state"] == "giving":
		if active_order.size() > 0 and str(active_order["owner"]) == "mom" and bool(active_order["picked_up"]):
			return "giveMom"
		return "needWarehouse"
	if tumba["state"] == "waiting":
		return "scanTumba"
	if tumba["state"] == "carrying":
		return "carryTumba"
	return "none"

func get_alerts() -> Array:
	var alerts: Array = []
	if carriers["state"] == "atDesk":
		alerts.append({"label": "ПЕРЕВОЗЧИКИ У СТОЙКИ — ПОД СТОЛ!", "tone": "danger"})
	elif carriers["state"] == "outside":
		alerts.append({"label": "Шаги у двери!", "tone": "warn"})
	if ussr["state"] == "angry":
		alerts.append({"label": "СССР В ЯРОСТИ — ПРЯЧЬСЯ!", "tone": "danger"})
	if mom["state"] == "angry":
		alerts.append({"label": "МАМА В ЯРОСТИ — ПРЯЧЬСЯ!", "tone": "danger"})
	if platon["state"] == "pvzFreeze":
		alerts.append({"label": "ДУХ ПЛАТОНА %s!" % ("СЛЕВА" if int(platon["side"]) == -1 else "СПРАВА"), "tone": "info"})
	if bool(sys_error["cams"]):
		alerts.append({"label": "СБОЙ КАМЕР", "tone": "danger"})
	if bool(sys_error["vent"]):
		alerts.append({"label": "СБОЙ ВЫТЯЖКИ", "tone": "danger"})
	if bool(sys_error["power"]):
		alerts.append({"label": "СБОЙ ПИТАНИЯ", "tone": "warn"})
	for b in cola_bottles:
		if bool(b["present"]) and bool(b["has_spirit"]):
			alerts.append({"label": "ДУХ В КОЛЕ 5Л!", "tone": "danger"})
			break
	if stink >= 60.0:
		alerts.append({"label": "ВОНЬ %d%%" % int(stink), "tone": "warn"})
	if cold >= 60.0:
		alerts.append({"label": "ХОЛОД %d%%" % int(cold), "tone": "info"})
	return alerts

func get_menu_caption() -> String:
	var item: Dictionary = GameData.MENU_CHARS[menu_idx % GameData.MENU_CHARS.size()]
	return "%s · %s" % [str(item["title"]), str(item["role"])]

func handle_world_click(pos: Vector2) -> bool:
	if phase != "playing":
		return false
	if location == "warehouse":
		for pz in parcel_zones:
			var r: Rect2 = pz["rect"]
			if r.has_point(pos):
				if active_order.size() > 0 and not bool(active_order["picked_up"]) and int(pz["shelf_index"]) == int(active_order["shelf_index"]):
					return take_warehouse_order()
		return false
	if location == "desk" and not cameras_open and not repair_open and dive_progress < 0.2:
		var sx: float = viewport_w / 1280.0
		var sy: float = viewport_h / 720.0
		var pan_x: float = -view_yaw * (viewport_w * 0.34)
		var desk_pan_x: float = -view_yaw * (viewport_w * 0.055)
		# Clickable wall vent on desk
		var vent_r := Rect2(pan_x + viewport_w * 0.16 - 68.0 * sx, viewport_h * 0.11 + 50.0 * sy, 136.0 * sx, 76.0 * sy)
		if vent_r.has_point(pos):
			toggle_vent()
			return true
		# Clickable gazyava bottle on desk
		if gazyava_charges > 0:
			var gx: float = viewport_w * 0.72 + desk_pan_x
			var gy: float = viewport_h * 0.64 - 58.0
			var gaz_r := Rect2(gx - 14.0, gy - 12.0, 56.0, 82.0)
			if gaz_r.has_point(pos):
				use_gazyava()
				return true
	return false
