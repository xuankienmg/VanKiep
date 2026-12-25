extends SceneTree
## Ngũ hành đã bỏ (spec 2026-12-24-bo-ngu-hanh): bảng màu, nhóm yêu, không còn sót chữ / khoá cũ.
## Chạy: godot --headless --path godot -s res://tests/no_el_test.gd

const VK = preload("res://scripts/data.gd")
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_tone()
	test_waves()
	test_leftover()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func test_tone() -> void:
	for s in VK.SECT:
		check(VK.SECT_TONE.has(s) and VK.TONE.has(VK.sect_tone(s)), "Môn %s khai màu" % s)
	for e in VK.ENEMY:
		check(VK.ENEMY_TONE.has(e) and VK.TONE.has(VK.enemy_tone(e)), "Loài %s khai màu" % e)
	for k in VK.TONE:
		check(VK.TONE_FILE.has(k), "Màu %s có hậu tố sheet" % k)


## Khung yêu và dự báo đếm theo loài + pha, nên cặp này không được trùng trong một đợt.
func test_waves() -> void:
	for w in range(1, VK.WAVES.size() + 1):
		var seen := {}
		for g in VK.WAVES[w - 1]:
			check(g[1] is int, "Đợt %d: nhóm %s dạng [loài, số, pha]" % [w, g[0]])
			var key := "%s/%d" % [g[0], VK.group_phase(g)]
			check(not seen.has(key), "Đợt %d không trùng nhóm %s" % [w, key])
			seen[key] = true


func test_leftover() -> void:
	var code := RegEx.create_from_string("VK\\.(ELS|EL_COLOR|KHAC|HANH_ID|mult|el_name|counter_of|wave_els)\\b|\\bline_el\\b|\\.el\\b|\\[?\"el\"")
	for dir in ["res://scripts", "res://scripts/ui", "res://tools", "res://tests"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") and f != "no_el_test.gd":
				var hit := code.search(FileAccess.get_file_as_string(dir + "/" + f))
				check(hit == null, "%s còn %s" % [f, hit.get_string() if hit else ""])
	var words := {"vi": "(?i)ngũ hành|linh căn|tương khắc|khắc hệ|bị khắc|đòn khắc|\\{el\\}", "en": "(?i)five elements|spirit root|\\{el\\}"}
	for lang in words:
		for hit in RegEx.create_from_string(words[lang]).search_all(FileAccess.get_file_as_string("res://locale/%s.po" % lang)):
			check(false, "%s.po còn '%s'" % [lang, hit.get_string()])
