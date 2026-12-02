extends SceneTree
## Thử cân bằng hợp thành: godot --headless --path godot -s res://tests/balance.gd

const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
var full_mods := {}
const N := 300

const VARIANTS := [
	# tên, bonus, TC, KĐ, giá, HP yêu, hợp?, st yêu, cây đầy?
	["Không hợp, yêu ×1,8 HP ×1,4 st", 0.20, 2, 4, 1, 1.8, false, 1.4, false],
	["+20% tốn 1, yêu ×1,8 / ×1,4", 0.20, 2, 4, 1, 1.8, true, 1.4, false],
	["+20% tốn 1, yêu ×1,8 / ×1,4, CÂY ĐẦY", 0.20, 2, 4, 1, 1.8, true, 1.4, true],
	["+20% tốn 1, yêu ×2 / ×1,5", 0.20, 2, 4, 1, 2.0, true, 1.5, false],
	["+20% tốn 1, yêu ×2 / ×1,5, CÂY ĐẦY", 0.20, 2, 4, 1, 2.0, true, 1.5, true],
	["+15% tốn 1, yêu ×1,8 / ×1,4", 0.15, 2, 4, 1, 1.8, true, 1.4, false],
	["+15% tốn 1, yêu ×1,8 / ×1,4, CÂY ĐẦY", 0.15, 2, 4, 1, 1.8, true, 1.4, true],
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
	print("%-36s %7s %8s %9s %9s %8s" % ["Phương án", "Thắng", "Hợp/ván", "Tu vi max", "Kết Đan", "Đợt TB"])
	for v in VARIANTS:
		Game.PTS_BONUS = v[1]
		Game.TRUC_CO_PTS = v[2]
		Game.KET_DAN_PTS = v[3]
		Battle.ENEMY_HP_MULT = v[5]
		Battle.ENEMY_DMG_MULT = v[7]
		var wins := 0
		var merges := 0
		var maxpts := 0
		var kd := 0
		var waves := 0
		for s in range(1, N + 1):
			var G = play(s, v[6], full_mods if v[8] else {})
			if G.result == "win":
				wins += 1
			merges += G.stats.merges
			var mp := 1
			for u in G.units:
				mp = maxi(mp, u.pts)
			maxpts += mp
			if not G.stats.ket_dan.is_empty():
				kd += 1
			waves += 6 if G.result == "win" else G.wave
		print("%-36s %6.1f%% %8.2f %9.2f %8.1f%% %8.2f" % [v[0], 100.0 * wins / N, float(merges) / N, float(maxpts) / N, 100.0 * kd / N, float(waves) / N])
	quit()


func play(s: int, do_merge: bool, md: Dictionary):
	var G = Game.new(s, md)
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		if G.phase == "relic":
			for r in ["tu", "luyen", "bat"]:
				if not G.relics.has(r):
					G.pick_relic(r)
					break
			continue
		while G.stones >= G.spin_cost() and G.stones > 0:
			G.spin()
		if do_merge:
			var merged := true
			while merged:
				merged = false
				for u in G.units:
					for o in G.units:
						if u.id != o.id and G.can_merge(u.id, o.id) and u.pts >= o.pts:
							G.merge(u.id, o.id)
							merged = true
							break
					if merged:
						break
		# đệ tử tự ra sân khi chiêu mộ (không còn Tàng Kinh Các): bot giữ nguyên chỗ đứng
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G
