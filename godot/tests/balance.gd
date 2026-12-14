extends SceneTree
## Thử cân bằng hợp thành: godot --headless --path godot -s res://tests/balance.gd

const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
const Bot = preload("res://tests/bot.gd")
var full_mods := {}
var N := 300 # VK_N=100 để dò nhanh
var skill_stats := {} # id → [số ván có skill, số ván thắng] (chỉ phương án hợp thành, cây trống)

const VARIANTS := [
	# tên, HP yêu, sát thương yêu, thưởng gốc, thưởng mỗi đợt, cây đầy?, phẩm bật?
	# (số yêu theo đợt dùng mặc định VK.COUNT_PER_WAVE). Nền = tắt phẩm (mọi đệ tử Ngoại môn).
	["Nền (tắt phẩm), cây trống", 4.2, 1.26, 15, 4, false, false],
	["Nền (tắt phẩm), cây đầy", 4.2, 1.26, 15, 4, true, false],
	["Có phẩm, cây trống", 4.2, 1.26, 15, 4, false, true],
	["Có phẩm, cây đầy", 4.2, 1.26, 15, 4, true, true],
]


func _init() -> void:
	var mt = Meta.new("")
	mt.dao_van = 999
	var ch := true
	while ch:
		ch = false
		for n in mt.tree.nodes:
			if mt.unlock(n.id):
				ch = true
	full_mods = mt.mods()
	if OS.has_environment("VK_HEAL_CD"): # so sánh hồi chiêu Đan sư: VK_HEAL_CD=1.0
		Battle.HEAL_CD = float(OS.get_environment("VK_HEAL_CD"))
	print("Battle.HEAL_CD = %s" % Battle.HEAL_CD)
	print("%-36s %7s %8s %9s %9s %8s %9s" % ["Phương án", "Thắng", "Hợp/ván", "Tu vi max", "Kết Đan", "Đợt TB", "Thua/ván"])
	var q_keep: Dictionary = Game.Q_WEIGHTS.duplicate(true)
	if OS.has_environment("VK_N"):
		N = int(OS.get_environment("VK_N"))
	var only_rows: Array = [] # VK_ROWS=2,3 → chỉ chạy các dòng VARIANTS này (đánh số từ 0)
	if OS.has_environment("VK_ROWS"):
		for x in OS.get_environment("VK_ROWS").split(","):
			only_rows.append(int(x))
	for vi in VARIANTS.size():
		if not only_rows.is_empty() and not only_rows.has(vi):
			continue
		var v: Array = VARIANTS[vi]
		Battle.ENEMY_HP_MULT = v[1]
		Battle.ENEMY_DMG_MULT = v[2]
		Game.WAVE_REWARD_BASE = v[3]
		Game.WAVE_REWARD_PER = v[4]
		Game.Q_WEIGHTS = q_keep.duplicate(true)
		if not v[6]:
			for k in Game.Q_WEIGHTS:
				Game.Q_WEIGHTS[k] = [100, 0, 0, 0]
		var luck := {"thien": [0, 0], "dia": [0, 0], "thuong": [0, 0]} # nhóm may mắn → [số ván, thắng]
		var wins := 0
		var merges := 0
		var maxpts := 0
		var kd := 0
		var waves := 0
		var lost := 0
		for s in range(1, N + 1):
			var G = Bot.play(s, full_mods if v[5] else {})
			var qe := int(G.stats.q_early) # nhóm theo phẩm cao nhất ở 5 đợt đầu (tránh lệch do ván sống lâu chiêu mộ nhiều)
			var grp := "thien" if qe == 3 else ("dia" if qe == 2 else "thuong")
			luck[grp][0] += 1
			if G.result == "win":
				luck[grp][1] += 1
			if not v[5]:
				var seen := {}
				for u in G.units:
					for id in u.skills:
						seen[id] = true
				for id in seen:
					var rec: Array = skill_stats.get(id, [0, 0])
					rec[0] += 1
					if G.result == "win":
						rec[1] += 1
					skill_stats[id] = rec
			if G.result == "win":
				wins += 1
			merges += G.stats.merges
			var mp := 1
			for u in G.units:
				mp = maxi(mp, u.pts)
			maxpts += mp
			if not G.stats.ket_dan.is_empty():
				kd += 1
			lost += G.stats.lost_waves
			waves += Game.WAVE_COUNT if G.result == "win" else G.wave # đợt đã tới
		print("%-36s %6.1f%% %8.2f %9.2f %8.1f%% %8.2f %9.2f" % [v[0], 100.0 * wins / N, float(merges) / N, float(maxpts) / N, 100.0 * kd / N, float(waves) / N, float(lost) / N])
		if v[6]:
			var names := {"thien": "Thiên kiêu ở đợt 1–5", "dia": "Chân truyền (cao nhất) ở đợt 1–5", "thuong": "chỉ Ngoại/Nội môn ở đợt 1–5"}
			for g in ["thien", "dia", "thuong"]:
				var nn: int = luck[g][0]
				print("    %-28s %4d ván  thắng %5.1f%%" % [names[g], nn, 100.0 * luck[g][1] / maxi(1, nn)])
	Game.Q_WEIGHTS = q_keep
	print("\n%-26s %8s %8s" % ["Skill (cây trống)", "Số ván", "Thắng"])
	var rows := skill_stats.keys()
	rows.sort_custom(func(x, y): return float(skill_stats[x][1]) / skill_stats[x][0] > float(skill_stats[y][1]) / skill_stats[y][0])
	for id in rows:
		print("%-26s %8d %7.1f%%" % [id, skill_stats[id][0], 100.0 * skill_stats[id][1] / skill_stats[id][0]])
	quit()
