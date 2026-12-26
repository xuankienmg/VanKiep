extends SceneTree
const Reveal = preload("res://scripts/ui/realm_reveal.gd")
class Field extends Control:
	func xp(_pos): return 480.0
	func gy(_row): return 305.0
	func sc(row): return 0.85 + 0.15 * row
func _initialize():
	call_deferred("run")
func run():
	var field = Field.new()
	root.add_child(field)
	field.size = Vector2(960,400)
	var fx = Reveal.new()
	field.add_child(fx)
	for sect in ["the","dan","loi","kiem"]:
		for realm in [1,2,3]:
			for reduced in [false,true]:
				fx.begin({"pos":1,"row":realm-1,"sect":sect,"realm":realm}, reduced)
				fx.set_process(false)
				assert(fx.visible and fx.ascended == (realm == 3))
				for i in 30:
					fx._process(0.1)
					await process_frame
				assert(not fx.visible)
	print("PASS 24 realm effects")
	quit()
