import fs from 'node:fs'
// Tạo bản dựng cảnh tạm, không sửa tk_demo hay hồ sơ người chơi.
// Từ gốc repo: node tools/wiki_vfx_capture.mjs
// Chạy từng script output/wiki_vfx.gd, output/wiki_extra.gd và tools/wiki_vfx_ui.gd
// với Godot --path godot --resolution 480x254 --fixed-fps 15 --audio-driver Dummy -s <đường dẫn tuyệt đối>
// Sau đó chạy Godot --headless --path godot -s <đường dẫn tuyệt đối đến tools/wiki_vfx_pack.gd>.
fs.mkdirSync('output/wiki-layers',{recursive:true})
let s=fs.readFileSync('godot/tests/tk_demo.gd','utf8').replaceAll('\r\n','\n')
s=s.replace('const SCENES :=','var SCENES :=').replace('const CAP_EVERY := 0.1','const CAP_EVERY := 0.065').replace('Rect2(20, 90, 580, 290)','Rect2(0, 0, 720, 380)')
.replace(/var capture := .*/, 'var capture := true')
.replace('root.add_child(main)',`main.meta=preload("res://scripts/meta.gd").new("")
	for n in order.duplicate():
		var sc=SCENES[n].duplicate(true)
		SCENES[n].hoa=false
		sc.hoa=true
		order.append(SCENES.size())
		SCENES.append(sc)
	for i in SCENES.size():
		if SCENES[i].get("extra",false) and SCENES[i].enemies[0][0] in ["lang_vuong","ho_vuong","huyen_quy"]:
			order.append(i)
	root.add_child(main)`)
.replace(/if capture: # thời gian[^]*?oi \+= 1/,`var key=cfg.id+("_hoa" if cfg.get("hoa",false) else "")
		if cfg.get("extra",false): key=cfg.enemies[0][0]
		var path=ProjectSettings.globalize_path("res://")+"../output/wiki-layers/"+key
		print("SAVE ",key," ",cap_n)
		atlas.get_region(Rect2i(0,0,4800,254*ceili(cap_n/10.0))).save_webp(path+".webp",true,0.73)
		var fi=FileAccess.open(path+".txt",FileAccess.WRITE)
		fi.store_string(str(cap_n))
		fi.close()
		oi += 1`)
.replace(/img.get_region\(r\).save_png.*/, `var frame=img.get_region(r)
	frame.resize(480,254)
	atlas.blit_rect(frame,Rect2i(0,0,480,254),Vector2i(cap_n%10*480,cap_n/10*254))`)
.replace(/if capture:\s+DirAccess[^]*?print\("tk_demo: %s"/,`atlas=Image.create(4800,5080,false,Image.FORMAT_RGBA8)
	print("tk_demo: %s"`)
s+='\nvar atlas: Image\n'
if(s.includes('DirAccess.remove_absolute') || !s.includes('atlas.blit_rect') || !s.includes('var path=')) throw Error('Kiểm tra lại cấu trúc tk_demo.gd')


const data = name => JSON.parse(fs.readFileSync('wiki/data/'+name+'.json'))
const sects = [...new Set(data('actives').map(x=>x.sect))]
const battles=[]
function battle(sect,key,ult='',skills=[],enemy='lang'){
 const id=data('actives').find(x=>x.sect===sect).id
 battles.push({id,key,ult,skills,el:'Kim',at:[2.5,1],cast:999,t:skills.length?5:3.6,
 allies:[[sect==='the'?'kiem':'the','Mộc',2.2,0.3,0.52]],
 enemies:[[enemy,'Hỏa',3.3,1],['ho','Mộc',3.6,0.4],['quy','Thủy',3.7,1.6]]})
}
for(const a of data('ults')) battle(a.sect,'ult-'+a.id,a.id, a.id==='doc_kinh'?['dan.doc_dan']:[])
for(const sect of sects){
 battle(sect,'atk-'+sect)
}
for(const e of data('enemies').filter(e=>!e.boss)) battle('the','enemy-'+e.id,'',[],e.id)
battle('the','thi-boom','',[],'thi')
battle('the','vu-heal','',[],'vu')
battle('the','defeat')
let extra=s.replace(/var SCENES := \[[^]*?\n\]/,'var SCENES := '+JSON.stringify(battles))
 .replace(/\tfor n in order.duplicate[^]*?root.add_child\(main\)/,'\troot.add_child(main)')
 .replace('G.units.append(caster)',`caster.ult=sc.ult
	caster.realm=1
	for skill in sc.skills: caster.skills[skill]=3
	G.units.append(caster)`)
 .replace('fu.act_next =',`fu.next_ult=0.6
		fu.cd=0.2
		fu.act_next =`)
 .replace('main.field_btns.visible = false',`if not staged and sim.t>0.55 and (cfg.ult in ["cuu_chuyen","kim_than","ho_giao"] or cfg.key in ["thi-boom","vu-heal","defeat"]):
		staged=true
		if cfg.key=="thi-boom": sim.hit(sim.units[0],sim.enemies[0],100000.0)
		if cfg.key=="vu-heal":
			sim.enemies[1].hp*=0.5
			sim.enemies[0].vu_t=0.1
		var target=sim.units.filter(func(o): return (o.u.id==main.G.units[0].id) != (cfg.ult in ["cuu_chuyen","ho_giao"]))[0]
		if cfg.key not in ["thi-boom","vu-heal"]: sim.hit(sim.enemies[0],target,target.max_hp*(2.0 if cfg.key=="defeat" or cfg.ult in ["cuu_chuyen","kim_than"] else 0.18))
	main.field_btns.visible = false`)
 .replace('if main.bview._tk_serial <= serial_before:', 'if false:')
 .replace(/var key=cfg.id.*/, 'var key=cfg.key')
 .replace('e.sp = float(e.sp) * ENEMY_SP_K','e.sp = float(e.sp) * 0.8')
 .replace('e.dmg = ENEMY_DMG','e.dmg = 2.0')


// Dựng riêng lớp hiệu ứng. Mọi thay đổi script chỉ tồn tại trong bản chạy xuất atlas.
const view=fs.readFileSync('godot/scripts/battle_view.gd','utf8').replaceAll('\r\n','\n')
 .replace(/func _draw\(\) -> void:[^]*?func _draw_hover_tip/, `func _draw() -> void:
	_xf(Vector2.ZERO)
	if battle != null:
		_draw_battle()

func _draw_hover_tip`)
 .replace(/\t+_draw_combat_ui\(\)/,'')
 .replace(/\t+_draw_(battle_unit|enemy|companion)\(it\[2\].*/g,'\t\t\tpass')
 .replace(/\tif dim > 0\.01:[^]*?\tfor v in battle.vfx: # trận đồ/, '\tfor v in battle.vfx: # trận đồ')
 .replace(/func ctext\(.*\n/, '$&\treturn\n')
 .replace('func _set_cam(t: Transform2D) -> void:', 'func _set_cam(t: Transform2D) -> void:\n\tt = Transform2D.IDENTITY')
 .replace('if it[1] == 0:\n\t\t\tpass', `if it[1] == 0:
			var actor=it[2]
			var s := sc(actor.row)
			var cx := xp(actor.pos)
			var by := gy(actor.row)
			var st := _rst(actor)
			if st.sh > 0.0 and float(actor.get("tk_sh_t",0))<=0:
				_draw_shield_flash(Vector2(cx,by-44*s),88*s,st)
			if actor.inv_t>0.0:
				${viewArc()}`)
function viewArc(){
 return fs.readFileSync('godot/scripts/battle_view.gd','utf8').match(/draw_arc\(Vector2\(cx, by - 44 \* s\).*/)[0]
}
fs.writeFileSync('output/effects_only.gd',view)
function isolate(script){
 return script.replace('main = load("res://main.tscn")',`for path_ in ["res://scripts/tk_scene.gd","res://scripts/battle_view_fx.gd"]:
		var script_=load(path_)
		script_.source_code=script_.source_code.replace("c.draw_string_outline(", "if false: c.draw_string_outline(").replace("c.draw_string(", "if false: c.draw_string(").replace("\\t\\tdraw_string(","\\t\\tif false: draw_string(").replace("\\t\\tdraw_string_outline(","\\t\\tif false: draw_string_outline(")
		if script_.reload()!=OK:
			quit(1)
			return
	var view_script=load("res://scripts/battle_view.gd")
	view_script.source_code=FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://")+"../output/effects_only.gd")
	if view_script.reload()!=OK:
		quit(1)
		return
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	main = load("res://main.tscn")`)
 .replace('main.start_run()',`main.start_run()
		main.hide()
		main.bview.reparent(root,false)
		main.bview.set_anchors_preset(Control.PRESET_TOP_LEFT)
		main.bview.position=Vector2(55,10)
		main.bview.scale=Vector2(0.50,0.50)
		main.bview.show()`)
 .replace('return r.intersection(main.field_wrap.get_global_rect())','return Rect2(0,0,480,254)')
 .replace('main.render_play()',`main.bview.position=Vector2(55,10)
	main.bview.scale=Vector2(0.50,0.50)
	for enemy in b.enemies:
		enemy.cd=0.3 if str(sc.get("key","")).begins_with("enemy-") and enemy==b.enemies[0] else 99.0
	for actor in b.units:
		if not (str(sc.get("key","")).begins_with("atk-") and actor.u.id==caster.id) and sc.get("ult","") not in ["loi_bao","doc_kinh"]:
			actor.cd=99.0
			actor.acd=99.0`)
 .replace('main.field_btns.visible = false',`main.bview.position=Vector2(55,10)
	main.bview.scale=Vector2(0.50,0.50)
	main.field_btns.visible = false`)
 .replace('main.queue_free()', 'main.bview.queue_free()\n\t\t\tmain.queue_free()')
}
fs.writeFileSync('output/wiki_vfx.gd',isolate(s))
fs.writeFileSync('output/wiki_extra.gd',isolate(extra))
