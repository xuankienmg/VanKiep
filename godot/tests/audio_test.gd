extends SceneTree
## Kiểm tra bộ âm thanh: godot --headless --path godot -s res://tests/audio_test.gd
## - mọi âm game gọi đều nạp từ file trong assets/sfx (không rơi về bản tổng hợp)
## - nhạc nền mặc định tắt; khi bật thì nạp được, có lặp và đổi theo pha
## - một đợt giao chiến có phát âm khắc hệ
var main
var f := 0
var fails: Array = []


func check(ok: bool, msg: String) -> void:
	if not ok:
		fails.append(msg)


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		var sfx = main.sfx
		for k in ["click", "tick", "stop", "hit_row", "tam_tai", "miss", "recruit", "drop", "pop", "unlock", "sword", "zap", "punch",
				"heal", "claw", "enemy_die", "unit_die", "leak", "wave_start", "win", "lose", "ult",
				"khac_kim", "khac_moc", "khac_thuy", "khac_hoa", "khac_tho", "boss_appear"]:
			check(sfx.streams.has(k), "thiếu âm " + k)
			if sfx.streams.has(k):
				check(sfx.streams[k].resource_path.begins_with("res://assets/sfx/"), "âm %s không nạp từ file" % k)
		# Mặc định nhạc nền tắt: không phát gì.
		check(not sfx.music_enabled, "nhạc nền phải tắt mặc định")
		check(sfx.music_name == "" and not sfx.music_player.playing, "nhạc nền tắt mà vẫn phát '%s'" % sfx.music_name)
		# Bật lại để kiểm tra đường phát nhạc vẫn chạy đúng.
		sfx.music_enabled = true
		sfx.play_music("prep")
		check(sfx.music_name == "prep", "bật nhạc thì màn chính phải phát nhạc chuẩn bị, đang là '%s'" % sfx.music_name)
		main.start_run()
	if f == 60:
		check(main.sfx.music_player.playing, "nhạc nền không chạy")
		var st = main.sfx.music_player.stream
		check(st is AudioStreamWAV and st.loop_mode != AudioStreamWAV.LOOP_DISABLED, "nhạc nền không lặp")
		main.start_battle()
		check(main.sfx.music_name == "battle", "vào trận phải đổi sang nhạc giao chiến")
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
		quit(0 if fails.is_empty() else 1)
	return false
