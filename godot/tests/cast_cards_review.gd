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
	var ult_path := ProjectSettings.globalize_path("res://../output/ult_cards/")
	DirAccess.make_dir_recursive_absolute(ult_path)
	for sect in ["kiem","the","dan","loi","thu","tran","khoi"]:
		var group := Control.new()
		ui.add_child(group)
		var col := 0
		for id in A.pool(sect):
			var u := {"id":1, "sect":sect, "tk":id, "realm":0}
			var info := A.unit_preview(u, A.unit_lv(u))
			var art := ui._cast_image(u,id)
			var tip := ui._choice_card(null,A.tk_name(id),"Tuyệt kỹ",Color("88d5ff"),art,
				"Luyện Khí · Hồi chiêu " + info.cd,ui._skill_values(info.detail),"",484,false,false,214)
			var encounter := ui._encounter_card(u,id,col == 1)
			u.realm = 1
			var p := ui._transform_comparison(u,"tkh",1)
			var upgrade := ui._choice_card(Button.new(),p.title,p.badge,Color("d7a4ff"),ui._cast_image(u,id,true),p.sub,p.detail,"Hoá tuyệt kỹ",398)
			u.tk_hoa = true
			var evolved := A.unit_preview(u, A.unit_lv(u))
			var hoa_tip := ui._choice_card(null,A.unit_tk_name(u),"Tuyệt kỹ · Hoá",Color("d7a4ff"),ui._cast_image(u,id),
				"Trúc Cơ · Hồi chiêu " + evolved.cd,ui._skill_values(evolved.detail),"",484,false,false,214)
			for card in [tip, encounter, upgrade, hoa_tip]:
				group.add_child(card)
				card.position = Vector2(col*500 + (500-card.custom_minimum_size.x)/2, [8,510,1170,1800][card.get_index()%4])
			col += 1
		col = 0
		for id in VK.ULTS:
			var d: Dictionary = VK.ULTS[id]
			if d.sect != sect:
				continue
			var pick := ui._ult_card(id, Button.new())
			var preview := ui._choice_card(null,VK.ult_name(id),"Thần thông",ui.C_GOLD,ui._skill_art(id),
				VK.sect_name(sect),ui._skill_values(VK.ult_desc(id)),"",484,false,true,214)
			for card in [pick, preview]:
				group.add_child(card)
				card.position = Vector2(col*500 + (500-card.custom_minimum_size.x)/2, 2410 if card==pick else 2970)
			col += 1
		for i in 5:
			await process_frame
			for card in group.get_children():
				card.reset_size()
		await process_frame
		await RenderingServer.frame_post_draw
		for card in group.get_children():
			var body = card.get_child(0)
			var desc = body.get_child(4)
			var figure = body.get_child(0).get_child(0)
			var ult: bool = card.position.y >= 2400
			var max_y: int = [510,1170,1800,2400][card.get_index()%4]
			if ult:
				max_y = 2970 if card.position.y < 2970 else vp.size.y
				if not figure.texture.resource_path.ends_with("_ult_cast.png"):
					failures += 1
					push_error("Sai tranh thần thông %s" % sect)
			elif figure.texture.resource_path.ends_with("_hoa_cast.png") != (card.get_index()%4 >= 2):
				failures += 1
				push_error("Sai tranh Hoá %s" % sect)
			if figure.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED or absf(figure.size.y - figure.size.x * figure.texture.get_height() / figure.texture.get_width()) > 1.0:
				failures += 1
				push_error("Sai tỉ lệ tranh %s" % sect)
			if desc.get_content_height() > desc.size.y or card.get_rect().end.y > max_y:
				failures += 1
				push_error("Tràn thẻ %s %s" % [sect, card.get_rect()])
		var shot := vp.get_texture().get_image()
		if shot.get_region(Rect2i(0,2400,1500,1100)).save_png(ult_path + sect + ".png") != OK:
			failures += 1
			push_error("Không lưu được ảnh thần thông %s" % sect)
		if shot.get_region(Rect2i(0,0,1500,2400)).save_png(path + sect + ".png") != OK:
			failures += 1
			push_error("Không lưu được ảnh %s" % sect)
		print(sect, " · ", group.get_child_count(), " thẻ")
		group.queue_free()
	print("FAILS: ", failures)
	quit(1 if failures else 0)
