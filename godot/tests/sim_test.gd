extends SceneTree

const Relics = preload("res://scripts/relics.gd")
## Chạy: godot --headless --path godot -s res://tests/sim_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
const TreeEffects = preload("res://scripts/tree_effects.gd")
const Passives = preload("res://scripts/passives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const Bot = preload("res://tests/bot.gd")

var fails := 0
## Mặc định chỉ in FAIL + tổng kết (đỡ ồn log); đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Trận chỉ có 1 boss (hàng đợi trống) ở đợt w; đệ tử khởi đầu không đánh và không chết để đo chiêu boss.
func boss_battle(w: int, type: String) -> Array:
	var g = Game.new(70 + w)
	g.wave = w
	g.veins = 99
	var b = g.begin_battle()
	b.q.clear()
	for u in b.units:
		u.dmg = 0.0
		u.hp = 1e9
		u.max_hp = 1e9
	var e = b.spawn({"type": type, "row": 1.0}, 10.0)
	return [b, e]


func count_fx(b, text: String) -> int:
	return b.fx.filter(func(f): return f.text == text).size()


## Bất biến vị trí: không yêu nào giật lùi về phía cổng quá (bước đi + KEEP_GAP_STEP + SEP_STEP) trong một bước.
## Kịch bản lỗi cũ: đội 6 người có Thể tu cận chiến đuổi tới sát mép phải (pos > 10 − gap boss) → keep_gap lật hướng,
## boss bị đẩy xuyên cả hàng đệ tử ra sau lưng (tới 5 ô mỗi bước). Seed 500/504/507 từng tái hiện lỗi ở cả 3 boss.
## Mọi cặp đệ tử cách nhau đủ khoảng (nhân k) theo bề ngang hoặc chiều sâu.
func spaced(g, k := 1.0) -> bool:
	for a in g.units:
		for b in g.units:
			if a.id < b.id and absf(a.pos - b.pos) < Game.GAP_POS * k - 0.01 and absf(a.row - b.row) < Game.GAP_ROW * k - 0.01:
				return false
	return true


func test_enemy_no_jump() -> void:
	print("== Vị trí yêu không nhảy")
	var worst := 0.0
	var worst_txt := ""
	var edge_seen := false
	var sects := ["the", "dan", "kiem", "loi", "the", "the", "dan"]
	var line: float = Battle.ADVANCE_MAX
	Battle.ADVANCE_MAX = 10.0 # tắt vạch tiến quân để dựng lại đúng kịch bản lỗi (đệ tử áp sát mép phải)
	for sd in [0, 4, 7]:
		for w in [10, 20, 23, 30]:
			var g = Game.new(500 + sd)
			g.wave = w
			g.veins = 99
			for i in 6:
				var u = g.make_unit(sects[(i + sd) % sects.size()])
				var sp: Vector2 = g.free_spot()
				u.pos = sp.x
				u.row = sp.y
				g.units.append(u)
			var b = g.begin_battle()
			for u in b.units:
				u.hp = 1e9
				u.max_hp = 1e9
			var last := {}
			for n in 900:
				if b.over != "":
					break
				b.step()
				for u in b.units:
					if u.alive and float(u.pos) > 10.0 - 1.7:
						edge_seen = true
				for e in b.enemies:
					if not e.alive:
						continue
					var k := int(e.ord)
					var air: bool = int(e.leap) == 2 or int(e.leap_n) == b.n - 1 # Ảnh Báo đang bay / vừa đáp ở bước này
					if last.has(k) and not air:
						var over: float = float(last[k]) - float(e.pos) - (float(e.sp) * Battle.DT + Battle.KEEP_GAP_STEP + Battle.SEP_STEP + 0.1)
						if over > worst:
							worst = over
							worst_txt = "seed %d đợt %d t=%.1f %s %.2f → %.2f" % [500 + sd, w, b.t, e.type, last[k], e.pos]
					last[k] = e.pos
	Battle.ADVANCE_MAX = line
	check(edge_seen, "Vị trí yêu: kịch bản có đệ tử áp sát mép phải (điều kiện gây lỗi cũ)")
	check(worst <= 0.0, "Vị trí yêu: không giật lùi quá bước đi + trần đẩy mỗi bước" + ("" if worst_txt == "" else " (" + worst_txt + ")"))


## Đầu trận đệ tử chờ ở vạch Battle.ADVANCE_MAX; chỉ vượt khi yêu bắn xa đã đứng bắn; đứng sâu quá thì lùi về.
func _check_advance() -> void:
	print("== Vạch tiến quân")
	var make := func(wave: int):
		var g = Game.new(7)
		g.wave = wave
		for i in 4:
			var u = g.make_unit(["the", "kiem", "the", "kiem"][i])
			u.pos = 5.0 - i
			u.row = [1.0, 0.4, 1.6, 1.0][i]
			g.units.append(u)
		var b = Battle.new(g)
		for u in b.units:
			u.hp = 1e9
			u.max_hp = 1e9
		return b
	var edge: float = Battle.ADVANCE_MAX + Battle.SEP
	for w in [1, 8, 10, 20, 30]:
		var b = make.call(w)
		var deep := 0.0
		var met := false
		while not met and b.t < 20.0:
			b.step()
			for u in b.units:
				deep = maxf(deep, float(u.pos))
			met = b.enemies.any(func(e): return b.units.any(func(u): return b.dist(e, u) <= float(e.range) + 0.01))
		check(met and deep <= edge, "Đợt %d: tới lúc giáp mặt không ai quá vạch (sâu nhất %.2f)" % [w, deep])
	# yêu bắn xa đứng ngoài tầm cận chiến: vẫn đuổi tới đánh được, xong thì lùi về vạch
	var far = make.call(1)
	far.q = [{"t": 0.0, "type": "chu_mau", "row": 1.0, "i": 0}]
	far.enemies.clear()
	var hp := 0.0
	for i in 300:
		far.step()
		if far.enemies.size() > 0 and hp == 0.0:
			hp = far.enemies[0].hp
	check(hp > 0.0 and far.dmg_by.size() > 0, "Đội cận chiến không kẹt trước yêu bắn xa")
	var back = make.call(1)
	back.q = [{"t": 0.0, "type": "ngoc_quy", "row": 1.0, "i": 0}]
	back.units[0].pos = 8.0
	back.units[0].row = 0.0
	back.units[0].range = 0.1
	for i in 6:
		back.step()
	check(back.units[0].pos < 8.0, "Đứng sâu quá vạch, yêu còn xa thì lùi về")


## Dọn sạch sân thì bầy kế ra sớm (Battle.RUSH_GAP), giữ thứ tự và khoảng cách; còn yêu sống thì đúng lịch cũ.
func _check_rush() -> void:
	print("== Dọn nhanh, yêu sau ra sớm")
	var make := func(wave: int):
		var g = Game.new(7)
		g.wave = wave
		return Battle.new(g)
	var kill := func(b):
		for e in b.enemies:
			e.hp = 0.0
			e.alive = false
	var b = make.call(8)
	b.step()
	var plan: Array = b.q.map(func(s): return float(s.t))
	b._rush_queue()
	check(b.q.map(func(s): return float(s.t)) == plan, "Còn yêu trên sân: lịch ra không đổi")
	kill.call(b)
	b.t = 0.1
	b._rush_queue()
	var moved: Array = b.q.map(func(s): return float(s.t))
	check(is_equal_approx(moved[0], 0.1 + Battle.RUSH_GAP), "Sân sạch: bầy kế ra sau RUSH_GAP giây")
	check(range(plan.size()).all(func(i): return is_equal_approx(plan[i] - moved[i], plan[0] - moved[0])), "Cả hàng đợi dời đều")
	b.t = 0.2
	b._rush_queue()
	check(is_equal_approx(float(b.q[0].t), moved[0]), "Đang chờ bầy kế: không dời thêm")
	var bb = make.call(10)
	bb.step()
	kill.call(bb)
	bb.q = bb.q.filter(func(s): return VK.is_boss(s.type))
	bb.q[0].t = 9.0
	bb._rush_queue()
	check(is_equal_approx(float(bb.q[0].t), bb.t + Battle.RUSH_BOSS), "Boss ra sớm vẫn chừa RUSH_BOSS giây báo trước")
	var gap: float = Battle.RUSH_GAP
	Battle.RUSH_GAP = -1.0
	var off = make.call(8)
	off.step()
	kill.call(off)
	plan = off.q.map(func(s): return float(s.t))
	off._rush_queue()
	check(off.q.map(func(s): return float(s.t)) == plan, "RUSH_GAP < 0: tắt")
	Battle.RUSH_GAP = gap


## Thứ tự ra yêu theo vai trò (VK.enemy_role + Battle.ROLE_DELAY): tường khiên mở màn, yêu nhanh / boss ập vào sau,
## Hắc Nha tới sau cùng, Yêu Vu đứng hàng giữa sau tường; mọi loài có vai trò.
func test_spawn_roles() -> void:
	print("== Thứ tự ra yêu theo vai trò")
	var miss := []
	for t in VK.ENEMY:
		if not VK.ENEMY_ROLE.has(t) or not Battle.ROLE_DELAY.has(VK.enemy_role(t)):
			miss.append(t)
	check(miss.is_empty(), "Mọi loài yêu có vai trò và nhịp ra" + ("" if miss.is_empty() else " (thiếu: %s)" % [miss]))
	var first := func(b, type: String) -> float:
		var best := INF
		for s in b.q:
			if s.type == type:
				best = minf(best, float(s.t))
		return best
	# đợt 8: Phong hồ 5 + Thạch quy 2 (pha 0), Hắc Nha (pha 1)
	var g8 = Game.new(8)
	g8.wave = 8
	var b8 = g8.begin_battle()
	check(first.call(b8, "quy") == 0.0, "Đợt 8: Thạch quy (khiên) mở màn ở giây 0")
	check(is_equal_approx(first.call(b8, "ho"), Battle.ROLE_DELAY.nhanh - Battle.ROLE_DELAY.khien), "Đợt 8: Phong hồ (nhanh) ập vào sau tường khiên")
	check(first.call(b8, "nha") > first.call(b8, "ho"), "Đợt 8: Hắc Nha tới sau yêu nhanh")
	# đợt 19: Thạch quy + Yêu Vu (pha 0): Yêu Vu ra sau tường, đứng hàng giữa
	var g19 = Game.new(19)
	g19.wave = 19
	var b19 = g19.begin_battle()
	check(first.call(b19, "vu") > first.call(b19, "quy"), "Đợt 19: Yêu Vu ra sau Thạch quy")
	check(b19.q.filter(func(s): return s.type == "vu").all(func(s): return s.row == 1.0), "Yêu Vu đứng hàng giữa")
	# đợt 10: boss ra cùng nhịp yêu nhanh, đứng hàng giữa, sau nhóm chủ lực mở màn
	var g10 = Game.new(10)
	g10.wave = 10
	var b10 = g10.begin_battle()
	check(first.call(b10, "lang") == 0.0 and first.call(b10, "lang_vuong") > 0.0, "Đợt 10: Yêu lang mở màn, Lang Vương ập vào sau")
	check(b10.q.filter(func(s): return s.type == "lang_vuong").all(func(s): return s.row == 1.0), "Boss đứng hàng giữa")
	# pha chỉ có yêu nhanh: vẫn ra ngay giây 0 (dời theo vai trò sớm nhất có mặt)
	var g1 = Game.new(4)
	g1.wave = 4 # pha 1 chỉ có Phong hồ
	var b4 = g1.begin_battle()
	var lang_end := 0.0
	for s in b4.q:
		if s.type == "lang":
			lang_end = maxf(lang_end, float(s.t))
	check(is_equal_approx(first.call(b4, "ho"), lang_end + Battle.PHASE_GAP), "Pha chỉ có yêu nhanh: ra ngay khi tới pha (không chờ thêm)")


func test_30_dot_boss() -> void:
	print("== 30 đợt và boss")
	check(Game.WAVE_COUNT == 30 and VK.WAVES.size() == Game.WAVE_COUNT, "Một ván 30 đợt")
	var boss_at := {}
	for w in range(1, VK.WAVES.size() + 1):
		for grp in VK.WAVES[w - 1]:
			if VK.is_boss(grp[0]):
				boss_at[w] = grp[0]
	check(boss_at == {10: "lang_vuong", 20: "ho_vuong", 30: "huyen_quy"}, "Boss đúng ở đợt 10/20/30, không đợt nào khác: %s" % str(boss_at))
	check(not VK.ENEMY.has("boss") and not VK.ENEMY.has("clone"), "Bỏ Huyết Ảnh Ma Quân và phân thân")
	var skills := {"lang_vuong": ["huyet_trao", "beam"], "ho_vuong": ["vi_phong", "summon_fox"], "huyen_quy": ["dia_chan", "shell"]}
	var sk_ok := true
	for id in skills:
		sk_ok = sk_ok and VK.ENEMY.has(id) and VK.ENEMY[id].get("boss", false) and VK.ENEMY[id].get("s2", "") == skills[id][0] and VK.ENEMY[id].get("skill", "") == skills[id][1] and Battle.S2.has(skills[id][0])
	check(sk_ok, "Ba boss có cờ boss, chiêu 2 (hồi chiêu) và chiêu 3 (≤ 50% máu)")
	check(VK.boss_waves() == [10, 20, 30], "boss_waves() = [10, 20, 30]")
	var cpw: float = VK.COUNT_PER_WAVE
	VK.COUNT_PER_WAVE = 0.12
	check(VK.group_count(["lang", 3], 1) == 3 and VK.group_count(["lang", 3], 11) == 7 and VK.group_count(["lang_vuong", 1], 10) == 1, "Số yêu tăng theo đợt (COUNT_PER_WAVE), boss vẫn 1")
	VK.COUNT_PER_WAVE = cpw
	check(VK.enemy_tex("lang") == VK.ENEMY.lang.tex, "Yêu thường dùng sprite của mình")
	for species in VK.ENEMY:
		if not VK.is_boss(species):
			for boss_id in VK.ENEMY:
				if VK.is_boss(boss_id):
					check(VK.enemy_tex(species).get_file() != VK.enemy_tex(boss_id).get_file(), "%s không dùng hình boss %s" % [species, boss_id])
	for species in ["bang_lang", "hoa_ho", "ngoc_quy", "tu_lang", "kim_ho"]:
		var model := VK.enemy_tex(species)
		check(model.get_file() == species + ".png", "%s dùng mẫu riêng" % species)
		for action in ["idle", VK.ENEMY[species].gait, "bite", "scratch"]:
			check(not VK.anim(model, action).is_empty(), "%s có hoạt ảnh %s" % [species, action])
	for species in ["lang","ho","quy","thi","nha","vu","lang_vuong","ho_vuong","huyen_quy"]:
		var actions := ["move", "strike"]
		if not VK.is_boss(species) and VK.ENEMY[species].get("ai", "") == "":
			actions.append("scratch")
		for action in actions:
			var clip := VK.anim(VK.enemy_tex(species), action)
			check(int(clip.get("n", 0)) >= 24 and float(clip.get("fps", 0)) >= 42, "%s đủ khung %s" % [species, action])
			if VK.is_boss(species):
				check(clip.get("cols") == 5 and clip.get("n") == 25, "%s lưới shader %s" % [species, action])
	for species in ["anh_bao", "chu_mau", "u_minh_loc"]: # nhen_con chưa có ảnh riêng: mượn Chu Mẫu qua "alt"
		var acts := ["idle", "walk", "strike"]
		if species == "anh_bao":
			acts.append("scratch")
		for action in acts:
			check(not VK.anim(VK.enemy_tex(species), action).is_empty(), "%s có hoạt ảnh %s" % [species, action])
	check(VK.tex(VK.enemy_tex("lang_vuong")) != null and VK.tex(VK.enemy_tex("huyen_quy")) != null, "Boss luôn có sprite (thiếu thì dùng sprite cùng loài)")

	# tăng sức theo đợt
	check(VK.wave_scale(1) == Vector2(1, 1), "wave_scale(1) = (1, 1)")
	var inc_ok := true
	for w in range(2, 31):
		inc_ok = inc_ok and VK.wave_scale(w).x > VK.wave_scale(w - 1).x and VK.wave_scale(w).y > VK.wave_scale(w - 1).y
	check(inc_ok, "wave_scale tăng ngặt theo đợt")
	var ga = Game.new(60)
	ga.wave = 1
	var ea = ga.begin_battle().spawn({"type": "lang"}, 10.0)
	var gb = Game.new(60)
	gb.wave = 20
	var eb = gb.begin_battle().spawn({"type": "lang"}, 10.0)
	check(eb.max_hp > ea.max_hp and eb.dmg > ea.dmg, "Yêu lang đợt 20 máu & công lớn hơn đợt 1")
	check(is_equal_approx(eb.max_hp, ea.max_hp * VK.wave_scale(20).x), "Máu yêu nhân wave_scale")

	# Chiêu 2 của cả ba boss: lần đầu sau S2_FIRST, hồi cd, mạnh = mult × đánh thường, trúng đúng vùng
	for spec in [["lang_vuong", 10], ["ho_vuong", 20], ["huyen_quy", 30]]:
		var r2: Array = boss_battle(spec[1], spec[0])
		var b2 = r2[0]
		var e2 = r2[1]
		var s2: Dictionary = Battle.S2[e2.s2]
		var nm: String = "%s — %s" % [e2.name, e2.s2]
		while b2.units.size() < 3:
			var cp2: Dictionary = b2.units[0].duplicate()
			cp2.ord = 2000 + b2.units.size()
			b2.units.append(cp2)
		var tu: Array = b2.units.slice(0, 3)
		for k in b2.units.size():
			b2.units[k].alive = k < 3
		var x0 := 3.0
		var lay2 := [x0, x0 - 0.5, x0 - 3.0] # mục tiêu, người sát cạnh (trúng), người ở xa (không trúng)
		var s2_t: Array = []
		var s2_loss: Array = []
		var n_loss: Array = []
		for i in 160:
			e2.hp = e2.max_hp # trên 50% máu: không dùng chiêu 3
			for k in 3:
				tu[k].pos = lay2[k]
				tu[k].row = 1.0
				tu[k].hp = 1e9
				tu[k].max_hp = 1e9
				tu[k].shield = 0.0
				tu[k].inv_t = 0.0
			var nf: int = b2.vfx.filter(func(x): return x.kind == e2.s2).size() # đòn ra = có vfx chiêu (sau tụ lực nếu có)
			var t_s: float = b2.t
			b2.step()
			var loss: Array = tu.map(func(x): return 1e9 - x.hp)
			if b2.vfx.filter(func(x): return x.kind == e2.s2).size() > nf:
				s2_t.append(t_s)
				s2_loss.append(loss)
			elif loss[0] > 0.0:
				n_loss.append(loss[0])
		check(s2_t.size() >= 2 and s2_t[0] >= Battle.S2_FIRST - 0.05, "%s: lần đầu sau %.0f s (%s)" % [nm, Battle.S2_FIRST, str(s2_t)])
		var gap_ok2: bool = s2_t.size() >= 2
		for k in range(1, s2_t.size()):
			var dt2: float = s2_t[k] - s2_t[k - 1]
			gap_ok2 = gap_ok2 and dt2 >= float(s2.cd) - 0.05 and dt2 <= float(s2.cd) + 1.0 / e2.aspd + 0.15
		check(gap_ok2, "%s: hồi %.0f s giữa hai lần (%s)" % [nm, s2.cd, str(s2_t)])
		check(not s2_loss.is_empty() and not n_loss.is_empty() and absf(s2_loss[0][0] / n_loss[0] - float(s2.mult)) < 0.01, "%s: sát thương = %.0f%% đánh thường" % [nm, float(s2.mult) * 100.0])
		if s2.area == "front":
			check(not s2_loss.is_empty() and s2_loss[-1][1] > 0.0 and s2_loss[-1][2] > 0.0, "%s: trúng mọi đệ tử phía trước, kể cả người ở xa (tầm %.1f)" % [nm, s2.r])
		else:
			check(not s2_loss.is_empty() and s2_loss[-1][1] > 0.0 and is_equal_approx(s2_loss[-1][2], 0.0), "%s: khi đã áp sát, trúng cả người đứng sát, không trúng người ở xa" % nm)

	# Huyền Quy — Địa Chấn: tụ lực (đứng yên) rồi mới ra đòn; không trúng người sau lưng boss
	var rq: Array = boss_battle(30, "huyen_quy")
	var bq = rq[0]
	var eq = rq[1]
	while bq.units.size() < 2:
		var cpq: Dictionary = bq.units[0].duplicate()
		cpq.ord = 3000 + bq.units.size()
		bq.units.append(cpq)
	for k in bq.units.size():
		bq.units[k].alive = k < 2
	eq.pos = 6.4
	var layq := [4.5, 9.8] # phía trước (gần, là mục tiêu) và sau lưng boss
	var t_w := -1.0
	var pos_w := 0.0
	var t_fire := -1.0
	var lossq: Array = []
	for i in 120:
		eq.hp = eq.max_hp
		for k in 2:
			bq.units[k].pos = layq[k]
			bq.units[k].row = 1.0
			bq.units[k].hp = 1e9
			bq.units[k].max_hp = 1e9
			bq.units[k].shield = 0.0
			bq.units[k].inv_t = 0.0
		var nv: int = bq.vfx.filter(func(x): return x.kind == "dia_chan").size()
		var t_s: float = bq.n / 10.0
		bq.step()
		if t_w < 0.0 and float(eq.s2_c) > 0.0:
			t_w = t_s
			pos_w = eq.pos
		if t_w >= 0.0 and t_fire < 0.0 and float(eq.s2_c) > 0.0 and not is_equal_approx(eq.pos, pos_w):
			pos_w = -99.0 # boss bị xê dịch khi đang tụ lực
		if bq.vfx.filter(func(x): return x.kind == "dia_chan").size() > nv:
			t_fire = t_s
			lossq = bq.units.slice(0, 2).map(func(x): return 1e9 - x.hp)
			break
	var wq: float = float(Battle.S2.dia_chan.windup)
	check(t_w >= 0.0 and absf(t_fire - t_w - wq) < 0.05, "Địa Chấn: tụ lực %.1f s rồi mới ra đòn (bắt đầu %.1f, ra %.1f)" % [wq, t_w, t_fire])
	check(pos_w > -99.0, "Địa Chấn: boss đứng yên khi tụ lực")
	check(lossq.size() == 2 and lossq[0] > 0.0 and is_equal_approx(lossq[1], 0.0), "Địa Chấn: trúng người phía trước, không trúng người sau lưng boss")

	# Lang Vương — Huyết Lang Quang (chùm sáng AOE)
	var r: Array = boss_battle(10, "lang_vuong")
	var b = r[0]
	var e = r[1]
	check(e.beam and not b.beam_busy(e), "Lang Vương có Huyết Lang Quang, lúc ra chưa tụ khí")
	for i in 80:
		e.hp = e.max_hp * 0.6
		b.step()
	check(count_fx(b, "Huyết Lang Quang!") == 0 and not b.beam_busy(e), "Huyết Lang Quang: trên 50% máu không dùng")
	e.hp = e.max_hp * 0.5
	b.step()
	var t_first: float = b.t
	check(e.beam_c > 0.0 and count_fx(b, "Huyết Lang Quang!") == 1, "Huyết Lang Quang: còn ≤ 50% máu → tụ khí ngay")
	# xếp đội: 1 người cùng làn, 1 người lệch 0,85 phía trước (trúng), 1 người lệch 1,0 (trượt), 1 người sau lưng boss (trượt)
	while b.units.size() < 4: # đội khởi đầu ít người: nhân bản đệ tử đầu
		var cp: Dictionary = b.units[0].duplicate()
		cp.ord = 1000 + b.units.size()
		b.units.append(cp)
	var bu: Array = b.units.slice(0, 4)
	check(bu.size() == 4, "Đủ 4 đệ tử để thử chùm sáng")
	if bu.size() == 4:
		e.pos = 6.0 # giữa sân: đủ chỗ đặt người phía sau boss ngoài vùng giữ khoảng
		var lay := [[e.pos - 2.0, e.row], [e.pos - 4.0, e.row + 0.85], [e.pos - 2.5, e.row + 1.0 if e.row < 1.0 else e.row - 1.0], [e.pos + 2.0, e.row]] # ngoài vùng giữ khoảng (gap) của boss
		for k in b.units.size():
			b.units[k].alive = k < 4
		for k in 4:
			bu[k].pos = clampf(lay[k][0], 0.0, 10.0)
			bu[k].row = clampf(lay[k][1], 0.0, 2.0)
			bu[k].hp = 1000.0
			bu[k].max_hp = 1e9
			bu[k].inv_t = 0.0
			bu[k].shield = 0.0 # khiên đầu trận tính theo máu tối đa giả 1e9
		var pos0: float = e.pos
		# ghim vị trí mỗi bước (đệ tử vẫn chạy) để đo đúng làn; boss phải đứng yên khi tụ khí
		var guard := 0
		while e.beam_c > 0.0 and guard < 30:
			for k in 4:
				bu[k].pos = clampf(lay[k][0], 0.0, 10.0)
				bu[k].row = clampf(lay[k][1], 0.0, 2.0)
				bu[k].hp = 1000.0
			b.step()
			guard += 1
		check(is_equal_approx(e.pos, pos0) and e.beam_hold > 0.0, "Huyết Lang Quang: boss đứng yên khi tụ khí, phun sau %.1f s" % Battle.BEAM_CHARGE)
		var hp_after: Array = bu.map(func(x): return x.hp)
		check(hp_after[0] < 1000.0 and hp_after[1] < 1000.0, "Huyết Lang Quang: trúng mọi đệ tử phía trước lệch làn ≤ 0,9 (AOE)")
		check(is_equal_approx(hp_after[2], 1000.0) and is_equal_approx(hp_after[3], 1000.0), "Huyết Lang Quang: không trúng người lệch làn hay sau lưng boss")
		check(b.vfx.any(func(v): return v.kind == "lang_beam"), "Huyết Lang Quang: phát vfx chùm sáng")
		# lần sau: đúng BEAM_EVERY giây sau lần trước (tính từ lúc bắt đầu tụ khí)
		while b.n < 400 and e.beam_c <= 0.0:
			b.step()
		check(e.beam_c > 0.0 and absf(b.t - t_first - Battle.BEAM_EVERY) < 0.15, "Huyết Lang Quang: lần sau cách %.0f s (%.1f s)" % [Battle.BEAM_EVERY, b.t - t_first])

	# Yêu giữ khoảng với đệ tử (không đứng chồng che hình), vẫn đánh được; đệ tử vẫn với tới boss to
	var gg = Game.new(91)
	gg.wave = 3
	gg.units[0].skills = {} # không bị động hồi máu / khiên: chỉ đo yêu có với tới không
	var bb = gg.begin_battle()
	bb.q.clear()
	var u0 = bb.units[0]
	for x in bb.units:
		x.dmg = 0.0
		x.hp = 1e9
		x.max_hp = 1e9
		x.shield = 0.0
	var ws: Array = []
	for k in 6:
		ws.append(bb.spawn({"type": "lang", "row": float(k % 3)}, minf(10.0, float(u0.pos) + 2.0 + 0.3 * k)))
	var gap_ok := true
	for i in 80:
		bb.step()
		for x in ws:
			for uu in bb.units:
				if uu.alive and Vector2(x.pos - uu.pos, (x.row - uu.row) * Battle.GAP_DEPTH_K).length() < Battle.eff_gap(x) - 0.01:
					gap_ok = false
	check(gap_ok, "Yêu không đứng chồng lên đệ tử (giữ khoảng %.2f theo màn)" % Battle.UNIT_GAP)
	check(u0.hp < 1e9, "Yêu giữ khoảng vẫn với tới và đánh được đệ tử")
	r = boss_battle(10, "lang_vuong")
	b = r[0]
	e = r[1]
	b.units[0].dmg = 5.0
	var hp_b: float = e.hp
	for i in 120:
		b.step()
	check(e.hp < hp_b, "Đệ tử vẫn đánh tới boss to (tính tới mép thân)")
	var bu0 = b.units[0]
	check(Vector2(e.pos - bu0.pos, (e.row - bu0.row) * Battle.GAP_DEPTH_K).length() >= Battle.eff_gap(e) - 0.01, "Boss không đứng đè lên đệ tử (giữ %.2f)" % Battle.eff_gap(e))

	# Hồ Vương — triệu Phong hồ
	r = boss_battle(20, "ho_vuong")
	b = r[0]
	e = r[1]
	var times: Array = []
	var last := 0
	var new_rows: Array = []
	var new_pos: Array = []
	for i in 50:
		b.step()
	check(b.enemies.filter(func(x): return x.type == "ho").is_empty(), "Hồ Vương: trên 50% máu không triệu hồ")
	e.hp = e.max_hp * 0.5
	var t_low: float = b.t
	while b.n < 50 + 170 and b.over == "":
		var t0: float = b.n / 10.0
		b.step()
		var foxes: Array = b.enemies.filter(func(x): return x.type == "ho")
		if foxes.size() != last:
			times.append([t0, foxes.size() - last])
			for x in foxes.slice(last):
				new_rows.append(x.row)
				new_pos.append(x.pos)
			last = foxes.size()
	check(times.size() == 3 and times.all(func(x): return x[1] == 9), "Hồ Vương: mỗi lần triệu đúng 9 hồ con: %s" % str(times))
	var tw: float = t_low + Battle.HOWL_WINDUP # hú xong hồ con mới ra
	check(times.size() == 3 and is_equal_approx(times[0][0], tw) and is_equal_approx(times[1][0], tw + Battle.SUMMON_EVERY) and is_equal_approx(times[2][0], tw + 2.0 * Battle.SUMMON_EVERY), "Cửu Vĩ Hiệu Lệnh: ≤ 50%% máu hú ngay, %.1f s sau hồ con ra, rồi mỗi %.0f s: %s" % [Battle.HOWL_WINDUP, Battle.SUMMON_EVERY, str(times)])
	check(new_pos.size() == 27 and new_pos.all(func(x): return is_equal_approx(x, Battle.SUMMON_POS)), "Cửu Vĩ Hiệu Lệnh: hồ con lao vào từ cuối sân (vị trí %.0f)" % Battle.SUMMON_POS)
	var foxes2: Array = b.enemies.filter(func(x): return x.type == "ho")
	check([0.0, 1.0, 2.0].all(func(row): return new_rows.count(row) == 9), "Hồ con chia đều ba hàng")
	var normal: Vector2 = Battle.enemy_stats("ho", b.g.wave, b.g.surge)
	var sm: float = Battle.SUMMON_MULT
	check(foxes2.all(func(x): return is_equal_approx(x.max_hp, normal.x * sm) and is_equal_approx(x.dmg, normal.y * sm) and is_equal_approx(x.sp, VK.ENEMY.ho.sp * sm) and is_equal_approx(x.aspd, VK.ENEMY.ho.aspd * sm) and is_equal_approx(x.range, VK.ENEMY.ho.range * sm)), "Hồ con có SUMMON_MULT (×%.2f) chỉ số Phong Hồ cùng đợt" % sm)
	var alive_fox: int = foxes2.filter(func(x): return x.alive).size()
	b._lose()
	check(b.veins_lost == VK.BOSS_LOSS + alive_fox, "Thua trận: boss 5 máu, mỗi hồ được triệu còn sống 1 máu")

	# Huyền Quy — Huyền Giáp
	r = boss_battle(30, "huyen_quy")
	b = r[0]
	e = r[1]
	var src = b.units[0]
	var full_d: float = 10.0
	e.hp = e.max_hp * 0.8
	var h0: float = e.hp
	b.hit(src, e, 10.0)
	check(is_equal_approx(h0 - e.hp, full_d), "Huyền Quy: trên 50% máu nhận đủ sát thương")
	e.hp = e.max_hp * 0.5
	b.step()
	check(count_fx(b, "Huyền Giáp!") == 1, "Huyền Quy: ≤ 50% máu → Huyền Giáp")
	h0 = e.hp
	b.hit(src, e, 10.0)
	check(is_equal_approx(h0 - e.hp, full_d * 0.4), "Huyền Giáp: giảm 60% sát thương nhận")
	for i in 35:
		b.step()
	h0 = e.hp
	b.hit(src, e, 10.0)
	check(is_equal_approx(h0 - e.hp, full_d * 0.4), "Huyền Giáp: vẫn còn ở giây 3,5")
	for i in 10:
		b.step()
	h0 = e.hp
	b.hit(src, e, 10.0)
	check(is_equal_approx(h0 - e.hp, full_d), "Huyền Giáp: hết sau 4 s")
	# lần đầu khoác ở bước t = 0 → lần sau đúng t = SHELL_EVERY (giáp lần đầu đã hết từ giây 4)
	var t_again := -1.0
	while b.n < 300:
		e.hp = e.max_hp * 0.2
		var sh_before: float = e.shell_t
		var t_step: float = b.n / 10.0
		b.step()
		if sh_before <= 0.0 and e.shell_t > 0.0:
			t_again = t_step
			break
	check(absf(t_again - Battle.SHELL_EVERY) < 0.05, "Huyền Giáp: còn ≤ 50%% máu thì dùng lại sau hồi %.0f s (lần 2 ở %.1f s)" % [Battle.SHELL_EVERY, t_again])

	# luật ván 30 đợt
	var gf = Game.new(61)
	gf.wave = 29
	gf.finish_wave("win")
	check(gf.phase == "prep" and gf.wave == 30, "Thắng đợt 29 → sang đợt 30")
	gf.finish_wave("win")
	check(gf.phase == "end" and gf.result == "win", "Thắng đợt 30 → thắng ván")
	var gl10 = Game.new(62)
	gl10.wave = 10
	gl10.veins = 4
	gl10.finish_wave("lose")
	check(gl10.phase == "prep" and gl10.wave == 10, "Thua đợt 10 còn máu → đánh lại đợt 10")
	check(gl10.stats.bosses.is_empty(), "Thua đợt boss: không tính đã hạ boss")

	# Đạo Vận
	var gdv = Game.new(63)
	gdv.veins = 99
	gdv.wave = 10
	gdv.finish_wave("win")
	gdv.wave = 20
	gdv.finish_wave("lose")
	gdv.wave = 30
	gdv.finish_wave("win")
	check(gdv.stats.bosses == [10, 30], "Ghi lại các boss đã hạ")
	check(gdv.dao_van_earned == 10 + 2 * 2 + 4, "Đạo Vận thắng: 30/3 + 2 boss × 2 + 4 = 18 (được %d)" % gdv.dao_van_earned)
	check(gdv.dao_van_breakdown.any(func(x): return x[0] == "Vượt 30 đợt" and x[1] == 10), "Dòng Đạo Vận 'Vượt 30 đợt' = 10")
	var gdl = Game.new(64)
	gdl.veins = 99
	gdl.wave = 10
	gdl.finish_wave("win")
	gdl.wave = 14
	gdl.veins = 0
	gdl.finish_wave("lose")
	check(gdl.result == "lose" and gdl.dao_van_earned == 13 / 3 + 2, "Đạo Vận thua đợt 14: 13/3 + 1 boss × 2 = 6 (được %d)" % gdl.dao_van_earned)


func test_relics() -> void:
	for tier in 5:
		check(Relics.ids_of_tier(tier).size() == [10, 9, 7, 4, 2][tier], "Số cổ vật phẩm %d" % tier)
	check(Relics.pairs().size() == 12, "Đủ 12 cặp")
	for p in Relics.pairs().values():
		var r = Relics.new()
		r.add(p.b)
		check(r.active_pairs().is_empty() and r.matches_owned(p.a), "Thiếu một món " + p.id)
		check(r.add(p.a) == [p.id] and r.add(p.a).is_empty(), "Cộng hưởng một lần " + p.id)
	var g = Game.new(718)
	var r = g.shop.relics
	r.add("ban_co_phu")
	r.add("huyen_thiet_lenh")
	r.add("thanh_moc_tam")
	r.add("tu_linh_tran")
	check(r.eff("atk_pct") == 15.0 and r.eff("wave_reward_add") == 3 and r.eff("relic_amp_pct") == 25, "Bàn Cổ Phủ chỉ nhân % của món khác")
	r.add("tu_bao_bon")
	g.stones = 150
	check(g.interest_gain() == 8, "Tụ Bảo Bồn + Tài Nguyên Quảng Tiến")
	g.mods.interest = {"per": 10, "max": 2}
	g.stones = 40
	check(g.interest_gain() == 4, "Lãi lấy mốc thấp hơn")
	var cap0: int = g.unit_cap()
	r.add("chieu_hien_lenh")
	check(g.unit_cap() == cap0 + 1, "Chiêu Hiền Lệnh")
	var rolls: int = g.reroll_max()
	r.add("bat_quai_la_ban")
	r.add("co_quan_phu")
	check(g.reroll_max() == rolls + 1, "Thiên Cơ")
	r.add("ngoc_tinh_binh")
	r.add("dan_huong_phu")
	g.shop.bag.append({"id": "cuong_bao_dan"})
	check(g.shop.use_pill(g, 0) and g.shop.active[0].left == 2 and is_equal_approx(g.shop.eff("atk_pct"), 48.0), "Đan Đạo: +10% hiệu lực và thêm một trận")
	g = Game.new(719)
	r = g.shop.relics
	var u = g.recruit("kiem", 1)
	var hp: float = g.u_max_hp(u)
	var atk: float = g.u_dmg(u)
	r.add("thai_cuc_do")
	for s in ["the", "loi", "loi"]:
		g.recruit(s)
	check(g.u_max_hp(u) == hp and g.u_dmg(u) == atk, "Thái Cực Đồ: 4 người nhưng mới 3 môn thì chưa có tác dụng")
	g.recruit("dan")
	check(is_equal_approx(g.u_max_hp(u), hp * 1.15) and is_equal_approx(g.u_dmg(u), atk * 1.15), "Thái Cực Đồ: đủ 4 môn tăng 15% công và máu")
	g = Game.new(720)
	r = g.shop.relics
	u = g.recruit("kiem")
	u.realm = 2
	atk = g.u_dmg(u)
	hp = g.u_max_hp(u)
	r.add("ket_dan_bao_luc")
	check(is_equal_approx(g.u_dmg(u), atk * 1.12) and is_equal_approx(g.u_max_hp(u), hp * 1.12), "Kết Đan Bảo Lục")
	r.add("kim_dan_lo")
	var v = g.recruit("loi")
	r.add("van_ly_phu_do")
	var w = g.recruit("the")
	check(w.pts == 2 and g.recruit("thu", Game.TRUC_CO_PTS).pts == Game.TRUC_CO_PTS, "Sơn Hà Đồ không vượt Viên Mãn")
	g.finish_wave("win")
	check(u.pts == 2 and v.pts == 2 and w.pts == 2, "Đan Thành chọn hai người thấp nhất")
	var sh = Game.new(100).shop
	var state: int = sh.rng.state
	sh.wave = 21
	for i in 40:
		sh.roll_relic_offer(3)
		check(sh.relic_offer.any(func(id): return Relics.tier_of(id) == 4), "Không hụt Hỗn Độn")
	check(sh.rng.state == state, "Rút thưởng boss không dùng RNG cửa hàng")
	sh.relics.add("hon_don_chung")
	sh.relics.add("ban_co_phu")
	sh.roll_relic_offer(3)
	check(sh.relic_offer.size() == 3 and sh.relic_offer.all(func(id): return Relics.tier_of(id) == 3), "Hết Hỗn Độn vẫn rút Thần khí")
	for wave in [10, 20, 30]:
		g = Game.new(721, {"boss_free_rare": true})
		g.wave = wave
		g.finish_wave("win")
		var offer: Array = g.shop.relic_offer
		if wave == 30:
			check(offer.is_empty() and g.phase == "end", "Boss cuối không rút thưởng")
			continue
		var lo := 2 if wave == 10 else 3
		check(g.phase == "relic_pick" and offer.size() == 4 and offer.all(func(id): return Relics.tier_of(id) in [lo, lo + 1]), "Phẩm thưởng boss %d" % wave)
		if wave == 20:
			check(offer.any(func(id): return Relics.tier_of(id) == 4), "Đảm bảo Hỗn Độn")
		var ver: int = g.shop.offer_ver
		check(not g.choose_relic(offer[0], ver - 1) and g.choose_relic(offer[0], ver) and not g.choose_relic(offer[0], ver), "Chặn chọn sai phiên bản và nhấn kép")
	test_relic_battle()


## Nút cây và cổ vật thay phần ngũ hành (spec 2026-12-24-bo-ngu-hanh).
func test_thay_ngu_hanh() -> void:
	print("== Hiệu ứng thay ngũ hành")
	var tree := Meta.new("")
	for spec in [["tc.xoay_hang", "reroll_no_tap", true], ["hoa.ngu_hanh_tinh_thong", "dmg_add", 0.02], ["hoa.phan_thien", "kill_burst", 6.0],
			["moc.can_cot", "starter_quality", true], ["tm.doi_linh_can", "wash_roll", true], ["tp.elements", "four_sects", true]]:
		var tm: Dictionary = TreeEffects.mods(tree.tree, [spec[0]])
		check(tm.get(spec[1]) == spec[2], "Nút %s → %s" % [spec[0], spec[1]])
		check(tm.get(spec[1]) != TreeEffects.mods(tree.tree, []).get(spec[1]), "Chưa mở %s thì không có %s" % [spec[0], spec[1]])
	var lost := func(mods: Dictionary, relics: Array, hp: float) -> float:
		var g = Game.new(724, mods)
		g.units.clear()
		g.recruit("kiem")
		for id in relics:
			g.shop.relics.add(id)
		var b = g.begin_battle()
		b.q.clear()
		var e = b.spawn({"type": "quy", "row": 1.0}, 9.0)
		e.max_hp = 1000.0
		e.hp = hp
		b.units[0].skills = {}
		b.hit(b.units[0], e, 10.0, false, 0)
		return hp - e.hp
	check(is_equal_approx(lost.call({}, [], 1000.0), 10.0), "Không nút, không cổ vật: đúng 10")
	check(is_equal_approx(lost.call({"dmg_add": 0.02}, [], 500.0), 10.2), "Công Pháp Tinh Thông: +2% sát thương")
	check(is_equal_approx(lost.call({}, ["ngu_hanh_chau"], 810.0), 11.2), "Phá Thế Châu: yêu 81% máu nhận ×1,12")
	check(is_equal_approx(lost.call({}, ["ngu_hanh_chau"], 800.0), 10.0), "Phá Thế Châu: yêu 80% máu nhận ×1")
	var pair: Dictionary = Relics.pairs().luan_chuyen
	check(is_equal_approx(lost.call({}, [pair.a, pair.b], 810.0), 12.0), "Thái Cực Luân Chuyển: có cặp thì ×1,20")
	# Phần Thiên: chỉ con thứ 4 nổ, chỉ trong 1 ô, nạn nhân nổ tiếp ở bước sau
	var g = Game.new(725, {"kill_burst": 6.0})
	g.units.clear()
	g.recruit("kiem")
	var b = g.begin_battle()
	b.q.clear()
	b.units[0].dmg = 0.0
	b.units[0].skills = {}
	b.units[0].erase("tk")
	var near = b.spawn({"type": "quy", "row": 1.0}, 9.0)
	var far = b.spawn({"type": "quy", "row": 1.0}, 6.0)
	for e in [near, far]:
		e.max_hp = 100.0
		e.hp = 100.0
		e.sp = 0.0
	for i in 4:
		var v = b.spawn({"type": "lang", "row": 1.0}, 9.0)
		v.sp = 0.0
		v.hp = 0.0
		b.step()
		check(is_equal_approx(near.hp, 94.0 if i == 3 else 100.0), "Phần Thiên: hạ con thứ %d" % (i + 1))
	check(is_equal_approx(far.hp, 100.0), "Phần Thiên: yêu cách hơn 1 ô không mất máu")


func test_relic_battle() -> void:
	var g = Game.new(722)
	g.recruit("loi", 1)
	for id in ["ngu_hanh_chau", "cuu_thien_thap", "pha_quan_kiem", "huyet_ngoc_boi", "thien_loi_chung", "loi_an", "tinh_tam_huong", "hon_don_chung", "ho_son_dai_tran"]:
		g.shop.relics.add(id)
	var b = g.begin_battle()
	b.q.clear()
	var u = b.units[0]
	var e = b.spawn({"type":"lang_vuong", "row":1.0}, 10.0)
	e.max_hp = 1000.0
	e.hp = 1000.0
	u.hp = 5.0
	var dmg := 10.0 * 1.12 * 1.2
	b.hit(u, e, 10.0, false, 0)
	check(is_equal_approx(e.hp, 1000.0 - dmg * 1.12) and u.hp == 5.0, "Tuyệt kĩ lên boss không hút máu")
	var prev: float = e.hp
	b.hit(u, e, 10.0, false, -1, true)
	b.hit(u, e, 10.0, false, -1, true)
	check(is_equal_approx(prev - e.hp, dmg * 4) and is_equal_approx(u.hp, 5 + dmg * 4 * 0.03), "Phá Quân chỉ nhân đòn đầu và Huyết Ngọc hút máu")
	var acts = preload("res://scripts/actives.gd")
	b.t = u.act_next
	var cd: float = acts._cast_cd(u.tk, u.tk_lv, u.tkb)
	acts.try_cast(b, u, [])
	check(is_equal_approx(u.tk_cdv, maxf(VK.TK_CD_FLOOR, cd * 0.85 - 1)), "Tâm Lôi và Lôi Động áp dụng cùng sàn hồi chiêu")
	b._lose()
	check(b.veins_lost == maxi(1, VK.BOSS_LOSS - 1), "Hộ Sơn Đại Trận")
	g = Game.new(723)
	g.recruit("tran")
	g.shop.relics.add("thiet_ky_lan")
	g.shop.relics.add("hon_don_chung")
	b = g.begin_battle()
	u = b.units[0]
	e = b.spawn({"type":"lang", "row":1.0}, 10.0)
	check(is_equal_approx(b._unit_take(e, u, 10), 9.0), "Thiết Kỳ Lân giảm sát thương")
	u.hp = 0.0
	b.step()
	check(u.alive and is_equal_approx(u.hp, u.max_hp * 0.3), "Hỗn Độn Chung hồi sinh")
	u.hp = 0.0
	b.step()
	check(not u.alive, "Không hồi sinh lần hai")


func _init() -> void:
	Game.ROUTES_ON = false # ngã rẽ có bài riêng ở route_test.gd
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../output"))
	preload("res://scripts/shop.gd").MERCHANT_SKIP = 0.0 # thương nhân luôn ghé; tỉ lệ vắng mặt có bài riêng ("Thương nhân vắng mặt")
	Game.STAT_ROLL = false # số đo theo chỉ số gốc của môn; chỉ số bẩm sinh có bài riêng (sim_test test_chi_so_bam_sinh)
	Game.BOON_ON = false # luật hợp thành / đột phá cũ; thẻ đột phá (Boon) có bài riêng trong active_test.gd
	_check_rush()
	_check_advance()
	test_relics()
	test_thay_ngu_hanh()
	print("== Khởi đầu")
	var g0 = Game.new(1)
	check(g0.units.is_empty() and g0.stones == 50 and g0.veins == 10, "Ván mới: không đệ tử, 50 linh thạch, 10 máu")
	check(g0.spin_cost() == 10, "Chiêu mộ lần đầu tốn 10")
	g0.spin()
	check(g0.stones == 40 and g0.spin_cost() == 15, "Mỗi lần chiêu mộ giá +5")
	Game.STARTER_UNIT = true # các test dưới dùng Thể tu khởi đầu (units[0])

	print("== Sát thương không còn khắc chế")
	# Không còn khắc chế: đòn của yêu loài nào lên đệ tử môn nào cũng đúng công gốc
	for type in ["lang", "hoa_ho", "quy"]:
		for sect in ["kiem", "loi", "dan"]:
			var gm := Game.new(7)
			gm.recruit(sect)
			var bm = gm.begin_battle()
			var em = bm.spawn({"type": type, "row": 1.0}, 9.0)
			var um = bm.units[-1]
			um.max_hp = 1000.0
			um.hp = 1000.0
			um.shield = 0.0
			um.dr_base = 0.0
			um.skills = {}
			bm.hit(em, um, 10.0)
			check(is_equal_approx(um.hp, 990.0), "%s đánh %s đúng 10 sát thương" % [type, sect])

	print("== Xếp quân tự do")
	var g = Game.new(7)
	var starter = g.units[0]
	check(is_equal_approx(starter.pos, 5.0), "Thể tu khởi đầu đứng ở giữa sân (5)")
	var k1 = g.make_unit("kiem")
	g.units.append(k1)
	check(g.place(k1.id, 2.37, 0.83) and is_equal_approx(k1.pos, 2.37) and is_equal_approx(k1.row, 0.83), "Đặt ở bất kỳ đâu (vị trí & độ sâu tự do)")
	g.place(k1.id, 9.0, 1.1)
	check(is_equal_approx(k1.pos, 5.0) and is_equal_approx(starter.pos, 2.37) and is_equal_approx(starter.row, 0.83), "Thả đè lên người khác thì đổi chỗ")
	g.place(k1.id, 0.0)
	check(is_equal_approx(k1.pos, 0.5), "Không ra ngoài khu vực chuẩn bị (0,5 → 5)")
	for i in 8:
		var x = g.make_unit("loi")
		g.units.append(x)
		g.place(x.id, 1.0 + (i % 4), 0 if i < 4 else 2)
	check(g.on_field().size() == 10, "Sân đặt được cả khi vượt giới hạn đệ tử")

	print("== Xếp quân không che hình nhau")
	var xq_gd = Game.new(7)
	xq_gd.units.clear()
	var xq_da = xq_gd.make_unit("kiem")
	var xq_db = xq_gd.make_unit("loi")
	xq_gd.units.append_array([xq_da, xq_db])
	xq_gd.place(xq_da.id, 3.0, 1.0)
	xq_gd.place(xq_db.id, 1.0, 1.0)
	var xq_ds: Dictionary = xq_gd.drop_spot(xq_db.id, 2.4, 1.0)
	check(xq_ds.swap == -1 and is_equal_approx(xq_ds.pos, 3.0 - Game.GAP_POS) and is_equal_approx(xq_ds.row, 1.0) and is_equal_approx(xq_db.pos, 1.0), "Thả sát bên: dịch ngang ra vừa đủ, xem trước không đổi trạng thái")
	xq_gd.place(xq_db.id, 3.1, 0.4)
	check(is_equal_approx(xq_db.pos, 3.1) and is_equal_approx(xq_db.row, 1.0 - Game.GAP_ROW) and is_equal_approx(xq_da.pos, 3.0), "Đứng được ngay sau lưng người khác, không đổi chỗ")
	xq_gd.place(xq_db.id, 3.3, 1.2)
	check(is_equal_approx(xq_db.pos, 3.0) and is_equal_approx(xq_db.row, 1.0) and is_equal_approx(xq_da.pos, 3.1), "Thả trúng chân người khác: đứng đúng chỗ người đó")
	var xq_dr := RandomNumberGenerator.new()
	xq_dr.seed = 5
	while xq_gd.units.size() < Game.MAX_UNITS_CAP:
		xq_gd.recruit("dan")
	var xq_all_ok := true
	var same_spot := true
	for i in 400:
		var xq_du = xq_gd.units[xq_dr.randi() % xq_gd.units.size()]
		var xq_sp: Dictionary = xq_gd.drop_spot(xq_du.id, xq_dr.randf_range(0.0, 5.5), xq_dr.randf_range(0.0, 2.0))
		xq_gd.place(xq_du.id, xq_sp.pos, xq_sp.row)
		same_spot = same_spot and is_equal_approx(xq_du.pos, xq_sp.pos) and is_equal_approx(xq_du.row, xq_sp.row)
		xq_all_ok = xq_all_ok and spaced(xq_gd, 0.6)
	check(xq_all_ok, "Kéo ngẫu nhiên 400 lần với đội đầy: không ai đứng đè lên ai")
	check(same_spot, "Chỗ đứng thật luôn trùng dấu xem trước")

	print("== Giới hạn đệ tử")
	check(g.unit_cap() == Game.MAX_UNITS_BASE and g.over_cap() == 10 - Game.MAX_UNITS_BASE, "Đợt 1: giới hạn = MAX_UNITS_BASE, đếm đúng số dư")
	check(not g.can_begin_battle(), "Vượt giới hạn: chưa được vào trận")
	var over_ids: Array = g.over_cap_ids()
	var ids_sorted: Array = g.units.map(func(u): return u.id)
	ids_sorted.sort()
	check(over_ids == ids_sorted.slice(ids_sorted.size() - g.over_cap()), "over_cap_ids = những người vào sau cùng")
	var gcw = Game.new(5)
	gcw.wave = Game.WAVE_COUNT
	check(Game.MAX_UNITS_BASE == 7 and Game.MAX_UNITS_CAP == 10 and gcw.unit_cap() == Game.MAX_UNITS_BASE, "Giới hạn gốc 7 cố định cả ván (không tăng theo đợt)")
	check(Game.new(5, {"unit_cap_add": 2}).unit_cap() == Game.MAX_UNITS_BASE + 2, "unit_cap_add cộng thêm chỗ")
	check(Game.new(5, {"unit_cap_add": 5}).unit_cap() == Game.MAX_UNITS_CAP, "Giới hạn không vượt MAX_UNITS_CAP (10)")
	# Tự sắp xếp: hợp cùng môn trước, hết cặp thì tán công người yếu nhất
	var gcf = Game.new(77)
	gcf.units.clear()
	var fk1 = gcf.make_unit("kiem"); fk1.pts = 3
	var fk2 = gcf.make_unit("kiem")
	gcf.units.append_array([fk1, fk2])
	for s in ["the", "loi", "dan", "the", "loi", "dan"]:
		var fu = gcf.make_unit(s)
		fu.pts = 2
		gcf.units.append(fu)
	var weak = gcf.make_unit("loi") # tu vi 1 như fk2 nhưng vào sau → yếu hơn
	gcf.units.append(weak)
	for u in gcf.units:
		u.pos = 1.0
		u.row = 1.0
	check(gcf.over_cap() == 2, "Ca Tự sắp xếp: dư 2 người")
	var cplan: Array = gcf.fit_cap_plan()
	check(cplan.size() == 2 and cplan.all(func(s): return s.op == "merge"), "Có cặp cùng môn thì chỉ hợp, không tán công")
	check(cplan[0].d == weak.id and gcf.get_unit(cplan[0].t).sect == "loi" and cplan[1].d == fk2.id and cplan[1].t == fk1.id, "Người yếu nhất bị hợp trước, vào người mạnh nhất cùng môn")
	var before_pts := 0
	for u in gcf.units:
		before_pts += int(u.pts)
	gcf.fit_cap()
	gcf.auto_choose_all()
	check(gcf.over_cap() == 0 and gcf.can_begin_battle(), "Sau Tự sắp xếp: vào trận được")
	var after_pts := 0
	for u in gcf.units:
		after_pts += int(u.pts)
	check(after_pts >= before_pts, "Hợp thành không mất tu vi")
	# không có cặp cùng môn → tán công người yếu nhất (hạ tạm giới hạn để 4 môn đủ vượt)
	var base0: int = Game.MAX_UNITS_BASE
	Game.MAX_UNITS_BASE = 3
	var gct = Game.new(78)
	gct.units.clear()
	for i in VK.BASE_SECTS.size():
		var ctu = gct.make_unit(VK.SECT_KEYS[i])
		ctu.pts = 1 if i == 1 else 5
		ctu.pos = 1.0
		gct.units.append(ctu)
	var weakest = gct.units[1]
	var tplan: Array = gct.fit_cap_plan()
	check(tplan.size() == 1 and tplan[0].op == "tan" and tplan[0].id == weakest.id, "Không có cặp cùng môn: tán công người yếu nhất")
	var stones0: int = gct.stones
	gct.fit_cap()
	check(gct.over_cap() == 0 and gct.get_unit(weakest.id) == null and gct.stones == stones0 + gct.discard_gain(weakest), "Tán công nhận linh thạch")
	Game.MAX_UNITS_BASE = base0

	print("== Chiêu mộ thẳng ra sân")
	var gr = Game.new(31)
	var n0: int = gr.units.size()
	var rc1 = gr.recruit("kiem")
	check(gr.units.size() == n0 + 1 and is_equal_approx(rc1.pos, 2.0) and is_equal_approx(rc1.row, 1.0), "Đệ tử mới ra sân ngay ở chỗ trống đầu tiên (2,0; độ sâu 1,0)")
	var rc2 = gr.recruit("loi")
	check(is_equal_approx(rc2.pos, 2.0) and is_equal_approx(rc2.row, 0.0), "Người kế tiếp đứng cạnh theo độ sâu (2,0; 0,0)")
	gr.recruit("dan")
	var rc4 = gr.recruit("the")
	check(is_equal_approx(rc4.pos, 1.0) and is_equal_approx(rc4.row, 1.0), "Hết chỗ thoáng ở 2,0 thì lùi về 1,0")
	while gr.units.size() < 12:
		gr.recruit("dan")
	check(spaced(gr), "12 đệ tử chiêu mộ liên tiếp không che hình nhau")
	check(gr.units.all(func(u): return u.pos >= 0.0), "Không còn ai ngoài sân (bỏ Tàng Kinh Các)")
	var gfull = Game.new(32)
	for i in 60:
		gfull.recruit("kiem")
	var last = gfull.units[gfull.units.size() - 1]
	check(gfull.units.size() == 61 and is_equal_approx(last.pos, 0.5) and is_equal_approx(last.row, 1.0), "Sân kín thì đứng tạm ở (0,5; 1,0), không mất người")
	var gs = Game.new(33)
	gs.stones = 99
	var found := false
	for i in 40:
		gs.spin()
		for st in gs.steps:
			if not st.recruits.is_empty():
				found = true
				check(st.recruit_ids.size() == st.recruits.size(), "Bước rơi ghi id đệ tử mới (cho hiệu ứng triệu hồi)")
				for id in st.recruit_ids:
					check(gs.get_unit(id) != null and gs.get_unit(id).pos >= 0.0, "Đệ tử từ chiêu mộ đứng trên sân")
		if found:
			break
	check(found, "Trong 40 lần chiêu mộ có ít nhất một lần trúng")
	var gp = Game.new(34)
	var a1 = gp.recruit("kiem")
	var nb = gp.make_unit("loi")
	gp.units.append(nb)
	var a1p: float = a1.pos
	var a1r: float = a1.row
	gp.place(nb.id, a1p, a1r)
	check(is_equal_approx(nb.pos, a1p) and is_equal_approx(nb.row, a1r) and is_equal_approx(a1.pos, 2.0) and is_equal_approx(a1.row, 0.0), "Thả người mới đè lên người cũ: người mới đứng đúng chỗ, người cũ dời sang chỗ trống (2,0; 0,0)")
	var gsw = Game.new(37)
	var sw1 = gsw.recruit("kiem")
	var sw2 = gsw.recruit("loi")
	var sw1p: Vector2 = Vector2(sw1.pos, sw1.row)
	var sw2p: Vector2 = Vector2(sw2.pos, sw2.row)
	gsw.place(sw1.id, sw2p.x, sw2p.y)
	check(Vector2(sw1.pos, sw1.row).is_equal_approx(sw2p) and Vector2(sw2.pos, sw2.row).is_equal_approx(sw1p), "Hai người trên sân thả đè nhau thì đổi chỗ")
	var gsu = Game.new(35, {"start_unit": 1})
	check(gsu.units.size() == 2 and gsu.units.all(func(u): return u.pos >= 0.0), "Mod start_unit: cả hai đệ tử đều trên sân")
	check(is_equal_approx(gsu.units[1].pos, 2.0) and is_equal_approx(gsu.units[1].row, 1.0), "Mod start_unit: đệ tử thêm đứng ở chỗ trống đầu tiên (2,0; 1,0)")
	var gv = Game.new(36, {"start_veins": 3, "cap_veins": 3})
	check(gv.veins <= gv.vein_max, "Linh mạch đầu ván không vượt mức tối đa khi có cả hai hiệu ứng")
	var tree_js = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_tree.json"))
	var types: Array = []
	for nd in tree_js.nodes:
		if nd.id == "moc.tang_kinh_mo_rong":
			for ef in nd.effects:
				types.append(ef.type)
	check(types.has("start.resource") and types.has("cap.resource"), "Nút Thanh Mộc Hộ Mạch vừa tăng linh mạch đầu ván vừa tăng mức tối đa")
	var tree_txt := FileAccess.get_file_as_string("res://data/skill_tree.json")
	check(not tree_txt.contains("roster.cap"), "Cây kĩ năng không còn hiệu ứng sức chứa Tàng Kinh Các")
	var mt0 = Meta.new("")
	check(not mt0.mods().has("roster_cap"), "Modifier không còn roster_cap")
	print("== Hiệu ứng triệu hồi")
	for k in ["kim", "moc", "thuy", "hoa", "tho"]:
		check(ResourceLoader.exists("res://assets/fx/summon_%s.png" % k) and FileAccess.file_exists("res://assets/fx/summon_%s.json" % k), "Có sprite sheet triệu hồi màu " + k)
	check(FileAccess.file_exists("res://assets/fx/LICENSE-pixelfx.txt"), "Kèm giấy phép MIT của pixelfx")
	var SummonFx = load("res://scripts/summon_fx.gd")
	var shq: Dictionary = SummonFx.sheet("lam")
	check(shq.get("frames", 0) == 118 and shq.get("cols", 0) == 12 and shq.get("fw", 0) == 200, "Đọc được khung hình sprite sheet pixelfx")
	var sfx_t = SummonFx.new()
	sfx_t.hide_unit(7)
	check(sfx_t.reveal(7) == 0.0 and sfx_t.reveal(8) == 1.0, "Đệ tử chờ triệu hồi bị ẩn, người khác hiện bình thường")
	sfx_t.spawn(7, "vang", 2.0, 1.0, Vector2.ZERO)
	sfx_t.items[0].t = 0.2
	check(sfx_t.reveal(7) == 0.0, "Lúc đốm sáng còn bay: chưa hiện")
	sfx_t.items[0].t = 0.4 + 1.0
	check(is_equal_approx(sfx_t.reveal(7), 1.0), "Khi cột sáng lên đỉnh: hiện đủ")
	check(sfx_t.duration("vang") > 2.0 and sfx_t.duration("vang") < 2.6, "Hiệu ứng dài khoảng 2 giây (phát ×2)")
	sfx_t.view = load("res://scripts/battle_view.gd").new()
	sfx_t._ready()
	sfx_t._update_sky()
	check(not sfx_t.sky.visible, "Phẩm thường không đổi bầu trời")
	for grade in [2, 3]:
		sfx_t.spawn(10 + grade, "vang", 2.0, 1.0, Vector2.ZERO, grade)
		sfx_t._update_sky()
		check(sfx_t.sky.visible and sfx_t.sky.material.get_shader_parameter("solar") == (grade == 3), "Tự hiện trăng tím hoặc nhật thực theo phẩm %d" % grade)
	sfx_t.view.free()
	sfx_t.free()
	var y1 = g.make_unit("dan")
	var y2 = g.make_unit("dan")
	g.units.append_array([y1, y2])
	g.units = [y1, y2]
	g.place(y1.id, 3.0, 2)
	g.place(y2.id, 3.0, 1)
	check(y1.row == 2 and y2.row == 1 and y1.pos == y2.pos, "Hai hàng khác nhau đứng cùng vị trí được")
	var g7 = Game.new(31)
	var a7 = g7.make_unit("kiem")
	g7.units.append(a7)
	g7.place(a7.id, 4.0, 0)
	g7.wave = 2
	var b7 = g7.begin_battle()
	check(b7.q.any(func(e): return e.row == 0) and b7.q.any(func(e): return e.row == 2), "Yêu xuất hiện rải ở cả 3 hàng")
	print("== Autobattle: hai bên lao vào nhau")
	var pts_bonus0: float = Game.PTS_BONUS
	Game.PTS_BONUS = 1.0 # ghim: kiểm tra autobattle, không phụ thuộc núm cân bằng tu vi
	var g8 = Game.new(32)
	g8.units[0].pts = 4 # đủ trâu để đỡ cả đợt 1
	g8.units[0].pos = 1.0
	g8.wave = 1
	var b8 = g8.begin_battle()
	var start_pos: float = b8.units[0].pos
	for i in 10:
		b8.step()
	check(b8.units[0].pos > start_pos + 0.5, "Đệ tử tự chạy về phía yêu")
	b8.run_to_end()
	check(b8.over == "win" and g8.veins == 10, "Thắng trận không mất máu")
	Game.PTS_BONUS = pts_bonus0
	test_enemy_no_jump()
	print("== Hệ số tu vi: +25% mỗi tu vi ở mọi cảnh giới")
	for row in [[1, 1.0], [5, 2.0], [10, 3.25], [11, 3.5], [18, 5.25], [28, 7.75]]:
		check(is_equal_approx(g8.pts_mult({"pts": row[0]}), row[1]), "Tu vi %d → ×%.2f (mỗi điểm +25%%, không hãm)" % row)
	var hp_mult_saved: float = Battle.ENEMY_HP_MULT
	Battle.ENEMY_HP_MULT = 1.0 # kiểm tra hành vi di chuyển, không phụ thuộc núm cân bằng
	var g9 = Game.new(33)
	g9.units[0].pos = 1.0
	var k9 = g9.make_unit("kiem")
	g9.units.append(k9)
	g9.place(k9.id, 0.5, 1.0)
	var b9 = g9.begin_battle()
	var u_k = b9.units.filter(func(x): return x.sect == "kiem")[0]
	var u_t = b9.units.filter(func(x): return x.sect == "the")[0]
	var hold_pos := -1.0 # vị trí Kiếm tu lúc yêu gần nhất vừa vào tầm
	for i in 60:
		b9.step()
		var e9 = b9.nearest(u_k, b9.enemies)
		if hold_pos < 0.0 and e9 != null and b9.dist(u_k, e9) <= u_k.range:
			hold_pos = u_k.pos
	# yêu có thể tự đi lại gần (dồn vào Thể tu đứng trước) — điều cần kiểm là Kiếm tu không tiến thêm khi đã có yêu trong tầm
	check(hold_pos > 0.0 and absf(u_k.pos - hold_pos) < 0.1, "Kiếm tu đánh xa: dừng lại ở tầm đánh, không lao sát")
	Battle.ENEMY_HP_MULT = hp_mult_saved
	check(u_t.pos > u_k.pos, "Thể tu cận chiến xông lên trước Kiếm tu")
	var gl0 = Game.new(34)
	gl0.wave = 2
	gl0.units.clear() # trận không có đệ tử
	var bl0 = gl0.begin_battle()
	bl0.run_to_end()
	check(bl0.over == "lose" and bl0.veins_lost == 6 and gl0.veins == 4, "Không có đệ tử: thua ngay, −1 máu mỗi yêu (6)")
	var st0: int = gl0.stones
	var rw0: int = gl0.wave_reward()
	gl0.finish_wave("lose")
	check(gl0.phase != "end" and gl0.wave == 2, "Thua trận còn máu thì khiêu chiến lại đợt đó")
	check(rw0 > 0 and gl0.stones == st0 + rw0, "Thua trận còn máu vẫn nhận thưởng linh thạch như thắng")
	var gl1 = Game.new(35)
	gl1.wave = 10
	gl1.units.clear() # trận không có đệ tử
	var bl1 = gl1.begin_battle()
	bl1.run_to_end()
	var n_lang10: int = VK.group_count(["lang", 3], 10) + VK.group_count(["ho", 3], 10) # 3 lang + 3 hồ × hệ số số yêu đợt 10
	check(bl1.veins_lost == VK.BOSS_LOSS + n_lang10, "Boss (Lang Vương) tính 5 máu, %d yêu thường mỗi con 1" % n_lang10)
	gl1.finish_wave("lose")
	check(gl1.phase == "end" and gl1.result == "lose", "Thua đợt boss mà hết máu là thua ván")
	var gl2 = Game.new(36, {"block_first_leak": true})
	gl2.units.clear() # trận không có đệ tử
	var bl2 = gl2.begin_battle()
	bl2.run_to_end()
	var gl2n = Game.new(36)
	gl2n.units.clear()
	var bl2n = gl2n.begin_battle()
	bl2n.run_to_end()
	var full_loss: int = bl2n.veins_lost
	check(full_loss > 1 and bl2.veins_lost == ceili(full_loss / 2.0) and gl2.veins == 10 - ceili(full_loss / 2.0), "Hộ Sơn Trận: lần thua đầu chỉ mất nửa máu (làm tròn lên)")
	var bl2b = gl2.begin_battle()
	bl2b.run_to_end()
	check(bl2b.veins_lost == full_loss, "Hộ Sơn Trận: chỉ áp dụng lần thua đầu")
	var ga9 = Game.new(37)
	ga9.units[0].pos = 1.0
	var ba9 = ga9.begin_battle()
	var cds: Array = []
	for i in 200:
		var before_cd: float = ba9.units[0].cd
		ba9.step()
		if ba9.units[0].cd > before_cd + 0.5:
			cds.append(ba9.t)
	check(cds.size() >= 2 and is_equal_approx(cds[1] - cds[0], ceilf(1.0 / VK.SECT.the.aspd / Battle.DT - 1e-6) * Battle.DT), "Tốc đánh quyết định khoảng cách giữa hai đòn")

	var gd0 = Game.new(38)
	gd0.units.clear()
	var dd = gd0.make_unit("dan")
	gd0.units.append(dd)
	gd0.place(dd.id, 2.0, 1.0)
	var bd0 = gd0.begin_battle()
	var e_hp_hit := false
	for i in 150:
		bd0.step()
		if bd0.enemies.any(func(e): return e.hp < e.max_hp):
			e_hp_hit = true
			break
	check(VK.SECT.dan.dmg > 0.0 and e_hp_hit, "Đan sư cũng có công và tự đánh yêu")

	print("== Kinh tế")
	var ge = Game.new(50)
	ge.wave = 1
	var s0: int = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 1, "Thắng đợt 1: + thưởng cơ bản + 1 × thưởng mỗi đợt")
	ge.wave = 5
	s0 = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 5, "Thắng đợt 5: + thưởng cơ bản + 5 × thưởng mỗi đợt")
	var gw = Game.new(52)
	var rws: Array = []
	for w in range(1, 6):
		gw.wave = w
		rws.append(gw.wave_reward())
	var rising := true
	for i in range(1, rws.size()):
		rising = rising and rws[i] > rws[i - 1]
	check(rising, "Thưởng đợt tăng ngặt theo đợt: %s" % str(rws))
	check(Game.WAVE_REWARD_BASE == 15 and Game.WAVE_REWARD_PER == 4, "Thưởng đợt = 15 + 4 × đợt")
	gw.wave = 1
	var rw_1: int = gw.wave_reward()
	gw.wave = 29
	check(rw_1 == 19 and gw.wave_reward() == 131, "Thưởng đợt 1 = 19, đợt 29 = 131")
	# chuỗi thua gỡ thế
	var gls = Game.new(53)
	gls.veins = 99 # đủ máu để thua nhiều lần
	gls.wave = 1
	var b0: int = gls.stones
	var lt1: int = gls.wave_reward()
	check(gls.wave_end_reward("lose") == lt1, "Thua lần 1: wave_end_reward = thưởng đợt")
	gls.finish_wave("lose")
	check(gls.loss_streak == 1 and gls.stones == b0 + lt1, "Thua lần 1: +thưởng đợt, chuỗi thua 1")
	b0 = gls.stones
	var lt2: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[1]
	check(gls.wave_end_reward("lose") == lt2, "Thua lần 2: wave_end_reward có phụ thu")
	gls.finish_wave("lose")
	check(gls.loss_streak == 2 and gls.stones == b0 + lt2, "Thua lần 2 liên tiếp: + phụ thu LOSS_STREAK_BONUS[1]")
	b0 = gls.stones
	var lt3: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[2]
	gls.finish_wave("lose")
	b0 = gls.stones - b0
	check(b0 == lt3, "Thua lần 3: + LOSS_STREAK_BONUS[2]")
	check(gls.loss_streak_bonus(7) == Game.LOSS_STREAK_BONUS[-1] and gls.loss_streak_bonus(0) == 0, "Chuỗi vượt bảng dùng phần tử cuối; chuỗi 0 không phụ thu")
	b0 = gls.stones
	var rw: int = gls.wave_reward()
	check(gls.wave_end_reward("win") == rw, "Thắng: wave_end_reward = thưởng đợt")
	gls.finish_wave("win")
	check(gls.loss_streak == 0 and gls.stones == b0 + rw, "Thắng: chuỗi thua về 0, chỉ nhận thưởng đợt")
	check(gls.stats.lost_waves == 3, "Đếm số đợt thua còn máu")
	check(gls.wave == 2, "Thua còn máu: khiêu chiến lại đợt đó, chỉ thắng mới sang đợt kế")
	# ván kết thúc: không thưởng
	var gend = Game.new(54)
	gend.wave = Game.WAVE_COUNT
	var be: int = gend.stones
	check(gend.wave_end_reward("win") == 0 and gend.wave_end_reward("lose") > 0, "Đợt cuối: thắng = hết ván (0), thua còn máu vẫn nhận thưởng")
	gend.finish_wave("lose")
	check(gend.phase == "prep" and gend.wave == Game.WAVE_COUNT and gend.stones > be, "Thua đợt cuối còn máu: đánh lại Huyền Quy")
	be = gend.stones
	gend.finish_wave("win")
	check(gend.phase == "end" and gend.result == "win" and gend.stones == be, "Thắng đợt cuối: hết ván, không cộng linh thạch")
	var gdead = Game.new(55)
	gdead.wave = 2
	gdead.veins = 0
	be = gdead.stones
	gdead.finish_wave("lose")
	check(gdead.phase == "end" and gdead.stones == be, "Hết máu: hết ván, không cộng linh thạch")
	# reset giá chiêu mộ mỗi đợt
	for res in ["win", "lose"]:
		var gsr = Game.new(56)
		gsr.veins = 99
		gsr.stones = 999
		gsr.spin()
		gsr.spin()
		check(gsr.spin_cost() > Game.SPIN_BASE, "(%s) đã quay thì giá tăng" % res)
		gsr.finish_wave(res)
		check(gsr.paid_spins == 0 and gsr.spin_cost() == Game.SPIN_BASE, "(%s) hết đợt: giá chiêu mộ về %d" % [res, Game.SPIN_BASE])
	var gd2 = Game.new(51)
	var dz = gd2.recruit("kiem")
	dz.pts = 3
	s0 = gd2.stones
	gd2.tan_cong(dz.id)
	check(gd2.stones == s0 + 6, "Phế bỏ: +2 × tu vi")
	var tam_ok := true
	var tam_seen := false
	for sd in range(1, 400):
		var gt3 = Game.new(sd)
		gt3.stones = 999
		var before: int = gt3.stones
		var cost: int = gt3.spin_cost()
		gt3.spin()
		var n_tam := 0
		for st in gt3.steps:
			if st.hits.size() >= Game.TAM_TAI_LINES:
				n_tam += 1
		if n_tam > 0:
			tam_seen = true
			if gt3.stones != before - cost + Game.TAM_TAI_STONES * n_tam:
				tam_ok = false
	check(tam_seen and tam_ok, "Tam Tài: +5 mỗi bước rơi trúng ≥3 đường")

	test_30_dot_boss()

	print("== Phường Thị")
	var Shop = load("res://scripts/shop.gd")
	var Relics = load("res://scripts/relics.gd")
	check(Relics.all().size() == 32 and Relics.relic("kiem_y_phu").tier == 0 and Relics.relic("bat_quai_la_ban").tier == 2, "Nạp relics.json: 32 cổ vật, phẩm đúng")
	check(Shop.items().size() == 18 + 32 and Shop.item("kiem_y_phu").kind == "co_vat" and Shop.item("kiem_y_phu").price == 7, "Shop.item tra cả cổ vật")
	check(Shop.items().values().all(func(it): return it.kind != "bua" or it.duration.type != "forever"), "Không còn bùa vĩnh viễn trong items.json")
	var rl = Relics.new()
	rl.add("kiem_y_phu")
	rl.add("kiem_y_phu")
	check(rl.owned.size() == 1 and rl.has("kiem_y_phu"), "Cổ vật không trùng")
	rl.add("huyen_thiet_lenh")
	check(is_equal_approx(rl.eff("aspd_pct", "kiem"), 10.0) and is_equal_approx(rl.eff("aspd_pct", "the"), 0.0) and is_equal_approx(rl.eff("atk_pct", "the"), 8.0), "Relics.eff: theo môn và cả đội")
	var shg = Shop.new(1)
	shg.grant("thanh_moc_tam")
	check(shg.relics.has("thanh_moc_tam") and shg.active.is_empty() and shg.has_active("thanh_moc_tam") and is_equal_approx(shg.eff("hp_pct"), 10.0), "grant cổ vật vào relics, eff cộng cổ vật")
	check(VK.RELIC_TIER.size() == 5 and VK.tier_name(4) == "Hỗn Độn", "5 phẩm cổ vật")
	var shp_a = Shop.new(77)
	shp_a.restock()
	var shp_b = Shop.new(77)
	shp_b.restock()
	check(shp_a.slots.size() == Shop.COUNTER_SLOTS and JSON.stringify(shp_a.slots) == JSON.stringify(shp_b.slots), "Cùng seed cùng hàng, Quầy Đan đủ 3 ô")
	check(shp_a.slots.all(func(x):
		var it: Dictionary = Shop.item(x.id)
		return it.kind == "dan" or (it.kind == "bua" and it.duration.type != "forever")), "Quầy Đan chỉ có đan và bùa có thời hạn")
	var only_low := true
	var saw_high := false
	var sre = Shop.new(303)
	for i in 80:
		sre.max_realm = 0
		sre.restock()
		if sre.slots.any(func(x): return Shop.item(x.id).kind == "dan" and int(Shop.item(x.id).realm) > 0):
			only_low = false
		sre.max_realm = 1
		sre.restock()
		if sre.slots.any(func(x): return Shop.item(x.id).kind == "dan" and int(Shop.item(x.id).realm) == 1):
			saw_high = true
	check(only_low, "Đội toàn Luyện Khí: không thấy đan bậc Trúc Cơ trở lên")
	check(saw_high, "Có người Trúc Cơ: đan bậc 1 vào bể rút")
	var sne = Shop.new(304)
	sne.max_realm = 0
	sne.need_pills = ["ket_dan_dan"]
	sne.restock()
	check(sne.slots.any(func(x): return x.id == "ket_dan_dan"), "Đan đột phá đang cần vẫn bày dù vượt cảnh giới")
	var gdc = Game.new(305)
	gdc.units.clear()
	var udc = gdc.make_unit("kiem")
	udc.pts = Game.TRUC_CO_PTS - 1
	gdc.units.append(udc)
	gdc.shop.bag = [{"id": "cuu_chuyen_dan"}]
	check(gdc.shop.use_pill(gdc, 0, udc.id) and int(udc.pts) == Game.unit_threshold(udc), "Đan cộng tu vi không vượt mốc Viên Mãn")
	var gs1 = Game.new(70)
	gs1.units.clear()
	var sh = Shop.new(70)
	sh.slots = [{"id": "kiem_y_phu", "sect": "", "sold": false}, {"id": "hoi_linh_dan", "sect": "", "sold": false}, {"id": "de_tu_tu_vi_3", "sect": "loi", "sold": false}, {"id": "cuong_phong_phu", "sect": "", "sold": false}]
	gs1.stones = 20
	check(sh.buy(gs1, 0) and gs1.stones == 13 and sh.slots[0].sold, "Mua trừ đúng linh thạch, ô đánh dấu đã bán")
	check(not sh.buy(gs1, 0), "Ô đã bán không mua lại được")
	check(not sh.buy(gs1, 2), "Thiếu linh thạch không mua được")
	check(is_equal_approx(sh.eff("aspd_pct", "kiem"), 10.0) and is_equal_approx(sh.eff("aspd_pct", "the"), 0.0), "Bùa theo môn chỉ cộng cho môn đó")
	gs1.stones = 100
	check(sh.buy(gs1, 2) and gs1.units.size() == 1 and gs1.units[0].sect == "loi" and int(gs1.units[0].pts) == 3, "Mua đệ tử: đúng môn, tu vi, ra sân")
	check(sh.buy(gs1, 1) and sh.bag.size() == 1, "Đan dược vào túi")
	sh.bag = [{"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}]
	sh.slots[1].sold = false
	check(not sh.buy(gs1, 1), "Túi đan tối đa 3")
	gs1.veins = 5
	check(sh.use_pill(gs1, 0) and gs1.veins == 7 and sh.bag.size() == 2, "Hồi Linh Đan +2 máu tông môn")
	gs1.veins = gs1.vein_max
	check(sh.pill_blocked(gs1, 0) and not sh.use_pill(gs1, 0) and sh.bag.size() == 2, "Máu đầy: không dùng được Hồi Linh Đan, đan còn trong túi")
	gs1.veins = 7
	check(sh.buy(gs1, 3) and is_equal_approx(sh.eff("aspd_pct", "the"), 25.0), "Bùa cả đội cộng cho mọi môn")
	sh.on_wave_end()
	check(sh.has_active("cuong_phong_phu"), "Bùa 2 trận: còn sau trận 1")
	sh.on_wave_end()
	check(not sh.has_active("cuong_phong_phu") and sh.has_active("kiem_y_phu"), "Bùa 2 trận hết sau trận 2; bùa vĩnh viễn còn")
	sh.grant("tu_khi_phu")
	for i in 2:
		sh.on_spin()
	check(sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: còn sau 2 lần")
	sh.on_spin()
	check(not sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: hết sau lần 3")
	sh.bag = [{"id": "tay_tuy_dan"}, {"id": "cuong_bao_dan"}]
	check(not sh.use_pill(gs1, 0, -1) and sh.bag.size() == 2, "Tẩy Tủy Đan cần đệ tử, không có thì không mất đan")
	check(sh.use_pill(gs1, 0, gs1.units[0].id) and int(gs1.units[0].pts) == 4, "Tẩy Tủy Đan +1 tu vi")
	check(sh.use_pill(gs1, 0) and is_equal_approx(sh.eff("atk_pct"), 30.0), "Cuồng Bạo Đan: +30% công")
	sh.on_wave_end()
	check(is_equal_approx(sh.eff("atk_pct"), 0.0), "Cuồng Bạo Đan chỉ có hiệu lực 1 trận")
	var sr = Shop.new(5)
	sr.restock()
	var gr2 = Game.new(5)
	gr2.stones = 100
	var c1: int = sr.refresh_cost()
	sr.refresh(gr2)
	var c2: int = sr.refresh_cost()
	sr.refresh(gr2)
	check(c1 == 3 and c2 == 3 and sr.refresh_cost() == 3 and gr2.stones == 94, "Giá làm mới giữ 3, không tăng theo lần")
	sr.restock()
	check(sr.refresh_cost() == 3, "Sang đợt mới giá làm mới vẫn 3")
	# Thương nhân: chỉ ở đợt chia hết MERCHANT_EVERY
	var smw = Shop.new(9)
	smw.wave = 2
	smw.restock()
	check(smw.merch.is_empty(), "Đợt 2: thương nhân không đến")
	smw.wave = Shop.MERCHANT_EVERY
	smw.restock()
	check(smw.merch.size() == Shop.MERCHANT_SLOTS, "Đợt 3: thương nhân đến, đủ ô")
	check(smw.merch.all(func(x): return Shop.item(x.id).kind == "co_vat"), "Kệ thương nhân: chỉ bán cổ vật")
	check(not smw.merch.any(func(x): return smw.slots.any(func(y): return y.id == x.id)), "Thương nhân không bày trùng cổ vật trên Quầy Đan")
	# Quầy Đan: tỉ lệ thấp ra cổ vật Phàm/Linh khí; tắt thì chỉ đan + bùa
	var crc0: float = Shop.COUNTER_RELIC_CHANCE
	Shop.COUNTER_RELIC_CHANCE = 1.0
	var gcr = Game.new(71)
	check(gcr.shop.slots.all(func(x): return Shop.item(x.id).kind == "co_vat" and int(Shop.item(x.id).tier) <= 1), "Quầy Đan ra cổ vật: chỉ Phàm/Linh khí")
	Shop.COUNTER_RELIC_CHANCE = 0.0
	var gcn = Game.new(71)
	check(gcn.shop.slots.all(func(x): return Shop.item(x.id).kind in ["dan", "bua"]), "Quầy Đan không ra cổ vật: chỉ đan và bùa")
	Shop.COUNTER_RELIC_CHANCE = crc0
	var n_cr := 0
	for sd in 200:
		n_cr += Game.new(1000 + sd).shop.slots.filter(func(x): return Shop.item(x.id).kind == "co_vat").size()
	check(n_cr > 0 and n_cr < 200 * Shop.COUNTER_SLOTS / 4, "Quầy Đan: cổ vật hiếm (%d/%d ô)" % [n_cr, 200 * Shop.COUNTER_SLOTS])
	var keep_merch := JSON.stringify(smw.merch)
	smw.restock()
	check(JSON.stringify(smw.merch) == keep_merch, "Đánh lại cùng đợt: kệ thương nhân giữ nguyên")
	# Thương nhân vắng mặt: MERCHANT_SKIP ở đợt lẽ ra ghé
	Shop.MERCHANT_SKIP = 0.3
	var came := 0
	var stable := true
	var off_wave := false
	for sd in 100:
		var sk = Shop.new(sd)
		for w in range(1, Game.WAVE_COUNT + 1):
			sk.wave = w
			sk.restock()
			var here: bool = not sk.merch.is_empty()
			off_wave = off_wave or (here and not Shop.is_merchant_wave(w))
			came += int(here)
			sk.restock() # đánh lại cùng đợt
			stable = stable and here == not sk.merch.is_empty()
	check(came > 620 and came < 780, "Thương nhân vắng khoảng 30%% số lần (ghé %d/1000)" % came)
	check(stable, "Đánh lại cùng đợt: thương nhân vắng vẫn vắng, có vẫn có")
	check(not off_wave, "Thương nhân chỉ ghé ở đợt chia hết MERCHANT_EVERY")
	Shop.MERCHANT_SKIP = 0.0
	var skh = Shop.new(9, {"shop_hold": true})
	skh.wave = Shop.MERCHANT_EVERY
	skh.restock()
	var skh_id: String = skh.merch[2].id
	skh.toggle_hold(2)
	Shop.MERCHANT_SKIP = 1.0
	skh.wave = Shop.MERCHANT_EVERY * 2
	skh.restock()
	check(skh.merch.is_empty() and skh.merch_keep.get("id", "") == skh_id, "Thương nhân vắng: món Ký Gửi chờ tiếp")
	Shop.MERCHANT_SKIP = 0.0
	skh.wave = Shop.MERCHANT_EVERY * 3
	skh.restock()
	check(skh.merch[0].id == skh_id, "Thương nhân ghé lại: trả món Ký Gửi")
	var sx = Shop.new(9)
	sx.grant("kiem_y_phu")
	var never := true
	for i in 40:
		sx.wave = Shop.MERCHANT_EVERY * (1 + i % 3)
		sx.merch_wave = -1
		sx.restock()
		if sx.merch.any(func(x): return x.id == "kiem_y_phu"):
			never = false
	check(never, "Cổ vật đã có không lên kệ thương nhân")
	var gmb = Game.new(306)
	gmb.wave = Shop.MERCHANT_EVERY
	gmb.shop.wave = gmb.wave
	gmb.shop.restock()
	gmb.stones = 999
	var rid: String = gmb.shop.merch[0].id
	check(gmb.shop.buy(gmb, 0, "merch") and gmb.shop.relics.has(rid) and gmb.shop.merch[0].sold, "Mua cổ vật ở thương nhân: vào relics")
	var gref = Game.new(307)
	gref.wave = Shop.MERCHANT_EVERY
	gref.shop.wave = gref.wave
	gref.shop.restock()
	var before_ref := JSON.stringify(gref.shop.merch)
	gref.stones = 999
	gref.shop.refresh(gref)
	check(JSON.stringify(gref.shop.merch) == before_ref, "Làm mới không đổi kệ thương nhân")
	var tw: Array = Shop.new(1).merchant_tier_w(1)
	check(tw[3] == 0 and tw[0] > tw[2], "Lần đến đầu: không có Thần khí, Phàm nhiều hơn Tiên")
	var gw2 = Game.new(80)
	gw2.units.clear()
	var ku = gw2.recruit("kiem")
	var base_dmg: float = gw2.u_dmg(ku)
	var base_hp: float = gw2.u_max_hp(ku)
	var base_as: float = gw2.u_aspd(ku)
	var base_rg: float = gw2.u_range(ku)
	gw2.shop.grant("huyen_thiet_lenh")
	gw2.shop.grant("thanh_moc_tam")
	gw2.shop.grant("kiem_y_phu")
	check(is_equal_approx(gw2.u_dmg(ku), base_dmg * 1.13) and is_equal_approx(gw2.u_max_hp(ku), base_hp * 1.15) and is_equal_approx(gw2.u_aspd(ku), base_as * 1.1), "Item cộng vào công / máu / tốc đánh")
	var lu = gw2.recruit("loi")
	var lr: float = gw2.u_range(lu)
	gw2.shop.grant("loi_an")
	check(is_equal_approx(gw2.u_range(lu), lr + 0.5) and is_equal_approx(gw2.u_range(ku), base_rg), "Lôi Ấn chỉ cộng tầm cho Lôi phù sư")
	var gsp = Game.new(81)
	var c0: int = gsp.spin_cost()
	gsp.shop.grant("bat_quai_la_ban")
	check(c0 == 10 and gsp.spin_cost() == 8, "Bát Quái La Bàn: −20% giá quay (10 → 8)")
	check(gsp.qi_need() == 2, "Khí vận mặc định 2")
	gsp.shop.grant("luyen_hu_dinh")
	check(gsp.qi_need() == 1, "Luyện Hư Đỉnh: khí vận 1")
	var w0: Dictionary = gsp.sym_weights()
	gsp.shop.active.append({"id": "nhat_mon_phu", "sect": "kiem", "dur": "spins", "left": 3})
	gsp.shop.grant("tu_khi_phu")
	var w1: Dictionary = gsp.sym_weights()
	check(w1.kiem == w0.kiem * 2 and w1.the == w0.the and w1.tap == w0.tap / 2, "Nhất Môn Phù ×2 môn đó, Tụ Khí Phù −50% Tạp khí")
	gsp.stones = 999
	gsp.spin()
	check(gsp.shop.active.filter(func(a): return a.id == "tu_khi_phu")[0].left == 2, "Chiêu mộ trừ lượt bùa bàn quay")
	var gtr = Game.new(82)
	gtr.shop.grant("tu_linh_tran")
	gtr.wave = 1
	var st_tr: int = gtr.stones
	gtr.finish_wave("win")
	check(gtr.stones == st_tr + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 1 + 3 and gtr.phase == "prep", "Tụ Linh Trận +3 thưởng đợt; không còn màn chọn cổ vật")
	var gsb = Game.new(83, {"start_relic": 1})
	check(gsb.shop.relics.owned.size() == 1 and Shop.item(gsb.shop.relics.owned[0]).tier == 1, "Trấn Sơn Chi Bảo: vào ván có 1 cổ vật Linh khí")
	var ghp = Game.new(84)
	ghp.wave = 2
	var slots_before := JSON.stringify(ghp.shop.slots)
	ghp.finish_wave("win")
	check(JSON.stringify(ghp.shop.slots) != slots_before, "Sang đợt mới cửa hàng đổi hàng")
	var gna = Game.new(5)
	var gnb = Game.new(5)
	gnb.stones = 999
	gnb.shop.slots = [{"id": "de_tu_luyen_khi", "sect": "kiem", "sold": false}]
	gnb.shop.buy(gnb, 0)
	gna.stones = 999
	gna.spin()
	gnb.spin()
	check(JSON.stringify(gna.steps[0].grid) == JSON.stringify(gnb.steps[0].grid), "Mua đệ tử ở cửa hàng không làm lệch bàn quay")
	var gbt = Game.new(86)
	gbt.stones = 50
	gbt.begin_battle()
	check(not gbt.shop.refresh(gbt) and gbt.stones == 50, "Không làm mới hàng ngoài pha chuẩn bị")
	var snm = Shop.new(87)
	for k in VK.SECT_KEYS:
		if k != "loi":
			snm.active.append({"id": "nhat_mon_phu", "sect": k, "dur": "spins", "left": 3})
	var nm_ok := true
	for i in 80:
		snm.restock()
		for x in snm.slots:
			if x.id == "nhat_mon_phu" and x.sect != "loi":
				nm_ok = false
	snm.active.append({"id": "nhat_mon_phu", "sect": "loi", "dur": "spins", "left": 3})
	for i in 80:
		snm.restock()
		if snm.slots.any(func(x): return x.id == "nhat_mon_phu"):
			nm_ok = false
	check(nm_ok, "Nhất Môn Phù không bày bán lại cho môn đang hiệu lực")

	# Giá gốc, không nhân theo đợt; cổ vật chịu thuế sưu tầm
	var spk = Shop.new(300)
	spk.slots = [{"id": "hoi_linh_dan", "sect": "", "sold": false, "free": false}]
	spk.wave = 25
	check(spk.price(0) == 3, "Giá đan = giá gốc ở mọi đợt")
	spk.refreshes = 0
	check(spk.refresh_cost() == Shop.REFRESH_BASE, "Giá làm mới gốc")
	spk.merch = [{"id": "huyen_thiet_lenh", "sect": "", "sold": false, "free": false}]
	check(spk.price(0, "merch") == 10, "Cổ vật giá gốc khi chưa có cổ vật nào")
	spk.relics.add("kiem_y_phu")
	spk.relics.add("loi_an")
	check(spk.price(0, "merch") == roundi(10 * (1.0 + Shop.RELIC_TAX * 2)), "Thuế sưu tầm: +RELIC_TAX mỗi cổ vật đang có")
	check(spk.price(0) == 3, "Đan không chịu thuế sưu tầm")
	var old_tax: float = Shop.RELIC_TAX
	Shop.RELIC_TAX = 0.0
	check(spk.price(0, "merch") == 10, "RELIC_TAX = 0: tắt thuế")
	Shop.RELIC_TAX = old_tax
	var gsell = Game.new(301, {"sell_pill": true})
	gsell.wave = 20
	gsell.shop.bag = [{"id": "tay_tuy_dan"}]
	var st_sell: int = gsell.stones
	check(gsell.shop.sell_pill(gsell, 0) and gsell.stones == st_sell + 5 / 2, "Bán đan: nửa giá gốc")

	# Bot: có mua cổ vật ở thương nhân trong một ván
	var bought_any := false
	for s in [11, 12, 13]:
		var gb = Bot.play(s, {})
		if gb.shop.relics.owned.size() > 0:
			bought_any = true
	check(bought_any, "Bot mua được cổ vật ở thương nhân")
	var gres = Game.new(308)
	for _i in 3:
		gres.units.append(gres.make_unit("kiem"))
	gres.wave = Shop.MERCHANT_EVERY - 1
	check(Bot._reserve(gres) > 0, "Bot để dành tiền khi đợt kế có thương nhân")
	gres.wave = Shop.MERCHANT_EVERY
	check(Bot._reserve(gres) == 0, "Không để dành khi đợt kế không có thương nhân")

	print("== Hợp thành & cảnh giới")
	var h = Game.new(11)
	var a = h.make_unit("kiem")
	var b = h.make_unit("kiem")
	var c = h.make_unit("the")
	h.units.append_array([a, b, c])
	var hx = Game.new(11)
	var xa = hx.make_unit("kiem")
	var xc = hx.make_unit("the")
	xa.skills = {"kiem.a": 1}
	xc.skills = {"the.b": 1}
	hx.units.append_array([xa, xc])
	check(hx.merge_preview(xa.id, xc.id).is_empty(), "Xem trước: khác môn không có kết quả")
	check(not hx.merge(xa.id, xc.id) and xa.pts == 1 and hx.get_unit(xc.id) != null, "Khác môn không hợp được (luật 2026-12-11)")
	var hp1: float = h.u_max_hp(a)
	check(h.merge(a.id, b.id) and a.pts == 2 and h.get_unit(b.id) == null, "Hợp thành: cộng tu vi, người kia biến mất")
	check(a.realm == 0 and Game.realm_name(a) == "Luyện Khí tầng 2", "Hợp 1 lần: vẫn Luyện Khí, lên tầng 2")
	check(h.u_max_hp(a) > hp1 * 1.2, "Chỉ số tăng theo tu vi")
	for i in 3:
		var x = h.make_unit("kiem")
		h.units.append(x)
		h.merge(a.id, x.id)
	check(a.pts == 5 and a.realm == 0 and Game.bottleneck(a), "Hợp 4 lần: tu vi 5, Luyện Khí Viên Mãn (chưa đột phá)")
	var x5 = h.make_unit("kiem")
	h.units.append(x5)
	check(not h.merge(a.id, x5.id) and h.breakthrough(a) and a.realm == 1 and a.choice.size() == 3, "Viên Mãn chặn hợp; đột phá → Trúc Cơ, có bảng chọn 3 bị động đang chờ (không tự nhận)")
	var d = h.make_unit("kiem")
	d.pts = 5
	h.units.append(d)
	h.merge(a.id, d.id)
	check(a.pts == 10 and a.realm == 1 and h.breakthrough(a) and a.realm == 2, "Thêm 5 tu vi (10) → Trúc Cơ Viên Mãn, đột phá → Kết Đan")
	var lk1 = h.make_unit("loi")
	var lk2 = h.make_unit("loi")
	lk1.skills = {"loi.a": 1}
	lk2.skills = {"loi.b": 1}
	h.units.append_array([lk1, lk2])
	check(lk1.realm == 0 and lk1.skills.size() == 1, "Luyện Khí có sẵn 1 bị động")
	var gd = Game.new(15)
	var seen_dan := {}
	for i in 60:
		for k in gd.make_unit("dan").skills:
			seen_dan[k] = true
	check(seen_dan.size() == 3 and seen_dan.has("dan.a") and seen_dan.has("dan.doc_dan") and seen_dan.has("dan.bo_de"), "Đan sư mới rút 1 trong 3 bị động Luyện Khí (không còn cố định Hồi Xuân Đan)")
	h.merge(lk1.id, lk2.id)
	check(lk1.realm == 0 and lk1.skills.get("loi.a", 0) == 1 and lk1.skills.get("loi.b", 0) == 1, "Luyện Khí thừa kế bị động khi hợp thành (bị động không trùng giữ cấp)")

	print("== Xem trước hợp thành")
	var pv = Game.new(12)
	var p1 = pv.make_unit("kiem")
	var p2 = pv.make_unit("kiem")
	var p3 = pv.make_unit("the")
	p1.skills = {"kiem.a": 1}
	p2.skills = {"kiem.a": 1, "kiem.b": 1} # trùng kiem.a → giữ nguyên (không còn cấp); kiem.b học mới
	p3.skills = {"the.a": 1}
	p2.pts = 4
	p2.pos = 3.0
	pv.units.append_array([p1, p2, p3])
	var pre_x: Dictionary = pv.merge_preview(p1.id, p3.id)
	check(pre_x.is_empty() and Game.merge_preview_lines(pre_x).is_empty(), "Xem trước: khác môn không hợp được → rỗng")
	var pre: Dictionary = pv.merge_preview(p1.id, p2.id)
	check(pre.pts_from == 1 and pre.pts_to == 5 and pre.pct_to == int(round(Game.PTS_BONUS * 4 * 100)) and pre.left == 0 and pre.vien_man, "Xem trước: tu vi 1→5, +4 × PTS_BONUS, tới Viên Mãn")
	check(pre.learned == [["kiem.b", 1]] and not pre.has("leveled") and pre.d_atk == 0 and pre.move_to_field, "Xem trước: học 1 bị động, không bị động nào lên cấp, đứng vào chỗ trên sân")
	check(not Game.merge_preview_lines(pre).any(func(l): return String(l).contains("Lv")), "Xem trước: không còn dòng 'Lv'")
	check(not "\n".join(Game.merge_preview_lines(pre_x)).contains("không thừa kế"), "Không còn dòng 'không thừa kế bị động'")
	check(p1.pts == 1 and pv.get_unit(p2.id) != null and not pv.first_merge_used, "Xem trước không đổi trạng thái")
	pv.merge(p1.id, p2.id)
	check(p1.pts == pre.pts_to and p1.realm == pre.realm_to and is_equal_approx(p1.pos, 3.0), "Xem trước khớp kết quả hợp thật")
	var p4 = pv.make_unit("kiem")
	pv.units.append(p4)
	var pre2: Dictionary = pv.merge_preview(p1.id, p4.id)
	check(pre2.is_empty() and Game.merge_preview_lines(pre).has("Luyện Khí Viên Mãn · cần Trúc Cơ Đan để đột phá"), "Xem trước báo Viên Mãn cần Trúc Cơ Đan; người Viên Mãn không nhận hợp")
	var g6 = Game.new(21)
	g6.wave = 1
	var bt6 = g6.begin_battle()
	bt6.run_to_end()
	check(bt6.vfx.any(func(v): return String(v.kind).begins_with("tk_")), "Đệ tử Luyện Khí đã thi triển tuyệt kĩ trong trận")

	print("== Cấp kĩ năng")
	var gsk = Game.new(31)
	var one_passive := true
	for sk in VK.SECT_KEYS:
		for i in 8:
			var nu = gsk.make_unit(sk)
			if nu.skills.size() != 1 or int(nu.skills.values()[0]) != 1 or not String(nu.skills.keys()[0]).begins_with(sk + "."):
				one_passive = false
	check(one_passive, "Đệ tử mới: đúng 1 bị động môn mình, cấp 1")
	check(VK.pool("dan", "luyen_khi").has(gsk.make_unit("dan").skills.keys()[0]), "Đan sư mới có 1 bị động Luyện Khí của Đan")
	# cùng môn: kĩ năng không còn cấp — bị động trùng giữ nguyên; chỉ người bị hợp có → học
	var sa = gsk.make_unit("the")
	var sb = gsk.make_unit("the")
	sa.skills = {"the.a": 1, "loi.a": 1}
	sb.skills = {"the.a": 1, "the.b": 1}
	gsk.units.append_array([sa, sb])
	gsk.merge(sa.id, sb.id)
	check(sa.skills == {"the.a": 1, "loi.a": 1, "the.b": 1}, "Cùng môn: trùng giữ nguyên (không lên cấp), học bị động người bị hợp")
	# khác môn (game chặn; nhánh merged_skills giữ cho Song Truyền — kiểm tra hàm thuần): học bị động đứng trước trong kho mà chưa có
	var ca = gsk.make_unit("the")
	ca.skills = {"the.a": 1}
	var cd1 = gsk.make_unit("loi")
	cd1.skills = {"loi.a": 1, "loi.b": 1}
	gsk.units.append_array([ca, cd1])
	ca.skills = Game.merged_skills(ca, cd1)
	check(ca.sect == "the" and ca.skills == {"the.a": 1, "loi.a": 1}, "Khác môn: học Định Thân Phù Lv1 (hòa cấp → a), giữ môn Thể")
	var cd2 = gsk.make_unit("loi")
	cd2.skills = {"loi.a": 1}
	gsk.units.append(cd2)
	ca.skills = Game.merged_skills(ca, cd2)
	check(ca.skills == {"the.a": 1, "loi.a": 1}, "Khác môn lần 2 cùng loại đã có → không học gì thêm, không lên cấp")
	var cd3 = gsk.make_unit("kiem")
	cd3.skills = {"kiem.a": 1, "kiem.b": 2}
	gsk.units.append(cd3)
	ca.skills = Game.merged_skills(ca, cd3)
	check(ca.skills.get("kiem.a", 0) == 1 and not ca.skills.has("kiem.b"), "Khác môn: học bị động đứng trước trong kho của người bị hợp")
	# công thức chỉ số
	var st_t = gsk.make_unit("the")
	st_t.skills = {"the.a": 2}
	st_t.pts = 3
	check(is_equal_approx(gsk.u_max_hp(st_t), float(VK.SECT.the.hp) * gsk.pts_mult(st_t)), "Máu = máu môn × hệ số tu vi (bị động không cộng máu phẳng)")
	var st_k = gsk.make_unit("kiem")
	st_k.skills = {"kiem.a": 1}
	st_k.pts = 2
	check(is_equal_approx(gsk.u_dmg(st_k), VK.SECT.kiem.dmg * gsk.pts_mult(st_k)), "Công = công môn × hệ số tu vi (bị động không cộng công phẳng)")
	st_k.skills = {"kiem.doc_co": 1, "loi.tu_tieu": 1, "dan.b": 1}
	check(Game.skill_bonus(st_k, "aspd_pct") == 5 * 3 and Game.skill_bonus(st_k, "heal") == 0, "Bị động kế thừa từ môn khác không cộng chỉ số; bị động môn mình cộng × bậc 3 (Luyện Khí)")
	st_k.skills = {"kiem.a": 1}
	check(is_equal_approx(gsk.u_aspd(st_k), VK.SECT.kiem.aspd) and is_equal_approx(gsk.u_range(st_k), VK.SECT.kiem.range), "Có tốc đánh và tầm đánh")
	var st_d = gsk.make_unit("dan")
	st_d.skills = {"dan.a": 1}
	check(is_equal_approx(gsk.u_heal(st_d), (VK.DAN_HEAL_BASE + 12.0) * VK.DAN_HEAL_MULT) and is_equal_approx(gsk.u_max_hp(st_d), float(VK.SECT.dan.hp)), "Hồi Xuân Đan Luyện Khí: hồi (4×3) × 70%, máu không cộng")
	# bị động kế thừa từ môn khác: có hiệu ứng, không cộng chỉ số (luật 2026-12-05)
	var ft = gsk.make_unit("the")
	ft.skills = {"loi.a": 3}
	check(Passives.effects(ft).size() == 1 and Passives.effects(ft)[0].type == "slow_override" and is_equal_approx(gsk.u_max_hp(ft), VK.SECT.the.hp * gsk.pts_mult(ft)), "Thể tu có Định Thân Phù Lv3 (kế thừa): có hiệu ứng, không cộng máu")
	var fl = gsk.make_unit("loi")
	fl.skills = {"loi.a": 3, "the.a": 3}
	check(Passives.effects(fl).size() == 2, "Lôi phù sư có hiệu ứng cả bị động môn mình lẫn bị động kế thừa")
	# Trúc Cơ: thêm bị động môn mình còn thiếu ở cấp 1
	var gt = Game.new(33)
	var tcu = gt.make_unit("kiem")
	tcu.skills = {"kiem.a": 3, "the.a": 1}
	tcu.pts = 4
	var tcd = gt.make_unit("kiem") # cùng môn (chỉ hợp cùng môn); bị động loi.b chỉ người bị hợp có → học Lv1
	tcd.skills = {"loi.b": 1}
	gt.units.append_array([tcu, tcd])
	gt.merge(tcu.id, tcd.id)
	gt.breakthrough(tcu) # tu vi 5 = Viên Mãn → đột phá Trúc Cơ (như dùng Trúc Cơ Đan)
	check(tcu.realm == 1 and tcu.skills == {"kiem.a": 3, "the.a": 1, "loi.b": 1} and tcu.choice.size() == 3, "Trúc Cơ: không tự nhận bị động, có bảng chọn 3 skill")

	print("== Tối đa 5 bị động: giữ hoặc thay")
	check(Game.MAX_PASSIVES == 5, "Trần bị động là 5")
	var gcap = Game.new(34)
	gcap.units.clear()
	var cap5 = gcap.make_unit("kiem")
	cap5.skills = {"kiem.a": 1, "kiem.b": 1, "the.a": 1, "loi.a": 1, "dan.a": 1}
	var cap5d = gcap.make_unit("kiem")
	cap5d.skills = {"kiem.doc_co": 1, "kiem.a": 1, "kiem.b": 1} # trùng kiem.a, kiem.b → giữ nguyên
	gcap.units.append_array([cap5, cap5d])
	var cappre: Dictionary = gcap.merge_preview(cap5.id, cap5d.id)
	check(cappre.over == [["kiem.doc_co", 1]] and cappre.learned.is_empty(), "Xem trước: đủ 5 → bị động mới vào hàng chờ, không tự học")
	check(Game.merge_preview_lines(cappre).any(func(l): return l.begins_with("Đủ 5 bị động")), "Xem trước có dòng báo đủ 5 bị động")
	gcap.merge(cap5.id, cap5d.id)
	check(cap5.skills.size() == 5 and cap5.skills["kiem.a"] == 1 and cap5.skills["kiem.b"] == 1, "Bị động đang có giữ nguyên khi hợp cùng môn (không còn cấp)")
	check(cap5.swap == [["kiem.doc_co", 1]] and gcap.pending_choice_ids() == [cap5.id], "Bị động mới chờ quyết; chưa quyết thì còn bảng chọn")
	check(gcap.resolve_swap(cap5.id, "") and cap5.swap.is_empty() and not cap5.skills.has("kiem.doc_co") and cap5.skills.size() == 5, "Giữ bị động hiện có: bỏ bị động mới")
	cap5.swap = [["kiem.doc_co", 1]]
	check(not gcap.resolve_swap(cap5.id, "hanh.kim"), "Không thay được bị động không có")
	check(gcap.resolve_swap(cap5.id, "the.a") and not cap5.skills.has("the.a") and cap5.skills["kiem.doc_co"] == 1 and cap5.skills.size() == 5, "Thay: bỏ Bất Hoại Thể, học Độc Cô")

	var cap4 = gcap.make_unit("the")
	cap4.skills = {"the.a": 1, "the.b": 1, "loi.a": 1, "dan.a": 1}
	var cap4d = gcap.make_unit("the")
	cap4d.skills = {"the.thiet_bo": 1, "kiem.b": 1}
	gcap.units.append_array([cap4, cap4d])
	gcap.merge(cap4.id, cap4d.id)
	check(cap4.skills.size() == 5 and cap4.skills.has("the.thiet_bo") and cap4.swap == [["kiem.b", 1]], "Còn 1 chỗ: học bị động đầu, bị động sau vào hàng chờ")
	var tcap5 = gcap.make_unit("loi")
	tcap5.skills = {"loi.a": 1, "loi.b": 1, "loi.tu_tieu": 1, "the.a": 1, "kiem.a": 1}
	tcap5.choice = ["loi.oanh_dinh", "loi.dan_loi"]
	gcap.units.append(tcap5)
	gcap.choose_passive(tcap5.id, "loi.oanh_dinh")
	check(tcap5.choice.is_empty() and tcap5.swap == [["loi.oanh_dinh", 1]] and tcap5.skills.size() == 5, "Trúc Cơ khi đủ 5: bị động chọn được vào hàng chờ giữ/thay")
	gcap.auto_choose_all()
	check(tcap5.swap.is_empty() and not tcap5.skills.has("loi.oanh_dinh") and cap4.swap.is_empty() and not cap4.skills.has("kiem.b"), "Bot: giữ nguyên bị động đang có")
	var gcapbot = Bot.play(5, {})
	check(gcapbot.units.all(func(u): return u.skills.size() <= Game.MAX_PASSIVES), "Bot chơi cả ván: không đệ tử nào quá 5 bị động")

	print("== Tông Môn Chiêu Mộ")
	var g2 = Game.new(9)
	g2.stones = 1
	g2.spin()
	check(g2.stones == 1 and g2.grid.is_empty(), "Thiếu linh thạch không chiêu mộ")
	var g5 = Game.new(13)
	var st5: int = g5.stones
	check(not g5.has_method("chuyen_linh_can"), "Không còn Chuyển linh căn")
	print("== Máu và khiên theo cây")
	var gk = Game.new(16)
	gk.units[0].skills = {"the.b": 1} # Kim Chung Tráo
	var bk = gk.begin_battle()
	check(not bk.units[0].has("sh") and not bk.units[0].has("dr") and not bk.units[0].has("armor"), "Không lá chắn, không giảm %, không thủ")
	var hp_k: float = bk.units[0].hp
	bk.hit({"tone": "dat", "is_unit": false}, bk.units[0], 8.0)
	check(is_equal_approx(hp_k - bk.units[0].hp, 8.0), "Nhận đủ sát thương (không còn thủ)")
	var gh = Game.new(17)
	var dn = gh.recruit("dan")
	dn.skills = {"dan.a": 1, "dan.b": 3}
	var k2 = gh.recruit("kiem")
	var k3 = gh.recruit("kiem")
	var k4 = gh.recruit("kiem")
	for kk in gh.units:
		if kk != dn:
			kk.skills = {} # bị động Lv1 giờ đã có hiệu ứng (vd hồi máu) → bỏ để chỉ đếm hồi của Đan sư
	var bh = gh.begin_battle()
	for x in bh.units:
		if x.sect != "dan":
			x.hp = x.max_hp * 0.5
	bh.step()
	var healed := 0
	for x in bh.units:
		if x.sect != "dan" and x.hp > x.max_hp * 0.5 + 0.01:
			healed += 1
	check(healed == 2, "Hộ Tâm Đan Lv3: một lần hồi cho 2 người")
	check(bk.units[0].shield == 0.0, "Không mặc định thêm khiên")
	var protected_game := Game.new(16, {"start_shield":true})
	var protected_unit = Battle.new(protected_game).units[0]
	check(is_equal_approx(protected_unit.shield,protected_unit.max_hp*0.05), "Tông Môn Hộ Thể thêm khiên 5%")
	var gcc = Game.new(14, {"starter_quality": true})
	check(int(gcc.units[0].q) == 1, "Thiên Phú: Thể tu khởi đầu đạt Nội môn (khi bật STARTER_UNIT)")
	check(not g5.has_method("boi_linh_mach") and g5.stones == st5, "Không còn Bồi linh mạch")
	check(Game.new(18).veins == 10, "Máu khởi đầu 10")
	check(g5.qi_need() == 2, "Khí vận cần 2 lần trượt")
	g5.shop.grant("luyen_hu_dinh")
	check(g5.qi_need() == 1, "Luyện Hư Đỉnh: Khí vận chỉ cần 1 lần trượt")
	var cascade_ok := true
	var cap_ok := true
	for sd in range(1, 301):
		var gc = Game.new(sd)
		gc.stones = 999
		for k in 12:
			gc.spin()
			if gc.steps.size() > 3:
				cap_ok = false
			for si in gc.steps.size() - 1:
				var st: Dictionary = gc.steps[si]
				var nx: Array = gc.steps[si + 1].grid
				# rơi theo từng cột: ô còn lại giữ thứ tự và dồn xuống đáy cột, ô mới ở trên
				for cc in 3:
					var surv := []
					for r in 3:
						if not st.cells.has(r * 3 + cc):
							surv.append(st.grid[r * 3 + cc])
					var nnew: int = 3 - surv.size()
					for j in surv.size():
						var at: int = (nnew + j) * 3 + cc
						if nx[at] != surv[j]:
							cascade_ok = false
	check(cascade_ok, "Rơi theo cột: ô còn lại dồn xuống đúng thứ tự, ô mới ở trên")
	check(cap_ok, "Tối đa 2 lần combo mỗi lần chiêu mộ")
	# 8 đường: hàng, cột, chéo đều chiêu mộ; mỗi đường một đệ tử
	var gl = Game.new(5)
	check(gl.line_hits(["kiem", "the", "loi", "kiem", "dan", "the", "kiem", "loi", "dan"]) == [3], "Cột trái toàn Kiếm → trúng đường cột 0")
	check(gl.line_hits(["loi", "the", "kiem", "dan", "loi", "the", "kiem", "dan", "loi"]) == [6], "Chéo chính toàn Lôi → trúng đường chéo")
	check(gl.line_hits(["kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem"]).size() == Game.LINES.size(), "Bàn toàn Kiếm → trúng mọi đường")
	# Tây–Tây Nam–Nam (ô 3, 6, 7) liền nhau trên vòng → trúng cung tròn quanh ô góc 6
	check(gl.line_hits(["the", "the", "loi", "kiem", "loi", "tap", "kiem", "kiem", "tap"]) == [10], "Ba cung liền quanh ô góc (Tây–Tây Nam–Nam) → trúng")
	check(Game.LINES[10][1] == 6, "Cung tròn quanh ô góc: phần tử giữa là ô góc")
	check(gl.line_hits(["tap", "tap", "tap", "the", "kiem", "loi", "dan", "the", "kiem"]).is_empty(), "Tạp khí không bao giờ trúng")
	check(Game.line_cells([0, 3]) == [0, 1, 2, 3, 6], "Ô của hàng trên + cột trái (ô góc tính một lần)")
	print("== Vòng Bát Quái: trung cung có thể ra Tạp khí, tất định theo seed")
	var center_tap := false
	var twin_ok := true
	for sd in range(1, 401):
		var gb = Game.new(7000 + sd)
		gb.stones = 999
		for k in 6:
			gb.spin()
			for st in gb.steps:
				if st.grid[Game.CENTER] == "tap":
					center_tap = true
			if gb.can_reroll(Game.CENTER):
				gb.reroll_cell(Game.CENTER)
		if sd <= 40: # cùng seed, cùng thao tác → cùng bàn, cùng đệ tử
			var twin = Game.new(7000 + sd)
			twin.stones = 999
			for k in 6:
				twin.spin()
				if twin.can_reroll(Game.CENTER):
					twin.reroll_cell(Game.CENTER)
			var sig := func(x): return [x.grid, x.units.map(func(u): return [u.sect, u.q, u.tk, u.skills.keys(), u.roll])]
			twin_ok = twin_ok and sig.call(twin) == sig.call(gb)
	check(center_tap, "Trung cung có thể ra Tạp khí như các cung khác")
	check(twin_ok, "Cùng seed ra cùng bàn và cùng đệ tử")
	print("== Chiêu mộ: mỗi đường trúng 1 đệ tử")
	var gj = Game.new(60)
	var uj = gj.recruit("kiem", Game.TRUC_CO_PTS)
	check(uj.realm == 0 and Game.bottleneck(uj), "Chiêu mộ tu vi 5: Luyện Khí Viên Mãn, chưa tự đột phá")
	check(gj.breakthrough(uj) and uj.realm == 1 and uj.choice.size() == 3 and uj.skills.size() == 1, "Đột phá Trúc Cơ: có bảng chọn 3 bị động, không tự cấp thêm skill")
	var uk = gj.recruit("loi", Game.KET_DAN_PTS)
	check(gj.breakthrough(uk) and gj.breakthrough(uk) and uk.realm == 2 and gj.stats.ket_dan.size() == 1, "Đệ tử Kết Đan tính vào thống kê Kết Đan")
	var per_line_ok := true
	var multi_seen := false
	for k in 300:
		var gm = Game.new(1000 + k)
		gm.units.clear()
		gm.stones = 999
		gm.spin()
		var n_hits := 0
		var per_sect := {}
		for st in gm.steps:
			if st.recruits.size() != st.hits.size() or st.recruit_ids.size() != st.hits.size():
				per_line_ok = false
			for li in st.hits:
				var s: String = st.grid[Game.LINES[li][0]]
				per_sect[s] = int(per_sect.get(s, 0)) + 1
			n_hits += st.hits.size()
		if gm.units.size() != n_hits or gm.units.any(func(x): return int(x.pts) != 1):
			per_line_ok = false
		for s in per_sect:
			if int(per_sect[s]) >= 2:
				multi_seen = true
			if gm.units.filter(func(x): return x.sect == s).size() != int(per_sect[s]):
				per_line_ok = false
	check(per_line_ok, "Mỗi đường trúng (kể cả combo) ra đúng 1 đệ tử (tu vi 1) của môn đó")
	check(multi_seen, "Trong 300 lần quay có môn trúng ≥2 đường (→ ≥2 đệ tử)")

	print("== Một sơn môn")
	var g3 = Game.new(3)
	g3.wave = 3
	var b3 = g3.begin_battle()
	var n3: int = VK.group_count(["ho", 4], 3) + VK.group_count(["lang", 2], 3)
	check(b3.q.size() == n3 and n3 == 8, "Đợt 3 gộp 4 Phong hồ + 2 Yêu lang (× số yêu đợt 3 = 5 + 3)")
	var t0: Array = b3.q.filter(func(s): return s.t == 0.0)
	check(t0.size() == Battle.SPAWN_PACK and t0.all(func(s): return s.type == "lang"),
		"Đầu trận nhóm mở màn (Yêu lang, chủ lực) thả một bầy %d con cùng lúc; Phong hồ (nhanh) chờ" % Battle.SPAWN_PACK)
	test_spawn_roles()
	check(b3.units.size() == 1 and is_equal_approx(b3.units[0].pos, 5.0) and b3.units[0].row == 1, "Trận dùng vị trí & hàng của đệ tử")

	print("== Pha ra trận")
	check(VK.group_phase(["lang", 3]) == 0 and VK.group_phase(["lang", 3, 1]) == 1, "group_phase: mặc định 0, phần tử thứ 3 là pha")
	var dup_ok := true
	var ph_ok := true
	for w in VK.WAVES:
		var seen := {}
		var has0 := false
		for grp in w:
			var k := "%s|%d" % [grp[0], VK.group_phase(grp)]
			dup_ok = dup_ok and not seen.has(k)
			seen[k] = true
			has0 = has0 or VK.group_phase(grp) == 0
			ph_ok = ph_ok and VK.group_phase(grp) in [0, 1]
		ph_ok = ph_ok and has0
	check(dup_ok, "Không đợt nào có hai nhóm cùng loại + pha")
	check(ph_ok, "Pha chỉ 0/1 và đợt nào cũng có nhóm pha 0")
	var g_ph = Game.new(3)
	g_ph.wave = 6 # lang 5 (pha 0) → nha 2 (pha 1)
	var bp = g_ph.begin_battle()
	var ph0: Array = bp.q.filter(func(s): return s.type == "lang")
	var ph1: Array = bp.q.filter(func(s): return s.type == "nha")
	var ph_last0: float = ph0.map(func(s): return s.t).max()
	var ph_first1: float = ph1.map(func(s): return s.t).min()
	check(ph1.size() > 0 and is_equal_approx(ph_first1, ph_last0 + Battle.PHASE_GAP), "Nhóm pha 1 ra sau con cuối pha 0 đúng PHASE_GAP (%.1f → %.1f)" % [ph_last0, ph_first1])
	var g_ph10 = Game.new(3)
	g_ph10.wave = 10
	var b_ph10 = g_ph10.begin_battle()
	var boss_t: float = b_ph10.q.filter(func(s): return s.type == "lang_vuong")[0].t
	var ho_t: float = b_ph10.q.filter(func(s): return s.type == "ho").map(func(s): return s.t).min()
	var boss_exp: float = Battle.ROLE_DELAY.boss - Battle.ROLE_DELAY.chu_luc # pha 0 mở màn bằng Yêu lang (chủ lực)
	check(is_equal_approx(boss_t, boss_exp) and ho_t > boss_t, "Đợt boss: boss ra theo nhịp vai trò (%.1f s), hộ vệ pha 1 ra sau" % boss_exp)

	print("== Yêu triều cảm ứng")
	var g_surge = Game.new(5)
	check(is_equal_approx(g_surge.surge, 1.0), "Bắt đầu ván ×1")
	g_surge.update_surge("win", 0.9)
	check(is_equal_approx(g_surge.surge, 1.0 + Game.SURGE_STEP), "Thắng dễ: tăng một nấc")
	g_surge.update_surge("win", 0.5)
	check(is_equal_approx(g_surge.surge, 1.0 + Game.SURGE_STEP), "Thắng vừa: giữ nguyên")
	g_surge.update_surge("win", 0.1)
	check(is_equal_approx(g_surge.surge, 1.0), "Thắng sát: giảm một nấc")
	g_surge.update_surge("lose", -1.0)
	check(is_equal_approx(g_surge.surge, maxf(Game.SURGE_MIN, 1.0 - 2.0 * Game.SURGE_STEP)), "Thua: giảm hai nấc (kẹp SURGE_MIN)")
	for k in 10:
		g_surge.update_surge("lose", -1.0)
	check(is_equal_approx(g_surge.surge, Game.SURGE_MIN), "Kẹp dưới SURGE_MIN")
	for k in 30:
		g_surge.update_surge("win", 1.0)
	check(is_equal_approx(g_surge.surge, Game.SURGE_MAX), "Kẹp trên SURGE_MAX")
	g_surge.wave = 10
	var b_surge = g_surge.begin_battle()
	var n_l: int = VK.group_count(["lang", 3], 10, Game.SURGE_MAX) + VK.group_count(["ho", 3], 10, Game.SURGE_MAX)
	check(n_l > VK.group_count(["lang", 3], 10) + VK.group_count(["ho", 3], 10) and b_surge.q.size() == 1 + n_l, "Cảm ứng nhân số yêu thường, boss vẫn 1 con")
	check(is_equal_approx(Battle.enemy_stats("lang_vuong", 10, Game.SURGE_MAX).x, Battle.enemy_stats("lang_vuong", 10).x * Game.SURGE_MAX) and is_equal_approx(Battle.enemy_stats("lang", 10, Game.SURGE_MAX).x, Battle.enemy_stats("lang", 10).x), "Cảm ứng nhân máu boss, không nhân máu yêu thường")
	check(is_equal_approx(b_surge.team_hp_ratio(), 1.0), "Đầu trận đội đủ máu")

	print("== Cây kĩ năng")
	var mt = Meta.new("")
	mt.dao_van = 100
	check(not mt.can_unlock("kim.linh_kho"), "Chưa mở Tụ Bảo thì không mở Linh Khố")
	check(mt.unlock("kim.tu_bao") and mt.unlock("kim.linh_kho"), "Mở theo thứ tự")
	check(int(mt.mods().get("wave_reward_add", 0)) == 1, "Linh Khố: thưởng đợt +1 (thay giới hạn linh thạch không dùng tới)")
	check(not mt.can_unlock("kim.dai_dien"), "Đại Diễn cần Tam Tài hoặc Hoàn Khí")
	mt.unlock("tho.dia_mach")
	mt.unlock("moc.ngo_tinh")
	var g4 = Game.new(5, mt.mods())
	check(g4.stones == 51 and int(g4.mods.get("wave_reward_add", 0)) == 1, "Tụ Bảo + Linh Khố: 51 linh thạch, thưởng đợt +1")
	check(g4.veins == 11 and g4.vein_max == 11, "Địa Mạch: linh mạch 11")
	var m1 = g4.make_unit("loi")
	var m2 = g4.make_unit("loi")
	g4.units.append_array([m1, m2])
	var mpre: Dictionary = g4.merge_preview(m1.id, m2.id)
	g4.merge(m1.id, m2.id)
	check(m1.pts == 3 and mpre.pts_to == 3, "Ngộ Tính: lần hợp thành đầu +1 tu vi (xem trước tính cả thưởng)")
	mt.reset_tree()
	check(mt.owned.size() == 1 and mt.dao_van == 100, "Tẩy Tủy hoàn đủ Đạo Vận")

	print("== Thiên Phú khi vào ván không có đệ tử")
	var su_bak = Game.STARTER_UNIT
	Game.STARTER_UNIT = false
	var gcc0 = Game.new(31, {"starter_quality": true})
	var gcc1 = Game.new(31)
	check(int(gcc0.recruit("kiem").q) == 1 and int(gcc1.recruit("kiem").q) == 0, "Thiên Phú: đệ tử đầu tiên ít nhất là Nội môn")
	check(gcc0.rng.state == gcc1.rng.state and gcc0.q_rng.state == gcc1.q_rng.state, "Thiên Phú không làm lệch luồng ngẫu nhiên")
	check(int(gcc0.recruit("loi").q) == 0, "Thiên Phú chỉ áp cho đệ tử đầu tiên")
	var gcc2 = Game.new(31, {"starter_quality": true})
	check(int(gcc2.recruit("the", 1, null, 3).q) == 3 and int(gcc2.recruit("dan").q) == 0, "Thiên Phú: phẩm rút được cao hơn thì giữ, lượt vẫn tính là đã dùng")
	Game.STARTER_UNIT = su_bak

	print("== Cây kĩ năng: hoàn Đạo Vận khi cây đổi phiên bản")
	var rp := ProjectSettings.globalize_path("res://../output/test-refund-%d.json" % Time.get_ticks_usec())
	var c_tb := int(mt.nodes["kim.tu_bao"].cost)
	var c_lk := int(mt.nodes["kim.linh_kho"].cost)
	var c_dm := int(mt.nodes["moc.ngo_tinh"].cost)
	var fw := FileAccess.open(rp, FileAccess.WRITE)
	fw.store_string(JSON.stringify({"dao_van": 5,
		"owned": ["goc", "xoa.nut_cu", "kim.tu_bao", "kim.linh_kho", "moc.ngo_tinh"],
		"paid": {"xoa.nut_cu": 3, "kim.tu_bao": c_tb + 1, "kim.linh_kho": c_lk, "moc.ngo_tinh": c_dm}}))
	fw.close()
	var mr = Meta.new(rp)
	check(mr.dao_van == 5 + 3 + (c_tb + 1) + c_lk, "Hoàn: nút bị xoá, nút đổi giá (theo giá đã trả), nút mất điều kiện")
	check(mr.owned == ["goc", "moc.ngo_tinh"], "Hoàn: chỉ giữ nút còn hợp lệ")
	check(mr.refund_notes.size() == 3, "Hoàn: báo người chơi từng nút được hoàn")
	var mr2 = Meta.new(rp)
	check(mr2.refund_notes.is_empty() and mr2.dao_van == mr.dao_van, "Hoàn: hồ sơ đã lưu lại, không hoàn hai lần")
	fw = FileAccess.open(rp, FileAccess.WRITE)
	fw.store_string(JSON.stringify({"dao_van": 2, "owned": ["goc", "kim.tu_bao"]}))
	fw.close()
	var mr3 = Meta.new(rp)
	check(mr3.owned == ["goc", "kim.tu_bao"] and mr3.dao_van == 2 and mr3.refund_notes.is_empty(), "Hồ sơ cũ chưa có giá đã trả: giữ nguyên nút hợp lệ")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rp) + ".bak")

	print("== Cây kĩ năng: nút tài nguyên")
	var mm = Meta.new("")
	mm.dao_van = 100
	for id in ["kim.tu_bao", "tho.dia_mach", "moc.tang_kinh_mo_rong", "pt.lam_moi_re", "pt.tui_dan", "moc.song_tu"]:
		check(mm.unlock(id), "Mở được %s" % id)
	var gm = Game.new(6, mm.mods())
	check(gm.veins == 12 and gm.vein_max == 12, "Địa Mạch + Thanh Mộc Hộ Mạch: linh mạch 12")
	check(gm.units.size() == (1 if Game.STARTER_UNIT else 0), "Song Tu: không còn đệ tử khởi đầu thêm")
	check(gm.shop.bag.size() == 1 and gm.shop.bag[0].id == "tay_tuy_dan", "Song Tu: túi đan có sẵn 1 Tẩy Tủy Đan")
	var mk = Meta.new("")
	mk.dao_van = 100
	for id in ["kim.thien_co", "tc.tam_tai", "kim.dai_dien"]:
		check(mk.unlock(id), "Mở được %s" % id)
	var gdd = Game.new(7, mk.mods())
	check(gdd.spin_cost() == 8, "Đại Diễn: lần chiêu mộ đầu mỗi đợt −20% (10 → 8)")
	gdd.spin()
	check(gdd.spin_cost() == Game.SPIN_BASE + Game.SPIN_STEP, "Đại Diễn: lần quay sau trong đợt giá đủ")
	gdd.veins = 99
	gdd.finish_wave("lose")
	check(gdd.spin_cost() == 8, "Đại Diễn: sang đợt mới lại được giảm")

	print("== Vfx đòn đánh")
	var gvx = Game.new(91)
	gvx.units.clear()
	var dvx: Dictionary = gvx.recruit("dan", 1)
	dvx.pos = 4.5
	var bvx = gvx.begin_battle()
	var vx_seen_dan := false
	var vx_seen_claw := false
	var vx_dan_ok := true
	var vx_claw_ok := true
	for i in 400:
		bvx.step()
		for v in bvx.vfx:
			if v.kind == "dan":
				vx_seen_dan = true
				vx_dan_ok = vx_dan_ok and v.get("tone", "") == VK.sect_tone("dan")
			if v.kind == "claw":
				vx_seen_claw = true
				vx_claw_ok = vx_claw_ok and v.get("tone", "") == VK.enemy_tone("lang") # đợt 1: yêu lang
		if bvx.over != "":
			break
	check(vx_seen_dan and vx_dan_ok, "Đan sư đánh thường phát vfx 'dan' mang màu của Đan sư")
	check(vx_seen_claw and vx_claw_ok, "Yêu cào phát vfx 'claw' mang màu của yêu")

	print("== Tái lập")
	var r1 = Bot.play(42, {})
	var r2 = Bot.play(42, {})
	check(JSON.stringify(r1.stats) == JSON.stringify(r2.stats) and r1.veins == r2.veins and r1.wave == r2.wave, "Cùng seed cùng kết quả")

	# 400 ván bot trọn 30 đợt, chỉ in tỉ lệ thắng (không check) — trùng việc balance.gd và chiếm phần lớn thời gian chạy.
	# Mặc định bỏ qua; đặt VK_FULL=1 để chạy.
	if OS.get_environment("VK_FULL") == "1":
		print("== Bot đơn giản trên 200 seed")
		var wins := 0
		var merges := 0
		var tc := 0
		for s in range(1, 201):
			var r = Bot.play(s, {})
			if r.result == "win":
				wins += 1
			merges += r.stats.merges
			if r.units.any(func(u): return u.realm >= 1):
				tc += 1
		print("  cây trống — tỷ lệ thắng: ", wins / 200.0, " · hợp thành TB/ván: ", merges / 200.0, " · ván có Trúc Cơ: ", tc / 200.0)
		var full = Meta.new("")
		full.dao_van = 999
		var changed := true
		while changed:
			changed = false
			for n in full.tree.nodes:
				if full.unlock(n.id):
					changed = true
		var wins2 := 0
		for s in range(1, 201):
			if Bot.play(s, full.mods()).result == "win":
				wins2 += 1
		print("  cây đầy (%d nút) — tỷ lệ thắng: %s" % [full.owned.size(), wins2 / 200.0])

	print("== Rút lại 1 cung (1 lần mỗi đợt)")
	var spirit_game = Game.new(42, {"tu_linh": true, "preview_col": true, "swap_cell": true})
	spirit_game.stones = 9999
	var misses := 0
	for attempt in 80:
		spirit_game.spin()
		if spirit_game.steps[0].hits.is_empty():
			misses += 1
			if misses == 1:
				spirit_game.reroll_cell(0)
				spirit_game.finish_wave("win")
		check(spirit_game.spirit == misses, "Tụ Linh cộng dồn qua lượt trúng, Cải vận và đổi đợt")
		if spirit_game.spirit_ready():
			break
	check(misses == Game.SPIRIT_MAX and spirit_game.spin_cost() == 0, "Tụ Linh đầy miễn phí lượt kế")
	var paid_before: int = spirit_game.paid_spins
	spirit_game.stones = 0
	var forecast: String = spirit_game.preview_center()
	spirit_game.spin()
	check(spirit_game.steps[0].hits.has(1) and spirit_game.steps[0].grid[4] == forecast, "Tụ Linh chắc trúng hàng giữa, đúng Tiên Tri")
	check(spirit_game.spirit == 0 and spirit_game.paid_spins == paid_before and spirit_game.stones >= 0, "Tụ Linh dùng được khi hết đá, không đẩy giá")
	var saw_omen := false
	var saw_encounter := false
	for event_seed in range(1, 101):
		var marked = Game.new(event_seed, {"thien_co": true, "co_duyen": true})
		var plain = Game.new(event_seed, {"thien_co": true, "co_duyen": true})
		marked.omen_cell = 4
		plain.omen_cell = -1
		for run in [marked, plain]:
			run.miss = run.qi_need()
			run.stones = 99
			run.spin()
		check(marked.grid == plain.grid and marked.rng.state == plain.rng.state, "Thiên Cơ giữ kết quả bàn quay")
		var upgrades := 0
		for disciple in marked.units:
			var original = plain.get_unit(disciple.id)
			if disciple.q != original.q:
				upgrades += 1
				check(disciple.q == original.q + 1 and disciple.q <= 3 and disciple.id == marked.steps[0].omen_uid, "Thiên Cơ nâng đúng một phẩm ở bàn đầu")
		check(upgrades <= 1, "Thiên Cơ không nâng lặp qua combo")
		saw_omen = saw_omen or upgrades == 1
		if not marked.encounter.is_empty():
			var offer: Dictionary = marked.encounter
			var chosen_unit = marked.get_unit(offer.uid)
			var before_count: int = marked.units.size()
			check(offer.options[0] != offer.options[1] and not marked.choose_encounter(offer.uid, ""), "Cơ Duyên chỉ nhận một trong hai tuyệt kỹ khác nhau")
			check(marked.choose_encounter(offer.uid, offer.options[1]) and chosen_unit.tk == offer.options[1], "Cơ Duyên nhận đúng lựa chọn thứ hai")
			check(not marked.choose_encounter(offer.uid, offer.options[0]) and marked.units.size() == before_count, "Cơ Duyên không chọn lại, không nhân đôi người")
			saw_encounter = true
		if saw_omen and saw_encounter:
			break
	check(saw_omen and saw_encounter, "Có thể gặp cả Thiên Cơ và Cơ Duyên")
	var fate_results := {}
	for seed_id in range(1, 201):
		var fg = Game.new(seed_id, {"cai_menh": true})
		fg.stones = 99
		fg.spin()
		if fg.fate_power == 0:
			continue
		var candidates: Dictionary = fg.near_cells()
		check(fg.miss == 1 and not candidates.is_empty(), "Chỉ cấp linh lực khi trượt sát đường")
		var old_grid: Array = fg.grid.duplicate()
		var cost_before: int = fg.stones
		var state_before: int = fg.rng.state
		for ci in 9:
			if not candidates.has(ci):
				check(not fg.change_fate(ci), "Từ chối ô không thể khép đường")
		check(not fg.change_fate(-1) and fg.rng.state == state_before, "Ô sai không tiêu lượt hoặc RNG")
		var chosen: int = candidates.keys()[0]
		check(fg.change_fate(chosen), "Dùng linh lực")
		var first: Dictionary = fg.steps[0]
		var won: bool = not first.hits.is_empty()
		fate_results[won] = true
		check(won == candidates[chosen].has(first.grid[chosen]), "Đúng môn mới khép đường")
		old_grid[chosen] = first.grid[chosen]
		check(old_grid == first.grid, "Chỉ đổi một ô trước combo")
		check(fg.miss == 1 and fg.stats.spins == 1 and fg.rerolls_used == 0 and fg.stones >= cost_before, "Giữ Khí vận, lượt miễn phí và linh thạch")
		check(fg.fate_power == 0 and not fg.change_fate(chosen), "Không dùng linh lực hai lần")
		if fate_results.size() == 2:
			break
	check(fate_results.size() == 2, "Cải Mệnh có thể trúng hoặc trượt")
	var gr0 = Game.new(7)
	check(not gr0.can_reroll(), "Chưa chiêu mộ thì chưa rút lại cung được")
	check(not gr0.reroll_cell(0), "Chưa có bàn: reroll_cell không làm gì")
	gr0.stones = 99
	gr0.spin()
	var miss0: int = gr0.miss
	var spins0: int = gr0.stats.spins
	var rbefore: Array = gr0.grid.duplicate()
	var rub: int = gr0.units.size()
	check(gr0.can_reroll() and gr0.can_reroll(0) and gr0.can_reroll(Game.CENTER), "Có bàn rồi thì rút lại được, cả trung cung")
	check(not gr0.can_reroll(9) and not gr0.reroll_cell(-1), "Chỉ số cung ngoài 0–8 bị từ chối")
	check(gr0.reroll_cell(2), "Rút lại cung 2")
	var rgrid: Array = gr0.steps[0].grid
	var others_same := true
	for i in 9:
		if i != 2 and rgrid[i] != rbefore[i]:
			others_same = false
	check(others_same, "Rút lại cung: 8 cung kia giữ nguyên")
	check(rgrid[2] != rbefore[2], "Rút lại cung: ký hiệu mới khác ký hiệu cũ")
	var rnh := 0
	for s in gr0.steps:
		rnh += s.hits.size()
	check(gr0.units.size() - rub == rnh, "Rút lại cung: mỗi đường trúng chiêu mộ 1 đệ tử")
	check(gr0.miss == miss0 and gr0.stats.spins == spins0, "Rút lại cung không đổi Khí vận, không tính lần chiêu mộ")
	check(int(gr0.stats.rerolls) == 1 and gr0.rerolls_used == 1, "Đếm 1 lượt rút lại")
	check(not gr0.can_reroll() and not gr0.reroll_cell(0), "Đã dùng thì hết lượt trong đợt")
	# tất định: cùng seed + cùng thao tác → cùng kết quả
	var rr1 = Game.new(21)
	var rr2 = Game.new(21)
	for rrg in [rr1, rr2]:
		rrg.stones = 99
		rrg.spin()
		rrg.reroll_cell(5)
	check(rr1.steps[0].grid == rr2.steps[0].grid and rr1.grid == rr2.grid and rr1.units.size() == rr2.units.size(), "Rút lại cung tất định theo seed")
	# trung cung: nhiều seed, ký hiệu mới luôn đổi
	var c_ok := true
	for sd in range(1, 201):
		var gc = Game.new(7000 + sd)
		gc.stones = 99
		gc.spin()
		var oc: String = gc.grid[Game.CENTER]
		gc.reroll_cell(Game.CENTER)
		var nc: String = gc.steps[0].grid[Game.CENTER]
		if nc == oc:
			c_ok = false
	check(c_ok, "Rút lại trung cung: luôn ra ký hiệu khác")
	# đường trúng sau khi rút lại: dựng bàn thiếu 1 ô, rút tới khi trúng → có đệ tử của đường
	var line_ok := false
	for sd in range(1, 400):
		var rgl = Game.new(8000 + sd)
		rgl.grid = ["kiem", "kiem", "the", "dan", "loi", "the", "tap", "dan", "loi"]
		var rub2: int = rgl.units.size()
		rgl.reroll_cell(2)
		if rgl.steps[0].grid[2] == "kiem":
			line_ok = rgl.steps[0].hits.has(0) and rgl.units.size() > rub2 and rgl.units[rub2].sect == "kiem"
			break
	check(line_ok, "Rút lại cung ra đường trúng: chiêu mộ đệ tử của đường")
	var rbt = gr0.begin_battle()
	rbt.run_to_end()
	gr0.finish_wave(rbt.over)
	if gr0.phase == "prep":
		check(gr0.rerolls_used == 0, "Đợt mới: đặt lại số lượt rút lại")
		gr0.stones = 99
		gr0.spin()
		check(gr0.can_reroll(), "Sang đợt mới được rút lại tiếp")

	print("== Thống kê sát thương trong trận")
	var tkg1 = Game.new(77)
	tkg1.units[0].pts = 4
	tkg1.units[0].pos = 1.0
	var tkk1 = tkg1.make_unit("kiem")
	tkg1.units.append(tkk1)
	tkg1.place(tkk1.id, 2.0, 0.5)
	tkg1.wave = 1
	var tkb1 = tkg1.begin_battle()
	tkb1.run_to_end()
	var tk_lost := 0.0
	for e in tkb1.enemies:
		tk_lost += float(e.max_hp) - maxf(float(e.hp), 0.0)
	var tk_cred := 0.0
	for id in tkb1.dmg_by:
		tk_cred += float(tkb1.dmg_by[id])
	check(tk_lost > 0.0 and absf(tk_cred - tk_lost) < 0.01, "Tổng dmg_by = tổng máu yêu bị trừ (cắt ở 0): %.2f / %.2f" % [tk_cred, tk_lost])
	var tk_ids: Array = tkg1.on_field().map(func(u): return u.id)
	check(tkb1.dmg_by.keys().all(func(id): return tk_ids.has(id)), "Khoá dmg_by là id đệ tử trên sân")
	var tkg2 = Game.new(77)
	tkg2.units[0].pts = 4
	tkg2.units[0].pos = 1.0
	var tkk2 = tkg2.make_unit("kiem")
	tkg2.units.append(tkk2)
	tkg2.place(tkk2.id, 2.0, 0.5)
	tkg2.wave = 1
	var tkb2 = tkg2.begin_battle()
	tkb2.run_to_end()
	check(tkb2.dmg_by == tkb1.dmg_by, "Cùng seed → dmg_by giống hệt (tất định)")
	print("== Thống kê: độc và phản sát thương được ghi")
	var tkgp = Game.new(5)
	tkgp.units[0].pos = 1.0
	var tkbp = tkgp.begin_battle()
	var tkfu = tkbp.units[0]
	var tken := {"is_unit": false, "hp": 10.0, "max_hp": 10.0, "alive": true, "psn": 4.0, "psn_t": 5.0, "psn_src": tkfu, "pos": 3.0, "row": 1.0, "boss": false, "skill": "", "shell_t": 0.0}
	tkbp.enemies.append(tken)
	PassiveFx.tick_poison(tkbp, 1.0)
	check(is_equal_approx(float(tkbp.dmg_by.get(tkfu.u.id, 0.0)), 4.0), "Tick độc ghi cho đệ tử gây độc")
	tkbp.credit(tkfu, {"hp": 2.0}, 5.0)
	check(is_equal_approx(float(tkbp.dmg_by[tkfu.u.id]), 6.0), "credit cắt ở máu còn lại (5 → 2)")
	tkbp.credit({"is_unit": false}, tken, 3.0)
	tkbp.credit(null, tken, 3.0)
	check(tkbp.dmg_by.size() == 1, "credit bỏ qua nguồn không phải đệ tử")
	print("== Thống kê: cộng dồn theo ván")
	var tkgr = Game.new(77)
	tkgr.units[0].pts = 4
	tkgr.units[0].pos = 1.0
	tkgr.wave = 1
	var tkbr1 = tkgr.begin_battle()
	tkbr1.run_to_end()
	var tkw1: Dictionary = tkbr1.dmg_by.duplicate()
	tkgr.finish_wave(tkbr1.over)
	check(tkgr.dmg_wave == tkw1 and tkgr.dmg_run == tkw1, "Hết đợt 1: dmg_wave = dmg_run = dmg_by của trận")
	check(tkgr.cur_battle == null, "finish_wave bỏ tham chiếu trận")
	if tkgr.phase == "prep":
		var tkbr2 = tkgr.begin_battle()
		tkbr2.run_to_end()
		tkgr.finish_wave(tkbr2.over)
		var tkuid0: int = tkgr.units[0].id
		check(tkgr.dmg_wave == tkbr2.dmg_by and is_equal_approx(float(tkgr.dmg_run[tkuid0]), float(tkw1[tkuid0]) + float(tkbr2.dmg_by.get(tkuid0, 0.0))), "Đợt 2: dmg_wave là đợt mới, dmg_run cộng dồn")
	tkgr.finish_wave("win") # không qua begin_battle: không lỗi, không đổi số
	print("== Thống kê: hợp thành gộp, phế bỏ xoá")
	var tkgm = Game.new(3)
	var tkta = tkgm.make_unit("the")
	var tktb = tkgm.make_unit("the")
	tkgm.units.append(tkta)
	tkgm.units.append(tktb)
	tkgm.dmg_run = {tkta.id: 10.0, tktb.id: 5.0}
	tkgm.dmg_wave = {tktb.id: 2.0}
	check(tkgm.merge(tkta.id, tktb.id), "Hợp thành được")
	check(tkgm.dmg_run == {tkta.id: 15.0} and tkgm.dmg_wave == {tkta.id: 2.0}, "Hợp thành: số của người bị hợp cộng vào người nhận")
	tkgm.tan_cong(tkta.id)
	check(not tkgm.dmg_run.has(tkta.id) and not tkgm.dmg_wave.has(tkta.id), "Phế bỏ: xoá số của đệ tử")
	test_tree_effects()
	test_tree_v3_data()
	test_formations()
	test_paths()
	test_schools()
	test_tree_board()
	test_tree_econ()
	test_tree_starters()
	test_tree_shop()
	test_tree_board_choice()
	test_tree_unit_choice()
	test_pham_chat()
	test_chi_so_bam_sinh()
	test_yeu_moi()
	test_hop_thanh_binh_canh()
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


## Cây giả cho test tree_effects: mỗi nút một danh sách hiệu ứng.
func fake_tree(effects_by_id: Dictionary, caps := {}) -> Dictionary:
	var nodes := []
	for id in effects_by_id:
		nodes.append({"id": id, "effects": effects_by_id[id]})
	return {"nodes": nodes, "caps": caps}


func test_tree_v3_data() -> void:
	print("== Cây truyền thừa v3: dữ liệu")
	var mt = Meta.new("")
	check(int(mt.tree.version) == 3, "skill_tree.json version 3")
	var buy := 0
	var soon := 0
	var cost := 0
	for n in mt.tree.nodes:
		if n.id == "goc":
			continue
		if n.get("coming_soon", false):
			soon += 1
		else:
			buy += 1
			cost += int(n.cost)
	check(buy == 115 and soon == 4, "115 nút mua được + 4 Sắp có (%d / %d)" % [buy, soon])
	check(cost == 623, "Tổng giá 623 Đạo Vận (%d)" % cost)
	var cap_nodes := 0
	for n in mt.tree.nodes:
		for e in n.get("effects", []):
			if e.type == "unit.cap" and not n.get("coming_soon", false):
				cap_nodes += int(e.add)
	check(cap_nodes == 3 and Game.MAX_UNITS_BASE + cap_nodes == Game.MAX_UNITS_CAP, "Cây có 3 nút +1 giới hạn đệ tử: 7 → tối đa 10")
	check(mt.regions.size() == 9, "Gốc + 8 hướng")
	var ids := {}
	var dup := false
	var req_ok := true
	var reg_ok := true
	for n in mt.tree.nodes:
		dup = dup or ids.has(n.id)
		ids[n.id] = true
		reg_ok = reg_ok and mt.regions.has(n.region)
		var r: Dictionary = n.requires
		for x in r.get("all", r.get("any", [])):
			req_ok = req_ok and mt.nodes.has(x)
	check(not dup, "Id nút duy nhất")
	check(req_ok, "requires trỏ tới nút có thật")
	check(reg_ok, "region hợp lệ")
	# mọi nút đi tới được từ gốc (đồ thị yêu cầu không có chu trình)
	var full = Meta.new("")
	full.dao_van = 9999
	var changed := true
	while changed:
		changed = false
		for n in full.tree.nodes:
			if full.unlock(n.id):
				changed = true
	check(full.owned.size() == 116, "Mở hết được 115 nút + gốc (%d)" % full.owned.size())
	check(full.spent() == 623, "spent() = 623")
	var novice = Meta.new("")
	var basic_mods: Dictionary = novice.run_mods()
	var all_mods: Dictionary = full.run_mods()
	for flag in ["cai_menh", "tu_linh", "thien_co", "co_duyen"]:
		check(not basic_mods.get(flag, false) and all_mods.get(flag, false), "Chỉ mở qua cây Thiên Cơ · " + flag)
	check(basic_mods.max_combo_add == 0 and all_mods.max_combo_add == 1, "Liên Hoàn cần nút tc.combo")
	var basic_board = Game.new(7, basic_mods)
	basic_board.stones = 99999
	for j in 25:
		basic_board.spin()
		check(basic_board.omen_cell == -1 and basic_board.encounter.is_empty() and basic_board.fate_power == 0 and basic_board.spirit == 0, "Bàn cơ bản không kích hoạt cơ chế chưa học")
	check(full.state("pt.mo_phap_bao") == "soon" and not full.can_unlock("pt.mo_phap_bao") and full.is_soon("pt.mo_phap_bao"), "Nút Sắp có: trạng thái soon, không mua được")
	# hồ sơ v2 (không có paid): nút đổi yêu cầu / Sắp có được hoàn Đạo Vận
	var p := ProjectSettings.globalize_path("res://../output/test-v2-%d.json" % Time.get_ticks_usec())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify({"dao_van": 5, "owned": ["goc", "kim.tu_bao", "kim.linh_kho", "moc.ngo_tinh", "hoa.phong_nhan", "pt.mo_phap_bao"]}))
	f.close()
	var old = Meta.new(p)
	check(old.owned == ["goc", "kim.tu_bao", "kim.linh_kho", "moc.ngo_tinh"], "Hồ sơ v2: giữ nút còn hợp lệ, gỡ nút mất điều kiện / Sắp có")
	check(old.dao_van == 5 + int(old.nodes["hoa.phong_nhan"].cost) + int(old.nodes["pt.mo_phap_bao"].cost), "Hồ sơ v2: hoàn Đạo Vận cho nút bị gỡ (%d)" % old.dao_van)
	check(old.refund_notes.size() == 2, "Hồ sơ v2: báo 2 nút được hoàn")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	# nút ◇ đánh dấu kind = choice
	var choice := 0
	for n in mt.tree.nodes:
		if n.get("kind", "") == "choice":
			choice += 1
	check(choice == 18, "18 nút lựa chọn (◇) (%d)" % choice)

func test_tree_effects() -> void:
	print("== Cây truyền thừa v3: gộp hiệu ứng")
	var m0: Dictionary = TreeEffects.mods(fake_tree({}), [])
	check(m0 == TreeEffects.defaults(), "Không nút nào → mods mặc định")
	var t := fake_tree({
		"a": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}],
		"b": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}, {"type": "sect.stat", "sect": "kiem", "stat": "dmg", "add": 1}],
		"c": [{"type": "stat.all", "stat": "hp_pct", "add": 5}],
		"d": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"e": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"f": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"g": [{"type": "board.respin", "add": 1}],
		"h": [{"type": "board.respin", "add": 1}],
		"i": [{"type": "rule.flag", "flag": "swap_cell"}],
		"j": [{"type": "passive.unlock", "passive": "the.thiet_son"}],
		"k": [{"type": "econ.interest", "per": 20, "max": 3}],
		"l": [{"type": "shop.rarity", "rarity": "hiem", "add": 1}],
		"m": [{"type": "meta.dao_van", "per_run": 2}],
		"n": [{"type": "rule.flag", "flag": "leak_block_every", "waves": 10}],
		"o": [{"type": "unit.cap", "add": 1}],
		"p": [{"type": "unit.cap", "add": 1}],
		"soon": [{"type": "board.tam_tai", "add": 99}],
	}, {"board.weight.tap_min": -6, "board.respin.max": 2})
	t.nodes[-1]["coming_soon"] = true
	var m: Dictionary = TreeEffects.mods(t, ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "soon"])
	check(m.sect_stats == {"the": {"hp": 16.0}, "kiem": {"atk": 1.0}}, "sect.stat cộng dồn theo môn, 'dmg' → 'atk'")
	check(m.all_stats == {"hp_pct": 5.0}, "stat.all")
	check(m.tap_weight == -6, "Trần Tạp khí −6 (3 nút −3 → −6)")
	check(m.respin_add == 1, "Trần xoay lại: tổng tối đa 2 lượt/đợt")
	check(m.swap_cell == true and m.preview_col == false, "Cờ mới thành khoá bool")
	check(m.passives_unlocked == ["the.thiet_son"], "passive.unlock")
	check(m.interest == {"per": 20, "max": 3}, "econ.interest")
	check(m.rarity_add == {"hiem": 1}, "shop.rarity")
	check(m.dao_van_per_run == 2, "meta.dao_van per_run")
	check(m.leak_block_every == 10, "leak_block_every lấy số đợt")
	check(m.unit_cap_add == 2 and Game.new(3, m).unit_cap() == Game.MAX_UNITS_BASE + 2, "unit.cap cộng dồn → giới hạn đệ tử +2")
	check(TreeEffects.summary(m).any(func(l): return l[0] == "Giới hạn đệ tử vào trận" and l[1] == "+2"), "Tóm tắt có dòng giới hạn đệ tử")
	check(m.tam_tai_add == 0, "Nút coming_soon không vào mods")
	check(not m.has("the_hp") and not m.has("kiem_dmg") and not m.has("dan_heal") and not m.has("loi_slow"), "Bỏ 4 khoá phẳng cũ")
	var sm: Array = TreeEffects.summary(m)
	check(sm.any(func(l): return l[0] == "Máu Thể tu" and l[1] == "+16"), "Tóm tắt có dòng Máu Thể tu")
	check(TreeEffects.summary(TreeEffects.defaults()).is_empty(), "mods mặc định → tóm tắt rỗng")

	print("== Cây truyền thừa v3: chỉ số theo môn")
	var gs = Game.new(3, TreeEffects.mods(fake_tree({
		"a": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}],
		"b": [{"type": "sect.stat", "sect": "kiem", "stat": "range", "add": 0.5}, {"type": "sect.stat", "sect": "kiem", "stat": "aspd_pct", "add": 8}],
		"c": [{"type": "stat.all", "stat": "hp", "add": 3}, {"type": "stat.all", "stat": "atk_pct", "add": 5}],
	}), ["a", "b", "c"]))
	var g0 = Game.new(3)
	var th: Dictionary = gs.make_unit("the")
	var ki: Dictionary = gs.make_unit("kiem")
	check(is_equal_approx(gs.u_max_hp(th), g0.u_max_hp(th) + 11.0), "Thể tu HP +8 (môn) +3 (cả đội)")
	check(is_equal_approx(gs.u_range(ki), g0.u_range(ki) + 0.5), "Kiếm tu tầm +0,5")
	check(is_equal_approx(gs.u_aspd(ki), g0.u_aspd(ki) * 1.08), "Kiếm tu tốc đánh +8%")
	check(is_equal_approx(gs.u_dmg(ki), g0.u_dmg(ki) * 1.05), "Mọi đệ tử sát thương +5%")


func test_tree_board() -> void:
	print("== Cây v3: gieo quẻ")
	var g = Game.new(11, {"tam_tai_add": 3, "miss_refund": 2, "qi_need_add": -1, "max_combo_add": 1, "respin_add": 1})
	check(g.qi_need() == 1, "Khí vận cần 1 lần trượt (2 − 1)")
	var g2 = Game.new(11, {"qi_need_add": -5})
	check(g2.qi_need() == 1, "Khí vận tối thiểu 1")
	# hoàn linh thạch khi trượt: quay tới khi có một lần trượt
	g.stones = 999
	var refunded := false
	for i in 40:
		var before: int = g.stones
		var cost: int = g.spin_cost()
		var recruits_before: int = g.units.size()
		g.spin()
		if g.units.size() == recruits_before and not g.qi:
			refunded = g.stones == before - cost + mini(2, cost) or refunded
			break
	check(refunded, "Chiêu mộ trượt hoàn 2 linh thạch")
	# Tam Tài: dựng bàn 3 đường
	var gt = Game.new(12, {"tam_tai_add": 3})
	var s0: int = gt.stones
	gt._resolve(["the", "the", "the", "kiem", "kiem", "kiem", "dan", "dan", "dan"])
	check(gt.stones >= s0 + Game.TAM_TAI_STONES + 3, "Tam Tài +3 linh thạch")
	# combo tối đa +1 lần rơi
	var gc = Game.new(13, {"max_combo_add": 1})
	check(gc.max_combo() == Game.MAX_COMBO + 1, "Combo tối đa +1")
	# Tái Chuyển: hai lượt rút lại cung mỗi đợt
	var gr = Game.new(14, {"respin_add": 1})
	check(gr.reroll_max() == 2, "Tái Chuyển: 2 lượt rút lại cung mỗi đợt")
	gr.stones = 99
	gr.spin()
	check(gr.reroll_cell(0), "Lượt rút lại thứ nhất")
	check(gr.can_reroll(), "Còn lượt rút lại thứ hai")
	check(gr.reroll_cell(Game.CENTER), "Lượt rút lại thứ hai")
	check(not gr.can_reroll(), "Hết 2 lượt")
	var st_r: int = int(gr.stats.rerolls)
	gr.reroll_cell(1)
	check(int(gr.stats.rerolls) == st_r, "Hết lượt thì rút lại không làm gì")
	gr.veins = 99
	gr.finish_wave("lose")
	check(gr.rerolls_used == 0, "Đợt mới: đặt lại số lượt rút lại")
	var g0 = Game.new(14)
	g0.stones = 99
	g0.spin()
	g0.reroll_cell(0)
	check(not g0.can_reroll(), "Không có nút: 1 lượt/đợt như cũ")

func test_tree_econ() -> void:
	print("== Cây v3: kinh tế & sống còn")
	var g = Game.new(21, {"wave_reward_add": 2, "loss_streak_add": 3, "interest": {"per": 20, "max": 3}, "discard_add": 1})
	var g0 = Game.new(21)
	check(g.wave_reward() == g0.wave_reward() + 2, "Thương Hội: thưởng đợt +2")
	check(g.loss_streak_bonus(1) == g0.loss_streak_bonus(1) + 3 and g.loss_streak_bonus(3) == g0.loss_streak_bonus(3) + 3, "Phụ thu chuỗi thua +3 mỗi mức")
	check(g.loss_streak_bonus(0) == 0, "Không thua thì không phụ thu")
	g.stones = 47
	check(g.interest_gain() == 2, "Lãi: 47 linh thạch → +2")
	g.stones = 500
	check(g.interest_gain() == 3, "Lãi tối đa 3")
	check(g0.interest_gain() == 0, "Không nút: không lãi")
	g.stones = 47
	var before: int = g.stones
	var rw: int = g.wave_end_reward("win")
	g.finish_wave("win")
	check(g.stones == before + rw + 2, "finish_wave cộng lãi tính trên số đang giữ trước thưởng")
	var u: Dictionary = g.recruit("kiem", 4)
	check(g.discard_gain(u) == 12, "Hoàn Nguyên: phế bỏ 3 linh thạch/tu vi")
	check(g0.discard_gain(u) == Game.DISCARD_PER_PTS * 4, "Không nút: như cũ")
	# boss hồi mạch
	var gb = Game.new(22, {"boss_veins": 2})
	gb.wave = 10
	gb.veins = 5
	gb.finish_wave("win")
	check(gb.veins == 7, "Thắng đợt boss hồi 2 linh mạch")
	gb.veins = gb.vein_max
	gb.wave = 20
	gb.finish_wave("win")
	check(gb.veins == gb.vein_max, "Không vượt tối đa")
	# Hộ Sơn Đại Trận
	var gl = Game.new(23, {"block_first_leak": true, "leak_block_every": 10})
	gl.leak_block_used = true
	gl.wave = 10
	gl.veins = 99
	gl.finish_wave("win")
	check(gl.wave == 11 and not gl.leak_block_used, "Sang đợt 11: Hộ Sơn Trận dùng lại được")
	gl.leak_block_used = true
	gl.wave = 12
	gl.finish_wave("lose")
	check(gl.leak_block_used, "Giữa chặng không hồi")
	# Đạo Vận
	var gd = Game.new(24, {"dao_van_per_run": 2, "dao_van_per_ket_dan": 1})
	gd.stats.ket_dan = ["A", "B"]
	gd.veins = 0
	gd.wave = 3
	gd.finish_wave("lose")
	var gd0 = Game.new(24)
	gd0.stats.ket_dan = ["A", "B"]
	gd0.veins = 0
	gd0.wave = 3
	gd0.finish_wave("lose")
	check(gd.dao_van_earned == gd0.dao_van_earned + 2 + 2, "Đạo Tâm +2/ván, Kết Đan Đạo Quả +1 mỗi Kết Đan")


func test_tree_starters() -> void:
	print("== Cây v3: đệ tử khởi đầu")
	var su_bak = Game.STARTER_UNIT
	Game.STARTER_UNIT = false
	var g = Game.new(31, {"start_unit": 2, "start_unit_pts": 1, "starter_quality": true, "choose_starter_sect": true, "starter_sect": "dan"})
	check(g.units.size() == 2, "Thu Đồ + Song Môn: 2 đệ tử khởi đầu")
	check(g.units[0].sect == "dan", "Chọn Truyền Nhân: đệ tử đầu tiên đúng môn đã chọn")
	check(int(g.units[0].q) == 1 and int(g.units[1].q) == 0, "Thiên Phú: chỉ đệ tử khởi đầu đầu tiên lên Nội môn")
	check(g.units.all(func(u): return int(u.pts) == 2 and bool(u.starter)), "Tiên Thiên: tu vi 2")
	var ga = Game.new(31, {"start_unit": 1})
	var gb = Game.new(31, {"start_unit": 1, "choose_starter_sect": true, "starter_sect": "dan"})
	ga.stones = 99
	gb.stones = 99
	ga.spin()
	gb.spin()
	check(ga.steps[0].grid == gb.steps[0].grid, "Chọn môn không làm lệch luồng ngẫu nhiên của bàn")
	var gx = Game.new(31, {"start_unit": 1, "starter_sect": "dan"})
	check(gx.units[0].sect == ga.units[0].sect, "Không có cờ choose_starter_sect thì bỏ qua starter_sect")
	Game.STARTER_UNIT = su_bak


func test_tree_shop() -> void:
	print("== Cây v3: Phường Thị")
	var Shop = preload("res://scripts/shop.gd")
	var s0 = Shop.new(41)
	s0.restock()
	var s1 = Shop.new(41, {})
	s1.restock()
	check(JSON.stringify(s0.slots) == JSON.stringify(s1.slots), "Không mods: hàng như cũ")
	var g = Game.new(42, {"refresh_base_add": -1, "first_refresh_free": true, "bag_add": 1, "slots_add": 1, "first_buy_discount": 2})
	var sh = g.shop
	check(sh.slots.size() == Shop.COUNTER_SLOTS + 1, "Đại Thị: Quầy Đan thêm 1 ô")
	check(sh.bag_max() == Shop.BAG_MAX + 1, "Càn Khôn Đại: túi 4")
	check(sh.refresh_cost() == 0, "Tân Hoá: lần làm mới đầu miễn phí")
	g.stones = 99
	sh.refresh(g)
	check(sh.refresh_cost() == Shop.REFRESH_BASE - 1, "Thương Lộ: giá làm mới −1")
	var i0: int = 0
	var base_price: int = int(Shop.item(sh.slots[i0].id).price)
	check(sh.price(i0) == maxi(1, base_price - 2), "Khách Quen: món đầu −2")
	sh.buy(g, i0)
	check(sh.price(1) == int(Shop.item(sh.slots[1].id).price), "Món thứ hai giá đủ")
	# Ký Gửi: ghim món thương nhân → còn ở lần đến sau
	var gh = Game.new(43, {"shop_hold": true})
	gh.wave = Shop.MERCHANT_EVERY
	gh.shop.wave = gh.wave
	gh.shop.restock()
	var held_id: String = gh.shop.merch[1].id
	check(gh.shop.toggle_hold(1), "Ký Gửi: ghim được ô thương nhân")
	gh.wave = Shop.MERCHANT_EVERY + 1
	gh.shop.wave = gh.wave
	gh.shop.restock()
	check(gh.shop.merch.is_empty(), "Đợt không có thương nhân: kệ rỗng")
	gh.wave = Shop.MERCHANT_EVERY * 2
	gh.shop.wave = gh.wave
	gh.shop.restock()
	check(gh.shop.merch[0].id == held_id and gh.shop.held == -1, "Lần đến sau: món ghim ở ô đầu, bỏ ghim")
	# Ký Gửi cổ vật đã sở hữu thì không lặp lại
	var gry = Game.new(47, {"shop_hold": true})
	gry.wave = Shop.MERCHANT_EVERY
	gry.shop.wave = gry.wave
	gry.shop.restock()
	var rvid: String = gry.shop.merch[0].id
	check(Shop.item(rvid).kind == "co_vat" and gry.shop.toggle_hold(0), "Ký Gửi: ghim cổ vật")
	gry.shop.relics.add(rvid)
	gry.wave = Shop.MERCHANT_EVERY * 2
	gry.shop.wave = gry.wave
	gry.shop.restock()
	check(not gry.shop.merch.any(func(x): return x.id == rvid), "Ký Gửi: cổ vật đã sở hữu không lặp lại")
	var gn = Game.new(43)
	gn.wave = Shop.MERCHANT_EVERY
	gn.shop.wave = gn.wave
	gn.shop.restock()
	check(not gn.shop.toggle_hold(1), "Không có nút: không ghim được")
	# Tuyển Tú: cổ vật theo môn — không bày cổ vật của môn vắng mặt, thương nhân chắc có 1 cổ vật của môn trong đội
	var ts_ok := true
	var ts_has := true
	for sd in 8:
		var gts = Game.new(500 + sd, {"shop_relic_sect": true})
		gts.units.append(gts.make_unit("kiem"))
		gts.wave = Shop.MERCHANT_EVERY
		gts.shop.wave = gts.wave
		gts.shop.team_sects = gts.team_sects()
		gts.shop.restock()
		for x in gts.shop.merch + gts.shop.slots:
			var rs: String = Relics.sect_of(x.id) if Shop.item(x.id).kind == "co_vat" else ""
			if rs != "" and not gts.team_sects().has(rs):
				ts_ok = false
		if not (gts.shop.merch + gts.shop.slots).any(func(x): return gts.team_sects().has(Relics.sect_of(x.id))):
			ts_has = false
	check(ts_ok, "Tuyển Tú: không bày cổ vật của môn không có trong đội")
	check(ts_has, "Tuyển Tú: chắc có cổ vật của môn trong đội (thương nhân hoặc Quầy Đan)")
	# bán đan
	var gp = Game.new(44, {"sell_pill": true})
	gp.shop.bag.append({"id": "tay_tuy_dan"})
	var st0: int = gp.stones
	check(gp.shop.sell_pill(gp, 0) and gp.stones == st0 + int(Shop.item("tay_tuy_dan").price) / 2 and gp.shop.bag.is_empty(), "Đan Thương: bán lấy nửa giá")
	# Thưởng boss: thắng đợt boss → chọn 1 trong 3 cổ vật (Vạn Bảo Lâu: 4); chưa chọn thì chưa vào trận được
	var gb = Game.new(46)
	gb.wave = 10
	gb.finish_wave("win")
	var offer: Array = gb.shop.relic_offer.duplicate()
	check(offer.size() == 3 and offer.all(func(id): return Shop.item(id).kind == "co_vat" and not gb.shop.relics.has(id)), "Thắng boss: bảng 3 cổ vật chưa có")
	check(not gb.can_begin_battle(), "Chưa chọn cổ vật thưởng boss thì chưa vào trận")
	check(not gb.choose_relic("khong_co"), "Không chọn được món ngoài bảng")
	check(gb.choose_relic(offer[1]) and gb.shop.relics.has(offer[1]) and gb.shop.relic_offer.is_empty(), "Chọn cổ vật: nhận món, đóng bảng")
	var gnb = Game.new(46)
	gnb.wave = 9
	gnb.finish_wave("win")
	check(gnb.shop.relic_offer.is_empty(), "Đợt thường: không có bảng cổ vật")
	var gv = Game.new(46, {"boss_free_rare": true})
	gv.wave = 10
	gv.finish_wave("win")
	check(gv.shop.relic_offer.size() == 4, "Vạn Bảo Lâu: thưởng boss thêm 1 lựa chọn")
	# Bảo Các: tăng trọng số Tiên/Thần ở thương nhân
	var gr = Game.new(47, {"rarity_add": {"hiem": 1}})
	var w0: Array = Shop.new(47).merchant_tier_w(5)
	var w1: Array = gr.shop.merchant_tier_w(5)
	check(w1[2] == w0[2] * 2 and w1[3] == w0[3] * 2 and w1[0] == w0[0], "Bảo Các: trọng số Tiên/Thần ×2")
	# Khí Vận Hanh Thông đã đưa khí vận về sàn 1 → Luyện Hư Đỉnh thừa: không bày, trừ khi ghép được cặp Định Mệnh
	var kv = Shop.new(5, {"qi_need_add": -1})
	check(not kv.relic_useful("luyen_hu_dinh") and kv.relic_useful("tu_linh_tran"), "Khí Vận Hanh Thông: Luyện Hư Đỉnh thừa, món khác vẫn bày")
	check(Shop.new(5).relic_useful("luyen_hu_dinh"), "Không có nút Khí Vận: Luyện Hư Đỉnh vẫn bày")
	# cổ vật riêng của môn chưa mở: không bày, không tặng
	var sect_relics := {"thu": "linh_thu_phu", "tran": "tran_ky", "khoi": "co_quan_phu"}
	for k in sect_relics:
		var others: Array = sect_relics.keys().filter(func(o): return o != k)
		var opened = Game.new(7, {"sects_unlocked": [k]}).shop
		check(not Shop.new(5).relic_useful(sect_relics[k]) and opened.relic_useful(sect_relics[k]), "Cổ vật môn %s chỉ ra khi đã mở môn" % k)
		check(others.all(func(o): return not opened.relic_useful(sect_relics[o])), "Mở môn %s không kéo theo cổ vật môn khác" % k)
	check(["kiem_y_phu", "kim_cang_phu", "loi_an", "dan_huong_phu", "thiet_ky_lan"].all(func(id): return Shop.new(5).relic_useful(id)), "Cổ vật của 4 môn gốc luôn ra được")
	var drawn: Array = []
	var locked_shop = Game.new(9).shop
	while true:
		var rid: String = locked_shop._pick_relic([1, 1, 1, 1, 1], drawn)
		if rid == "":
			break
		drawn.append(rid)
	check(drawn.size() > 20 and sect_relics.values().all(func(id): return not drawn.has(id)), "Rút cạn cổ vật vẫn không ra món của môn chưa mở")
	var others: Array = Relics.ids_of_tier(1).filter(func(id): return id != "luyen_hu_dinh")
	check(kv._pick_relic([0, 1, 0, 0], others) == "", "Khí Vận Hanh Thông: kệ không rút ra Luyện Hư Đỉnh")
	kv.relics.add("bat_quai_la_ban")
	check(kv._pick_relic([0, 1, 0, 0], others) == "luyen_hu_dinh", "Có Bát Quái La Bàn: Luyện Hư Đỉnh bày lại vì ghép cặp")
	var tran_son_ok := true
	for sd in range(1, 41):
		tran_son_ok = tran_son_ok and not Game.new(sd, {"start_relic": 1, "qi_need_add": -1}).shop.relics.has("luyen_hu_dinh")
	check(tran_son_ok, "Trấn Sơn Chi Bảo không tặng Luyện Hư Đỉnh khi đã có Khí Vận Hanh Thông")
	# Cây: Song Truyền khoá (game chỉ hợp cùng môn), tên nút không trùng nhau
	var tree_mt = Meta.new("")
	check(tree_mt.is_soon("cp.hop_hai"), "Song Truyền: chưa mở bán")
	var node_names := {}
	for tn in tree_mt.tree.nodes:
		node_names[Meta.node_name(tn)] = true
	check(node_names.size() == tree_mt.tree.nodes.size(), "Tên nút cây không trùng nhau")


func test_tree_board_choice() -> void:
	print("== Cây v3: lựa chọn trên bàn chiêu mộ")
	# không cờ: bàn y hệt bản cũ (rng không đổi)
	var a = Game.new(51)
	var b = Game.new(51, {"preview_col": true, "swap_cell": true, "favored_sect": true, "reroll_no_tap": true})
	a.stones = 99
	b.stones = 99
	a.spin()
	b.spin()
	check(a.steps[0].grid == b.steps[0].grid, "Có cờ nhưng không dùng: bàn y hệt")
	var same := true
	for i in 12:
		a.spin()
		b.spin()
		same = same and a.steps[0].grid == b.steps[0].grid and a.units.size() == b.units.size()
	check(same, "Có cờ nhưng không dùng: 12 lần chiêu mộ vẫn trùng luồng rng")
	# Tiên Tri: thấy trước trung cung (kể cả khi vừa Hoán Cung, Khí vận)
	var p = Game.new(52, {"preview_col": true, "swap_cell": true})
	p.stones = 9999
	var ok := true
	var saw_qi := false
	for i in 15:
		if i == 2:
			p.swap_cells(0, 1)
		var pv: String = p.preview_center()
		var will_qi: bool = p.miss >= p.qi_need()
		p.spin()
		saw_qi = saw_qi or will_qi
		ok = ok and pv == p.steps[0].grid[Game.CENTER]
	check(ok, "Tiên Tri: trung cung xem trước trùng trung cung của lần chiêu mộ thật (15 lần)")
	print("  (Khí vận trong 15 lần: %s)" % str(saw_qi))
	check(Game.new(52).preview_center() == "", "Không có nút: không xem trước")
	# Hoán Cung: đổi chỗ hai cung liền nhau
	check(Game.cells_adjacent(0, 1) and Game.cells_adjacent(3, 0) and Game.cells_adjacent(4, 8) and not Game.cells_adjacent(0, 2) and not Game.cells_adjacent(1, 3) and not Game.cells_adjacent(4, 4), "Hoán Cung: liền nhau = kề trên vòng ngoài hoặc với trung cung")
	var h = Game.new(53, {"swap_cell": true})
	check(not h.can_swap() and not h.swap_cells(0, 1), "Chưa có bàn thì chưa đổi được")
	h.grid = ["the", "the", "kiem", "loi", "dan", "the", "tap", "kiem", "loi"]
	h.miss = 1
	var h_stones: int = h.stones
	var h_units: int = h.units.size()
	check(h.can_swap(2, 5) and not h.can_swap(0, 1) and not h.can_swap(0, 5), "Không đổi hai cung cùng ký hiệu hoặc không liền nhau")
	check(h.swap_cells(2, 5) and h.steps[0].grid == ["the", "the", "the", "loi", "dan", "kiem", "tap", "kiem", "loi"], "Đổi đúng hai cung, các cung khác giữ nguyên")
	check(h.steps[0].hits.has(0) and h.units.size() > h_units and h.units[h_units].sect == "the", "Thành hàng thì nhận đệ tử ngay")
	check(h.stones >= h_stones and h.miss == 1 and h.stats.spins == 0, "Miễn phí, không đổi Khí vận, không tính lần chiêu mộ")
	h.grid = ["the", "kiem", "the", "loi", "dan", "kiem", "tap", "kiem", "loi"]
	check(not h.can_swap() and not h.swap_cells(0, 1), "Mỗi đợt chỉ một lần")
	h.swap_used = false
	h.grid = ["the", "the", "the", "loi", "dan", "kiem", "tap", "kiem", "loi"]
	check(not h.can_swap(), "Bàn còn đường đã trúng thì không đổi (không nhận hai lần)")
	h.swap_used = true
	h.phase = "battle"
	h.finish_wave("win")
	check(not h.swap_used, "Đợt mới: đặt lại lượt Hoán Cung")
	var h3 = Game.new(53)
	h3.stones = 99
	h3.spin()
	check(not h3.can_swap() and not h3.swap_cells(0, 1), "Không có nút: không đổi được")
	# Chủ Môn
	var f = Game.new(54, {"favored_sect": true})
	var w0: int = f.sym_weights().kiem
	check(f.set_favored("kiem") and f.sym_weights().kiem == roundi(w0 * 1.3), "Chủ Môn: trọng số ×1,3")
	f.stones = 99
	f.spin()
	check(not f.set_favored("dan"), "Đã chiêu mộ trong đợt thì không đổi được")
	f.veins = 99
	f.finish_wave("lose")
	check(f.favored == "" and f.set_favored("dan"), "Đợt mới: xoá lựa chọn, chọn lại được")
	# Hoành Chuyển: Cải vận không ra Tạp khí; không có nút thì vẫn có thể ra; Cải Mệnh giữ luật cũ
	var no_tap := true
	var changed := true
	var tap_off := false
	var fate_tap := false
	for sd in range(1, 301):
		var ci: int = sd % 9
		for flag in [true, false]:
			var r = Game.new(5500 + sd, {"reroll_no_tap": flag, "cai_menh": true})
			r.stones = 99
			r.spin()
			var old: String = r.grid[ci]
			if flag and r.fate_power > 0:
				var fc: int = r.near_cells().keys()[0]
				if r.change_fate(fc):
					fate_tap = fate_tap or r.steps[0].grid[fc] == "tap"
				continue
			r.reroll_cell(ci)
			var got: String = r.steps[0].grid[ci]
			changed = changed and got != old
			if flag:
				no_tap = no_tap and got != "tap"
			else:
				tap_off = tap_off or got == "tap"
	check(no_tap and changed, "Hoành Chuyển: Cải vận không ra Tạp khí và luôn đổi ký hiệu")
	check(tap_off, "Không có Hoành Chuyển: Cải vận vẫn có thể ra Tạp khí")
	check(fate_tap, "Hoành Chuyển không đổi luật Cải Mệnh")
	var r1 = Game.new(55, {"reroll_no_tap": true})
	r1.stones = 99
	r1.spin()
	r1.reroll_cell(3)
	check(not r1.can_reroll(), "Hoành Chuyển dùng chung lượt rút lại")


func test_tree_unit_choice() -> void:
	print("== Cây v3: lựa chọn với đệ tử")
	Game.STAT_ROLL = true
	var g = Game.new(61, {"wash_roll": true, "truyen_cong": true})
	g.units.clear()
	var u: Dictionary = g.recruit("kiem")
	var roll0: Dictionary = u.roll.duplicate()
	var rs := [g.rng.state, g.q_rng.state, g.tk_rng.state, g.skill_rng.state]
	check(g.can_wash(u.id) and g.wash(u.id) and u.roll != roll0, "Tẩy Tủy: rút lại chỉ số bẩm sinh")
	check(rs == [g.rng.state, g.q_rng.state, g.tk_rng.state, g.skill_rng.state], "Tẩy Tủy không làm lệch luồng ngẫu nhiên khác")
	var u2: Dictionary = g.recruit("dan")
	check(not g.can_wash(u2.id) and not g.wash(u2.id), "1 lần mỗi đợt")
	check(not g.can_wash_undo(u2.id) and g.wash_undo(u.id) and u.roll == roll0, "Giữ bộ cũ: trả đúng chỉ số trước khi tẩy")
	check(not g.wash_undo(u.id) and not g.can_wash(u.id), "Đã trả lại thì không trả lần hai, lượt vẫn tính là đã dùng")
	var hi: Dictionary = g.recruit("loi", 6)
	g.set_pts(hi, 6, true) # Trúc Cơ
	g.veins = 99
	g.finish_wave("lose")
	check(not g.can_wash(hi.id) and not g.wash(hi.id), "Chỉ đệ tử Luyện Khí")
	check(g.wash(u2.id) and g.can_wash_undo(u2.id), "Đợt mới tẩy lại được")
	var gw = Game.new(62, {"wash_roll": true})
	var uw: Dictionary = gw.recruit("kiem")
	gw.wash(uw.id)
	gw.begin_battle()
	gw.finish_wave("lose")
	check(not gw.can_wash_undo(uw.id), "Đã vào trận thì không lấy lại bộ cũ")
	check(not Game.new(63).can_wash(0), "Không có nút: không tẩy được")
	Game.STAT_ROLL = false
	# Truyền Công
	var a: Dictionary = g.recruit("kiem", 3)
	var mate: Dictionary = g.recruit("kiem", 2)
	var st0: int = g.stones
	check(g.can_truyen_cong(a.id), "Tu vi 3 + có đồng môn → truyền được")
	g.tan_cong(a.id, true)
	check(g.get_unit(a.id) == null and g.stones == st0, "Truyền Công: người bị phế biến mất, không nhận linh thạch")
	check(int(mate.pts) == 3 and int(u.pts) == 1, "Đồng môn tu vi cao nhất +1 tu vi (không phải người tu vi thấp)")
	var lone: Dictionary = g.recruit("the", 4)
	check(not g.can_truyen_cong(lone.id), "Không có đồng môn → không truyền")
	var g0 = Game.new(61)
	var x: Dictionary = g0.recruit("kiem", 3)
	g0.recruit("kiem", 1)
	check(not g0.can_truyen_cong(x.id), "Không có nút: không truyền")


func test_chi_so_bam_sinh() -> void:
	print("== Chỉ số bẩm sinh")
	Game.STAT_ROLL = true
	var in_range := true
	var varied := true
	var tiers_ok := true
	for sect in VK.SECT_KEYS:
		var g = Game.new(500)
		var seen := {}
		for i in 200:
			var u: Dictionary = g.make_unit(sect)
			for key in Game.STAT_KEYS:
				var v: float = Game.base_stat(u, key)
				var base: float = VK.SECT[sect]["dmg" if key == "atk" else key]
				var span: float = (0.1 if sect in ["the", "kiem"] else 0.3) if key == "range" else base * (0.1 if key == "aspd" else 0.15)
				in_range = in_range and absf(v - base) <= span + 1e-6
				var t: int = Game.stat_tier(u, key)
				tiers_ok = tiers_ok and t == clampi(floori((v - base + span) / (span * 0.4) + 1e-9) + 1, 1, 5)
				seen["%s%d" % [key, t]] = true
		varied = varied and seen.size() == 20
	check(in_range, "Mọi môn: chỉ số nằm trong khoảng (máu/công ±15%, tốc đánh ±10%, tầm ±0,1 cận chiến / ±0,3 đánh xa)")
	check(varied, "Mọi môn: cả bốn chỉ số ra đủ năm bậc")
	check(tiers_ok, "Bậc = vị trí trong khoảng, chia năm phần đều")
	var edge: Array = [-1.0, -0.61, -0.59, 0.0, 0.59, 0.61, 1.0].map(func(r): return Game.stat_tier({"roll": {"hp": r}}, "hp"))
	check(edge == [1, 1, 2, 3, 4, 5, 5] and Game.stat_tier({}, "hp") == 3, "Biên các bậc; thiếu roll coi là đúng gốc (3/5)")
	# cùng seed → cùng kết quả; rút chỉ số không lệch luồng khác
	var a = Game.new(77)
	var b = Game.new(77)
	Game.STAT_ROLL = false
	var c = Game.new(77)
	var flat: Dictionary = c.recruit("the")
	Game.STAT_ROLL = true
	var ua: Dictionary = a.recruit("the")
	check(ua.roll == b.recruit("the").roll and ua.roll != Game.new(78).recruit("the").roll, "Cùng seed ra cùng chỉ số, khác seed ra khác")
	check(ua.skills == flat.skills and ua.tk == flat.tk and a.rng.state == c.rng.state and a.q_rng.state == c.q_rng.state \
		and a.tk_rng.state == c.tk_rng.state, "Rút chỉ số không làm lệch luồng ngẫu nhiên khác")
	check(is_equal_approx(c.u_max_hp(flat), VK.SECT.the.hp) and is_equal_approx(c.u_range(flat), VK.SECT.the.range), "STAT_ROLL tắt: đúng chỉ số gốc")
	# chỉ số thật và trận đều dùng số đã rút
	ua.roll = {"hp": 1.0, "atk": -1.0, "aspd": 1.0, "range": -1.0}
	check(is_equal_approx(a.u_max_hp(ua), 58.0 * 1.15) and is_equal_approx(a.u_dmg(ua), 4.2 * 0.85) \
		and is_equal_approx(a.u_aspd(ua), 1.25 * 1.1) and is_equal_approx(a.u_range(ua), 0.9), "Máu, công, tốc đánh, tầm theo chỉ số đã rút")
	var f = Battle.new(a).units[0]
	check(is_equal_approx(f.max_hp, a.u_max_hp(ua)) and is_equal_approx(f.range, 0.9), "Trận đọc chỉ số đã rút")
	# hợp thành: giữ chỉ số của người nhận, xem trước khớp kết quả
	var g = Game.new(79)
	g.units.clear()
	var t: Dictionary = g.recruit("kiem", 1)
	var d: Dictionary = g.recruit("kiem", 1, null, 2)
	t.roll = {"hp": -0.5, "atk": 0.3, "aspd": -0.9, "range": 0.7}
	d.roll = {"hp": 1.0, "atk": 1.0, "aspd": 1.0, "range": 1.0}
	var keep: Dictionary = t.roll.duplicate()
	var pv: Dictionary = g.merge_preview(t.id, d.id)
	check(g.merge(t.id, d.id) and t.roll == keep and int(t.q) == 2, "Hợp thành giữ chỉ số bẩm sinh của người nhận, kể cả khi nhận phẩm cao hơn")
	check(int(pv.hp_to) == ceili(g.u_max_hp(t)) and is_equal_approx(pv.atk_to, g.u_dmg(t)), "Xem trước hợp thành khớp chỉ số sau khi hợp")
	Game.STAT_ROLL = false


func test_pham_chat() -> void:
	print("== Phẩm chất")
	check(VK.QUALITY.size() == 4 and Game.Q_MULT.size() == 4, "4 bậc phẩm")
	check(Game.Q_MULT == [1.0, 1.15, 1.45, 1.9], "Hệ số chỉ số theo phẩm: Chân truyền ×1,45, Thiên kiêu ×1,9")
	var qw_ok := true
	for k in Game.Q_WEIGHTS:
		var w: Array = Game.Q_WEIGHTS[k]
		var tot := 0
		for x in w:
			tot += int(x)
		if k != 9 and (float(w[2]) / tot > 0.17 or float(w[3]) / tot > 0.061):
			qw_ok = false
	check(qw_ok and Game.Q_WEIGHTS[6] == [325, 450, 165, 60] and Game.Q_WEIGHTS[9] == [0, 0, 0, 100],
		"Tỉ lệ ra Chân truyền / Thiên kiêu giảm một nửa (n6–8: 16,5% / 6%), 9 cung cùng môn vẫn chắc Thiên kiêu")
	var g = Game.new(91)
	g.units.clear()
	var a: Dictionary = g.recruit("kiem", 3)
	check(int(a.get("q", -1)) == 0, "Đệ tử mặc định Ngoại môn")
	a.skills = {} # chỉ đo phẩm: bị động tốc đánh (Độc Cô) đổi theo cảnh giới
	var b: Dictionary = g.recruit("dan", 3)
	var dmg0: float = g.u_dmg(a)
	var hp0: float = g.u_max_hp(a)
	var heal0: float = g.u_heal(b)
	var aspd0: float = g.u_aspd(a)
	var range0: float = g.u_range(a)
	check(Game.Q_ASPD == [1.0, 1.05, 1.1, 1.2] and Game.Q_RANGE == [0.0, 0.0, 0.25, 0.5], "Tốc đánh ×1/1,05/1,1/1,2; tầm +0/0/0,25/0,5 ô theo phẩm")
	a.q = 2
	b.q = 2
	check(is_equal_approx(g.u_dmg(a), dmg0 * Game.Q_MULT[2]) and is_equal_approx(g.u_max_hp(a), hp0 * Game.Q_MULT[2]), "Chân truyền nhân công và máu")
	check(is_equal_approx(g.u_heal(b), heal0 * Game.Q_MULT[2]), "Chân truyền nhân hồi máu")
	check(is_equal_approx(g.u_aspd(a), aspd0 * 1.1) and is_equal_approx(g.u_range(a), range0 + 0.25), "Chân truyền: tốc đánh ×1,1, tầm +0,25")
	a.q = 3
	check(is_equal_approx(g.u_aspd(a), aspd0 * 1.2) and is_equal_approx(g.u_range(a), range0 + 0.5), "Thiên kiêu: tốc đánh ×1,2, tầm +0,5")
	check(g.discard_gain(a) == roundi(Game.DISCARD_PER_PTS * int(a.pts) * 2.0), "Giải tán Thiên kiêu ×2 linh thạch")
	a.q = 1
	check(is_equal_approx(g.u_aspd(a), aspd0 * 1.05) and is_equal_approx(g.u_range(a), range0), "Nội môn: tốc đánh ×1,05, tầm giữ nguyên")
	check(g.discard_gain(a) == roundi(Game.DISCARD_PER_PTS * int(a.pts) * 1.25), "Giải tán Nội môn ×1,25 linh thạch")
	a.q = 0
	var dg0: int = g.discard_gain(a)
	g.set_pts(a, int(a.pts) + 2, true)
	check(g.discard_gain(a) == dg0 + 2 * Game.DISCARD_PER_PTS, "Giải tán: giá tăng theo tu vi")
	g.set_pts(a, int(a.pts) - 2, true)
	a.erase("q")
	check(is_equal_approx(g.u_dmg(a), dmg0) and is_equal_approx(g.u_aspd(a), aspd0) and is_equal_approx(g.u_range(a), range0), "Thiếu khoá q coi là Phàm")
	# rút phẩm theo n
	var gq = Game.new(92)
	check(gq.roll_quality(9) == 3, "9 cung cùng môn → chắc Thiên kiêu")
	var keep: Dictionary = Game.Q_WEIGHTS.duplicate(true)
	Game.Q_WEIGHTS[3] = [0, 100, 0, 0]
	check(gq.roll_quality(3) == 1, "Trọng số ép n=3 → Nội môn")
	Game.Q_WEIGHTS = keep
	# bàn 9 cung một môn: mọi đệ tử bước đầu ra Thiên kiêu
	var g9 = Game.new(93)
	g9._resolve(["kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem"])
	var all_thien := true
	for id in g9.steps[0].recruit_ids:
		all_thien = all_thien and int(g9.get_unit(int(id)).q) == 3
	check(g9.steps[0].recruit_ids.size() == Game.LINES.size() and all_thien, "Bàn 9 cung Kiếm: mỗi đường 1 đệ tử Thiên kiêu")
	check(int(g9.stats.q_counts[3]) >= 8, "stats.q_counts đếm Thiên kiêu")
	# phẩm không làm lệch luồng bàn: cùng seed, tắt phẩm vs bật phẩm → cùng bàn, cùng đệ tử
	var keep2: Dictionary = Game.Q_WEIGHTS.duplicate(true)
	var ga = Game.new(94)
	for k in Game.Q_WEIGHTS:
		Game.Q_WEIGHTS[k] = [100, 0, 0, 0]
	var gb = Game.new(94)
	Game.Q_WEIGHTS = keep2
	ga.stones = 9999
	gb.stones = 9999
	var same := true
	for i in 6:
		ga.spin()
		Game.Q_WEIGHTS = {3: [100, 0, 0, 0], 4: [100, 0, 0, 0], 5: [100, 0, 0, 0], 6: [100, 0, 0, 0], 9: [100, 0, 0, 0]}
		gb.spin()
		Game.Q_WEIGHTS = keep2
		same = same and ga.grid == gb.grid
	var ea: Array = ga.units.map(func(u): return [u.sect, u.skills.keys()])
	var eb: Array = gb.units.map(func(u): return [u.sect, u.skills.keys()])
	check(same and ea == eb, "Phẩm dùng luồng riêng: bàn/bị động không đổi")
	# nguồn khác luôn Phàm
	var gs = Game.new(95, {"start_unit": 1})
	var all_pham := true
	for u in gs.units:
		all_pham = all_pham and int(u.q) == 0
	check(all_pham, "Đệ tử khởi đầu và Thu Đồ là Ngoại môn")
	var bought: Dictionary = gs.recruit("the", 3)
	check(int(bought.q) == 0, "recruit không truyền q (Phường Thị) → Ngoại môn")
	# hợp thành: lấy phẩm cao hơn, preview khớp
	var gm = Game.new(96)
	gm.units.clear()
	var t: Dictionary = gm.recruit("kiem", 2, null, 1)
	var d: Dictionary = gm.recruit("kiem", 2, null, 3)
	var pv: Dictionary = gm.merge_preview(t.id, d.id)
	gm.merge(t.id, d.id)
	check(int(t.q) == 3, "Hợp thành: người nhận lấy phẩm cao hơn (Thiên kiêu từ người bị hợp)")
	check(is_equal_approx(pv.atk_to, gm.u_dmg(t)) and int(pv.hp_to) == ceili(gm.u_max_hp(t)), "merge_preview tính cả hệ số phẩm")


## Loài yêu mới (Hắc Nha / Bạo Thi / Yêu Vu), tăng sức cuối ván, thưởng đợt co theo yêu triều.
func test_yeu_moi() -> void:
	print("== Yêu mới, cuối ván, kinh tế co giãn")
	for t in ["nha", "thi", "vu"]:
		check(VK.ENEMY.has(t) and VK.ENEMY.has(VK.ENEMY[t].get("alt", "")), "%s có loài ảnh dự phòng" % t)
		check(VK.tex(VK.enemy_tex(t)) != null, "%s có ảnh (riêng hoặc dự phòng)" % t)
	var used := {}
	for w in VK.WAVES:
		for grp in w:
			used[grp[0]] = true
	check(used.has("nha") and used.has("thi") and used.has("vu"), "Cả 3 loài mới có trong các đợt")
	# cuối ván
	var ws14: Vector2 = VK.wave_scale(VK.LATE_WAVE)
	check(is_equal_approx(ws14.x, 1.0 + VK.HP_PER_WAVE * (VK.LATE_WAVE - 1)), "Trước LATE_WAVE không cộng thêm")
	var ws30: Vector2 = VK.wave_scale(30)
	check(is_equal_approx(ws30.x, 1.0 + VK.HP_PER_WAVE * 29 + VK.LATE_HP * (30 - VK.LATE_WAVE)), "Cuối ván cộng LATE_HP mỗi đợt")
	# kinh tế co giãn
	var ge = Game.new(71)
	ge.wave = 5
	var r0: int = ge.wave_reward()
	ge.surge = 1.3
	check(ge.wave_reward() < r0 and is_equal_approx(ge.reward_mult(), Game.REWARD_MULT_MIN), "Yêu triều cao: thưởng ít hơn, kẹp dưới")
	ge.surge = 0.85
	check(ge.wave_reward() > r0 and is_equal_approx(ge.reward_mult(), Game.REWARD_MULT_MAX), "Yêu triều thấp: thưởng bù, kẹp trên")
	ge.surge = 1.2
	var paid: int = ge.wave_end_reward("win")
	var st0: int = ge.stones
	ge.finish_wave("win")
	check(ge.stones - st0 >= paid, "Trả thưởng theo yêu triều lúc vào trận (khớp số xem trước)")
	# trận
	var g = Game.new(72)
	g.wave = 16
	var b = g.begin_battle()
	b.q.clear()
	var u0 = b.units[0]
	var u1: Dictionary = u0.duplicate()
	u1.max_hp = u0.max_hp * 0.5
	u1.hp = u1.max_hp
	u1.ord = 99
	u1.pos = u0.pos - 1.0
	b.units.append(u1)
	var nha = b.spawn({"type": "nha", "row": u0.row}, 9.0)
	check(b._enemy_target(nha, b.units) == u1, "Hắc Nha nhắm đệ tử ít máu tối đa nhất")
	check(b._enemy_target(b.spawn({"type": "lang", "row": u0.row}, 9.0), b.units) == u0, "Yêu thường nhắm người gần nhất")
	var thi = b.spawn({"type": "thi", "row": u0.row}, u0.pos + 0.5)
	var hp0: float = u0.hp
	u0.inv_t = 0.0
	b._thi_boom(thi)
	check(u0.hp < hp0, "Bạo Thi nổ trúng đệ tử trong bán kính")
	var hp1: float = u1.hp
	check(is_equal_approx(u1.hp, hp1) and absf(u1.pos - thi.pos) > VK.THI_R, "Đệ tử ngoài bán kính không trúng nổ")
	var vu = b.spawn({"type": "vu", "row": 1.0}, 8.0)
	var vu2 = b.spawn({"type": "vu", "row": 1.0}, 8.2)
	var hurt = b.spawn({"type": "lang", "row": 1.0}, 8.5)
	hurt.hp = hurt.max_hp * 0.5
	vu.vu_t = 0.0
	vu2.vu_t = 0.0
	b._vu_heal()
	check(is_equal_approx(hurt.hp, hurt.max_hp * (0.5 + VK.VU_HEAL)), "Yêu Vu hồi máu bầy, hai Yêu Vu không cộng dồn")


## Hợp thành: Viên Mãn, đan đột phá, tu vi theo phẩm, giữ phẩm, bị động lên cấp khi trùng (luật 2026-12-16).
func test_hop_thanh_binh_canh() -> void:
	print("== Hợp thành: Viên Mãn & đan đột phá")
	check([Game.TRUC_CO_PTS, Game.KET_DAN_PTS, Game.NGUYEN_ANH_PTS, Game.VIEN_MAN_PTS] == [5, 10, 18, 28], "Mốc tuyệt đối 5 / 10 / 18, trần 28")
	var g = Game.new(201)
	g.units.clear()
	for q in 4:
		var rq = g.recruit("kiem", 1, null, q)
		check(int(rq.pts) == 1 and int(rq.realm) == 0, "Chiêu mộ phẩm %d → tu vi 1" % q)
	g.units.clear()
	var a = g.make_unit("kiem"); a.pts = 4
	var b = g.make_unit("kiem"); b.pts = 3
	var c = g.make_unit("kiem")
	g.units.append_array([a, b, c])
	var pv: Dictionary = g.merge_preview(a.id, b.id)
	check(pv.realm_to == 0 and pv.pts_to == 7 and pv.vien_man and pv.pill == "Trúc Cơ Đan", "Xem trước: vượt mốc vẫn Luyện Khí, báo cần Trúc Cơ Đan")
	check(g.merge(a.id, b.id) and int(a.pts) == 7 and int(a.realm) == 0 and a.choice.is_empty(), "Đủ mốc: không tự đột phá, tu vi dư giữ lại")
	check(Game.realm_name(a) == "Luyện Khí Viên Mãn" and Game.break_pill(a) == "truc_co_dan", "Nhãn Luyện Khí Viên Mãn, cần Trúc Cơ Đan")
	check(not g.can_merge(a.id, c.id) and g.merge_block_reason(a.id, c.id) == "Luyện Khí Viên Mãn: cần Trúc Cơ Đan để đột phá", "Viên Mãn: chặn hợp thành, nêu đan cần")
	check(g.can_merge(c.id, a.id), "Người Viên Mãn vẫn làm người bị hợp được")
	check(g.needed_pills() == ["truc_co_dan"], "Danh sách đan đang cần")
	# đan
	var sh = g.shop
	sh.bag = [{"id": "ket_dan_dan"}, {"id": "tay_tuy_dan"}, {"id": "truc_co_dan"}]
	check(not sh.use_pill(g, 0, a.id) and sh.bag.size() == 3, "Kết Đan Đan không dùng cho Luyện Khí")
	check(not sh.use_pill(g, 1, a.id), "Tẩy Tủy Đan không dùng cho người đang Viên Mãn")
	check(not sh.use_pill(g, 2, c.id), "Trúc Cơ Đan không dùng cho người chưa Viên Mãn")
	check(sh.use_pill(g, 2, a.id) and int(a.realm) == 1 and a.choice.size() == 3, "Trúc Cơ Đan: đột phá Trúc Cơ, mở bảng chọn bị động")
	check(not Game.bottleneck(a) and g.can_merge(a.id, c.id) and Game.realm_name(a) == "Trúc Cơ", "Sau đột phá: Trúc Cơ (7/10) hợp tiếp được")
	a.pts = 10
	check(Game.break_pill(a) == "ket_dan_dan" and sh.use_pill(g, 0, a.id) and int(a.realm) == 2, "Kết Đan Đan: Trúc Cơ Viên Mãn → Kết Đan")
	a.pts = 14
	var d = g.make_unit("kiem"); d.pts = 4
	g.units.append(d)
	check(g.merge(a.id, d.id) and int(a.pts) == 18 and Game.realm_name(a) == "Kết Đan Viên Mãn", "Kết Đan đủ 18: Viên Mãn")
	check(Game.break_pill(a) == "nguyen_anh_dan" and g.needed_pills() == ["nguyen_anh_dan"], "Kết Đan Viên Mãn cần Nguyên Anh Đan")
	check(g.merge_block_reason(a.id, c.id) == "Kết Đan Viên Mãn: cần Nguyên Anh Đan để đột phá", "Kết Đan Viên Mãn: chặn hợp thành")
	sh.bag = [{"id": "nguyen_anh_dan"}]
	check(sh.use_pill(g, 0, a.id) and int(a.realm) == 3 and Game.realm_name(a) == "Nguyên Anh", "Nguyên Anh Đan: lên Nguyên Anh")
	a.pts = 26
	var d2 = g.make_unit("kiem"); d2.pts = 4
	g.units.append(d2)
	check(g.merge(a.id, d2.id) and int(a.pts) == 28 and Game.realm_name(a) == "Nguyên Anh Viên Mãn", "Nguyên Anh: tu vi tối đa 28")
	check(Game.break_pill(a) == "" and g.merge_block_reason(a.id, c.id) == "Nguyên Anh Viên Mãn: đã tới trần tu vi", "Nguyên Anh Viên Mãn là trần")
	check(Game.unit_threshold({"realm": 2, "pts": 1, "arts": true}) == 19 and Game.unit_threshold({"realm": 3, "pts": 1, "arts": true}) == 28, "Đường arts: mốc +1, trừ cảnh giới cuối")
	# Phường Thị đảm bảo có đan đột phá đang cần
	var gs = Game.new(205)
	gs.units.clear()
	var vm = gs.make_unit("the"); vm.pts = 5
	gs.units.append(vm)
	gs.shop.need_pills = gs.needed_pills()
	gs.shop.restock()
	check(gs.shop.slots.size() == Game.Shop.COUNTER_SLOTS and gs.shop.slots.any(func(x): return x.id == "truc_co_dan"), "Quầy Đan luôn có Trúc Cơ Đan khi có người Viên Mãn")
	gs.stones = 99
	check(gs.shop.refresh(gs) and gs.shop.slots.any(func(x): return x.id == "truc_co_dan"), "Làm mới vẫn giữ đan đang cần")
	# Admin / test: set_pts auto_realm lên thẳng cảnh giới
	var ga = Game.new(206)
	var ua = ga.make_unit("dan")
	ga.set_pts(ua, 12)
	check(int(ua.realm) == 0 and int(ua.pts) == 12, "set_pts thường không đổi cảnh giới")
	ga.set_pts(ua, 12, true)
	check(int(ua.realm) == 2, "set_pts auto_realm: lên Kết Đan")
	ga.set_pts(ua, 18, true)
	check(int(ua.realm) == 3, "set_pts auto_realm: lên Nguyên Anh")
	# Tự sắp xếp không lập bước hợp vào người Viên Mãn
	var base0: int = Game.MAX_UNITS_BASE
	Game.MAX_UNITS_BASE = 1
	var gf = Game.new(202)
	gf.units.clear()
	var ftc = gf.make_unit("the"); ftc.pts = 5; ftc.pos = 1.0; ftc.q = 1
	var ft1 = gf.make_unit("the"); ft1.pos = 1.0
	gf.units.append_array([ftc, ft1])
	var plan: Array = gf.fit_cap_plan()
	check(plan.size() == 1 and plan[0].op == "merge" and plan[0].t == ft1.id and plan[0].d == ftc.id, "Tự sắp xếp: người Viên Mãn không nhận hợp, được hợp vào người kia")
	# Giả lập tính cả Ngộ Tính (+1 tu vi lần hợp đầu): 3 + 1 (+1) = 5 → Viên Mãn, bước sau không hợp vào nó nữa
	var gn = Game.new(204, {"merge_bonus_first": 1})
	gn.units.clear()
	var na = gn.make_unit("the"); na.pts = 2; na.pos = 1.0
	var nb = gn.make_unit("the"); nb.pts = 3; nb.pos = 1.0
	var nc = gn.make_unit("the"); nc.pos = 1.0
	gn.units.append_array([na, nb, nc])
	var nplan: Array = gn.fit_cap_plan()
	check(nplan.size() == 2 and nplan[0].op == "merge" and nplan[0].d == nc.id and nplan[0].t == nb.id and nplan[1].op == "merge" and nplan[1].t == na.id, "Tự sắp xếp: giả lập tính Ngộ Tính, người Viên Mãn thôi nhận hợp")
	gn.fit_cap()
	check(gn.over_cap() == 0 and int(nb.pts) == 5 and gn.get_unit(nb.id) == null, "Tự sắp xếp có Ngộ Tính: về đúng giới hạn")
	Game.MAX_UNITS_BASE = base0
	print("== Hợp thành: giữ phẩm")
	var gq = Game.new(203)
	gq.units.clear()
	var qt = gq.make_unit("kiem"); qt.q = 0
	var qd = gq.make_unit("kiem"); qd.q = 3
	gq.units.append_array([qt, qd])
	var qpv: Dictionary = gq.merge_preview(qt.id, qd.id)
	check(qpv.q_from == 0 and qpv.q_to == 3, "Xem trước: phẩm 0→3")
	check(Game.merge_preview_lines(qpv).has("Phẩm %s" % VK.quality_name(3)), "Dòng xem trước báo phẩm mới")
	gq.merge(qt.id, qd.id)
	check(int(qt.q) == 3 and qt.sect == "kiem", "Hợp vào người phẩm thấp: lấy phẩm của người phẩm cao, giữ môn")
	check(is_equal_approx(qpv.atk_to, gq.u_dmg(qt)) and int(qpv.hp_to) == ceili(gq.u_max_hp(qt)), "Xem trước tính chỉ số với phẩm mới")
	var qe = gq.make_unit("kiem"); qe.q = 3
	gq.units.append(qe)
	var qepv: Dictionary = gq.merge_preview(qt.id, qe.id)
	check(not Game.merge_preview_lines(qepv).any(func(l): return String(l).begins_with("Phẩm ")), "Phẩm không đổi → không có dòng phẩm")
	gq.merge(qt.id, qe.id)
	check(int(qt.q) == 3, "Cùng phẩm: giữ nguyên")
	var qx = gq.make_unit("loi"); qx.q = 2
	var qy = gq.make_unit("loi"); qy.q = 1
	gq.units.append_array([qx, qy])
	gq.merge(qy.id, qx.id)
	check(qy.sect == "loi" and int(qy.q) == 2, "Lôi phù sư phẩm thấp nhận người phẩm cao: lấy phẩm cao hơn")
	print("== Hợp thành: bị động không lên cấp khi trùng")
	var t1 := {"sect": "the", "skills": {"the.a": 1, "the.b": 1}}
	var d1 := {"sect": "the", "skills": {"the.a": 1, "the.thiet_bo": 1}}
	check(Game.merged_skills(t1, d1) == {"the.a": 1, "the.b": 1, "the.thiet_bo": 1}, "Trùng: giữ nguyên; chỉ người bị hợp có: học")
	check(Game.merged_skills({"sect": "the", "skills": {"the.a": 1}}, {"sect": "the", "skills": {}}) == {"the.a": 1}, "Người bị hợp không có bị động: không đổi")



func test_formations() -> void:
	print("== Trận pháp và cộng hưởng")
	var mt := Meta.new("")
	var m := TreeEffects.mods(mt.tree,mt.nodes.keys())
	var g := Game.new(19,m)
	g.units.clear()
	for i in 5:
		var u := g.make_unit(["kiem","kiem","kiem","the","loi"][i])
		u.pos = [1.0,2.0,3.0,2.0,1.0][i]
		u.row = [1.0,1.0,1.0,0.0,0.0][i]
		g.units.append(u)
	check(not Game.Formations.detect(g.on_field(),m).has("four_sects"),"Tứ Môn Trận: 3 môn chưa đủ")
	var fourth := g.make_unit("dan")
	fourth.pos = 4.6
	fourth.row = 2.0
	g.units.append(fourth)
	var groups := Game.Formations.detect(g.on_field(),m)
	for key in ["line","triangle","square","swords","four_sects","wind"]:
		check(groups.has(key),"Kích hoạt " + key)
	check(not groups.has("heart"),"Thiếu một hướng")
	var told: Dictionary = Game.Formations.effects(g.on_field(), m, -1, "")
	check(told.size() == groups.size() and told.four_sects.contains("12%"), "Mỗi thế trận đang hoạt động có câu hiệu quả để báo")
	var middle = g.units[1]
	var hp := g.u_max_hp(middle)
	check(g.choose_heir(middle.id) and g.u_max_hp(middle) > hp,"Chân Truyền")
	g.formation_focus = "line"
	var b := Battle.new(g)
	var fighter = b.units.filter(func(f): return f.u == middle)[0]
	check(is_equal_approx(fighter.aspd,g.u_aspd(middle)*1.17),"Trường Xà + Bát Quái + Chân Truyền")
	check(fighter.shield >= fighter.max_hp * 0.25,"Khiên đầu trận")
	g.units.erase(fourth) # giữ đúng 6 người cho Tinh Nhuệ
	var bottom := g.make_unit("dan")
	bottom.pos = 2.0
	bottom.row = 2.0
	g.units.append(bottom)
	check(Game.Formations.detect(g.on_field(),m).has("heart"),"Hộ Tâm đủ bốn hướng")
	var six := g.u_dmg(middle)
	var extra := g.make_unit("dan")
	extra.pos = 4.0
	g.units.append(extra)
	check(g.u_dmg(middle) < six,"Bảy người mất Tinh Nhuệ")
	g.remove_unit(extra.id)
	g.remove_unit(middle.id)
	check(g.heir_id == -1 and not Game.Formations.detect(g.on_field(),m).has("line"),"Gỡ Chân Truyền và trận khi mất người")
	b.run_to_end()
	check(b.over != "", "Hoàn tất trận với cộng hưởng")
	var fresh := Game.new(34,m)
	fresh.veins = 0
	fresh.finish_wave("lose")
	check(fresh.dao_van_earned == 0,"Đạo Tâm không thưởng thua sớm")
	var boss := Game.new(35,m)
	boss.wave = VK.boss_waves()[0]
	var cap: int = boss.vein_max
	boss.finish_wave("win")
	check(boss.vein_max == cap + 1 and boss.boss_reroll,"Thưởng boss cộng hưởng")
	check(m.wave_reward_add == 2 and m.interest.max == 2,"Kinh tế tối đa +4 mỗi đợt")

	boss.wave = VK.boss_waves()[1]
	boss.finish_wave("win")
	boss.wave = Game.WAVE_COUNT
	boss.finish_wave("win")
	check(boss.dao_van_breakdown.has(["Đạo Tâm",4]),"Đạo Tâm cộng đủ 4 khi thắng")
	var squad := Game.new(89,TreeEffects.mods(mt.tree,["tho.ban_thach","cc.the_cong","cc.kiem_hp","thuy.ngoc_dich"]))
	squad.units.clear()
	for sect in ["the","dan","kiem"]:
		var pupil := squad.make_unit(sect)
		pupil.skills = {}
		pupil.pos = squad.units.size()+1.0
		squad.units.append(pupil)
	var battle := Battle.new(squad)
	var tank = battle.units[0]
	var enemy := battle.spawn(battle.q[0],4.0)
	enemy.hp = 1000.0
	for i in 5:
		battle.hit(enemy,tank,1.0)
	check(enemy.hp < 1000.0, "Thể tu phản kích sau 5 đòn")
	tank.hp = tank.max_hp*0.2
	var before: float = tank.hp
	battle.hit(enemy,tank,1.0)
	check(is_equal_approx(before-tank.hp,0.9),"Bàn Thạch dưới 30% máu")
	tank.hp = tank.max_hp-0.1
	PassiveFx.heal_round(battle,battle.units[1],[tank],1.0)
	check(tank.shield > 0 and tank.shield <= 0.15*tank.max_hp,"Ngọc Dịch hồi dư có trần")
	var blade = battle.units[2]
	blade.hp = blade.max_hp*0.5
	enemy.last_src = blade
	battle._enemy_dead(enemy)
	check(is_equal_approx(blade.hp,blade.max_hp*0.53),"Kiếm Cốt hồi máu khi hạ yêu")


func test_paths() -> void:
	print("== Thiên Đạo · Kiếp Nạn và Đại Đạo")
	var profile := ProjectSettings.globalize_path("res://../output/test-paths-%d.json" % Time.get_ticks_usec())
	var mt := Meta.new(profile)
	assert(mt.save_path == profile and mt.save_path != Meta.SAVE_PATH)
	mt.dao_van = 2000
	var paths := preload("res://scripts/paths.gd")
	check(paths.configure(mt,"war",["kn.blood"]).way == "" and paths.configure(mt,"",["kn.blood"]).trial_bonus == 0,"Chặn lựa chọn chưa mở")
	for i in 8:
		for node in mt.tree.nodes:
			mt.unlock(node.id)
	check(mt.peak == 115 and paths.rank(mt.peak) == 109,"Phi Thăng")
	var choices := mt.owned.filter(func(id): return id.begins_with("kn."))
	for name in paths.WAYS:
		var variant := paths.configure(mt,name,choices,true,true)
		var challenge := Game.new(89,variant)
		check(challenge.vein_max==1 and challenge.veins==1 and challenge.stones==46,"Nhất Mạch và biến thể " + name)
	var m := paths.configure(mt,"one",choices)
	check(m.trials.size() == 8 and m.trial_bonus == 150,"Trần thưởng Kiếp Nạn")
	var hard := Game.new(11,m)
	var plain := Game.new(11,mt.mods())
	check(hard.unit_cap() == 5 and hard.vein_max < plain.vein_max and hard.wave_reward() < plain.wave_reward(),"Cô Đạo, Tán Linh, Bần Kiếp")
	var bh := Battle.new(hard)
	var bp := Battle.new(plain)
	var foe := bh.spawn(bh.q[0],4.0)
	var base := bp.spawn(bp.q[0],4.0)
	check(is_equal_approx(foe.hp,base.hp*1.25) and is_equal_approx(foe.dmg,base.dmg*1.2),"Huyết Kiếp và Sát Kiếp")
	bh.t = 5.1
	bh._trial_tick(bh.units,bh.enemies)
	check(not bh.lightning.is_empty(),"Thiên Lôi báo vùng trước")
	var victim = bh.units[0]
	var health: float = victim.hp+victim.shield
	bh.t = 6.0
	bh._trial_tick(bh.units,bh.enemies)
	check(victim.hp+victim.shield < health and bh.lightning.is_empty(),"Thiên Lôi gây sát thương")
	for wave in VK.boss_waves():
		hard.wave = wave
		var boss_test := Battle.new(hard)
		var spawn_data = boss_test.q.filter(func(entry):return VK.is_boss(entry.type))[0]
		var boss := boss_test.spawn(spawn_data,5.0)
		boss_test.t = 5.0
		boss_test._trial_tick(boss_test.units,boss_test.enemies)
		check(boss.ki_next > 5.0,"Bagua Defense · boss %d" % wave)
	hard.wave = 10
	hard.veins = 0
	hard.finish_wave("lose")
	check(hard.dao_van_earned == 8,"3 điểm nền + 150% làm tròn")
	var normal := Game.new(1)
	for way in paths.WAYS:
		var game := Game.new(1,{"way":way})
		var unit = game.units[0]
		var basic = normal.units[0]
		match way:
			"fate": check(game.reroll_max()==3 and game.spin_cost()>normal.spin_cost(),"Thiên Cơ")
			"trade": check(game.wave_reward()<normal.wave_reward() and game.shop.price(0)<=normal.shop.price(0),"Thương Đạo")
			"body": check(game.u_max_hp(unit)>normal.u_max_hp(basic) and game.u_aspd(unit)<normal.u_aspd(basic),"Bá Thể")
			"arts":
				game.set_pts(unit,5)
				check(not Game.bottleneck(unit) and unit.skills.size()==2,"Vạn Pháp")
				game.set_pts(unit,6)
				check(Game.bottleneck(unit),"Mốc tu vi tăng")
			"one": check(game.heir_id==unit.id and game.unit_cap()==5 and game.u_max_hp(unit)>normal.u_max_hp(basic)*1.9,"Độc Tôn")
			"array":
				var setup := Game.new(1,paths.configure(mt,way,[]))
				setup.units = [setup.units[0]]
				check(Battle.new(setup).units[0].dmg < setup.u_dmg(setup.units[0]),"Trận Đạo phạt ngoài trận")
			"life":
				game.veins = 5
				game.finish_wave("win")
				check(game.veins==6,"Trường Sinh")
			"war":
				game.veins = 5
				game.mods.boss_veins = 2
				game.wave = VK.boss_waves()[0]
				game.finish_wave("win")
				check(game.veins==5 and game.u_dmg(unit)>normal.u_dmg(basic),"Tu La")
	var disciple = hard.units[0]
	disciple.pts = 5
	hard.phase = "prep"
	hard.shop.bag = [{"id":Game.BREAK_PILL[0]}]
	check(not hard.shop.use_pill(hard,0,disciple.id) and hard.breakthrough(disciple),"Vô Đan vẫn đột phá")
	var skill = disciple.skills.keys()[0]
	disciple.skills[skill] = 3
	check(hard.evolve_passive(disciple.id,skill) and not hard.evolve_passive(disciple.id,skill),"Tiến hóa một lần")
	mt.way = "war"
	mt.trials = choices
	mt.reset_tree()
	check(mt.peak==115 and mt.trials.is_empty() and mt.way=="war","Tẩy Tủy giữ cảnh giới, bỏ Kiếp mất điều kiện")
	DirAccess.remove_absolute(profile)


func test_schools() -> void:
	print("== Ngự Thú · Trận Đạo · Khôi Lỗi")
	var meta := Meta.new("")
	var locks := ["tm.mon_ngu_thu","tm.mon_tran","tm.mon_khoi_loi"]
	meta.dao_van = 100
	for id in locks:
		check(not meta.unlock(id), "Khóa khi thiếu Song Môn Khai Sơn")
	var route: Dictionary = meta.route("tm.song_khoi").edges
	for pass_index in route.size():
		if meta.is_owned("tm.song_khoi"):
			break
		for id in route:
			if meta.can_unlock(id):
				check(meta.unlock(id), "Mở tiền đề " + id)
	check(meta.is_owned("tm.song_khoi"), "Đủ tiền đề Song Môn Khai Sơn")
	var base := Game.new(764)
	check(base.sects==VK.BASE_SECTS and not base.set_favored("thu"),"Không rò môn khóa")
	for i in 3:
		var key: String = ["thu","tran","khoi"][i]
		var school := Meta.new("")
		school.dao_van = 100
		check(school.unlock_route("tm.song_khoi"), "Mở lộ trình Song Môn")
		var before := school.dao_van
		check(school.unlock(locks[i]) and school.dao_van == before - 12 and not school.unlock(locks[i]), "Mua đúng một lần " + key)
		check(VK.available_sects(school.mods()) == VK.BASE_SECTS + [key], "Mở đúng môn " + key)
		var m := TreeEffects.mods(meta.tree,[locks[i]])
		m.favored_sect = true
		m.choose_starter_sect = true
		m.starter_sect = key
		m.start_unit = 1
		var g := Game.new(231,m)
		check(g.sects==VK.BASE_SECTS+[key] and g.units[-1].sect==key,"Truyền nhân đúng môn " + key)
		check(g.shop._free_sects("nhat_mon_phu").has(key) and g.set_favored(key),"Cửa hàng và Chủ Môn " + key)
		var seen := {}
		for k in 256:
			seen[g.roll_sym()] = true
		check(seen.size()==6 and seen.has(key),"Bàn có đúng 5 môn và Tạp khí")
		var pupil = g.recruit(key)
		var donor = g.recruit(key)
		check(g.can_merge(pupil.id,donor.id),"Hợp thành trong môn " + key)
		for j in 3:
			var arena := Game.new(700+j,m)
			arena.units.clear()
			var owner = arena.recruit(key)
			owner.tk = preload("res://scripts/actives.gd").pool(key)[j]
			owner.tk_hoa = true
			owner.realm = 2
			owner.pts = 10
			arena.wave = 10
			_check_school_bonus(Battle.new(arena))
			var b := Battle.new(arena)
			check(b.companions.size()==(0 if key=="tran" else 1),"Đồng hành không tốn chỗ")
			var target := b.spawn(b.q[0],4.0)
			target.hp = 500
			target.max_hp = 500
			if key != "tran":
				var pet = b.companions[0]
				pet.pos = 3.3
				b._tick_companions([target])
				check(b.dmg_by.get(owner.id,0)>0,"Sát thương đồng hành tính cho chủ")
				b.hit(target,pet,99999.0)
				check(not pet.alive and b.units.size()==1,"Đồng hành gục riêng")
				b.t = 5.1
				b._tick_companions([target])
				check(pet.alive,"Đồng hành trở lại")
				b.t = 0
			b.run_to_end()
			check(b.over != "" and b.units[0].tk_n > 0,"Thi triển và hoàn tất trận " + owner.tk)


func _check_school_bonus(b) -> void:
	var u = b.units[0]
	var foe = b.spawn(b.q[0], u.pos + 0.3)
	foe.row = u.row
	u.hp = u.max_hp * 0.5
	var shield: float = u.shield
	var ev := []
	b.school_cast(u, ev)
	match u.sect:
		"thu":
			check(b.companions.size() == 2 and b.companions[1].until == b.t + 5.0, "Hồ ly thứ hai trong 5 giây")
			b.t += 5.0
			b._tick_companions([foe])
			check(b.companions.size() == 1, "Hồ ly phụ hết hạn")
		"tran":
			check(is_equal_approx(u.shield - shield, u.max_hp * 0.06), "Khiên Trận Đạo")
			b.step()
			check(is_equal_approx(u.aura_aspd, 0.12), "Tốc đánh Trận Đạo")
		"khoi":
			check(ev.size() == 3, "Mộc ngẫu bắn ba phát")
