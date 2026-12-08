extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/fx_test.gd
## Mọi đòn đánh có sprite sheet pixelfx đủ 5 hành.

const SkillVfx = preload("res://scripts/skill_vfx.gd")
const Battle = preload("res://scripts/battle.gd")
const View = preload("res://scripts/battle_view.gd")
const VK = preload("res://scripts/data.gd")

var fails := 0
## Mặc định chỉ in FAIL + tổng kết (đỡ ồn log); đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	var view := View.new()
	var damage_font: Font = View.DAMAGE_FONT
	check(Array("0123456789.+".split("")).all(func(ch): return damage_font.has_char(ch.unicode_at(0))), "Font sát thương có đủ chữ số, dấu thập phân và dấu +")
	check(view._uses_damage_font("12.6") and view._uses_damage_font("+4") and not view._uses_damage_font("né") and not view._uses_damage_font("+5 máu"),
		"Font sát thương dùng cho số damage và số hồi máu; thông báo chữ dùng font giao diện")
	check(is_equal_approx(view.ex(5.0), view.ux(5.0)), "Yêu và đệ tử cùng vị trí dùng cùng tọa độ ngang")
	check(view.forest_map == "bamboo" and view._forest_background() != null, "Thung lũng trúc là nền mặc định và nạp được")
	for key in ["pine", "maple"]:
		view.forest_map = key
		check(view._forest_background() != null, "Nạp được nền dự phòng " + key)
	check(VK.tex(VK.BG_FOREST_MIST) != null and VK.tex(VK.BG_FOREST_CRANES) != null, "Nạp được ảnh mây và dải khung hạc")
	view.free()
	print("== Sprite sheet chiêu boss")
	var s2_kinds: Array = Battle.S2.keys()
	check(s2_kinds.all(func(k): return View.BOSS_FX.has(k)) and View.BOSS_FX.has("huyen_giap"), "Mọi chiêu 2 của boss + Huyền Giáp có mục BOSS_FX")
	check(ResourceLoader.exists(View.HOWL_PATH), "Có ảnh dáng hú Hồ Vương (Cửu Vĩ Hiệu Lệnh)")
	for kind in View.BOSS_FX:
		for el in SkillVfx.EL_KEY:
			var shb: Dictionary = SkillVfx.sheet(kind, el, "boss")
			check(not shb.is_empty() and int(shb.frames) > 0, "boss_%s_%s có sprite" % [kind, SkillVfx.EL_KEY[el]])
	check(SkillVfx.sheet("huyen_giap", "Thổ", "boss").loop and View.BOSS_FX.huyen_giap.get("hold", false), "Huyền Giáp: sheet lặp, phát suốt thời gian giáp")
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
	print("== Đạn bay (proj_*)")
	var with_proj := ["kiem", "act_kiem", "van_kiem", "dan", "heal", "loi", "act_loi"]
	for kind in View.ATTACK_FX:
		var has: bool = View.ATTACK_FX[kind].has("proj")
		check(has == (kind in with_proj), "%s %s đạn bay" % [kind, "có" if kind in with_proj else "không có"])
	var names := {}
	for kind in View.ATTACK_FX:
		if View.ATTACK_FX[kind].has("proj"):
			names[String(View.ATTACK_FX[kind].proj)] = true
	check(names.keys().size() == 3, "Dùng 3 loại đạn: sword, missile, ball")
	for proj in names:
		for el in SkillVfx.EL_KEY:
			var sh: Dictionary = SkillVfx.proj_sheet(proj, el)
			var ok := not sh.is_empty() and int(sh.frames) > 0
			if proj != "missile": # magic-missile là one-shot (tụ → bay → nổ), các đạn khác phải lặp
				ok = ok and bool(sh.loop)
			check(ok, "Đạn %s_%s có sprite%s" % [proj, SkillVfx.EL_KEY[el], "" if proj == "missile" else " lặp"])
	check(View.ATTACK_FX.dan.get("hit", true) == false and View.ATTACK_FX.heal.get("hit", true), "Đan: nổ có sẵn trong missile, heal vẫn hiện sprite hồi máu")
	print("== Sprite động idle / walk (assets/anim)")
	var kiem: Dictionary = VK.idle_anim(VK.SECT.kiem.sprite)
	check(not kiem.is_empty(), "Kiếm tu có sheet idle")
	check(VK.idle_anim(VK.SECT.kiem.sprite.get_basename() + "_khong_co.png").is_empty(), "Không có sheet thì trả {} (vẽ ảnh tĩnh)")
	for t in VK.ENEMY:
		check(not VK.anim(VK.enemy_tex(t), "walk").is_empty(), "Yêu %s có sheet walk" % t)
	for s in VK.SECT:
		if s != "tap":
			check(not VK.idle_anim(VK.SECT[s].sprite).is_empty(), "Đệ tử %s có sheet idle" % s)
	var dir := DirAccess.open("res://assets/anim")
	for f in (dir.get_files() if dir else PackedStringArray()):
		if not (f.ends_with("_idle.json") or f.ends_with("_walk.json")):
			continue
		var name := f.get_basename()
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/" + f))
		var t: Texture2D = load("res://assets/anim/%s.png" % name) if ResourceLoader.exists("res://assets/anim/%s.png" % name) else null
		var ok: bool = j is Dictionary and t != null and int(j.frames) > 0
		if ok:
			var rows := ceili(float(j.frames) / float(j.cols))
			ok = t.get_width() == int(j.cols * j.w) and t.get_height() == rows * int(j.h) and t.get_width() <= 4096 and t.get_height() <= 4096
		check(ok, "%s: json khớp kích thước sheet, mép ≤ 4096" % name)
		var src := name.trim_suffix("_idle").trim_suffix("_walk") + ".png"
		var chibi := ResourceLoader.exists(VK.A + "characters_chibi/" + src) or ResourceLoader.exists(VK.A + "enemies_chibi/" + src)
		check(chibi, "%s: có sprite chibi tĩnh cùng tên" % name)
	# Sheet khung 160–384px bị thu còn ~60–90px trên sân (lọc LINEAR_WITH_MIPMAPS): thiếu mipmap thì chi tiết lấy mẫu thưa,
	# nhân vật nhún nửa pixel + đổi khung → lấp lánh/nhấp nháy. Ảnh chibi tĩnh vốn có mipmap.
	for f in (dir.get_files() if dir else PackedStringArray()):
		if f.ends_with(".png"):
			var tx: Texture2D = load("res://assets/anim/" + f)
			check(tx != null and tx.get_image().has_mipmaps(), "%s: có mipmap (khỏi nhấp nháy khi thu nhỏ)" % f)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
