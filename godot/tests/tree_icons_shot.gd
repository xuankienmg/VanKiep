extends SceneTree
## Dùng hồ sơ thử riêng trước khi _ready chạy, không đọc hoặc ghi hồ sơ người chơi.

const Meta = preload("res://scripts/meta.gd")
var main
var output := ProjectSettings.globalize_path("res://../output/2026-12-05_skill_icons")


func _initialize() -> void:
	if "--dial" in OS.get_cmdline_user_args():
		output = ProjectSettings.globalize_path("res://../output/thien-ban")
		DirAccess.make_dir_recursive_absolute(output)
	call_deferred("capture")


func snap(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(output.path_join(file_name))
	if err != OK:
		push_error("Không ghi được ảnh: " + file_name)
		quit(1)
	print("Đã chụp: " + file_name)
	var layout := {"nodes": [], "captions": []}
	for n in main.meta.tree.nodes:
		var p: Vector2 = main.tv.to_screen(main.tv.node_pos(n))
		layout.nodes.append({"id": n.id, "x": p.x, "y": p.y, "r": main.tv.node_size(n) * main.tv.zoom / 2.0})
	for caption in main.tv._layout_captions():
		var extent: Vector2 = caption.paragraph.get_size()
		layout.captions.append({"id": caption.id, "x": caption.origin.x, "y": caption.origin.y, "w": extent.x, "h": extent.y})
	var file := FileAccess.open(output.path_join(file_name.trim_suffix(".png") + "-layout.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(layout))


func capture() -> void:
	main = load("res://main.tscn").instantiate()
	var test_path := output.path_join("test-profile-%d.json" % Time.get_ticks_usec())
	main.meta = Meta.new(test_path)
	root.add_child(main)
	if main.meta.save_path != test_path or main.meta.save_path == Meta.SAVE_PATH:
		push_error("Cần hồ sơ thử riêng")
		quit(1)
		return
	main.meta.owned = ["goc", "kim.thien_co", "pt.lam_moi_re", "cc.luyen_the", "moc.ngo_tinh", "tm.them_de_tu", "kim.tu_bao"]
	main.tv.meta = main.meta
	main.tv.selected = "moc.ngo_tinh"
	main.show_screen("tree")
	await process_frame
	main.tv.fit_pending = false
	main.tv.zoom = 1.0
	main.tv.offset = Vector2.ZERO
	main.render_tree()
	await snap("tree-center.png")
	main.tv.reset_view()
	await snap("tree-overview.png")
	if "--dial" in OS.get_cmdline_user_args():
		main.meta.dao_van = 100
		main.tree_search.text = "Đạo Tâm"
		main._tree_filter_update()
		main._tree_next()
		assert(main.tv.selected == "hs.dao_van")
		main.tree_search.text = ""
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		right.pressed = true
		right.position = main.tv.to_screen(main.tv.node_pos(main.meta.nodes["hs.dao_van"]))
		main.tv._gui_input(right)
		assert(main.meta.target == "hs.dao_van")
		main.tv._gui_input(right)
		assert(main.meta.target == "")
		main.tv._gui_input(right)
		main.tv.reset_view()
		main.render_tree()
		await snap("tree-route.png")
		var buy = main.t_detail.get_child(-1)
		assert(buy is Button and not buy.disabled)
		buy.pressed.emit()
		main.tv.set_process(false)
		var times: Dictionary = main.tv._arrivals
		assert(times["goc"] == 0.0)
		for key in main.tv._links:
			for parent in main.tv._links[key]:
				assert(times[parent] < times[key])
		main.tv._process(main.tv.STEP_TIME * 2.5)
		await snap("tree-light-path.png")
		main.tv._process(times["hs.dao_van"] - main.tv._elapsed + 0.18)
		await snap("tree-light-final.png")
		main.tv._process(1.0)
		assert(times.is_empty())
		main.tv.set_process(true)
		var restored := Meta.new(test_path)
		assert(restored.is_owned("hs.dao_van") and restored.target == "")
		main.tree_filter.select(1)
		main._tree_filter_update()
		assert(main.tree_results.size() > 0)
		for key in main.tree_results:
			assert(main.meta.can_unlock_route(key))
		for key in main.tree_results:
			if main.meta.can_unlock(key):
				main.tv.selected = key
				main.render_tree()
				main.t_detail.get_child(-1).pressed.emit()
				assert(main.tv._arrivals.size() == 1 and main.tv._arrivals[key] == 0.0)
				main.tv._process(1.0)
				break
		main.tree_filter.select(0)
		for n in main.meta.tree.nodes:
			main.tv.selected = n.id
			main.render_tree()
		var left := InputEventMouseButton.new()
		left.button_index = MOUSE_BUTTON_LEFT
		left.pressed = true
		main.tv._gui_input(left)
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(12, 0)
		main.tv._gui_input(motion)
		assert(main.tv.mouse_default_cursor_shape == Control.CURSOR_DRAG)
		left.pressed = false
		main.tv._gui_input(left)
		assert(main.tv.mouse_default_cursor_shape == Control.CURSOR_ARROW)
		print("Thiên Bàn: đã kiểm tra tìm kiếm, lọc, kéo, ghim và mở lộ trình.")
	main.tv.zoom = 1.2
	main.tv.selected = "cc.kiem_toc"
	main.tv.offset = -(main.tv.node_pos(main.meta.nodes["cc.kiem_toc"]) - main.tv.CENTER) * main.tv.zoom
	main.render_tree()
	await snap("tree-locked-detail.png")
	root.size = Vector2i(1280, 720)
	await process_frame
	main.tv.zoom = 0.85
	main.tv.offset = Vector2.ZERO
	main.tv.selected = "kim.thien_co"
	main.render_tree()
	await snap("tree-1280.png")
	if "--dial" in OS.get_cmdline_user_args():
		main.meta.dao_van = 999
		for skill in main.meta.tree.nodes:
			if String(skill.id).begins_with("tp."):
				main.meta.unlock(skill.id)
		main.tv.selected = "tp.bagua"
		main.tv.reset_view()
		main.render_tree()
		await snap("tree-formations.png")
		main.start_run()
		main.G.units.clear()
		for i in 3:
			var u = main.G.make_unit("kiem")
			u.pos = 1.0 + i
			u.row = 1.0
			main.G.units.append(u)
		main.G.formation_focus = "line"
		main.render_play()
		await snap("tree-line.png")
		for i in 6:
			for node in main.meta.tree.nodes:
				main.meta.unlock(node.id)
		main.meta.way = "arts"
		main.meta.variant = true
		main.meta.trials = ["kn.blood","kn.storm","kn.boss"]
		main.meta.save_profile()
		var loaded := Meta.new(test_path)
		assert(loaded.variant and loaded.peak == loaded.tree.nodes.filter(func(n): return n.id != "goc" and not loaded.is_soon(n.id)).size() and loaded.way == "arts" and loaded.run_mods().trial_bonus == 90)
		main.show_screen("home")
		main._open_paths()
		await snap("tree-paths.png")
		main.paths_layer.hide()
		main.show_screen("tree")
		main.tv.selected = "kn.boss"
		main.tv.reset_view()
		main.render_tree()
		await snap("tree-trials.png")
		main.start_run()
		var disciple = main.G.units[0]
		disciple.realm = 1
		disciple.pts = 6
		var key = disciple.skills.keys()[0]
		disciple.skills[key] = 3
		main.G.sel = disciple.id
		assert(main.G.evolve_passive(disciple.id,key))
		main.render_play()
		await snap("tree-evolution.png")
		main.meta.way = ""
		main.meta.trials = []
		main.meta.save_profile()
		main.show_screen("home")
		await snap("tree-schools-home.png")
		main.start_run()
		main.G.units.clear()
		var index := 0
		for sect in ["thu","tran","khoi"]:
			var u = main.G.make_unit(sect)
			u.pos = [1.4,2.8,1.2][index]
			u.row = [0.0,1.0,2.0][index]
			u.tk = ["thu.thu_hong","tran.phong_an","khoi.lien_no"][index]
			main.G.units.append(u)
			main.G.sel = u.id
			index += 1
		main.render_play()
		await snap("tree-schools.png")
		main.start_battle()
		for tick in 7:
			main.bview.battle.step()
		await snap("tree-companions.png")
	main.queue_free()
	await process_frame
	await process_frame
	quit()
