extends RefCounted
## Bảng màu và khung của giao diện Trận đồ sơn thủy (chỉ hàm static).
## Hình ở assets/ui/tran_do/, xuất bằng tools/export_ui_skin.mjs. Thiếu hình thì còn nền phẳng, game vẫn chạy.

const VK = preload("res://scripts/data.gd")
const Khung9 = preload("res://scripts/ui/khung9.gd")
const NenThe = preload("res://scripts/ui/nen_the.gd")
const DIR := "res://assets/ui/tran_do/"

const INK := Color("0f2322") # nền tối, chữ trên lụa
const JADE := Color("1b3d39") # mặt thẻ, nút phụ
const SILK := Color("e3e8d5") # cuộn lụa, chữ sáng
const SILK2 := Color("c9d4bf") # chữ phụ
const SON := Color("bf3a2b") # chỉ nút chính và chấm báo
const DONG := Color("dfb863") # điểm nhấn, đang chọn
const NET := Color("b58d44") # nét khung


static func tex(name: String) -> Texture2D:
	return VK.tex(DIR + name + ".svg")


## Khung đồng góc bậc: thẻ, dock, khung yêu.
static func khung(fill: Color, edge := 18.0, margin := 12.0) -> StyleBox:
	var s := Khung9.new()
	s.tex = tex("khung")
	s.cut = 64.0
	s.edge = edge
	s.fill = fill
	s.set_content_margin_all(margin)
	return s


## Viên nang (linh mạch, linh thạch) và nút tròn (cài đặt).
static func nang(radius: int, pad_x := 13.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("17383a")
	s.border_color = NET
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	return s


## Nền thẻ lựa chọn giữa màn, ánh theo màu loại thẻ.
static func nen_the(accent: Color, margin := 4.0) -> StyleBox:
	var s := NenThe.new()
	s.accent = accent
	s.nui = VK.tex("res://assets/ui/deco_mountains.png")
	s.tre = VK.tex("res://assets/ui/deco_bamboo.png")
	s.set_content_margin_all(margin)
	return s
