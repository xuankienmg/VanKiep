extends RefCounted
## Dữ liệu tĩnh của Vận Kiếp — lấy từ van-kiep-dac-ta.md (bản 1 sơn môn).

const ELS := ["Kim", "Mộc", "Thủy", "Hỏa", "Thổ"]
const EL_COLOR := {
	"Kim": Color(0.88, 0.76, 0.35),
	"Mộc": Color(0.36, 0.72, 0.36),
	"Thủy": Color(0.29, 0.64, 0.91),
	"Hỏa": Color(0.91, 0.34, 0.29),
	"Thổ": Color(0.69, 0.48, 0.27),
}
## Kim khắc Mộc, Mộc khắc Thổ, Thổ khắc Thủy, Thủy khắc Hỏa, Hỏa khắc Kim.
const KHAC := {"Kim": "Mộc", "Mộc": "Thổ", "Thổ": "Thủy", "Thủy": "Hỏa", "Hỏa": "Kim"}

const A := "res://assets/"
const SECT_KEYS := ["the", "kiem", "loi", "dan"]
const SECT := {
	"the": {
		"name": "Thể tu", "short": "Thể", "hp": 48.0, "dmg": 4.0, "range": 1.0,
		"sprite": A + "characters/the_tu.png", "portrait": A + "characters/portrait_the_tu.png",
		"skills": {"a": ["Bất Hoại Thể", "+24 máu mỗi cấp"], "b": ["Kim Chung Tráo", "+2 thủ mỗi cấp"]},
		"active": {"name": "Kim Cương Chấn", "desc": "Mỗi 7s: dậm đất, 10 sát thương mọi yêu trong bán kính 1,5 và choáng 0,8s", "cd": 7.0, "first": 3.0},
		"ult": ["Kim Thân Bất Diệt", "Lần đầu mỗi đợt HP về 0: còn 1 HP, miễn sát thương 2s"],
	},
	"kiem": {
		"name": "Kiếm tu", "short": "Kiếm", "hp": 24.0, "dmg": 8.0, "range": 4.0,
		"sprite": A + "characters/kiem_tu.png", "portrait": A + "characters/portrait_kiem_tu.png",
		"skills": {"a": ["Nhất Kiếm Phá", "+4 công mỗi cấp"], "b": ["Phân Quang Kiếm", "+2 công mỗi cấp; Kiếm tu: +4 sát thương lên một yêu khác trong tầm"]},
		"active": {"name": "Ngự Kiếm Phi Hành", "desc": "Mỗi 6s: phi kiếm đánh yêu gần tông môn nhất trên toàn sân, 3× sát thương", "cd": 6.0, "first": 2.0},
		"ult": ["Vạn Kiếm Quy Tông", "Mỗi 5s: 12 sát thương mọi yêu trong tầm"],
	},
	"loi": {
		"name": "Lôi phù sư", "short": "Lôi", "hp": 26.0, "dmg": 5.0, "range": 3.0,
		"sprite": A + "characters/loi_phu_su.png", "portrait": A + "characters/portrait_loi_phu_su.png",
		"skills": {"a": ["Định Thân Phù", "+1 công, +1 thủ mỗi cấp; Lôi phù sư: làm chậm 45% (thay 25%)"], "b": ["Ngũ Lôi Chính Pháp", "+4 công mỗi cấp"]},
		"active": {"name": "Lôi Võng", "desc": "Mỗi 7s: tối đa 3 yêu trong tầm chịu 12 sát thương, chậm 50% trong 2s", "cd": 7.0, "first": 3.0},
		"ult": ["Thiên Lôi Dẫn", "Mỗi 6s (từ giây 3): choáng 1,5s yêu gần tông môn nhất"],
	},
	"dan": {
		"name": "Đan sư", "short": "Đan", "hp": 30.0, "dmg": 0.0, "range": 3.0,
		"sprite": A + "characters/dan_su.png", "portrait": A + "characters/portrait_dan_su.png",
		"skills": {"a": ["Hồi Xuân Đan", "+12 máu mỗi cấp; Đan sư: hồi máu +4 mỗi cấp"], "b": ["Hộ Tâm Đan", "+12 máu, +1 thủ mỗi cấp; Đan sư: mỗi lần hồi máu cho 2 người"]},
		"active": {"name": "Linh Đan Phổ Tế", "desc": "Mỗi 8s: hồi 18 HP cho cả đội", "cd": 8.0, "first": 4.0},
		"ult": ["Cửu Chuyển Hoàn Hồn", "Mỗi đợt 1 lần: hồi sinh đồng môn bị hạ với 50% HP"],
	},
}
## Bị động có cấp (id "<môn>.<a|b>"). Chỉ số cộng mỗi cấp, áp cho MỌI người sở hữu (kể cả khác môn):
## atk = công (sát thương mỗi đòn), arm = thủ (trừ thẳng sát thương nhận vào), hp = máu.
const PASSIVE_STATS := {
	"the.a": {"atk": 0, "arm": 0, "hp": 24}, # Bất Hoại Thể
	"the.b": {"atk": 0, "arm": 2, "hp": 0}, # Kim Chung Tráo
	"kiem.a": {"atk": 4, "arm": 0, "hp": 0}, # Nhất Kiếm Phá
	"kiem.b": {"atk": 2, "arm": 0, "hp": 0}, # Phân Quang Kiếm
	"loi.a": {"atk": 1, "arm": 1, "hp": 0}, # Định Thân Phù
	"loi.b": {"atk": 4, "arm": 0, "hp": 0}, # Ngũ Lôi Chính Pháp
	"dan.a": {"atk": 0, "arm": 0, "hp": 12}, # Hồi Xuân Đan
	"dan.b": {"atk": 0, "arm": 1, "hp": 12}, # Hộ Tâm Đan
}
## Hiệu ứng riêng: chỉ có khi người sở hữu cùng môn (không tăng theo cấp, trừ Hồi Xuân Đan).
const PASSIVE_SPECIAL := {
	"kiem.b": "+4 sát thương lên một yêu khác trong tầm",
	"loi.a": "làm chậm 45%",
	"dan.a": "hồi máu +4 mỗi cấp",
	"dan.b": "mỗi lần hồi máu cho 2 người",
}
## Hồi máu của Đan sư = DAN_HEAL_BASE + DAN_HEAL_PER_LV × cấp Hồi Xuân Đan.
const DAN_HEAL_BASE := 6.0
const DAN_HEAL_PER_LV := 4.0
const SYM := {"the": "Kim Cang", "kiem": "Kiếm", "loi": "Lôi Phù", "dan": "Đan", "tap": "Tạp khí"}
const SYM_TEX := {
	"the": A + "board/min/sym_the.png", "kiem": A + "board/min/sym_kiem.png", "loi": A + "board/min/sym_loi.png",
	"dan": A + "board/min/sym_dan.png", "tap": A + "board/min/sym_tap.png",
}
const REALMS := ["Luyện Khí", "Trúc Cơ", "Kết Đan"]

const ENEMY := {
	"lang": {"n": "Yêu lang", "hp": 14.0, "sp": 1.5, "dmg": 4.0, "tex": A + "enemies/yeu_lang.png", "size": 60.0},
	"ho": {"n": "Phong hồ", "hp": 10.0, "sp": 2.5, "dmg": 3.0, "tex": A + "enemies/phong_ho.png", "size": 52.0},
	"quy": {"n": "Thạch quy", "hp": 30.0, "sp": 0.8, "dmg": 7.0, "tex": A + "enemies/thach_quy.png", "size": 68.0},
	"boss": {"n": "Huyết Ảnh Ma Quân", "hp": 110.0, "sp": 0.7, "dmg": 10.0, "tex": A + "enemies/huyet_anh_ma_quan.png", "size": 120.0},
	"clone": {"n": "Phân thân", "hp": 10.0, "sp": 2.5, "dmg": 3.0, "tex": A + "enemies/huyet_anh_phan_than.png", "size": 52.0},
}
## Một sơn môn. Mỗi đợt có 1–2 nhóm yêu cùng tiến vào: [loại, hành, số lượng].
const WAVES := [
	[["lang", "Mộc", 3]],
	[["lang", "Mộc", 3], ["lang", "Thủy", 3]],
	[["ho", "Hỏa", 4], ["quy", "Thổ", 2]],
	[["lang", "Kim", 5], ["ho", "Thủy", 4]],
	[["quy", "Thổ", 3], ["ho", "Hỏa", 6]],
	[["boss", "Hỏa", 1], ["lang", "Thủy", 5]],
]
const RELICS := {
	"tu": ["Tụ Linh Trận", "Thưởng vượt đợt tăng từ 4 lên 5 linh thạch"],
	"luyen": ["Luyện Hư Đỉnh", "Khí vận tích tụ chỉ cần 1 lần trượt (thay vì 2)"],
	"bat": ["Bát Quái La Bàn", "Lần khai quẻ đầu tiên mỗi đợt chỉ tốn 1 linh thạch"],
}
## 4 ô nối tiếp trên sơn môn; S4 gần yêu nhất.
const SLOT_KEYS := ["S1", "S2", "S3", "S4"]
const SLOT_POS := {"S1": 2.0, "S2": 3.0, "S3": 4.0, "S4": 5.0}
const STONE_CAP := 12
const VEIN_MAX := 20

const BG_HOME := A + "backgrounds/bg_title.png"
const BG_LANE := A + "backgrounds/bg_lane.png"
## Nền nhiều lớp (design/codex-asset-brief.md §11), xếp từ xa → gần. Mỗi lớp: [đường dẫn, hệ số parallax, tốc độ trôi px/giây].
## Hệ số 0 = đứng yên, 1 = lệch tối đa (PARALLAX_PX trong battle_view). Sân = 0 vì nhân vật đứng trên đó.
## Thiếu lớp nào thì bỏ qua; cần ít nhất lớp trời và lớp sân.
const BG_LANE_SKY := A + "backgrounds/bg_lane_sky.png"
const BG_LANE_GROUND := A + "backgrounds/bg_lane_ground.png"
const BG_LANE_MOUNTAINS_MID := A + "backgrounds/bg_lane_mountains_mid.png"
const BG_LANE_LAYERS := [
	[BG_LANE_SKY, 0.0, 0.0],
	[A + "backgrounds/bg_lane_mountains_far.png", 0.15, 0.0],
	[BG_LANE_MOUNTAINS_MID, 0.35, 0.0],
	[A + "backgrounds/bg_lane_clouds.png", 0.55, 3.0],
	[A + "backgrounds/bg_lane_trees.png", 0.8, 0.0],
	[BG_LANE_GROUND, 0.0, 0.0],
]
const BG_WIN := A + "backgrounds/bg_result_win.png"
const BG_LOSE := A + "backgrounds/bg_result_lose.png"
const ICON_DAO_VAN := A + "skills/dao_van.png"
const ICON_LOCK := A + "board/cell_lock.png"


static func mult(attacker: String, target: String) -> float:
	if KHAC[attacker] == target:
		return 1.3
	if KHAC[target] == attacker:
		return 0.8
	return 1.0


static func counter_of(el: String) -> String:
	for k in KHAC:
		if KHAC[k] == el:
			return k
	return ""


static func el_tag(el: String) -> String:
	return "[bgcolor=#%s][color=#111111] %s [/color][/bgcolor]" % [EL_COLOR[el].to_html(false), el]


static func wave_els(wave: int) -> Array:
	var out := []
	for g in WAVES[wave - 1]:
		if not out.has(g[1]):
			out.append(g[1])
	return out


## Cache texture dùng chung.
static var _tex := {}
## Bộ sprite chibi (đợt 6): nếu có file cùng tên trong characters_chibi/ hoặc enemies_chibi/ thì dùng thay bản cũ.
## Chân dung (portrait_*) và hào quang (aura_*) vẫn dùng bản cũ.
static var USE_CHIBI := true


static func chibi_path(path: String) -> String:
	var f := path.get_file()
	if f.begins_with("portrait_") or f.begins_with("aura_"):
		return ""
	if path.begins_with(A + "characters/"):
		return A + "characters_chibi/" + f
	if path.begins_with(A + "enemies/"):
		return A + "enemies_chibi/" + f
	return ""


static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		var p := path
		if USE_CHIBI:
			var alt := chibi_path(path)
			if alt != "" and ResourceLoader.exists(alt):
				p = alt
		if not ResourceLoader.exists(p) and p.ends_with(".png") and ResourceLoader.exists(p.get_basename() + ".svg"):
			p = p.get_basename() + ".svg" # ảnh tạm khi chưa có bản PNG của Codex
		_tex[path] = load(p) if ResourceLoader.exists(p) else null
	return _tex[path]
