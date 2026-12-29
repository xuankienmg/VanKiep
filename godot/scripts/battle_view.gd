extends "res://scripts/battle_view_fx.gd"
## Sơn môn duy nhất, 3 hàng: vẽ đội hình lúc chuẩn bị (kéo-thả tự do) và trận đấu có hiệu ứng + âm thanh.

signal finished
signal unit_clicked(unit_id: int)
signal realm_badge_clicked(unit_id: int)
signal unit_hovered(unit_id: int) # chỉ phát khi đang chọn người dùng đan
signal unit_placed(unit_id: int, pos: float, depth: float)
signal unit_merged(target_id: int, donor_id: int)

const Game = preload("res://scripts/game.gd")
const SummonFx = preload("res://scripts/summon_fx.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const UnitTip = preload("res://scripts/ui/unit_tip.gd")
const Battle = preload("res://scripts/battle.gd")
const YeuFx = preload("res://scripts/yeu_fx.gd")
const YeuSkills = preload("res://scripts/yeu_skills.gd") # chỉ đọc trạng thái nhảy / gọi con / lập trận để vẽ
const EliteFx = preload("res://scripts/elite_fx.gd")
const DAMAGE_FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")
const GOLD := Color(0.85, 0.70, 0.37)
## Sân hẹp + chiều sâu: chân trời hạ xuống HORIZON_Y (≈50% khung), các lớp nền trước lớp trời dịch xuống BG_SHIFT_Y.
## Chân nhân vật ở độ sâu 0 (xa) → 2 (gần) chạy từ ROW_Y[0] đến ROW_Y[2]; chọn sao cho cả thân người đứng xa nhất
## vẫn nằm dưới chân trời (không "lọt ra ngoài sân"), và người gần nhất đứng trên trục vị trí.
const HORIZON_Y := 190.0
const BG_SHIFT_Y := 23.75 # = 50px trên ảnh nền 1920×800 (mép sân trong ảnh ở y≈350 → 400)
const ROW_Y := [236.0, 290.0, 344.0] # chân nhân vật ở hàng 1, 2, 3 (hàng 1 xa nhất)
const ROW_SCALE := [0.9, 0.95, 1.0] # phối cảnh nhẹ: người ở xa chỉ nhỏ hơn 10% (trước 62%: cùng một đệ tử trông to nhỏ khác nhau)
const CHAR_K := 0.95 # cỡ mọi nhân vật / yêu trên sân (trước 0,8: chibi quá nhỏ, khó nhìn)
const DEPTH_HAZE := 0.07 # người/yêu ở xa nhạt đi theo sương (0 = tắt); thấp để chibi vẫn rõ
const SPRITE_RIM := 1.2 # viền tối quanh sprite (px sân), 0 = tắt
## Viền = 4 bản sao sprite lệch 1 chút, nhuộm màu viền: chỉ màu TỐI mới thành bóng viền; màu sáng (ngà/vàng, trước 2026-12-04)
## nhuộm gần như nguyên màu sprite → chồng hình, nhân vật Trúc Cơ/Kết Đan bị nhoè. Cảnh giới giờ thể hiện bằng ảnh riêng.
const REALM_RIM_W := [1.2, 1.2, 1.2, 1.2] # độ dày viền (px sân) theo cảnh giới
const REALM_RIM := [Color(0.05, 0.035, 0.03, 0.55), Color(0.05, 0.035, 0.03, 0.55), Color(0.12, 0.08, 0.02, 0.6), Color(0.08, 0.03, 0.14, 0.6)]
const RIM_DIRS4 := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
const RIM_DIRS8 := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]
const Q_RIM_W := [0.0, 1.6, 1.9, 2.2] # độ dày viền màu theo bậc đệ tử (px sân); Ngoại môn giữ viền tối theo cảnh giới
## Hoà nhân vật vào nền thuỷ mặc (chỉ hình): bóng dưới chân, ngả màu ấm, phủ sương lên thân (nhiều hơn ở chân), viền phẩm mảnh và trầm.
## 0 = tắt (cách vẽ cũ), 1 = mức thường.
static var BLEND := 1.0
const BLEND_TINT := Color(0.96, 0.92, 0.84) # ánh sáng nền: ngả vàng đất
const BLEND_MIST := Color(0.74, 0.66, 0.52, 0.17) # sương mặt đất: chỉ phủ phần dưới thân, mặt giữ rõ
const SHADOW_COL := Color(0.15, 0.12, 0.08)
const AURA_TRUC_CO := "res://assets/characters/aura_truc_co.png"
const AXIS_Y := 360.0
## Hoành độ (toạ độ sân 900×380) của vị trí 0 — ngay chân bậc thềm cổng tông môn, để vùng xếp quân bắt đầu sát cổng.
const FIELD_X0 := 56.0
const HUD_H := 92.0 # phần đầu màn chơi (tài nguyên, lộ trình) che lên sân
const TRAN_DO := "res://assets/ui/tran_do/tran_do.svg"
const TRAN_DO_RECT := Rect2(31, 212, 438, 176) # ép dẹt theo phối cảnh mặt đất, ôm vùng xếp quân
const GROUND_TOP := 165.0 # chỉ dùng cho ảnh nền dải ngang cũ (1920×360)
## Cắt ảnh nền (tỉ lệ theo chiều cao ảnh gốc): phần cảnh giữ gần nguyên, phần đất kéo giãn thành sân 3 hàng
const BG_SCENE := [0.167, 0.617]
const BG_GROUND := [0.617, 0.917]
## Ảnh nền có tỉ lệ rộng/cao ≤ mức này (vd 1920×800 = 2,4) được coi là nền 3/4 vẽ sẵn cho 3 hàng: vẽ nguyên ảnh, không ghép dải.
## Ảnh dải ngang cũ (1920×360 = 5,3) vẫn đi theo cách ghép BG_SCENE / BG_GROUND.
const BG_FULL_MAX_ASPECT := 3.0
## Đòn đánh phát bằng pixelfx (assets/fx/atk_<kind>_<màu>): neo "to" (đích) hay "from" (người tung), đích là yêu hay đệ tử, lật ngang.
## proj: đạn bay từ tay người ra đòn tới đích trước (skill_vfx.play_proj: sword = ảnh kiếm/proj_arrow, missile, ball), proj_scale: cỡ đạn;
## hit = false: không phát nổ atk_* khi tới (magic-missile đã có nổ sẵn).
## Chiêu boss phát bằng pixelfx (assets/fx/boss_<kind>_<màu>, nguồn tools/boss_fx_config.json): neo như ATTACK_FX,
## k = cỡ (nhân sc(hàng)) cho khớp vùng trúng; hold = lặp suốt thời gian chiêu, bám theo boss (v.ent); tone = ép màu;
## draw = vẫn vẽ tay chồng lên (Địa Chấn: sheet quake mỏng sát đất, thêm vòng sóng/vết nứt cho rõ vùng trúng).
## custom = vẽ tay trong _draw_vfx theo demo (sheet chỉ làm vân/cột phun), không phát qua skill_vfx.
const BOSS_FX := {
	# cả bốn vẽ tay theo output/Yeu-Thu-v3 (yeu_fx.gd: hồn khí spirit + dải khí qi); sheet boss_* không còn phát
	"huyet_trao": {"custom": true},
	"vi_phong": {"custom": true},
	"dia_chan": {"custom": true},
	"huyen_giap": {"custom": true},
}
const ATTACK_FX := {
	"the": {"from": false, "enemy": true, "flip": false, "custom": true}, # quyền cam (Tam-Tu-Thuong: _tam_update + _draw_tam)
	"kiem": {"from": false, "enemy": true, "flip": false, "custom": true}, # cận chiến: chém ngang theo demo Chem-Ngang-v4 (_chem_update + _draw_vfx), không pixelfx
	"dan": {"from": false, "enemy": true, "flip": false, "custom": true}, # đan xoắn lục (Tam-Tu-Thuong)
	"loi": {"from": false, "enemy": true, "flip": false, "custom": true}, # sét tím (Tam-Tu-Thuong)
	"heal": {"from": false, "enemy": false, "flip": false, "proj": "missile"},
	"claw": {"from": false, "enemy": false, "flip": true, "body": true, "custom": true}, # đánh thường yêu: vệt trúng + dải khí theo loài (yeu_fx.gd, Yêu Thú V2/V3)
}
## Tuyệt kĩ (Actives → battle.vfx kind "tk_<k>") → sheet assets/fx/tk_<k>_<màu> (tools/active_fx_config.json).
## from: neo tại người ra chiêu (v.from) thay vì đích; enemy: đích là yêu; body: tâm khung vào tâm thân;
## tran: trận đồ dưới đất vẽ bằng tranh assets/fx/tran/<tran>_ngoai|_trong.png (_draw_tran, khớp v.floor_r, xem TRAN);
## tran_px: vẫn phát sheet pixelfx chồng lên trên trận đồ (hiện không chiêu nào dùng);
## delay: giây chờ trước khi phát sheet; link: kéo giãn sheet từ from tới to; draw: vẽ tay chồng thêm trong _draw_vfx (sóng âm, kiếm rơi, trận đồ sét).
## Thiếu sheet thì _draw_vfx vẽ tay dự phòng (nếu có nhánh).
const FLOOR_SQUASH := 0.4 # độ dẹt trận đồ dưới đất (tranh trận đồ TRAN, vòng hồi chiêu)
const LUU_TINH_LAND := 0.7 # Lưu Tinh: kiếm chạm đích ở tiến độ này của vfx
const ACTIVE_FX := {
	"tk_charge": {"from": true, "enemy": false, "body": true},
	# f0: bỏ 30 khung đầu của implosion (đĩa xám tụ vào — trông như khối đen trùm người), chỉ giữ chớp nổ + sóng lan
	"tk_su_tu_hong": {"from": true, "enemy": false, "draw": true, "f0": 30},
	# hào quang + khiên bám người suốt hiệu lực giáp (until: đồng hồ tk_sh_t của sim, mờ dần ở cuối). Khiên force-field:
	# f0 13 = chớp bật khiên, phát tới hết sheet rồi chỉ lặp khung 0–12 (vòm đứng yên) — không chớp theo vòng lặp gốc.
	# Vòm neo chân (pivot sheet = đáy vòm), k phóng + ky kéo cao cho vòm trùm cả người mà không lấn sang người bên cạnh; hào quang neo chân, k đặt vòng trên đỉnh đầu.
	"tk_minh_vuong_halo": {"from": true, "enemy": false, "k": 2.4, "until": "tk_sh_t"},
	"tk_minh_vuong_giap": {"from": true, "enemy": false, "k": 1.4, "ky": 1.7, "f0": 13, "loop": [0, 12], "until": "tk_sh_t"},
	"tk_khang_long_dash": {"from": false, "enemy": false},
	"tk_khang_long_hit": {"from": false, "enemy": true},
	# delay: sheet nổ (melee/thrust) chờ kiếm vẽ tay rơi chạm đích (p = LUU_TINH_LAND của 0,6 s)
	"tk_luu_tinh": {"from": false, "enemy": true, "draw": true, "delay": 0.42},
	"tk_dai_canh_tran": {"from": false, "enemy": true, "tran": "dai_canh"},
	"tk_dai_canh_hit": {"from": false, "enemy": true},
	"tk_luc_mach": {"from": false, "enemy": true, "link": true},
	# f0: bỏ 23 khung đầu của lightning-strike (0–16 tia lấm tấm, 17–22 đĩa trời tối to trùm cả đám yêu);
	# delay giữ nhịp cũ: 23 khung ở 30 fps × tốc phát ~3 (TK_MAX_DUR 1 s) ≈ 0,25 s — sét giáng đúng lúc như trước
	"tk_tich_ta": {"from": false, "enemy": true, "f0": 23, "delay": 0.25},
	"tk_loi_tran": {"from": false, "enemy": true, "tran": "loi_tran"}, # chỉ trận đồ dưới đất — bỏ cột sét tesla-coil pixelfx giữa trận
	"tk_ngu_loi_tu": {"from": true, "enemy": false, "body": true},
	# thiên lôi: lightning-strike phóng to (f0 23 bỏ đĩa trời tối như Tịch Tà), phát chậm hơn cho nặng; layers chồng
	# thêm cùng lúc tại đích: tiếng sét nổ tung (thunderclap) + đất nứt, bụi đá (ground-slam) — xem ACTIVE_LAYERS
	"tk_ngu_loi": {"from": false, "enemy": true, "k": 1.45, "f0": 23, "rate": 0.55, "layers": ["tk_ngu_loi_no", "tk_ngu_loi_dat"]},
	"tk_ngu_loi_lan": {"from": false, "enemy": true, "link": true},
	"tk_dai_hoan_orb": {"from": false, "enemy": false, "body": true},
	"tk_dai_hoan": {"from": false, "enemy": false, "body": true},
	"tk_tu_linh_lap": {"from": false, "enemy": false},
	"tk_tu_linh": {"from": false, "enemy": false, "tran": "tu_linh"},
	"tk_nhuyen_can_rac": {"from": false, "enemy": true},
	"tk_nhuyen_can": {"from": false, "enemy": true, "body": true},
}
## Lớp pixelfx phát chồng cùng một sự kiện tuyệt kĩ (ACTIVE_FX.layers) — sim không sinh vfx riêng cho các kind này.
## Cùng khoá như ACTIVE_FX; sheet assets/fx/tk_<kind>_<màu> (tools/active_fx_config.json).
const ACTIVE_LAYERS := {
	"tk_ngu_loi_no": {"from": false, "enemy": true, "k": 1.25, "f0": 3, "rate": 0.7}, # f0 3: vào thẳng chớp + tia toả
	"tk_ngu_loi_dat": {"from": false, "enemy": true, "k": 1.1, "rate": 0.8},
}
## Tuyệt kĩ vẽ tay (tranh Codex, assets/fx/tk2/<kind>.png/.json — MANIFEST "fx/tk2/*"): có sheet thì phát thay
## pixelfx tk_* (thiếu thì về ACTIVE_FX như cũ). battle_view tự vẽ (lọc linear + mipmap), xếp theo độ sâu cùng nhân vật.
## anchor: center (tâm ô) | bottom (đáy giữa — đặt vào chân) | link (trái giữa, kéo giãn từ from tới to);
## k: cỡ so với sc(hàng); tint: tranh xám nhân màu; loop [a, b] (0-based): với hold, mở đầu một lần rồi lặp a..b;
## layer back: vẽ ngay trước người cùng hàng (sau lưng), front: ngay sau; z: thứ tự giữa các mục back cùng hàng;
## body: neo tâm thân; off: lệch neo (px ở sc 1); esz: theo cỡ loài yêu; fit: trải hết sheet suốt thời lượng vfx;
## layers: vẫn phát các lớp pixelfx ACTIVE_LAYERS kèm theo; draw: vẫn vẽ tay chồng thêm (_draw_vfx).
const TK2 := {
	"tk_su_tu_hong": {"from": true, "enemy": false, "anchor": "center", "k": 0.46, "off": Vector2(70, -26), "rate": 0.6, "alpha": 0.85}, # tranh mới đầu sư tử đặc: thu nhỏ, đặt trước mặt Thể tu để không che người
	# pháp tướng đứng sau lưng Thể tu, cao hơn hẳn; hào quang sau đầu pháp tướng
	"tk_minh_vuong_giap": {"from": true, "enemy": false, "anchor": "bottom", "k": 0.48, "off": Vector2(-4, 4),
		"loop": [6, 19], "until": "tk_sh_t", "layer": "back", "z": 0.0, "boost": 0.5},
	"tk_minh_vuong_halo": {"from": true, "enemy": false, "anchor": "center", "k": 0.42, "off": Vector2(-4, -150),
		"until": "tk_sh_t", "layer": "back", "z": -1.0},
	"tk_khang_long_dash": {"enemy": false, "anchor": "link", "k": 0.5, "tint": true, "min_sx": 0.3},
	"tk_khang_long_hit": {"enemy": true, "anchor": "center", "k": 0.42, "tint": true, "body": true},
	# vụ nổ chờ kiếm vẽ tay rơi chạm đích (p = LUU_TINH_LAND của 0,6 s)
	"tk_luu_tinh": {"enemy": true, "anchor": "center", "k": 0.78, "tint": true, "tint_w": 0.45, "off": Vector2(0, -24), "delay": 0.42, "draw": true},
	"tk_luc_mach": {"enemy": true, "anchor": "link", "k": 0.5, "tint": true, "from_unit": true},
	# cột sét từ trên cao giáng xuống chân đích
	"tk_tich_ta": {"enemy": true, "anchor": "bottom", "k": 0.7, "off": Vector2(0, 6), "glow": 0.35, "glow_k": 1.6, "glow_col": Color(1.0, 0.85, 0.4)},
	"tk_ngu_loi_tu": {"from": true, "enemy": false, "anchor": "center", "k": 0.5, "tint": true, "body": true, "fit": true},
	"tk_ngu_loi": {"enemy": true, "anchor": "bottom", "k": 0.62, "tint": true, "tint_w": 0.3, "glow": 0.6, "glow_k": 1.2, "boost": 0.5,
		"off": Vector2(0, 10)}, # tranh mới: sét gãy khúc + vầng nổ đáy riêng; bỏ lớp pixelfx đất nứt (khói tối làm bẩn hình)
	"tk_ngu_loi_lan": {"enemy": true, "anchor": "link", "k": 0.45, "tint": true},
	"tk_dai_hoan_orb": {"enemy": false, "anchor": "center", "k": 0.32, "off": Vector2(0, -96)},
	"tk_dai_hoan": {"enemy": false, "anchor": "bottom", "k": 0.42, "off": Vector2(0, 6), "alpha": 0.9},
	"tk_nhuyen_can_rac": {"enemy": true, "anchor": "center", "k": 0.55, "off": Vector2(0, -30)},
	"tk_nhuyen_can": {"enemy": true, "anchor": "bottom", "k": 0.42, "off": Vector2(0, 4), "esz": true, "alpha": 0.9},
}
## Trận đồ dưới đất (ACTIVE_FX.tran): tranh 1024² tâm (512, 512), vòng ngoài bán kính TRAN_R px. _ngoai đứng yên,
## _trong xoay chậm spin rad/s (dương = chiều kim đồng hồ trên màn). tint: nhuộm màu người ra chiêu (tranh trắng xám);
## flick: độ chập chờn; zone: kind vùng trong battle.zones — sáng bừng mỗi nhịp (chém / hồi / giật sét) theo z.next.
const TRAN_R := 480.0
const TRAN := {
	"dai_canh": {"spin": 0.9, "zone": "sword_array"},
	"tu_linh": {"spin": 0.22, "zone": "heal_array"},
	"loi_tran": {"spin": -0.5, "zone": "field", "tint": true, "flick": 0.18},
}

var game = null
var summon_fx = null # hiệu ứng triệu hồi (summon_fx.gd), vẽ đè lên sân với lọc nearest
var skill_vfx = null # hiệu ứng pixelfx (skill_vfx.gd): bị động sk_* và đòn đánh ATTACK_FX, vẽ đè lên sân
## Đồng hồ bước của từng yêu (khoá = e.ord): chỉ chạy khi yêu đang di chuyển, theo tốc độ trận × tốc độ yêu.
var _walk_t := {}
var _unit_stride := {}
var _last_stride := {}
const WALK_REF_SP := 1.5 # yêu tốc độ này phát sheet walk đúng fps gốc
var sfx = null
var forest_map := VK.BG_DEFAULT_FOREST
var _ink_scene := preload("res://scripts/ink_forest.gd").new()
var speed := 1.0
var claw_tick := -1
var notified := false
var drop_hover: Dictionary = {}
var hover_at := Vector2(-9999, -9999) # vị trí chuột trên sân (để hiện tooltip đệ tử); ngoài sân = -9999
var drop_at := Vector2(-9999, -9999) # điểm thả đang xét gần nhất (toạ độ sân)
var press_id := -1
var _pressed_badge := -1
var _badge_rects := {}
var aim := {} # đang chọn người dùng đan: id đệ tử → "" (dùng được) | lý do; khác rỗng thì không kéo được
var aim_hover := -1: # người đang xem trước
	set(id):
		aim_hover = id
		queue_redraw()
var no_merge := false # đang có bảng chọn bắt buộc: chỉ đổi chỗ, không hợp thành
var shake := 0.0
var banner_text := ""
var banner_detail := ""
const Formations = preload("res://scripts/formations.gd")
const FORM_COL := Color("#b7ffdc")
var _forms := {} # thế trận đang hoạt động lúc chuẩn bị: {thế: câu hiệu quả}, tính lại mỗi khung
var _forms_told := {} # thế đã báo; thế tan thì bỏ ra để lập lại được báo lại
var _enemy_labels: Array = []
var _enemy_bars: Array[Rect2] = []
var _num_bar := {} # _rkey(đệ tử / yêu) → thanh máu vẽ ở khung này: chỗ neo số sát thương / hồi máu
var banner_col := GOLD
var banner_t := 0.0
var banner_max := 1.0
## Parallax nền: par.x từ -1 (chuột mép trái) đến 1 (mép phải), cộng lắc rất chậm theo thời gian, làm mượt.
## Lớp xa lệch ít, lớp gần lệch nhiều, ngược hướng chuột. Lớp sân không lệch vì nhân vật đứng trên đó.
const PARALLAX_PX := 16.0 # lệch tối đa (px màn hình) của lớp có hệ số 1
const PARALLAX_SPLIT_PX := 5.0 # nền 2 lớp tách tự động: lớp trời chỉ lệch tối đa 5px (chỗ sau cổng vá tạm)
const PARALLAX_SWAY := 0.25 # biên độ lắc tự động (phần của PARALLAX_PX)
var par := Vector2.ZERO
## Phản ứng nhận đòn (chỉ hình ảnh, đọc battle.hits): chớp trắng, giật lùi + nén thân, tia va chạm theo màu người đánh,
## vệt máu trễ, ngưng khung (hit-stop), rung màn, đệ tử ngả người + nhuộm đỏ, né (bóng mờ) / giáp (khiên lục giác).
## Mockup: design/demo-nhan-don.html.
const FLASH_T := 0.08 # chớp trắng
const RC_T := 0.22 # giật lùi + nén thân
const LEAN_T := 0.3 # đệ tử ngả người, nhuộm đỏ
const DODGE_T := 0.3
const SHIELD_T := 0.35
const GHOST_DELAY := 0.3 # vệt máu trễ đứng yên bấy lâu rồi mới rút
const GHOST_RATE := 1.2 # phần thanh máu rút mỗi giây
const STOP_CD := 0.4 # khoảng cách tối thiểu giữa hai lần ngưng khung (đỡ giật khi hạ yêu liên tục)
const FLASH_MOD := Color(5, 5, 5) # nhân màu đủ lớn để sprite gần như trắng tinh (không cần shader)
const SPARKS_MAX := 300
var _react := {} # khoá _rkey(người) → trạng thái phản ứng
var _sparks: Array = []
var _stop := 0.0
var _stop_cd := 0.0
var _sq := Vector2.ONE # nén thân / xoay quanh chân cho lần gọi sprite() kế tiếp
var _pose: Dictionary = {} # tư thế thi triển tuyệt kĩ cho lần gọi draw_unit_body() kế tiếp: {tex, k, lean, hop}
var _rot := 0.0
# ---------------- tuyệt kĩ: đóng băng thời gian + cảnh trình diễn (tk_scene.gd) ----------------
## Mỗi lần đệ tử dùng tuyệt kĩ (vfx tk_charge) thành một bản ghi; trình diễn lần lượt: trận ĐỨNG HẲN (_slow = 0), chỉ
## cảnh của chiêu đó chạy (tk_scene.gd — port demo output/tuyet-ky-demo-v4) theo giờ thật × min(tốc, 2), khung phóng tới
## người ra chiêu, tên chiêu hiện to trên đầu. Số sát thương / phản ứng nhận đòn / yêu gục của khung ra chiêu bị giữ tới
## điểm trúng của cảnh. Chiêu chờ sự kiện sim (Ngự Lôi tụ lôi, 6 đạo Lục Mạch) cho trận chạy chậm wait_k tới khi xong rồi
## mới đứng. Hết pha đứng thì trận chạy tiếp, cảnh vẽ nốt phần dư (trận đồ, khói, chữ) theo giờ trận. Chỉ là cách phát lại:
## mô phỏng tất định, không đọc trạng thái view.
const TkScene = preload("res://scripts/tk_scene.gd")
const HL_IN := 0.15 # phóng vào (giây thật)
const HL_OUT := 0.25 # thu về
const HL_ZOOM := 1.25
const HL_STALE := 1.5 # giây trận (×2 ở 4×): lần ra chiêu đã cũ hơn thế khi tới lượt thì phát không đóng băng
const HL_MAX_Q := 3 # hàng đợi dài hơn thì lần cũ nhất phát ngay không đóng băng
const HL_NAME_K := 1.1 # cỡ tên chiêu so với tên bị động
const TK_FREEZE_MAX := 0.72 # trần một lần đứng hình (giây thật)
const TK_FREEZE_MAX_FAST := 0.36 # trần ở 4×
const TK_FREEZE_MIN := 0.12
## vfx tới sau lúc ra chiêu mà cảnh vẽ thay (đạo Lục Mạch, thiên lôi giáng, tia lan).
const TK_FOLLOW := ["tk_thu_hong_echo", "tk_luc_mach", "tk_ngu_loi", "tk_ngu_loi_lan", "tk_dai_canh_hit"]
const STRIKE_FLASH_T := 0.3 # giây thật: chớp sáng cả sân tắt dần
var _flash := 0.0 # 1 → 0: chớp sáng cả sân (tuyệt kĩ trúng)
var _flash_col := Color.WHITE
var _tk_q: Array = [] # bản ghi chờ trình diễn
var _tk_flog: Array = [] # các lần đã đóng băng trong đợt [ord, giờ trận, giây thật] — ngân sách PlayUI.tk_freeze_ok
var _tk_cur = null # cảnh đang đóng băng trận
var _tk_live: Array = [] # cảnh đã hết pha đứng, còn vẽ nốt
var _tk_rt := 0.0 # giây thật của lần đứng hiện tại
var _tk_serial := 0
var _tk_hp0 := {} # _rkey → máu hiển thị trước đòn (tới lúc nhả số của người đó)
var _tk_dead := {} # _rkey → true: yêu gục trong khung ra chiêu, vẽ như còn sống tới lúc nhả
var _hp_snap := {} # máu mọi người ngay trước bước trận vừa chạy
var _hl = null # tên chiêu đang hiện: {u, name, t, out}
var _zk := 0.0 # 0 → 1: mức phóng khung
var _cam := Transform2D.IDENTITY # phép phóng của sân (mọi nét vẽ sân + lớp con skill_vfx/summon_fx/_tk_add/_tk_ui)
var tip_layer: Control # lớp tooltip đệ tử do ui_play đặt: nằm trên khung phải, không phóng theo sân (chữ nét)
var note_layer: Control # lớp thông báo (băng chữ, băng tên boss) do ui_play đặt: trên mọi khung của màn chơi; null = vẽ thẳng lên sân
var banner_hold := false # đang có bảng che màn: băng chữ chờ, bảng đóng mới hiện và mới đếm giờ (main đặt)
var tip_right := INF # mép phải còn trống cho tooltip (toạ độ tip_layer): mép trái khung phải, ui_stage đặt
var prep_right := W # mép phải còn thấy của sân lúc chuẩn bị (bàn chiêu mộ che phần sau), ui_play đặt
var _cam_c := Vector2(W / 2.0, H / 2.0)
var _slow := 1.0 # hệ số tốc trận hiện tại (0 = đứng, 1 = thường)
var _alpha := 1.0 # nội suy giữa hai bước trận (cảnh đọc để đặt hiệu ứng theo người)
var _tk_add: Control = null # lớp con hoà cộng sáng của cảnh
var _tk_ui: Control = null # lớp con chữ trạng thái của cảnh
var _yeu = null # lớp con (trong _atk_sh): kĩ năng yêu thú — hồn khí + dải khí theo output/Yeu-Thu-v3 (yeu_fx.gd)
var _chem: Array = [] # ColorRect dùng lại cho vòng chém
var _tk_sh: Node2D = null # lớp con chứa node shader của cảnh (Sư Tử Hống: sư tử linh hồn, sóng âm), dưới _tk_add
static var _tk_kind_skill := {}

func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true # các lớp nền parallax và mây trôi vẽ lố ra ngoài khung
	# sprite chibi 256px thu còn ~100px: dùng mipmap để nét không bị răng cưa/nhoè (ảnh chibi import có mipmap)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	summon_fx = SummonFx.new()
	summon_fx.view = self
	add_child(summon_fx)
	skill_vfx = SkillVfx.new()
	skill_vfx.view = self
	add_child(skill_vfx)
	_tk_add = Control.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_tk_add.material = mat
	_tk_ui = Control.new()
	_atk_sh = Node2D.new()
	add_child(_atk_sh)
	_yeu = YeuFx.new()
	_yeu.setup(self)
	_atk_sh.add_child(_yeu)
	_tk_sh = Node2D.new()
	_tk_sh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_tk_sh)
	for c in [_tk_add, _tk_ui]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.size = Vector2(W, H)
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(c)
	_tk_add.draw.connect(func(): _tk_draw_layer(_tk_add, "add"))
	_tk_ui.draw.connect(func(): _tk_draw_layer(_tk_ui, "ui"))


func xp(p: float) -> float:
	return FIELD_X0 + p * 76.0


## Độ sâu d liên tục 0 (xa) → 2 (gần): không còn hàng cố định.
## Chừa khoảng cho mây và thiên ấn từ mép sân còn thấy sau khi cắt và phóng camera.
func sky_y() -> float:
	var crop := maxf(0.0, -position.y / scale.y)
	return (crop - _cam.origin.y) / _cam.y.y + 37.0


func gy(d) -> float:
	return lerpf(ROW_Y[0], ROW_Y[2], clampf(float(d), 0.0, 2.0) / 2.0)


func sc(d) -> float:
	return lerpf(ROW_SCALE[0], ROW_SCALE[2], clampf(float(d), 0.0, 2.0) / 2.0) * CHAR_K


## Màu phủ theo chiều sâu: người ở xa ngả lạnh và nhạt nhẹ như nhìn qua sương.
func haze(d, base := Color.WHITE) -> Color:
	var k := DEPTH_HAZE * (1.0 - clampf(float(d), 0.0, 2.0) / 2.0)
	var tint := Color.WHITE.lerp(BLEND_TINT, BLEND)
	return Color(base.r * (1.0 - k) * tint.r, base.g * (1.0 - k * 0.9) * tint.g, base.b * (1.0 - k * 0.55) * tint.b, base.a)


var _shadow_tex: GradientTexture2D


## Bóng mềm dưới chân (nắng từ trên trái): vệt rộng nhạt lệch phải + vệt đậm sát chân. c = điểm chân trên đất, w = bề ngang thân.
func _ground_shadow(c: Vector2, w: float, a := 1.0) -> void:
	if BLEND <= 0.0 or a <= 0.01:
		return
	if _shadow_tex == null:
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.45, Color(1, 1, 1, 0.62))
		_shadow_tex = GradientTexture2D.new()
		_shadow_tex.gradient = gr
		_shadow_tex.width = 64
		_shadow_tex.height = 64
		_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		_shadow_tex.fill_from = Vector2(0.5, 0.5)
		_shadow_tex.fill_to = Vector2(1.0, 0.5)
	for l in [[1.45, 0.34, 0.14, 0.42], [0.85, 0.17, 0.02, 0.62]]: # [rộng, cao, lệch phải (× w), độ đậm]
		var sz := Vector2(w * l[0], w * l[1])
		draw_texture_rect(_shadow_tex, Rect2(c + Vector2(w * l[2], -1.0) - sz * 0.5, sz), false, Color(SHADOW_COL, minf(1.0, l[3] * BLEND) * a))


func uy(d) -> float: # tâm thân đệ tử
	return gy(d) - 46.0 * sc(d)


func ey(d) -> float: # tâm thân yêu
	return gy(d) - 24.0 * sc(d)


func ux(pos: float) -> float:
	return xp(pos)


func ex(pos: float) -> float:
	return xp(pos)


func snd(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if sfx != null:
		sfx.play(name, pitch, vol_db)


func show_banner(text: String, col := GOLD, dur := 1.4) -> void:
	banner_detail = ""
	banner_text = text
	banner_col = col
	banner_t = dur
	banner_max = dur


## Thế trận vừa lập lúc chuẩn bị thì hiện băng tên + hiệu quả; đang có băng khác / bảng che màn / kéo thả thì chờ.
func _sync_formations() -> void:
	if game == null or battle != null or game.phase != "prep":
		_forms = {}
		return
	_forms = Formations.effects(game.on_field(), game.mods, game.heir_id, game.formation_focus) if game.mods.get("line", false) else {}
	for key in _forms_told.keys():
		if not _forms.has(key):
			_forms_told.erase(key)
	if banner_hold or banner_t > 0.0 or get_viewport().gui_is_dragging():
		return
	var fresh := _forms.keys().filter(func(key): return not _forms_told.has(key))
	if fresh.is_empty():
		return
	for key in fresh:
		_forms_told[key] = true
	show_banner("  ·  ".join(fresh.map(func(key): return Formations.title(key))), FORM_COL, 2.4)
	banner_detail = "   ·   ".join(fresh.map(func(key): return _forms[key]))


func start(b) -> void:
	skill_vfx.clear_all()
	summon_fx.clear_all() # vào trận thì mọi đệ tử hiện đủ
	battle = b
	_walk_t.clear()
	_unit_stride.clear()
	_last_stride.clear()
	for k in _boss_vp: # boss trận trước: bỏ SubViewport chuyển động
		_boss_vp[k][0].queue_free()
	_boss_vp.clear()
	_react.clear()
	_sparks.clear()
	_stop = 0.0
	_stop_cd = 0.0
	_hl_reset()
	acc = 0.0
	claw_tick = -1
	notified = false
	_bb_t = 0.0
	# băng đầu trận kèm tên các thế trận có hiệu lực trong trận này
	var on: Array = Formations.detect(game.on_field(), game.mods).keys()
	show_banner(Txt.t("ui.field.wave", {"n": game.wave}), GOLD, 1.4 if on.is_empty() else 2.2)
	banner_detail = "   ·   ".join(on.map(func(key): return Formations.title(key)))
	for key in on:
		_forms_told[key] = true
	snd("wave_start")


func skip() -> void:
	if battle == null:
		return
	battle.run_to_end()
	battle.fx.clear()
	battle.vfx.clear()
	skill_vfx.clear_all()
	battle.sfx_q.clear()
	battle.hits.clear()
	_sparks.clear()
	_stop = 0.0
	_hl_reset() # bỏ qua: tắt ngay chậm/phóng


func _process(delta: float) -> void:
	if _stop > 0.0: # ngưng khung: đứng hình cả mô phỏng lẫn hoạt ảnh, màn vẫn rung
		_stop -= delta
		queue_redraw()
		return
	_stop_cd = maxf(0.0, _stop_cd - delta)
	var rdt := minf(delta, 0.1)
	clock += rdt
	shake = maxf(0.0, shake - rdt * 2.5)
	_flash = maxf(0.0, _flash - rdt / STRIKE_FLASH_T)
	if not banner_hold:
		banner_t = maxf(0.0, banner_t - rdt)
	_bb_t = maxf(0.0, _bb_t - rdt)
	# parallax: theo chuột khi ở trong khung, cộng lắc rất chậm; làm mượt để không giật
	var target := Vector2(sin(clock * 0.21) * PARALLAX_SWAY, 0.0)
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp):
		target.x += clampf(mp.x / W * 2.0 - 1.0, -1.0, 1.0) * (1.0 - PARALLAX_SWAY)
		target.y = mp.y / H * 2.0 - 1.0
	par = par.lerp(target, 1.0 - exp(-rdt * 2.5))
	_sync_formations()
	_prep_motion(rdt)
	_cheer_tick(rdt)
	_sync_drag_preview()
	if battle == null:
		if _hl != null or _cam != Transform2D.IDENTITY:
			_hl_reset()
	else:
		_tk_tick(rdt)
		var srt := rdt * _slow # thời gian thật × tốc trận hiện tại (0 lúc đứng hình vì tuyệt kĩ)
		if battle.over == "":
			acc += srt * speed
			while acc >= 0.1 and battle.over == "":
				acc -= 0.1
				_snap_hp()
				battle.step()
				if _tk_after_step(): # vừa có tuyệt kĩ / đòn chờ vừa giáng: dừng bước, đứng hình ngay khung này
					break
		else: # hết trận: đi nốt bước cuối, không nhảy tới đích
			acc = minf(acc + srt * speed, 0.1)
		var showing: bool = _tk_cur != null
		var vt := srt * minf(speed, 2.0)
		var nt := rdt * minf(speed, 2.0) if showing else vt # số, phản ứng, tia: chạy theo giờ thật lúc đứng hình
		var ft := rdt if showing else srt
		for f in battle.fx:
			f.life -= ft
			f.age = float(f.get("age", 0.0)) + ft
			f.dy -= ft * (52.0 if _uses_damage_font(f.text) else 26.0) # số bay nhanh hơn để đòn liên tiếp không đè nhau
		battle.fx = battle.fx.filter(func(f): return f.life > 0.0)
		_tk_release()
		for v in battle.vfx:
			if v.new and not v.get("tk_wait", false):
				v.new = false
				if v.kind == "claw":
					claw_tick = battle.n
				var mute: bool = not PASSIVE_FX and is_passive_vfx(String(v.kind))
				if not mute:
					_vfx_sound(v)
				if mute:
					v.hid = true # tắt hình + âm bị động: các hàm _xx_update / tran_fx bỏ qua v.hid
					v.px = true # _draw_vfx cũng bỏ
				elif String(v.kind).begins_with("sk_"):
					if not SK_NO_SHEET.has(v.kind):
						skill_vfx.play(v)
				elif ACTIVE_FX.has(v.kind):
					_play_active(v)
				elif v.kind == "kiem" or TAM.has(v.kind): # chém ngang / đòn 3 môn tự vẽ: kéo dài cho đủ nhịp demo (0,45 s), chỉ hình ảnh
					v.life = CHEM_DUR
					v.max = CHEM_DUR
				elif YeuFx.EXT_LIFE.has(v.kind): # Tự Bạo / Hồi Phục / đánh thường yêu / Địa Chấn: kéo dài cho đủ nhịp demo Yêu Thú v3, chỉ hình ảnh
					v.life = float(YeuFx.EXT_LIFE[v.kind])
					v.max = v.life
				elif v.kind == "khoi_no" or v.kind == "thu_cao": # vẽ riêng ở battle_view_fx
					v.px = true
				elif v.get("claw", false): # đòn thường khi hợp thể: vệt móng (_tc_update)
					v.px = true
					v.life = 0.6
					v.max = 0.6
				elif v.kind in ["thu","tran","khoi"] and not v.has("puppet"):
					v.max = 0.36
					v.life = 0.36
				elif ATTACK_FX.has(v.kind) and not ATTACK_FX[v.kind].get("custom", false) and not SkillVfx.sheet(v.kind, String(v.get("tone", "")), "atk").is_empty():
					var a: Dictionary = ATTACK_FX[v.kind]
					if a.has("proj"):
						skill_vfx.play_proj(v, a) # đạn bay tới đích rồi mới nổ
					else:
						skill_vfx.play(v, "atk", a.from, a.enemy, a.flip, a.get("body", false))
					v.px = true # đã phát bằng pixelfx: _draw_vfx bỏ nét vẽ tay
				elif BOSS_FX.has(v.kind) and not BOSS_FX[v.kind].get("custom", false): # custom: vẽ tay trong _draw_vfx
					var bf: Dictionary = BOSS_FX[v.kind]
					if bf.has("tone"):
						v.tone = bf.tone # Huyết Trảo luôn đỏ máu
					if not SkillVfx.sheet(v.kind, String(v.get("tone", "")), "boss").is_empty():
						v.px_k = bf.k
						if bf.get("hold", false):
							v.hold = v.max # lặp suốt thời gian hiệu lực của chiêu
						skill_vfx.play(v, "boss", bf.from, bf.enemy, false, bf.get("body", false))
						v.px = not bf.get("draw", false) # draw: vẽ tay chồng thêm cho rõ vùng trúng
			if v.has("rt"): # trận đồ đã mở: tuổi theo giờ thật lúc đứng hình (bật ra, xoay), giờ trận khi chạy
				v.rt = float(v.rt) + nt
			v.life -= vt
		battle.vfx = battle.vfx.filter(func(v): return v.life > 0.0)
		for s in _tk_live:
			# Cảnh bỏ qua đứng hình vẫn cần nhận tín hiệu hết loạt bắn.
			if s.wait != "":
				s.poll(battle)
			s.advance(vt, rdt)
		var gone: Array = _tk_live.filter(func(s): return not s.alive())
		for s in gone:
			_tk_flush(s.rec)
			s.finish()
		_tk_live = _tk_live.filter(func(s): return s.alive())
		for s in battle.sfx_q:
			if s == "boss_appear":
				snd(s)
				for e in battle.enemies:
					if e.boss and e.alive:
						_boss_intro(e)
						break
			elif s != "":
				snd(s)
		battle.sfx_q.clear()
		_consume_hits()
		_tick_react(nt)
		for u in battle.units:
			u.atk_t = maxf(0.0, u.atk_t - srt * speed)
			_tick_unit_stride(u, srt * speed)
		for e in battle.enemies:
			e.atk_t = maxf(0.0, e.atk_t - srt * speed)
			if not _tk_dead.has(_rkey(e)):
				e.death_t = maxf(0.0, e.death_t - srt)
			# Đang đi thì bước theo tốc độ; dừng (cắn, choáng, chết) thì về khung đứng.
			if _enemy_moving(e):
				_walk_t[e.ord] = float(_walk_t.get(e.ord, 0.0)) + srt * speed * float(e.sp) / WALK_REF_SP
				_last_stride[e.ord] = Vector2(_vt(), _walk_t[e.ord])
			else:
				_walk_t[e.ord] = 0.0
		_alpha = clampf(acc / 0.1, 0.0, 1.0)
		if battle.n == claw_tick:
			_alpha = 1.0
		if battle.over != "" and not notified and _tk_cur == null and _tk_q.is_empty(): # trình diễn xong tuyệt kĩ cuối mới báo
			notified = true
			if battle.over == "win":
				show_banner(Txt.t("ui.field.win"), Color(0.5, 0.9, 0.6), 1.8)
				snd("win")
				_cheer_start()
			else:
				show_banner(Txt.t("ui.field.lose"),Color(1, 0.4, 0.35), 2.2)
				var timeout: bool = battle.t >= battle.TIME_LIMIT
				banner_detail = Txt.t("ui.field.lose_timeout" if timeout else "ui.field.lose_dead", {"n": battle.veins_lost})
				snd("lose")
			finished.emit()
	queue_redraw()
	if tip_layer != null:
		tip_layer.queue_redraw()
	if note_layer != null:
		note_layer.queue_redraw()
	if _tk_add != null:
		_tk_add.queue_redraw()
		_tk_ui.queue_redraw()


## Sheet pixelfx bị động không phát nữa (vẫn phát âm, 2026-12-19): đã có tín hiệu khác — số chí mạng to (crit_hit),
## số hồi "+" (heal_pop), đòn thứ hai đã vẽ (double_slash); pierce khó đọc. Kiểu pixel thô chồng lên thân gây rối.
const SK_NO_SHEET := ["sk_crit_hit", "sk_heal_pop", "sk_double_slash", "sk_pierce"]


func _vfx_sound(v) -> void:
	match v.kind:
		"the": snd("hit_the")
		"tk_hong_chan": snd("ult_the", 1.12, -6.0)
		"tk_minh_vuong_phan_chan": snd("ult_the", 1.35, -4.0)
		"kiem": snd("hit_kiem")
		"loi": snd("hit_loi")
		"dan": snd("hit_dan")
		"thu": snd("hit_thu")
		"tran": snd("hit_tran")
		"khoi": snd("hit_khoi", 1.15 if v.has("puppet") else 1.0) # rối con: tiếng gỗ cao hơn chủ
		"heal": snd("heal")
		"khoi_no": # Bạo Liệt Khôi; rối con (bán kính nhỏ) nhẹ hơn
			var big: bool = float(v.get("r", 1.0)) > 1.0
			snd("punch", 0.5 if big else 0.8, 0.0 if big else -5.0)
			shake = maxf(shake, 0.4 if big else 0.15)
		"thu_cao": snd("claw", 0.8)
		"claw": snd("claw", randf_range(0.8, 1.2))
		"enemy_bolt": snd("zap", randf_range(1.3, 1.5), -6.0)
		"thi_boom":
			snd("punch", 0.6)
			shake = maxf(shake, 0.4)
		"vu_heal": snd("heal", 0.8, -4.0)
		"anh_leap": snd("claw", 0.6, -4.0)
		"anh_land": snd("punch", 0.9, -4.0)
		"brood_dig": snd("hit_row", 0.5, -6.0)
		"brood_out": snd("claw", 1.4, -4.0)
		"minh_tran": snd("ult", 0.6, -6.0)
		"minh_tan": snd("zap", 0.6, -6.0)
		"lang_charge": snd("ult", 0.7, -3.0)
		"lang_beam": snd("zap", 0.45)
		"huyet_trao": snd("claw", 0.6)
		"vi_phong": snd("hit_row", 0.8)
		"huyen_giap": snd("boss_shell")
		"ho_hieu_lenh": snd("boss_appear", 1.25, -2.0)
		"dia_chan":
			snd("punch", 0.45)
			snd("hit_row", 0.6, -4.0)
			shake = 1.0
		"enemy_die": snd("enemy_die", randf_range(0.9, 1.1))
		"unit_die": snd("unit_die")
		"leak":
			snd("leak")
			shake = 1.0
		"tk_dai_canh_hit": snd("blade", randf_range(1.1, 1.3), -6.0)


## Tuyệt kĩ: phát sheet tk_* (v.hold = lặp suốt hiệu lực, v.ent = bám theo người). Có sheet và không cần vẽ tay
## chồng thêm thì đánh dấu v.px để _draw_vfx bỏ nét dự phòng.
func _play_active(v: Dictionary) -> void:
	if TK2.has(v.kind) and not SkillVfx.tk2_sheet(String(v.kind), String(TK2[v.kind].get("anchor", "center"))).is_empty():
		var c: Dictionary = TK2[v.kind]
		for lk in c.get("layers", []): # lớp pixelfx giữ lại bên dưới tranh
			var lv: Dictionary = v.duplicate()
			lv.kind = lk
			_play_active(lv)
		skill_vfx.play_paint(v, c)
		if not c.get("draw", false):
			v.px = true
		return
	var a: Dictionary = ACTIVE_FX.get(v.kind, ACTIVE_LAYERS.get(v.kind, {}))
	for lk in a.get("layers", []): # lớp chồng: bản sao sự kiện với kind khác (vẽ dưới lớp chính: phát trước)
		var lv: Dictionary = v.duplicate()
		lv.kind = lk
		_play_active(lv)
	if a.has("tran"): # trận đồ dưới đất: vẽ ở lớp mặt đất (_draw_tran, dưới chân nhân vật)
		v.tran = String(a.tran)
		if not v.has("rt"):
			v.rt = 0.0
		if not a.get("tran_px", false):
			v.px = true
			return
	if SkillVfx.sheet(String(v.kind), String(v.get("tone", "")), "tk").is_empty():
		return
	if a.has("k"):
		v.px_k = float(a.k)
	if a.has("ky"):
		v.px_ky = float(a.ky)
	if a.has("loop"):
		v.px_loop = a.loop
	if a.has("rate"):
		v.px_rate = float(a.rate)
	if a.has("until"):
		v.px_until = String(a.until)
	if a.get("link", false):
		v.link = true
	if a.has("f0"):
		v.px_f0 = int(a.f0)
	if a.has("delay"): # chờ kiếm rơi chạm đất mới nổ
		v.px_delay = float(a.delay)
	skill_vfx.play(v, "tk", a.from, a.enemy, false, a.get("body", false))
	if not a.get("draw", false):
		v.px = true


# ---------------- tuyệt kĩ: đóng băng thời gian + cảnh trình diễn ----------------
## Máu mọi người trước bước trận sắp chạy (để thanh máu của người trúng tuyệt kĩ chỉ tụt lúc đòn trúng trong cảnh).
func _snap_hp() -> void:
	_hp_snap.clear()
	for f in battle.units + battle.enemies:
		_hp_snap[_rkey(f)] = [float(f.hp), float(f.get("stun_t", 0.0)), float(f.get("slow_t", 0.0)), float(f.get("nc_t", 0.0))]


## Tuyệt kĩ của một kind vfx tk_* ("" nếu không nhận ra).
func _tk_skill_of(kind: String) -> String:
	if _tk_kind_skill.is_empty():
		for id in VK.ACTIVES:
			_tk_kind_skill["tk_" + String(id).get_slice(".", 1)] = String(id)
	for pre in _tk_kind_skill:
		if kind.begins_with(pre):
			return _tk_kind_skill[pre]
	return ""


## Sau mỗi bước trận: ghi lần ra chiêu mới, chuyển vfx theo sau cho cảnh. Trả true nếu phải dừng bước (đứng hình).
func _tk_after_step() -> bool:
	var stop := false
	var charges: Array = battle.vfx.filter(func(v): return v.new and String(v.kind) == "tk_charge" and not v.has("cast"))
	if not charges.is_empty():
		var recs: Array = charges.map(func(ch): return _tk_record(ch))
		_tk_own_push(recs)
		while _tk_q.size() > HL_MAX_Q:
			_tk_start(_tk_q.pop_front(), false)
		stop = true
	for v in battle.vfx:
		if v.new and not v.has("cast") and not v.has("extra") and TK_FOLLOW.has(String(v.kind)): # extra = nhịp phụ Hoá: phát riêng
			var rec = _tk_rec_for(v)
			if rec == null:
				continue
			v.cast = rec.serial
			if rec.has("scene"):
				if is_same(rec.scene, _tk_cur) and String(v.kind) == "tk_ngu_loi":
					_tk_hold_step(rec) # số / phản ứng của thiên lôi chờ cột sét hiện rõ (điểm trúng đặt trong _strike)
				if rec.scene.on_vfx(v):
					v.px = true
					v.new = false
			else: # bản ghi còn chờ trong hàng: cảnh dựng sau sẽ phát lại
				v.tk_wait = true
				rec.vfx.append(v)
	if _tk_cur != null and _tk_slow() <= 0.0:
		stop = true
	return stop


## Bản ghi của lần ra chiêu sinh ra vfx v (cảnh đang đứng → hàng đợi → cảnh còn vẽ). Ghép theo người ra chiêu
## (v.src = ord, Actives._vfx) để hai đệ tử cùng chiêu không giành cảnh của nhau; vfx không có src thì theo chiêu.
func _tk_rec_for(v: Dictionary):
	var sk := _tk_skill_of(String(v.kind))
	var recs: Array = []
	if _tk_cur != null:
		recs.append(_tk_cur.rec)
	for i in range(_tk_q.size() - 1, -1, -1):
		recs.append(_tk_q[i])
	for i in range(_tk_live.size() - 1, -1, -1):
		recs.append(_tk_live[i].rec)
	for rec in recs:
		if TkScene.VISUAL.get(rec.skill, rec.skill) == sk and _tk_same_caster(rec, v):
			return rec
	return null


## v thuộc lần ra chiêu rec: cùng người ra chiêu (khi cả hai có mã), hoặc không phân biệt được thì nhận.
func _tk_same_caster(rec: Dictionary, v: Dictionary) -> bool:
	if not v.has("src") or rec.u == null:
		return true
	return int(v.src) == int(rec.u.ord)


## Ghi một lần ra chiêu (vfx tk_charge, from/fr = chỗ người ra chiêu): giữ vfx của chiêu (tk_wait), số sát thương mới,
## phản ứng nhận đòn, yêu gục trong khung này tới lúc cảnh nhả.
func _tk_record(ch: Dictionary) -> Dictionary:
	var cu = null
	var best := 1.0
	for u in battle.units:
		if not u.has("tk"):
			continue
		if ch.has("src"): # mã người ra chiêu do Actives._vfx gắn
			if int(u.ord) == int(ch.src):
				cu = u
				break
			continue
		var d: float = absf(float(u.pos) - float(ch.from)) + absf(float(u.row) - float(ch.get("fr", 1.0)))
		if d < best:
			best = d
			cu = u
	_tk_serial += 1
	var rec := {"serial": _tk_serial, "u": cu, "skill": String(cu.tk) if cu != null else "", "vfx": [ch], "fx": [], "hits": [],
		"dvfx": [], "st": [], "push": {}, "t_sim": float(battle.t)}
	ch.cast = _tk_serial
	ch.tk_wait = true
	for v in battle.vfx:
		if v.new and not v.has("cast") and not v.has("extra") and String(v.kind).begins_with("tk_") and _tk_skill_of(String(v.kind)) == TkScene.VISUAL.get(rec.skill, rec.skill) and _tk_same_caster(rec, v):
			v.cast = _tk_serial
			v.tk_wait = true
			rec.vfx.append(v)
	_tk_hold_step(rec)
	for v in battle.vfx:
		if v.new and String(v.kind) == "enemy_die" and not v.has("cast"):
			var de = null
			for e in battle.enemies:
				if not e.alive and float(e.death_t) > 0.0 and absf(float(e.pos) - float(v.to)) < 0.01:
					de = e
			v.cast = _tk_serial
			v.tk_wait = true
			rec.dvfx.append([de, v])
			if de != null:
				_tk_dead[_rkey(de)] = true
	var seen := {}
	for it in rec.fx + rec.hits:
		if it[0] != null:
			seen[_rkey(it[0])] = true
	for e in battle.enemies: # yêu chỉ dính choáng / chậm / Nhuyễn Cân (không số): cũng chờ điểm trúng mới hiện
		var k0 := _rkey(e)
		if seen.has(k0) or not _hp_snap.has(k0):
			continue
		var sn: Array = _hp_snap[k0]
		if float(e.get("stun_t", 0.0)) > float(sn[1]) + 1e-4 or float(e.get("slow_t", 0.0)) > float(sn[2]) + 1e-4 or float(e.get("nc_t", 0.0)) > float(sn[3]) + 1e-4:
			rec.st.append([e, null])
			seen[k0] = true
	for it in rec.fx + rec.hits + rec.st:
		if it[0] != null:
			var k := _rkey(it[0])
			if not _tk_hp0.has(k):
				_tk_hp0[k] = float(_hp_snap[k][0]) if _hp_snap.has(k) else float(it[0].hp)
	_tk_q.append(rec)
	return rec


## Người bị chiêu dời chỗ trong bước vừa chạy (yêu bị đẩy lùi, Thể tu lướt): ghi độ dời vào bản ghi gây ra (rec.push).
## _tk_place giữ họ ở chỗ cũ tới khi cảnh dựng, rồi cảnh trượt / lướt từ đó — không hiện chỗ mới rồi giật về.
## Người khác giữ nguyên nội suy của bước.
const TK_PUSH_KINDS := ["roar", "dash", "stampede"]
const TK_JUMP := 0.3 # ô mỗi bước: xa hơn thế không phải đi bộ


func _tk_own_push(recs: Array) -> void:
	var pushers: Array = recs.filter(func(r): return VK.ACTIVES.has(r.skill) and TK_PUSH_KINDS.has(String(VK.ACTIVES[r.skill].kind)))
	for f in battle.units + battle.enemies:
		var d := Vector2(float(f.pos) - float(f.prev_pos), float(f.row) - float(f.prev_row))
		var owner_rec = null
		if f.get("is_unit", false):
			if d.length() > TK_JUMP:
				for r in recs:
					if is_same(r.u, f):
						owner_rec = r
		elif not pushers.is_empty() and (d.x > 0.02 or d.length() > TK_JUMP): # yêu đi về bên trái: dời sang phải là bị đẩy
			owner_rec = pushers[0]
		if owner_rec != null:
			owner_rec.push[_rkey(f)] = [f, d]
			f.prev_pos = f.pos # độ dời do cảnh diễn, không nội suy nữa
			f.prev_row = f.row


## Giữ số sát thương mới và phản ứng nhận đòn của bước vừa chạy vào bản ghi (nhả theo điểm trúng của cảnh).
func _tk_hold_step(rec: Dictionary) -> void:
	var keep: Array = []
	for f in battle.fx:
		if not f.get("skill", false) and not f.get("held", false) and float(f.life) >= 0.9 - 1e-4:
			f.held = true
			rec.fx.append([f.get("key"), f])
		else:
			keep.append(f)
	battle.fx = keep
	for h in battle.hits:
		rec.hits.append([h.tgt, h])
	battle.hits.clear()


## Dựng cảnh cho một bản ghi. freeze: đóng băng trận tới hết pha trình diễn; không thì phát ngay theo giờ trận.
func _tk_start(rec: Dictionary, freeze: bool) -> void:
	var cu = rec.u
	if cu == null or not VK.ACTIVES.has(String(rec.skill)):
		_tk_flush(rec)
		return
	var keys := {}
	for it in rec.fx + rec.hits + rec.st:
		if it[0] != null:
			keys[_rkey(it[0])] = true
	var s = TkScene.new(self, cu, String(rec.skill), rec.vfx, int(rec.serial), keys)
	s.rec = rec
	rec.scene = s
	for k in s.kbs.keys(): # cảnh đẩy lùi theo số của chiêu: dùng đúng độ dời đã ghi, không có thì thôi
		if not rec.push.has(k):
			s.kbs.erase(k)
	for k in rec.push:
		var f = rec.push[k][0]
		if s.kbs.has(k):
			s.kbs[k].d = rec.push[k][1]
		elif not (s.looks.has(k) and s.looks[k].call(0.0).has("at")): # chiêu không có hình đẩy riêng: trượt lúc trúng
			s.knock(f, rec.push[k][1], s.impact_for(f) + TkScene.SHIFT)
	for v in rec.vfx:
		if TkScene.OWNS.has(String(v.kind)):
			v.px = true
			v.new = false
			v.tk_wait = false
	for v in rec.vfx:
		if TK_FOLLOW.has(String(v.kind)):
			s.on_vfx(v)
	if freeze and cu.alive and battle != null:
		_tk_cur = s
		_tk_rt = 0.0
		if _zk <= 0.01:
			_cam_c = s.focus
		_hl = {"u": cu, "name": Actives.hoa_name(String(rec.skill)) if bool(cu.get("tk_hoa", false)) else String(VK.skill_name(rec.skill)), "t": 0.0, "out": -1.0}
	else: # không đóng băng: cảnh chạy theo giờ trận, số / phản ứng vẫn chờ điểm trúng của cảnh (_tk_release)
		_tk_live.append(s)


## Lần ra chiêu skill dính tới e (người ra chiêu hoặc đích) còn trong hàng đợi, chưa dựng cảnh.
func _tk_queued(e, skill: String) -> bool:
	for rec in _tk_q:
		if rec.skill == skill and (is_same(rec.u, e) or rec.vfx.any(func(v): return is_same(v.get("ent"), e))):
			return true
	return false


## Nhả mọi thứ còn giữ của bản ghi (số, phản ứng, yêu gục, vfx chờ hiện).
func _tk_flush(rec: Dictionary) -> void:
	_tk_release_rec(rec, null)
	for v in rec.vfx:
		v.tk_wait = false


## Nhả số / phản ứng / yêu gục của bản ghi mà cảnh s đã tới điểm trúng (s = null: nhả hết).
func _tk_release_rec(rec: Dictionary, s) -> void:
	for lst in ["fx", "hits", "dvfx", "st"]:
		var keep: Array = []
		for it in rec[lst]:
			var e = it[0]
			if s != null and float(s.t) < s.impact_for(e):
				keep.append(it)
				continue
			if e != null:
				_tk_hp0.erase(_rkey(e))
				if lst == "dvfx":
					_tk_dead.erase(_rkey(e))
			match lst:
				"fx":
					it[1].held = false
					it[1].life = 0.9
					var num: Dictionary = it[1]
					if not num.has("kind") or not battle.merge_num(num.key, float(num.val), String(num.kind), num.col):
						battle.fx.append(num)
				"hits":
					battle.hits.append(it[1])
				"dvfx":
					it[1].tk_wait = false
		rec[lst] = keep


func _tk_release() -> void:
	if _tk_cur != null:
		_tk_release_rec(_tk_cur.rec, _tk_cur)
	for s in _tk_live:
		_tk_release_rec(s.rec, s)


## Cảnh hẹn hiện một vfx không do cảnh vẽ (trận đồ, khiên, khói…).
func _tk_play(v: Dictionary) -> void:
	v.tk_wait = false


## Hệ số tốc trận: 0 lúc cảnh đang đứng hình; chiêu chờ sự kiện sim thì chạy chậm wait_k từ sim_from.
func _tk_slow() -> float:
	if _tk_cur == null:
		return 1.0
	if _tk_cur.wait != "" and _tk_cur.t >= _tk_cur.sim_from - 1e-4:
		return _tk_cur.wait_k
	return 0.0


## Mỗi khung (giờ thật): tiến cảnh đang đứng, hết pha thì nhả trận, lấy bản ghi kế; đặt _slow, tên chiêu, phép phóng.
func _tk_tick(rdt: float) -> void:
	if _tk_cur != null:
		var s = _tk_cur
		_tk_rt += rdt
		s.poll(battle)
		# Không cắt cảnh chờ tia/đòn thật khi tăng tốc phần mở đầu.
		s.advance(rdt * minf(speed, 2.0) * s.intro_rate(), rdt)
		var limit := TK_FREEZE_MAX_FAST if speed >= 4.0 else TK_FREEZE_MAX
		if s.sim_from >= 0.0:
			limit += 1.4 / maxf(speed, 1.0)
		if _tk_rt >= limit:
			s.wait = ""
			s.end_t = minf(s.end_t, s.t)
		if s.freeze_done() and _tk_rt >= TK_FREEZE_MIN:
			if not _tk_flog.is_empty(): # ghi số giây thật đã đứng
				_tk_flog[_tk_flog.size() - 1][2] = _tk_rt
			_tk_cur = null
			_tk_release_rec(s.rec, s) # phần chưa tới điểm trúng (cảnh bị cắt sớm) nhả dần khi cảnh vẽ nốt (_tk_release)
			_tk_live.append(s)
			if _hl != null:
				_hl.out = 0.0
	if _tk_cur == null:
		while not _tk_q.is_empty():
			var rec: Dictionary = _tk_q.pop_front()
			var fresh: bool = rec.u != null and rec.u.alive and float(battle.t) - float(rec.t_sim) <= HL_STALE * maxf(1.0, speed * 0.5)
			var est: float = TK_FREEZE_MAX_FAST if speed >= 4.0 else TK_FREEZE_MAX
			if fresh and not PlayUI.tk_freeze_ok(_tk_flog, int(rec.u.ord), float(rec.t_sim), est):
				fresh = false # hết ngân sách: cảnh vẫn phát, trận chạy tiếp
			if fresh:
				_tk_flog.append([int(rec.u.ord), float(rec.t_sim), est])
			_tk_start(rec, fresh)
			if _tk_cur != null:
				break
	_slow = _tk_slow()
	if _hl != null:
		_hl.t = float(_hl.t) + rdt
		if float(_hl.out) >= 0.0:
			_hl.out = float(_hl.out) + rdt
			if float(_hl.out) >= HL_OUT:
				_hl = null
	_zk = move_toward(_zk, 1.0 if _tk_cur != null else 0.0, rdt / (HL_IN if _tk_cur != null else HL_OUT))
	var env := smoothstep(0.0, 1.0, _zk)
	var punch := 0.0
	var fc := _cam_c
	if _tk_cur != null:
		fc = _tk_cur.focus
		punch = _tk_cur.punch
	for s in _tk_live:
		punch = maxf(punch, s.punch)
	_cam_c = _cam_c.lerp(fc, 1.0 - exp(-rdt * 8.0))
	var z := (1.0 + (HL_ZOOM - 1.0) * env) * (1.0 + punch)
	var o := Vector2(W * 0.5, H * 0.6) - _cam_c * z
	o.x = clampf(o.x, W - W * z, 0.0)
	o.y = clampf(o.y, H - H * z, 0.0)
	_set_cam(Transform2D(0.0, Vector2(z, z), 0.0, o))


## Cảnh đang vẽ (đứng hình + vẽ nốt).
func _tk_scenes() -> Array:
	var out: Array = _tk_live.duplicate()
	if _tk_cur != null:
		out.append(_tk_cur)
	return out


## Chỗ vẽ (pos, độ sâu) của người sau dịch chuyển của cảnh (lướt Kháng Long, đẩy lùi chờ điểm trúng).
func _tk_place(e, base: Vector2) -> Vector2:
	if not _tk_q.is_empty():
		var key := _rkey(e)
		for rec in _tk_q: # cảnh chưa dựng: còn đứng ở chỗ trước khi bị dời
			if rec.push.has(key):
				base -= rec.push[key][1]
	for s in _tk_scenes():
		base = s.place(e, base)
	return base


## Diện mạo người trong cảnh (tư thế, nén, ngả, bóng lướt…). Minh Vương: còn giáp thì giữ tư thế ấn.
func _tk_look(e) -> Dictionary:
	var out := {}
	var mine := false
	for s in _tk_scenes():
		out.merge(s.look(e), true)
		mine = mine or is_same(s.u, e)
	# Giữ tư thế chắp tay khi còn giáp mà cảnh đã xong — trừ khi Thể tu đứng yên 2.5D: tư thế 2.5D tan cùng chuông
	# (như demo), về thế đứng yên 2.5D thay vì ảnh tư thế phẳng.
	if not VK.USE_CHIBI and not mine and not out.has("pose") and e.get("is_unit", false) and String(e.get("tk", "")) == "the.minh_vuong" and float(e.get("tk_sh_t", 0.0)) > 0.0 and _d25_idle(unit_sprite(e)).is_empty():
		var tex: Texture2D = TkScene._load(TkScene.POSE_DIR % "the_an")
		if tex != null:
			out.pose = {"tex": tex, "k": clampf(float(e.tk_sh_t) / 0.3, 0.0, 1.0), "lean": 0.0, "hop": 0.0}
	return out


## Máu hiển thị (giữ mức trước đòn tới lúc cảnh nhả số của người đó).
func _disp_hp(f) -> float:
	return float(_tk_hp0.get(_rkey(f), f.hp))


func _tk_draw_layer(c: CanvasItem, pass_name: String) -> void:
	if battle == null:
		return
	if pass_name == "ui":
		_draw_combat_ui()
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _tk_scenes():
		s.draw_pass(c, pass_name)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _set_cam(t: Transform2D) -> void:
	_cam = t
	for c in [skill_vfx, summon_fx, _atk_sh, _tk_sh, _tk_add, _tk_ui]:
		if c != null:
			c.position = t.origin
			c.scale = t.get_scale()


## Hết trận: các node shader dùng lại (pool ColorRect ở _atk_sh/_tk_sh) chỉ được cập nhật trong _draw_battle nên giữ nguyên
## khung cuối (vòng sáng, trận ấn…) — ẩn hết, đợt sau _xx_update tự bật lại cái cần; xoá cả pixelfx đang phát.
func _fx_hide_all() -> void:
	for layer in [_atk_sh, _tk_sh]:
		if layer == null:
			continue
		for n in layer.get_children():
			if n != _yeu and n is CanvasItem:
				n.visible = false
	if _yeu != null and _yeu.has_method("hide_all"):
		_yeu.hide_all()
	if skill_vfx != null:
		skill_vfx.clear_all()


func _hl_reset() -> void:
	for s in _tk_scenes():
		s.finish()
	_hl = null
	_tk_q.clear()
	_tk_flog.clear()
	_tk_cur = null
	_tk_live.clear()
	_tk_hp0.clear()
	_tk_dead.clear()
	_zk = 0.0
	_slow = 1.0
	_flash = 0.0
	_set_cam(Transform2D.IDENTITY)


## Mức phóng khung 0 → 1 (tên bị động lùi lại khi đang trình diễn tuyệt kĩ).
func _hl_env() -> float:
	return smoothstep(0.0, 1.0, _zk)


## Chỗ tên chiêu (toạ độ khung) — điểm neo + nửa rộng.
func _hl_name_at() -> Array:
	var u = _hl.u
	var s := sc(float(u.row))
	var base := _tk_place(u, Vector2(float(u.pos), float(u.row)))
	var p: Vector2 = _cam * Vector2(xp(base.x), gy(base.y) - 156.0 * s)
	var half := (callout_font().get_string_size(String(_hl.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 76.0) * 0.5 * HL_NAME_K
	p.x = clampf(p.x, half + 4.0, W - half - 4.0)
	p.y = maxf(p.y, 64.0) # mép trên sân có thể bị cắt (ui_play._fit_field)
	return [p, half]


## Khung tên chiêu trên sân (toạ độ sân) — chữ trạng thái của cảnh tránh chồng lên.
func _hl_name_rect() -> Rect2:
	if _hl == null or battle == null:
		return Rect2()
	var q := _hl_name_at()
	var p: Vector2 = q[0]
	var half: float = q[1]
	var r := Rect2(p.x - half, p.y - 34.0 * HL_NAME_K, half * 2.0, 50.0 * HL_NAME_K)
	return _cam.affine_inverse() * r


## Tên tuyệt kĩ đang trình diễn: nét bút như tên bị động nhưng to hơn, trên đầu người ra chiêu (toạ độ khung).
func _draw_hl_name() -> void:
	if _hl == null or battle == null or String(_hl.name) == "":
		return
	var a := 1.0 - clampf(float(_hl.out) / HL_OUT, 0.0, 1.0) if float(_hl.out) >= 0.0 else 1.0
	var q := _hl_name_at()
	draw_set_transform(q[0], 0.0, Vector2(HL_NAME_K, HL_NAME_K))
	_draw_callout(String(_hl.name), Vector2.ZERO, CALLOUT_LIFE - float(_hl.t) * 1.7, a)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Đặt phép vẽ cho nét kế tiếp trên sân: phép phóng _cam × rung màn × (pos, rot, scl).
func _xf(pos: Vector2, rot := 0.0, scl := Vector2.ONE) -> void:
	draw_set_transform_matrix(_cam * Transform2D(rot, scl, 0.0, pos + _shake_off))


# ---------------- phản ứng nhận đòn ----------------
func _rkey(f) -> String:
	return ("u%d" if f.is_unit else "e%d") % int(f.ord)


func _rst(f) -> Dictionary:
	var k := _rkey(f)
	if not _react.has(k):
		_react[k] = {"fl": 0.0, "rc": 0.0, "hv": false, "ln": 0.0, "dg": 0.0, "sh": 0.0, "gh": 1.0, "gd": 0.0}
	return _react[k]


## Ngưng khung d giây (thời gian thật; trận chạy nhanh thì ngắn lại), cách nhau ít nhất STOP_CD.
func _hit_stop(d: float) -> void:
	if _stop_cd > 0.0 or battle == null or battle.over != "":
		return
	_stop = d / maxf(1.0, speed)
	_stop_cd = STOP_CD


func _consume_hits() -> void:
	for h in battle.hits:
		var f = h.tgt
		var st := _rst(f)
		match h.kind:
			"hit":
				st.fl = FLASH_T
				st.rc = RC_T
				st.hv = h.heavy
				st.gd = GHOST_DELAY
				if f.is_unit:
					st.ln = LEAN_T
					if h.heavy: # boss đánh
						_hit_stop(0.08)
						shake = maxf(shake, 0.45)
				_spark(f, String(h.tone), h.heavy)
			"dodge":
				st.dg = DODGE_T
				snd("dodge", randf_range(0.92, 1.1))
			"armor":
				st.sh = SHIELD_T
				snd("block", randf_range(0.94, 1.08))
			"kill":
				st.fl = FLASH_T
				_hit_stop(0.045)
	battle.hits.clear()


## Tia va chạm ở điểm trúng: sao 4 cánh chớp nhanh + hạt văng theo hướng đòn, màu của người đánh.
func _spark(f, tone: String, heavy: bool) -> void:
	if _sparks.size() >= SPARKS_MAX:
		return
	var r := float(f.row)
	var s := sc(r)
	var p: Vector2
	var dir := -1.0 if f.is_unit else 1.0 # yêu bị đánh văng sang phải, đệ tử sang trái
	if f.is_unit:
		p = Vector2(xp(f.pos) + 14.0 * s, uy(r))
	else:
		var sz: float = float(VK.ENEMY[f.type].size) * s
		p = Vector2(ex(f.pos) - sz * 0.18, gy(r) - sz * 0.5)
	var col: Color = VK.TONE.get(tone, Color.WHITE)
	_sparks.append({"p": p, "v": Vector2.ZERO, "col": col, "life": 0.14, "max": 0.14, "star": true, "big": heavy})
	var quality: int = sfx.quality if sfx != null else 2
	var count := 10 if heavy else 6
	if quality == 0:
		count = 2 if heavy else 0
	elif quality == 1:
		count = 5 if heavy else 3
	for i in count:
		var a := randf_range(-1.1, 1.1) + (0.0 if dir > 0.0 else PI)
		var spd := randf_range(140.0, 340.0) * (1.25 if heavy else 1.0)
		_sparks.append({"p": p, "v": Vector2(cos(a), sin(a)) * spd + Vector2(0, -60), "col": col,
			"life": randf_range(0.25, 0.4), "max": 0.4, "star": false})


func _tick_react(vt: float) -> void:
	for f in battle.units + battle.enemies:
		var st := _rst(f)
		for k in ["fl", "rc", "ln", "dg", "sh"]:
			st[k] = maxf(0.0, float(st[k]) - vt)
		var frac := clampf(_disp_hp(f) / maxf(float(f.max_hp), 0.001), 0.0, 1.0)
		if st.gd > 0.0:
			st.gd -= vt
		else:
			st.gh = maxf(frac, float(st.gh) - vt * GHOST_RATE)
		st.gh = maxf(float(st.gh), frac) # hồi máu: vệt theo lên ngay
	for sp in _sparks:
		sp.life -= vt
		sp.p += sp.v * vt
		sp.v += Vector2(0.0, 600.0 * vt)
	_sparks = _sparks.filter(func(sp): return sp.life > 0.0)


## Độ giật lùi (px, chưa nhân phối cảnh): bật ra nhanh rồi trôi về.
func _recoil(st: Dictionary) -> float:
	if st.rc <= 0.0:
		return 0.0
	var p: float = 1.0 - st.rc / RC_T
	return (11.0 if st.hv else 6.0) * sin(minf(p * 2.0, 1.0) * PI * 0.5) * (1.0 - p) * 1.7


## Nén thân: dẹt xuống rồi bật lại trong 60% đầu của cú giật.
func _squash(st: Dictionary) -> Vector2:
	if st.rc <= 0.0:
		return Vector2.ONE
	var p: float = 1.0 - st.rc / RC_T
	if p >= 0.6:
		return Vector2.ONE
	var q := sin(p / 0.6 * PI) * 0.08 * (1.4 if st.hv else 1.0)
	return Vector2(1.0 + q, 1.0 - q)


func _draw_sparks() -> void:
	for sp in _sparks:
		var a: float = clampf(sp.life / sp.max, 0.0, 1.0)
		if sp.star:
			var sz: float = (40.0 if sp.big else 30.0) * (1.0 - a * 0.4)
			var pts := PackedVector2Array()
			for k in 8:
				var rr := sz if k % 2 == 0 else sz * 0.18
				var an := k * PI / 4.0
				pts.append(sp.p + Vector2(cos(an), sin(an)) * rr)
			draw_colored_polygon(pts, Color(1, 1, 1, a))
			draw_circle(sp.p, sz * 0.42, Color(sp.col, a * 0.6))
		else:
			draw_line(sp.p, sp.p - sp.v * 0.03, Color(sp.col, a), 2.5, true)


## Khiên lục giác loé lên khi giáp/miễn nuốt trọn đòn.
func _draw_shield_flash(c: Vector2, size: float, st: Dictionary) -> void:
	var p: float = 1.0 - st.sh / SHIELD_T
	var r := size * 0.55 + p * 8.0
	var pts := PackedVector2Array()
	for i in 7:
		var an := i * PI / 3.0 + PI / 6.0
		pts.append(c + Vector2(cos(an) * r * 0.8, sin(an) * r))
	var col := Color(0.55, 0.86, 1.0)
	draw_colored_polygon(pts.slice(0, 6), Color(col, 0.18 * (1.0 - p)))
	draw_polyline(pts, Color(col, 1.0 - p), 3.0, true)


# ---------------- tương tác: bấm để xem, kéo để xếp / hợp thành ----------------
func pos_from_x(x: float) -> float:
	return (x - FIELD_X0) / 76.0


## Độ sâu ứng với y của bàn chân (không làm tròn, có thể ngoài 0..2).
func _depth_at(foot_y: float) -> float:
	return (foot_y - ROW_Y[0]) / (ROW_Y[2] - ROW_Y[0]) * 2.0


func depth_from_y(foot_y: float) -> float:
	return snappedf(clampf(_depth_at(foot_y), 0.0, 2.0), 0.05)


func zone_rect() -> Rect2:
	return Rect2(xp(0.25), HORIZON_Y - 10, xp(5.25) - xp(0.25), AXIS_Y - HORIZON_Y + 10)


func unit_at(p: Vector2):
	if game == null:
		return null
	var f: Array = game.on_field()
	# người ở gần (dưới) vẽ đè lên → xét trước
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if summon_fx.reveal(u.id) <= 0.0:
			continue # chưa hiện (chờ triệu hồi): không bấm / thả lên được
		var s := sc(u.row)
		if Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s).has_point(p):
			return u
	return null


func can_edit() -> bool:
	return game != null and battle == null and game.phase == "prep"


## Đệ tử trong trận (bản ghi battle.units) dưới điểm p, xét người ở gần trước.
func battle_unit_at(p: Vector2):
	if battle == null:
		return null
	var f: Array = battle.units.duplicate()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if not u.alive:
			continue # đã biến mất khỏi sân: không hiện tooltip
		var s := sc(u.row)
		if Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s).has_point(p):
			return u
	return null


func _badge_at(p: Vector2) -> int:
	if not can_edit():
		return -1
	var found := -1
	for uid in _badge_rects:
		if _badge_rects[uid].has_point(p):
			found = uid
	return found


func _gui_input(ev: InputEvent) -> void:
	if game == null:
		return
	if ev is InputEventMouseMotion:
		hover_at = ev.position
		if not aim.is_empty():
			var over = unit_at(hover_at)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if over != null and aim.get(over.id, "-") == "" else CURSOR_ARROW
			if over != null:
				unit_hovered.emit(over.id)
			return
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _badge_at(hover_at) >= 0 else CURSOR_ARROW
		return
	if battle != null:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var badge_id := _badge_at(ev.position)
		if ev.pressed:
			_pressed_badge = badge_id
		if badge_id >= 0 or _pressed_badge >= 0:
			press_id = -1
			if not ev.pressed:
				if badge_id == _pressed_badge:
					realm_badge_clicked.emit(badge_id)
				_pressed_badge = -1
			accept_event()
			return
		var u = unit_at(ev.position)
		var id: int = u.id if u != null else -1
		if ev.pressed:
			press_id = id
		elif id >= 0 and id == press_id:
			unit_clicked.emit(id) # chuột trái: chỉ xem chỉ số, không đổi vị trí


func _get_drag_data(at: Vector2):
	if not can_edit() or not aim.is_empty() or _pressed_badge >= 0 or _badge_at(at) >= 0:
		return null
	var u = unit_at(at)
	if u == null:
		return null
	summon_fx.show_unit(u.id) # đang triệu hồi dở mà bị kéo thì hiện đủ luôn
	_grab = Vector2(xp(u.pos), gy(u.row)) - at # nắm chỗ nào giữ nguyên chỗ đó, thân không giật về con trỏ
	_carry_in = true
	drop_at = at
	_set_preview(u)
	press_id = -1
	return {"unit": u.id, "from_field": true}


func _set_preview(u) -> void:
	var c := Control.new()
	var t := TextureRect.new()
	t.texture = VK.tex(VK.SECT[u.sect].sprite)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = Color(1, 1, 1, 0.85)
	c.add_child(t)
	c.visible = false
	set_drag_preview(c)
	drag_preview = c


## Hình kéo theo chuột: chỉ hiện khi con trỏ ra ngoài sân; trong sân thì chính nhân vật được nhấc lên (_prep_motion).
var drag_preview: Control = null


func _sync_drag_preview() -> void:
	if drag_preview == null or not is_instance_valid(drag_preview):
		drag_preview = null
		return
	drag_preview.visible = not _carry_in
	var st: Dictionary = _vis.get(_drag_unit_id(), {})
	var u = game.get_unit(_drag_unit_id()) if game != null else null
	if st.is_empty() or u == null:
		return
	# cùng cỡ, cùng chỗ nắm với nhân vật trên sân để qua mép sân không bị nhảy hình
	var k := get_global_transform().get_scale().x
	var size_px: float = 88.0 * _vis_scale(st) * REALM_SCALE[clampi(int(u.realm), 0, 3)]
	var t: TextureRect = drag_preview.get_child(0)
	t.size = Vector2(size_px, size_px) * k
	t.position = (_grab - Vector2(size_px / 2.0, size_px + float(st.lift))) * k


# ---------------- chuyển động lúc xếp quân (chỉ hình, không đụng vị trí thật trong game) ----------------
const GRAB_DEFAULT := Vector2(0, 34.0 * CHAR_K) # con trỏ ở thân, chân thấp hơn một chút
const CARRY_LIFT := 12.0 # nhấc khỏi mặt đất (px)
const CARRY_TILT := 0.2 # nghiêng tối đa theo tốc độ kéo (rad)
const GLIDE_RATE := 15.0 # tốc độ trượt về chỗ đứng (mỗi giây, giảm theo hàm mũ)
const LAND_T := 0.3 # giây nhún khi chạm đất
var _grab := GRAB_DEFAULT # từ con trỏ tới bàn chân
var _carry_in := false # đang kéo và con trỏ còn trong sân
var _vis := {} # id → {p: chân đang vẽ (px), lift, tilt, a, land, held}
var _vis_game = null


func _vis_of(u) -> Dictionary:
	if not _vis.has(u.id):
		_vis[u.id] = {"p": Vector2(xp(u.pos), gy(u.row)), "lift": 0.0, "tilt": 0.0, "a": 1.0, "land": 0.0, "held": false}
	return _vis[u.id]


func _vis_scale(st: Dictionary) -> float:
	return sc(_depth_at(st.p.y)) * (1.0 + 0.06 * float(st.lift) / CARRY_LIFT)


## Người đang kéo bám sát con trỏ; mọi người khác (vừa thả, bị đổi chỗ, huỷ kéo, tự sắp xếp) trượt về chỗ đứng thật.
func _prep_motion(dt: float) -> void:
	if battle != null or game == null or game != _vis_game:
		_vis.clear()
		if game != _vis_game:
			_lotus.clear()
			_acts.clear()
			_cheer.clear()
		_vis_game = game
	if battle != null or game == null:
		return
	var drag_id := _drag_unit_id()
	var ease_k := 1.0 - exp(-dt * GLIDE_RATE)
	var alive := {}
	for u in game.on_field():
		alive[u.id] = true
		var st := _vis_of(u)
		var held: bool = u.id == drag_id
		var tilt := 0.0
		if held:
			var to: Vector2 = (drop_at if _carry_in else get_local_mouse_position()) + _grab
			tilt = clampf((to.x - st.p.x) / maxf(dt, 0.001) * 0.0003, -CARRY_TILT, CARRY_TILT)
			st.p = to
		else:
			var goal := Vector2(xp(u.pos), gy(u.row))
			st.p = goal if summon_fx.reveal(u.id) < 1.0 else st.p.lerp(goal, ease_k)
			if st.p.distance_squared_to(goal) < 0.04:
				st.p = goal
			if st.held:
				st.land = LAND_T
		st.held = held
		st.land = maxf(0.0, st.land - dt)
		st.lift = lerpf(st.lift, CARRY_LIFT if held else 0.0, ease_k)
		st.tilt = lerpf(st.tilt, tilt, ease_k)
		st.a = lerpf(st.a, 0.7 if held and drop_hover.get("mode", "") in ["merge", "blocked"] else 1.0, ease_k)
	for id in _vis.keys():
		if not alive.has(id):
			_vis.erase(id)
	_idle_acts_tick(dt)


## Dấu chỗ sẽ đứng khi thả: vòng elip vàng trên mặt đất.
func _draw_drop_mark(c: Vector2, s: float) -> void:
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	_xf(c, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 27.0 * s, Color(GOLD, 0.2 + 0.08 * pulse))
	draw_arc(Vector2.ZERO, 27.0 * s, 0, TAU, 48, Color(0.2, 0.12, 0.05, 0.75), 6.0 * s, true) # nền sân cũng vàng: lót nét mực cho nổi
	draw_arc(Vector2.ZERO, 27.0 * s, 0, TAU, 48, Color(1.0, 0.88, 0.5), 3.0 * s, true)
	_xf(Vector2.ZERO)


## Khung thân đệ tử trên sân (chỗ đặt bảng xem trước hợp thành).
func body_rect(u) -> Rect2:
	var s := sc(u.row)
	return Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s)


## Người có chân ngay dưới chân đệ tử đang kéo (con trỏ ở p). Tính theo chân chứ không theo thân dưới con trỏ:
## thân cao gần bằng cả chiều sâu sân, tính theo thân thì không đặt được ai ở sau lưng người khác.
func _drop_target(p: Vector2, did: int):
	var feet := p + _grab
	var u = game.occupant(game.snap_pos(pos_from_x(feet.x)), depth_from_y(feet.y), did)
	return u if u != null and summon_fx.reveal(u.id) > 0.0 else null


## Người sẽ được hợp khi thả ở p; null nếu không có.
func merge_candidate(p: Vector2, did: int):
	var u = null if no_merge else _drop_target(p, did)
	return u if u != null and game.can_merge(u.id, did) else null


## Đồng môn dưới điểm thả mà không nhận hợp được (Viên Mãn, còn thẻ chưa chọn) để hiện lý do đỏ; null nếu không có.
## Khác môn thì không bao giờ hợp được nên không tính là bị chặn: thả lên là đổi chỗ.
func blocked_candidate(p: Vector2, did: int):
	var u = null if no_merge else _drop_target(p, did)
	var du = game.get_unit(did)
	return u if u != null and du != null and u.sect == du.sect and game.merge_block_reason(u.id, did) != "" else null


## Bảng xem trước kết quả hợp thành, nổi phía trên đầu người nhận. bad = bị bình cảnh chặn (viền/chữ đỏ).
func _draw_merge_preview(t, lines: Array, bad := false, realm_up := false) -> void:
	if lines.is_empty():
		return
	var fs := 12
	var w := 0.0
	for l in lines:
		w = maxf(w, font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += 20.0
	var h := lines.size() * 17.0 + 10.0
	var top := body_rect(t)
	var x := clampf(top.get_center().x - w / 2.0, 4.0, maxf(4.0, prep_right - w - 4.0))
	var y := maxf(4.0, top.position.y - h - 12.0)
	var r := Rect2(x, y, w, h)
	draw_rect(r, Color(0.067, 0.055, 0.047, 0.94))
	var edge := Color(1, 0.4, 0.35) if bad else Color(1, 0.85, 0.4)
	draw_rect(r, edge, false, 1.5)
	for i in lines.size():
		var col := edge if i == 0 else (Color(0.62, 0.9, 0.55) if realm_up and i == 1 else Color(0.93, 0.88, 0.8))
		draw_string(font(), Vector2(x + 10, y + 18 + i * 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _drag_unit_id() -> int:
	var dd = get_viewport().gui_get_drag_data()
	if typeof(dd) == TYPE_DICTIONARY and dd.has("unit"):
		return int(dd.unit)
	return -1


func _can_drop_data(at: Vector2, data) -> bool:
	drop_at = at
	_carry_in = true
	drop_hover = {}
	if not can_edit() or typeof(data) != TYPE_DICTIONARY or not data.has("unit"):
		return false
	var did := int(data.unit)
	var feet := at + _grab
	if not zone_rect().has_point(at) and not zone_rect().has_point(feet): # nắm ở đầu người hàng xa thì con trỏ cao hơn vùng xếp
		return false
	var tgt = merge_candidate(at, did) # thả lên đồng môn = hợp thành
	if tgt != null:
		drop_hover = {"mode": "merge", "id": tgt.id, "unit": did}
		return true
	var blk = blocked_candidate(at, did) # Giữ lý do khi rê chuột, báo con trỏ không thể thả.
	if blk != null:
		drop_hover = {"mode": "blocked", "id": blk.id, "unit": did}
		return false
	var spot: Dictionary = game.drop_spot(did, pos_from_x(feet.x), depth_from_y(feet.y)) # chỗ sẽ đứng thật, đã dịch ra khỏi người bên cạnh
	drop_hover = {"mode": "place", "pos": spot.pos, "row": spot.row, "swap": spot.swap, "unit": did}
	return true


func _drop_data(at: Vector2, data) -> void:
	if not _can_drop_data(at, data):
		return
	var h := drop_hover
	drop_hover = {}
	if h.mode == "merge":
		if _vis.has(int(h.id)):
			_vis[int(h.id)].land = LAND_T # người nhận nhún một nhịp
		unit_merged.emit(int(h.id), int(h.unit))
	else:
		snd("drop")
		unit_placed.emit(int(h.unit), float(h.pos), float(h.row))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		drop_hover = {}
		_carry_in = false
	if what == NOTIFICATION_DRAG_END:
		_grab = GRAB_DEFAULT
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_at = Vector2(-9999, -9999)


# ---------------- helpers vẽ ----------------
func font() -> Font:
	return get_theme_default_font()


## Tên bị động (passive_fx.callout) kiểu "mực viền kim": nét bút mực viền vàng quét từ trái sang, chữ serif vàng ngà hiện theo.
## Ảnh nét sinh bằng tools/make_callout_brush.gd; mẫu design/demo-net-but.html (C).
const CALLOUT_BRUSH = preload("res://assets/fx/callout_brush.png")
const CALLOUT_TXT := Color(0.98, 0.9, 0.69)
const CALLOUT_LIFE := 1.5 # = passive_fx.callout
var _callout_font: FontVariation
func callout_font() -> Font:
	if _callout_font == null:
		_callout_font = FontVariation.new()
		_callout_font.base_font = preload("res://assets/fonts/Alegreya-Variable.ttf")
		_callout_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return _callout_font


## p = điểm neo (giữa, chân chữ); life giảm từ CALLOUT_LIFE về 0; a = độ mờ chung.
func _draw_callout(text: String, p: Vector2, life: float, a: float) -> void:
	var age := CALLOUT_LIFE - life
	var fs := 18
	var cf := callout_font()
	var tw: float = cf.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := tw + 76.0
	var bh := 50.0
	var wipe := clampf(age / 0.18, 0.0, 1.0) # nét quét trái → phải
	var ts: Vector2 = CALLOUT_BRUSH.get_size()
	var r := Rect2(p.x - bw * 0.5, p.y - bh * 0.5 - 6.0, bw * wipe, bh)
	draw_texture_rect_region(CALLOUT_BRUSH, r, Rect2(0, 0, ts.x * wipe, ts.y), Color(1, 1, 1, a))
	var ta := a * clampf((age - 0.08) / 0.14, 0.0, 1.0) # chữ hiện theo sau nét
	var tx := lerpf(-6.0, 0.0, clampf((age - 0.08) / 0.14, 0.0, 1.0))
	var o := Vector2(p.x - 200 + tx, p.y)
	draw_string_outline(cf, o, text, HORIZONTAL_ALIGNMENT_CENTER, 400, fs, 3, Color(0.05, 0.03, 0.01, 0.6 * ta))
	draw_string(cf, o, text, HORIZONTAL_ALIGNMENT_CENTER, 400, fs, Color(CALLOUT_TXT, ta))


func ctext(s: String, c: Vector2, fs: int, col: Color, outline := true) -> void:
	if outline:
		draw_string_outline(font(), Vector2(c.x - 140, c.y), s, HORIZONTAL_ALIGNMENT_CENTER, 280, fs, maxi(4, fs / 4), Color(0, 0, 0, 0.85 * col.a))
	draw_string(font(), Vector2(c.x - 140, c.y), s, HORIZONTAL_ALIGNMENT_CENTER, 280, fs, col)


## Số sát thương (Lilita One): viền tối dày + bóng đổ để nổi trên nền cỏ/sprite; mới bật ra thì phóng to rồi thu về (life 0,9 → 0,75).
## Cỡ số theo loại (battle.add_num): chí mạng to nhất; vừa một hàng thanh máu để bầy đông không đè nhau.
const DAMAGE_SIZE := {"crit": 21, "": 17, "hurt": 18, "heal": 18}
const HURT_COL := Color("#ff9c8a") # đệ tử mất máu: đỏ nhạt, phân biệt với số trắng đánh yêu


func _draw_damage_number(text: String, center: Vector2, color: Color, life := 0.0, size := 22) -> void:
	var width := DAMAGE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pop := 1.0 + clampf((life - 0.75) / 0.15, 0.0, 1.0) * 0.25
	_tk_ui.draw_set_transform(Vector2(roundf(center.x), roundf(center.y)) + _shake_off, 0.0, Vector2(pop, pop))
	var origin := Vector2(-width / 2.0, 0.0)
	var shade := Color(0.06, 0.04, 0.03, color.a * 0.95)
	_tk_ui.draw_string_outline(DAMAGE_FONT, origin + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, color.a * 0.5))
	_tk_ui.draw_string_outline(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, shade)
	_tk_ui.draw_string(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	_tk_ui.draw_set_transform(_shake_off, 0.0, Vector2.ONE)


func _uses_damage_font(text: String) -> bool:
	var t := text.trim_prefix("+")
	return t.is_valid_float() and not t.containsn("e")


## Khung mực kéo thành ngòi bút bên phải. Phần trang trí nằm ngoài đoạn đo HP.
func _hp_bar(canvas: CanvasItem, track: Rect2, fraction: float, ghost: float, pigment: Color, boss := false) -> void:
	var ink := Color("#211c19")
	var gold := Color("#ffdb84") if boss else Color("#e6c792")
	var x := track.position.x
	var y := track.position.y
	var end := track.end.x
	var bottom := track.end.y
	var mid := track.get_center().y
	var tip := 8.0 if boss else 5.0
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x-3,y-1), Vector2(x+5,y-1.7), Vector2(end-6,y-1.1),
		Vector2(end+tip,y-2), Vector2(end+1,mid), Vector2(end+tip-1,mid-.3),
		Vector2(end-1,bottom+1), Vector2(x+4,bottom+1.2), Vector2(x-5,bottom)
	]), ink)
	var seal := Vector2(x-2,mid)
	var radius := 5.5 if boss else 4.2
	# Đặt điểm 0 sau đỉnh ấn để vẫn thấy vạch máu cuối cùng.
	x = seal.x + radius + 1.3
	var width := end - x
	canvas.draw_rect(Rect2(x,y,width,track.size.y), Color("#524238"))
	var fill := clampf(fraction, 0, 1) * width
	if ghost > fraction:
		canvas.draw_rect(Rect2(x, y, width * clampf(ghost, 0, 1), track.size.y), Color("#ffecc6"))
	if fill > 0.5: # mảnh hơn nửa px thì đa giác suy biến, Godot báo lỗi vẽ
		# Sắc đậm ở chân, mép trên loang sáng như mực trên giấy.
		canvas.draw_rect(Rect2(x,y,fill,track.size.y), pigment.darkened(.34))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x,y), Vector2(x+fill,y), Vector2(x+fill,bottom-1.4),
			Vector2(x+fill*.42,bottom-.6), Vector2(x,bottom-1.1)
		]), pigment)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x,y), Vector2(x+fill,y), Vector2(x+fill*.32,y+1.2), Vector2(x,y+.8)
		]), pigment.lightened(.54))
	canvas.draw_line(Vector2(x-2,y-.8), Vector2(end+2,y-.8), gold, .7, true)
	for size in [radius+1.3, radius, radius-1.6]:
		var r := float(size)
		canvas.draw_colored_polygon(PackedVector2Array([
			seal - Vector2(r,0), seal - Vector2(0,r), seal + Vector2(r,0), seal + Vector2(0,r)
		]), gold if r == radius else ink)
	canvas.draw_circle(seal, 1.7 if boss else 1.1, pigment.lightened(.2))


func foot(c: Vector2, w: float, col: Color) -> void:
	_xf(c, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, w / 2.0, Color(col, 0.6 * col.a))
	_xf(Vector2.ZERO, 0.0, Vector2.ONE)


## Hiệu ứng bậc đệ tử (viền màu quanh nhân vật nằm ở draw_unit_body; không vẽ vòng dưới chân; không còn hạt linh khí
## bốc lên): gọi hai lần quanh sprite như _draw_sel_aura; front = false vẽ hào quang sau lưng (Thiên kiêu), front = true
## hiện không vẽ gì. Chỉ hình ảnh.
func q_ring(u, c: Vector2, s: float, alpha := 1.0, front := false) -> void:
	var q := int(u.get("q", 0))
	if q < 3 or front:
		return
	var col: Color = VK.QUALITY[q].color
	var hi := col.lightened(0.35)
	var pulse := 0.5 + 0.5 * sin(clock * 3.0 + float(u.id))
	# hào quang sau lưng: đĩa sáng mờ quanh thân
	draw_circle(c + Vector2(0, -44.0 * s), 40.0 * s, Color(col, (0.10 + 0.06 * pulse) * alpha))
	draw_circle(c + Vector2(0, -44.0 * s), 26.0 * s, Color(hi, (0.10 + 0.05 * pulse) * alpha))


## Đệ tử đang chọn: vũng sáng + vành linh khí + màn khí sau lưng (shader select_aura) và ít đốm sáng bốc lên, màu của môn.
## Gọi hai lần quanh sprite: front = false vẽ ánh sáng + đốm nửa sau vành (sau lưng), front = true vẽ đốm nửa trước.
## Chỉ hình ảnh, chạy theo clock của view (không đụng mô phỏng).
const SEL_MOTES := 10
const SEL_BOX := Rect2(-1.9, -2.3, 3.8, 3.1) # vùng shader, đơn vị bán kính vành (khớp uniform box)
const SEL_PX := 100.0 # px mỗi bán kính trong SubViewport
var _sel_vp: SubViewport
var _sel_mat: ShaderMaterial
var _sel_dot: GradientTexture2D
var _sel_id := -1
var _sel_t0 := 0.0 # clock lúc bắt đầu chọn
var _sel_seen := -1.0 # clock lần vẽ gần nhất (đứt quãng = chọn lại)


## Render ánh sáng chọn vào SubViewport (cần xen giữa nền và đệ tử nên không dùng ColorRect con được).
func _sel_glow(u, tint: Color) -> Texture2D:
	if _sel_vp == null:
		_sel_vp = SubViewport.new()
		_sel_vp.transparent_bg = true
		_sel_vp.disable_3d = true
		_sel_vp.size = Vector2i(SEL_BOX.size * SEL_PX)
		_sel_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var cr := ColorRect.new()
		cr.size = SEL_BOX.size * SEL_PX
		_sel_mat = ShaderMaterial.new()
		_sel_mat.shader = preload("res://assets/fx/shader/select_aura.gdshader")
		cr.material = _sel_mat
		_sel_vp.add_child(cr)
		add_child(_sel_vp)
	if int(u.id) != _sel_id or clock - _sel_seen > 0.25:
		_sel_id = int(u.id)
		_sel_t0 = clock
	_sel_seen = clock
	_sel_mat.set_shader_parameter("tint", tint)
	_sel_mat.set_shader_parameter("t", clock)
	_sel_mat.set_shader_parameter("born", clock - _sel_t0)
	_sel_vp.render_target_update_mode = SubViewport.UPDATE_ONCE # chỉ tốn khi có người được chọn
	return _sel_vp.get_texture()


func _draw_sel_aura(u, c: Vector2, s: float, alpha: float, front: bool) -> void:
	var glow: Color = VK.TONE[VK.sect_tone(u.sect)].lerp(Color(1.0, 0.9, 0.62), 0.3) # màu môn, ngả vàng nhẹ
	if VK.sect_tone(u.sect) == "dat":
		glow = Color(1.0, 0.66, 0.2) # nâu đất chìm vào nền cát: dùng hổ phách
	var rx := 31.0 * s
	c.y -= 7.0 * s # tâm vành ngay dưới bàn chân
	if not front:
		draw_texture_rect(_sel_glow(u, glow), Rect2(c + SEL_BOX.position * rx, SEL_BOX.size * rx), false, Color(1, 1, 1, alpha))
	if _sel_dot == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.14, 0.35, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		_sel_dot = GradientTexture2D.new()
		_sel_dot.gradient = gr
		_sel_dot.fill = GradientTexture2D.FILL_RADIAL
		_sel_dot.fill_from = Vector2(0.5, 0.5)
		_sel_dot.fill_to = Vector2(1.0, 0.5)
	# đốm linh khí: góc cố định trên vành (góc vàng), bay lên theo chu kì riêng, nhỏ và tắt dần
	for i in SEL_MOTES:
		var ang := float(i) * 2.39996 + float(u.id)
		if (sin(ang) > 0.0) != front: # nửa dưới elip = gần người xem
			continue
		var k := fposmod(float(i) * 0.37, 1.0)
		var ph := fposmod(clock / (2.2 + 1.2 * k) + float(i) / SEL_MOTES, 1.0)
		var p := c + Vector2(cos(ang) * rx, sin(ang) * rx * 0.3 - ph * (38.0 + 30.0 * k) * s)
		p.x += sin(clock * 1.3 + float(i) * 1.7) * 5.0 * s * ph
		var a := smoothstep(0.0, 0.15, ph) * pow(1.0 - ph, 1.5) * alpha
		var r := (3.6 + 2.2 * k) * (1.0 - 0.45 * ph) * s
		draw_texture_rect(_sel_dot, Rect2(p - Vector2(r, r * 1.35), Vector2(r, r * 1.35) * 2.0), false, Color(glow.lightened(0.55), a))


## Vẽ sprite (đáy giữa ở center_bottom). Có viền tối mảnh quanh bóng nhân vật để chibi áo sáng không chìm vào nền cỏ.
## Có sheet idle (VK.idle_anim) thì vẽ khung theo đồng hồ; phase lệch nhịp để các nhân vật cùng loại không thở đồng loạt.
## kind: "idle" chạy theo đồng hồ chung + phase; "walk" chạy theo `at` (đồng hồ bước riêng của yêu), thiếu sheet walk thì
## lùi về idle rồi ảnh tĩnh.
## rim_sil: viền màu phẳng theo bóng sprite (bậc đệ tử) thay cho viền tối.
## Đứng yên 2.5D (gói The-Tu-Godot-v2): ảnh tĩnh + relief qua shader, thay sheet idle. Khoá = tên file sprite môn.
## [relief, shader, charge nền] — Lôi tu cầm bùa: ánh lửa bùa luôn sáng nhẹ (charge 0,35 như demo Loi-Tu-2.5D).
const D25_IDLE := {"the_tu.png": ["res://assets/characters_pose/relief/the_tu.png", "res://assets/fx/shader/the_motion.gdshader", 0.0],
	"tran_su.png": ["", "res://assets/fx/shader/robe_motion.gdshader", 0.0],
	"ngu_thu.png": ["", "res://assets/fx/shader/robe_motion.gdshader", 0.0],
	"khoi_loi.png": ["", "res://assets/fx/shader/robe_motion.gdshader", 0.0],
	"loi_phu_su.png": ["res://assets/characters_pose/relief/loi_phu_su.png", "res://assets/fx/shader/loi_motion.gdshader", 0.35],
	"kiem_tu.png": ["res://assets/characters_pose/relief/kiem_tu.png", "res://assets/fx/shader/kiem_motion.gdshader", 0.0],
	"dan_su.png": ["res://assets/characters_pose/relief/dan_su.png", "res://assets/fx/shader/dan_motion.gdshader", 0.25],
	"kiem_chi.png": ["res://assets/characters_pose/relief/kiem_chi.png", "res://assets/fx/shader/kiem_motion.gdshader", 0.0], # tư thế chém ngang đánh thường
	"dan_ket_an.png": ["res://assets/characters_pose/relief/dan_ket_an.png", "res://assets/fx/shader/dan_motion.gdshader", 0.25]} # Đan sư ra đòn thường
var _d25_vp := {} # tên file → [ViewportTexture, ảnh gốc] (SubViewport render ảnh có shader mỗi khung)


## Ảnh đứng yên 2.5D của path: [ảnh đã tô shader, ảnh gốc] hoặc [] nếu môn này không có. Chỉ hình ảnh.
func _d25_idle(path: String) -> Array:
	var f := path.get_file()
	if not D25_IDLE.has(f):
		return []
	if _d25_vp.has(f):
		return _d25_vp[f]
	var out: Array = []
	var base: Texture2D = VK.tex(path)
	var relief_path: String = D25_IDLE[f][0]
	var rel: Texture2D = load(relief_path) if not relief_path.is_empty() and ResourceLoader.exists(relief_path) else null
	var src: Shader = load(D25_IDLE[f][1]) if ResourceLoader.exists(D25_IDLE[f][1]) else null
	if base != null and (relief_path.is_empty() or rel != null) and src != null:
		var sh := Shader.new() # render vào nền trong suốt: tắt blend để màu không bị nhân alpha hai lần (viền tối)
		sh.code = src.code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		var vp := SubViewport.new()
		vp.size = Vector2i(base.get_width(), base.get_height())
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var sp := Sprite2D.new()
		sp.texture = base
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mt := ShaderMaterial.new()
		mt.shader = sh
		if rel != null:
			mt.set_shader_parameter("relief", rel)
		else:
			mt.set_shader_parameter("style", ["tran_su.png", "ngu_thu.png", "khoi_loi.png"].find(f))
		mt.set_shader_parameter("wind", 1.0)
		mt.set_shader_parameter("lighting", 1.0)
		mt.set_shader_parameter("cast_pose", 0.0)
		mt.set_shader_parameter("charge", float(D25_IDLE[f][2]))
		sp.material = mt
		vp.add_child(sp)
		add_child(vp)
		out = [vp.get_texture(), base, mt]
	_d25_vp[f] = out
	return out


## ---- Đánh thường Kiếm tu: chém ngang (port output/Chem-Ngang-Godot-v4) — chỉ hình ảnh ----
## Nhịp demo: tư thế chỉ kiếm (kiem_chi, shader kiem_motion) từ 0,022 tới 0,33 s, người lao tới 0,25 thân; vòng chém lam
## (kiem_chem.gdshader) 0,05–0,45 s giữa người và đích; tia toé + sao loé ở đích từ 0,12 s. Demo vẽ ở thân 256×1,25 = 320 px.
## Bỏ lớp bloom toàn màn của demo (light.gdshader) — làm sáng cả sân.
const CHEM_DUR := 0.45
const CHEM_POSE := "res://assets/characters_pose/kiem_chi.png"


## [tuổi nhát chém (giây demo, 0 = chưa đánh), độ lao 0..1] theo atk_t (0,28 → 0) của đệ tử.
func _chem_strike(u) -> Array:
	if u.sect != "kiem" or float(u.atk_t) <= 0.0:
		return [0.0, 0.0]
	var age := (1.0 - float(u.atk_t) / 0.28) * 0.42
	return [age, smoothstep(0.01, 0.127, age) * (1.0 - smoothstep(0.185, 0.45, age))]


## Tư thế chỉ kiếm qua shader chuyển động (SubViewport chung với bảng D25_IDLE, mục kiem_chi.png).
func _chem_pose(strike: float) -> Dictionary:
	var dz := _d25_idle(CHEM_POSE)
	if dz.is_empty():
		var tx: Texture2D = VK.tex(CHEM_POSE)
		return {} if tx == null else {"tex": tx, "k": 1.0, "lean": 0.0, "hop": 0.0}
	dz[2].set_shader_parameter("t", clock)
	dz[2].set_shader_parameter("impact", strike)
	return {"tex": dz[0], "rim": dz[1], "k": 1.0, "lean": 0.0, "hop": 0.0}


## Đất nứt Bạo Liệt Khôi (port từ output/ban-thach-tran-dia-demo-v1): vfx "khoi_no" (r = bán kính) → đất nứt nóng đỏ + sóng chấn
## (shader ban_thach_fault qua SubViewport, vẽ ở lớp sàn — _bt_floor), vành bụi (ban_thach_dust — _bt_update), đá văng (_bt_rocks).
## Demo: bán kính r = 300 px → k = r·76/300.
const BT_DUR := 2.6


func _bell_shards(feet: Vector2, k: float, age: float) -> void:
	for i in 72:
		var a := i * 2.4
		var roll := fposmod(sin(i * 23.72) * 2197.48, 1.0)
		var spread := fposmod(sin(i * 17.15) * 324.72, 1.0)
		var t := minf(1.0, age / (0.56 + 0.51 * roll))
		var fade := 1.0 - smoothstep(0.49, 1.0, t)
		var radius := (4.0 + 17.0 * roll) * fade * k
		if radius < 0.4:
			continue
		var dir := Vector2.from_angle(a)
		var loc := Vector2(0, -205) + dir * Vector2(162, 173) * (0.55 + 0.58 * spread)
		loc += Vector2(dir.x * (80.0 + spread * 290.0), dir.y * 152.0 - 75.0 - roll * 226.0 + 350.0 * t) * t
		_xf(feet + loc * k, a + t * (3.0 + 8.0 * roll), Vector2(1, 0.34 + 0.66 * absf(cos(8.0 * t + i))))
		var shard := PackedVector2Array([Vector2(-1,-0.6)*radius, Vector2(0.7,-0.36)*radius, Vector2(1,0.38)*radius, Vector2(-0.38,1)*radius])
		draw_colored_polygon(shard, Color(1, 0.44 + 0.34 * roll, 0.08, fade * _fx_k))
		draw_polyline(shard.slice(0, 3), Color(1, 0.96, 0.58, fade * _fx_k), 2.0 * k, true)
	_xf(Vector2.ZERO)


## Long Tượng (output/long-tuong-demo-v1, shader long_tuong): vfx "long_tuong" (ent = người được che, sống LT_DUR) → khiên cung
## hổ phách quay về phía yêu + ấn đầu voi. Demo: ảnh nhân vật cao 220 px, khung 480×420 quanh tâm khung ảnh.
## v2 (output/long-tuong-demo-v2): khiên thường trực (mờ) trên mỗi đồng đội đang trong tầm che của một Thể tu (luật như
## PassiveFx.guard_dr, tính lúc vẽ — _lt_guard); khi đỡ đòn (vfx "long_tuong" ent = người được che) khiên loé + luồng sáng từ
## người che. Khung 672×420 px demo, tâm khung ảnh người được che ở (240,210). Luồng từ người che tắt (uniform link = 0, không vẽ
## dây liên kết giữa đồng đội).
const LT_DUR := 0.8


## Đặt ColorRect vòng chém cho mỗi vfx "kiem" đang chạy (gọi đầu _draw_battle).
func _chem_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "kiem" and float(v.max) >= CHEM_DUR - 0.001:
				live.append(v)
	while _chem.size() < live.size():
		var sh: Shader = _chem[0].material.shader if not _chem.is_empty() else load("res://assets/fx/shader/kiem_chem.gdshader")
		if sh == null:
			return
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		mt.shader = sh
		cr.material = mt
		_atk_sh.add_child(cr)
		_chem.append(cr)
	for i in _chem.size():
		var cr: ColorRect = _chem[i]
		if i >= live.size():
			cr.visible = false
			continue
		var v = live[i]
		var age: float = (1.0 - float(v.life) / float(v.max)) * CHEM_DUR
		var fr: float = float(v.get("fr", 1.0))
		var k := 88.0 * sc(fr) / 320.0
		var h := Vector2(ux(v.from), gy(fr) - 160.0 * k) # tâm thân người đánh (demo: thân 320, tâm ảnh)
		var tg := Vector2(ex(v.to), ey(float(v.get("tr", 1.0))))
		var dist := clampf(tg.x - h.x, 150.0 * k, 440.0 * k)
		var r := Vector2(dist * 0.606, 98.0 * k) # demo: người 442, đích 782 → tâm 593, bán trục 206×98
		var c := Vector2(h.x + dist * 0.444, h.y + 4.0 * k) # demo: tâm vòng ngang ngực người đánh
		var half := r + Vector2(48.0, 48.0) * k
		cr.visible = age > 0.0 and age < CHEM_DUR
		cr.position = c - half
		cr.size = half * 2.0
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", age)
		mt.set_shader_parameter("r", r)
		mt.set_shader_parameter("rsize", cr.size)


## Tia toé + sao loé ở đích (demo _draw), k = tỉ lệ so với thân demo 320 px.
func _draw_chem_hit(t: Vector2, age: float, k: float) -> void:
	var p := (age - 0.12) / 0.32
	if p <= 0.0 or p >= 1.0:
		return
	var a := pow(1.0 - p, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 614
	var cols := [Color.WHITE, Color("65dbff"), Color("c2faff")]
	for i in 17:
		var axis := Vector2.from_angle(rng.randf_range(-1.45, 1.25) + (PI if i % 3 == 0 else 0.0))
		var tip := t + axis * rng.randf_range(68.0, 172.0) * k * (1.0 - pow(1.0 - p, 4.0))
		var base := tip - axis * (8.0 + rng.randf() * 64.0) * k * a
		var w := axis.orthogonal() * rng.randf_range(1.0, 5.0) * maxf(k, 0.45) * sqrt(a)
		if a > 0.01:
			_tri(base + w, tip, base - w, Color(cols[i % 3], sqrt(a)))
	if p < 0.4:
		for i in 12:
			draw_circle(t, (103.0 - 8.0 * i) * k * a, Color(0.15, 0.66, 1.0, 0.054 * a))
		for i in 4:
			var v := Vector2.from_angle(0.66 + i * PI * 0.5)
			var w := v.orthogonal() * 10.0 * k * a
			_tri(t - w, t + v * (171.0 - i * 22.0) * k * a, t + w, Color(0.68, 0.96, 1.0, a))


## ---- Đánh thường Thể tu / Lôi tu / Đan sư (port output/Tam-Tu-Thuong-Godot) — chỉ hình ảnh ----
## Demo (thân 256×1,25 = 320 px, tâm ảnh = hero.position): age 0→0,45 s. Thể tu lao 112 px rồi quyền cam chạm 0,15 s;
## Lôi tu phóng sét tím chạm 0,108 s; Đan sư đổi tư thế kết ấn (0–0,38 s), đan xoắn lục chạm 0,255 s. Sau chạm: sóng + tia
## toé ở đích. Lớp bloom toàn màn (light.gdshader) bỏ như chém ngang. Lôi tu theo Loi-Tu-Combo-v2: loé vàng ở tay, sét
## từ trời giáng thẳng xuống chân yêu (mọc dần 0,03–0,12 s), cột sáng + quầng ở chân (_draw_loi_sky), không ColorRect.
## [mode shader, màu, độ lao (px demo), tay = điểm phát so tâm ảnh (px demo), chạm (s)]
const TAM := {
	"the": [0, Color("ffab24"), 112.0, Vector2(104, -41), 0.15],
	"loi": [1, Color("7962ff"), 16.0, Vector2(87, -94), 0.108], # Loi-Tu-Combo-v2: sét giáng từ trời, không dùng shader
	"dan": [2, Color("56f6ac"), 15.0, Vector2(104, -68), 0.255], # viên đan trên tay ảnh v5 lúc vươn (211, 74 / 256)
}
const TAM_POSE := "res://assets/characters_pose/dan_ket_an.png"
var _tam: Array = [] # ColorRect dùng lại cho đòn đánh thường 3 môn


## [tuổi đòn (giây demo, 0 = chưa đánh), độ lao 0..1] theo atk_t (0,28 → 0).
func _tam_strike(u) -> Array:
	if not TAM.has(u.sect) or float(u.atk_t) <= 0.0:
		return [0.0, 0.0]
	var age := (1.0 - float(u.atk_t) / 0.28) * 0.42
	return [age, smoothstep(0.0, 0.122, age) * (1.0 - smoothstep(0.172, 0.426, age))]


## Đan sư lúc ra đòn: tư thế kết ấn qua shader chuyển động.
func _tam_pose() -> Dictionary:
	var dz := _d25_idle(TAM_POSE)
	if dz.is_empty():
		var tx: Texture2D = VK.tex(TAM_POSE)
		return {} if tx == null else {"tex": tx, "k": 1.0, "lean": 0.0, "hop": 0.0}
	dz[2].set_shader_parameter("t", clock)
	return {"tex": dz[0], "rim": dz[1], "k": 1.0, "lean": 0.0, "hop": 0.0}


## Điểm phát (tay) và đích của một vfx đòn đánh, k = tỉ lệ so thân demo 320 px.
func _tam_ends(v) -> Array:
	var t: Array = TAM[v.kind]
	var fr: float = float(v.get("fr", 1.0))
	var k := 88.0 * sc(fr) / 320.0
	var age: float = (1.0 - float(v.life) / float(v.max)) * 0.45
	var strike := smoothstep(0.0, 0.122, age) * (1.0 - smoothstep(0.172, 0.426, age))
	var o := Vector2(ux(v.from) + float(t[2]) * strike * k, gy(fr) - 160.0 * k) + (t[3] as Vector2) * k
	var tg := Vector2(ex(v.to) - 40.0 * k, ey(float(v.get("tr", 1.0))) - 6.0 * k)
	return [o, tg, k, age]


## Đầu _draw_battle: gió/lực của sprite đứng yên theo đệ tử mạnh tay nhất mỗi môn, rồi đặt ColorRect cho mỗi đòn.
func _tam_update() -> void:
	if battle == null:
		return
	var pw := {}
	for u in battle.units:
		if u.alive and TAM.has(u.sect):
			pw[u.sect] = maxf(float(pw.get(u.sect, 0.0)), float(_tam_strike(u)[1]))
	for sect in pw:
		for path in [VK.SECT[sect].sprite, TAM_POSE if sect == "dan" else ""]:
			var dz: Array = _d25_idle(path) if path != "" else []
			if not dz.is_empty():
				dz[2].set_shader_parameter("impact", pw[sect])
				dz[2].set_shader_parameter("charge", maxf(pw[sect], float(D25_IDLE[path.get_file()][2])))
	var live: Array = []
	for v in battle.vfx:
		if TAM.has(v.kind) and v.kind != "loi" and float(v.max) >= CHEM_DUR - 0.001:
			live.append(v)
	while _tam.size() < live.size():
		var sh: Shader = _tam[0].material.shader if not _tam.is_empty() else load("res://assets/fx/shader/tam_attack.gdshader")
		if sh == null:
			return
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		mt.shader = sh
		cr.material = mt
		_atk_sh.add_child(cr)
		_tam.append(cr)
	for i in _tam.size():
		var cr: ColorRect = _tam[i]
		if i >= live.size():
			cr.visible = false
			continue
		var v = live[i]
		var e := _tam_ends(v)
		var o: Vector2 = e[0]
		var tg: Vector2 = e[1]
		var k: float = e[2]
		var age: float = e[3]
		var pad := 150.0 * k
		var r := Rect2(Vector2(minf(o.x, tg.x), minf(o.y, tg.y)) - Vector2(pad, pad), (o - tg).abs() + Vector2(pad, pad) * 2.0)
		cr.visible = age > 0.0 and age < CHEM_DUR
		cr.position = r.position
		cr.size = r.size
		var t: Array = TAM[v.kind]
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("mode", int(t[0]))
		mt.set_shader_parameter("hue", t[1])
		mt.set_shader_parameter("contact", float(t[4]))
		mt.set_shader_parameter("age", age)
		mt.set_shader_parameter("origin", o / k)
		mt.set_shader_parameter("target", tg / k)
		mt.set_shader_parameter("rpos", r.position / k)
		mt.set_shader_parameter("rsize", r.size / k)


## Nét vẽ tay của đòn (demo _draw): sét Lôi tu, tia toé + sao loé ở đích theo màu môn.
func _draw_tam(v) -> void:
	var e := _tam_ends(v)
	var o: Vector2 = e[0]
	var tg: Vector2 = e[1]
	var k: float = e[2]
	var age: float = e[3]
	if age <= 0.0 or age >= CHEM_DUR:
		return
	var t: Array = TAM[v.kind]
	var hue: Color = t[1]
	var contact: float = t[4]
	if v.kind == "loi":
		tg = _draw_loi_sky(v, o, k, age)
	var p := (age - contact) / (CHEM_DUR - contact)
	if p <= 0.0 or p >= 1.0:
		return
	var a := pow(1.0 - p, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 614
	var cols := [Color.WHITE, hue, hue.lerp(Color.WHITE, 0.47)]
	for i in 17:
		var axis := Vector2.from_angle(rng.randf_range(-1.45, 1.25) + (PI if i % 3 == 0 else 0.0))
		var tip := tg + axis * rng.randf_range(68.0, 172.0) * k * (1.0 - pow(1.0 - p, 4.0))
		var base := tip - axis * (8.0 + rng.randf() * 64.0) * k * a
		var w := axis.orthogonal() * rng.randf_range(1.0, 5.0) * maxf(k, 0.45) * sqrt(a)
		if a > 0.01:
			_tri(base + w, tip, base - w, Color(cols[i % 3], sqrt(a)))
	if p < 0.4:
		for i in 12:
			draw_circle(tg, (103.0 - 8.0 * i) * k * a, Color(hue, 0.044 * a))
		for i in 4:
			var d := Vector2.from_angle(0.66 + i * PI * 0.5)
			var w := d.orthogonal() * 10.0 * k * a
			_tri(tg - w, tg + d * (121.0 - i * 15.0) * k * a, tg + w, Color(hue.lerp(Color.WHITE, 0.56), a))


## Tam giác bỏ qua khi gần suy biến (tia toé lúc mờ hết co về 0 → draw_colored_polygon báo lỗi tam giác hoá).
func _tri(p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	if absf((p1 - p0).cross(p2 - p0)) < 0.2:
		return
	draw_colored_polygon(PackedVector2Array([p0, p1, p2]), col)


## Đánh thường Lôi tu (demo Loi-Tu-Combo-v2 mode 3, thân demo 256 px): loé vàng ở tay, sét từ trời xuống chân yêu, cột
## sáng + quầng ở chân lúc chạm. Trả về điểm ngực yêu (chỗ tia toé).
func _draw_loi_sky(v, hand: Vector2, k: float, age: float) -> Vector2:
	var kd := k * 320.0 / 256.0
	var tr: float = float(v.get("tr", 1.0))
	var ft := Vector2(ex(v.to), gy(tr))
	var hue: Color = TAM.loi[1]
	var top := Vector2(ft.x, sky_y())
	var hl := smoothstep(0.0, 0.078, age) * (1.0 - smoothstep(0.094, 0.186, age))
	_loi_light(hand, Color("ffbe39"), hl, 42.0 * kd)
	var h := smoothstep(0.108, 0.127, age) * (1.0 - smoothstep(0.136, 0.24, age))
	if h > 0.005: # cột sáng mờ dọc đường sét (storm.gdshader shaft)
		for i in 6:
			var w := (64.0 - 9.0 * i) * kd
			draw_rect(Rect2(ft.x - w * 0.5, top.y + 40.0 * kd, w, ft.y - top.y - 40.0 * kd), Color(hue, 0.035 * h))
	var en := smoothstep(0.03, 0.092, age) * (1.0 - smoothstep(0.17, 0.25, age)) * (0.9 + 0.1 * cos((age - 0.109) * 101.0))
	_loi_bolt(top, top.lerp(ft, smoothstep(0.029, 0.116, age)), en, 6.0 * kd, 137, 7, hue)
	_loi_light(ft, hue, exp(-absf(age - 0.122) * 32.0), 85.0 * kd)
	return ft - Vector2(0.0, 60.0 * kd)


func _loi_light(p: Vector2, col: Color, kk: float, r: float) -> void:
	if kk < 0.002:
		return
	for j in 9:
		draw_circle(p, r * (1.0 - 0.105 * j), Color(col, 0.012 * kk * (j + 1)))
	draw_circle(p, r * 0.093, Color(Color.WHITE, kk))


## Sét gấp khúc như demo bolt(): đổi hình 42 lần/giây, nhọn hai đầu; width px sân.
func _loi_bolt(p: Vector2, q: Vector2, kk: float, width: float, key: int, branches: int, col: Color) -> void:
	if kk < 0.01 or p.distance_to(q) < 3.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 10213 * key + int(clock * 42.0) * 353
	var axis := q - p
	var length := axis.length()
	var side := axis.normalized().orthogonal()
	var n := clampi(int(length / maxf(width * 1.2, 3.0)), 5, 65)
	var pts := PackedVector2Array([p])
	var bias := 0.046 * sin(clock * 19.0 + key)
	for i in range(1, n):
		var u := float(i) / n
		var bend := sin(PI * u)
		var off := length * (bias + 0.047 * sin(key + u * 11.0 + clock * 29.0) + 0.024 * sin(32.0 * u - clock * 44.0)) * bend
		off += rng.randf_range(-1.0, 1.0) * minf(length * 0.051, width * 1.4) * bend
		pts.append(p + axis * (u + rng.randf_range(-0.52, 0.52) / n) + side * off)
	pts.append(q)
	_loi_wire(pts, col, width, kk)
	for j in branches:
		var idx := rng.randi_range(1, n - 1)
		var b := axis.rotated(rng.randf_range(0.42, 1.18) * (-1.0 if j % 2 == 0 else 1.0)) * rng.randf_range(0.065, 0.31)
		var small := PackedVector2Array([pts[idx]])
		for i in range(1, 7):
			small.append(pts[idx] + b * i / 6.0 + side * rng.randf_range(-0.14, 0.14) * b.length())
		_loi_wire(small, col, width * 0.32, kk * 0.76)


func _loi_wire(pts: PackedVector2Array, col: Color, width: float, alpha: float) -> void:
	if alpha <= 0.002 or pts.size() < 2:
		return
	draw_polyline(pts, Color(col, alpha * 0.055), width * 4.0, true)
	draw_polyline(pts, Color(col, alpha * 0.28), width * 2.1, true)
	draw_polyline(pts, Color(col, alpha * 0.92), width * 1.36, true)
	draw_polyline(pts, Color(col.lerp(Color.WHITE, 0.87), alpha), maxf(1.1, width * 0.68), true)


func sprite(path: String, center_bottom: Vector2, size: float, mod := Color.WHITE, rim_col := REALM_RIM[0], rim_w := SPRITE_RIM, phase := 0.0, kind := "idle", at := -1.0, rim_sil := false) -> void:
	var dz: Array = _d25_idle(path) if kind == "idle" and at < 0.0 else []
	var anim: Dictionary = {} if not dz.is_empty() else VK.anim(path, kind)
	if anim.is_empty() and kind != "idle" and dz.is_empty():
		anim = VK.anim(path, "idle")
		at = -1.0
	var t: Texture2D = anim.tex if not anim.is_empty() else VK.tex(path)
	if not dz.is_empty():
		t = dz[0]
		dz[2].set_shader_parameter("t", clock)
	if t == null:
		return
	var src := Rect2()
	var wide := size # khung sheet có thể rộng hơn cao (hiệu ứng lan ngang); chân luôn ở giữa ngang
	if not anim.is_empty():
		var f: int = posmod(int(floor((at if at >= 0.0 else clock + phase) * anim.fps)), anim.n)
		src = Rect2((f % anim.cols) * anim.w, (f / anim.cols) * anim.h, anim.w, anim.h)
		wide = size * anim.w / anim.h
	var xf := _sq != Vector2.ONE or _rot != 0.0 # nén thân / ngả người: biến đổi quanh điểm chân
	if xf:
		_xf(center_bottom, _rot, _sq)
		center_bottom = Vector2.ZERO
	var r := Rect2(center_bottom.x - wide / 2.0, center_bottom.y - size, wide, size)
	if SPRITE_RIM > 0.0 and mod.a > 0.05:
		var rim := Color(rim_col, rim_col.a * mod.a)
		# viền màu (bậc đệ tử): vẽ bóng phẳng (silhouette) 8 hướng → viền liền, sắc, không lộ chi tiết sprite (bị mờ/bóng ma);
		# viền tối thường vẫn là sprite tô tối 4 hướng như cũ
		var rt: Texture2D = dz[1] if not dz.is_empty() else t # 2.5D: viền lấy theo ảnh gốc (ảnh viewport đổi mỗi khung)
		var sil: Texture2D = _silhouette(rt) if rim_sil else null
		for o in (RIM_DIRS8 if sil != null else RIM_DIRS4):
			_tex_draw(sil if sil != null else rt, Rect2(r.position + o * rim_w, r.size), src, rim)
	_tex_draw(t, r, src, mod)
	if xf:
		_xf(Vector2.ZERO, 0.0, Vector2.ONE)


## Bóng phẳng trắng của t (giữ hình theo kênh alpha), tạo một lần rồi giữ trong cache. Tô bằng modulate → viền đúng màu.
## Không lấy được ảnh (texture không đọc được) thì trả null → sprite() lùi về viền tối thường.
var _sil_cache := {}


func _silhouette(t: Texture2D) -> Texture2D:
	if _sil_cache.has(t):
		return _sil_cache[t]
	var out: Texture2D = null
	var img: Image = t.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var res := img.duplicate() as Image
		if res.has_mipmaps():
			res.clear_mipmaps()
		# RGB → trắng, GIỮ alpha gốc (mép khử răng cưa): độ sáng 0 → mọi kênh 0, tương phản −1 → (0 − 0,5)·(−1) + 0,5 = 1.
		# Trước đây blit_rect_mask biến mọi điểm alpha > 0 thành đặc → viền răng cưa.
		res.adjust_bcs(0.0, -1.0, 1.0)
		res.generate_mipmaps() # sprite 1536² thu còn ~88 px: không mipmap thì lọc LINEAR_WITH_MIPMAPS vẫn bị răng cưa
		out = ImageTexture.create_from_image(res)
	_sil_cache[t] = out
	return out


func _tex_draw(t: Texture2D, r: Rect2, src: Rect2, mod: Color) -> void:
	if src.has_area():
		draw_texture_rect_region(t, r, src, mod)
	else:
		draw_texture_rect(t, r, false, mod)


## Rối xương đệ tử (scripts/cutout_rig.gd, cấu hình data/rigs/<ảnh>.json): thay ảnh tĩnh + shader / sheet khi môn có rối.
## Mỗi đệ tử một thể hiện (lò xo tóc/áo riêng), cập nhật một lần mỗi khung theo clock (ngưng khung thì đứng hình).
## RIG_ON = false: về cách vẽ cũ.
const RIG = preload("res://scripts/cutout_rig.gd")
const RIG_ON := true
var _rigs := {} # u.id → [đường dẫn ảnh, rối hoặc null]
const IdleActs = preload("res://scripts/idle_acts.gd")
const CHEER_AT := 0.3 # giây từ lúc thắng tới người ăn mừng đầu tiên (đòn cuối vung xong)
const CHEER_STAG := 0.07 # lệch giữa hai người — cả đội phải xong trong AUTO_CONTINUE_S (2 giây)
var _acts := IdleActs.new() # lịch động tác rảnh lúc xếp quân
var _cheer := [] # ăn mừng thắng đợt: [[giây còn chờ, đệ tử], ...]
var _rig_ghost := false # đang vẽ bóng mờ chỗ cũ khi kéo thả: không truyền quán tính (cùng thể hiện với thân thật)


func _rig_of(u) -> RefCounted:
	if u.get("shiny", false) or not RIG_ON or not VK.USE_CHIBI:
		return null
	var path := unit_sprite(u)
	var e: Array = _rigs.get(u.id, [])
	if e.is_empty() or e[0] != path:
		e = [path, RIG.for_sprite(path)]
		_rigs[u.id] = e
	return e[1]


## Thân đệ tử ở thế đứng (hoặc sheet đánh/bước cũ): rối xương nếu có, không thì sprite().
## Nghiêng/nén ngoài (_rot/_sq) đưa vào xương gốc của rối để tóc/áo cảm được.
func _unit_idle(u, cb: Vector2, size: float, mod: Color, rim_col: Color, rim_w: float, phase: float, action: String, at: float, rim_sil: bool) -> void:
	var rg = _rig_of(u)
	if rg == null:
		sprite(unit_sprite(u), cb, size, mod, rim_col, rim_w, phase, action, at, rim_sil)
		return
	rg.ext_rot = _rot
	rg.ext_sq = _sq
	if rg.last_clock != clock:
		rg.update(0.0 if rg.last_clock < 0.0 else clock - rg.last_clock)
		rg.last_clock = clock
	rg.draw(self, cb, size, mod, rim_col, rim_w if SPRITE_RIM > 0.0 else 0.0, rim_sil, not _rig_ghost, _xf,
		Color(BLEND_MIST, BLEND_MIST.a * BLEND * (1.0 if battle == null else 0.5)) if maxf(mod.r, maxf(mod.g, mod.b)) < 1.05 else Color.TRANSPARENT)


## Động tác rảnh lúc xếp quân: hỏi lịch xem ai diễn; người đang kéo, chưa triệu hồi xong hoặc đang chọn dùng đan thì ngắt.
func _idle_acts_tick(dt: float) -> void:
	var ready := {}
	var rigs := {}
	var busy := 0
	for u in game.on_field():
		var rg = _rig_of(u)
		if rg == null:
			continue
		var st := _vis_of(u)
		var free: bool = not st.held and float(st.lift) < 0.5 and aim.is_empty() and summon_fx.reveal(u.id) >= 1.0
		if rg.act_i >= 0:
			busy += 1
			if not free:
				rg.stop_act()
		elif free:
			ready[u.id] = rg.d.acts.size()
			rigs[u.id] = rg
	var go := _acts.tick(dt, ready, busy)
	if not go.is_empty():
		rigs[go[0]].play_act(go[1])


## Thắng đợt: người còn sống lần lượt ăn mừng bằng một động tác của môn.
func _cheer_start() -> void:
	_cheer.clear()
	for u in battle.units:
		if u.alive and _rig_of(u.u) != null:
			_cheer.append([CHEER_AT + CHEER_STAG * _cheer.size(), u.u])


func _cheer_tick(dt: float) -> void:
	for c in _cheer:
		c[0] -= dt
		if c[0] <= 0.0:
			var rg = _rig_of(c[1])
			if not rg.d.acts.is_empty():
				rg.play_act(_acts.pick(int(c[1].id), rg.d.acts.size()))
	_cheer = _cheer.filter(func(c): return c[0] > 0.0)


## Ảnh đệ tử: mọi cảnh giới dùng chung ảnh của môn (2026-12-07); cảnh giới phân biệt bằng hoa trên đầu (lúc xếp quân) và vòng khí dưới chân.
func unit_sprite(u) -> String:
	return VK.peerless_path(u) if u.get("shiny", false) else VK.SECT[u.sect].sprite


## Vẽ đệ tử theo cảnh giới: vòng khí dưới chân (Trúc Cơ bạc, Kết Đan vàng, Nguyên Anh tím; không còn vòng sau lưng),
## rồi sprite chung của môn, cùng cỡ và viền tối mảnh như Luyện Khí.
static var PEERLESS_INDICES := _rim_indices()


static func _rim_indices() -> PackedInt32Array:
	var indices := PackedInt32Array()
	for i in range(0, 24, 2):
		indices.append_array(PackedInt32Array([i, i + 1, i + 2, i + 2, i + 1, i + 3]))
	return indices


func _peerless_body(u, foot: Vector2, size: float, tint: Color) -> void:
	var art := VK.tex(VK.peerless_path(u))
	if art == null:
		return
	var mask := _silhouette(art)
	var phase := Time.get_ticks_msec() * 0.00042
	_xf(foot, _rot, _sq)
	var rect := Rect2(-size * 0.5, -size, size, size)
	# Five interpolated hues follow the alpha contour, including weapons.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	for i in 13:
		var v := i / 12.0
		var hue := fposmod(v * 5.0 + phase, 5.0)
		var j := int(hue)
		var col: Color = VK.FIVE_COLORS[j].lerp(VK.FIVE_COLORS[(j + 1) % 5], hue - j)
		for x in [0.0, 1.0]:
			uv.append(Vector2(x, v))
			points.append(rect.position + Vector2(x, v) * size)
			colors.append(Color(col, tint.a))
	if mask != null:
		for i in 8:
			var off := Vector2.from_angle(i * TAU / 8.0) * maxf(1.65, size * 0.023)
			_xf(foot + off, _rot, _sq)
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PEERLESS_INDICES, points, colors, uv, PackedInt32Array(), PackedFloat32Array(), mask.get_rid())
		_xf(foot, _rot, _sq)
	draw_texture_rect(art, rect, false, tint)
	_xf(Vector2.ZERO)


func draw_unit_body(u, x: float, g: float, s: float, mod: Color, action := "idle", at := -1.0) -> void:
	var rl: int = clampi(int(u.realm), 0, 3)
	var size: float = 88.0 * s * REALM_SCALE[rl]
	var a: float = mod.a
	if rl >= 1:
		var foot_ring: Texture2D = VK.tex(AURA_TRUC_CO)
		if foot_ring != null:
			var fw := size * 0.95
			_xf(Vector2(x, g - size * 0.06), 0.0, Vector2(1.0, 0.5)) # bàn chân nằm trên đáy ảnh một chút
			draw_texture_rect(foot_ring, Rect2(-fw / 2.0, -fw / 2.0, fw, fw), false, [Color(1, 1, 1, 0.75 * a), Color(1, 0.86, 0.5, 0.85 * a), Color(0.82, 0.62, 1, 0.9 * a)][rl - 1])
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	if u.get("shiny", false):
		_peerless_body(u, Vector2(x, g), size, mod)
		return
	var rim_col: Color = REALM_RIM[rl]
	var rim_w: float = REALM_RIM_W[rl]
	var q := int(u.get("q", 0))
	if q > 0: # viền nhân vật theo màu bậc (bóng phẳng, xem sprite rim_sil)
		rim_col = Color(VK.QUALITY[q].color, 0.95)
		rim_w = Q_RIM_W[q] * lerpf(1.0, 0.72, minf(BLEND, 1.0))
		var calm: Color = VK.QUALITY[q].color.lerp(SHADOW_COL, 0.08)
		rim_col = rim_col.lerp(Color(calm, 0.85), minf(BLEND, 1.0))
	# Khi dùng lại tư thế đứng, giữ nguyên shader qua cả nhịp nghiêng và bật nhảy.
	if _pose.is_empty() or _pose.get("use_idle", false):
		_unit_idle(u, Vector2(x, g), size, mod, rim_col, rim_w, float(u.id) * 0.37, action, at, q > 0)
		return
	# tuyệt kĩ: tư thế thi triển (ảnh 256², chân cùng chỗ ô idle) mờ chuyển với ô idle theo k
	var pk := clampf(float(_pose.k), 0.0, 1.0)
	if pk < 0.999: # mờ chuyển: ô idle đủ đậm bên dưới, tư thế (chưa viền) đè lên — tránh viền hai hình chồng nhau bẩn
		_unit_idle(u, Vector2(x, g), size, mod, rim_col, rim_w, float(u.id) * 0.37, "idle", -1.0, q > 0)
	var tex: Texture2D = _pose.tex
	var cb := Vector2(x, g)
	var tf := _sq != Vector2.ONE or _rot != 0.0
	if tf:
		_xf(cb, _rot, _sq)
		cb = Vector2.ZERO
	var r := Rect2(cb.x - size / 2.0, cb.y - size, size, size)
	var pm := Color(mod, mod.a * pk)
	if SPRITE_RIM > 0.0 and pm.a > 0.05 and pk >= 0.999 and not _pose.has("d25"): # 2.5D: gió lay ảnh lệch khỏi viền → bỏ viền
		var sil: Texture2D = _silhouette(_pose.get("rim", tex)) if q > 0 else null # tư thế qua shader: viền theo ảnh gốc
		for o in (RIM_DIRS8 if sil != null else RIM_DIRS4):
			draw_texture_rect(sil if sil != null else _pose.get("rim", tex), Rect2(r.position + o * rim_w, r.size), false, Color(rim_col, rim_col.a * pm.a))
	if _pose.has("d25"): # tư thế 2.5D: cảnh tuyệt kĩ vẽ ảnh qua shader (tk_scene._d25) — chỉ ghi chỗ vẽ
		_pose.d25.v = [Vector2(x, g), size, _rot, _sq, pm]
	else:
		draw_texture_rect(tex, r, false, pm)
	if tf:
		_xf(Vector2.ZERO)


# ---------------- draw ----------------
## Vẽ một lớp nền 1920×800: phóng đều cho vừa chiều cao khung, căn trái (cùng cách với nền một lớp), lệch ngang ox px.
## wrap = true: lớp lặp ngang liền mạch (mây trôi), vẽ nối 2 bản. Không lặp thì phần hở ở mép (khi lệch) được lấp
## bằng cột ảnh sát mép kéo ra — chỉ vài px, và brief yêu cầu 40px sát mép không có vật quan trọng.
## oy: dịch xuống (px màn hình) — các lớp trước lớp trời dịch BG_SHIFT_Y để hạ chân trời; đáy lớp bị khung cắt.
func _draw_layer(t: Texture2D, ox: float, wrap := false, oy := 0.0) -> void:
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var s := H / th
	var dw := tw * s
	if wrap:
		var x0 := fposmod(ox, dw) - dw
		while x0 < W:
			draw_texture_rect(t, Rect2(x0, oy, dw, H), false)
			x0 += dw
		return
	# chỉ lấy phần ảnh lọt trong khung (cắt mép phải như nền một lớp)
	var sx := maxf(0.0, -ox / s)
	var sw := minf(tw - sx, (W - maxf(ox, 0.0)) / s)
	draw_texture_rect_region(t, Rect2(maxf(ox, 0.0), oy, sw * s, H), Rect2(sx, 0, sw, th))
	if ox > 0.0:
		draw_texture_rect_region(t, Rect2(0, oy, ox + 1.0, H), Rect2(0, 0, 1, th))
	var right := maxf(ox, 0.0) + sw * s
	if right < W:
		draw_texture_rect_region(t, Rect2(right - 1.0, oy, W - right + 1.0, H), Rect2(tw - 1.0, 0, 1, th))


## Dải đáy tối (trục vị trí hiện lên đây khi đang kéo) vẽ bằng code: lớp sân đã dịch xuống nên dải đáy trong ảnh bị đẩy ra ngoài khung.
func _draw_footer() -> void:
	var top := AXIS_Y - 12.0
	for i in 12:
		draw_rect(Rect2(0, top + i, W, 1), Color(0.11, 0.09, 0.075, (i + 1) / 12.0 * 0.9))
	draw_rect(Rect2(0, top + 12, W, H - top - 12), Color(0.11, 0.09, 0.075, 0.92))


## Các lớp nền đang có (theo VK.BG_LANE_LAYERS): [[Texture2D, lệch tối đa px, tốc độ trôi], ...]. Rỗng nếu thiếu lớp trời/sân.
func _bg_layers() -> Array:
	if VK.tex(VK.BG_LANE_SKY) == null or VK.tex(VK.BG_LANE_GROUND) == null:
		return []
	# chỉ có 2 lớp tách tự động (lớp trời chứa cả núi, chỗ sau cổng chỉ vá tạm) → cho lớp trời lệch tối đa PARALLAX_SPLIT_PX
	var split_only := VK.tex(VK.BG_LANE_MOUNTAINS_MID) == null
	var out := []
	for l in VK.BG_LANE_LAYERS:
		var t: Texture2D = VK.tex(l[0])
		if t == null:
			continue
		var amp: float = float(l[1]) * PARALLAX_PX
		if split_only and l[0] == VK.BG_LANE_SKY:
			amp = PARALLAX_SPLIT_PX
		out.append([t, amp, float(l[2])])
	return out


func _forest_background() -> Texture2D:
	if forest_map == VK.BG_DEFAULT_FOREST and ResourceLoader.exists(VK.BG_FOREST_MAPS.ink):
		forest_map = "ink" # nền thuỷ mặc đã có thì dùng thay rừng tre
	var path := String(VK.BG_FOREST_MAPS.get(forest_map, ""))
	return VK.tex(path) if not path.is_empty() else null


func _draw_forest_atmosphere() -> void:
	var mist := VK.tex(VK.BG_FOREST_MIST)
	if mist != null:
		_draw_forest_mist(mist, Vector2(288, 49), 42.0, 48.0, 23.0, 0.34, 5.0)
		_draw_forest_mist(mist, Vector2(396, 53), 80.0, 37.0, 26.0, 0.38, 10.0)
		_draw_forest_mist(mist, Vector2(459, 57), 117.0, 30.0, 15.0, 0.22, 14.0)
	var cranes := VK.tex(VK.BG_FOREST_CRANES)
	if cranes == null:
		return
	var progress := fposmod(clock + 11.0, 38.0) / 38.0
	var flock := Vector2(lerpf(-108.0, W + 72.0, progress), 51.0 - sin(progress * PI) * 17.0)
	var frame_size := Vector2(cranes.get_width() / 4.0, cranes.get_height())
	for i in 3:
		var frame := int(fposmod(clock + i * 0.23, 0.68) / 0.17) % 4
		var at := flock + Vector2(54.0 - 27.0 * i, 10.0 * i)
		draw_texture_rect_region(cranes, Rect2(at, Vector2(28.0, 21.0)),
			Rect2(Vector2(frame_size.x * frame, 0), frame_size), Color(1, 1, 1, 0.92))


func _draw_forest_mist(texture: Texture2D, size: Vector2, y: float, period: float, delay: float, opacity: float, parallax: float) -> void:
	var phase := fposmod(clock + delay, period) / period
	var x := lerpf(-size.x - parallax, W + parallax, phase) - par.x * parallax
	draw_texture_rect(texture, Rect2(Vector2(x, y), size), false, Color(1, 1, 1, opacity))


func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0 and (sfx == null or sfx.allow_shake):
		off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * shake
	_shake_off = off
	_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	var rect := Rect2(Vector2.ZERO, Vector2(W, H))
	draw_rect(rect, Color(0.08, 0.065, 0.055))
	var forest := _forest_background()
	var bg: Texture2D = VK.tex(VK.BG_LANE) if forest == null else null
	var layers := _bg_layers() if forest == null else []
	var bg_full := false
	if forest != null:
		bg_full = true
		if forest_map == "ink":
			var frame := _cam * Transform2D(0.0, Vector2(W / 720.0, H / 297.0), 0.0, off)
			_ink_scene.draw(self, forest, frame, clock, par)
			_xf(Vector2.ZERO)
		else:
			draw_texture_rect(forest, rect, false)
			_draw_forest_atmosphere()
		_draw_footer()
	elif not layers.is_empty():
		# nhiều lớp, xa → gần; mỗi lớp lệch theo par (chuột + lắc nhẹ) nhân biên độ của lớp, mây trôi liên tục
		bg_full = true
		for i in layers.size():
			var l: Array = layers[i]
			var drift: float = l[2]
			# lớp đầu (trời, đục) giữ nguyên chỗ; các lớp sau dịch xuống để hạ chân trời
			_draw_layer(l[0], -par.x * float(l[1]) - clock * drift, drift > 0.0, 0.0 if i == 0 else BG_SHIFT_Y)
		_draw_footer()
	elif bg != null and float(bg.get_width()) / float(bg.get_height()) <= BG_FULL_MAX_ASPECT:
		# nền 3/4 vẽ sẵn cho sân 3 hàng (1920×800): phóng đều, căn trái, không kéo giãn — xem design/codex-asset-brief.md §9
		# (một ảnh duy nhất: dịch cả ảnh xuống, phần trời trên cùng lấp bằng hàng ảnh đầu tiên kéo ra)
		bg_full = true
		var fh := float(bg.get_height())
		var fw := minf(fh * W / H, float(bg.get_width()))
		draw_texture_rect_region(bg, Rect2(0, 0, W, BG_SHIFT_Y + 1.0), Rect2(0, 0, fw, 1))
		draw_texture_rect_region(bg, Rect2(0, BG_SHIFT_Y, W, H), Rect2(0, 0, fw, fh))
		_draw_footer()
	elif bg != null:
		var bh := float(bg.get_height())
		var sw := minf(bh * W / H, float(bg.get_width()))
		# cảnh (cổng, núi): giữ tỉ lệ gần như cũ
		draw_texture_rect_region(bg, Rect2(0, 0, W, GROUND_TOP), Rect2(0, bh * BG_SCENE[0], sw, bh * (BG_SCENE[1] - BG_SCENE[0])))
		# mặt sân (cỏ + đường đá): kéo giãn để đủ chỗ cho 3 hàng
		draw_texture_rect_region(bg, Rect2(0, GROUND_TOP, W, H - GROUND_TOP), Rect2(0, bh * BG_GROUND[0], sw, bh * (BG_GROUND[1] - BG_GROUND[0])))
	draw_rect(Rect2(0, 0, W, H), Color(0.067, 0.055, 0.047, 0.2))
	var tran := VK.tex(TRAN_DO)
	if tran != null:
		_xf(Vector2.ZERO)
		draw_texture_rect(tran, TRAN_DO_RECT, false, Color(1, 1, 1, 0.5 if battle == null else 0.2))
	# đổ bóng nhẹ chân tường để mặt sân và cảnh liền nhau (chỉ cần khi ghép 2 dải ảnh cũ)
	for i in (0 if bg_full else 8):
		draw_rect(Rect2(0, GROUND_TOP - 4 + i * 3, W, 3), Color(0.067, 0.055, 0.047, 0.18 * (1.0 - i / 8.0)))
	# trục vị trí 0–10: chỉ hiện khi đang kéo đệ tử (để đặt cho chuẩn); bình thường sân sạch
	if game != null and battle == null and get_viewport().gui_is_dragging():
		draw_line(Vector2(xp(0), AXIS_Y), Vector2(xp(10), AXIS_Y), Color(0.9, 0.85, 0.75, 0.25))
		for p in range(0, 11, 2):
			ctext(str(p), Vector2(xp(p), AXIS_Y + 14), 10, Color(0.9, 0.85, 0.75, 0.7))
	if game != null:
		if battle == null:
			_draw_prep()
		else:
			_draw_battle()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _flash > 0.0 and (sfx == null or not sfx.low_flash): # chớp sáng cả sân (thiên lôi giáng): sáng gắt rồi tắt nhanh
		draw_rect(Rect2(0, 0, W, H), Color(_flash_col, 0.45 * _flash * _flash))
	_draw_hl_name()
	if note_layer == null:
		draw_notices()


## Tooltip chỉ số + cảnh giới khi rê chuột lên đệ tử (chuẩn bị lẫn trong trận); ẩn khi đang kéo.
## Vẽ trên tip_layer (nối tín hiệu draw ở ui_play), toạ độ và cỡ chữ theo giao diện, không theo tỉ lệ phóng sân.
func draw_hover_tip() -> void:
	if game == null or get_viewport().gui_is_dragging() or (battle == null and not aim.is_empty()): # chọn người dùng đan: khung phải đã xem trước
		return
	if _vis.values().any(func(st): return st.land > 0.0): # vừa thả: chờ đứng yên rồi mới hiện bảng
		return
	var card := {}
	var head := Vector2.ZERO # giữa người, ngang đầu
	var half := 0.0 # nửa bề ngang chừa cho thân
	if battle != null:
		var f = battle_unit_at(_cam.affine_inverse() * hover_at) # sân đang phóng: đổi chuột về toạ độ sân
		if f == null:
			return
		card = PlayUI.unit_card(game, f.u, f)
		head = _cam * Vector2(xp(f.pos), gy(f.row) - 90 * sc(f.row))
		half = 30 * sc(f.row) * _cam.x.x
	else:
		var badge_id := _badge_at(hover_at)
		var u = game.get_unit(badge_id) if badge_id >= 0 else unit_at(hover_at)
		if u == null:
			return
		card = PlayUI.unit_card(game, u)
		head = Vector2(xp(u.pos), gy(u.row) - 90 * sc(u.row))
		half = 30 * sc(u.row)
	var xf := tip_layer.get_global_transform().affine_inverse() * get_global_transform()
	UnitTip.draw(tip_layer, card, PlayUI.tip_rect(xf * head, half * xf.x.x, UnitTip.size_of(card), Vector2(minf(tip_right, tip_layer.size.x), tip_layer.size.y)))


## Băng chữ và băng tên boss: vẽ trên note_layer (nối tín hiệu draw ở ui_play) nên khung, dock, hiệu ứng không đè lên được.
## Căn giữa phần sân còn thấy (bên trái khung phải nếu khung đang mở), chữ dài thì tự co.
func draw_notices() -> void:
	if banner_hold:
		return
	var c: CanvasItem = self
	var k := 1.0
	var o := Vector2.ZERO # gốc sân trên lớp vẽ
	var vw := W # bề ngang còn thấy
	if note_layer != null:
		c = note_layer
		k = scale.x
		o = position
		vw = clampf(tip_right, note_layer.size.x * 0.3, note_layer.size.x)
	_draw_boss_banner(c, Vector2(vw / 2.0, maxf(o.y + H * 0.3 * k, HUD_H + 52.0 * k)), k, vw)
	if banner_t > 0.0 and banner_text != "":
		_draw_banner(c, Vector2(vw / 2.0, o.y + H / 2.0 * k), k, vw)


func _banner_w(s: String, fs: int) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## Ngắt câu thành hai dòng ở dấu cách gần giữa nhất; không có dấu cách thì giữ một dòng.
func _banner_split(s: String) -> Array:
	var best := -1
	for i in s.length():
		if s[i] == " " and (best < 0 or absi(i * 2 - s.length()) < absi(best * 2 - s.length())):
			best = i
	return [s] if best < 0 else [s.substr(0, best), s.substr(best + 1)]


## at = tâm băng, k = tỉ lệ phóng của sân, vw = bề ngang được dùng.
func _draw_banner(c: CanvasItem, at: Vector2, k: float, vw: float) -> void:
	var p := 1.0 - banner_t / banner_max
	var a := clampf(minf(p * 6.0, banner_t * 3.0), 0.0, 1.0)
	var s := 1.0 + (1.0 - clampf(p * 5.0, 0.0, 1.0)) * 0.6
	var fs := roundi(42 * k)
	var lines: Array = Array(banner_text.split("\n")) # chữ có sẵn chỗ xuống dòng thì theo đó
	if banner_detail == "" and lines.size() == 1 and _banner_w(banner_text, fs) > vw * 0.95: # dài quá một dòng: ngắt đôi thay vì co nhỏ
		lines = _banner_split(banner_text)
	var tw := 0.0
	for ln in lines:
		tw = maxf(tw, _banner_w(ln, fs))
	s = minf(s, vw * 0.84 / maxf(1.0, tw))
	var lh := fs * 1.12 # cao một dòng
	var extra := lh * minf(s, 1.0) * (lines.size() - 1)
	# dải nền mờ dần ở hai đầu, nằm trọn trong phần sân còn thấy
	var top := at.y - 46.0 * k - extra / 2.0
	var bot := top + (106.0 if banner_detail != "" else 80.0) * k + extra
	var dark := Color(0.06, 0.035, 0.025, (0.85 if banner_detail != "" else 0.62) * a)
	var xs := [0.0, vw * 0.12, vw * 0.88, vw]
	for i in 3:
		var l := Color(dark, 0.0 if i == 0 else dark.a)
		var r := Color(dark, 0.0 if i == 2 else dark.a)
		c.draw_polygon(PackedVector2Array([Vector2(xs[i], top), Vector2(xs[i + 1], top), Vector2(xs[i + 1], bot), Vector2(xs[i], bot)]), PackedColorArray([l, r, r, l]))
	c.draw_set_transform(at, 0.0, Vector2(s, s))
	for i in lines.size():
		var o := Vector2(-_banner_w(lines[i], fs) / 2.0, 14.0 * k + (i - (lines.size() - 1) / 2.0) * lh)
		c.draw_string_outline(font(), o, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, roundi(10 * k), Color(0, 0, 0, 0.8 * a))
		c.draw_string(font(), o, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(banner_col, a))
	if banner_detail != "":
		var ds := roundi(19 * k)
		var dw := font().get_string_size(banner_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, ds).x
		var dk := minf(1.0, vw * 0.9 / maxf(1.0, dw))
		c.draw_set_transform(at + Vector2(0, 44.0 * k), 0.0, Vector2(dk, dk))
		c.draw_string_outline(font(), Vector2(-dw / 2.0, 0), banner_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, ds, roundi(5 * k), Color(0, 0, 0, a))
		c.draw_string(font(), Vector2(-dw / 2.0, 0), banner_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, ds, Color(1, 0.92, 0.78, a))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hoa sen cảnh giới trên đầu lúc xếp quân: biểu tượng nhỏ, Luyện Khí không có; Trúc Cơ hé nở → Kết Đan ánh vàng → Nguyên Anh cánh tím, Viên Mãn thêm một nấc.
## Vẽ bằng shader hoa_sen: mọi bông chung một SubViewport lưới LOTUS_GRID², mỗi đệ tử một ô, rồi vẽ lại từng ô để giữ thứ tự sâu.
const LOTUS_PX := 17.0 # cỡ một ô trên sân
const LOTUS_BASE := 112.0 / 128.0 # gốc hoa trong ô (BASE của shader)
const LOTUS_GROW := 0.9 # giây nở khi vừa lên cảnh giới
const LOTUS_GRID := 5 # khớp GRID trong shader
const LOTUS_SS := 2.0 # render gấp đôi cỡ trên màn rồi lọc xuống cho mịn
var _lotus := {} # u.id → [nấc đang hiện 0..4, clock lúc bắt đầu nở, độ nở trước đó]
var _lotus_vp: SubViewport
var _lotus_mat: ShaderMaterial
var _lotus_cells := PackedVector4Array()
var _lotus_n := 0
var _lotus_clock := -1.0
var _lotus_px := 0 # cạnh một ô (px), theo cỡ cửa sổ


## Xin một ô cho bông có độ nở `petals` (1 búp → 5 ánh vàng) ở khung vẽ này; trả vùng ảnh, rỗng nếu hết ô.
func _lotus_cell(petals: float, phase: float) -> Rect2:
	if _lotus_vp == null:
		_lotus_vp = SubViewport.new()
		_lotus_vp.transparent_bg = true
		_lotus_vp.disable_3d = true
		_lotus_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var cr := ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lotus_mat = ShaderMaterial.new()
		_lotus_mat.shader = preload("res://assets/fx/shader/hoa_sen.gdshader")
		cr.material = _lotus_mat
		_lotus_vp.add_child(cr)
		add_child(_lotus_vp)
	if _lotus_clock != clock: # khung vẽ mới
		_lotus_clock = clock
		_lotus_n = 0
		_lotus_cells.resize(0)
		_lotus_cells.resize(LOTUS_GRID * LOTUS_GRID)
		var on_screen := (get_viewport().get_screen_transform() * get_global_transform_with_canvas()).get_scale().x * LOTUS_PX
		var px := clampi(ceili(on_screen * LOTUS_SS / 8.0) * 8, 32, 192)
		if px != _lotus_px:
			_lotus_px = px
			_lotus_vp.size = Vector2i.ONE * LOTUS_GRID * px
			_lotus_mat.set_shader_parameter("aa", 128.0 / px * 0.8)
	if _lotus_n >= _lotus_cells.size():
		return Rect2()
	var i := _lotus_n
	_lotus_n += 1
	_lotus_cells[i] = Vector4(petals, phase, 1.0, 0.0)
	_lotus_mat.set_shader_parameter("cells", _lotus_cells)
	_lotus_mat.set_shader_parameter("t", clock)
	_lotus_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return Rect2(Vector2(i % LOTUS_GRID, i / LOTUS_GRID) * _lotus_px, Vector2.ONE * _lotus_px)


func _realm_pips(c: Vector2, u, alpha := 1.0) -> void:
	var rl := clampi(int(u.realm), 0, 3) * 2 # nấc 1, 3, 5, 7 = bốn cảnh giới
	if rl < 6 and Game.bottleneck(u):
		rl += 1 # Viên Mãn: nở thêm một nấc, chờ đột phá
	var st: Array = _lotus.get(u.id, [])
	if st.is_empty() or rl < int(st[0]):
		st = [rl, -1000.0, rl + 1.0]
	elif rl > int(st[0]):
		st = [rl, clock, int(st[0]) + 1.0]
	_lotus[u.id] = st
	if int(u.realm) == 0: # Luyện Khí chưa có sen (vẫn nhớ nấc để lên Trúc Cơ thì nở)
		return
	var g := clampf((clock - float(st[1])) / LOTUS_GROW, 0.0, 1.0)
	var cell := _lotus_cell(lerpf(float(st[2]), rl + 1.0, ease(g, 0.4)), float(u.id) * 1.7)
	if cell.size.x <= 0.0:
		return
	var k := 1.0 + 0.45 * sin(g * PI) * (1.0 - g) # phồng lên rồi về cỡ thường
	_xf(c + Vector2(0, 3), 0.05 * sin(clock * 1.6 + float(u.id)), Vector2(k, k)) # đung đưa nhẹ quanh gốc hoa
	draw_texture_rect_region(_lotus_vp.get_texture(), Rect2(-LOTUS_PX / 2.0, -LOTUS_PX * LOTUS_BASE, LOTUS_PX, LOTUS_PX), cell, Color(1, 1, 1, alpha))
	_xf(Vector2.ZERO)


var _realm_styles := {}


func _draw_realm_badge(u, x: float, y: float) -> void:
	var col := PlayUI.realm_badge(game, u)
	if col == Color.TRANSPARENT:
		return
	if not _realm_styles.has(col):
		_realm_styles[col] = PlayUI.badge_style(col)
	var center := Vector2(clampf(x, 39.0, W - 39.0), y)
	if col != PlayUI.BREAK_CAP and (sfx == null or not sfx.low_flash):
		center.y += 1.4 * sin(clock * 3.0)
	var rect := Rect2((center - Vector2(36, 10)).round(), Vector2(72, 20))
	if col != PlayUI.BREAK_CAP:
		_badge_rects[u.id] = rect
	draw_style_box(_realm_styles[col], rect)
	draw_string(PlayUI.BADGE_FONT, rect.position + Vector2(0, 14), Txt.t("ui.full_badge"), HORIZONTAL_ALIGNMENT_CENTER, 72, 12, col)


func _draw_unit_prep(u, alpha := 1.0, selected := false) -> void:
	var st := _vis_of(u)
	var x: float = st.p.x
	var ground: float = st.p.y
	var row := _depth_at(ground)
	var s := _vis_scale(st)
	var g: float = ground - float(st.lift)
	var bob := 0.0 if _rig_of(u) != null else sin(clock * 2.2 + float(u.id)) * 1.5 # rối đã tự thở
	_ground_shadow(Vector2(x, ground - 5.5 * s), 62.0 * s, alpha * (1.0 - 0.45 * float(st.lift) / CARRY_LIFT))
	q_ring(u, Vector2(x, g), s, alpha)
	if selected:
		_draw_sel_aura(u, Vector2(x, ground), s, alpha, false)
	var sq: float = sin((1.0 - st.land / LAND_T) * PI) * 0.09 if st.land > 0.0 else 0.0
	_sq = Vector2(1.0 + sq * 0.7, 1.0 - sq)
	_rot = st.tilt
	draw_unit_body(u, x, g + bob, s, haze(row, Color(1, 1, 1, alpha)))
	_sq = Vector2.ONE
	_rot = 0.0
	q_ring(u, Vector2(x, g), s, alpha, true)
	if selected:
		_draw_sel_aura(u, Vector2(x, ground), s, alpha, true)
	_realm_pips(Vector2(x, g - 94 * s * REALM_SCALE[clampi(int(u.realm), 0, 3)]), u, alpha)
	if not Game.bottleneck(u) and int(u.realm) == 0 and int(u.pts) > 1:
		ctext(Txt.t("ui.field.level", {"n": int(u.pts)}), Vector2(x, g - 94 * s - 1.0), 10, Color(0.93, 0.88, 0.8, alpha)) # chỗ hoa sen, Luyện Khí không có hoa
	if u.pending:
		ctext("!", Vector2(x + 24 * s, g - 78 * s), 20, Color(1, 0.85, 0.4, alpha))
	if selected:
		ctext(VK.sect_name(u.sect), Vector2(x, ground + 16), 11, Color(1, 1, 1, alpha))


func _draw_prep() -> void:
	_badge_rects.clear()
	var dragging := get_viewport().gui_is_dragging()
	var z := zone_rect()
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	if dragging:
		draw_rect(z, Color(GOLD, 0.2 + 0.08 * pulse)) # mặt sân sáng nên cần đậm hơn mới thấy vùng xếp quân
		draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
		ctext(Txt.t("ui.field.middle"), Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
	var f: Array = game.on_field()
	if not _forms.is_empty(): # tên thế trận đang hoạt động, luôn hiện trên đội hình (không vẽ dây nối giữa đồng đội)
		var names := PackedStringArray()
		for key in _forms:
			names.append(Formations.title(key) + (" +50%" if key == game.formation_focus and game.mods.get("bagua", false) else ""))
		var tag := "  ·  ".join(names.slice(0, 3)) + ("  +%d" % (names.size() - 3) if names.size() > 3 else "")
		var tp := Vector2(z.get_center().x - _banner_w(tag, 17) / 2.0, 106)
		draw_string_outline(font(), tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, 0.85))
		draw_string(font(), tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, FORM_COL)
	if game.heir_id >= 0:
		var heir = game.get_unit(game.heir_id)
		if heir != null and heir.pos >= 0:
			ctext(Txt.t("ui.field.heir"), _vis_of(heir).p + Vector2(0,22),12,GOLD)
	if f.is_empty() and not dragging:
		var stroke := VK.tex("res://assets/ui/brush_stroke.png")
		if stroke != null:
			# kiểu thuỷ mặc: chữ mực trên nền đất, nét cọ gạch dưới
			var hc := z.get_center()
			draw_texture_rect(stroke, Rect2(hc.x - 105, hc.y + 2, 230, 14), false, Color(1, 1, 1, 0.7))
			ctext(Txt.t("ui.field.empty"), hc, 15, Color(0.2, 0.15, 0.11), false)
		else:
			ctext(Txt.t("ui.field.empty"), z.get_center(), 13, Color(0.93, 0.88, 0.8))
	var drag_id := _drag_unit_id() if dragging else -1
	if drop_hover.get("mode", "") == "place":
		var mark := Vector2(xp(float(drop_hover.pos)), gy(drop_hover.row))
		_draw_drop_mark(mark, sc(drop_hover.row))
		ctext(Txt.t("ui.field.swap") if int(drop_hover.swap) >= 0 else Txt.t("ui.field.pos", {"n": "%.2f" % float(drop_hover.pos)}), mark + Vector2(0, 16), 10, GOLD)
	# vẽ theo độ sâu; người đang kéo: bóng mờ ở chỗ cũ, thân thật vẽ sau cùng (đè lên mọi người)
	var items: Array = []
	for u in f:
		if u.id == drag_id:
			items.append([float(u.row), u, true])
			if _carry_in:
				items.append([INF, u, false])
		else:
			items.append([_depth_at(_vis_of(u).p.y), u, false])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		var u = it[1]
		var d: float = it[0]
		if it[2]:
			_rig_ghost = true
			draw_unit_body(u, xp(u.pos), gy(d), sc(d), haze(d, Color(1, 1, 1, 0.3)))
			_rig_ghost = false
			continue
		var st := _vis_of(u)
		var a: float = float(st.a) * summon_fx.reveal(u.id)
		if a <= 0.0:
			continue # chưa tới lượt triệu hồi
		var merge_tgt: bool = drop_hover.get("mode", "") == "merge" and int(drop_hover.get("id", -1)) == u.id
		var mcol := _merge_col(u, drag_id) if merge_tgt else Color.TRANSPARENT
		if merge_tgt: # trận pháp hợp thành: nửa sau vòng + cột sáng sau lưng
			_draw_merge_aura(u, st.p, _vis_scale(st), mcol, false)
		var why: String = aim.get(u.id, "") # vì sao người này chưa dùng được viên đan
		if not aim.is_empty() and why == "":
			_draw_drop_mark(st.p, _vis_scale(st) * (1.35 if u.id == aim_hover else 1.0))
		_draw_unit_prep(u, a * (0.4 if why != "" else 1.0), game.sel == u.id and not merge_tgt and aim.is_empty())
		if why != "" or u.id == aim_hover and not aim.is_empty(): # người dùng được đã có vòng sáng, chỉ ghi chữ cho người đang xem
			ctext(why if why != "" else Txt.t("ui.aim.ok"), st.p + Vector2(0, 16), 11, Color("f0b9ad") if why != "" else GOLD)
		if merge_tgt: # linh khí nửa trước + vành trước, đè lên chân
			_draw_merge_aura(u, st.p, _vis_scale(st), mcol, true)
	# Vẽ sau nhân vật để vùng bấm trùng với badge đang thấy.
	if not dragging and aim.is_empty():
		for it in items:
			var u = it[1]
			if Game.bottleneck(u) and summon_fx.reveal(u.id) >= 1.0:
				_draw_realm_badge(u, _vis_of(u).p.x, _vis_of(u).p.y - _vis_of(u).lift - 94 * _vis_scale(_vis_of(u)) - 27.0)
	# bảng xem trước của người sắp hợp
	if dragging and drag_id >= 0:
		if drop_hover.get("mode", "") == "merge":
			var t = game.get_unit(int(drop_hover.id))
			if t != null:
				var mp: Dictionary = game.merge_preview(t.id, drag_id)
				_draw_merge_preview(t, Game.merge_preview_lines(mp), false, int(mp.get("realm_to", 0)) > int(mp.get("realm_from", 0)))
		elif drop_hover.get("mode", "") == "blocked":
			var bt = game.get_unit(int(drop_hover.id))
			if bt != null:
				_draw_merge_preview(bt, [game.merge_block_reason(bt.id, drag_id)], true)


## Viền sáng quanh đệ tử sắp được hợp khi đang kéo: vàng = cùng môn (thừa kế bị động), lam = khác môn (cộng tu vi, học bị động kế thừa: chỉ hiệu ứng).
const MERGE_SAME_COL := Color(1.0, 0.82, 0.3)
const MERGE_CROSS_COL := Color(0.45, 0.78, 1.0)


const MERGE_MOTES := 16


func _merge_col(u, drag_id: int) -> Color:
	var du = game.get_unit(drag_id)
	return MERGE_SAME_COL if du != null and du.sect == u.sect else MERGE_CROSS_COL


## Trận pháp hợp thành dưới chân người nhận: elip sáng + vành vạch xoay + sóng co vào tâm, cột sáng mờ sau lưng,
## linh khí từ ngoài xoáy vào thân (ý "hút" người được kéo vào). Gọi hai lần quanh sprite như _draw_sel_aura:
## front = false vẽ cột sáng, vòng và hạt nửa sau; front = true vẽ hạt nửa trước. Chỉ hình ảnh.
func _draw_merge_aura(u, c: Vector2, s: float, col: Color, front: bool) -> void:
	var hi := col.lerp(Color(1, 1, 1), 0.55)
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	var rx := 34.0 * s
	var ry_k := 0.32
	var o := c + _shake_off
	if not front:
		# cột sáng: thang mờ dần lên trên, hẹp dần
		var hgt := 118.0 * s
		var wb := rx * 0.95
		var wt := rx * 0.45
		draw_polygon(PackedVector2Array([o + Vector2(-wb, 0), o + Vector2(wb, 0), o + Vector2(wt, -hgt), o + Vector2(-wt, -hgt)]),
			PackedColorArray([Color(col, 0.30 + 0.10 * pulse), Color(col, 0.30 + 0.10 * pulse), Color(col, 0.0), Color(col, 0.0)]))
		draw_polygon(PackedVector2Array([o + Vector2(-wb * 0.4, 0), o + Vector2(wb * 0.4, 0), o + Vector2(wt * 0.3, -hgt * 0.8), o + Vector2(-wt * 0.3, -hgt * 0.8)]),
			PackedColorArray([Color(hi, 0.35), Color(hi, 0.35), Color(hi, 0.0), Color(hi, 0.0)]))
		_xf(o, 0.0, Vector2(1.0, ry_k))
		draw_circle(Vector2.ZERO, rx * 1.25, Color(col, 0.16 + 0.06 * pulse)) # mặt trận
		# vành ngoài: quầng dày → mảnh
		for k in 3:
			var w: float = [12.0, 6.0, 2.5][k] * s
			var al: float = [0.22, 0.4, 1.0][k] * (0.75 + 0.25 * pulse)
			draw_arc(Vector2.ZERO, rx * 1.25, 0, TAU, 56, Color(col if k < 2 else hi, al), w, true)
		# vành trong: 8 vạch xoay ngược chiều vành ngoài
		var rot := clock * 1.4
		for i in 8:
			var a0 := rot + float(i) * TAU / 8.0
			draw_arc(Vector2.ZERO, rx * 0.8, a0, a0 + TAU / 8.0 * 0.55, 8, Color(hi, 0.9), 2.5 * s, true)
		var rot2 := -clock * 0.9
		for i in 12:
			var a1 := rot2 + float(i) * TAU / 12.0
			var p0 := Vector2(cos(a1), sin(a1))
			draw_line(p0 * rx * 0.98, p0 * rx * 1.12, Color(hi, 0.8), 2.0 * s, true)
		# sóng co vào tâm, lặp mỗi 0,9 s
		var wv := fposmod(clock / 0.9, 1.0)
		draw_arc(Vector2.ZERO, rx * (1.7 - 1.0 * wv), 0, TAU, 56, Color(hi, 0.75 * wv * (1.0 - wv) * 4.0 * 0.6), 2.5 * s, true)
		_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	# linh khí xoáy vào: từ vành ngoài cuộn vào tâm rồi bốc lên ngực
	for i in MERGE_MOTES:
		var ph := fposmod(clock / 1.3 + float(i) / MERGE_MOTES, 1.0)
		var ang := float(i) * 2.39996 + float(u.id) + ph * 2.2 # xoáy theo pha
		if (sin(ang) > 0.0) != front:
			continue
		var rr := rx * 1.6 * (1.0 - ph)
		var p := o + Vector2(cos(ang) * rr, sin(ang) * rr * ry_k - ph * ph * 60.0 * s)
		var fade := sin(ph * PI)
		var r := (2.2 + 1.6 * ph) * s
		draw_circle(p, r * 2.4, Color(col, 0.45 * fade))
		draw_circle(p, r, Color(hi, fade))


func _lunge(t: float, dir: float, amt: float) -> float:
	if t <= 0.0:
		return 0.0
	var p := 1.0 - t / 0.28
	return sin(p * PI) * amt * dir


## Chống rối hình khi nhiều hiệu ứng bị động cùng nổ (chỉ hiển thị, không đụng luật):
## (A) FX_CAP — mỗi loại vfx chỉ vẽ tối đa N cái cùng lúc; cái vượt trần được đánh dấu v.hid ngay lần đầu thấy và bỏ hẳn
##     (không hiện giữa chừng khi cái cũ tan); các hàm _xx_update bỏ qua v.hid.
## (B) đếm số lần kích hoạt bị động đang diễn (vfx thuộc FX_BURST, không tính cái bị trần A bỏ, không tính dấu
##     thường trực); quá FX_DIM_N thì giảm sáng chung
##     √(FX_DIM_N / n), sàn FX_DIM_MIN — tránh cộng sáng cháy trắng.
## (C) đang trình diễn tuyệt kĩ (_tk_cur) thì nhân thêm FX_TK_K để chiêu nổi lên trên.
## Hệ số chung đặt vào biến shader toàn cục vk_fx_k (project.godot [shader_globals]); đổi mượt FX_DIM_RATE/giây.
const FX_CAP := {"chuong_tam_loi": 2, "tru_tien": 2, "tru_tien_cut": 3, "bao_khi": 2, "phuc_ma": 3, "ho_phap": 3}
static var FX_GUARD := true # tắt = hành vi cũ (chụp so sánh trước/sau)
const FX_DIM_N := 3
const FX_DIM_MIN := 0.4
const FX_TK_K := 0.3
const FX_LAYER_A := 0.6 # độ đục tối thiểu của lớp shader hiệu ứng (_atk_sh/_tk_sh) khi hình dày — để thấy đệ tử và yêu
const FX_TK_LAYER_A := 0.69
const FX_DIM_RATE := 5.0
const FX_BURST := ["long_tuong", "phuc_ma", "lang_ba", "tru_tien", "tru_tien_cut", "chuong_tam_loi", "dich_can", "loi_nguc", "bao_khi", "ho_phap"]
var _fx_k := 1.0
var _fx_clk := 0.0


func _fx_mark() -> void:
	if battle == null or not FX_GUARD:
		return
	var n := {}
	for v in battle.vfx:
		if not FX_CAP.has(v.kind):
			continue
		if not v.has("hid"):
			v["hid"] = int(n.get(v.kind, 0)) >= int(FX_CAP[v.kind])
		if not v.hid:
			n[v.kind] = int(n.get(v.kind, 0)) + 1


func _fx_dim() -> void:
	var want := 1.0
	if battle != null:
		var n := 0
		for v in battle.vfx:
			if v.kind in FX_BURST and not v.get("hid", false):
				n += 1
		if n > FX_DIM_N:
			want = maxf(FX_DIM_MIN, sqrt(float(FX_DIM_N) / float(n)))
		if _tk_cur != null:
			want *= FX_TK_K
	var dt := clampf(clock - _fx_clk, 0.0, 0.1)
	_fx_clk = clock
	_fx_k = move_toward(_fx_k, want, dt * FX_DIM_RATE) if battle != null and FX_GUARD else 1.0
	RenderingServer.global_shader_parameter_set("vk_fx_k", _fx_k)
	var ka := FX_LAYER_A + (1.0 - FX_LAYER_A) * _fx_k if FX_GUARD else 1.0
	_atk_sh.modulate.a = ka
	_tk_sh.modulate.a = minf(ka, FX_TK_LAYER_A) if FX_GUARD and _tk_cur != null else ka


func _draw_battle() -> void:
	_school_count = 0
	for node in _school_pool:
		node.visible = false
	_arrays.begin()
	if not battle.lightning.is_empty():
		var mark: Dictionary = battle.lightning
		var origin := Vector2(xp(mark.pos),gy(mark.row))
		_xf(origin,0,Vector2(xp(1)-xp(0),gy(1)-gy(0)))
		draw_circle(Vector2.ZERO,1.2,Color(0.65,0.25,1,0.22))
		draw_arc(Vector2.ZERO,1.2,0,TAU,64,Color("#efbaff"),0.04,true)
		_xf(Vector2.ZERO,0,Vector2.ONE)
		ctext(Txt.t("fx.sky_thunder"),origin-Vector2(0,70),14,Color("#f3bcff"))
	_enemy_bars.clear()
	_num_bar.clear()
	_enemy_labels.clear()
	_fx_mark()
	_fx_dim()
	_chem_update()
	_dc_update()
	_lt_update()
	_pm_update()
	_lv_update()
	_vh_update()
	_ln_update()
	_bk_update()
	_hpk_update()
	_hong_chan_update()
	_tt_update()
	_ct_update()
	_lmc_update()
	_ltp_update()
	_tld_update()
	_tm_update()
	_tc_update()
	_ncm_update()
	_bt_update()
	_tam_update()
	_yeu.update()
	var alpha := clampf(acc / 0.1, 0.0, 1.0)
	# Sát thương cận chiến và hiệu ứng dùng vị trí ở bước vừa xử lý.
	if battle.n == claw_tick:
		alpha = 1.0
	_alpha = alpha
	var scenes := _tk_scenes()
	var dim := 0.0
	for sc_ in scenes:
		dim = maxf(dim, float(sc_.dim))
	dim = maxf(dim, _boss_dim()) # boss sắp ra / đang vào sân: trời tối dần
	if dim > 0.01: # tuyệt kĩ tối sân (Ngự Lôi tụ mây)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.06, dim))
		_xf(Vector2.ZERO)
	# vẽ theo độ sâu (xa → gần) để có chiều sâu
	for v in battle.vfx: # trận đồ dưới chân nhân vật
		if v.has("tran") and v.has("rt"):
			_draw_tran(v)
	for sc_ in scenes:
		sc_.draw_pass(self, "floor")
	_hn_draw() # Nhân Thú Hợp Nhất: bóng linh hồ sau lưng
	_kh_draw() # Thiên Ti Khiên Hồn: tơ dưới lớp nhân vật
	_bt_floor() # Bạo Liệt Khôi: đất nứt dưới chân
	_arrays.floor_pass(self)
	_yeu.draw_floor(self) # Huyết Trảo quầng đỏ, Địa Chấn đất nứt + đá nhô (Huyet-Trao-v3 / Dia-Chan-v3, yeu_fx.gd)
	EliteFx.draw_floor(self) # vết báo Ảnh Báo, đất nứt Chu Mẫu, trận U Minh Lộc
	_xf(Vector2.ZERO)
	var items: Array = []
	for u in battle.units:
		items.append([float(u.row), 0, u])
	for pet in battle.companions:
		if pet.alive and (pet.owner.alive or pet.has("beast")):
			items.append([float(pet.row),4,pet])
	for e in battle.enemies:
		if not e.alive and e.death_t <= 0.0:
			continue
		items.append([_enemy_depth(e, alpha), 1, e])
	# tuyệt kĩ vẽ tay (TK2): back ngay trước người cùng hàng, front ngay sau; tia kéo giãn (link) vẽ trên cùng
	var tops: Array = []
	for pa in skill_vfx.paint_items():
		if pa.link:
			tops.append(pa)
		elif pa.layer == "back":
			items.append([skill_vfx.paint_row(pa, alpha), -1.0 + 0.01 * float(pa.z), pa])
		else:
			items.append([skill_vfx.paint_row(pa, alpha), 2.0 + 0.01 * float(pa.z), pa])
	for sc_ in scenes: # lớp cảnh xếp theo độ sâu (kiếm Lưu Tinh cắm đất)
		for m in sc_.mid_items():
			items.append([m[0], 3.0, [sc_, m[1]]])
	items.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for it in items:
		if it[1] == 0:
			_draw_battle_unit(it[2], alpha)
		elif it[1] == 4:
			_draw_companion(it[2])
		elif it[1] == 1:
			_draw_enemy(it[2], alpha)
		elif it[1] is float and it[1] == 3.0:
			it[2][0].draw_mid(self, it[2][1])
		else:
			skill_vfx.draw_paint(it[2], alpha)
	for pa in tops:
		skill_vfx.draw_paint(pa, alpha)
	for v in battle.vfx:
		_draw_vfx(v)
	_phan_chan_update()
	_arrays.top_pass(self)
	_kn_draw() # Bạo Liệt Khôi: cầu lửa
	_bt_rocks() # Bạo Liệt Khôi: đá văng
	_tm_draw() # Thế Mệnh Khôi: rối nhỏ bên vai
	_pl_stacks() # Phệ Linh: số tầng
	_ct_stacks() # Chưởng Tâm Lôi v3: "Lôi ấn ×N" trên thanh máu Lôi tu
	_yeu.draw_rubble(self) # đá văng Tự Bạo / Địa Chấn (kĩ năng yêu thú, yeu_fx.gd)
	for sc_ in scenes:
		sc_.draw_pass(self, "top")
	_xf(Vector2.ZERO)
	_draw_sparks()


var _text_boxes: Array[Rect2] = []


# Dùng chung cho số sát thương, hồi máu và chữ trạng thái. p là chân chữ.
var _text_top := 0.0 # mép trên phần sân nhìn thấy (toạ độ vẽ chữ)


## Chỗ trống gần p nhất cho khung chữ: lên từng tầng, hết chỗ phía trên thì sang cột bên cạnh. Trả độ lệch so với p.
## rise = quãng chữ còn bay lên (chừa sẵn để không trôi khỏi mép trên).
func _free_offset(p: Vector2, size: Vector2, rise := 0.0) -> Vector2:
	var home := Rect2(p - Vector2(size.x * 0.5, size.y - 3), size)
	var off := Vector2.ZERO
	for col in [0, 1, -1, 2, -2, 3, -3]:
		for lane in 6:
			off = Vector2(col * (size.x + 2.0), -lane * size.y)
			var box := Rect2(home.position + off, size)
			if lane > 0 and box.position.y - rise < _text_top:
				break
			if col != 0 and (box.position.x < 0.0 or box.end.x > W):
				break
			if not _text_blocked(box):
				return off
	return Vector2(0.0, -minf(size.y * 5.0, maxf(0.0, home.position.y - rise - _text_top))) # kín chỗ: đành chồng


func _text_blocked(box: Rect2, from := 0) -> bool:
	for i in range(from, _text_boxes.size()):
		if _text_boxes[i].intersects(box):
			return true
	return false


func _place_text(p: Vector2, size: Vector2) -> Vector2:
	p += _free_offset(p, size)
	_text_boxes.append(Rect2(p - Vector2(size.x * 0.5, size.y - 3), size))
	return p


## Như _place_text cho chữ nổi f, nhưng giữ chỗ đã chọn qua các khung (mọi số bay cùng tốc độ) — số cũ tắt thì số
## còn lại không tụt xuống. Chỉ tìm chỗ mới khi bị số khác đè; thanh máu chỉ tránh lúc mới hiện.
func _place_fx(f: Dictionary, p: Vector2, size: Vector2, bars: int) -> Vector2:
	var box := Rect2(p - Vector2(size.x * 0.5, size.y - 3), size)
	if not f.has("off") or _text_blocked(Rect2(box.position + Vector2(f.off), size), bars):
		f.off = _free_offset(p, size, 52.0 * minf(float(f.life), 0.5))
	box.position += Vector2(f.off)
	_text_boxes.append(box)
	# đổi chỗ thì trượt sang (~0,1 giây), không nhảy
	f.shown = Vector2(f.get("shown", f.off)).lerp(f.off, 1.0 - exp(-get_process_delta_time() * 20.0))
	return p + Vector2(f.shown)


## Số của một mục tiêu (add_num): dính vào thanh máu của nó và đi theo nó. Yêu: cuối thanh máu, cùng hàng (bầy đông thì thanh máu
## xếp tầng nên số cũng thành hàng); đệ tử: trên thanh máu. Bị thanh máu / số khác che thì dùng chỗ kia, cả hai đều vướng thì về
## chỗ chính. Mục tiêu gục: số đứng lại chỗ cuối, bay nhẹ lên và tắt nhanh, không chiếm chỗ. Trả chân chữ như _place_fx.
const NUM_RISE := 8.0
const NUM_DEAD_LIFE := 0.5


func _place_num(f: Dictionary, size: Vector2, fallback: Vector2) -> Vector2:
	var live: bool = _num_bar.has(_rkey(f.key))
	var bar: Rect2 = _num_bar.get(_rkey(f.key), f.get("bar", Rect2(fallback - Vector2(26, 0), Vector2(52, 4))))
	f.bar = bar
	if not live:
		f.life = minf(f.life, NUM_DEAD_LIFE)
	var c := bar.get_center()
	var mark := 13.0 if float(f.key.get("nc_t", 0.0)) > 0.0 else 0.0 # chừa dấu giảm công ở cuối thanh máu
	var spots := [Vector2(bar.end.x + 6.0 + mark, c.y - size.y * 0.5), Vector2(c.x - size.x * 0.5, bar.position.y - 3.0 - size.y)]
	if f.key.is_unit:
		spots.reverse()
	var pick: int = f.get("spot", 0)
	if live and _num_blocked(Rect2(spots[pick], size), bar):
		pick = 1 if pick == 0 and not _num_blocked(Rect2(spots[1], size), bar) else 0
	f.spot = pick
	var at := Rect2(spots[pick], size)
	if live:
		_text_boxes.append(at)
	var off: Vector2 = at.position - c # trượt theo độ lệch so với thanh máu: mục tiêu chạy thì số dính theo ngay
	f.shown = Vector2(f.get("shown", off)).lerp(off, 1.0 - exp(-get_process_delta_time() * 20.0))
	var rise := 0.0 if live else NUM_RISE * (1.0 - clampf(f.life / NUM_DEAD_LIFE, 0.0, 1.0))
	return c + Vector2(f.shown) + Vector2(size.x * 0.5, size.y - 3.0 - rise)


## Chỗ đặt số có ra ngoài sân, đè số khác hoặc đè thanh máu của con khác không (own = thanh máu của chính mục tiêu).
## Cho phép chờm vài px theo chiều dọc: các hàng thanh máu xếp sát nhau.
func _num_blocked(box: Rect2, own: Rect2) -> bool:
	if box.position.x < 0.0 or box.end.x > W or box.position.y < _text_top:
		return true
	var core := box.grow_individual(0, -5, 0, -5)
	return _text_boxes.any(func(o): return o.intersects(core) and not o.encloses(own))


func _draw_combat_ui() -> void:
	_tk_ui.draw_set_transform(_shake_off, 0.0, Vector2.ONE)
	_draw_enemy_labels()
	_text_boxes.assign(_enemy_bars)
	if _hl != null:
		_text_boxes.append(_hl_name_rect())
	var bars := _text_boxes.size()
	var clip := get_parent_control()
	_text_top = ((get_global_transform() * _cam).affine_inverse() * clip.get_global_rect().position).y if clip != null else 0.0
	for f in battle.fx:
		var r: float = float(f.get("row", 1.0))
		var on_u: bool = f.get("on_unit", false)
		var p := Vector2(xp(f.pos) + f.jx, (gy(r) - 96 * sc(r) if on_u else gy(r) - 64 * sc(r)) + f.dy)
		var color := Color(f.col, clampf(f.life * 1.6, 0.0, 1.0))
		if f.get("skill", false): # tên chiêu nổi (passive_fx.callout / Actives._callout): không vẽ —
			continue # bị động không hiện tên; tên tuyệt kĩ chỉ hiện lúc phóng tới người ra chiêu (_draw_hl_name)
		if f.get("hide", false): # số quá nhỏ (Battle.num_hidden): cộng dồn ẩn tới khi đủ ngưỡng
			continue
		if _uses_damage_font(f.text):
			var size := int(DAMAGE_SIZE.get(f.get("kind", ""), 22))
			var width := DAMAGE_FONT.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var box := Vector2(width * 1.22 + 5, size + 2)
			if f.has("kind"):
				if f.kind == "hurt":
					color = Color(HURT_COL, color.a)
				p = _place_num(f, box, p)
			else:
				p = _place_fx(f, p, box, bars)
			_draw_damage_number(f.text, p, color, float(f.life), size)
		else:
			var size := 16 if f.big else 13
			p = _place_fx(f, p, font().get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size), bars)
			_tk_ui.draw_string_outline(font(), p - Vector2(140,0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 280, size, 4, Color(0,0,0,color.a))
			_tk_ui.draw_string(font(), p - Vector2(140,0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 280, size, color)


func _draw_companion(p) -> void:
	var foot_pos := Vector2(xp(p.pos), gy(p.row))
	var role := String(p.get("role", ""))
	var tank := role == "guard"
	var powered: bool = p.owner.sect == "khoi" and battle.puppet_bonus("atk") > 0
	var height := (88.0 if tank else (62.0 if role == "bomber" else 50.0 if role == "archer" else 49.0)) * sc(p.row)
	var tint := Color("83ffd5") if p.fox or p.has("beast") else Color("ffd284")
	var phase := float(battle.t) + acc
	var strike := phase - float(p.get("strike", -100.0))
	if p.has("beast"):
		var e = p.beast
		height = float(VK.ENEMY[e.type].size) * sc(p.row)
		_sq = Vector2(-1, 1)
		sprite(VK.enemy_tex(e.type), foot_pos, height, Color("aaffdc"), tint, 1.6, p.ord * 0.31, "strike" if strike < 0.3 else "walk", strike if strike < 0.3 else phase)
		_sq = Vector2.ONE
		ctext(Txt.t("fx.pact", {"n": ceili(p.until - battle.t)}), foot_pos + Vector2(0, 15), 11, tint)
	else:
		var path := "res://assets/characters/linh_ho.png" if p.fox else "res://assets/characters/moc_ngau.png"
		match role:
			"guard": path = "res://assets/characters/thiet_giap_ve.png"
			"bomber": path = "res://assets/characters/moc_ngau.png"
			"archer": path = "res://assets/characters/lien_no_khoi.png"
		var texture := VK.tex(path)
		var width := height * texture.get_width() / float(texture.get_height())
		var bob := (0.65 if tank else 1.6) * sin(phase * 5 + p.ord)
		var fuse: float = phase - (float(p.until) - float(p.get("duration", 0.0)))
		var blink := 0.5 + 0.5 * sin(fuse * (9.0 + 7.0 * fuse)) if role == "bomber" else 0.0
		var impulse := sin(PI * strike / 0.3) if strike >= 0.0 and strike < 0.3 else 0.0
		var offset := -4.0 if role == "archer" else (8.0 if tank else 5.0)
		var anchor := foot_pos + Vector2(offset * impulse, bob)
		draw_texture_rect(texture, Rect2(anchor - Vector2(width * 0.5, height), Vector2(width, height)), false, Color.WHITE.lerp(Color(1.0, 0.5, 0.36), blink))
		if blink > 0.0: # lõi rối nổ chớp đỏ nhanh dần
			var core := anchor - Vector2(0, height * 0.42)
			draw_circle(core, 9.0 + 7.0 * blink, Color(1.0, 0.3, 0.08, 0.32 * blink))
			draw_circle(core, 4.0 + 2.0 * blink, Color(1.0, 0.86, 0.5, 0.85 * blink))
	if powered or p.has("beast"):
		_xf(foot_pos, 0.0, Vector2(1, 0.38))
		for i in 3:
			var a := phase * 2 + i * TAU / 3
			draw_arc(Vector2.ZERO, height * 0.43, a, a + 1.72, 18, Color("69ffde"), 2, true)
		_xf(Vector2.ZERO)
	draw_rect(Rect2(foot_pos + Vector2(-15,2),Vector2(30,4)),Color("#241e1e"))
	draw_rect(Rect2(foot_pos + Vector2(-14,3),Vector2(28*p.hp/p.max_hp,2)),tint)
	if p.has("role"):
		draw_rect(Rect2(foot_pos + Vector2(-14,6), Vector2(28 * clampf((p.until - battle.t) / p.duration, 0, 1), 1.5)), Color("4ceae3"))


## x: đồng hồ bước theo quãng đường, y: thời điểm di chuyển cuối cùng.
func _tick_unit_stride(u, dt: float) -> void:
	if not u.alive or dt <= 0.0:
		return
	var delta := Vector2(u.pos - u.prev_pos, u.row - u.prev_row)
	var rate := minf(delta.length() / (Battle.DT * VK.UNIT_SPEED), 1.25)
	if rate < 0.04:
		return
	var step: Vector2 = _unit_stride.get(u.ord, Vector2.ZERO)
	if _vt() - step.y > 0.1:
		step.x = 0.0
	_unit_stride[u.ord] = Vector2(step.x + dt * rate, _vt())


func _draw_battle_unit(u, alpha := 1.0) -> void:
	if not u.alive:
		return # bị hạ: biến mất hẳn (cả bóng, vòng màu, thanh máu); hiệu ứng unit_die đã phát lúc gục
	# nội suy giữa hai bước mô phỏng: đệ tử giờ chạy trên sân
	if battle.n == claw_tick and battle.over == "":
		alpha = clampf(acc / Battle.DT, 0.0, 1.0)
	var pl := _tk_place(u, Vector2(lerpf(float(u.get("prev_pos", u.pos)), float(u.pos), alpha), lerpf(float(u.get("prev_row", u.row)), float(u.row), alpha)))
	var d: float = pl.y
	var s := sc(d)
	var g := gy(d)
	var a := 1.0 if u.alive else 0.35
	var base_x := xp(pl.x)
	var lk := _tk_look(u) # tuyệt kĩ: tư thế thi triển, nén, ngả, nhún, bóng lướt
	var melee: bool = u.sect == "the" or u.sect == "kiem"
	var st := _rst(u)
	var rs: float = REALM_SCALE[clampi(int(u.u.realm), 0, 3)]
	var body := 88.0 * s * rs
	var chem := _chem_strike(u) # Kiếm tu đánh thường: [tuổi nhát chém, độ lao] (demo Chem-Ngang-v4)
	var tam := _tam_strike(u) # Thể/Lôi/Đan đánh thường: [tuổi đòn, độ lao] (demo Tam-Tu-Thuong)
	var lunge: float = 0.25 * body * float(chem[1]) if u.sect == "kiem" else (float(TAM[u.sect][2]) / 320.0 * body * float(tam[1]) if TAM.has(u.sect) else _lunge(u.atk_t, 1.0, 18.0 if melee else -5.0))
	var cx := base_x + lunge - _recoil(st) * s + float(lk.get("ox", 0.0))
	var by := g + (sin(clock * 2.4 + u.ord) * 1.5 if u.alive else 6.0)
	var qk: Vector2 = _yeu.unit_kick(base_x) # Địa Chấn: sóng nứt hất đệ tử (chỉ hình ảnh)
	cx += qk.x
	by += qk.y
	if lk.has("pose"):
		by -= float(lk.pose.hop) * 0.52 * s
	var dodge_p: float = 1.0 - st.dg / DODGE_T if st.dg > 0.0 else 1.0
	if st.dg > 0.0: # né: bóng mờ ở chỗ cũ, người lướt lùi ra sau rồi về
		sprite(unit_sprite(u.u), Vector2(cx, by), body, Color(0.75, 0.9, 1.0, 0.35 * (1.0 - dodge_p)), Color.TRANSPARENT, 0.0)
		cx -= sin(dodge_p * PI) * 16.0 * s
	var hp_track := Rect2(base_x - 26 * s, g - 98 * s * rs - 2, 52 * s, 5)
	_num_bar[_rkey(u)] = hp_track
	_hp_bar(self, hp_track, _disp_hp(u) / u.max_hp, st.gh, Color("#50d9a1"))
	_draw_tk_bar(u, hp_track.position.x, hp_track.end.y + 2, hp_track.size.x, a)
	EliteFx.unit_marks(self, u, hp_track, a)
	_ground_shadow(Vector2(cx, g - 5.5 * s * rs), 62.0 * s * rs, a)
	q_ring(u.u, Vector2(cx, g), s, a)
	if u.hp < u.max_hp * 0.3: # máu thấp: quầng đỏ nhịp tim dưới chân
		var pu := 0.5 + 0.5 * sin(clock * 6.0)
		foot(Vector2(cx, g), (56.0 + 8.0 * pu) * s, Color(1.0, 0.24, 0.16, 0.4 + 0.4 * pu))
	var picked: bool = game != null and game.sel == u.u.id
	if picked:
		_draw_sel_aura(u.u, Vector2(cx, g), s, a, false)
	var mod := Color(1, 1, 1, a)
	if not u.alive:
		mod = Color(0.5, 0.5, 0.5, 0.4)
	elif st.fl > FLASH_T * 0.5: # chớp trắng rất ngắn rồi nhuộm đỏ
		mod = Color(FLASH_MOD, a)
	elif st.ln > LEAN_T * 0.3:
		mod = Color(1.5, 0.6, 0.55, a)
	for gt in lk.get("ghost", []): # bóng lướt (Kháng Long)
		if float(gt[1]) > 0.01:
			sprite(unit_sprite(u.u), Vector2(cx + float(gt[0]), by), body, Color(VK.TONE[u.tone], float(gt[1])), Color.TRANSPARENT, 0.0)
	_sq = _squash(st)
	if float(lk.get("squash", 0.0)) != 0.0:
		var sq := float(lk.squash)
		_sq *= Vector2(1.0 + sq * 0.6, 1.0 - sq)
	_rot = -0.1 * sin((1.0 - st.ln / LEAN_T) * PI) if st.ln > 0.0 else 0.0 # ngả ra sau, xoay quanh chân
	_pose = lk.get("pose", {})
	var action := "idle"
	var at := -1.0
	var rg = _rig_of(u.u)
	if rg != null: # rối xương: nhịp đánh theo giờ sim (khớp lúc đòn trúng), bước theo đồng hồ bước; nghiêng/nén do rối tự làm
		var el := _vt() - float(u.get("attack_started", -1000.0))
		var ended: bool = battle.over != "" and acc >= Battle.DT # hết trận, giờ sim đứng: rối tự vung nốt đòn cuối
		if el >= 0.0 and el < rg.ATTACK_DUR and not ended:
			rg.atk_t = el
		if battle.over == "" and rg.act_i >= 0:
			rg.stop_act()
		var stp: Vector2 = _unit_stride.get(u.ord, Vector2(0.0, -1000.0))
		rg.walk_at = stp.x if _vt() - stp.y < 0.09 and not ended else -1.0
		by -= sin(clock * 2.4 + u.ord) * 1.5 # rối đã tự thở: bỏ nhấp nhô cả người, chân đứng yên trên đất
	elif _pose.is_empty() and VK.USE_CHIBI:
		var elapsed := _vt() - float(u.get("attack_started", -1000.0))
		var step: Vector2 = _unit_stride.get(u.ord, Vector2(0.0, -1000.0))
		var stopped := _vt() - step.y
		if elapsed >= 0.0 and elapsed < 0.4:
			action = "attack"
			at = elapsed
			var intent := smoothstep(0.0, 0.12, at) * (1.0 - smoothstep(0.15, 0.38, at))
			_rot += (0.075 if melee else 0.042) * intent
			_sq *= Vector2(1.0 + 0.025 * intent, 1.0 - 0.02 * intent)
		elif stopped < 0.09:
			action = "step"
			at = lerpf(step.x, snappedf(step.x, 0.30), smoothstep(0.0, 0.09, stopped))
			var stride := sin(TAU * at / 0.60)
			_rot += 0.032 * stride
			by -= body * 0.02 * stride * stride
	if _pose.is_empty() and rg == null and not VK.USE_CHIBI:
		if float(chem[0]) > 0.022 and float(chem[0]) < 0.33:
			_pose = _chem_pose(float(chem[1]))
		elif u.sect == "dan" and float(tam[0]) > 0.0 and float(tam[0]) < 0.38:
			_pose = _tam_pose()
	if not _pose.is_empty():
		_rot += float(_pose.lean) * float(_pose.k)
	draw_unit_body(u.u, cx, by, s, haze(d, _tran_lit(mod, Vector2(cx, by))))
	_pose = {}
	_sq = Vector2.ONE
	_rot = 0.0
	if st.sh > 0.0 and float(u.get("tk_sh_t", 0.0)) <= 0.0: # đang có vòm Minh Vương (pixelfx) thì không loé khiên lục giác
		_draw_shield_flash(Vector2(cx, by - body * 0.5), body, st)
	q_ring(u.u, Vector2(cx, g), s, a, true)
	if picked:
		_draw_sel_aura(u.u, Vector2(cx, g), s, a, true)
	if u.inv_t > 0.0:
		draw_arc(Vector2(cx, by - 44 * s), 44 * s + sin(clock * 12.0) * 2.0, 0, TAU, 40, Color(1, 0.84, 0.42), 3.0)


## Thời điểm trong sheet walk: dừng thì đứng ở khung 0, đang đi thì lệch pha theo e.ord để bầy yêu không bước đều tăm tắp.
func _walk_at(e) -> float:
	var t := float(_walk_t.get(e.ord, 0.0))
	return t + float(e.ord) * 0.29 if t > 0.0 else 0.0


func _enemy_moving(e) -> bool:
	return e.alive and e.stun_t <= 0.0 and absf(e.pos - e.prev_pos) > 0.0001


func _enemy_depth(e, alpha: float) -> float:
	return lerpf(e.prev_row, e.row, alpha) if e.alive else e.row


# ---------------- yêu xuất hiện (chỉ hình, không đụng sim) ----------------
## Yêu chạy vào từ ngoài mép phải màn hình, không cổng/khe nứt: SPAWN_RUN giây đầu thân vẽ lệch sang phải (xuất phát ngoài
## mép W) rồi chạy về chỗ thật ở pos 10 (ease-out); trong bầy con sau chờ thêm SPAWN_STAG giây ngoài màn theo thứ tự hàng
## (Battle.ROW_CYCLE) nên vào sân nối đuôi. Boss: trời tối dần BOSS_WARN giây trước, rung màn, băng tên nét bút.
## Mốc thời gian đọc e.born / e.born_row (battle.gd ghi lúc spawn, chỉ để vẽ).
const SPAWN_RUN := 0.45
const SPAWN_RUN_BOSS := 0.8
const SPAWN_STAG := 0.12
const BOSS_WARN := 1.4
const BOSS_ENTRY := 1.1
const BOSS_DIM := 0.5
const BOSS_BANNER_T := 2.6
const BOSS_SUB_COL := Color(0.86, 0.72, 1.0)
var _bb_name := ""
var _bb_sub := ""
var _bb_t := 0.0


func _vt() -> float:
	return float(battle.t) + acc


## Giây kể từ lúc yêu ra (sim); yêu không có "born" coi như đã ra lâu.
func _spawn_age(e) -> float:
	if battle == null or not e.has("born"):
		return 99.0
	return _vt() - float(e.born)


## Lệch ngang (px) lúc chạy vào sân: chờ ngoài mép phải (lệch nhịp trong bầy), rồi chạy về 0 trong SPAWN_RUN giây.
func _spawn_dx(e, sa: float, sz: float, cx: float) -> float:
	var stag := 0.0 if e.boss else SPAWN_STAG * float(maxi(0, Battle.ROW_CYCLE.find(int(roundf(float(e.born_row))))))
	var dur := SPAWN_RUN_BOSS if e.boss else SPAWN_RUN
	var k := clampf((sa - stag) / dur, 0.0, 1.0)
	if k >= 1.0:
		return 0.0
	return (maxf(0.0, W - cx) + sz * 0.6) * pow(1.0 - k, 2.0)


## Trời tối dần khi boss sắp ra, sáng lại sau khi vào sân xong (nền tối, nhân vật vẽ sau nên vẫn rõ).
func _boss_dim() -> float:
	if battle == null:
		return 0.0
	var vt := _vt()
	var d := 0.0
	for sp in battle.q:
		if float(sp.t) > vt + BOSS_WARN:
			break
		if VK.is_boss(sp.type):
			d = maxf(d, BOSS_DIM * clampf((vt - float(sp.t) + BOSS_WARN) / BOSS_WARN, 0.0, 1.0))
	for e in battle.enemies:
		if e.boss and e.has("born"):
			var ag := vt - float(e.born)
			if ag >= 0.0 and ag < BOSS_ENTRY + 0.8:
				d = maxf(d, BOSS_DIM * (1.0 - clampf((ag - BOSS_ENTRY) / 0.8, 0.0, 1.0)))
	return d


func _boss_intro(e) -> void:
	_bb_name = String(e.name).to_upper()
	_bb_sub = Txt.opt("name.boss_title." + String(e.type))
	_bb_t = BOSS_BANNER_T
	shake = maxf(shake, 1.0 if e.type == "huyen_quy" else 0.7)


## Băng tên boss kiểu nét bút mực (dùng CALLOUT_BRUSH): nét quét trái → phải, tên serif vàng ngà, danh hiệu tím.
## at = tâm băng trên lớp vẽ, k = tỉ lệ phóng của sân, vw = bề ngang được dùng.
func _draw_boss_banner(cv: CanvasItem, at: Vector2, k: float, vw: float) -> void:
	if _bb_t <= 0.0 or _bb_name == "":
		return
	var age := BOSS_BANNER_T - _bb_t
	var a := clampf(minf(age / 0.15, _bb_t / 0.45), 0.0, 1.0)
	var cf := callout_font()
	var fs := 34
	var tw: float = cf.get_string_size(_bb_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := tw + 190.0
	var bh := 104.0
	var z := k * minf(1.0, vw / (bw * k))
	cv.draw_set_transform(at, 0.0, Vector2(z, z))
	var c := Vector2.ZERO
	var wipe := clampf(age / 0.32, 0.0, 1.0)
	var ts: Vector2 = CALLOUT_BRUSH.get_size()
	cv.draw_texture_rect_region(CALLOUT_BRUSH, Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw * wipe, bh),
		Rect2(0, 0, ts.x * wipe, ts.y), Color(1, 1, 1, a))
	var ta := a * clampf((age - 0.14) / 0.2, 0.0, 1.0)
	var tx := lerpf(-10.0, 0.0, clampf((age - 0.14) / 0.2, 0.0, 1.0))
	var o := Vector2(c.x - 350 + tx, c.y + 8)
	cv.draw_string_outline(cf, o, _bb_name, HORIZONTAL_ALIGNMENT_CENTER, 700, fs, 4, Color(0.05, 0.02, 0.01, 0.7 * ta))
	cv.draw_string(cf, o, _bb_name, HORIZONTAL_ALIGNMENT_CENTER, 700, fs, Color(CALLOUT_TXT, ta))
	if _bb_sub != "":
		var sa := a * clampf((age - 0.3) / 0.25, 0.0, 1.0)
		var so := Vector2(c.x - 350, c.y + 32)
		cv.draw_string_outline(cf, so, "— " + _bb_sub + " —", HORIZONTAL_ALIGNMENT_CENTER, 700, 15, 4, Color(0.04, 0.02, 0.01, 0.8 * sa))
		cv.draw_string(cf, so, "— " + _bb_sub + " —", HORIZONTAL_ALIGNMENT_CENTER, 700, 15, Color(BOSS_SUB_COL, sa))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_enemy(e, alpha: float) -> void:
	var d = VK.ENEMY[e.type]
	# Đòn cào của con khác không được kéo con đang chạy tới cuối bước mô phỏng.
	if battle.n == claw_tick and battle.over == "" and _enemy_moving(e):
		alpha = clampf(acc / 0.1, 0.0, 1.0)
	var held_dead := _tk_dead.has(_rkey(e)) # gục vì tuyệt kĩ: vẽ như còn sống tới lúc đòn trúng trong cảnh
	var vis := bool(e.alive) or held_dead
	var sa := _spawn_age(e)
	var pl := _tk_place(e, Vector2(lerpf(e.prev_pos, e.pos, alpha) if e.alive else e.pos, _enemy_depth(e, alpha)))
	var pos: float = pl.x
	var depth: float = pl.y
	var s := sc(depth)
	var sz: float = float(d.size) * s
	var st := _rst(e)
	var face: float = -1.0 if e.boss else float(e.get("face", -1.0)) # hướng mặt: ảnh gốc nhìn trái, 1 = lật sang phải
	var air := YeuSkills.air_f(e, battle.n, alpha) if e.alive else -1.0 # Ảnh Báo đang bay: tiến độ 0..1
	if air >= 0.0: # bay thì nhìn theo hướng bay; đáp xong mới quay lại phía mục tiêu
		face = 1.0 if (e.leap_to as Vector2).x > (e.leap_from as Vector2).x else -1.0
	var cx := ex(pos) - _recoil(st) * s * face
	if not d.has("gait"):
		cx += _lunge(e.atk_t, face, 14.0)
	var by := gy(depth)
	var path := VK.enemy_tex(e.type)
	var kind := "walk"
	var at := _walk_at(e)
	var swipe := 0.0
	var bounce := 0.0
	var body_lift := 0.0
	if d.has("gait"):
		var elapsed := float(battle.t) + acc - float(e.get("bite_started", -1000.0))
		var attack: String = "scratch" if e.get("scratch", false) else d.get("attack", "bite")
		var clip := VK.anim(path, attack)
		if clip.is_empty() and attack == "scratch": # loài chưa có hình cào: dùng hình đòn chính
			attack = d.get("attack", "bite")
			clip = VK.anim(path, attack)
		var stride: Vector2 = _last_stride.get(e.ord, Vector2(-1.0, 0.0))
		var since_step := _vt() - stride.x
		var active: bool = e.alive and e.stun_t <= 0.0
		var striking: bool = active and not clip.is_empty() and elapsed < float(clip.n) / clip.fps
		# Hai lần đặt chân mỗi chu kỳ. Hãm về lần gần nhất trước khi vồ, không trộn hai hình.
		if air >= 0.0: # đang bay: giữ khung vươn vuốt
			kind = attack
			at = 0.5 * float(clip.n) / float(clip.fps) if not clip.is_empty() else 0.0
		elif active and since_step < 0.075 and (not striking or elapsed < 0.06):
			kind = d.gait
			var cycle := VK.anim(path, kind)
			if not cycle.is_empty():
				var half_step := 0.5 * float(cycle.n) / float(cycle.fps)
				at = lerpf(stride.y, snappedf(stride.y, half_step), smoothstep(0.0, 0.075, since_step))
				bounce = sin(PI * at / half_step)
				body_lift = sz * 0.025 * bounce * bounce
		elif striking:
			kind = attack
			at = maxf(0.0, elapsed)
			var phase := at * float(clip.fps) / float(clip.n)
			var reach := smoothstep(0.0, 0.42, phase) * (1.0 - smoothstep(0.42, 0.96, phase))
			cx += 14.0 * reach * face
			if attack == "scratch":
				swipe = smoothstep(0.0, 0.28, phase) * (1.0 - smoothstep(0.28, 0.78, phase))
				body_lift = sz * 0.065 * swipe
		else:
			kind = "idle"
			at = -1.0
	elif e.boss:
		at = _vt() - float(e.get("bite_started", -1000.0))
		if e.alive and e.stun_t <= 0.0 and at >= 0.0 and at < 0.4:
			kind = "strike"
		elif _enemy_moving(e):
			kind = "move"
			at = float(_walk_t.get(e.ord, 0.0))
		else:
			kind = "idle"
			at = -1.0
	var bp: Array = _yeu_pose(e) if e.alive and e.boss else [0.0, 0.0, 0.0, -1, 0.0] # Huyết Trảo lao, Lang Quang, Vĩ Phong lắc, Địa Chấn nhấc…
	if float(bp[3]) >= 0.0:
		kind = "strike"
		at = float(bp[3]) * 8.0 / 60.0
	var kb := sz / float(YeuFx.DEMO_W.get(String(e.type), 260.0)) # px sân / px demo Yêu Thú v3
	var bm: Dictionary = _boss_motion(e, kind, at, bp) if BOSS_SP.has(String(e.type)) and _boss_shader() != null else {}
	if not bm.is_empty():
		bp = [float(bp[0]) + float(bm.dx), float(bp[1]) + float(bm.lift), float(bp[2]) + float(bm.rot), bp[3], bp[4]]
	cx += float(bp[0]) * kb
	if e.alive and int(e.get("mom", -1)) >= 0: # nhện con trồi lên từ đất, không chạy vào từ mép
		sz *= lerpf(0.25, 1.0, smoothstep(0.0, 0.35, sa))
	elif e.alive:
		cx += _spawn_dx(e, sa, sz, cx) # chạy vào từ ngoài mép phải
	if _enemy_moving(e) and VK.anim(path, kind).is_empty():
		by -= absf(sin(clock * 7.0 + e.ord)) * 2.5
	var mod := Color.WHITE
	if not vis:
		var dp: float = e.death_t / 0.6
		mod = Color(1.6, 0.6, 0.5, dp)
		by += (1.0 - dp) * 12.0
		sz *= 0.8 + 0.2 * dp
	elif _tk_hp0.has(_rkey(e)): # trúng tuyệt kĩ nhưng cảnh chưa tới điểm trúng: chưa hiện choáng / chậm
		mod = Color.WHITE
	elif e.stun_t > 0.0:
		mod = Color(1.4, 1.3, 0.7)
	else:
		mod = _status_mod(e)
	mod = _tran_lit(mod, Vector2(cx, by))
	if st.fl > 0.0: # chớp trắng (cả lúc vừa bị hạ)
		mod = Color(FLASH_MOD, mod.a)
	_ground_shadow(Vector2(cx, by - 1), sz * (0.72 if air < 0.0 else 0.72 - 0.28 * sin(PI * air)), minf(mod.a, 1.0))
	foot(Vector2(cx, by - 2), sz * 0.62, Color(VK.TONE[e.tone], minf(mod.a, 1.0)))
	_sq = _squash(st)
	var lift: float = float(bp[1]) * kb + body_lift
	var by_lift := 0.0
	_rot = float(bp[2])
	if d.has("gait"):
		_rot += 0.04 * bounce - 0.22 * swipe
		_sq *= Vector2(1.0 + swipe * 0.09, 1.0 - swipe * 0.06)
	if not e.boss and float(d.size) >= 100.0: # tinh anh to: khung hình chừa 8% dưới chân, hạ thân cho chân chạm bóng
		by_lift = -0.045 * sz
		lift += by_lift
	var hop := 0.0
	if air >= 0.0: # Ảnh Báo bay theo cung: chồm lên rồi bổ xuống, bóng ở lại mặt đất
		hop = sin(PI * air) * 78.0 * s
		lift += hop
		_rot += 0.42 * cos(PI * air)
		_sq *= Vector2(1.10, 0.94)
	elif e.alive and int(e.get("leap", 3)) == 1: # thu mình
		_sq *= Vector2(1.12, 0.78)
	elif e.alive and (float(e.get("brood_c", 0.0)) > 0.0 or float(e.get("array_c", 0.0)) > 0.0): # gọi con / giậm móng
		var stomp := absf(sin(_vt() * PI * 3.0))
		_sq *= Vector2(1.0 + 0.05 * (1.0 - stomp), 0.95 + 0.07 * stomp)
		_rot += 0.05 * stomp
	if face > 0.0: # lật ngang: chỉ thân, thanh máu và nhãn vẽ riêng
		_sq.x = -_sq.x
		_rot = -_rot
	var howl = _ent_fx(e, "ho_hieu_lenh") if e.alive and e.boss else null
	if not bm.is_empty():
		if bm.walking:
			_boss_dust(Vector2(cx, by), kb, float(bm.stride), minf(mod.a, 1.0))
		_boss_sprite(e, bm, Vector2(cx, by - lift), sz, kb, haze(depth, mod))
	elif howl == null or _fx_f(howl) >= 53.0 or not _draw_howl(cx, by, sz, path, haze(depth, mod)):
		sprite(path, Vector2(cx, by - lift), sz, haze(depth, mod), REALM_RIM[0], SPRITE_RIM, float(e.get("ord", 0)) * 0.53,
			kind, at)
	_sq = Vector2.ONE
	_rot = 0.0
	if vis:
		var top_y := by - hop - by_lift - sz * (1.0 - _sprite_top(path)) # đỉnh thật của hình (bỏ khoảng trống trong khung)
		var height := 6.0 if e.boss else 4.0
		var track := Rect2(cx - sz * 0.3, top_y - height - 4, sz * 0.6, height)
		var bounds := track.grow_individual(9, 6, 8, 6)
		for lane in 5:
			var occupied := false
			for other in _enemy_bars:
				if bounds.intersects(other):
					occupied = true
					break
			if not occupied or track.position.y < 12:
				break
			track.position.y -= bounds.size.y
			bounds.position.y -= bounds.size.y
		_enemy_bars.append(bounds)
		_enemy_labels.append([e, track, st.gh])
		_num_bar[_rkey(e)] = track
		if e.alive and not _tk_hp0.has(_rkey(e)):
			if e.slow_t > 0.0:
				for side in [-1, 1]:
					var tip := Vector2(cx + side * sz * 0.23, by - 3)
					draw_colored_polygon(PackedVector2Array([tip - Vector2(4, 0), tip + Vector2(side * 3, -10), tip + Vector2(4, 0)]), Color("#85eaff"))
			if float(e.get("psn_t", 0.0)) > 0.0:
				for i in 3:
					var phase := fposmod(clock * 1.6 + i / 3.0, 1.0)
					draw_circle(Vector2(cx - sz * 0.27 + sin(i * 4.0) * 4, by - 6 - phase * 25), 2.5, Color(0.55, 1, 0.18, 1.0 - phase))


func _draw_enemy_labels() -> void:
	for entry in _enemy_labels:
		var e = entry[0]
		var track: Rect2 = entry[1]
		var cx := track.get_center().x
		var top_y := track.position.y
		_hp_bar(_tk_ui, track, _disp_hp(e) / e.max_hp, entry[2],
			Color("#ffb132") if e.boss else Color("#f0523f"), e.boss)
		if float(e.get("nc_t", 0.0)) > 0.0 and not _tk_hp0.has(_rkey(e)): # Giảm công và tốc đánh
			var p := Vector2(track.end.x + 12, track.get_center().y)
			_tk_ui.draw_circle(p, 6, Color("#352043"))
			_tk_ui.draw_line(p + Vector2(0,-4), p + Vector2(0,3), Color("#efbaff"), 2)
			_tk_ui.draw_polyline(PackedVector2Array([p + Vector2(-3,0), p + Vector2(0,3), p + Vector2(3,0)]), Color("#efbaff"), 2)
		if e.stun_t > 0.0 and e.alive and not _tk_hp0.has(_rkey(e)):
			for k in 3:
				var ang := clock * 5.0 + k * TAU / 3.0
				_tk_ui.draw_circle(Vector2(cx + cos(ang) * 14.0, top_y - 8 + sin(ang) * 4.0), 3.0, Color(1, 0.84, 0.42))


## ── Chuyển động boss (port output/Boss-Motion-v2.zip boss.gd + boss.gdshader) — chỉ hình ảnh ──
## Mỗi boss một SubViewport render đúng ô sheet đang cần (idle 4×4, move/strike 5×5, ảnh hú 1×1, Huyền Quy nghỉ dùng snap 2×2)
## qua shader boss_motion (bờm/đuôi/cổ lay theo vùng thân, effort khi ra đòn, vá mõm sói); rồi vẽ lại như sprite() để giữ thứ tự sâu.
## Đi: 24 khung mỗi bước, nhún + lắc thân, bụi chân. Đánh thường: khung strike theo thời gian so lúc
## trúng (đòn sim ghi lúc ra đòn, vệt trúng yeu_fx ở 0,1 s), hết đòn về đứng chờ. Chiêu: YeuFx.body_pose (bp[3] khung, bp[4] effort).
const BOSS_SP := {"lang_vuong": 0, "ho_vuong": 1, "huyen_quy": 2}
const BOSS_SHADER := "res://assets/fx/shader/boss_motion.gdshader"
const BOSS_SNAP := "res://assets/anim/huyen_quy_snap.png"
const BOSS_BOB := [10.0, 13.0, 3.0] # nhún khi bước (px demo)
const BOSS_SWAY := [0.042, 0.046, 0.018] # lắc thân khi bước (rad)
var _boss_vp := {} # _rkey(boss) → [SubViewport, Sprite2D, ShaderMaterial]
var _boss_sh: Shader = null


func _boss_shader() -> Shader:
	if _boss_sh == null and ResourceLoader.exists(BOSS_SHADER):
		var src: Shader = load(BOSS_SHADER)
		_boss_sh = Shader.new() # render vào nền trong suốt: tắt blend để màu không bị nhân alpha hai lần (như _d25_idle)
		_boss_sh.code = src.code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
	return _boss_sh


## {action idle|move|strike|hu, idx, effort, stride, walking, dx, lift, rot} theo trạng thái boss (thêm vào tư thế chiêu bp).
func _boss_motion(e, kind: String, at: float, bp: Array) -> Dictionary:
	var i: int = BOSS_SP[String(e.type)]
	var r := {"action": "idle", "idx": posmod(int(floor((clock + float(e.get("ord", 0)) * 0.53) * 8.0)), 16), "effort": float(bp[4]) if bp.size() > 4 else 0.0,
		"stride": 0.0, "walking": false, "dx": 0.0, "lift": 0.0, "rot": 0.0}
	var howl = _ent_fx(e, "ho_hieu_lenh") if e.alive else null
	var hu := YeuFx.u_of(howl) if howl != null else NAN
	if not is_nan(hu) and hu > -0.61 and hu < 1.01:
		r.action = "hu"
		r.idx = 0
	elif kind == "strike":
		r.action = "strike"
		if float(bp[3]) >= 0.0:
			r.idx = clampi(roundi(float(bp[3]) * 8.0), 0, 24)
		else:
			# Đòn thường: mở hàm đúng lúc vệt trúng xuất hiện, sau đó thu về.
			var phase := smoothstep(0.0, 0.055, at) + smoothstep(0.055, 0.12, at) + smoothstep(0.16, 0.4, at)
			r.idx = roundi(phase * 8.0)
			var impact := sin(PI * smoothstep(0.0, 0.32, at))
			r.rot = impact * (-0.022 if i == 2 else -0.046)
			r.effort = maxf(float(r.effort), impact)
	elif kind == "move":
		var gait := at * TAU / 0.4
		r.action = "move"
		r.idx = posmod(roundi(at * 60.0), 24)
		r.stride = gait
		r.walking = true
		r.lift = pow(sin(gait), 2.0) * BOSS_BOB[i]
		r.rot = sin(gait) * BOSS_SWAY[i]
	return r


## Ô sheet đang vẽ của boss qua shader (SubViewport riêng mỗi boss, render lại mỗi khung vẽ). Trả ViewportTexture.
func _boss_tex(e, tex: Texture2D, grid: int, idx: int, bm: Dictionary) -> Texture2D:
	var key := _rkey(e)
	var vb: Array = _boss_vp.get(key, [])
	if vb.is_empty():
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		var sp := Sprite2D.new()
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var mt := ShaderMaterial.new()
		mt.shader = _boss_shader()
		sp.material = mt
		vp.add_child(sp)
		add_child(vp)
		vb = [vp, sp, mt]
		_boss_vp[key] = vb
	var cs := Vector2(tex.get_width(), tex.get_height()) / float(grid)
	var m := minf(1.0, 512.0 / maxf(cs.x, cs.y))
	vb[0].size = Vector2i(ceili(cs.x * m), ceili(cs.y * m))
	var sp: Sprite2D = vb[1]
	sp.texture = tex
	sp.frame = 0
	sp.hframes = grid
	sp.vframes = grid
	sp.frame = clampi(idx, 0, grid * grid - 1)
	sp.scale = Vector2(m, m)
	var mt: ShaderMaterial = vb[2]
	mt.set_shader_parameter("walking", bm.walking)
	mt.set_shader_parameter("grid", float(grid))
	mt.set_shader_parameter("cell", Vector2(sp.frame % grid, sp.frame / grid))
	mt.set_shader_parameter("species", BOSS_SP[String(e.type)])
	mt.set_shader_parameter("phase", clock)
	mt.set_shader_parameter("effort", float(bm.effort))
	mt.set_shader_parameter("stride", float(bm.stride))
	vb[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	return vb[0].get_texture()


## Vẽ boss: foot = điểm chân (đã trừ nhấc), sz = cỡ ô sheet thường trên sân. Huyền Quy dùng 4 tư thế snap (ô 768×512, demo rộng 305
## so với 268 của ô thường, chân cao hơn đáy ô 0,14 / 0,10 ô thay vì 0,085). Xoay/nén quanh điểm chân như sprite().
func _boss_sprite(e, bm: Dictionary, foot: Vector2, sz: float, kb: float, mod: Color) -> void:
	var i: int = BOSS_SP[String(e.type)]
	var path := VK.enemy_tex(e.type)
	var tex: Texture2D = null
	var grid := 2
	var idx: int = bm.idx
	var w := sz
	var h := sz
	var bottom := foot.y
	if i == 2:
		# Hai sheet mới đã căn chân theo cùng một mốc với tư thế nghỉ.
		w = 305.0 * kb
		h = w * 512.0 / 768.0
		bottom = foot.y - 0.085 * sz + 0.14 * h
	if i == 2 and bm.action == "idle":
		tex = VK.tex(BOSS_SNAP)
		idx = 0
	elif bm.action == "hu":
		tex = VK.tex(HOWL_PATH)
		grid = 1
	else:
		var an: Dictionary = VK.anim(path, String(bm.action))
		if not an.is_empty():
			tex = an.tex
			grid = int(an.cols)
	if tex == null:
		sprite(path, foot, sz, mod, REALM_RIM[0], SPRITE_RIM, 0.0, "idle")
		return
	var t := _boss_tex(e, tex, grid, idx, bm)
	var c := Vector2(foot.x, bottom)
	var xf := _sq != Vector2.ONE or _rot != 0.0
	if xf:
		_xf(c, _rot, _sq)
		c = Vector2.ZERO
	var r := Rect2(c.x - w / 2.0, c.y - h, w, h)
	if SPRITE_RIM > 0.0 and mod.a > 0.05:
		var rim := Color(REALM_RIM[0], REALM_RIM[0].a * mod.a)
		for o in RIM_DIRS4:
			draw_texture_rect(t, Rect2(r.position + o * SPRITE_RIM, r.size), false, rim)
	draw_texture_rect(t, r, false, mod)
	if xf:
		_xf(Vector2.ZERO, 0.0, Vector2.ONE)


## Bụi chân khi boss bước (demo shadow): 14 hạt quanh chân, theo pha bước.
func _boss_dust(base: Vector2, kb: float, gait: float, a: float) -> void:
	var dust_count: int = [0, 7, 14][sfx.quality] if sfx != null else 14
	for j in dust_count:
		var f := fposmod(gait / PI + j * 0.137, 1.0)
		var q := base + Vector2((1.0 if j % 2 else -1.0) * 56.0 + f * 47.0, 2.0 - f * (9.0 + (j % 5) * 4.0)) * kb
		draw_circle(q, (2.0 + 4.0 * f) * kb, Color(0.81, 0.65, 0.43, 0.24 * sin(f * PI) * a))


## Tư thế thân boss khi dùng chiêu (YeuFx.body_pose, Boss-Motion-v2): Huyết Trảo, Huyết Lang Quang, Vĩ Phong Quét, Cửu Vĩ
## Hiệu Lệnh, Địa Chấn (cả lúc tụ lực s2_c), Huyền Giáp. [dx, nhấc, xoay, khung bite | −1, effort].
func _yeu_pose(e) -> Array:
	if String(e.get("s2", "")) == "dia_chan" and float(e.get("s2_c", 0.0)) > 0.0:
		return YeuFx.body_pose("dia_chan", -float(e.s2_c))
	if e.get("beam", false) and Battle.beam_busy(e):
		return YeuFx.body_pose("lang_beam", _beam_u(e))
	for kind in ["huyet_trao", "vi_phong", "dia_chan", "ho_hieu_lenh", "huyen_giap"]:
		var v = _ent_fx(e, kind)
		if v != null:
			return YeuFx.body_pose(kind, YeuFx.u_of(v))
	return [0.0, 0.0, 0.0, -1, 0.0]


## Phần trống phía trên hình trong khung sprite (0..1 theo chiều cao khung), đo một lần theo kênh alpha của khung
## đầu sheet idle (thiếu sheet thì ảnh tĩnh). Sheet đi/cắn cùng khung nên dùng chung. Không đọc được ảnh → 0 (mép khung).
var _top_cache := {}


func _sprite_top(path: String) -> float:
	if _top_cache.has(path):
		return _top_cache[path]
	var top := 0.0
	var anim: Dictionary = VK.anim(path, "idle")
	var t: Texture2D = anim.tex if not anim.is_empty() else VK.tex(path)
	var img: Image = t.get_image() if t != null else null
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		var h: int = img.get_height()
		if not anim.is_empty():
			img = img.get_region(Rect2i(0, 0, int(anim.w), int(anim.h)))
			h = int(anim.h)
		# dòng đầu tiên có điểm đủ đặc (alpha > 0,15): bỏ quầng mờ ở viền mà get_used_rect vẫn tính
		var w: int = img.get_width()
		for y in h:
			var hit := false
			for x in range(0, w, 2):
				if img.get_pixel(x, y).a > 0.15:
					hit = true
					break
			if hit:
				top = float(y) / h
				break
	_top_cache[path] = top
	return top


## Phần dưới cùng còn hình trong khung sprite (0..1, 1 = sát mép dưới), đo như _sprite_top nhưng quét từ dưới lên.
var _bot_cache := {}


func _sprite_bot(path: String) -> float:
	if _bot_cache.has(path):
		return _bot_cache[path]
	var bot := 1.0
	var anim: Dictionary = VK.anim(path, "idle")
	var t: Texture2D = anim.tex if not anim.is_empty() else VK.tex(path)
	var img: Image = t.get_image() if t != null else null
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		var h: int = img.get_height()
		if not anim.is_empty():
			img = img.get_region(Rect2i(0, 0, int(anim.w), int(anim.h)))
			h = int(anim.h)
		var w: int = img.get_width()
		for y in range(h - 1, -1, -1):
			var hit := false
			for x in range(0, w, 2):
				if img.get_pixel(x, y).a > 0.15:
					hit = true
					break
			if hit:
				bot = float(y + 1) / h
				break
	_bot_cache[path] = bot
	return bot


## ── Huyết Lang Quang (Lang Vương) ── khung bite theo pha (_beam_pose); lõi tụ + luồng phun vẽ ở yeu_fx.gd (Huyet-Lang-Quang-v5).
## Miệng sói trong khung bite (toạ độ trên khung 288 px, gốc trái-trên) theo khung 0..3; khung 2 lệch phải 4 px.
const LANG_JAW := [Vector2(61, 263), Vector2(67, 262), Vector2(47, 254), Vector2(60, 265)]


## Giây demo Boss-Motion (0 = lúc phun) của Huyết Lang Quang: tụ khí −1,4..0, phun 0..BEAM_HOLD.
## Cộng phần lẻ giữa hai bước mô phỏng cho mượt; boss bị choáng thì bộ đếm dừng nên không cộng.
func _beam_u(e) -> float:
	var part := 0.0 if float(e.stun_t) > 0.0 else clampf(acc, 0.0, Battle.DT)
	return part - float(e.beam_c) if float(e.beam_c) > 0.0 else Battle.BEAM_HOLD - float(e.beam_hold) + part


func _beam_pose(e) -> int:
	var idx: int = int(YeuFx.body_pose("lang_beam", _beam_u(e))[3])
	return idx if idx >= 0 else 3


## Toạ độ màn hình của miệng sói khi boss (tâm chân cx, by, cỡ sz) ở khung pose.
func _lang_mouth(cx: float, by: float, sz: float, pose: int) -> Vector2:
	var j: Vector2 = LANG_JAW[pose] / 384.0
	return Vector2(cx - sz * 0.5 + j.x * sz, by - sz + j.y * sz)


## ── Chiêu boss: hiệu ứng ở yeu_fx.gd (output/Yeu-Thu-v3); ở đây chỉ còn thân: dáng hú Hồ Vương (HOWL_PATH) khi Cửu Vĩ
## Hiệu Lệnh, tư thế lao/lắc/nhấc qua _yeu_pose. Hồ con do battle.gd thả ở cuối sân.
const HOWL_PATH := "res://assets/enemies_chibi/ho_vuong_hu.png"


## Khung demo (0 = lúc vfx bắt đầu) của một vfx chiêu boss.
func _fx_f(v) -> float:
	return (float(v.max) - float(v.life)) * 30.0


## vfx chiêu boss `kind` đang chạy gắn với yêu e (v.ent), hoặc null.
func _ent_fx(e, kind: String):
	if battle == null:
		return null
	for v in battle.vfx:
		if v.kind == kind and is_same(v.get("ent"), e):
			return v
	return null


## Vẽ Hồ Vương dáng hú (khung bao ảnh HOWL_PATH, cao bằng hình thật của boss, chân đặt đúng chân boss). false nếu thiếu ảnh.
var _howl_bb := Rect2()


func _draw_howl(cx: float, by: float, sz: float, path: String, mod: Color) -> bool:
	var tex: Texture2D = VK.tex(HOWL_PATH)
	if tex == null:
		return false
	if not _howl_bb.has_area():
		var img := tex.get_image()
		if img == null or img.is_empty():
			return false
		if img.is_compressed():
			img.decompress()
		_howl_bb = Rect2(img.get_used_rect())
	var top := _sprite_top(path)
	var bot := _sprite_bot(path)
	var h := sz * (bot - top)
	var w := h * _howl_bb.size.x / _howl_bb.size.y
	var bottom := by - sz * (1.0 - bot)
	draw_texture_rect_region(tex, Rect2(cx - w * 0.5, bottom - h, w, h), _howl_bb, mod)
	return true


## Màu thân yêu theo trạng thái (thay cho vfx đồng hồ cũ): chậm = ngả lam băng, độc = ngả xanh lá, nhấp nháy nhẹ;
## vừa chậm vừa độc thì trộn hai màu. Chỉ hình ảnh.
const SLOW_MOD := Color(0.55, 0.8, 1.55)
const POISON_MOD := Color(0.6, 1.35, 0.45)


## Người / yêu đứng trên mặt trận được ánh trận hắt lên: nhân modulate theo màu trận ở chân (tran_fx.light_at).
func _tran_lit(mod: Color, feet: Vector2) -> Color:
	var l := _arrays.light_at(feet)
	if l.r + l.g + l.b <= 0.001:
		return mod
	return Color(mod.r * (1.0 + l.r), mod.g * (1.0 + l.g), mod.b * (1.0 + l.b), mod.a)


func _status_mod(e) -> Color:
	var slow: bool = e.slow_t > 0.0
	var psn: bool = float(e.get("psn_t", 0.0)) > 0.0
	if not slow and not psn and float(e.get("nc_t", 0.0)) > 0.0: # Nhuyễn Cân Tán: yếu đi — ngả tím hoa
		return Color.WHITE.lerp(Color(1.15, 0.8, 1.4), 0.28 + 0.08 * sin(clock * 3.0 + float(e.get("ord", 0))))
	if not slow and not psn:
		return Color.WHITE
	var col := SLOW_MOD.lerp(POISON_MOD, 0.5) if slow and psn else (SLOW_MOD if slow else POISON_MOD)
	var k := 0.48 + 0.12 * sin(clock * (6.0 if psn else 3.0) + float(e.get("ord", 0)))
	return Color.WHITE.lerp(col, k)


var _school_pool: Array = []
var _school_count := 0
const SCHOOL_STRIKE_SHADER := preload("res://assets/fx/shader/school_strike.gdshader")


func _school_strike(kind: String, start: Vector2, tip: Vector2, p: float) -> void:
	if _school_count == _school_pool.size():
		var node := ColorRect.new()
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.material = ShaderMaterial.new()
		node.material.shader = SCHOOL_STRIKE_SHADER
		_atk_sh.add_child(node)
		_school_pool.append(node)
	var item: ColorRect = _school_pool[_school_count]
	_school_count += 1
	item.visible = true
	var length_px := start.distance_to(tip)
	item.size = Vector2(length_px+120,100)
	item.pivot_offset = item.size*0.5
	item.position = (start+tip)*0.5-item.pivot_offset
	item.rotation = (tip-start).angle()
	item.material.set_shader_parameter("distance_px",length_px)
	item.material.set_shader_parameter("kind",["thu","tran","khoi"].find(kind))
	item.material.set_shader_parameter("progress",p)


func _draw_vfx(v) -> void:
	if v.get("px", false) or v.get("tk_wait", false): # tk_wait: chờ điểm trúng của cảnh (vd hạt yêu gục)
		return
	var p: float = 1.0 - v.life / v.max # tiến độ 0→1
	var a: float = clampf(v.life / v.max * 1.5, 0.0, 1.0)
	var col: Color = v.col
	var fr: float = float(v.get("fr", 1.0))
	var tr: float = float(v.get("tr", 1.0))
	match v.kind:
		"thu","tran","khoi":
			var start := Vector2(ux(v.from),uy(fr))
			var tip := Vector2(ex(v.to),ey(tr))
			var tint := Color({"thu":"81ffb7","tran":"72e9ff","khoi":"ffb454"}[v.kind])
			var point := start.lerp(tip,p)
			if v.get("puppet", "") == "archer":
				var axis := start.direction_to(tip)
				var wing := axis.orthogonal() * 5.0
				draw_line(point - axis * 32, point, Color(0.16, 0.97, 0.93, a * 0.38), 6, true)
				draw_line(point - axis * 25, point, Color(0.89, 1, 1, a), 1.8, true)
				draw_polyline([point - axis * 10 + wing, point, point - axis * 10 - wing], Color(tint, a), 2.5, true)
				return
			if v.get("puppet", "") == "guard":
				draw_arc(tip, 7 + 20 * p, 1.9, 4.4, 18, Color(tint, a), 4 * (1 - p), true)
				return
			_school_strike(v.kind, start, tip, p)
		"kiem": # chém ngang (demo Chem-Ngang-v4): tia toé + loé sao ở đích; vòng chém là shader (_chem_update)
			_draw_chem_hit(Vector2(ex(v.to), ey(tr)), p * CHEM_DUR, 88.0 * sc(fr) / 320.0)
		"the", "loi", "dan": # đánh thường 3 môn (demo Tam-Tu-Thuong): sét, tia toé ở đích; vệt quyền/đan/sóng là shader
			_draw_tam(v)
		"heal":
			var t := Vector2(ux(v.to), uy(tr))
			for i in 5:
				var x := t.x + (i - 2) * 9.0 + sin(p * 6.0 + i) * 3.0
				var y := t.y + 20 - p * 50 - i * 6
				draw_circle(Vector2(x, y), 3.5, Color(col, a))
				draw_line(Vector2(x - 4, y), Vector2(x + 4, y), Color(1, 1, 1, a), 1.5)
				draw_line(Vector2(x, y - 4), Vector2(x, y + 4), Color(1, 1, 1, a), 1.5)
			# không vẽ dây nối Đan sư → người được hồi (quy ước docs/godot-vfx.md), chỉ hạt "+" bay lên ở người được hồi
		"enemy_die":
			var t := Vector2(ex(v.to), ey(tr))
			draw_arc(t, 6 + p * 34, 0, TAU, 28, Color(0.95, 0.85, 0.7, a * 0.8), 3.0 * (1.0 - p) + 0.5, true)
			for i in 8:
				var ang := i * TAU / 8.0
				draw_circle(t + Vector2(cos(ang), sin(ang)) * (10 + p * 30), 4.0 * (1.0 - p) + 0.5, Color(0.15, 0.12, 0.1, a))
		"unit_die":
			var t := Vector2(ux(v.to), uy(tr))
			for i in 6:
				var ang := i * TAU / 6.0
				draw_circle(t + Vector2(cos(ang), sin(ang) - 0.6) * (8 + p * 26), 7.0 * (1.0 - p) + 1.0, Color(0.6, 0.6, 0.6, 0.5 * a))
		"leak":
			draw_rect(Rect2(0, gy(tr) - 60, 150, 70), Color(col, 0.45 * a))
		"tk_su_tu_hong": # vòng sóng âm, luôn vẽ chồng sheet
			var c := Vector2(ux(v.from), gy(fr))
			_xf(c, 0.0, Vector2(1.0, 0.45))
			for k in 2:
				var rr := 20.0 + p * 1.5 * 76.0 * (1.0 - k * 0.3)
				draw_arc(Vector2.ZERO, rr, 0, TAU, 48, Color(1, 0.85, 0.5, a * (1.0 - k * 0.4)), 6.0 * (1.0 - p) + 1.0, true)
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 8:
				var ang := -PI + i * PI / 7.0
				var rd := 20.0 + p * 70.0
				draw_circle(c + Vector2(cos(ang) * rd, sin(ang) * rd * 0.5 - p * 20.0), 4.0 * (1.0 - p) + 1.0, Color(0.6, 0.5, 0.35, a))
		"tk_luu_tinh": # kiếm rơi từ trời như sao băng, chạm đích ở LUU_TINH_LAND rồi sheet nổ mới phát
			_draw_luu_tinh(v, p, tr, col)
		"tk_tich_ta", "tk_ngu_loi": # dự phòng khi thiếu sheet
			var t := Vector2(ex(v.to), ey(tr))
			if p < 0.6:
				var pts := PackedVector2Array([Vector2(t.x + randf_range(-30, 30), 0)])
				for i in range(1, 6):
					pts.append(Vector2(t.x + randf_range(-14, 14), t.y * i / 6.0))
				pts.append(t)
				draw_polyline(pts, Color(0.6, 0.8, 1.0, 0.5 * a), 9.0, true)
				draw_polyline(pts, Color(1, 1, 1, a), 2.5, true)
			draw_arc(t, 12 + p * 22, 0, TAU, 24, Color(0.6, 0.85, 1.0, a), 3.0, true)
		"tk_tu_linh_lap": # dự phòng khi thiếu sheet
			var c := Vector2(ux(v.from), uy(fr))
			draw_circle(c, 20 + p * 260, Color(0.5, 0.95, 0.75, 0.12 * a))
			draw_arc(c, 20 + p * 260, 0, TAU, 64, Color(0.6, 1.0, 0.8, 0.6 * a), 3.0, true)


## Lưu Tinh: điểm trên đường rơi của kiếm ở tiến độ e (0 = trên cao, 1 = chạm thân đích). Đường cong bậc hai: lao
## chéo xuống từ phía tông môn, càng gần đích càng dốc. Không bắt đầu quá cao: mép trên sân bị cắt khi khung
## màn rộng (ui_play._fit_field) và khi đang phóng tuyệt kĩ.
func _luu_tinh_at(v, tr: float, e: float) -> Vector2:
	var t := Vector2(ex(v.to), ey(tr))
	var st := t + Vector2(-160.0, -125.0)
	var c := t + Vector2(-25.0, -70.0)
	return st.lerp(c, e).lerp(c.lerp(t, e), e)


## Lưu Tinh Nhất Kiếm: kiếm lao xuống nhanh dần với vệt sao băng + tàn lửa; chạm đích (p = LUU_TINH_LAND)
## thì chớp sáng + sóng đất (rung màn ở _process), sheet nổ melee/thrust phát sau đó (ACTIVE_FX delay).
func _draw_luu_tinh(v, p: float, tr: float, col: Color) -> void:
	var s := sc(tr)
	var t := Vector2(ex(v.to), ey(tr))
	var hot := col.lightened(0.55)
	if p < LUU_TINH_LAND:
		var e := pow(p / LUU_TINH_LAND, 1.6)
		var a := clampf(p / 0.06, 0.0, 1.0)
		var n := 12
		var pts := PackedVector2Array()
		for i in n + 1:
			pts.append(_luu_tinh_at(v, tr, maxf(0.0, e - 0.65 * float(i) / n))) # vệt dài hơn thân kiếm
		for i in n: # vệt: quầng màu rộng, thân sáng, lõi trắng — thon và mờ dần về đuôi
			var k := sqrt(1.0 - float(i) / n)
			draw_line(pts[i], pts[i + 1], Color(col.darkened(0.35), 0.3 * k * a), (22.0 * k + 4.0) * s, true) # viền tối: nổi trên nền đất sáng
			draw_line(pts[i], pts[i + 1], Color(col, 0.55 * k * a), (15.0 * k + 3.0) * s, true)
			draw_line(pts[i], pts[i + 1], Color(hot, 0.9 * k * a), (8.0 * k + 1.5) * s, true)
			draw_line(pts[i], pts[i + 1], Color(1, 1, 1, k * a), (3.5 * k + 0.8) * s, true)
		for i in 7: # tàn lửa rơi rớt lại sau đuôi
			var ph := fmod(float(i) * 0.37 + p * 2.5, 1.0)
			var ep := _luu_tinh_at(v, tr, maxf(0.0, e - 0.08 - 0.5 * ph)) + Vector2(sin(i * 2.1) * 9.0, cos(i * 1.7) * 6.0 + ph * 14.0) * s
			draw_circle(ep, (2.2 * (1.0 - ph) + 0.6) * s, Color(hot, (1.0 - ph) * 0.85 * a))
		var q: Vector2 = pts[0]
		var dir := (q - _luu_tinh_at(v, tr, maxf(0.0, e - 0.03))).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		draw_circle(q, 16.0 * s, Color(col, 0.22 * a))
		draw_circle(q, 8.0 * s, Color(1, 1, 1, 0.55 * a))
		var tex := SkillVfx.sword_tex()
		if tex != null: # thanh kiếm thật, mũi chúc theo hướng rơi
			var sz := Vector2(tex.get_width(), tex.get_height())
			var k: float = SkillVfx.SWORD_LEN * 1.7 * s / sz.x
			_xf(q - dir * (sz.x * k * 0.5), dir.angle(), Vector2(k, k * 1.5))
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(hot, 0.6 * a))
			_xf(q - dir * (sz.x * k * 0.5), dir.angle(), Vector2(k, k))
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, a))
			_xf(Vector2.ZERO)
		else:
			draw_line(q - dir * 46.0 * s, q, Color(1, 1, 1, a), 3.0, true)
	else:
		var lp := (p - LUU_TINH_LAND) / (1.0 - LUU_TINH_LAND)
		var fl := (1.0 - lp) * (1.0 - lp)
		draw_circle(t, (34.0 + 40.0 * lp) * s, Color(col, 0.35 * fl))
		draw_circle(t, (16.0 + 26.0 * lp) * s, Color(1, 1, 1, 0.9 * fl))
		_xf(Vector2(t.x, gy(tr)), 0.0, Vector2(1.0, FLOOR_SQUASH))
		draw_arc(Vector2.ZERO, (22.0 + 80.0 * lp) * s, 0, TAU, 40, Color(hot, 0.9 * (1.0 - lp)), (5.0 * (1.0 - lp) + 1.0) * s, true)
		_xf(Vector2.ZERO)
		for i in 8: # tia bắn toé
			var ang := -PI + (float(i) + 0.5) * PI / 8.0
			var r0 := (10.0 + 30.0 * lp) * s
			var r1 := r0 + 18.0 * (1.0 - lp) * s
			var dv := Vector2(cos(ang), sin(ang) * 0.8)
			draw_line(t + dv * r0, t + dv * r1, Color(1, 1, 1, 0.9 * (1.0 - lp)), 2.0 * s, true)


## Trận đồ dưới đất (Đại Canh / Tụ Linh / Lôi Trận): tranh TRAN — _ngoai đứng yên, _trong xoay — vòng ngoài TRAN_R px
## phóng bằng bán kính vùng thật floor_r × 76 × sc, dẹt FLOOR_SQUASH; vẽ ở lớp mặt đất (dưới chân nhân vật), lọc
## tuyến tính + mipmap. Nền đất sáng: lượt bóng đen to hơn chút làm viền, rồi lượt chính modulate > 1 cho sáng rõ.
## Hiện dần + bật phóng nhẹ lúc mới ra, tắt dần ở cuối; sáng bừng mỗi nhịp của vùng (_tran_pulse).
## Tuổi v.rt (đặt khi cảnh tuyệt kĩ mở trận, chạy theo giờ thật lúc đứng hình); hết theo v.life (giờ trận). Lớp thêm theo
## demo v4: Đại Canh 8 phi kiếm xoay quanh trận, Lôi Trận sét bò quanh vành + tia giật vào yêu mỗi nhịp, Tụ Linh cột sáng + hạt.
func _draw_tran(v) -> void:
	var cfg: Dictionary = TRAN[v.tran]
	var t_out := VK.tex("res://assets/fx/tran/%s_ngoai.png" % v.tran)
	var t_in := VK.tex("res://assets/fx/tran/%s_trong.png" % v.tran)
	if t_out == null or t_in == null:
		return
	var tt: float = float(v.get("rt", float(v.max) - float(v.life)))
	var tr: float = float(v.get("tr", 1.0))
	var fade: float = minf(1.0, float(v.life) / 0.45) * minf(1.0, tt / 0.3)
	var pop: float = 1.0
	if tt < 0.4: # bật ra: 0,7 → vọt ~1,03 → 1
		var e := tt / 0.4
		pop = 0.7 + 0.3 * (1.0 + 2.7 * pow(e - 1.0, 3.0) + 1.7 * pow(e - 1.0, 2.0))
	var pulse := _tran_pulse(v, cfg)
	var flick: float = 1.0
	if cfg.has("flick"): # Lôi Trận chập chờn như điện
		flick = 1.0 - float(cfg.flick) * (0.5 + 0.5 * sin(tt * 37.0) * sin(tt * 11.3 + 1.7))
	var k: float = float(v.get("floor_r", 1.2)) * 76.0 * sc(tr) / TRAN_R * pop
	var c := Vector2(xp(float(v.to)), gy(tr)) + _shake_off
	var col := Color.WHITE
	if cfg.get("tint", false):
		col = Color(VK.TONE.get(String(v.get("tone", "")), Color.WHITE))
	var rot: float = tt * float(cfg.spin)
	var a: float = fade * flick
	var sz := Vector2(TRAN_R * 2.0 + 64.0, TRAN_R * 2.0 + 64.0) # tranh 1024²: tâm (512, 512)
	var rc := Rect2(-sz * 0.5, sz)
	# lượt bóng: đen, to hơn ~5 %, mờ — viền tối cho trận đồ nổi trên cát sáng
	var base := Transform2D(0.0, Vector2(k, k * FLOOR_SQUASH), 0.0, c)
	var sh := Transform2D(0.0, Vector2(1.05, 1.05), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(_cam * base * sh)
	draw_texture_rect(t_out, rc, false, Color(0, 0, 0, 0.4 * a))
	draw_set_transform_matrix(_cam * base * sh * Transform2D(rot, Vector2.ZERO))
	draw_texture_rect(t_in, rc, false, Color(0, 0, 0, 0.3 * a))
	# lượt chính: modulate > 1 làm sáng; nhịp vùng sáng bừng thêm
	var br: float = 1.25 + 0.55 * pulse
	var mc := Color(col.r * br, col.g * br, col.b * br, minf(1.0, (0.85 + 0.15 * pulse) * a))
	draw_set_transform_matrix(_cam * base)
	draw_texture_rect(t_out, rc, false, mc)
	var ki := 1.0 + 0.035 * pulse # vòng trong nhún nhẹ theo nhịp
	draw_set_transform_matrix(_cam * base * Transform2D(rot, Vector2(ki, ki), 0.0, Vector2.ZERO))
	draw_texture_rect(t_in, rc, false, mc)
	if pulse > 0.02: # lượt chồng thứ hai lúc bừng sáng: dày nét, rõ hơn trong khoảnh khắc
		draw_texture_rect(t_in, rc, false, Color(mc.r, mc.g, mc.b, 0.55 * pulse * a))
		draw_set_transform_matrix(_cam * base)
		draw_texture_rect(t_out, rc, false, Color(mc.r, mc.g, mc.b, 0.4 * pulse * a))
	_xf(Vector2.ZERO)
	_draw_tran_extra(v, tt, a, pulse)


## Lớp động thêm trên trận đồ (port demo v4), toạ độ sân.
func _draw_tran_extra(v, tt: float, a: float, pulse: float) -> void:
	var tr: float = float(v.get("tr", 1.0))
	var cx := xp(float(v.to))
	var cy := gy(tr)
	var rx: float = float(v.get("floor_r", 1.2)) * 76.0 * sc(tr)
	var ry := rx * FLOOR_SQUASH
	var k := TkScene.DK * sc(tr)
	var col: Color = VK.TONE.get(String(v.get("tone", "")), Color.WHITE)
	match String(v.tran):
		"dai_canh":
			_xf(Vector2.ZERO)
			draw_polyline(TkScene.ell(cx, cy, rx * 0.98, ry * 0.98, 64), Color(1, 0.9, 0.55, 0.35 * a), 1.5, true)
			for i in 8:
				var q := dai_canh_sword(cx, cy, rx, k, tt, i)
				draw_flying_sword(self, q, PI / 2.0 + 0.12 * sin(tt * 3.0 + i), k, a * (1.0 if q.y + 60.0 * k >= cy else 0.85))
		"loi_tran":
			_xf(Vector2.ZERO)
			var sd := int(tt * 14.0)
			for i in 3: # sét bò quanh vành
				var a0 := float((sd * 7 + i * 53) % 100) / 100.0 * TAU
				var a1 := a0 + 0.5
				var p0 := Vector2(cx + cos(a0) * rx * 0.92, cy + sin(a0) * ry * 0.92)
				var p1 := Vector2(cx + cos(a1) * rx * 0.92, cy + sin(a1) * ry * 0.92)
				_bolt(TkScene.jag(p0, p1, sd * 3 + i + 1, 6, 8.0 * k / 0.5), col, 1.2, 0.8 * a)
			if pulse > 0.05: # nhịp giật: vòng sóng + tia vào yêu trong trận
				var rr := rx * (1.05 - 0.6 * pulse)
				draw_polyline(TkScene.ell(cx, cy, rr, rr * FLOOR_SQUASH, 48), Color(col, 0.8 * pulse * a), 2.5, true)
				for e in battle.enemies:
					if e.alive and Vector2(float(e.pos) - float(v.to), float(e.row) - tr).length() <= float(v.get("floor_r", 1.2)) + 0.01:
						var es := sc(float(e.row))
						var top := Vector2(xp(float(e.pos)), gy(float(e.row)) - float(VK.ENEMY[e.type].size) * es * 0.5)
						_bolt(TkScene.jag(Vector2(cx, cy - 6.0), top, int(e.ord) * 13 + sd, 7, 12.0 * k / 0.5), col, 1.6, pulse * a)
		"tu_linh":
			_xf(Vector2.ZERO)
			var mc := Color(0.55, 1.0, 0.6)
			for i in 8: # cột sáng quanh vành
				var an := float(i) / 8.0 * TAU + tt * 0.22
				var bx := cx + cos(an) * rx * 0.8
				var bb := cy + sin(an) * ry * 0.8
				var h := (70.0 + 30.0 * sin(tt * 2.0 + i)) * k / 0.5 * (0.7 + 0.6 * pulse)
				var w := 5.0 * k / 0.5
				var al := (0.35 + 0.4 * pulse) * a
				draw_polygon(PackedVector2Array([Vector2(bx - w, bb - h), Vector2(bx + w, bb - h), Vector2(bx + w, bb), Vector2(bx - w, bb)]),
					PackedColorArray([Color(mc, 0), Color(mc, 0), Color(mc, al), Color(mc, al)]))
			for i in 10: # hạt linh khí bay lên
				var ph := fmod(tt * 0.5 + float(i) * 0.137, 1.0)
				var an2 := float(i) * 2.399
				var px := cx + cos(an2) * rx * 0.7 * fmod(float(i) * 0.31, 1.0)
				var py := cy + sin(an2) * ry * 0.7 - ph * 60.0 * k / 0.5
				draw_circle(Vector2(px, py), 2.2 * k / 0.5, Color(0.8, 1.0, 0.75, (1.0 - ph) * 0.8 * a))
	_xf(Vector2.ZERO)


## Sét 3 lượt (quầng màu, thân, lõi trắng) trên canvas view.
func _bolt(pts: PackedVector2Array, col: Color, w: float, al: float) -> void:
	draw_polyline(pts, Color(col, 0.22 * al), w * 4.0, true)
	draw_polyline(pts, Color(col, 0.7 * al), w * 1.6, true)
	draw_polyline(pts, Color(1, 1, 1, 0.95 * al), maxf(1.0, w * 0.55), true)


## Chỗ phi kiếm thứ i trên vòng Đại Canh Kiếm Trận ở tuổi rt (giây; âm = trước lúc trận mở).
func dai_canh_sword(cx: float, cy: float, rx: float, k: float, rt: float, i: int) -> Vector2:
	var an := rt * 2.2 + float(i) / 8.0 * TAU
	return Vector2(cx + cos(an) * rx * 0.78, cy + sin(an) * rx * 0.78 * FLOOR_SQUASH - 60.0 * k)


## Phi kiếm (proj_sword.png) tại p, mũi theo rot, cỡ theo k (px demo → sân); c = view hoặc lớp con của cảnh.
func draw_flying_sword(c: CanvasItem, p: Vector2, rot: float, k: float, a: float) -> void:
	var tex := SkillVfx.sword_tex()
	if tex == null:
		return
	var sz := Vector2(tex.get_width(), tex.get_height())
	var ks: float = 64.0 * k / sz.x * 1.6
	if c == self:
		_xf(p, rot, Vector2(ks, ks))
	else:
		c.draw_set_transform(p + _shake_off, rot, Vector2(ks, ks))
	c.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, a))
	if c == self:
		_xf(Vector2.ZERO)
	else:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Độ bừng sáng 1 → 0 sau mỗi nhịp của vùng ứng với trận đồ v (chém / hồi / giật sét): tìm vùng cùng kind + tâm trong
## battle.zones, nhịp vừa rồi ở z.next − z.every. Vùng đã hết thì 0. Chỉ đọc sim.
func _tran_pulse(v, cfg: Dictionary) -> float:
	if battle == null:
		return 0.0
	var z = null
	for o in battle.zones:
		if String(o.kind) == String(cfg.zone) and absf(float(o.pos) - float(v.to)) < 0.001 and absf(float(o.row) - float(v.get("tr", 1.0))) < 0.001:
			z = o
			break
	if z == null:
		return 0.0
	var age: float = battle.t + acc - (float(z.next) - float(z.every))
	if age < 0.0:
		return 0.0
	return exp(-age * 5.0)


## Phần hồi chiêu tuyệt kĩ đã đầy 0 → 1 (-1 = không có tuyệt kĩ / tắt).
func _tk_fill(u) -> float:
	if battle == null or not u.has("tk") or not Battle.TK_ON:
		return -1.0
	var nxt: float = float(u.act_next)
	# chưa dùng lần nào: thanh chạy từ đầu trận tới lần đầu (VK.ACTIVES.first), không theo hồi chiêu
	var t0: float = 0.0 if absf(nxt - float(VK.ACTIVES[u.tk].first)) < 1e-4 else nxt - Actives.cd(String(u.tk), int(u.tk_lv))
	return clampf((battle.t - t0) / maxf(nxt - t0, 0.001), 0.0, 1.0)


## Thanh hồi chiêu tuyệt kĩ mảnh ngay dưới thanh máu (màu môn; đầy thì nhấp nháy sáng). Chỉ vẽ.
func _draw_tk_bar(u, x: float, y: float, w: float, a: float) -> void:
	var fill := _tk_fill(u)
	if fill < 0.0:
		return
	var h := 3.0
	draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.6 * a))
	var col: Color = VK.TONE[u.tone]
	if fill >= 0.999:
		var pu := 0.5 + 0.5 * sin(clock * 10.0)
		draw_rect(Rect2(x, y, w, h), Color(col.lerp(Color.WHITE, 0.35 + 0.35 * pu), a))
		draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), Color(col, 0.35 * pu * a), false, 1.0)
	elif fill > 0.0:
		draw_rect(Rect2(x, y, w * fill, h), Color(col, 0.85 * a))
