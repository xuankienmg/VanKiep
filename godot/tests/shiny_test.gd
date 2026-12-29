extends SceneTree

const Game = preload("res://scripts/game.gd")
const Save = preload("res://scripts/run_save.gd")
const UI = preload("res://scripts/play_ui.gd")

const VK = preload("res://scripts/data.gd")
const Reveal = preload("res://scripts/ui/eclipse_reveal.gd")
const View = preload("res://scripts/battle_view.gd")

func _init() -> void:
	_check.call_deferred()

func _check() -> void:
	for sect in VK.SECT:
		var unit := {"sect": sect}
		assert(VK.portrait_texture(unit) == VK.tex(VK.SECT[sect].portrait))
		unit.shiny = true
		var art := VK.portrait_texture(unit)
		var base := VK.tex(VK.SECT[sect].portrait)
		assert(art != base and art.get_size() == base.get_size())
		assert(art == VK.portrait_texture(unit))
		var original := base.get_image()
		var variant := art.get_image()
		assert(original.get_region(Rect2i(0, 0, 512, 170)).get_data() == variant.get_region(Rect2i(0, 0, 512, 170)).get_data())
		assert(original.get_data() != variant.get_data())
	var g = Game.new(1357)
	var count := 0
	for i in 100000:
		if g.roll_shiny(i):
			count += 1
	print("Shiny/100000 = ", count)
	assert(count > 850 and count < 1150)
	var target = g.recruit("dan")
	while not g.roll_shiny(g.nid):
		g.nid += 1
	var donor = g.recruit("dan")
	assert(donor.shiny)
	var normal = donor.duplicate(true)
	normal.erase("shiny")
	assert(is_equal_approx(g.u_aspd(donor), g.u_aspd(normal) * 1.15))
	assert(donor.q == 3)
	assert(UI.unit_card(g, donor).quality == VK.unit_quality(donor))
	assert(VK.unit_quality(donor) != "quality.peerless")
	assert(is_equal_approx(g.q_mult(donor), g.q_mult(normal) * 1.08))
	assert(is_equal_approx(VK.skill_factor(donor), 1.15))
	for sect in VK.SECT_KEYS:
		assert(VK.tex(VK.peerless_path({"sect": sect})) != null)
	var reveal = Reveal.new()
	root.add_child(reveal)
	var font = ThemeDB.fallback_font
	reveal.begin(donor, 1.0, false, font, font)
	assert(reveal.duration > Reveal.DURATION)
	reveal.age = 1.6
	var view = View.new()
	root.add_child(view)
	view.draw.connect(func(): view.draw_unit_body(donor, 140, 180, 1, Color.WHITE))
	await process_frame
	await process_frame
	reveal.begin(normal, 1.0, true, font, font)
	assert(reveal.duration == Reveal.DURATION)
	reveal.queue_free()
	view.queue_free()
	assert(Save.unpack(Save.pack(g)).get_unit(donor.id).shiny)
	assert(g.merge(target.id, donor.id))
	assert(target.shiny)
	print("Shiny OK")
	quit()
