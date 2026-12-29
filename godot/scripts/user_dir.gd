extends RefCounted
## Bản thử cũ lưu ở "Vận Kiếp Demo". Lần đầu chạy ở thư mục lưu mới thì chép tiến trình sang (chép, không xoá bản cũ).

const OLD_DIR := "Godot/app_userdata/Vận Kiếp Demo"
const FILES := ["profile.json", "profile_run.dat", "presentation.cfg"]
const MARK := "da_chuyen.txt" # có file này thì không chép nữa: xoá profile.json để chơi lại từ đầu vẫn đúng


static func migrate(from := OS.get_data_dir().path_join(OLD_DIR), to := "user://") -> void:
	if FileAccess.file_exists(to.path_join(MARK)):
		return
	for name in FILES:
		var src := from.path_join(name)
		var dst := to.path_join(name)
		if FileAccess.file_exists(src) and not FileAccess.file_exists(dst):
			if DirAccess.copy_absolute(src, dst) != OK:
				push_warning("Không chép được bản lưu cũ: " + name)
				return # chưa đánh dấu: lần chạy sau thử lại
	var f := FileAccess.open(to.path_join(MARK), FileAccess.WRITE)
	if f != null:
		f.store_string("1")
