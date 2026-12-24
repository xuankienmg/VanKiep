extends SceneTree
## Xuất dữ liệu wiki: godot --headless --path godot -s res://tools/export_wiki.gd
## Ghi <VK_WIKI_OUT, mặc định ../wiki>/data/*.json và public/img/**.png. Thoát 1 nếu có lỗi.

const W = preload("res://tools/wiki_data.gd")
const KEYS := ["elements", "quality", "realms", "sects", "actives", "passives", "ults", "enemies", "waves", "items", "skill_tree"]


func _init() -> void:
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	var out := OS.get_environment("VK_WIKI_OUT")
	if out == "":
		out = ProjectSettings.globalize_path("res://").path_join("../wiki").simplify_path()
	var d: Dictionary = W.all()
	var errs := 0
	DirAccess.make_dir_recursive_absolute(out.path_join("data"))
	for key in KEYS:
		var f := FileAccess.open(out.path_join("data/%s.json" % key), FileAccess.WRITE)
		if f == null:
			errs += 1
			push_error("không ghi được %s" % key)
			continue
		f.store_string(JSON.stringify(d[key], "  ", false) + "\n")
		f.close()
	for sub in ["sects", "enemies", "items", "passives", "tree"]:
		var dir := out.path_join("public/img").path_join(sub)
		for fn in DirAccess.get_files_at(dir):
			if fn.ends_with(".png"):
				DirAccess.remove_absolute(dir.path_join(fn))
	for dst in d.images:
		var src: Dictionary = d.images[dst]
		var tex: Texture2D = load(src.path)
		var img: Image = tex.get_image() if tex != null else null
		if img == null:
			errs += 1
			push_error("không đọc được ảnh %s" % src.path)
			continue
		if img.is_compressed():
			img.decompress()
		if src.region != null:
			var r: Array = src.region
			img = img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
		var path := out.path_join("public").path_join(dst)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if img.save_png(path) != OK:
			errs += 1
			push_error("không ghi được %s" % path)
	print("Wiki: %d file JSON, %d ảnh → %s (%d lỗi)" % [KEYS.size(), d.images.size(), out, errs])
	quit(1 if errs > 0 else 0)
