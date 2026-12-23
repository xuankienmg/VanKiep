extends "res://scripts/ui/ui_base.gd"
## Màn hình chính.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_stage → ui_dock → ui_play → ui_admin → main).


# ================= MÀN HÌNH CHÍNH =================
const Paths = preload("res://scripts/paths.gd")
var paths_button: Button
var paths_layer: ColorRect
var paths_body: VBoxContainer
var draft_way := ""
var draft_trials := []
var draft_variant := false
var draft_ultimate := false


func _build_home() -> void:
	home = full(Control.new())
	add_child(home)
	var bg := full(TextureRect.new())
	bg.texture = VK.tex(VK.BG_HOME)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home.add_child(bg)
	var dim := full(ColorRect.new())
	dim.color = Color(0.067, 0.055, 0.047, 0.35)
	home.add_child(dim)
	var cc := full(CenterContainer.new())
	home.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 430
	cc.add_child(v)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 16)
	v.add_child(title_row)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(C_RED, C_RED, 0, 8, 6))
	seal.add_child(label("劫", 40, Color(0.96, 0.9, 0.81)))
	seal.size_flags_vertical = SIZE_SHRINK_CENTER
	title_row.add_child(seal)
	var t := label(Txt.t("ui.home.title"), 60, C_GOLD)
	t.add_theme_font_override("font", logo_font)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	title_row.add_child(t)
	var sub := label(Txt.t("ui.home.slogan"), 16, Color(0.85, 0.8, 0.72))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	v.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size.y = 40
	v.add_child(sp)
	home_resume_btn = primary(btn("", resume_run))
	home_resume_btn.custom_minimum_size = Vector2(430, 60)
	home_resume_btn.add_theme_font_size_override("font_size", 19)
	v.add_child(home_resume_btn)
	# ◇ Truyền Nhân: chọn môn của đệ tử khởi đầu (nút dựng lại trong render_home)
	home_sect_row = HBoxContainer.new()
	home_sect_row.alignment = BoxContainer.ALIGNMENT_CENTER
	home_sect_row.add_theme_constant_override("separation", 6)
	v.add_child(home_sect_row)
	var go := primary(btn(Txt.t("ui.home.start"), func():
		if G == null:
			start_run()
		else:
			_confirm_drop_run("ui.drop.new", start_run)))
	home_start_btn = go
	go.custom_minimum_size = Vector2(430, 60)
	go.add_theme_font_size_override("font_size", 19)
	v.add_child(go)
	paths_button = btn("", _open_paths)
	paths_button.custom_minimum_size.y = 44
	v.add_child(paths_button)
	paths_layer = full(ColorRect.new())
	paths_layer.color = Color(0.02,0.035,0.055,0.9)
	paths_layer.visible = false
	paths_layer.theme = Theme.new()
	paths_layer.theme.default_font = TreeView.CAPTION_FONT
	paths_layer.theme.default_font_size = 16
	home.add_child(paths_layer)
	var center := full(CenterContainer.new())
	paths_layer.add_child(center)
	paths_body = panel(center,"")
	paths_body.custom_minimum_size.x = 1120
	home_tree_btn = btn("", func(): show_screen("tree"))
	home_tree_btn.custom_minimum_size.y = 52
	home_tree_btn.icon = VK.tex(VK.ICON_DAO_VAN)
	home_tree_btn.expand_icon = false
	home_tree_btn.add_theme_constant_override("icon_max_width", 30)
	home_tree_btn.add_theme_font_size_override("font_size", 16)
	home_tree_btn.add_theme_stylebox_override("normal", box(Color(0.106, 0.086, 0.071, 0.92), Color(0.42, 0.29, 0.13), 1, 8, 10))
	v.add_child(home_tree_btn)
	var mb := _mute_button()
	mb.custom_minimum_size.y = 40
	var options := HBoxContainer.new()
	v.add_child(options)
	mb.size_flags_horizontal = SIZE_EXPAND_FILL
	options.add_child(mb)
	var settings := btn(Txt.t("ui.home.options"), presentation_options)
	settings.size_flags_horizontal = SIZE_EXPAND_FILL
	options.add_child(settings)
	var quit := btn(Txt.t("ui.home.quit"), func(): get_tree().quit())
	quit.custom_minimum_size.y = 46
	quit.add_theme_stylebox_override("normal", box(Color(0.067, 0.055, 0.047, 0.7), C_LINE, 1, 8, 10))
	v.add_child(quit)
	var foot := label(Txt.t("ui.home.foot", {"n": Game.WAVE_COUNT}), 12, Color(0.85, 0.8, 0.72))
	foot.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	foot.position += Vector2(24, -30)
	foot.add_theme_constant_override("outline_size", 5)
	foot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	home.add_child(foot)


func render_home() -> void:
	home_resume_btn.visible = G != null
	if G != null:
		home_resume_btn.text = Txt.t("ui.home.resume", {"n": int(G.wave)})
		primary(home_start_btn, C_PANEL2, C_TEXT) # còn ván dở: nút vàng là Tiếp tục
	else:
		primary(home_start_btn)
	var path_name: String = Paths.way_name(meta.way) if Paths.WAYS.has(meta.way) else Txt.t("ui.home.no_way")
	paths_button.text = Txt.t("ui.home.paths", {"rank": Paths.rank_name(Paths.rank(meta.peak)), "way": path_name, "n": meta.trials.size(), "pct": int(meta.run_mods().trial_bonus)})
	home_tree_btn.text = Txt.t("ui.home.tree", {"n": int(meta.dao_van)})
	_render_home_sects()
	if not meta.refund_notes.is_empty():
		# Cây kĩ năng đổi phiên bản: báo các nút đã được hoàn Đạo Vận (một lần).
		var dlg := AcceptDialog.new()
		dlg.title = Txt.t("ui.refund.title")
		dlg.dialog_text = Txt.t("ui.refund.text") + "\n\n• " + "\n• ".join(meta.refund_notes)
		dlg.ok_button_text = Txt.t("ui.refund.ok")
		dlg.confirmed.connect(dlg.queue_free)
		dlg.canceled.connect(dlg.queue_free)
		add_child(dlg)
		dlg.popup_centered()
		meta.refund_notes = []


## ◇ Truyền Nhân: hàng chọn môn khởi đầu (chỉ hiện khi đã mở nút). Môn đang chọn tô vàng.
func _render_home_sects() -> void:
	home_sect_row.visible = meta.mods().get("choose_starter_sect", false)
	clear(home_sect_row)
	if not home_sect_row.visible:
		return
	var sects := VK.available_sects(meta.mods())
	if not sects.has(starter_sect):
		starter_sect = ""
	var cur: String = starter_sect if starter_sect != "" else "the"
	var lb := label(Txt.t("ui.home.starter"), 15, Color(0.94, 0.88, 0.78))
	lb.add_theme_constant_override("outline_size", 5)
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lb.size_flags_vertical = SIZE_SHRINK_CENTER
	home_sect_row.add_child(lb)
	for k in sects:
		var key: String = k
		var b := btn(VK.sect_short(key), func():
			starter_sect = key
			render_home())
		b.custom_minimum_size = Vector2(64, 36)
		b.tooltip_text = Txt.t("ui.home.starter_tip", {"sect": VK.sect_name(key)})
		if key == cur:
			primary(b)
		home_sect_row.add_child(b)


func _open_paths() -> void:
	draft_variant = meta.variant
	draft_ultimate = meta.ultimate
	draft_way = meta.way
	draft_trials = meta.trials.duplicate()
	paths_layer.visible = true
	_render_paths()


func _select_path(key: String) -> void:
	draft_variant = false
	draft_way = "" if draft_way == key else key
	_render_paths()


func _toggle_trial(id: String) -> void:
	if draft_trials.has(id):
		draft_ultimate = false
		draft_trials.erase(id)
	else:
		draft_trials.append(id)
	_render_paths()


func _path_card(parent: Control, title: String, desc: String, active: bool, enabled: bool, callback: Callable) -> void:
	var card := btn("",callback,enabled)
	card.custom_minimum_size.y = 54
	card.add_theme_stylebox_override("normal",box(Color("#183738") if active else Color("#182128"),C_GOLD if active else C_LINE,1,6,4))
	card.add_theme_stylebox_override("disabled",box(Color("#16191c"),C_LINE,1,6,4))
	parent.add_child(card)
	var content := full(VBoxContainer.new())
	content.offset_left = 12
	content.mouse_filter = MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(content)
	var name_line := label(("●  " if active else "○  ")+title,13,C_GOLD if enabled else Color("#aeaba3"))
	content.add_child(name_line)
	var info := label(desc,11,Color("#e2e5e6") if enabled else Color("#adaaa4"))
	info.clip_text = true
	content.add_child(info)
	card.tooltip_text = title + "\n" + desc


func _render_paths() -> void:
	clear(paths_body)
	paths_body.add_child(heading(Txt.t("ui.paths.title", {"progress": Paths.progress(meta.peak)}),23))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",18)
	paths_body.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col in [left,right]:
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		columns.add_child(col)
	left.add_child(label(Txt.t("ui.paths.way_head" if meta.peak >= 50 else "ui.paths.way_locked"),14,C_GOLD))
	right.add_child(label(Txt.t("ui.paths.trial_head"),14,C_GOLD))
	for key in Paths.WAYS:
		_path_card(left,Paths.way_name(key),Txt.t("way." + key),draft_way == key,meta.peak >= 50,_select_path.bind(key))
	for skill in meta.tree.nodes:
		if not skill.has("trial"):
			continue
		var enabled: bool = meta.is_owned(skill.id) and (skill.id != "kn.boss" or meta.peak >= 70)
		var title := Txt.t("ui.paths.trial" if enabled else "ui.paths.trial_locked", {"name": Meta.node_name(skill), "pct": int(skill.trial)})
		_path_card(right,title,Txt.t("trial." + skill.id),draft_trials.has(skill.id),enabled,_toggle_trial.bind(skill.id))
	if meta.peak >= 90:
		var subtitle := Txt.t("ui.paths.variant_none")
		if draft_way != "":
			subtitle = ("● " if draft_variant else "○ ") + Txt.t("ui.paths.variant", {"effect": Txt.t("way_variant." + draft_way)})
		var variation := btn(subtitle,func():
			draft_variant = not draft_variant
			_render_paths(), draft_way != "")
		variation.add_theme_font_size_override("font_size",13)
		left.add_child(variation)
		if meta.peak >= 100:
			var toggle := btn(("● " if draft_ultimate else "○ ") + Txt.t("ui.paths.ultimate"),func():
				draft_ultimate = not draft_ultimate
				_render_paths(),draft_trials.size()==8)
			toggle.add_theme_font_size_override("font_size",13)
			right.add_child(toggle)
	var footer := HBoxContainer.new()
	paths_body.add_child(footer)
	var rules := Paths.configure(meta,draft_way,draft_trials)
	footer.add_child(label(Txt.t("ui.paths.bonus", {"pct": int(rules.trial_bonus)}),13,C_GOLD))
	footer.add_spacer(false)
	footer.add_child(btn(Txt.t("ui.paths.clear"),func():
		draft_way = ""
		draft_variant = false
		draft_ultimate = false
		draft_trials.clear()
		_render_paths()))
	footer.add_child(btn(Txt.t("ui.paths.cancel"),func(): paths_layer.hide()))
	footer.add_child(primary(btn(Txt.t("ui.paths.apply"),func():
		meta.variant = draft_variant
		meta.ultimate = draft_ultimate
		meta.way = draft_way
		meta.trials = draft_trials.duplicate()
		meta.save_profile()
		paths_layer.hide()
		render_home())))
