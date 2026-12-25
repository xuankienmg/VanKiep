extends Node
## Âm thanh game. Gọi play("ten") cho hiệu ứng.
## File res://assets/sfx/<ten>.ogg|.wav được ưu tiên (bộ "Mẫu mới" sinh bằng tools/sfx/build_sfx.mjs);
## thiếu file thì dùng âm tổng hợp bằng code bên dưới làm dự phòng.

const Txt = preload("res://scripts/text.gd")
const RATE := 22050
var streams := {}
var players: Array = []
var next_player := 0
var last_played := {}
const PREFS := "user://presentation.cfg"
const CHANNELS := ["Music", "SFX", "UI"]
var levels := [65, 90, 85]
var quality := 2
var quick_spin := false
var allow_shake := true
var low_flash := false
var fullscreen := false
var win_size := Vector2i.ZERO # cỡ cửa sổ đã chọn; (0, 0) = mặc định của dự án (áp ở display.gd)
var language := "" # ngôn ngữ người chơi đã chọn; "" = theo hệ điều hành
var music: Array[AudioStreamPlayer] = []
## Nhạc nền theo màn: 0 chuẩn bị, 1 giao chiến, 2 màn chính + cây. Số dB cân ba bản về cùng độ to (~-14 LUFS).
const PREP := 0
const BATTLE := 1
const HOME := 2
const TRACKS := [["prep_loop", -4.5], ["battle_loop", -6.0], ["home_loop", -7.0]]
var combat := false
var at_home := false
var mix := [0.0, 0.0, 0.0] # mức hiện tại của từng bản khi chuyển chéo
var resume := [0.0, 0.0, 0.0] # chỗ dừng (giây): quay lại thì nghe tiếp, không lặp mãi đoạn mở đầu mỗi đợt
var duck := 0.0
var muted := false:
	set(value):
		muted = value
		if not music.is_empty():
			apply_levels()
			save_options()


func save_options() -> void:
	var cfg := ConfigFile.new()
	for key in ["levels", "muted", "quality", "allow_shake", "low_flash", "quick_spin", "language", "fullscreen", "win_size"]:
		cfg.set_value("presentation", key, get(key))
	if cfg.save(PREFS) != OK:
		push_warning("Không lưu được tùy chọn âm thanh và hình ảnh.")


func apply_levels() -> void:
	for i in CHANNELS.size():
		var idx := AudioServer.get_bus_index(CHANNELS[i])
		AudioServer.set_bus_mute(idx, muted or levels[i] == 0)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, levels[i] / 100.0)))


func _setup_music() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		for key in ["muted", "allow_shake", "low_flash", "quick_spin", "fullscreen"]:
			var flag = cfg.get_value("presentation", key, get(key))
			if flag is bool:
				set(key, flag)
		var q = cfg.get_value("presentation", "quality", quality)
		if q is int:
			quality = clampi(q, 0, 2)
		var size = cfg.get_value("presentation", "win_size", win_size)
		if size is Vector2i:
			win_size = size
		var lang = cfg.get_value("presentation", "language", "")
		if lang is String and Txt.locales().has(lang):
			language = lang
			TranslationServer.set_locale(lang)
		var saved = cfg.get_value("presentation", "levels", [])
		if saved is Array and saved.size() == 3:
			for i in 3:
				if saved[i] is int:
					levels[i] = clampi(saved[i], 0, 100)
	for channel in CHANNELS:
		if AudioServer.get_bus_index(channel) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, channel)
	apply_levels()
	for t in TRACKS:
		var track := AudioStreamPlayer.new()
		var ogg: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % t[0])
		ogg.loop = true
		track.stream = ogg
		track.bus = "Music"
		track.volume_db = -80
		add_child(track)
		music.append(track)


func _process(delta: float) -> void:
	var want := BATTLE if combat else (HOME if at_home else PREP)
	duck = maxf(0.0, duck - delta)
	for i in music.size():
		mix[i] = move_toward(mix[i], 1.0 if i == want else 0.0, delta / 0.8)
		var gain: float = mix[i]
		var track := music[i]
		if gain <= 0.0:
			if track.playing:
				resume[i] = track.get_playback_position()
				track.stop()
			continue
		track.volume_db = -15.0 + TRACKS[i][1] + linear_to_db(gain) - 7.0 * minf(1.0, duck * 2.0)
		if not track.playing:
			track.play(resume[i])


func _exit_tree() -> void:
	for player in players + music:
		player.stop()
		player.stream = null
var volume_db := -6.0

# ---------------- trộn âm khi đông người ----------------
## Mỗi âm thuộc một nhóm; nhóm có trần số tiếng cùng lúc (CAP) và mức âm (VOL_DB). Tổng tiếng trong trận ≤ TOTAL.
## "big" (ult, boss, đệ tử ngã) luôn phát và nén các nhóm khác DUCK_DB trong DUCK_SEC giây — tiếng chiêu không bị hit đè.
## Nhóm hit / enemy / accent / die: nhiều tiếng trong COALESCE_MS gộp làm một (tiếng đầu to thêm chút theo số lần).
## "ui" (bàn chiêu mộ, nút, thắng/thua) không bị giới hạn. Âm không có trong CAT coi là "fx".
const SUMMON := ["summon_seal", "spin_pop_0", "spin_pop_1", "spin_pop_2", "spin_pop_3",
	"spin_latch_0", "spin_latch_1", "spin_latch_2", "spin_latch_3", "spin_latch_4", "spin_latch_5", "spin_latch_6", "spin_latch_7",
	"spin_lock", "spin_win", "spin_win_chan", "spin_win_kieu", "summon_win", "summon_wind", "summon_triad", "summon_gather",
	"summon_q0", "summon_q1", "summon_q2", "summon_q3",
	"summon_moon", "summon_moon_fast", "summon_eclipse", "summon_eclipse_fast",
	"summon_truc_co", "summon_ket_dan", "summon_nguyen_anh"]
## Âm tổng hợp bằng tools/sfx/build_extra.mjs (chỉ có ở dạng file).
const EXTRA := ["hit_thu", "hit_tran", "hit_khoi", "boss_shell", "revive", "dodge", "block",
	"coin", "bag_in", "merchant", "run_win", "run_lose"]
const CAT := {
	"ult": "big", "ult_the": "big", "ult_kiem": "big", "ult_loi": "big", "ult_dan": "big", "boss_appear": "big", "unit_die": "big", "leak": "big",
	"hit_the": "hit", "hit_kiem": "hit", "hit_loi": "hit", "hit_dan": "hit",
	"hit_thu": "hit", "hit_tran": "hit", "hit_khoi": "hit",
	"boss_shell": "big", "revive": "big", "dodge": "accent", "block": "accent",
	"coin": "ui", "bag_in": "ui", "merchant": "ui", "run_win": "ui", "run_lose": "ui",
	"claw": "enemy",
	"enemy_die": "die", "heal": "heal",
	"click": "ui", "tick": "ui", "stop": "ui", "tam_tai": "ui", "miss": "ui", "recruit": "ui", "unlock": "ui", "drop": "ui", "pop": "ui",
	"wheel_tick": "ui", "wheel_stop": "ui", "wheel_final": "ui", "win": "ui", "lose": "ui", "wave_start": "ui",
}
const CAP := {"big": 3, "fx": 3, "hit": 2, "enemy": 1, "accent": 1, "die": 2, "heal": 1}
const VOL_DB := {"big": 0.0, "fx": -1.5, "hit": -3.0, "enemy": -5.0, "accent": -2.0, "die": -2.5, "heal": -3.0, "ui": 0.0}
const DUCK_DB := {"fx": -5.0, "hit": -9.0, "enemy": -10.0, "accent": -6.0, "die": -6.0, "heal": -6.0}
const TOTAL := 9
const DUCK_SEC := 0.45
const COALESCE_MS := 60
const COALESCE := ["hit", "enemy", "accent", "die"]
var voices: Array = [] # [{p, cat, end (ms)}] tiếng đang kêu (trừ ui)
var duck_until := 0
var _co := {} # nhóm → {t, n, p, db}: tiếng đầu của loạt gộp
var _variation := RandomNumberGenerator.new()
var dropped := 0 # số tiếng bị bỏ (test đọc)


func _ready() -> void:
	_setup_music()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		players.append(p)
	_build()


static func cat_of(name: String) -> String:
	return "ui" if name in SUMMON or name in ["skill_chime", "skill_finish"] else String(CAT.get(name, "fx"))


# Ngũ cung đi lên, kết ở Mi với tiếng gảy ngắn riêng của Thiên Bàn.
const SKILL_SCALE := [0, 2, 4, 7, 9]


func play_unlock_beat(step: int, last_step: int) -> void:
	var degree := step - last_step + 2
	var semitones := 12 * floori(degree / 5.0) + int(SKILL_SCALE[posmod(degree, 5)])
	play("skill_chime", pow(2.0, semitones / 12.0))
	if step == last_step:
		play("skill_finish")


func _prune(now: int) -> void:
	voices = voices.filter(func(v): return int(v.end) > now and (v.p as AudioStreamPlayer).playing)


func count(cat: String) -> int:
	_prune(Time.get_ticks_msec())
	return voices.filter(func(v): return v.cat == cat).size()


## Player rảnh; hết thì cướp tiếng ưu tiên thấp / cũ nhất (không cướp "big" nếu còn lựa chọn).
func _take_player() -> AudioStreamPlayer:
	for i in players.size():
		var p: AudioStreamPlayer = players[(next_player + i) % players.size()]
		if not p.playing:
			next_player = (players.find(p) + 1) % players.size()
			return p
	var order := ["ui", "enemy", "accent", "hit", "die", "heal", "fx", "big"]
	var best = null
	for v in voices:
		if best == null or order.find(v.cat) < order.find(best.cat) or (v.cat == best.cat and int(v.end) < int(best.end)):
			best = v
	if best != null:
		voices.erase(best)
		return best.p
	var p0: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % players.size()
	return p0


func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if muted or not streams.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(name, -1000)) < 45: # tránh dồn tiếng khi tua nhanh
		return
	var cat := cat_of(name)
	var db := volume_db + vol_db + float(VOL_DB.get(cat, 0.0))
	if cat != "ui":
		_prune(now)
		if COALESCE.has(cat) and _co.has(cat) and now - int(_co[cat].t) < COALESCE_MS:
			var c: Dictionary = _co[cat]
			c.n = int(c.n) + 1
			var pc: AudioStreamPlayer = c.p
			if pc.playing:
				pc.volume_db = float(c.db) + minf(4.0, 1.5 * log(float(c.n)) / log(2.0))
			dropped += 1
			return
		var n_cat := voices.filter(func(v): return v.cat == cat).size()
		if cat == "big":
			if n_cat >= int(CAP.big): # chiêu lớn chồng nhau: thay tiếng lớn cũ nhất
				for v in voices:
					if v.cat == "big":
						(v.p as AudioStreamPlayer).stop()
						voices.erase(v)
						break
		elif n_cat >= int(CAP.get(cat, 3)) or voices.size() >= TOTAL:
			dropped += 1
			return
		if cat == "big":
			duck_until = now + int(DUCK_SEC * 1000.0)
			for v in voices:
				if v.cat != "big":
					(v.p as AudioStreamPlayer).volume_db += float(DUCK_DB.get(v.cat, -5.0))
		elif now < duck_until:
			db += float(DUCK_DB.get(cat, -5.0))
	last_played[name] = now
	var p := _take_player()
	p.bus = "UI" if cat == "ui" else "SFX"
	if name == "boss_appear" or name.begins_with("ult"):
		duck = 1.2
	if name in ["spin_win_chan", "spin_win_kieu", "summon_q2", "summon_q3", "summon_triad", "summon_truc_co", "summon_ket_dan", "summon_nguyen_anh", "run_win", "run_lose"]:
		duck = maxf(duck, 1.0)
	if name.begins_with("summon_moon") or name.begins_with("summon_eclipse"):
		duck = maxf(duck, 0.8 if name.ends_with("_fast") else 2.1)
	p.stream = streams[name]
	if cat == "hit" or name in ["blade", "arc", "dew"]:
		pitch *= _variation.randf_range(0.955, 1.045)
		db += _variation.randf_range(-1.1, 0.2)
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()
	if cat != "ui":
		var len_s: float = p.stream.get_length() / maxf(pitch, 0.1) if p.stream != null else 0.5
		voices.append({"p": p, "cat": cat, "end": now + int(minf(len_s, 1.5) * 1000.0)})
		if COALESCE.has(cat):
			_co[cat] = {"t": now, "n": 1, "p": p, "db": db}


# ---------------- tổng hợp ----------------
## Một nốt: kiểu sóng sine|square|saw|noise, tần số trượt f0→f1, đường bao attack/decay.
func _note(dur: float, f0: float, f1: float, wave := "sine", vol := 0.5, attack := 0.005) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var noise_hold := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t)
		ph += f / RATE
		var s := 0.0
		match wave:
			"sine": s = sin(TAU * ph)
			"square": s = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"saw": s = 2.0 * fmod(ph, 1.0) - 1.0
			"noise":
				if i % maxi(1, int(RATE / maxf(f, 1.0))) == 0:
					noise_hold = randf() * 2.0 - 1.0
				s = noise_hold
		var a := 1.0
		var at := attack * RATE
		if i < at:
			a = i / at
		var env := a * pow(1.0 - t, 2.2)
		out[i] = s * env * vol
	return out


func _mix(parts: Array, offsets: Array) -> PackedFloat32Array:
	var total := 0
	for i in parts.size():
		total = maxi(total, int(offsets[i] * RATE) + parts[i].size())
	var out := PackedFloat32Array()
	out.resize(total)
	for i in parts.size():
		var o := int(offsets[i] * RATE)
		var p: PackedFloat32Array = parts[i]
		for j in p.size():
			out[o + j] += p[j]
	return out


func _to_stream(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		var v := int(clampf(buf[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s


func _arp(freqs: Array, step: float, dur: float, wave := "sine", vol := 0.35) -> PackedFloat32Array:
	var parts := []
	var offs := []
	for i in freqs.size():
		parts.append(_note(dur, freqs[i], freqs[i], wave, vol))
		offs.append(i * step)
	return _mix(parts, offs)


func _build() -> void:
	var defs := {
		"skill_finish": _mix([
			_note(.32, 334, 329.63, "sine", .21, .002),
			_note(.24, 994, 987.77, "sine", .12, .003),
			_note(.19, 1320, 1318.51, "sine", .085, .002),
			_note(.10, 1975.53, 1975.53, "sine", .035, .002)
		], [0.0, .024, .065, .078]),
		"skill_chime": _mix([
			_note(.36, 523.25, 523.25, "sine", .33, .004),
			_note(.19, 1047, 1047, "sine", .12, .002),
			_note(.09, 1573, 1573, "sine", .055, .002)
		], [0.0, 0.0, 0.0]),
		"click": _note(0.05, 900, 700, "square", 0.18),
		"tick": _note(0.03, 2400, 1800, "square", 0.08),
		"stop": _mix([_note(0.09, 420, 300, "sine", 0.4), _note(0.05, 3000, 3000, "noise", 0.12)], [0.0, 0.0]),
		"hit_row": _arp([523.25, 659.25, 783.99, 1046.5], 0.07, 0.22, "sine", 0.3),
		"tam_tai": _mix([_arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0], 0.06, 0.3, "sine", 0.28), _note(0.9, 2093, 2093, "sine", 0.08, 0.2)], [0.0, 0.3]),
		"miss": _note(0.22, 240, 150, "saw", 0.18),
		"recruit": _mix([_note(0.35, 392, 392, "sine", 0.3, 0.02), _note(0.35, 587.3, 587.3, "sine", 0.25, 0.02)], [0.0, 0.08]),
		"sword": _mix([_note(0.12, 6000, 2500, "noise", 0.22), _note(0.1, 1400, 700, "sine", 0.15)], [0.0, 0.0]),
		"zap": _mix([_note(0.16, 180, 90, "square", 0.18), _note(0.14, 8000, 4000, "noise", 0.18)], [0.0, 0.0]),
		"punch": _mix([_note(0.14, 140, 50, "sine", 0.55), _note(0.06, 1500, 800, "noise", 0.2)], [0.0, 0.0]),
		"heal": _arp([880, 1174.7], 0.06, 0.22, "sine", 0.18),
		"claw": _note(0.08, 4000, 1500, "noise", 0.2),
		"enemy_die": _mix([_note(0.25, 320, 70, "saw", 0.2), _note(0.18, 2000, 500, "noise", 0.12)], [0.0, 0.0]),
		"unit_die": _note(0.4, 260, 60, "square", 0.2),
		"leak": _mix([_note(0.18, 110, 100, "square", 0.25), _note(0.18, 110, 100, "square", 0.25)], [0.0, 0.24]),
		"wave_start": _mix([_note(0.6, 98, 98, "sine", 0.5, 0.01), _note(0.5, 196, 196, "sine", 0.2, 0.01)], [0.0, 0.0]),
		"win": _arp([523.25, 659.25, 783.99, 1046.5], 0.12, 0.45, "sine", 0.3),
		"lose": _arp([392.0, 329.63, 261.63, 196.0], 0.2, 0.5, "saw", 0.16),
		"unlock": _mix([_arp([659.25, 987.77, 1318.5], 0.07, 0.35, "sine", 0.25), _note(0.6, 2637, 2637, "sine", 0.05, 0.1)], [0.0, 0.15]),
		"drop": _mix([_note(0.08, 220, 160, "sine", 0.45), _note(0.03, 3000, 3000, "noise", 0.1)], [0.0, 0.0]),
		"pop": _mix([_note(0.12, 500, 1400, "sine", 0.35), _note(0.05, 5000, 5000, "noise", 0.1)], [0.0, 0.0]),
		"ult": _mix([_note(0.5, 200, 800, "saw", 0.15), _note(0.4, 6000, 2000, "noise", 0.15)], [0.0, 0.1]),
	}
	# Âm chỉ có ở dạng file (không có bản tổng hợp dự phòng)
	for k in SUMMON + EXTRA + ["boss_appear", "wheel_tick", "wheel_stop", "wheel_final",
			"blade", "arc", "dew", "hit_the", "ult_the", "hit_kiem", "ult_kiem", "hit_loi", "ult_loi", "hit_dan", "ult_dan"]:
		for ext in ["ogg", "wav"]:
			var path := "res://assets/sfx/%s.%s" % [k, ext]
			if ResourceLoader.exists(path):
				streams[k] = load(path)
				break
	for k in defs:
		var path_ogg := "res://assets/sfx/%s.ogg" % k
		var path_wav := "res://assets/sfx/%s.wav" % k
		if ResourceLoader.exists(path_ogg):
			streams[k] = load(path_ogg)
		elif ResourceLoader.exists(path_wav):
			streams[k] = load(path_wav)
		else:
			streams[k] = _to_stream(defs[k])
