extends SceneTree
## Thử cân bằng hợp thành: godot --headless --path godot -s res://tests/balance.gd

const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
const Bot = preload("res://tests/bot.gd")
var full_mods := {}
const N := 300
var skill_stats := {} # id → [số ván có skill, số ván thắng] (chỉ phương án hợp thành, cây trống)

const VARIANTS := [
	# tên, HP yêu, sát thương yêu, thưởng gốc, thưởng mỗi đợt, cây đầy?
	# (số yêu theo đợt dùng mặc định VK.COUNT_PER_WAVE)
	["Mặc định, cây trống", 3.25, 1.0, 15, 4, false],
	["Mặc định, cây đầy", 3.25, 1.0, 15, 4, true],
	["Yêu ×3 / ×1, cây trống", 3.0, 1.0, 15, 4, false],
	["Yêu ×3 / ×1, cây đầy", 3.0, 1.0, 15, 4, true],
	["Yêu ×3,5 / ×1, cây trống", 3.5, 1.0, 15, 4, false],
	["Yêu ×3,5 / ×1, cây đầy", 3.5, 1.0, 15, 4, true],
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
	print("%-36s %7s %8s %9s %9s %8s %9s" % ["Phương án", "Thắng", "Hợp/ván", "Tu vi max", "Kết Đan", "Đợt TB", "Thua/ván"])
	for v in VARIANTS:
		Battle.ENEMY_HP_MULT = v[1]
		Battle.ENEMY_DMG_MULT = v[2]
		Game.WAVE_REWARD_BASE = v[3]
		Game.WAVE_REWARD_PER = v[4]
		var wins := 0
		var merges := 0
		var maxpts := 0
		var kd := 0
		var waves := 0
		var lost := 0
		for s in range(1, N + 1):
			var G = Bot.play(s, full_mods if v[5] else {})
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
	print("\n%-26s %8s %8s" % ["Skill (cây trống)", "Số ván", "Thắng"])
	var rows := skill_stats.keys()
	rows.sort_custom(func(x, y): return float(skill_stats[x][1]) / skill_stats[x][0] > float(skill_stats[y][1]) / skill_stats[y][0])
	for id in rows:
		print("%-26s %8d %7.1f%%" % [id, skill_stats[id][0], 100.0 * skill_stats[id][1] / skill_stats[id][0]])
	quit()
