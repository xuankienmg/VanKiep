extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/hover_test.gd
## Trong trận, rê chuột vào ô cổ vật / thẻ đệ tử thì tooltip hiện và giữ nguyên (ô không bị dựng lại liên tục).

const Meta = preload("res://scripts/meta.gd")

var main
var f := 0
var icon: Control
var card: Control
var pair_ids: Array = []
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	main.meta = Meta.new("") # không đụng hồ sơ người chơi
	root.add_child(main)


func tooltip_shown() -> bool:
	return root.find_children("*", "PopupPanel", true, false).any(func(p): return p.visible and p.theme_type_variation == &"TooltipPanel")


## Popup đang hiện đã được TipCard dựng lại (không còn nhãn trần), và chữ khớp control.
func tooltip_dressed() -> bool:
	return root.find_children("*", "PopupPanel", true, false).any(func(p): return p.visible and p.theme_type_variation == &"TooltipPanel" \
		and p.get_child_count() > 0 and p.get_children().any(func(c): return c is VBoxContainer and c.get_child_count() > 1))


func hover(c: Control) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * c.get_global_rect().get_center()
	ev.global_position = ev.position
	ev.relative = Vector2(1, 1)
	root.push_input(ev)


func _process(_d: float) -> bool:
	f += 1
	match f:
		5:
			main.start_run()
			main.G.shop.relics.add("kiem_y_phu")
			main.start_battle()
			check(main.bview.battle != null, "Đã vào trận")
		15:
			icon = main.p_relics.get_child(0)
			hover(icon)
		30:
			check(is_instance_valid(icon), "Ô cổ vật giữ nguyên qua các khung trong trận")
			check(tooltip_shown(), "Tooltip cổ vật hiện trong trận")
			check(tooltip_dressed(), "Tooltip cổ vật dùng thẻ chung")
			main.G.shop.relics.add("kim_cang_phu")
			main.G.shop.active.append({"id": "cuong_phong_phu", "sect": "", "dur": "waves", "left": 2}) # bùa không lên thanh cổ vật
		33:
			check(main.p_relics.get_child_count() == main.G.shop.relics.owned.size(), "Thêm cổ vật thì thanh cập nhật")
			var pair: Dictionary = main.Shop.Relics.pairs().values()[0]
			for id in [pair.a, pair.b]:
				if not main.G.shop.relics.has(id):
					main.G.shop.relics.add(id)
			pair_ids = [pair.a, pair.b]
		35:
			hover(main.relic_nodes[pair_ids[0]])
		37:
			var a: Control = main.relic_nodes[pair_ids[0]]
			var b: Control = main.relic_nodes[pair_ids[1]]
			check(a.modulate != Color.WHITE, "Cổ vật đang trỏ sáng lên")
			check(b.modulate == Color.WHITE, "Cổ vật cộng hưởng không sáng thay")
			check(b.get_node("star").scale.x > 1.0, "Cổ vật cộng hưởng phóng to dấu ✦")
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png("user://ui_relic_hover.png")
		40:
			card = main.roster_row.get_child(0)
			hover(card)
		45:
			var unit = main.bview.battle.units[0]
			unit.hp = unit.max_hp * 0.5
			main.strip_t = 0.0 # tới nhịp cập nhật thẻ đội hình
		50:
			main.strip_t = 0.0
		55:
			check(is_instance_valid(card), "Thẻ đệ tử giữ nguyên qua các nhịp cập nhật trong trận")
			check(tooltip_shown(), "Tooltip đệ tử hiện trong trận")
			check(tooltip_dressed(), "Tooltip đệ tử dùng thẻ chung")
			var now: Control = main.roster_row.get_child(0)
			var bar: ProgressBar = now.find_children("*", "ProgressBar", true, false)[0]
			check(bar.value < 0.9, "Thanh máu trên thẻ vẫn cập nhật (%.2f)" % bar.value)
			check(now.tooltip_text.contains(main.VK.sect_name(main.G.units[0].sect)), "Tooltip thẻ có thông tin đệ tử")
			print("FAILS: ", fails)
			quit(1 if fails > 0 else 0)
	return false
