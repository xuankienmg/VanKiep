extends SceneTree
# Đóng gói các khung VFX. Phát hiện biên trên bản thu nhỏ để giữ cùng điểm neo suốt chiêu.
const FRAME = Vector2i(480,254)
const GRID = 10
const STEP = 4
var src=ProjectSettings.globalize_path("res://")+"../output/wiki-layers/"
var dest=ProjectSettings.globalize_path("res://")+"../wiki/public/vfx-atlas/"
func _initialize():
	DirAccess.make_dir_recursive_absolute(dest)
	var catalog={}
	for file in DirAccess.get_files_at(src):
		if not file.ends_with(".txt"): continue
		var key=file.get_basename()
		var count=int(FileAccess.get_file_as_string(src+file))
		var img=Image.load_from_file(src+key+".webp")
		var bounds=Rect2i()
		var first=-1
		var last=-1
		var peak=0
		var poster=0
		for i in count:
			var small=img.get_region(Rect2i(origin(i),FRAME))
			small.resize(120,64,Image.INTERPOLATE_BILINEAR)
			small.convert(Image.FORMAT_L8)
			var pixels=small.get_data()
			var weight=0
			for k in pixels.size():
				if pixels[k]<14: continue
				weight+=pixels[k]
				var pt=Vector2i(k%120,k/120)
				bounds=Rect2i(pt,Vector2i.ONE) if bounds.size.x==0 else bounds.expand(pt)
			if weight>peak:
				peak=weight
				poster=i
			if weight>75:
				if first<0: first=i
				last=i
		if last<=first:
			print("EMPTY ",key)
			continue
		first=maxi(0,first-1)
		last=mini(count-1,last+1)
		var box=Rect2i(bounds.position*STEP,bounds.size*STEP).grow(14).intersection(Rect2i(Vector2i.ZERO,FRAME))
		var n=last-first+1
		var cols=mini(n,mini(4096/box.size.x,ceili(sqrt(float(n*box.size.y)/box.size.x))))
		cols=maxi(cols,ceili(float(n*box.size.y)/4000))
		var sheet=Image.create(cols*box.size.x,ceili(float(n)/cols)*box.size.y,false,img.get_format())
		for j in n:
			sheet.blit_rect(img,Rect2i(origin(first+j)+box.position,box.size),Vector2i(j%cols,j/cols)*box.size)
		if sheet.save_webp(dest+key+".webp",true,0.9)!=OK:
			quit(1)
			return
		catalog[key]={"w":box.size.x,"h":box.size.y,"cols":cols,"n":n,"poster":poster-first}
		if n<10 or peak<1000: print("SHORT ",key," ",n," ",peak)
	FileAccess.open(ProjectSettings.globalize_path("res://")+"../wiki/data/vfx.json",FileAccess.WRITE).store_string(JSON.stringify(catalog,"  ")+"\n")
	print("Total ",catalog.size())
	quit()

func origin(i:int) -> Vector2i:
	return Vector2i(i%GRID,i/GRID)*FRAME
