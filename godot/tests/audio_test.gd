extends SceneTree
## Kiểm tra bộ âm thanh: godot --headless --path godot -s res://tests/audio_test.gd
## - mọi âm game gọi đều nạp từ file trong assets/sfx (không rơi về bản tổng hợp)
## - nhạc chuyển chéo qua bus riêng, không lấy player của hiệu ứng
## - một đợt giao chiến có phát âm
const VK = preload("res://scripts/data.gd")
var main
var f := 0
var cleaning_up := false
var fails: Array = []


func check(ok: bool, msg: String) -> void:
	if not ok:
		fails.append(msg)


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func check_skill_chimes() -> void:
	var sfx = main.sfx
	var tv = main.tv
	var profile = preload("res://scripts/meta.gd").new("")
	var edges: Dictionary = profile.route("hs.dao_van").edges
	main.show_screen("tree")
	# Tua thời gian của cây trong một khung, bỏ giới hạn 45 ms của bộ trộn.
	var pitch := 0.0
	for i in 7:
		sfx.last_played.erase("skill_chime")
		var index: int = sfx.next_player
		if i == 0:
			tv.play_unlock("hs.dao_van", edges, {"hs.dao_van": "locked", "kim.tu_bao": "avail"}, false)
		else:
			tv._process(tv.STEP_TIME)
		var player: AudioStreamPlayer = sfx.players[index]
		check(player.stream == sfx.streams.skill_chime and player.bus == "UI", "Thiếu tiếng ngọc ở bước %d" % i)
		check(player.pitch_scale > pitch, "Cao độ phải tăng ở bước %d" % i)
		pitch = player.pitch_scale
		check(sfx.last_played.has("skill_finish") == (i == 6), "Chỉ phát âm kết ở đích")
		check(not sfx.last_played.has("unlock"), "Cây không dùng lại tiếng chiêu mộ")
		for p in sfx.players:
			p.stop()
	sfx.last_played.erase("skill_chime")
	sfx.last_played.erase("skill_finish")
	tv.play_unlock("kim.tu_bao", {}, {"kim.tu_bao": "avail"}, false)
	check(sfx.last_played.has("skill_finish") and sfx.last_played.has("skill_chime") and not sfx.last_played.has("unlock"), "Mở lẻ dùng âm riêng")
	main.show_screen("home")


func _process(_d: float) -> bool:
	if cleaning_up:
		if f >= 2010:
			quit(0 if fails.is_empty() else 1)
		f += 1
		return false
	f += 1
	if f == 3:
		var sfx = main.sfx
		for k in sfx.SUMMON + sfx.EXTRA + ["click", "tick", "stop", "hit_row", "tam_tai", "miss", "recruit", "drop", "pop", "unlock", "sword", "zap", "punch",
				"heal", "claw", "enemy_die", "unit_die", "leak", "wave_start", "win", "lose", "ult",
				"boss_appear", "wheel_tick", "wheel_stop", "wheel_final",
			"blade", "arc", "dew", "hit_the", "ult_the", "hit_kiem", "ult_kiem", "hit_loi", "ult_loi", "hit_dan", "ult_dan"]:
			check(sfx.streams.has(k), "thiếu âm " + k)
			if sfx.streams.has(k):
				check(sfx.streams[k].resource_path.begins_with("res://assets/sfx/"), "âm %s không nạp từ file" % k)
		check(sfx.get_child_count() == sfx.players.size() + sfx.music.size(), "Sai số player")
		check(sfx.players.size() == 12, "Thiếu player hiệu ứng")
		check_skill_chimes()
		check(sfx.music.size() == 3 and sfx.music[sfx.HOME].playing and not sfx.music[sfx.PREP].playing, "Màn chính phải phát nhạc riêng")
		for track in sfx.music:
			check(track.bus == "Music" and track.stream.loop, "Sai bus hoặc vòng lặp")
		sfx.at_home = false
		sfx._process(0.9)
		check(sfx.music[sfx.PREP].playing and not sfx.music[sfx.HOME].playing, "Thiếu nhạc chuẩn bị")
		sfx.combat = true
		sfx._process(0.4)
		check(sfx.music[0].playing and sfx.music[1].playing, "Không chuyển chéo nhạc")
		sfx._process(0.5)
		check(not sfx.music[0].playing and sfx.music[1].playing, "Chưa chuyển sang nhạc chiến đấu")
		# mọi môn (kể cả ba môn mở khoá) đánh thường đều có tiếng; Huyền Giáp cũng vậy
		for k in VK.SECT_KEYS + ["huyen_giap"]:
			var want: String = "boss_shell" if k == "huyen_giap" else "hit_" + k
			sfx.voices.clear()
			sfx._co.clear()
			sfx.last_played.erase(want)
			main.bview._vfx_sound({"kind": k})
			check(sfx.last_played.has(want), "%s không có tiếng %s" % [k, want])
		for p in sfx.players:
			p.stop()
		sfx.voices.clear()
		sfx._co.clear()
		sfx.last_played.clear()
		sfx.duck_until = 0
		# trộn âm: 4 đòn trúng cùng lúc (4 môn) gộp làm 1 tiếng
		var d0: int = sfx.dropped
		for k in ["hit_the", "hit_kiem", "hit_loi", "hit_dan"]:
			sfx.play(k)
		check(sfx.dropped - d0 == 3, "4 đòn trúng cùng lúc phải gộp còn 1 tiếng (bỏ %d)" % (sfx.dropped - d0))
		# nhóm fx có trần CAP: phát dồn 6 âm fx khác nhau → tối đa CAP.fx tiếng
		for k in ["sword", "zap", "punch", "hit_row", "heal", "drop"]:
			sfx.play(k)
		check(sfx.count("fx") <= int(sfx.CAP.fx), "nhóm fx vượt trần: %d" % sfx.count("fx"))
		check(sfx.voices.size() <= sfx.TOTAL, "tổng tiếng vượt trần")
		# big luôn phát và nén nhóm khác
		sfx.play("ult_kiem")
		check(sfx.count("big") >= 1 or sfx.duck_until > Time.get_ticks_msec(), "ult phải được phát và bật nén")
		check(sfx.duck > 0, "Tuyệt kĩ không giảm nhạc nền")
		check(sfx.duck_until > Time.get_ticks_msec(), "ult không bật nén tiếng khác")
		print("Trộn âm: bỏ/gộp %d tiếng, fx đang kêu %d, tổng %d" % [sfx.dropped, sfx.count("fx"), sfx.voices.size()])
		main.start_run()
	if f == 60:
		main.start_battle()
	if f > 60 and main.bview.battle != null:
		main.bview.speed = 8.0
	if f > 60 and main.bview.battle != null and main.bview.battle.over != "" and f < 2000:
		f = 2000
	if f >= 2000:
		print("Âm đã phát: ", main.sfx.last_played.keys())
		if fails.is_empty():
			print("AUDIO OK")
		else:
			for m in fails:
				print("LỖI: ", m)
		main.queue_free()
		cleaning_up = true
	return false
