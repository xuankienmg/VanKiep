extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/fx_test.gd
## Mọi đòn đánh có sprite sheet pixelfx đủ 5 màu.

const SkillVfx = preload("res://scripts/skill_vfx.gd")
const YeuFx = preload("res://scripts/yeu_fx.gd")
const Battle = preload("res://scripts/battle.gd")
const View = preload("res://scripts/battle_view.gd")
const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Actives = preload("res://scripts/actives.gd")
const TkScene = preload("res://scripts/tk_scene.gd")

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
	for id in VK.ACTIVES:
		var visual := String(TkScene.VISUAL.get(id, id))
		check(VK.ACTIVES.has(visual) and VK.ACTIVES[visual].kind == VK.ACTIVES[id].kind, "Cảnh đúng cơ chế " + id)
		check(view._tk_skill_of("tk_" + visual.get_slice(".", 1)) == visual, "Ghép sự kiện " + id)
	var box := Vector2(32, 24)
	var label_pos := Vector2(100, 180)
	check(view._place_text(label_pos, box) == label_pos and view._place_text(label_pos, box).y == label_pos.y - box.y, "Số trùng tâm tách hai dòng")
	# chữ nổi: 20 số bật cùng một chỗ không đè nhau; số cũ tắt thì số còn lại đứng yên
	view._text_boxes.clear()
	var nums: Array = range(20).map(func(_i): return {"life": 0.9})
	for n in nums:
		view._place_fx(n, Vector2(450, 220), Vector2(40, 24), 0)
	var clash := 0
	for i in 20:
		for j in i:
			clash += int(view._text_boxes[i].intersects(view._text_boxes[j]))
	check(clash == 0, "20 số cùng chỗ không đè nhau (đè %d)" % clash)
	var kept: Vector2 = nums[1].off
	view._text_boxes.clear()
	view._place_fx(nums[1], Vector2(450, 215), Vector2(40, 24), 0)
	check(nums[1].off == kept, "Số cũ tắt, số còn lại giữ chỗ")
	# yêu bị Sư Tử Hống đẩy: còn trong hàng đợi thì đứng ở chỗ cũ, không hiện chỗ mới
	var pushed := {"is_unit": false, "ord": 7, "pos": 3.4, "prev_pos": 3.0, "row": 1.0, "prev_row": 1.0}
	var roar := {"skill": "the.su_tu_hong", "u": {"is_unit": true, "ord": 1}, "push": {}}
	view.battle = {"units": [], "enemies": [pushed]}
	view._tk_own_push([roar])
	view._tk_q = [roar]
	check(view._tk_place(pushed, Vector2(3.4, 1.0)).is_equal_approx(Vector2(3.0, 1.0)) and pushed.prev_pos == 3.4, "Yêu bị đẩy đứng chỗ cũ tới khi cảnh dựng")
	view._tk_q = []
	view.battle = null
	# số gộp trên boss chốt sau BOSS_NUM_SEC; yêu thường vẫn gộp tiếp
	var sim = Battle.new(Game.new(1))
	for boss in [true, false]:
		var foe := {"is_unit": false, "boss": boss, "pos": 3.0, "row": 1.0, "max_hp": 100.0}
		sim.fx.clear()
		sim.add_num(foe, 10.0, "", Color.WHITE)
		sim.add_num(foe, 10.0, "", Color.WHITE)
		sim.fx[0].age = Battle.BOSS_NUM_SEC
		sim.add_num(foe, 5.0, "", Color.WHITE)
		var got: Array = sim.fx.map(func(x): return x.text)
		check(got == (["20", "5"] if boss else ["25"]), "Gộp số %s: %s" % ["boss" if boss else "yêu thường", got])
	# thường + chí mạng của một mục tiêu gộp làm một; mục tiêu khác thì số riêng; số cũ nhường chỗ số mới
	var foe_a := {"is_unit": false, "boss": false, "ord": 1, "pos": 3.0, "row": 1.0, "max_hp": 100.0}
	var foe_b := {"is_unit": false, "boss": false, "ord": 2, "pos": 3.1, "row": 1.0, "max_hp": 100.0}
	sim.fx.clear()
	sim.add_num(foe_a, 10.0, "", Color.WHITE)
	sim.add_num(foe_a, 30.0, "crit", Color.RED)
	sim.add_num(foe_b, 7.0, "", Color.WHITE)
	check(sim.fx.size() == 2 and sim.fx[0].text == "40" and sim.fx[0].kind == "crit" and sim.fx[1].text == "7", "Mỗi mục tiêu một số, gộp cả chí mạng")
	view._text_boxes.clear()
	view._num_bar = {view._rkey(foe_a): Rect2(400, 200, 50, 4), view._rkey(foe_b): Rect2(415, 216, 50, 4)}
	for x in sim.fx:
		view._place_num(x, Vector2(40, 19), Vector2.ZERO)
	check(not view._text_boxes[0].grow_individual(0, -5, 0, -5).intersects(view._text_boxes[1]), "Hai mục tiêu sát nhau: số không đè nhau")
	check(range(2).all(func(i): return view._text_boxes[i].grow(12).intersects(sim.fx[i].bar)), "Số luôn kề thanh máu của mục tiêu")
	view._num_bar = {view._rkey(foe_a): Rect2(500, 200, 50, 4)}
	view._text_boxes.clear()
	view._place_num(sim.fx[0], Vector2(40, 19), Vector2.ZERO)
	check(view._text_boxes[0].grow(12).intersects(Rect2(500, 200, 50, 4)), "Mục tiêu chạy thì số đi theo")
	sim.fx[0].life = 0.4
	sim.add_num(foe_a, 5.0, "", Color.WHITE)
	check(sim.fx[0].get("old", false) and sim.fx[-1].text == "5", "Số cũ tắt, bật số mới")
	var layer := SkillVfx.new()
	layer.view = view
	for x in [2.0, 2.2, 5.0]:
		var item := {"pos": x, "row": 1.0, "t": 0.0, "hold": 0.0, "until": ""}
		layer.items.append(item)
		layer._stamp(item, {})
	check(layer.items[1].get("opacity", 1.0) < 0.6 and not layer.items[2].has("opacity"), "Chỉ giảm sáng đòn gần nhau")
	layer.free()
	view.free()
	print("== Sprite sheet chiêu boss")
	var s2_kinds: Array = Battle.S2.keys()
	check(s2_kinds.all(func(k): return View.BOSS_FX.has(k)) and View.BOSS_FX.has("huyen_giap"), "Mọi chiêu 2 của boss + Huyền Giáp có mục BOSS_FX")
	check(ResourceLoader.exists(View.HOWL_PATH), "Có ảnh dáng hú Hồ Vương (Cửu Vĩ Hiệu Lệnh)")
	for kind in View.BOSS_FX:
		for tone in VK.TONE:
			var shb: Dictionary = SkillVfx.sheet(kind, tone, "boss")
			check(not shb.is_empty() and int(shb.frames) > 0, "boss_%s_%s có sprite" % [kind, VK.TONE_FILE[tone]])
	check(View.BOSS_FX.values().all(func(x): return x.get("custom", false)), "Chiêu boss vẽ tay theo Yêu Thú v3 (yeu_fx.gd), không phát sheet boss_*")
	check(ResourceLoader.exists(YeuFx.SPIRIT) and ResourceLoader.exists(YeuFx.QI), "Có shader hồn khí / dải khí yêu thú")
	for kind in ["thi_boom", "vu_heal", "huyet_trao", "lang_beam", "vi_phong", "ho_hieu_lenh", "dia_chan", "huyen_giap"]:
		check(not is_nan(YeuFx.u_of({"kind": kind, "life": 0.3, "max": 0.5})), "Kĩ năng yêu %s có nhịp vẽ Yêu Thú v3" % kind)
	check(ResourceLoader.exists(YeuFx.IMPACT), "Có shader vệt trúng đánh thường yêu")
	check(ResourceLoader.exists(YeuFx.CLAW) and ResourceLoader.exists(YeuFx.FAULT), "Có shader vệt móng Huyết Trảo v3 và đất nứt Địa Chấn v3")
	check(ResourceLoader.exists(View.BOSS_SHADER) and ResourceLoader.exists(View.BOSS_SNAP), "Có shader chuyển động boss và 4 tư thế Huyền Quy (Boss-Motion-v2)")
	for kind in ["huyet_trao", "lang_beam", "vi_phong", "ho_hieu_lenh", "dia_chan", "huyen_giap"]:
		check(YeuFx.body_pose(kind, 0.0).size() == 5, "Tư thế boss %s đủ 5 giá trị" % kind)
	for t in VK.ENEMY:
		check(YeuFx.ATK.has(t), "Loài yêu %s có đánh thường Yêu Thú" % t)
	check([YeuFx.ATK.anh_bao, YeuFx.ATK.chu_mau, YeuFx.ATK.u_minh_loc, YeuFx.ATK.nhen_con] == [9, 10, 11, 12], "Bốn loài mới có mã đòn riêng")
	check(YeuFx.ATK_COL.size() == 13 and YeuFx.ATK_W.size() == 13 and YeuFx.SH_KIND.size() == 13, "Bảng màu / khung / shader đủ 13 mã đòn")
	for kd in YeuFx.RANGED:
		check(YeuFx.MUZZLE.has(kd), "Mã %d bắn xa có điểm phát" % kd)
	for kind in ["claw", "enemy_bolt"]:
		check(not is_nan(YeuFx.u_of({"kind": kind, "life": 0.3, "max": 0.5})), "Đánh thường yêu %s có nhịp vẽ" % kind)
	print("== Sprite sheet đòn đánh")
	check(View.ATTACK_FX.size() == 6, "Bảng ATTACK_FX có 6 đòn")
	for kind in View.ATTACK_FX:
		for tone in VK.TONE:
			var sh: Dictionary = SkillVfx.sheet(kind, tone, "atk")
			check(not sh.is_empty() and int(sh.frames) > 0, "atk_%s_%s có sprite" % [kind, VK.TONE_FILE[tone]])
	var worst_atk := 0.0
	for kind in View.ATTACK_FX:
		for tone in VK.TONE:
			var sh: Dictionary = SkillVfx.sheet(kind, tone, "atk")
			if sh.is_empty():
				continue
			var d := float(sh.frames) / (float(sh.fps) * float(sh.speed))
			worst_atk = maxf(worst_atk, d)
	check(worst_atk <= 0.45 + 1e-6, "Đánh thường phát không quá 0,45 s (dài nhất %.2f s)" % worst_atk)
	check(View.ATTACK_FX.claw.flip and not View.ATTACK_FX.kiem.flip, "Chỉ đòn yêu (claw) lật ngang")
	check(not SkillVfx.sheet("sk_crit_hit", "vang").is_empty(), "Sheet bị động skill_* vẫn đọc được")
	print("== Đạn bay (proj_*)")
	var with_proj := ["heal"] # đánh thường 4 môn tự vẽ (chém ngang, Tam-Tu-Thuong), không đạn bay
	for kind in View.ATTACK_FX:
		var has: bool = View.ATTACK_FX[kind].has("proj")
		check(has == (kind in with_proj), "%s %s đạn bay" % [kind, "có" if kind in with_proj else "không có"])
	var names := {}
	for kind in View.ATTACK_FX:
		if View.ATTACK_FX[kind].has("proj"):
			names[String(View.ATTACK_FX[kind].proj)] = true
	check(names.keys() == ["missile"], "Chỉ dùng đạn missile (hồi máu) — đánh thường tự vẽ")
	for proj in names:
		for tone in VK.TONE:
			var sh: Dictionary = SkillVfx.proj_sheet(proj, tone)
			var ok := not sh.is_empty() and int(sh.frames) > 0
			if proj != "missile": # magic-missile là one-shot (tụ → bay → nổ), các đạn khác phải lặp
				ok = ok and bool(sh.loop)
			check(ok, "Đạn %s_%s có sprite%s" % [proj, VK.TONE_FILE[tone], "" if proj == "missile" else " lặp"])
	check(View.ATTACK_FX.dan.get("custom", false) and View.ATTACK_FX.heal.get("hit", true), "Đan: đánh thường tự vẽ (Tam-Tu-Thuong), heal vẫn hiện sprite hồi máu")
	print("== Sprite động idle / walk (assets/anim)")
	for sect in VK.SECT:
		for action in ["step", "attack"]:
			var clip := VK.anim(VK.SECT[sect].sprite, action)
			var count := 36 if action == "step" else 24
			check(clip.get("n") == count and clip.get("fps") == 60.0, "%s đủ khung %s" % [sect, action])
			if not clip.is_empty():
				check(clip.tex.get_width() == clip.w * clip.cols and clip.tex.get_height() == clip.h * count / clip.cols, "%s đúng lưới %s" % [sect, action])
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
	print("== Tuyệt kĩ (tk_*)")
	var tk_kinds := {}
	for id in VK.ACTIVES:
		var g = Game.new(1)
		var u = g.make_unit(VK.ACTIVES[id].sect)
		u.tk = id
		u.pos = 2.0
		u.row = 1.0
		g.units.append(u)
		var b = g.begin_battle()
		b.q.clear()
		for p in [3.0, 3.6, 4.2]:
			var e = b.spawn({"type": "quy", "row": 1.0}, p)
			e.hp = 1e9
			e.max_hp = 1e9
			e.dmg = 0.0
			e.sp = 0.0
		var ev: Array = []
		Actives.cast(b, b.units[0], ev)
		for i in 60:
			b.t = 0.1 * (i + 1)
			Actives.tick(b, ev, 0.1)
		for v in b.vfx:
			if String(v.kind).begins_with("tk_"):
				tk_kinds[v.kind] = true
	# Cảnh shader riêng không có sheet dự phòng.
	check(tk_kinds.has("tk_thu_hong") and TkScene.OWNS.has("tk_thu_hong") and TkScene.OWNS.has("tk_thu_hong_echo"), "Cảnh nhận cả hai đàn linh thú")
	for shader in ["hoa_sen", "linh_lang", "school_strike", "ngu_thu", "khoi_loi"]:
		check(load("res://assets/fx/shader/%s.gdshader" % shader) is Shader, "Nạp shader " + shader)
	for key in ["tk_thu_hong", "tk_linh_khe", "tk_ho_anh", "tk_an_hon", "tk_thien_ti", "tk_lien_no", "tk_co_quan", "tk_khien_hon", "tk_the_menh", "tk_bao_liet", "tk_hop_nhat", "tk_phe_linh"]:
		check(tk_kinds.has(key) and TkScene.OWNS.has(key), "Cảnh shader nhận " + key)
		tk_kinds.erase(key)
	check(tk_kinds.size() == View.ACTIVE_FX.size() and tk_kinds.keys().all(func(k): return View.ACTIVE_FX.has(k)), "Mọi vfx tuyệt kĩ dùng sheet có mục ACTIVE_FX và ngược lại (%s)" % str(tk_kinds.keys()))
	for kind in View.ACTIVE_FX:
		for tone in VK.TONE:
			var sht: Dictionary = SkillVfx.sheet(kind, tone, "tk")
			check(not sht.is_empty() and int(sht.frames) > 0, "%s_%s có sprite" % [kind, VK.TONE_FILE[tone]])
	for kind in View.ACTIVE_LAYERS: # lớp pixelfx chồng (ACTIVE_FX.layers): đủ sheet 5 hành, được tham chiếu
		check(View.ACTIVE_FX.values().any(func(a): return kind in a.get("layers", [])), "Lớp %s được ACTIVE_FX tham chiếu" % kind)
		for tone in VK.TONE:
			var shl: Dictionary = SkillVfx.sheet(kind, tone, "tk")
			check(not shl.is_empty() and int(shl.frames) > 0, "%s_%s có sprite" % [kind, VK.TONE_FILE[tone]])
	print("== Tuyệt kĩ vẽ tay (fx/tk2)")
	for kind in View.TK2:
		var c: Dictionary = View.TK2[kind]
		var nm := String(kind).trim_prefix("tk_")
		check(View.ACTIVE_FX.has(kind), "TK2 %s là một vfx tuyệt kĩ trong ACTIVE_FX" % kind)
		var png := "res://assets/fx/tk2/%s.png" % nm
		var js := "res://assets/fx/tk2/%s.json" % nm
		check(ResourceLoader.exists(png) and FileAccess.file_exists(js), "fx/tk2/%s có png + json" % nm)
		var sh: Dictionary = SkillVfx.tk2_sheet(kind, String(c.get("anchor", "center")))
		check(not sh.is_empty() and int(sh.frames) > 0, "fx/tk2/%s đọc được sheet" % nm)
		if sh.is_empty():
			continue
		var tx: Texture2D = sh.tex
		var full := Rect2(0, 0, tx.get_width(), tx.get_height())
		check(sh.rects.all(func(r): return full.encloses(r) and r.size == Vector2(sh.fw, sh.fh)), "fx/tk2/%s: mọi khung JSON cùng cỡ và nằm trong ảnh %dx%d" % [nm, tx.get_width(), tx.get_height()])
		check(tx.get_image().has_mipmaps(), "fx/tk2/%s: có mipmap (tranh thu nhỏ nhiều trên sân)" % nm)
		for lk in c.get("layers", []):
			check(View.ACTIVE_LAYERS.has(lk), "TK2 %s: lớp %s có trong ACTIVE_LAYERS" % [kind, lk])
		var lp: Array = c.get("loop", [])
		check(lp.is_empty() or (int(lp[0]) >= 0 and int(lp[1]) < int(sh.frames) and int(lp[0]) <= int(lp[1])), "TK2 %s: đoạn lặp trong số khung" % kind)
	check(not View.ATTACK_FX.has("act_the") and not View.ATTACK_FX.has("act_dan"), "Bỏ thần thông cũ act_* khỏi ATTACK_FX")
	print("== Cảnh tuyệt kĩ (tk_scene: tư thế + tranh phụ demo v4)")
	for id in VK.ACTIVES:
		check(TkScene.TIMING.has(id), "%s có nhịp đóng băng (TkScene.TIMING)" % id)
		check(TkScene.POSE.has(id), "%s có tư thế thi triển" % id)
	for id in TkScene.POSE:
		var q: Array = TkScene.POSE[id]
		var pp := TkScene.POSE_DIR % q[0]
		check(ResourceLoader.exists(pp), "characters_pose/%s.png có (%s)" % [q[0], id])
		if ResourceLoader.exists(pp):
			var pt: Texture2D = load(pp)
			check(pt.get_width() == 256 and pt.get_height() == 256, "characters_pose/%s.png là ô 256²" % q[0])
			check(pt.get_image().has_mipmaps(), "characters_pose/%s.png có mipmap" % q[0])
	for nm in TkScene.ARTS:
		var ap := TkScene.ART % nm
		check(ResourceLoader.exists(ap), "fx/tk_art/%s.png có" % nm)
		if ResourceLoader.exists(ap):
			check((load(ap) as Texture2D).get_image().has_mipmaps(), "fx/tk_art/%s.png có mipmap" % nm)
	var src := FileAccess.get_file_as_string("res://scripts/tk_scene.gd")
	for id in VK.ACTIVES:
		check(src.contains("func _s_%s()" % String(id).get_slice(".", 1)), "tk_scene có kịch bản %s" % id)
	print("== Động tác rảnh (cutout_rig acts + idle_acts)")
	for f in DirAccess.get_files_at("res://data/rigs/"):
		if not f.ends_with(".json"):
			continue
		var rj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rigs/" + f))
		var bn: Array = rj.bones.map(func(b): return b.name)
		for act in rj.get("acts", []):
			var tag := "%s/%s" % [f, act.name]
			for key in act["keys"]:
				var parts: PackedStringArray = key.split(".")
				var ks: Array = act["keys"][key]
				var rest: float = float(ks[-1][1])
				if parts[1] == "rot":
					rest = angle_difference(0.0, rest)
				check(bn.has(parts[0]) and parts[1] in ["rot", "x", "y", "sx", "sy"], "%s: %s đúng xương và kênh" % [tag, key])
				check(float(ks[0][1]) == 0.0 and absf(rest) < 0.001 and float(ks[-1][0]) <= float(act.dur), "%s: %s bắt đầu và kết thúc ở tư thế nghỉ" % [tag, key])
			for e in act.get("fx", []):
				check(e.kind in ["glint", "wind", "dust", "spark", "ring", "puff", "glow"] and bn.has(e.bone) and float(e.t) + float(e.dur) <= float(act.dur), "%s: hiệu ứng %s hợp lệ" % [tag, e.kind])
	for sect in ["kiem", "the", "loi", "dan", "thu", "khoi", "tran"]:
		var rig = preload("res://scripts/cutout_rig.gd").for_sprite(VK.SECT[sect].sprite)
		check(rig.d.acts.size() == 2, "%s có 2 động tác rảnh" % sect)
		rig.play_act(0)
		for i in 10:
			rig.update(0.05)
		check(rig.act_i == 0, "%s: đang diễn" % sect)
		rig.stop_act()
		for i in 4:
			rig.update(0.05)
		check(rig.act_i == -1, "%s: bị ngắt thì tắt trong 0,2 giây" % sect)
		rig.play_act(1)
		for i in 60:
			rig.update(0.05)
		check(rig.act_i == -1, "%s: diễn hết thì tự về đứng yên" % sect)
	var acts = preload("res://scripts/idle_acts.gd").new()
	acts.rng.seed = 7
	var act_end := {} # id → giờ diễn xong
	var act_n := {}
	var most := 0
	var act_prev := {}
	var repeat := false
	for i in 6000: # 10 phút, 10 người, mỗi động tác 2 giây
		var now := i * 0.1
		var ready := {}
		for id in 10:
			if float(act_end.get(id, 0.0)) <= now:
				ready[id] = 2
		var go: Array = acts.tick(0.1, ready, 10 - ready.size())
		if not go.is_empty():
			repeat = repeat or act_prev.get(go[0], -1) == go[1]
			act_prev[go[0]] = go[1]
			act_end[go[0]] = now + 2.0
			act_n[go[0]] = int(act_n.get(go[0], 0)) + 1
			most = maxi(most, 11 - ready.size())
	check(most == 2, "Tối đa 2 người diễn cùng lúc (%d)" % most)
	check(act_n.size() == 10 and act_n.values().min() >= 25, "Ai cũng được diễn đều (%s)" % str(act_n.values()))
	check(not repeat, "Không lặp lại động tác vừa diễn")
	check(acts.tick(100.0, {1: 0}, 0).is_empty(), "Môn chưa có động tác thì không diễn")
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
