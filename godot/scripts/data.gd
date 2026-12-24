extends RefCounted
## Dữ liệu tĩnh của Cultivation Slots — lấy từ van-kiep-dac-ta.md (bản 1 sơn môn).

const Txt = preload("res://scripts/text.gd")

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
const DAN_HEAL_MULT := 0.7
const DAN_ACTIVE_HEAL := 18.0 * DAN_HEAL_MULT # (cũ) Linh Đan Phổ Tế hồi tức thì cả đội, giữ để so sánh cân bằng
## Bán kính Bạo Khí Đan Hương (lo_power): hương đan toả quanh người dùng tuyệt kĩ (Actives.cast ghi lo_t/lo_pos/lo_row;
## riêng Tụ Linh Trận toả quanh tâm trận, _heal_array).
const DAN_LO_RADIUS := 2.5
## Thời gian (giây) hương Bạo Khí Đan Hương còn sau mỗi lần dùng tuyệt kĩ khác Tụ Linh Trận (Tụ Linh Trận dùng thời hạn của trận).
const BAO_KHI_DUR := 5.0
const DAN_REVIVE_INV := 1.5 # Cửu Chuyển Hoàn Hồn Đan: miễn sát thương sau khi hồi sinh
## Đặc tính bẩm sinh theo môn (static var để test/bot cân bằng chỉnh thử; spec 2026-12-07-vai-mon-phai-design.md).
static var LOI_SPLASH_PCT := 0.30 # Lôi bạo: % sát thương đòn thường lan ra yêu quanh mục tiêu
static var LOI_SPLASH_R := 0.8    # bán kính lan quanh mục tiêu
static var DAN_POISON_PS := 1.5   # Độc đan: độc mỗi giây của đòn thường Đan sư (nhân hệ số tu vi pm)
static var DAN_POISON_DUR := 3.0
const BASE_SECTS := ["the", "kiem", "loi", "dan"]
const SECT_KEYS := ["the", "kiem", "loi", "dan", "thu", "tran", "khoi"]


static func available_sects(mods: Dictionary) -> Array:
	var available := BASE_SECTS.duplicate()
	for key in SECT_KEYS:
		if key not in available and key in mods.get("sects_unlocked", []):
			available.append(key)
	return available


## Phẩm chất đệ tử (chỉ dữ liệu hiển thị; hệ số ở Game.Q_MULT). Chỉ số = q (0..3).
const QUALITY := [
	{"color": Color("9aa0a6")},
	{"color": Color("4fa3ff")},
	{"color": Color("b46cff")},
	{"color": Color("ffc83d")},
]
## Màu tên cảnh giới trên nền tối (0 Luyện Khí · 1 Trúc Cơ · 2 Kết Đan); hai màu sau theo cảnh đột phá (ui/realm_reveal.gd).
const REALM_COLOR := [Color("a9d6b4"), Color("55ffd9"), Color("ffbf37")]
## Màu bậc chỉ số bẩm sinh (Game.stat_tier 1..5): trắng, lục, lam, tím, vàng.
const STAT_TIER := [Color("ffffff"), Color("5fd45f"), Color("4fa3ff"), Color("b46cff"), Color("ffc83d")]
## Phẩm cổ vật (Phường Thị v2): 4 bậc đầu cùng màu phẩm đệ tử, Hỗn Độn chỉ từ thưởng boss.
const RELIC_TIER := [
	{"color": Color("9aa0a6")},
	{"color": Color("4fa3ff")},
	{"color": Color("b46cff")},
	{"color": Color("ffc83d")},
	{"color": Color("ff5a2a")},
]
## Chỉ số gốc môn phái: 2026-12-21 máu/công +20% (bù bị động bỏ công/máu phẳng từ 2026-12-14).
const SECT := {
	"thu": {"hp": 31, "dmg": 3.7, "aspd": 1.1, "range": 2.7, "sprite": "res://assets/characters/ngu_thu.png", "portrait": "res://assets/characters/portrait_ngu_thu.png"},
	"tran": {"hp": 38, "dmg": 4.6, "aspd": 1.1, "range": 2.6, "sprite": "res://assets/characters/tran_su.png", "portrait": "res://assets/characters/portrait_tran_su.png"},
	"khoi": {"hp": 34, "dmg": 4.8, "aspd": 1, "range": 2.8, "sprite": "res://assets/characters/khoi_loi.png", "portrait": "res://assets/characters/portrait_khoi_loi.png"},
	"the": {
		"hp": 58.0, "dmg": 4.2, "aspd": 1.25, "range": 1.0,
		"sprite": A + "characters/the_tu.png", "portrait": A + "characters/portrait_the_tu.png",
	},
	"kiem": {
		"hp": 31.0, "dmg": 10.8, "aspd": 0.8, "range": 1.6, # cận chiến, tầm dài hơn Thể tu (1,0)
		"sprite": A + "characters/kiem_tu.png", "portrait": A + "characters/portrait_kiem_tu.png",
	},
	"loi": {
		"hp": 31.0, "dmg": 4.2, "aspd": 1.5, "range": 3.0,
		"sprite": A + "characters/loi_phu_su.png", "portrait": A + "characters/portrait_loi_phu_su.png",
	},
	"dan": {
		"hp": 36.0, "dmg": 3.6, "aspd": 1.0, "range": 3.0,
		"sprite": A + "characters/dan_su.png", "portrait": A + "characters/portrait_dan_su.png",
	},
}
## ---- Thần thông Kết Đan (spec 2026-12-16 v2 §5.1) ----
## Mỗi môn 3 thần thông; mục đầu = thần thông cũ (mặc định khi chưa chọn: BOON_ON tắt, Admin, hồ sơ cũ).
## Đệ tử lưu id ở u.ult (rỗng nếu chưa chọn); trong trận Battle đọc id (Game.unit_ult). Luật ở battle.gd.
const SECT_ULTS := {
	"thu": ["than_thu", "bach_ho", "da_liep"],
	"tran": ["thien_can", "dia_phuc", "sinh_mon"],
	"khoi": ["thien_co_no", "dong_giap", "pha_quan"],
	"the": ["kim_than", "ban_thach", "ho_giao"], "kiem": ["van_kiem", "doan_hon", "kiem_vuc"],
	"loi": ["thien_loi", "loi_kiep", "loi_bao"], "dan": ["cuu_chuyen", "van_linh", "doc_kinh"],
}
const ULTS := {
	"than_thu": {"sect": "thu", "first": 3.0, "every": 12},
	"bach_ho": {"sect": "thu", "first": 3.0, "every": 6},
	"da_liep": {"sect": "thu", "first": 3.0, "every": 5},
	"thien_can": {"sect": "tran", "first": 3.0, "every": 6},
	"dia_phuc": {"sect": "tran", "first": 3.0, "every": 5},
	"sinh_mon": {"sect": "tran", "first": 3.0, "every": 6},
	"thien_co_no": {"sect": "khoi", "first": 3.0, "every": 5},
	"dong_giap": {"sect": "khoi", "first": 3.0, "every": 6},
	"pha_quan": {"sect": "khoi", "first": 3.0, "every": 6},
	"kim_than": {"sect": "the", },
	"ban_thach": {"sect": "the", "first": 3.0, "every": 8.0, "r": 1.2, "stun": 1.0, "boss_stun": 0.5, "hp_k": 0.08},
	"ho_giao": {"sect": "the", "r": 1.5, "share": 0.25, "dr": 0.30},
	"van_kiem": {"sect": "kiem", },
	"doan_hon": {"sect": "kiem", "first": 6.0, "every": 6.0, "mult": 4.0},
	"kiem_vuc": {"sect": "kiem", "amp": 0.20},
	"thien_loi": {"sect": "loi", },
	"loi_kiep": {"sect": "loi", "first": 4.0, "every": 8.0, "n": 3, "dmg": 15.0},
	"loi_bao": {"sect": "loi", "r_k": 2.0, "aspd_pct": 40.0},
	"cuu_chuyen": {"sect": "dan", },
	"van_linh": {"sect": "dan", "first": 5.0, "every": 10.0, "pct": 0.20},
	"doc_kinh": {"sect": "dan", "layers": 3, "heal": 0.03, "r": 1.5},
}


## Mô tả thần thông id (locale/vi.po, khoá ult.<id>).
static func ult_desc(id: String) -> String:
	return Txt.t("ult." + id)


## Mô tả yêu ("" nếu loài chưa có mô tả riêng).
static func enemy_desc(id: String) -> String:
	return Txt.opt("enemy." + id)


## ---- Tên hiển thị (locale/vi.po, khoá name.<nhóm>.<id>); dữ liệu chỉ giữ id ----
## Tên thần thông id ("" nếu không có).
static func ult_name(id: String) -> String:
	return Txt.opt("name.ult." + id) if id != "" else ""


static func sect_name(id: String) -> String:
	return Txt.t("name.sect." + id)


static func sect_short(id: String) -> String:
	return Txt.t("name.sect_short." + id)


## Tên một ô bàn chiêu mộ: môn phái hoặc Tạp khí ("" nếu ô chưa có gì).
static func sym_name(id: String) -> String:
	if id == "tap":
		return Txt.t("name.sym.tap")
	return sect_name(id) if SECT.has(id) else ""


## Tên ngũ hành. Giá trị "Kim", "Mộc"… trong dữ liệu là khoá luật (KHAC, EL_COLOR), không đổi khi dịch.
static func el_name(el: String) -> String:
	return Txt.t("name.el." + String(HANH_ID[el]).trim_prefix("hanh.")) if HANH_ID.has(el) else el


static func realm_name(realm: int) -> String:
	return Txt.t("name.realm.%d" % realm)


## Tên ngắn cho chỗ hẹp (thẻ đội hình).
static func realm_short(realm: int) -> String:
	return Txt.t("name.realm_short.%d" % realm)


static func quality_name(quality: int) -> String:
	return Txt.t("name.quality.%d" % quality)


## Tên phẩm cổ vật (chỉ số của RELIC_TIER).
static func tier_name(tier: int) -> String:
	return Txt.t("name.tier.%d" % tier)


static func skill_name(id: String) -> String:
	return Txt.t("name.skill." + id)


static func hoa_name(id: String) -> String:
	return Txt.t("name.hoa." + id)


static func buff_name(id: String) -> String:
	return Txt.t("name.buff." + id)


static func passive_name(id: String) -> String:
	return Txt.t("name.passive." + id)


static func enemy_name(type: String) -> String:
	return Txt.t("name.enemy." + type)


## ---- Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md) ----
## Mỗi đệ tử có 1 tuyệt kĩ (u.tk) rút trong 3 chiêu của môn lúc chiêu mộ; trong trận tự dùng
## lần đầu sau `first` giây rồi mỗi Actives.cd(id, lv) giây. Sát thương / hồi / giáp / % buff, debuff nhân Actives.power(lv).
## Kĩ năng không còn cấp riêng (2026-12-21): bậc lv = SKILL_BASE_LV + cảnh giới (+1 nếu đã nhận thẻ Thăng Cấp, u.tk_up),
## xem Actives.unit_lv / Passives.realm_lv. Hợp thành không tăng bậc kĩ năng.
## Thứ tự khai báo = thứ tự kho (Actives.pool); chiêu đầu kho là mặc định cho đệ tử không có trường tk.
## Tham số theo kind — xem actives.gd (_roar, _guard, ...). dmg = sát thương phẳng × hệ số tu vi; mult = × công.
const TK_MAX_LV := 6
## Bậc kĩ năng ở Luyện Khí (= mức Lv3 cũ); mỗi cảnh giới +1 (Trúc Cơ = Lv4, Kết Đan = Lv5). Núm cân bằng.
static var SKILL_BASE_LV := 3
const ACTIVES := {
	"thu.thu_hong": {"sect": "thu", "kind": "stampede", "half_width": 1.1, "cd": 7.0, "first": 3.0, "end_pos": 11.1, "dmg": 7.0, "stun": 0.6, "push": 0.4},
	"thu.linh_khe": {"sect": "thu", "kind": "tame", "cd": 10.0, "first": 3.0, "r": 3.0, "dur": 6.0, "chance": 0.6},
	"thu.ho_anh": {"sect": "thu", "kind": "hunt", "dur": 4.0, "cd": 6.5, "first": 2.0, "mult": 2.6},
	"thu.an_hon": {"sect": "thu", "kind": "mark", "cd": 9.0, "first": 3.0, "extra": 2.0, "mult": 1.3, "amp": 0.18, "dur": 5.0},
	"thu.hop_nhat": {"sect": "thu", "kind": "merge", "cd": 9.0, "first": 3.0, "dur": 6.0, "atk": 0.5, "aspd": 0.5, "leech": 0.1},
	"thu.phe_linh": {"sect": "thu", "kind": "devour", "cd": 7.0, "first": 2.0, "mult": 1.57, "stack": 0.08, "max": 5},
	"tran.phong_an": {"sect": "tran", "kind": "field", "cd": 9.0, "first": 3.0, "r": 1.6, "dur": 4.0, "every": 0.5, "dmg": 2.4, "slow": 0.45, "slow_dur": 0.6},
	"tran.cam_lo": {"sect": "tran", "kind": "heal_array", "cd": 9.0, "first": 4.0, "r": 2.1, "dur": 5.0, "every": 0.5, "hps": 3.4},
	"tran.huyen_mon": {"sect": "tran", "kind": "debuff", "cd": 9.0, "first": 3.0, "r": 1.9, "dur": 5.5, "amt": 0.26, "cap": 0.6},
	"khoi.thien_ti": {"sect": "khoi", "kind": "puppet", "role": "guard", "cd": 7.0, "first": 3.0, "dur": 8.0, "hp": 1.2, "mult": 0.45},
	"khoi.lien_no": {"sect": "khoi", "kind": "puppet", "role": "archer", "cd": 9.0, "first": 4.0, "dur": 8.0, "hp": 0.5, "mult": 0.85},
	"khoi.co_quan": {"sect": "khoi", "kind": "overdrive", "cd": 8.0, "first": 3.0, "dur": 5.0, "atk": 0.3, "dr": 0.25},
	"khoi.khien_hon": {"sect": "khoi", "kind": "soul_link", "cd": 9.0, "first": 3.0, "n": 3, "mult": 0.6, "dur": 4.0, "share": 0.215, "share_cap": 0.5},
	"khoi.the_menh": {"sect": "khoi", "kind": "substitute", "cd": 11.0, "first": 4.0, "dur": 6.0, "keep": 0.1, "keep_cap": 0.4, "inv": 0.5},
	"khoi.bao_liet": {"sect": "khoi", "kind": "bomb", "role": "bomber", "cd": 8.0, "first": 3.0, "r": 1.3, "extra": 2.0, "dur": 4.0, "hp": 0.5, "mult": 1.85},
	"the.su_tu_hong": {"sect": "the", "kind": "roar", "cd": 7.0, "first": 3.0, "r": 2.0, "dmg": 10.0, "stun": 0.8, "push": 0.4},
	"the.minh_vuong": {"sect": "the", "kind": "guard", "cd": 10.0, "first": 2.0, "dur": 4.0, "shield": 0.30, "dr": 0.30, "r": 2.0},
	"the.khang_long": {"sect": "the", "kind": "dash", "cd": 9.0, "first": 3.0, "reach": 3.0, "mult": 2.5, "push": 0.8, "boss_push": 0.3, "pierce": 0.5, "pierce_r": 1.0},
	"kiem.luu_tinh": {"sect": "kiem", "kind": "sky_strike", "cd": 6.0, "first": 2.0, "mult": 3.0},
	"kiem.dai_canh": {"confine": true, "sect": "kiem", "kind": "sword_array", "cd": 8.0, "first": 3.0, "r": 1.5, "dur": 3.0, "every": 0.3, "mult": 0.5, "slow": 0.3},
	"kiem.luc_mach": {"sect": "kiem", "kind": "six_beams", "cd": 10.0, "first": 4.0, "n": 6, "every": 0.1, "mult": 0.6, "extra": 1.0, "pierce": 0.5, "pierce_r": 1.0},
	"loi.tich_ta": {"sect": "loi", "kind": "net", "cd": 7.0, "first": 3.0, "n": 3, "dmg": 10.0, "slow": 0.5, "slow_dur": 2.0, "ranged": 1.5},
	"loi.loi_tran": {"sect": "loi", "kind": "field", "cd": 9.0, "first": 3.0, "r": 1.2, "dur": 4.0, "every": 0.5, "dmg": 1.8, "slow": 0.4, "slow_dur": 0.6},
	"loi.ngu_loi": {"sect": "loi", "kind": "smite", "cd": 12.0, "first": 4.0, "windup": 0.5, "extra": 1.0, "mult": 4.0, "stun": 1.0, "splash": 0.5, "splash_r": 1.0},
	"dan.dai_hoan": {"sect": "dan", "kind": "buff", "cd": 10.0, "first": 3.0, "n": 3, "r": 3.0, "dur": 5.0, "atk": 0.30, "aspd": 0.25},
	"dan.tu_linh": {"sect": "dan", "kind": "heal_array", "cd": 9.0, "first": 4.0, "r": 2.5, "dur": 5.0, "every": 0.5, "hps": 3.0},
	"dan.nhuyen_can": {"sect": "dan", "kind": "debuff", "cd": 9.0, "first": 3.0, "r": 1.5, "dur": 5.0, "amt": 0.30, "cap": 0.6},
}
## ---- Hoá tuyệt kĩ (thẻ Hoá của lượt đột phá, spec 2026-12-16 v2 §3.3) ----
## Đè lên tham số gốc khi đệ tử có u.tk_hoa (Actives.params): name = tên mới; r_k = nhân bán kính gốc; còn lại là tham số
## của cơ chế mới (đọc trong actives.gd). Áp Hoá trước rồi mới nhân buff (Quảng Vực, Uy Lực…).
const TK_HOA := {
	"thu.thu_hong": {"echo_t": 0.6, "echo_k": 0.5, "echo_stun": 0.4},
	"thu.linh_khe": {"chance": 0.8},
	"thu.ho_anh": {"dur": 6.0, "hunt_k": 1.5},
	"thu.an_hon": {"jump_r": 3.0},
	"thu.hop_nhat": {"pounce": 1.43},
	"thu.phe_linh": {"refund": 0.4},
	"tran.phong_an": {"pull": 0.3, "boss_pull": 0.1, "dmg_k": 0.85},
	"tran.cam_lo": {"drain_k": 0.5},
	"tran.huyen_mon": {"amp": 0.15},
	"khoi.thien_ti": {"hp": 1.8},
	"khoi.lien_no": {"mult": 1.3},
	"khoi.co_quan": {"dur": 7.0, "dr": 0.4},
	"khoi.khien_hon": {"n": 5, "death_stun": 0.5},
	"khoi.the_menh": {"stun_r": 1.2, "stun": 0.8},
	"khoi.bao_liet": {"n": 3, "echo_t": 0.5, "child_k": 0.36, "child_r": 0.7, "child_reach": 2.5},
	"the.su_tu_hong": {"echo_t": 0.6, "echo_k": 0.5, "echo_stun": 0.4},
	"the.minh_vuong": {"burst_r": 1.2, "burst_k": 0.5},
	"the.khang_long": {"blast_r": 1.0, "blast_k": 0.4},
	"kiem.luu_tinh": {"swords": 3, "sword_k": 0.55, "extra_k": 0.35},
	"kiem.dai_canh": {"r": 2.0},
	"kiem.luc_mach": {"focus": true, "last_k": 2.0},
	"loi.tich_ta": {"spread_r": 1.5},
	"loi.loi_tran": {"pull": 0.3, "boss_pull": 0.1, "dmg_k": 0.85},
	"loi.ngu_loi": {"second_k": 0.6},
	"dan.dai_hoan": {"regen": 0.02, "spread_r": 1.5},
	"dan.tu_linh": {"drain_k": 0.5},
	"dan.nhuyen_can": {"amp": 0.15},
}
## Boss kháng mọi hiệu ứng xấu: choáng, chậm, độc, suy yếu, tăng sát thương nhận, san sát thương, thời gian khiêu khích
## chỉ còn (1 − BOSS_RESIST). Hiệu ứng có số riêng cho boss (boss_dur, boss_stun, boss_push, boss_pull) đã giảm sẵn, không nhân thêm.
static var BOSS_RESIST := 0.5
## Trần chung của các hiệu ứng "yêu nhận thêm % sát thương" (Nhuyễn Cân Thực Cốt; giai đoạn 3 thêm Kiếm Vực).
const AMP_CAP := 0.35
## ---- Thẻ đột phá (Boon) — spec docs/superpowers/specs/2026-12-16-bi-dong-ba-canh-gioi-v2-design.md ----
## Nâng cấp tuyệt kĩ của thẻ Tăng lực. Thứ tự khai báo = thứ tự thay khi buff không hợp chiêu (bỏ lv: không chiếm ô).
## lv (Thăng Cấp): +1 bậc tuyệt kĩ, một lần (u.tk_up = 1, không chiếm ô). cd: hồi chiêu ×TKB_CD, lần đầu sớm TKB_FIRST giây. pow: ×TKB_POW mọi đại lượng.
## area: bán kính / thời gian / số mục tiêu theo TKB_AREA_FIELDS. crit: TKB_CRIT_RATE cơ hội ×TKB_CRIT_MULT (bộ tích luỹ).
## first_power: lần thi triển thành công đầu mỗi đợt ×TKB_FIRST_POWER.
const TK_BUFFS := {
	"lv": {},
	"cd": {},
	"pow": {},
	"first_power": {},
	"area": {},
	"crit": {},
}
const TK_BUFF_SLOTS := 2 # số buff thường trực tối đa mỗi đệ tử (Thăng Cấp không tính)
const TKB_CD := 0.8
const TKB_FIRST := 1.0
const TKB_POW := 1.3
const TKB_AREA := 1.25
const TKB_CRIT_RATE := 0.2
const TKB_CRIT_MULT := 1.5
const TKB_FIRST_POWER := 1.6
## Quảng Vực theo kind: trường nhân TKB_AREA; "+n" = cộng 1 mục tiêu. Kind không có ở đây không rút Quảng Vực.
const TKB_AREA_FIELDS := {
	"soul_link": ["+n", "dur"], "mark": ["dur"], "substitute": ["dur"], "merge": ["dur"], "bomb": ["r"], "puppet": ["dur"], "overdrive": ["dur"], "tame": ["r"], "stampede": ["half_width"], "roar": ["r"], "guard": ["r", "dur"], "sword_array": ["r", "dur"], "field": ["r", "dur"],
	"heal_array": ["r", "dur"], "debuff": ["r", "dur"], "dash": ["reach", "pierce_r"],
	"net": ["+n", "slow_dur"], "smite": ["splash_r"], "buff": ["+n", "r", "dur"],
}
## Kind gây sát thương trực tiếp / theo nhịp (Bạo Phát chỉ rút cho các kind này).
const TKB_CRIT_KINDS := ["soul_link", "mark", "bomb", "devour", "stampede", "hunt", "roar", "dash", "sky_strike", "sword_array", "six_beams", "net", "field", "smite"]
## Hồi máu mỗi nhịp lấy nền và các khoản cộng trước khi nhân DAN_HEAL_MULT.
## Nền 0 (2026-12-07, trước là 6): Đan sư không tự hồi máu — chỉ hồi theo nhịp khi có bị động/cây/item cộng "hồi máu".
const DAN_HEAL_BASE := 0.0
## ---- Bộ bị động 5 cấp (đặc tả 2026-12-02-passive-skills-design.md) ----
## stats = chỉ số cộng MỖI CẤP cho người sở hữu cùng môn (bị động kế thừa từ môn khác không cộng; ngũ hành Trúc Cơ cộng cho mọi môn): chỉ còn heal (hồi máu) và aspd_pct (% tốc đánh) — bị động không cộng công/máu phẳng (2026-12-14), chỉ có hiệu ứng; hiệu ứng % công/máu giữ nguyên.
## fx3 / fx5 = hiệu ứng ở Lv3 / Lv5. Hiệu ứng mở từ Lv1 và mạnh dần theo cấp: Lv1–2 = 1/3, 2/3 sức mạnh chính của Lv3, Lv4 = giữa Lv3–Lv5 (Passives.fx_at). Tham số xác suất `rate` chạy theo bộ tích lũy tất định.
## Hiệu ứng hoạt động với mọi người sở hữu; luyen_khi + truc_co_mon kế thừa từ môn khác thì không cộng stats (Passives.stat_active).
## Thứ tự khai báo quan trọng: a, b đứng đầu kho mỗi môn (dùng để phá hoà khi hợp thành khác môn).
const MAX_LV := 5
const HANH_ID := {"Kim": "hanh.kim", "Mộc": "hanh.moc", "Thủy": "hanh.thuy", "Hỏa": "hanh.hoa", "Thổ": "hanh.tho"}
const FX_TYPES := [
	"extra_strike", "bounce", "chain", "crit", "pierce", "blast", "stun_on_hit", "slow_override", "thorns",
	"shield_start", "dodge", "regen", "on_hit_heal", "bonus_vs_status", "execute", "aura_aspd",
	"heal_speed", "heal_targets", "heal_crit", "heal_hot", "heal_dr", "team_shield_pulse",
	"wave_buff", "on_kill_heal", "hit_slow_attacker", "aura_power", "low_hp_dr",
	"poison_on_hit", "weaken_aura", "splash_up", "lo_power", "first_strike",
	# công pháp Trúc Cơ môn làm lại (spec 2026-12-16 v2 §4.2)
	"guard_behind", "tk_cast_heal", "kin_bond", "tk_charge_on_hurt", "alone_bonus", "tk_execute",
	"tk_charge_stacks", "kin_link", "tk_ally_cdr",
]
## Kiểu hiệu ứng được dùng ở bị động Luyện Khí (spec v2 §4.1): chỉ phòng thủ / đòn đánh / lần hồi của người sở hữu.
## Không trùng với kiểu của công pháp Trúc Cơ môn (passive_test kiểm tra).
const LK_TYPES := [
	"regen", "shield_start", "thorns", "stun_on_hit", "first_strike", "bounce", "extra_strike", "bonus_vs_status",
	"slow_override", "chain", "poison_on_hit", "heal_speed", "heal_hot", "heal_crit",
]
## Tru Tiên Kiếm Ý: mỗi lần ra tuyệt kĩ hoàn tối đa TK_REFUND_CAP hồi chiêu; mọi nguồn giảm hồi không đưa lần kế
## về trước lần thi triển gần nhất + TK_CD_FLOOR giây (spec v2 §5.4).
const TK_REFUND_CAP := 0.5
const TK_CD_FLOOR := 1.5
## Trần cộng dồn (theo kiểu hiệu ứng; tỉ lệ tính 0–1, aspd_pct tính %, dr = tổng giảm sát thương nhận).
const FX_CAPS := {
	"crit": 0.75, "extra_strike": 0.6, "stun_on_hit": 0.5, "dodge": 0.5, "heal_crit": 0.75,
	"dr": 0.5, "slow": 0.9, "aspd_pct": 100.0, "weaken": 0.3,
	"splash_pct": 0.9, "splash_r": 1.5, "lo_power": 0.4,
}
## Kiểu hiệu ứng → kind vfx (lớp hiển thị chơi sprite sheet pixelfx `assets/fx/skill_<kind bỏ sk_>_<hành>.png`).
## "thorns" (phản đòn) cố ý không có vfx: chỉ hiện số sát thương phản. Làm chậm / độc (slow_override, hit_slow_attacker,
## poison_on_hit) cũng không có vfx: yêu bị chậm/độc đổi màu trong battle_view.gd `_draw_enemy`.
const FX_VFX := {
	"extra_strike": "sk_double_slash", "bounce": "sk_chain_bolt", "chain": "sk_chain_bolt", "crit": "sk_crit_hit",
	"pierce": "sk_pierce", "blast": "sk_thunder_blast", "stun_on_hit": "sk_stun",
	"shield_start": "sk_shield", "team_shield_pulse": "sk_shield",
	"heal_dr": "sk_guard", "low_hp_dr": "sk_guard", "dodge": "sk_dodge", "on_hit_heal": "sk_heal_pop",
	"heal_hot": "sk_heal_pop", "regen": "sk_heal_pop", "on_kill_heal": "sk_bloom", "heal_crit": "sk_heal_ring",
	"heal_targets": "sk_heal_ring", "aura_aspd": "sk_aura", "aura_power": "sk_aura", "wave_buff": "sk_aura",
	"execute": "sk_exec_spark", "bonus_vs_status": "sk_exec_spark",
	"weaken_aura": "sk_aura",
	"splash_up": "sk_thunder_blast", "lo_power": "sk_aura", "first_strike": "sk_crit_hit",
	"guard_behind": "sk_guard", "tk_cast_heal": "sk_heal_ring", "kin_bond": "sk_aura", "tk_charge_on_hurt": "sk_aura",
	"alone_bonus": "sk_dodge", "tk_execute": "sk_exec_spark", "tk_charge_stacks": "sk_thunder_blast",
	"kin_link": "sk_chain_bolt", "tk_ally_cdr": "sk_aura",
}
const PASSIVES := {
	"thu.linh_tuc": {"tier": "luyen_khi", "sect": "thu", "stats": {}, "icon_of": "the.a", "fx3": [{"type": "regen", "pct": 0.012}], "fx5": [{"type": "regen", "pct": 0.022}]},
	"thu.liep_nha": {"tier": "luyen_khi", "sect": "thu", "stats": {}, "icon_of": "kiem.a", "fx3": [{"type": "first_strike", "pct": 1.4}], "fx5": [{"type": "first_strike", "pct": 2.2}]},
	"thu.doc_trao": {"tier": "luyen_khi", "sect": "thu", "stats": {}, "icon_of": "dan.doc_dan", "fx3": [{"type": "poison_on_hit", "per_sec": 1.8, "dur": 3.5}], "fx5": [{"type": "poison_on_hit", "per_sec": 3.8, "dur": 3.5}]},
	"thu.huyet_khe": {"tier": "truc_co_mon", "sect": "thu", "stats": {}, "icon_of": "the.dich_can", "fx3": [{"type": "tk_cast_heal", "pct": 0.12}], "fx5": [{"type": "tk_cast_heal", "pct": 0.2}]},
	"thu.bay_dan": {"tier": "truc_co_mon", "sect": "thu", "stats": {}, "icon_of": "the.phuc_ma", "fx3": [{"type": "kin_bond", "atk": 0.08, "dr": 0.04, "r": 2.5, "max": 3}], "fx5": [{"type": "kin_bond", "atk": 0.12, "dr": 0.07, "r": 2.5, "max": 3}]},
	"thu.thu_tinh": {"tier": "truc_co_mon", "sect": "thu", "stats": {}, "icon_of": "kiem.tru_tien", "fx3": [{"type": "tk_execute", "threshold": 0.16, "refund": 0.2}], "fx5": [{"type": "tk_execute", "threshold": 0.24, "refund": 0.32}]},
	"tran.ho_phu": {"tier": "luyen_khi", "sect": "tran", "stats": {}, "icon_of": "the.b", "fx3": [{"type": "shield_start", "pct": 0.18}], "fx5": [{"type": "shield_start", "pct": 0.32}]},
	"tran.dinh_an": {"tier": "luyen_khi", "sect": "tran", "stats": {}, "icon_of": "loi.tu_tieu", "fx3": [{"type": "stun_on_hit", "rate": 0.12, "dur": 0.7, "boss_dur": 0.3}], "fx5": [{"type": "stun_on_hit", "rate": 0.22, "dur": 0.7, "boss_dur": 0.3}]},
	"tran.lien_hoan": {"tier": "luyen_khi", "sect": "tran", "stats": {}, "icon_of": "loi.b", "fx3": [{"type": "chain", "n": 2, "dmg_pct": 0.24, "radius": 1.4}], "fx5": [{"type": "chain", "n": 2, "dmg_pct": 0.4, "radius": 1.4}]},
	"tran.sinh_khi": {"tier": "truc_co_mon", "sect": "tran", "stats": {}, "icon_of": "loi.dan_loi", "fx3": [{"type": "aura_aspd", "pct": 0.14, "radius": 2.5}], "fx5": [{"type": "aura_aspd", "pct": 0.28, "radius": 2.5}]},
	"tran.tran_nhan": {"tier": "truc_co_mon", "sect": "tran", "stats": {}, "icon_of": "the.long_tuong", "fx3": [{"type": "guard_behind", "pct": 0.18, "r": 1.8, "depth": 1.0}], "fx5": [{"type": "guard_behind", "pct": 0.28, "r": 1.8, "depth": 1.0}]},
	"tran.phuc_hy": {"tier": "truc_co_mon", "sect": "tran", "stats": {}, "icon_of": "loi.oanh_dinh", "fx3": [{"type": "blast", "every": 4, "dmg_pct": 0.5, "radius": 1.3}], "fx5": [{"type": "blast", "every": 4, "dmg_pct": 0.8, "radius": 1.3}]},
	"khoi.phi_luan": {"tier": "luyen_khi", "sect": "khoi", "stats": {}, "icon_of": "kiem.b", "fx3": [{"type": "bounce", "n": 1, "dmg_pct": 0.55}], "fx5": [{"type": "bounce", "n": 2, "dmg_pct": 0.65}]},
	"khoi.thiet_xuyen": {"tier": "truc_co_mon", "sect": "khoi", "stats": {}, "icon_of": "kiem.thanh_lien", "fx3": [{"type": "pierce", "every": 5, "dmg_pct": 0.65}], "fx5": [{"type": "pierce", "every": 4, "dmg_pct": 0.9}]},
	"khoi.gai_dong": {"tier": "luyen_khi", "sect": "khoi", "stats": {}, "icon_of": "the.thiet_bo", "fx3": [{"type": "thorns", "pct": 0.24, "rate": 1.0}], "fx5": [{"type": "thorns", "pct": 0.44, "rate": 1.0}]},
	"khoi.lien_kich": {"tier": "luyen_khi", "sect": "khoi", "stats": {}, "icon_of": "kiem.doc_co", "fx3": [{"type": "extra_strike", "rate": 0.24, "dmg_pct": 0.75}], "fx5": [{"type": "extra_strike", "rate": 0.36, "dmg_pct": 0.95}]},
	"khoi.hoa_duoc": {"tier": "truc_co_mon", "sect": "khoi", "stats": {}, "icon_of": "loi.oanh_dinh", "fx3": [{"type": "blast", "every": 4, "dmg_pct": 0.72, "radius": 0.9}], "fx5": [{"type": "blast", "every": 4, "dmg_pct": 1.1, "radius": 0.9}]},
	"khoi.xao_thu": {"tier": "truc_co_mon", "sect": "khoi", "stats": {}, "icon_of": "kiem.lang_ba", "fx3": [{"type": "alone_bonus", "dodge": 0.17, "aspd": 0.21, "r": 1.0}], "fx5": [{"type": "alone_bonus", "dodge": 0.28, "aspd": 0.32, "r": 1.0}]},
	# ---------- Thể tu ----------
	"the.a": {"tier": "luyen_khi", "sect": "the", "stats": {},
		"fx3": [{"type": "regen", "pct": 0.01}], "fx5": [{"type": "regen", "pct": 0.02}]},
	"the.b": {"tier": "luyen_khi", "sect": "the", "stats": {},
		"fx3": [{"type": "shield_start", "pct": 0.20}], "fx5": [{"type": "shield_start", "pct": 0.35}]},
	"the.thiet_bo": {"tier": "luyen_khi", "sect": "the", "stats": {},
		"fx3": [{"type": "thorns", "pct": 0.20, "rate": 1.0}], "fx5": [{"type": "thorns", "pct": 0.40, "rate": 1.0}]},
	"the.long_tuong": {"tier": "truc_co_mon", "sect": "the", "stats": {},
		"fx3": [{"type": "guard_behind", "pct": 0.15, "r": 1.5, "depth": 0.6}], "fx5": [{"type": "guard_behind", "pct": 0.25, "r": 1.5, "depth": 0.6}]},
	"the.dich_can": {"tier": "truc_co_mon", "sect": "the", "stats": {},
		"fx3": [{"type": "tk_cast_heal", "pct": 0.10}], "fx5": [{"type": "tk_cast_heal", "pct": 0.18}]},
	"the.phuc_ma": {"tier": "truc_co_mon", "sect": "the", "stats": {},
		"fx3": [{"type": "kin_bond", "atk": 0.06, "dr": 0.06, "r": 1.5, "max": 3}], "fx5": [{"type": "kin_bond", "atk": 0.10, "dr": 0.10, "r": 1.5, "max": 3}]},
	# ---------- Kiếm tu ----------
	"kiem.a": {"tier": "luyen_khi", "sect": "kiem", "stats": {},
		"fx3": [{"type": "first_strike", "pct": 1.20}], "fx5": [{"type": "first_strike", "pct": 2.00}]},
	"kiem.b": {"tier": "luyen_khi", "sect": "kiem", "stats": {},
		"fx3": [{"type": "bounce", "n": 1, "dmg_pct": 0.60}], "fx5": [{"type": "bounce", "n": 2, "dmg_pct": 0.55}]},
	"kiem.doc_co": {"tier": "luyen_khi", "sect": "kiem", "stats": {"aspd_pct": 5},
		"fx3": [{"type": "extra_strike", "rate": 0.20, "dmg_pct": 0.60}], "fx5": [{"type": "extra_strike", "rate": 0.30, "dmg_pct": 0.80}]},
	"kiem.thanh_lien": {"tier": "truc_co_mon", "sect": "kiem", "stats": {},
		"fx3": [{"type": "pierce", "every": 6, "dmg_pct": 0.8}], "fx5": [{"type": "pierce", "every": 5, "dmg_pct": 1.0}]},
	"kiem.lang_ba": {"tier": "truc_co_mon", "sect": "kiem", "stats": {"aspd_pct": 10},
		"fx3": [{"type": "alone_bonus", "dodge": 0.20, "aspd": 0.15, "r": 1.0}], "fx5": [{"type": "alone_bonus", "dodge": 0.40, "aspd": 0.25, "r": 1.0}]},
	"kiem.tru_tien": {"tier": "truc_co_mon", "sect": "kiem", "stats": {},
		"fx3": [{"type": "tk_execute", "threshold": 0.20, "refund": 0.15}], "fx5": [{"type": "tk_execute", "threshold": 0.30, "refund": 0.25}]},
	# ---------- Lôi phù sư ----------
	"loi.a": {"tier": "luyen_khi", "sect": "loi", "stats": {},
		"fx3": [{"type": "slow_override", "amt": 0.45}], "fx5": [{"type": "slow_override", "amt": 0.60}]},
	"loi.b": {"tier": "luyen_khi", "sect": "loi", "stats": {},
		"fx3": [{"type": "chain", "n": 1, "dmg_pct": 0.30, "radius": 1.0}], "fx5": [{"type": "chain", "n": 1, "dmg_pct": 0.50, "radius": 1.0}]},
	"loi.tu_tieu": {"tier": "luyen_khi", "sect": "loi", "stats": {"aspd_pct": 5},
		"fx3": [{"type": "stun_on_hit", "rate": 0.15, "dur": 0.5, "boss_dur": 0.25}], "fx5": [{"type": "stun_on_hit", "rate": 0.20, "dur": 0.6, "boss_dur": 0.3}]},
	"loi.oanh_dinh": {"tier": "truc_co_mon", "sect": "loi", "stats": {},
		"fx3": [{"type": "blast", "every": 5, "dmg_pct": 0.60, "radius": 1.0}], "fx5": [{"type": "blast", "every": 5, "dmg_pct": 0.90, "radius": 1.0}]},
	"loi.dan_loi": {"tier": "truc_co_mon", "sect": "loi", "stats": {"aspd_pct": 6},
		"fx3": [{"type": "aura_aspd", "pct": 0.15, "radius": 2.5}], "fx5": [{"type": "aura_aspd", "pct": 0.30, "radius": 2.5}]},
	"loi.ho_the": {"tier": "truc_co_mon", "sect": "loi", "stats": {"aspd_pct": 8}, "icon_of": "loi.oanh_dinh",
		"fx3": [{"type": "tk_charge_stacks", "pct": 0.05, "max": 10}], "fx5": [{"type": "tk_charge_stacks", "pct": 0.08, "max": 10}]},
	# ---------- Đan sư ----------
	"dan.a": {"tier": "luyen_khi", "sect": "dan", "stats": {"heal": 4},
		"fx3": [{"type": "heal_speed", "pct": 0.15}], "fx5": [{"type": "heal_speed", "pct": 0.30}]},
	"dan.doc_dan": {"tier": "luyen_khi", "sect": "dan", "stats": {},
		"fx3": [{"type": "poison_on_hit", "per_sec": 2.0, "dur": 3.0}], "fx5": [{"type": "poison_on_hit", "per_sec": 4.0, "dur": 3.0}]},
	"dan.bo_de": {"tier": "luyen_khi", "sect": "dan", "stats": {"heal": 2},
		"fx3": [{"type": "heal_hot", "per_sec": 2.0 * DAN_HEAL_MULT, "dur": 3.0}], "fx5": [{"type": "heal_hot", "per_sec": 4.0 * DAN_HEAL_MULT, "dur": 3.0}]},
	"dan.b": {"tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 2},
		"fx3": [{"type": "heal_targets", "n": 2}], "fx5": [{"type": "heal_targets", "n": 3}]},
	"dan.hoa_huong": {"tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 2},
		"fx3": [{"type": "weaken_aura", "pct": 0.10, "radius": 2.0}], "fx5": [{"type": "weaken_aura", "pct": 0.20, "radius": 2.0}]},
	"dan.bach_thao": {"tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 3},
		"fx3": [{"type": "team_shield_pulse", "every": 5.0, "amt": 10.0}], "fx5": [{"type": "team_shield_pulse", "every": 5.0, "amt": 20.0}]},
	# ---------- Ngũ hành (Trúc Cơ theo linh căn; hiệu ứng áp dụng cho mọi môn) ----------
	"hanh.kim": {"tier": "truc_co_hanh", "element": "Kim", "stats": {},
		"fx3": [{"type": "wave_buff", "pct": 0.25, "dur": 6.0}], "fx5": [{"type": "wave_buff", "pct": 0.50, "dur": 8.0}]},
	"hanh.moc": {"tier": "truc_co_hanh", "element": "Mộc", "stats": {"heal": 2},
		"fx3": [{"type": "on_kill_heal", "pct": 0.05}], "fx5": [{"type": "on_kill_heal", "pct": 0.10}]},
	"hanh.thuy": {"tier": "truc_co_hanh", "element": "Thủy", "stats": {},
		"fx3": [{"type": "hit_slow_attacker", "amt": 0.25, "dur": 2.0}], "fx5": [{"type": "hit_slow_attacker", "amt": 0.45, "dur": 3.0}]},
	"hanh.hoa": {"tier": "truc_co_hanh", "element": "Hỏa", "stats": {"heal": 2},
		"fx3": [{"type": "aura_power", "pct": 0.10, "radius": 1.5}], "fx5": [{"type": "aura_power", "pct": 0.20, "radius": 1.5}]},
	"hanh.tho": {"tier": "truc_co_hanh", "element": "Thổ", "stats": {},
		"fx3": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.15}], "fx5": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.25}]},
	# ---------- Mở bằng cây Truyền Thừa (Công Pháp) — khai báo sau bộ cũ: thứ tự phá hoà của bộ cũ không đổi ----------
	"the.thiet_son": {"tier": "luyen_khi", "sect": "the", "stats": {}, "unlock": "cp.the_lk", "icon_of": "the.thiet_bo",
		"fx3": [{"type": "stun_on_hit", "rate": 0.10, "dur": 0.4, "boss_dur": 0.2}], "fx5": [{"type": "stun_on_hit", "rate": 0.20, "dur": 0.6, "boss_dur": 0.3}]},
	"the.ho_phap": {"tier": "truc_co_mon", "sect": "the", "stats": {}, "unlock": "cp.the_tc", "icon_of": "the.dich_can",
		"fx3": [{"type": "tk_charge_on_hurt", "secs": 0.4, "step": 0.1}], "fx5": [{"type": "tk_charge_on_hurt", "secs": 0.7, "step": 0.1}]},
	"kiem.pha_giap": {"tier": "luyen_khi", "sect": "kiem", "stats": {}, "unlock": "cp.kiem_lk", "icon_of": "kiem.a",
		"fx3": [{"type": "bonus_vs_status", "pct": 0.25}], "fx5": [{"type": "bonus_vs_status", "pct": 0.50}]},
	"kiem.van_hoa": {"tier": "truc_co_mon", "sect": "kiem", "stats": {}, "unlock": "cp.kiem_tc", "icon_of": "kiem.thanh_lien",
		"fx3": [{"type": "kin_bond", "crit": 0.05, "mult": 2.5, "r": 2.0, "max": 3}], "fx5": [{"type": "kin_bond", "crit": 0.08, "mult": 2.5, "r": 2.0, "max": 3}]},
	"loi.loi_hoa": {"tier": "luyen_khi", "sect": "loi", "stats": {"aspd_pct": 5}, "unlock": "cp.loi_lk", "icon_of": "loi.b",
		"fx3": [{"type": "bonus_vs_status", "pct": 0.25}], "fx5": [{"type": "bonus_vs_status", "pct": 0.50}]},
	"loi.loi_nguc": {"tier": "truc_co_mon", "sect": "loi", "stats": {}, "unlock": "cp.loi_tc", "icon_of": "loi.oanh_dinh",
		"fx3": [{"type": "kin_link", "pct": 0.30, "r": 2.5, "every": 1.0, "w": 0.2}], "fx5": [{"type": "kin_link", "pct": 0.50, "r": 2.5, "every": 1.0, "w": 0.2}]},
	"dan.dieu_dan": {"tier": "luyen_khi", "sect": "dan", "stats": {"heal": 2}, "unlock": "cp.dan_lk", "icon_of": "dan.a",
		"fx3": [{"type": "heal_crit", "rate": 0.15, "mult": 2.0}], "fx5": [{"type": "heal_crit", "rate": 0.30, "mult": 2.0}]},
	"dan.kim_dan": {"tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 1}, "unlock": "cp.dan_tc", "icon_of": "dan.bach_thao",
		"fx3": [{"type": "tk_ally_cdr", "secs": 1.0, "r": 2.0}], "fx5": [{"type": "tk_ally_cdr", "secs": 1.8, "r": 2.0}]},
}


## Id các skill của một môn theo tầng ("luyen_khi" | "truc_co_mon"), đúng thứ tự khai báo.
## Skill có "unlock" chỉ vào kho khi id nằm trong `unlocked`.
static func pool(sect: String, tier: String, unlocked: Array = []) -> Array:
	var out: Array = []
	for id in PASSIVES:
		var p: Dictionary = PASSIVES[id]
		if p.tier == tier and p.get("sect", "") == sect and (not p.has("unlock") or unlocked.has(id)):
			out.append(id)
	return out
const SYM_TEX := {
	"thu": A + "skills/tm_mon_ngu_thu.png",
	"tran": A + "skills/tm_mon_tran.png",
	"khoi": A + "skills/tm_mon_khoi_loi.png",
	"the": A + "board/min/sym_the.png", "kiem": A + "board/min/sym_kiem.png", "loi": A + "board/min/sym_loi.png",
	"dan": A + "board/min/sym_dan.png", "tap": A + "board/min/sym_tap.png",
}
## Biểu tượng nét vàng trên vòng Bát Quái (bàn chiêu mộ). Tạp khí không có ảnh: vẽ ký hiệu khói "≋".
const BQ_TEX := {
	"thu": A + "skills/tm_mon_ngu_thu.png",
	"tran": A + "skills/tm_mon_tran.png",
	"khoi": A + "skills/tm_mon_khoi_loi.png",
	"the": A + "board/bat_quai/sym_the.png", "kiem": A + "board/bat_quai/sym_kiem.png",
	"loi": A + "board/bat_quai/sym_loi.png", "dan": A + "board/bat_quai/sym_dan.png",
}
const REALM_COUNT := 3

const ENEMY := {
	"bang_lang": {"hp": 15.0, "sp": 1.7, "dmg": 4.0, "aspd": 1.05, "range": 0.8, "tex": A + "enemies_chibi/bang_lang.png", "size": 62.0, "gait": "walk"},
	"hoa_ho": {"hp": 12.0, "sp": 2.7, "dmg": 3.0, "aspd": 1.5, "range": 0.8, "tex": A + "enemies_chibi/hoa_ho.png", "size": 54.0, "gait": "walk"},
	"ngoc_quy": {"hp": 35.0, "sp": 0.75, "dmg": 7.0, "aspd": 0.55, "range": 0.8, "tex": A + "enemies_chibi/ngoc_quy.png", "size": 72.0, "gait": "walk"},
	"tu_lang": {"hp": 18.0, "sp": 1.35, "dmg": 5.0, "aspd": 0.78, "range": 0.8, "tex": A + "enemies_chibi/tu_lang.png", "size": 76.0, "gait": "walk"},
	"kim_ho": {"hp": 14.0, "sp": 2.2, "dmg": 4.0, "aspd": 1.0, "range": 0.8, "tex": A + "enemies_chibi/kim_ho.png", "size": 70.0, "gait": "walk"},
	"lang": {"hp": 16.0, "sp": 1.5, "dmg": 4.0, "aspd": 1.0, "range": 0.8, "gait": "move", "attack": "strike", "tex": A + "enemies/yeu_lang.png", "size": 60.0},
	"ho": {"hp": 13.0, "sp": 2.5, "dmg": 3.0, "aspd": 1.4, "range": 0.8, "gait": "move", "attack": "strike", "tex": A + "enemies/phong_ho.png", "size": 52.0},
	"quy": {"hp": 32.0, "sp": 0.8, "dmg": 7.0, "aspd": 0.6, "range": 0.8, "gait": "move", "attack": "strike", "tex": A + "enemies/thach_quy.png", "size": 68.0},
	# Loài mới (2026-12-11): chưa có ảnh thì dùng ảnh loài "alt" (VK.enemy_tex). Luật ở battle.gd (_enemy_target, _vu_heal, _thi_boom).
	"nha": {"hp": 8.0, "sp": 2.0, "dmg": 3.5, "aspd": 0.8, "range": 2.6, "gait": "move", "attack": "strike", "tex": A + "enemies/hac_nha.png", "size": 52.0, "alt": "ho", "ai": "back"},
	"thi": {"hp": 12.0, "sp": 2.2, "dmg": 4.0, "aspd": 0.8, "range": 0.8, "gait": "move", "attack": "strike", "tex": A + "enemies/bao_thi.png", "size": 58.0, "alt": "lang", "boom": true},
	"vu": {"hp": 16.0, "sp": 1.0, "dmg": 2.0, "aspd": 0.6, "range": 2.2, "gait": "move", "attack": "strike", "tex": A + "enemies/yeu_vu.png", "size": 60.0, "alt": "quy", "ai": "range", "heal": true},
	"lang_vuong": {"hp": 160.0, "sp": 1.2, "dmg": 10.0, "aspd": 1.0, "range": 1.0, "tex": A + "enemies_chibi/lang_vuong.png", "size": 260.0, "gap": 1.7, "boss": true, "s2": "huyet_trao", "skill": "beam"},
	"ho_vuong": {"hp": 220.0, "sp": 1.4, "dmg": 9.0, "aspd": 1.2, "range": 1.0, "tex": A + "enemies_chibi/ho_vuong.png", "size": 260.0, "gap": 1.7, "boss": true, "s2": "vi_phong", "skill": "summon_fox"},
	"huyen_quy": {"hp": 360.0, "sp": 0.6, "dmg": 16.0, "aspd": 0.6, "range": 1.2, "tex": A + "enemies_chibi/huyen_quy.png", "size": 300.0, "gap": 1.9, "boss": true, "s2": "dia_chan", "skill": "shell"},
}
## Vai trò từng loài, quyết định nhịp ra trong một pha (Battle.ROLE_DELAY): "khien" mai dày đi đầu làm tường, "chu_luc" cận chiến
## thường theo sau tường, "ho_tro" Yêu Vu nấp sau tường hồi máu, "bao" Bạo Thi lao vào lúc hai bên đã xáp lá cà, "nhanh" yêu
## lao nhanh ập vào khi đội đã vướng trận (boss ra cùng nhịp này), "rinh" Hắc Nha tới sau cùng rỉa hàng sau đã lộ.
const ENEMY_ROLE := {
	"quy": "khien", "ngoc_quy": "khien", "tu_lang": "khien",
	"lang": "chu_luc", "bang_lang": "chu_luc",
	"vu": "ho_tro", "thi": "bao",
	"ho": "nhanh", "hoa_ho": "nhanh", "kim_ho": "nhanh",
	"nha": "rinh",
	"lang_vuong": "boss", "ho_vuong": "boss", "huyen_quy": "boss",
}


static func enemy_role(type: String) -> String:
	return String(ENEMY_ROLE.get(type, "chu_luc"))


## Một sơn môn, 30 đợt; boss ở đợt 10/20/30. Mỗi đợt có 1–3 nhóm yêu: [loại, hành, số lượng, pha?].
## Pha (mặc định 0, đọc qua group_phase): nhóm pha 1 ra sau khi mọi nhóm pha 0 đã ra hết + Battle.PHASE_GAP.
## Đừng để hai nhóm cùng loại + hành trong một đợt (PlayUI.wave_groups đếm yêu còn sống theo loại + hành).
## Bố cục 2026-12-11: 3 chương × 10 đợt — dạy loài mới (Hắc Nha 6, Bạo Thi 12, Yêu Vu 14) → phối hợp →
## đợt đơn hành ★ (9 Kim, 15 Hỏa, 24 Thủy) → boss. Yêu Vu không đi cùng boss (hồi 12% máu tối đa cả boss).
const WAVES := [
	[["lang", "Mộc", 3]],
	[["lang", "Mộc", 3], ["lang", "Thủy", 3, 1]],
	[["ho", "Hỏa", 4], ["lang", "Kim", 2]],
	[["lang", "Kim", 4], ["ho", "Thủy", 3, 1]],
	[["quy", "Thổ", 2], ["ho", "Hỏa", 4, 1]],
	[["lang", "Thủy", 5], ["nha", "Kim", 2, 1]], # dạy Hắc Nha
	[["ngoc_quy", "Mộc", 3], ["lang", "Hỏa", 4, 1]],
	[["ho", "Thủy", 5], ["quy", "Thổ", 2], ["nha", "Kim", 2, 1]],
	[["lang", "Kim", 6], ["kim_ho", "Kim", 4, 1]], # ★ đơn hành Kim
	[["lang_vuong", "Mộc", 1], ["lang", "Mộc", 3], ["ho", "Mộc", 3, 1]],
	[["hoa_ho", "Hỏa", 5], ["quy", "Thủy", 3], ["nha", "Thổ", 2, 1]],
	[["tu_lang", "Thổ", 6], ["thi", "Hỏa", 3, 1]], # dạy Bạo Thi
	[["quy", "Kim", 4], ["hoa_ho", "Hỏa", 4], ["thi", "Hỏa", 2, 1]],
	[["quy", "Mộc", 4], ["ho", "Thủy", 4], ["vu", "Thổ", 1, 1]], # dạy Yêu Vu
	[["lang", "Hỏa", 5], ["nha", "Hỏa", 3], ["thi", "Hỏa", 2, 1]], # ★ đơn hành Hỏa
	[["ho", "Mộc", 7], ["ngoc_quy", "Thổ", 3, 1]],
	[["bang_lang", "Thủy", 6], ["thi", "Thổ", 3, 1]],
	[["ho", "Mộc", 6], ["nha", "Kim", 4]], # mưa quạ
	[["quy", "Thổ", 4], ["vu", "Hỏa", 1], ["lang", "Thủy", 6, 1]],
	[["ho_vuong", "Hỏa", 1], ["ho", "Hỏa", 4], ["nha", "Hỏa", 2, 1]],
	[["quy", "Thủy", 4], ["tu_lang", "Kim", 5], ["thi", "Thủy", 2, 1]],
	[["ho", "Mộc", 7], ["quy", "Thổ", 3], ["vu", "Mộc", 1, 1]],
	[["tu_lang", "Hỏa", 7], ["nha", "Kim", 4, 1]],
	[["quy", "Thủy", 5], ["vu", "Thủy", 1], ["thi", "Thủy", 3, 1]], # ★ đơn hành Thủy
	[["ho", "Thổ", 7], ["ngoc_quy", "Mộc", 4], ["nha", "Hỏa", 3, 1]],
	[["tu_lang", "Kim", 7], ["thi", "Thủy", 4, 1]],
	[["quy", "Hỏa", 5], ["vu", "Hỏa", 1], ["ho", "Mộc", 6, 1]],
	[["bang_lang", "Thủy", 7], ["nha", "Thổ", 4, 1], ["thi", "Kim", 3, 1]],
	[["hoa_ho", "Hỏa", 8], ["quy", "Kim", 3], ["vu", "Mộc", 2, 1]],
	[["huyen_quy", "Thổ", 1], ["quy", "Thổ", 4], ["nha", "Thủy", 4, 1]],
]
## Tăng sức yêu theo đợt (núm cân bằng): hệ số máu 1 + HP_PER_WAVE × (đợt − 1) + LATE_HP × max(0, đợt − LATE_WAVE), công tương tự.
static var HP_PER_WAVE := 0.08
static var DMG_PER_WAVE := 0.05
## Tăng thêm cuối ván (núm cân bằng, 2026-12-11): từ sau đợt LATE_WAVE, mỗi đợt cộng thêm LATE_HP / LATE_DMG vào hệ số
## máu / công. Cây trống thường thua trước đợt này nên núm chủ yếu đánh vào đội mạnh (cây đầy). 0 = tắt.
static var LATE_WAVE := 10 # 2026-12-11: 15 → 10
static var LATE_HP := 0.4 # 2026-12-11: 0,06 → 0,4 (từ đợt 10)
static var LATE_DMG := 0.2 # 2026-12-11: 0,03 → 0,2
## Loài yêu mới (2026-12-11): Bạo Thi nổ khi chết, Yêu Vu hồi máu bầy.
static var THI_BOOM := 2.0 # × công Bạo Thi
const THI_R := 1.0
const VU_EVERY := 4.0
static var VU_HEAL := 0.12 # × máu tối đa của yêu được hồi
const VU_R := 2.5
## Số lượng yêu mỗi nhóm thường (núm cân bằng): × (COUNT_MULT + COUNT_PER_WAVE × (đợt − 1)); boss không nhân.
## Mọi nơi đếm yêu của đợt đi qua group_count().
static var COUNT_MULT := 1.0
static var COUNT_PER_WAVE := 0.15 # 2026-12-07: 0,12 → 0,15 (đợt 10 ×2,35, đợt 30 ×5,35)
## 4 ô nối tiếp trên sơn môn; S4 gần yêu nhất.
const SLOT_KEYS := ["S1", "S2", "S3", "S4"]
const SLOT_POS := {"S1": 2.0, "S2": 3.0, "S3": 4.0, "S4": 5.0}
const STONE_CAP := 12
## Tốc chạy của đệ tử trên sân (ô/giây) khi lao vào yêu.
const UNIT_SPEED := 1.6
## Thua trận: mất 1 máu cho mỗi yêu còn sống (kể cả chưa xuất hiện); boss tính BOSS_LOSS.
const BOSS_LOSS := 5
const VEIN_MAX := 10

const BG_HOME := A + "backgrounds/bg_title.png"
const BG_LANE := A + "backgrounds/bg_lane.png"
const BG_DEFAULT_FOREST := "bamboo"
const BG_FOREST_MAPS := {
	"ink": A + "backgrounds/forest/ink.png", # tranh thuỷ mặc (UI 2026-12-04); có file thì battle_view dùng mặc định
	"bamboo": A + "backgrounds/forest/bamboo.png",
	"pine": A + "backgrounds/forest/pine.png",
	"maple": A + "backgrounds/forest/maple.png",
}
const BG_FOREST_MIST := A + "backgrounds/forest/mist.png"
const BG_FOREST_CRANES := A + "backgrounds/forest/crane_wings.png"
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
	return "[bgcolor=#%s][color=#111111] %s [/color][/bgcolor]" % [EL_COLOR[el].to_html(false), el_name(el)]


## Hệ số (máu, công) của yêu ở đợt w; đợt 1 = (1, 1).
static func wave_scale(w: int) -> Vector2:
	var late := float(maxi(0, w - LATE_WAVE))
	return Vector2(1.0 + HP_PER_WAVE * (w - 1) + LATE_HP * late, 1.0 + DMG_PER_WAVE * (w - 1) + LATE_DMG * late)


## Pha ra trận của một nhóm trong WAVES (phần tử thứ 4, mặc định 0).
static func group_phase(g: Array) -> int:
	return int(g[3]) if g.size() > 3 else 0


## Phần hiệu ứng xấu còn tác dụng lên yêu e (boss: 1 − BOSS_RESIST).
static func effect_k(e) -> float:
	return 1.0 - BOSS_RESIST if e.get("boss", false) else 1.0


static func is_boss(type: String) -> bool:
	return bool(ENEMY[type].get("boss", false))


## Số yêu thật của một nhóm trong WAVES[wave − 1] ([loại, hành, số lượng]) sau hệ số số lượng và hệ số
## yêu triều cảm ứng `surge` (Game.surge); boss giữ nguyên số lượng (surge nhân vào sức boss, xem Battle.enemy_stats).
static func group_count(g: Array, wave: int, surge := 1.0) -> int:
	if is_boss(g[0]):
		return int(g[2])
	return maxi(1, roundi(float(g[2]) * (COUNT_MULT + COUNT_PER_WAVE * (wave - 1)) * surge))


## Các đợt có boss (tăng dần).
static func boss_waves() -> Array:
	var out := []
	for w in range(1, WAVES.size() + 1):
		if WAVES[w - 1].any(func(g): return is_boss(g[0])):
			out.append(w)
	return out


## Ảnh yêu; loài chưa có ảnh (cả bản thường lẫn chibi) thì dùng ảnh loài "alt".
static func enemy_tex(type: String) -> String:
	var p: String = ENEMY[type].tex
	var alt: String = ENEMY[type].get("alt", "")
	if alt != "" and not ResourceLoader.exists(p) and not ResourceLoader.exists(chibi_path(p)):
		return enemy_tex(alt)
	return p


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


## Sprite động: assets/anim/<tên file chibi>_<kind>.png/.json do tools/make_anim.py sinh (cùng canvas với ảnh
## chibi tĩnh nên vẽ thay thẳng vào chỗ đó). kind: "idle" (đệ tử đứng chờ), "walk" (yêu đi). Không có file, hoặc
## đang tắt chibi, thì trả {} -> vẽ ảnh tĩnh. Trả {tex, fps, n, cols, w, h}.
static var _anim := {}


static func anim(path: String, kind := "idle") -> Dictionary:
	var key := path + "|" + kind
	if not _anim.has(key):
		var res := {}
		var p := path
		if USE_CHIBI:
			var alt := chibi_path(path)
			if alt != "" and ResourceLoader.exists(alt):
				p = alt
		if p.contains("_chibi/"):
			var base := A + "anim/" + p.get_file().get_basename() + "_" + kind
			if ResourceLoader.exists(base + ".png") and FileAccess.file_exists(base + ".json"):
				var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
				if j is Dictionary and int(j.get("frames", 0)) > 0:
					res = {"tex": load(base + ".png"), "fps": float(j.fps), "n": int(j.frames), "cols": int(j.cols),
						"w": float(j.w), "h": float(j.h)}
		_anim[key] = res
	return _anim[key]


static func idle_anim(path: String) -> Dictionary:
	return anim(path, "idle")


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
