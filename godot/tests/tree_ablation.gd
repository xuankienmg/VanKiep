extends SceneTree
## Đo đóng góp từng nút cây kĩ năng: cây đầy bỏ một nút (kèm các nút cần nó) → tỉ lệ thắng.
## Chạy: godot --headless --path godot -s res://tests/tree_ablation.gd
## Cây đầy thắng ~100% ở sức yêu mặc định thì bỏ nút nào cũng vẫn ~100% (bão hoà) → đo ở sức yêu
## làm cây đầy thắng ~50–70% (ABL_HP / ABL_DMG); dòng "Cây đầy" in ra phải nằm trong khoảng đó mới đọc được.

const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
const Bot = preload("res://tests/bot.gd")
const N := 200
const ABL_HP := 40.0 # sức yêu khi đo (không đổi giá trị mặc định của game)
const ABL_DMG := 10.0


func rate(mods: Dictionary) -> float:
	var w := 0
	for s in range(1, N + 1):
		if Bot.play(s, mods).result == "win":
			w += 1
	return 100.0 * w / N


## Mở mọi nút trừ skip (nút cần skip làm tiền đề cũng không mở được).
func tree_mods(skip: String) -> Dictionary:
	var mt = Meta.new("")
	mt.dao_van = 999
	var ch := true
	while ch:
		ch = false
		for n in mt.tree.nodes:
			if n.id != skip and mt.unlock(n.id):
				ch = true
	return mt.mods()


func _init() -> void:
	Battle.ENEMY_HP_MULT = ABL_HP
	Battle.ENEMY_DMG_MULT = ABL_DMG
	var ids: Array = []
	for n in Meta.new("").tree.nodes:
		if n.id != "goc":
			ids.append(n.id)
	var full := rate(tree_mods(""))
	print("Sức yêu khi đo: ×%.1f máu / ×%.1f sát thương" % [ABL_HP, ABL_DMG])
	print("Cây trống: %.1f%%   Cây đầy: %.1f%%" % [rate({}), full])
	print("%-26s %10s %8s" % ["Nút", "Đầy − nút", "Δ"])
	var rows: Array = []
	for id in ids:
		var r := rate(tree_mods(id))
		rows.append([id, r, full - r])
	rows.sort_custom(func(a, b): return a[2] > b[2])
	for r in rows:
		print("%-26s %9.1f%% %+7.1f" % [r[0], r[1], r[2]])
	quit()
