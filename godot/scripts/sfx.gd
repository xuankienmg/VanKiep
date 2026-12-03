extends Node
## Âm thanh game. Gọi play("ten") cho hiệu ứng, play_music("prep"|"battle"|"") cho nhạc nền.
## File res://assets/sfx/<ten>.ogg|.wav được ưu tiên (bộ "Hiện đại" sinh bằng tools/sfx/build_sfx.mjs);
## thiếu file thì dùng âm tổng hợp bằng code bên dưới làm dự phòng.

const RATE := 22050
const MUSIC_DB := -17.0
var streams := {}
var players: Array = []
var next_player := 0
var last_played := {}
var muted := false:
	set(v):
		muted = v
		if music_player != null:
			music_player.stream_paused = v
var volume_db := -6.0
## Nhạc nền đang tắt; đổi thành true để bật lại. Hiệu ứng âm thanh không bị ảnh hưởng.
var music_enabled := false
var music_player: AudioStreamPlayer
var music_name := ""
var music_tween: Tween


func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		players.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -80.0
	add_child(music_player)
	_build()


func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if muted or not streams.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(name, -1000)) < 45: # tránh dồn tiếng khi tua nhanh
		return
	last_played[name] = now
	var p: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = streams[name]
	p.pitch_scale = pitch
	p.volume_db = volume_db + vol_db
	p.play()


## Chuyển nhạc nền có fade. "" = tắt. Gọi lại cùng tên thì bỏ qua.
func play_music(name: String) -> void:
	if not music_enabled:
		name = ""
	if name == music_name:
		return
	music_name = name
	if music_tween != null:
		music_tween.kill()
	music_tween = create_tween()
	if music_player.playing:
		music_tween.tween_property(music_player, "volume_db", -60.0, 0.6)
		music_tween.tween_callback(music_player.stop)
	if name == "":
		return
	var path := "res://assets/music/%s_loop.wav" % name
	if not ResourceLoader.exists(path):
		path = "res://assets/music/%s_loop.ogg" % name
		if not ResourceLoader.exists(path):
			return
	var st: AudioStream = load(path)
	if st is AudioStreamWAV and st.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	elif st is AudioStreamOggVorbis:
		st.loop = true
	music_tween.tween_callback(func():
		music_player.stream = st
		music_player.volume_db = -40.0
		music_player.stream_paused = muted
		music_player.play())
	music_tween.tween_property(music_player, "volume_db", MUSIC_DB, 0.8)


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
	for k in ["khac_kim", "khac_moc", "khac_thuy", "khac_hoa", "khac_tho", "boss_appear"]:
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
