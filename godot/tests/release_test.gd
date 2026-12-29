extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/release_test.gd
## Việc của bản phát hành: ghi hồ sơ an toàn, chuyển thư mục lưu cũ, cỡ cửa sổ, cấu hình export.

const Meta = preload("res://scripts/meta.gd")
const Display = preload("res://scripts/display.gd")
const UserDir = preload("res://scripts/user_dir.gd")
const DIR := "user://release_test"

var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func wipe(dir: String) -> void:
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)


func _initialize() -> void:
	for d in ["/old", "/new"]:
		DirAccess.make_dir_recursive_absolute(DIR + d)
	print("== Hồ sơ: ghi an toàn")
	var p := DIR + "/new/p.json"
	var m = Meta.new(p)
	m.dao_van = 41
	m.save_profile()
	m.dao_van = 42
	m.save_profile()
	check(Meta.new(p).dao_van == 42, "Lưu rồi nạp lại đúng")
	check(not FileAccess.file_exists(p + ".tmp"), "Không để lại file tạm")
	put(p, "{\"dao_van\": 4")
	var broken = Meta.new(p)
	check(broken.dao_van == 41, "File chính hỏng: lấy bản sao lưu")
	broken.save_profile()
	check(Meta.new(p).dao_van == 41, "Lưu lại được sau khi khôi phục")
	put(p, "hỏng")
	Meta.new(p).save_profile()
	put(p, "hỏng lần nữa")
	check(Meta.new(p).dao_van == 41, "File hỏng không đè lên bản sao lưu")
	DirAccess.rename_absolute(p + ".bak", p + ".tmp")
	DirAccess.remove_absolute(p)
	check(Meta.new(p).dao_van == 41, "Tắt máy lúc đang đổi tên: lấy file tạm")
	DirAccess.rename_absolute(p + ".tmp", p + ".bak")
	check(Meta.new(p).dao_van == Meta.new("").dao_van, "Xoá profile.json thì chơi lại từ đầu")
	print("== Chuyển thư mục lưu cũ")
	var old := DIR + "/old"
	var new := DIR + "/new"
	put(old + "/profile.json", "cũ")
	put(old + "/presentation.cfg", "cũ")
	put(new + "/presentation.cfg", "mới")
	UserDir.migrate(old, new)
	check(FileAccess.get_file_as_string(new + "/profile.json") == "cũ", "Chép hồ sơ cũ")
	check(FileAccess.get_file_as_string(new + "/presentation.cfg") == "mới", "Không đè file đã có")
	check(FileAccess.file_exists(old + "/profile.json"), "Giữ nguyên bản cũ")
	DirAccess.remove_absolute(new + "/profile.json")
	UserDir.migrate(old, new)
	check(not FileAccess.file_exists(new + "/profile.json"), "Chỉ chép một lần")
	print("== Cỡ cửa sổ")
	check(Display.sizes_for(Vector2i(1920, 1040)).back() == Vector2i(1600, 900), "Bỏ cỡ không vừa màn")
	check(Display.sizes_for(Vector2i(1000, 600)) == [Vector2i(1280, 720)], "Màn rất nhỏ vẫn còn một cỡ")
	print("== Cấu hình export")
	var cfg := ConfigFile.new()
	check(cfg.load("res://export_presets.cfg") == OK, "Đọc được export_presets.cfg")
	check("no_admin" in String(cfg.get_value("preset.0", "custom_features", "")), "Bản xuất khoá Admin")
	check("*.json" in String(cfg.get_value("preset.0", "include_filter", "")), "Bản xuất kèm dữ liệu JSON")
	check("*.txt" in String(cfg.get_value("preset.0", "include_filter", "")), "Bản xuất kèm giấy phép font / hiệu ứng")
	wipe(old)
	wipe(new)
	DirAccess.remove_absolute(DIR)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
