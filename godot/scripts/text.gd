extends RefCounted
## Mọi chữ hiển thị (tên, mô tả, nhãn, nhật ký) tra theo khoá trong file dịch locale/<ngôn ngữ>.po (hệ dịch của Godot, TranslationServer).
## Tiếng Việt (locale/vi.po) là bản gốc và là bản dự phòng khi ngôn ngữ khác thiếu câu. Thêm ngôn ngữ: xem docs/dich.md.
## Quy ước: mỗi khoá là câu trọn vẹn, chỗ trống có tên {n}; không ghép câu từ mảnh.


## Các ngôn ngữ có file dịch (theo locale/translations trong project.godot).
static func locales() -> Array:
	return Array(ProjectSettings.get_setting("internationalization/locale/translations", [])).map(func(p): return String(p).get_file().get_basename())


## Ngôn ngữ đang hiển thị; hệ điều hành dùng tiếng khác thì là tiếng Việt (bản dự phòng).
static func current_locale() -> String:
	var lang := TranslationServer.get_locale().get_slice("_", 0)
	return lang if locales().has(lang) else "vi"


## Tên ngôn ngữ, viết bằng chính ngôn ngữ đó.
static func locale_name(loc: String) -> String:
	return String(TranslationServer.get_translation_object(loc).get_message("ui.options.language_name"))


## Câu theo khoá, điền args vào chỗ trống {tên}. Thiếu khoá thì trả chính khoá (dễ thấy khi chơi thử).
static func t(key: String, args := {}) -> String:
	var s := String(TranslationServer.translate(key))
	return s if args.is_empty() else s.format(args)


## Có câu cho khoá này không (ở ngôn ngữ đang dùng hoặc tiếng Việt).
static func has(key: String) -> bool:
	return String(TranslationServer.translate(key)) != key


## Câu theo khoá, "" nếu không có.
static func opt(key: String) -> String:
	return t(key) if has(key) else ""


## Câu riêng `key`; không có thì câu chung `fallback`.
static func t_or(key: String, fallback: String, args := {}) -> String:
	return t(key if has(key) else fallback, args)


## Ghép danh sách tên theo dấu ngăn của ngôn ngữ (khoá fmt.list_sep).
static func list(items) -> String:
	return t("fmt.list_sep").join(PackedStringArray(items))


## Số gọn, dấu thập phân theo ngôn ngữ (khoá fmt.decimal): 3.0 → "3", 5.4 → "5,4".
static func num(x: float) -> String:
	if is_equal_approx(x, round(x)):
		return str(int(round(x)))
	return str(snappedf(x, 0.01)).trim_suffix(".0").replace(".", t("fmt.decimal"))
