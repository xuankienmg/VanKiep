extends SceneTree
## Chụp riêng cây và chi tiết với hồ sơ trong bộ nhớ, không sửa tiến trình người chơi.

const Meta = preload("res://scripts/meta.gd")
var main
var output := ProjectSettings.globalize_path("res://../output/2026-12-05_skill_icons")


func _initialize() -> void:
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
	root.add_child(main)
	main.meta = Meta.new("")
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
	quit()
