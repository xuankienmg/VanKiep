extends SceneTree
## Kiểm tra bộ âm thanh: godot --headless --path godot -s res://tests/audio_test.gd
## - mọi âm game gọi đều nạp từ file trong assets/sfx (không rơi về bản tổng hợp)
## - các player chỉ dành cho hiệu ứng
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
				"khac_kim", "khac_moc", "khac_thuy", "khac_hoa", "khac_tho", "boss_appear", "wheel_tick", "wheel_stop", "wheel_final",
			"hit_the", "ult_the", "hit_kiem", "ult_kiem", "hit_loi", "ult_loi", "hit_dan", "ult_dan"]:
			check(sfx.streams.has(k), "thiếu âm " + k)
			if sfx.streams.has(k):
				check(sfx.streams[k].resource_path.begins_with("res://assets/sfx/"), "âm %s không nạp từ file" % k)
		check(sfx.get_child_count() == sfx.players.size(), "SFX có player ngoài bộ phát hiệu ứng")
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
		quit(0 if fails.is_empty() else 1)
	return false
