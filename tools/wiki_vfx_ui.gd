extends SceneTree
# Chỉ xuất nút hiệu ứng, không dựng màn hình chơi.
const KEYS = ["dial","eclipse","summon0","summon1","summon2","summon3","shop","realm1","realm2"]
const VK = preload("res://scripts/data.gd")
var atlas: Image
var stage: Control
var index := int(OS.get_environment("VK_UI_START"))
var n := -1
var dial
var eclipse

func _initialize():
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var script=load("res://scripts/battle_view.gd")
	script.source_code=FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://")+"../output/effects_only.gd")
	if script.reload()!=OK:
		quit(1)

func build(key: String):
	stage=Control.new()
	stage.size=Vector2(900,380)
	stage.scale=Vector2(0.5,0.5)
	stage.position=Vector2(15,32)
	root.add_child(stage)
	if key=="dial":
		dial=load("res://scripts/ui/bat_quai_dial.gd").new()
		stage.add_child(dial)
		dial.hit_lines=[{"li":0,"col":Color.GOLD},{"li":4,"col":Color.CYAN}]
		dial._hit_t=0.0
		dial.trace=0.0
		dial._light.reparent(stage,false)
		dial._light.position=stage.size/2-dial._light.size/2
		dial.hide()
	elif key=="eclipse":
		eclipse=load("res://scripts/ui/eclipse_reveal.gd").new()
		stage.add_child(eclipse)
		eclipse.begin({"sect":"kiem","el":"Kim"},1.0,false,null,null)
		eclipse.foreground.hide()
		eclipse.sky.material.set_shader_parameter("landscape",null)
	elif key=="shop":
		for tier in range(1,5):
			var rect=ColorRect.new()
			rect.size=Vector2(172,172)
			rect.position=Vector2(64+(tier-1)*200,104)
			rect.material=ShaderMaterial.new()
			rect.material.shader=preload("res://assets/fx/shader/relic_frame.gdshader")
			rect.material.set_shader_parameter("tier",tier)
			rect.material.set_shader_parameter("tint",VK.RELIC_TIER[tier].color)
			stage.add_child(rect)
	else:
		var field=load("res://scripts/battle_view.gd").new()
		stage.add_child(field)
		if key.begins_with("realm"):
			var reveal=load("res://scripts/ui/realm_reveal.gd").new()
			field.add_child(reveal)
			reveal.begin({"pos":5.0,"row":1.0,"realm":int(key.right(1)),"sect":"kiem"},false)
			reveal.caption=""
		else:
			field.summon_fx.spawn(1,"Kim",5.0,1.0,Vector2(160,320),int(key.right(1)),1.0)

func _process(_delta):
	var key: String=KEYS[index]
	n+=1
	if n==0:
		atlas=Image.create(4800,2032,false,Image.FORMAT_RGBA8)
		build(key)
		return false
	if key=="dial":
		dial.trace=minf(n/12.0,2.0)
		dial._hit_t=n/15.0
		dial._update_light()
	var image=root.get_texture().get_image()
	atlas.blit_rect(image,Rect2i(0,0,480,254),Vector2i((n-1)%10*480,(n-1)/10*254))
	if n==60:
		var path=ProjectSettings.globalize_path("res://")+"../output/wiki-layers/ui-"+key
		atlas.save_webp(path+".webp",true,0.85)
		FileAccess.open(path+".txt",FileAccess.WRITE).store_string(str(n))
		print("SAVE ",key)
		stage.queue_free()
		n=-1
		index+=1
		return index==KEYS.size()
	return false
