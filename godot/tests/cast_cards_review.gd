extends SceneTree

# Chạy với trình dựng đồ hoạ, không dùng --headless.
const UI = preload("res://scripts/ui/ui_result.gd")
const A = preload("res://scripts/actives.gd")
const VK = preload("res://scripts/data.gd")

func _initialize():
	review.call_deferred()

func review():
	var failures := 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1500, 3500)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var ui := UI.new()
	vp.add_child(ui)
	ui._build_theme()
	var path := ProjectSettings.globalize_path("res://../output/cast_cards/")
	DirAccess.make_dir_recursive_absolute(path)
	for sect in ["kiem","the","dan","loi","thu","tran","khoi"]:
		var group := Control.new()
		ui.add_child(group)
		var col := 0
		for id in A.pool(sect):
			var u := {"id":1, "sect":sect, "tk":id, "realm":0}
			var info := A.unit_preview(u, A.unit_lv(u))
			var art := ui._cast_image(u,id)
			var tip := ui._preview_card(A.tk_name(id),"Tuyệt kỹ",Color("88d5ff"),art,
				"Luyện Khí · Hồi chiêu " + info.cd,ui._skill_values(info.detail))
			u.realm = 1
			u.realm = 1
			u.tk_hoa = true
			u.tk_hoa = true
			var evolved := A.unit_preview(u, A.unit_lv(u))
			var hoa_tip := ui._preview_card(A.unit_tk_name(u),"Tuyệt kỹ · Hoá",Color("d7a4ff"),ui._cast_image(u,id),
				"Trúc Cơ · Hồi chiêu " + evolved.cd,ui._skill_values(evolved.detail))
			for card in [tip, hoa_tip]:
				group.add_child(card)
				card.position = Vector2(col*500 + (500-card.custom_minimum_size.x)/2, [8,1800][card.get_index()%2])
			col += 1
		for i in 5:
			await process_frame
			for card in group.get_children():
				card.reset_size()
		await process_frame
		await RenderingServer.frame_post_draw
		for card in group.get_children():
			var body = card.get_child(0)
			var desc = body.get_child(body.get_child_count() - 1)
			var figure = body.get_child(0).get_child(0)
			var max_y: int = [1800,2400][card.get_index()%2]
			if ui._is_cast_art(figure.texture) and figure.texture.resource_path.ends_with("_hoa_cast.png") != (card.get_index()%2 == 1):
				failures += 1
				push_error("Sai tranh Hoá %s" % sect)
			if ui._is_cast_art(figure.texture) and (figure.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED or absf(figure.size.y - figure.size.x * figure.texture.get_height() / figure.texture.get_width()) > 1.0): # chiêu chưa có tranh riêng dùng ảnh lùi, không xét tỉ lệ
				failures += 1
				push_error("Sai tỉ lệ tranh %s" % sect)
			if desc.get_content_height() > desc.size.y or card.get_rect().end.y > max_y:
				failures += 1
				push_error("Tràn thẻ %s %s" % [sect, card.get_rect()])
		var shot := vp.get_texture().get_image()
		if shot.get_region(Rect2i(0,0,1500,2400)).save_png(path + sect + ".png") != OK:
			failures += 1
			push_error("Không lưu được ảnh %s" % sect)
		print(sect, " · ", group.get_child_count(), " thẻ")
		group.queue_free()
	print("FAILS: ", failures)
	quit(1 if failures else 0)
