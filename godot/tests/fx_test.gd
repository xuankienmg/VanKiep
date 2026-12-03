extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/fx_test.gd
## Mọi đòn đánh có sprite sheet pixelfx đủ 5 hành.

const SkillVfx = preload("res://scripts/skill_vfx.gd")
const View = preload("res://scripts/battle_view.gd")
const VK = preload("res://scripts/data.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Sprite sheet đòn đánh")
	check(View.ATTACK_FX.size() == 12, "Bảng ATTACK_FX có 12 đòn")
	for kind in View.ATTACK_FX:
		for el in SkillVfx.EL_KEY:
			var sh: Dictionary = SkillVfx.sheet(kind, el, "atk")
			check(not sh.is_empty() and int(sh.frames) > 0, "atk_%s_%s có sprite" % [kind, SkillVfx.EL_KEY[el]])
	var worst_atk := 0.0
	var worst_act := 0.0
	for kind in View.ATTACK_FX:
		for el in SkillVfx.EL_KEY:
			var sh: Dictionary = SkillVfx.sheet(kind, el, "atk")
			if sh.is_empty():
				continue
			var d := float(sh.frames) / (float(sh.fps) * float(sh.speed))
			if String(kind).begins_with("act_") or kind == "van_kiem" or kind == "thien_loi":
				worst_act = maxf(worst_act, d)
			else:
				worst_atk = maxf(worst_atk, d)
	check(worst_atk <= 0.45 + 1e-6, "Đánh thường phát không quá 0,45 s (dài nhất %.2f s)" % worst_atk)
	check(worst_act <= 1.0 + 1e-6, "Thần thông / Vạn Kiếm / Thiên Lôi phát không quá 1,0 s (dài nhất %.2f s)" % worst_act)
	check(View.ATTACK_FX.claw.flip and not View.ATTACK_FX.kiem.flip, "Chỉ đòn yêu (claw) lật ngang")
	check(not SkillVfx.sheet("sk_crit_hit", "Kim").is_empty(), "Sheet bị động skill_* vẫn đọc được")
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
