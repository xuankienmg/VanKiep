extends Control
## Sơn môn duy nhất, 3 hàng: vẽ đội hình lúc chuẩn bị (kéo-thả tự do) và trận đấu có hiệu ứng + âm thanh.

signal finished
signal unit_clicked(unit_id: int)
signal unit_placed(unit_id: int, pos: float, depth: float)
signal unit_merged(target_id: int, donor_id: int)

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const SummonFx = preload("res://scripts/summon_fx.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
const DAMAGE_FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")
var _shake_off := Vector2.ZERO # độ rung màn của khung đang vẽ (số sát thương đặt transform riêng rồi trả về)
const GOLD := Color(0.85, 0.70, 0.37)
const W := 900.0
const H := 380.0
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
## Ngoại hình theo cảnh giới (Luyện Khí / Trúc Cơ / Kết Đan): mọi cảnh giới chung một ảnh và một cỡ người,
## chỉ khác vòng trận pháp/hào quang sau lưng (xem draw_unit_body).
const REALM_SCALE := [1.0, 1.0, 1.0]
## Viền = 4 bản sao sprite lệch 1 chút, nhuộm màu viền: chỉ màu TỐI mới thành bóng viền; màu sáng (ngà/vàng, trước 2026-12-04)
## nhuộm gần như nguyên màu sprite → chồng hình, nhân vật Trúc Cơ/Kết Đan bị nhoè. Cảnh giới giờ thể hiện bằng ảnh riêng.
const REALM_RIM_W := [1.2, 1.2, 1.2] # độ dày viền (px sân) theo cảnh giới
const REALM_RIM := [Color(0.05, 0.035, 0.03, 0.55), Color(0.05, 0.035, 0.03, 0.55), Color(0.12, 0.08, 0.02, 0.6)]
const RIM_DIRS4 := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
const RIM_DIRS8 := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]
const Q_RIM_W := [0.0, 1.6, 1.9, 2.2] # độ dày viền màu theo bậc đệ tử (px sân); Ngoại môn giữ viền tối theo cảnh giới
const AURA_TRUC_CO := "res://assets/characters/aura_truc_co.png"
const AURA_KET_DAN := "res://assets/characters/aura_ket_dan.png"
const AURA_TRUC_CO_BACK := "res://assets/characters/aura_truc_co_back.png" # vòng sau lưng Trúc Cơ, dựng từ aura_ket_dan
const AXIS_Y := 360.0
## Hoành độ (toạ độ sân 900×380) của vị trí 0 — ngay chân bậc thềm cổng tông môn, để vùng xếp quân bắt đầu sát cổng.
const FIELD_X0 := 56.0
const GROUND_TOP := 165.0 # chỉ dùng cho ảnh nền dải ngang cũ (1920×360)
## Cắt ảnh nền (tỉ lệ theo chiều cao ảnh gốc): phần cảnh giữ gần nguyên, phần đất kéo giãn thành sân 3 hàng
const BG_SCENE := [0.167, 0.617]
const BG_GROUND := [0.617, 0.917]
## Ảnh nền có tỉ lệ rộng/cao ≤ mức này (vd 1920×800 = 2,4) được coi là nền 3/4 vẽ sẵn cho 3 hàng: vẽ nguyên ảnh, không ghép dải.
## Ảnh dải ngang cũ (1920×360 = 5,3) vẫn đi theo cách ghép BG_SCENE / BG_GROUND.
const BG_FULL_MAX_ASPECT := 3.0
## Đòn đánh phát bằng pixelfx (assets/fx/atk_<kind>_<hành>): neo "to" (đích) hay "from" (người tung), đích là yêu hay đệ tử, lật ngang.
## proj: đạn bay từ tay người ra đòn tới đích trước (skill_vfx.play_proj: sword = ảnh kiếm/proj_arrow, missile, ball), proj_scale: cỡ đạn;
## hit = false: không phát nổ atk_* khi tới (magic-missile đã có nổ sẵn).
## Chiêu boss phát bằng pixelfx (assets/fx/boss_<kind>_<hành>, nguồn tools/boss_fx_config.json): neo như ATTACK_FX,
## k = cỡ (nhân sc(hàng)) cho khớp vùng trúng; hold = lặp suốt thời gian chiêu, bám theo boss (v.ent); el = ép hành màu;
## draw = vẫn vẽ tay chồng lên (Địa Chấn: sheet quake mỏng sát đất, thêm vòng sóng/vết nứt cho rõ vùng trúng).
## custom = vẽ tay trong _draw_vfx theo demo (sheet chỉ làm vân/cột phun), không phát qua skill_vfx.
const BOSS_FX := {
	"huyet_trao": {"custom": true}, # dải chém chữ X theo demo v4 (_draw_huyet_trao), vân boss_huyet_trao_hoa
	"vi_phong": {"custom": true}, # dải gió nửa elip theo demo v4 (_draw_vi_phong), vân boss_vi_phong_<hành>
	"dia_chan": {"custom": true}, # vẽ riêng theo demo v2 (_draw_dia_chan_floor/_air), sheet boss_dia_chan_tho cho cột quake
	"huyen_giap": {"from": true, "enemy": true, "k": 4.2, "hold": true},
}
const ATTACK_FX := {
	"the": {"from": false, "enemy": true, "flip": false},
	"kiem": {"from": false, "enemy": true, "flip": false, "proj": "sword"},
	"dan": {"from": false, "enemy": true, "flip": false, "proj": "missile", "hit": false},
	"loi": {"from": false, "enemy": true, "flip": false, "proj": "ball"},
	"heal": {"from": false, "enemy": false, "flip": false, "proj": "missile"},
	"claw": {"from": false, "enemy": false, "flip": true, "body": true},
	"van_kiem": {"from": false, "enemy": true, "flip": false, "proj": "sword", "proj_scale": 1.4},
	"thien_loi": {"from": false, "enemy": true, "flip": false},
}
## Tuyệt kĩ (Actives → battle.vfx kind "tk_<k>") → sheet assets/fx/tk_<k>_<hành> (tools/active_fx_config.json).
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
## Cùng khoá như ACTIVE_FX; sheet assets/fx/tk_<kind>_<hành> (tools/active_fx_config.json).
const ACTIVE_LAYERS := {
	"tk_ngu_loi_no": {"from": false, "enemy": true, "k": 1.25, "f0": 3, "rate": 0.7}, # f0 3: vào thẳng chớp + tia toả
	"tk_ngu_loi_dat": {"from": false, "enemy": true, "k": 1.1, "rate": 0.8},
}
## Tuyệt kĩ vẽ tay (tranh Codex, assets/fx/tk2/<kind>.png/.json — MANIFEST "fx/tk2/*"): có sheet thì phát thay
## pixelfx tk_* (thiếu thì về ACTIVE_FX như cũ). battle_view tự vẽ (lọc linear + mipmap), xếp theo độ sâu cùng nhân vật.
## anchor: center (tâm ô) | bottom (đáy giữa — đặt vào chân) | link (trái giữa, kéo giãn từ from tới to);
## k: cỡ so với sc(hàng); tint: tranh xám nhân màu hành; loop [a, b] (0-based): với hold, mở đầu một lần rồi lặp a..b;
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
## _trong xoay chậm spin rad/s (dương = chiều kim đồng hồ trên màn). tint: nhuộm màu hành người ra chiêu (tranh trắng xám);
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
var battle = null
## Đồng hồ bước của từng yêu (khoá = e.ord): chỉ chạy khi yêu đang di chuyển, theo tốc độ trận × tốc độ yêu.
var _walk_t := {}
const WALK_REF_SP := 1.5 # yêu tốc độ này phát sheet walk đúng fps gốc
var sfx = null
var forest_map := VK.BG_DEFAULT_FOREST
var speed := 1.0
var acc := 0.0
var claw_tick := -1
var notified := false
var clock := 0.0
var drop_hover: Dictionary = {}
var hover_at := Vector2(-9999, -9999) # vị trí chuột trên sân (để hiện tooltip đệ tử); ngoài sân = -9999
var drop_at := Vector2(-9999, -9999) # điểm thả đang xét gần nhất (toạ độ sân)
var press_id := -1
var shake := 0.0
var banner_text := ""
var banner_col := GOLD
var banner_t := 0.0
var banner_max := 1.0
## Parallax nền: par.x từ -1 (chuột mép trái) đến 1 (mép phải), cộng lắc rất chậm theo thời gian, làm mượt.
## Lớp xa lệch ít, lớp gần lệch nhiều, ngược hướng chuột. Lớp sân không lệch vì nhân vật đứng trên đó.
const PARALLAX_PX := 16.0 # lệch tối đa (px màn hình) của lớp có hệ số 1
const PARALLAX_SPLIT_PX := 5.0 # nền 2 lớp tách tự động: lớp trời chỉ lệch tối đa 5px (chỗ sau cổng vá tạm)
const PARALLAX_SWAY := 0.25 # biên độ lắc tự động (phần của PARALLAX_PX)
var par := Vector2.ZERO
## Phản ứng nhận đòn (chỉ hình ảnh, đọc battle.hits): chớp trắng, giật lùi + nén thân, tia va chạm theo hành,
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
const HL_NAME_K := 1.35 # cỡ tên chiêu so với tên bị động
const TK_FREEZE_MAX := 2.2 # trần một lần đứng hình (giây thật)
const TK_FREEZE_MAX_FAST := 1.2 # trần ở 4×
const TK_FREEZE_MIN := 0.6
## vfx tới sau lúc ra chiêu mà cảnh vẽ thay (đạo Lục Mạch, thiên lôi giáng, tia lan).
const TK_FOLLOW := ["tk_luc_mach", "tk_ngu_loi", "tk_ngu_loi_lan"]
const STRIKE_FLASH_T := 0.3 # giây thật: chớp sáng cả sân tắt dần
var _flash := 0.0 # 1 → 0: chớp sáng cả sân (tuyệt kĩ trúng)
var _flash_col := Color.WHITE
var _tk_q: Array = [] # bản ghi chờ trình diễn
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
var _cam_c := Vector2(W / 2.0, H / 2.0)
var _slow := 1.0 # hệ số tốc trận hiện tại (0 = đứng, 1 = thường)
var _alpha := 1.0 # nội suy giữa hai bước trận (cảnh đọc để đặt hiệu ứng theo người)
var _tk_add: Control = null # lớp con hoà cộng sáng của cảnh
var _tk_ui: Control = null # lớp con chữ trạng thái của cảnh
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
func gy(d) -> float:
	return lerpf(ROW_Y[0], ROW_Y[2], clampf(float(d), 0.0, 2.0) / 2.0)


func sc(d) -> float:
	return lerpf(ROW_SCALE[0], ROW_SCALE[2], clampf(float(d), 0.0, 2.0) / 2.0) * CHAR_K


## Màu phủ theo chiều sâu: người ở xa ngả lạnh và nhạt nhẹ như nhìn qua sương.
func haze(d, base := Color.WHITE) -> Color:
	var k := DEPTH_HAZE * (1.0 - clampf(float(d), 0.0, 2.0) / 2.0)
	return Color(base.r * (1.0 - k), base.g * (1.0 - k * 0.9), base.b * (1.0 - k * 0.55), base.a)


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
	banner_text = text
	banner_col = col
	banner_t = dur
	banner_max = dur


func start(b) -> void:
	skill_vfx.clear_all()
	summon_fx.clear_all() # vào trận thì mọi đệ tử hiện đủ
	battle = b
	_walk_t.clear()
	_react.clear()
	_sparks.clear()
	_stop = 0.0
	_stop_cd = 0.0
	_hl_reset()
	acc = 0.0
	claw_tick = -1
	notified = false
	show_banner("ĐỢT %d" % game.wave)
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
	banner_t = maxf(0.0, banner_t - rdt)
	# parallax: theo chuột khi ở trong khung, cộng lắc rất chậm; làm mượt để không giật
	var target := Vector2(sin(clock * 0.21) * PARALLAX_SWAY, 0.0)
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp):
		target.x += clampf(mp.x / W * 2.0 - 1.0, -1.0, 1.0) * (1.0 - PARALLAX_SWAY)
	par = par.lerp(target, 1.0 - exp(-rdt * 2.5))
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
		var showing: bool = _tk_cur != null
		var vt := srt * minf(speed, 2.0)
		var nt := rdt * minf(speed, 2.0) if showing else vt # số, phản ứng, tia: chạy theo giờ thật lúc đứng hình
		var ft := rdt if showing else srt
		for f in battle.fx:
			f.life -= ft
			f.dy -= ft * (52.0 if _uses_damage_font(f.text) else 26.0) # số bay nhanh hơn để đòn liên tiếp không đè nhau
		battle.fx = battle.fx.filter(func(f): return f.life > 0.0)
		_tk_release()
		for v in battle.vfx:
			if v.new and not v.get("tk_wait", false):
				v.new = false
				if v.kind == "claw":
					claw_tick = battle.n
				_vfx_sound(v)
				if String(v.kind).begins_with("sk_"):
					skill_vfx.play(v)
				elif ACTIVE_FX.has(v.kind):
					_play_active(v)
				elif ATTACK_FX.has(v.kind) and not SkillVfx.sheet(v.kind, String(v.get("el", "")), "atk").is_empty():
					var a: Dictionary = ATTACK_FX[v.kind]
					if a.has("proj"):
						skill_vfx.play_proj(v, a) # đạn bay tới đích rồi mới nổ
					else:
						skill_vfx.play(v, "atk", a.from, a.enemy, a.flip, a.get("body", false))
					v.px = true # đã phát bằng pixelfx: _draw_vfx bỏ nét vẽ tay
				elif BOSS_FX.has(v.kind) and not BOSS_FX[v.kind].get("custom", false): # custom: vẽ tay trong _draw_vfx
					var bf: Dictionary = BOSS_FX[v.kind]
					if bf.has("el"):
						v.el = bf.el # Huyết Trảo luôn đỏ máu
					if not SkillVfx.sheet(v.kind, String(v.get("el", "")), "boss").is_empty():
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
			s.advance(vt, rdt)
		var gone: Array = _tk_live.filter(func(s): return not s.alive())
		for s in gone:
			_tk_flush(s.rec)
		_tk_live = _tk_live.filter(func(s): return s.alive())
		for s in battle.sfx_q:
			if s == "boss_appear":
				snd(s)
				for e in battle.enemies:
					if e.boss and e.alive:
						show_banner("☠ %s" % String(e.name).to_upper(), Color(1, 0.4, 0.35), 2.0)
						break
			elif s != "":
				snd(s, randf_range(0.95, 1.05), -7.0) # lớp phủ khắc hệ: nhỏ hơn đòn chính
		battle.sfx_q.clear()
		_consume_hits()
		_tick_react(nt)
		for u in battle.units:
			u.atk_t = maxf(0.0, u.atk_t - srt * speed)
		for e in battle.enemies:
			e.atk_t = maxf(0.0, e.atk_t - srt * speed)
			if not _tk_dead.has(_rkey(e)):
				e.death_t = maxf(0.0, e.death_t - srt)
			# Đang đi thì bước theo tốc độ; dừng (cắn, choáng, chết) thì về khung đứng.
			if _enemy_moving(e):
				_walk_t[e.ord] = float(_walk_t.get(e.ord, 0.0)) + srt * speed * float(e.sp) / WALK_REF_SP
			else:
				_walk_t[e.ord] = 0.0
		_alpha = clampf(acc / 0.1, 0.0, 1.0) if battle.over == "" else 1.0
		if battle.n == claw_tick:
			_alpha = 1.0
		if battle.over != "" and not notified and _tk_cur == null and _tk_q.is_empty(): # trình diễn xong tuyệt kĩ cuối mới báo
			notified = true
			if battle.over == "win":
				show_banner("Chiến thắng", Color(0.5, 0.9, 0.6), 1.8)
				snd("win")
			else:
				show_banner("THẤT THỦ",Color(1, 0.4, 0.35), 2.2)
				snd("lose")
			finished.emit()
	queue_redraw()
	if _tk_add != null:
		_tk_add.queue_redraw()
		_tk_ui.queue_redraw()


func _vfx_sound(v) -> void:
	match v.kind:
		"the": snd("hit_the")
		"kiem": snd("hit_kiem")
		"loi": snd("hit_loi")
		"dan": snd("hit_dan")
		"heal": snd("heal")
		"claw": snd("claw", randf_range(0.8, 1.2))
		"enemy_bolt": snd("zap", randf_range(1.3, 1.5), -6.0)
		"thi_boom":
			snd("punch", 0.6)
			shake = maxf(shake, 0.4)
		"vu_heal": snd("heal", 0.8, -4.0)
		"van_kiem": snd("ult_kiem")
		"thien_loi": snd("ult_loi")
		"lang_charge": snd("ult", 0.7, -3.0)
		"lang_beam": snd("zap", 0.45)
		"huyet_trao": snd("claw", 0.6)
		"vi_phong": snd("hit_row", 0.8)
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
		"tk_dai_canh_hit": snd("sword", randf_range(1.1, 1.3), -6.0)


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
	if SkillVfx.sheet(String(v.kind), String(v.get("el", "")), "tk").is_empty():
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
	for ch in charges:
		_tk_record(ch)
		stop = true
	for v in battle.vfx:
		if v.new and not v.has("cast") and TK_FOLLOW.has(String(v.kind)):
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
		if String(rec.skill) == sk and _tk_same_caster(rec, v):
			return rec
	return null


## v thuộc lần ra chiêu rec: cùng người ra chiêu (khi cả hai có mã), hoặc không phân biệt được thì nhận.
func _tk_same_caster(rec: Dictionary, v: Dictionary) -> bool:
	if not v.has("src") or rec.u == null:
		return true
	return int(v.src) == int(rec.u.ord)


## Ghi một lần ra chiêu (vfx tk_charge, from/fr = chỗ người ra chiêu): giữ vfx của chiêu (tk_wait), số sát thương mới,
## phản ứng nhận đòn, yêu gục trong khung này tới lúc cảnh nhả.
func _tk_record(ch: Dictionary) -> void:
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
		"dvfx": [], "st": [], "t_sim": float(battle.t)}
	ch.cast = _tk_serial
	ch.tk_wait = true
	for v in battle.vfx:
		if v.new and not v.has("cast") and String(v.kind).begins_with("tk_") and _tk_skill_of(String(v.kind)) == rec.skill and _tk_same_caster(rec, v):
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
	for f in battle.units + battle.enemies: # khung đứng hình vẽ đúng chỗ sau bước (sim tự đặt lại prev_* ở bước sau)
		f.prev_pos = f.pos
		f.prev_row = f.row
	_tk_q.append(rec)
	while _tk_q.size() > HL_MAX_Q:
		_tk_start(_tk_q.pop_front(), false)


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
		_hl = {"u": cu, "name": String(VK.ACTIVES[rec.skill].name), "t": 0.0, "out": -1.0}
	else:
		_tk_flush(rec)
		_tk_live.append(s)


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
					battle.fx.append(it[1])
				"hits":
					battle.hits.append(it[1])
				"dvfx":
					it[1].tk_wait = false
		rec[lst] = keep


func _tk_release() -> void:
	if _tk_cur != null:
		_tk_release_rec(_tk_cur.rec, _tk_cur)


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
		s.advance(rdt * minf(speed, 2.0), rdt)
		if _tk_rt >= (TK_FREEZE_MAX_FAST if speed >= 4.0 else TK_FREEZE_MAX):
			s.wait = ""
			s.end_t = minf(s.end_t, s.t)
		if s.freeze_done() and _tk_rt >= TK_FREEZE_MIN:
			_tk_cur = null
			_tk_flush(s.rec)
			_tk_live.append(s)
			if _hl != null:
				_hl.out = 0.0
	if _tk_cur == null:
		while not _tk_q.is_empty():
			var rec: Dictionary = _tk_q.pop_front()
			var fresh: bool = rec.u != null and rec.u.alive and float(battle.t) - float(rec.t_sim) <= HL_STALE * maxf(1.0, speed * 0.5)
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
	if not mine and not out.has("pose") and e.get("is_unit", false) and String(e.get("tk", "")) == "the.minh_vuong" and float(e.get("tk_sh_t", 0.0)) > 0.0:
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
	for s in _tk_scenes():
		s.draw_pass(c, pass_name)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _set_cam(t: Transform2D) -> void:
	_cam = t
	for c in [skill_vfx, summon_fx, _tk_add, _tk_ui]:
		if c != null:
			c.position = t.origin
			c.scale = t.get_scale()


func _hl_reset() -> void:
	_hl = null
	_tk_q.clear()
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
	var p: Vector2 = _cam * Vector2(xp(base.x), gy(base.y) - 118.0 * s)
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
	_draw_callout(String(_hl.name), Vector2.ZERO, CALLOUT_LIFE - float(_hl.t), a)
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
				elif h.heavy: # khắc hành
					_hit_stop(0.035)
				_spark(f, String(h.el), h.heavy)
			"dodge":
				st.dg = DODGE_T
			"armor":
				st.sh = SHIELD_T
			"kill":
				st.fl = FLASH_T
				_hit_stop(0.07 if h.heavy else 0.045)
				if h.heavy:
					shake = maxf(shake, 0.3)
	battle.hits.clear()


## Tia va chạm ở điểm trúng: sao 4 cánh chớp nhanh + hạt văng theo hướng đòn, màu hành của người đánh.
func _spark(f, el: String, heavy: bool) -> void:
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
	var col: Color = VK.EL_COLOR.get(el, Color.WHITE)
	_sparks.append({"p": p, "v": Vector2.ZERO, "col": col, "life": 0.14, "max": 0.14, "star": true, "big": heavy})
	for i in (10 if heavy else 6):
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


func depth_from_y(y: float) -> float:
	# con trỏ thường ở thân nhân vật → lấy chân thấp hơn một chút
	return snappedf(clampf((y + 34.0 * CHAR_K - ROW_Y[0]) / (ROW_Y[2] - ROW_Y[0]) * 2.0, 0.0, 2.0), 0.05)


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


func _gui_input(ev: InputEvent) -> void:
	if game == null:
		return
	if ev is InputEventMouseMotion:
		hover_at = ev.position
		return
	if battle != null:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var u = unit_at(ev.position)
		var id: int = u.id if u != null else -1
		if ev.pressed:
			press_id = id
		elif id >= 0 and id == press_id:
			unit_clicked.emit(id) # chuột trái: chỉ xem chỉ số, không đổi vị trí


func _get_drag_data(at: Vector2):
	if not can_edit():
		return null
	var u = unit_at(at)
	if u == null:
		return null
	summon_fx.show_unit(u.id) # đang triệu hồi dở mà bị kéo thì hiện đủ luôn
	_set_preview(u)
	press_id = -1
	return {"unit": u.id, "from_field": true}


func _set_preview(u) -> void:
	var c := Control.new()
	var t := TextureRect.new()
	t.texture = VK.tex(VK.SECT[u.sect].sprite)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var k := get_global_transform().get_scale().x # sân đang phóng: hình kéo cũng to theo
	t.size = Vector2(88, 88) * k
	t.position = Vector2(-44, -72) * k
	t.modulate = Color(1, 1, 1, 0.75)
	c.add_child(t)
	set_drag_preview(c)
	drag_preview = c


## Hình kéo theo chuột: ẩn khi đang trỏ chỗ trống trên sân, vì sân đã vẽ bóng đúng cỡ ở chỗ sẽ thả
## (không thì thấy 2 hình chồng nhau). Hiện lại khi trỏ lên thân người khác (hợp thành) hoặc ra ngoài sân.
var drag_preview: Control = null


func _sync_drag_preview() -> void:
	if drag_preview == null or not is_instance_valid(drag_preview):
		drag_preview = null
		return
	drag_preview.visible = not ghost_drawn_at(get_local_mouse_position())


## Sân có đang vẽ bóng ở chỗ sẽ thả (con trỏ ở mp) không.
func ghost_drawn_at(mp: Vector2) -> bool:
	return drop_hover.get("mode", "") == "place" \
		and Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp)


## Khung thân đệ tử trên sân (dùng cho thả để hợp thành và viền sáng).
func body_rect(u) -> Rect2:
	var s := sc(u.row)
	return Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s)


## Người sẽ được hợp khi thả ở p: thả lên thân người khác là hợp thành (xét người ở gần trước, như unit_at).
func merge_candidate(p: Vector2, did: int):
	var f: Array = game.on_field()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if u.id == did or summon_fx.reveal(u.id) <= 0.0 or not game.can_merge(u.id, did):
			continue
		if body_rect(u).grow(4).has_point(p):
			return u
	return null


## Người dưới điểm thả mà bình cảnh chặn hợp (để hiện lý do đỏ); null nếu không có.
func blocked_candidate(p: Vector2, did: int):
	var f: Array = game.on_field()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if u.id == did or summon_fx.reveal(u.id) <= 0.0 or game.merge_block_reason(u.id, did) == "":
			continue
		if body_rect(u).grow(4).has_point(p):
			return u
	return null


## Bảng xem trước kết quả hợp thành, nổi phía trên đầu người nhận. bad = bị bình cảnh chặn (viền/chữ đỏ).
func _draw_merge_preview(t, lines: Array, bad := false) -> void:
	if lines.is_empty():
		return
	var fs := 12
	var w := 0.0
	for l in lines:
		w = maxf(w, font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += 20.0
	var h := lines.size() * 17.0 + 10.0
	var top := body_rect(t)
	var x := clampf(top.get_center().x - w / 2.0, 4.0, W - w - 4.0)
	var y := maxf(4.0, top.position.y - h - 12.0)
	var r := Rect2(x, y, w, h)
	draw_rect(r, Color(0.067, 0.055, 0.047, 0.94))
	var edge := Color(1, 0.4, 0.35) if bad else Color(1, 0.85, 0.4)
	draw_rect(r, edge, false, 1.5)
	for i in lines.size():
		var col := edge if i == 0 else (Color(0.62, 0.9, 0.55) if String(lines[i]).begins_with("Đột phá") else Color(0.93, 0.88, 0.8))
		draw_string(font(), Vector2(x + 10, y + 18 + i * 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _drag_unit_id() -> int:
	var dd = get_viewport().gui_get_drag_data()
	if typeof(dd) == TYPE_DICTIONARY and dd.has("unit"):
		return int(dd.unit)
	return -1


func _can_drop_data(at: Vector2, data) -> bool:
	drop_at = at
	drop_hover = {}
	if not can_edit() or typeof(data) != TYPE_DICTIONARY or not data.has("unit"):
		return false
	var did := int(data.unit)
	var tgt = merge_candidate(at, did) # thả lên thân người khác = hợp thành
	if tgt != null:
		drop_hover = {"mode": "merge", "id": tgt.id, "unit": did}
		return true
	var blk = blocked_candidate(at, did) # bình cảnh chặn: nhận thả nhưng không làm gì, hiện lý do
	if blk != null:
		drop_hover = {"mode": "blocked", "id": blk.id, "unit": did}
		return true
	if zone_rect().has_point(at):
		drop_hover = {"mode": "place", "pos": game.snap_pos(pos_from_x(at.x)), "row": depth_from_y(at.y), "unit": did}
		return true
	return false


func _drop_data(at: Vector2, data) -> void:
	if not _can_drop_data(at, data):
		return
	var h := drop_hover
	drop_hover = {}
	if h.mode == "blocked":
		return # đệ tử về chỗ cũ
	if h.mode == "merge":
		unit_merged.emit(int(h.id), int(h.unit))
	else:
		snd("drop")
		unit_placed.emit(int(h.unit), float(h.pos), float(h.row))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		drop_hover = {}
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
		_callout_font.base_font = preload("res://assets/fonts/NotoSerif-Variable.ttf")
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
## Cỡ số theo loại (battle.add_num): khắc to nhất, bị khắc nhỏ, đệ tử bị đánh / hồi máu nhỏ hơn số đánh yêu.
const DAMAGE_SIZE := {"khac": 28, "": 22, "bi": 18, "hurt": 19, "heal": 19}


func _draw_damage_number(text: String, center: Vector2, color: Color, life := 0.0, size := 22) -> void:
	var width := DAMAGE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pop := 1.0 + clampf((life - 0.75) / 0.15, 0.0, 1.0) * 0.25
	_xf(Vector2(roundf(center.x), roundf(center.y)), 0.0, Vector2(pop, pop))
	var origin := Vector2(-width / 2.0, 0.0)
	var shade := Color(0.06, 0.04, 0.03, color.a * 0.95)
	draw_string_outline(DAMAGE_FONT, origin + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, color.a * 0.5))
	draw_string_outline(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, shade)
	draw_string(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	_xf(Vector2.ZERO, 0.0, Vector2.ONE)


func _uses_damage_font(text: String) -> bool:
	var t := text.trim_prefix("+")
	return t.is_valid_float() and not t.containsn("e")


## ghost > f: vệt máu trễ (phần vừa mất, sáng) nằm sau phần máu còn lại.
func bar(x: float, y: float, w: float, f: float, col: Color, h := 5.0, ghost := -1.0) -> void:
	draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.65))
	if ghost > f:
		draw_rect(Rect2(x, y, w * clampf(ghost, 0.0, 1.0), h), Color(1.0, 0.95, 0.85, 0.9))
	draw_rect(Rect2(x, y, w * clampf(f, 0.0, 1.0), h), col)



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


## Đệ tử đang chọn: vòng ngoài dưới chân sáng lên theo nhịp + linh khí (hạt sáng màu linh căn) bốc lên từ vòng, mờ dần.
## Gọi hai lần quanh sprite: front = false vẽ vòng sáng + hạt nửa sau vòng (sau lưng), front = true vẽ hạt nửa trước.
## Chỉ hình ảnh, chạy theo clock của view (không đụng mô phỏng).
const SEL_MOTES := 18


func _draw_sel_aura(u, c: Vector2, s: float, alpha: float, front: bool) -> void:
	var el_col: Color = VK.EL_COLOR[u.el]
	var glow := el_col.lerp(Color(1.0, 0.95, 0.75), 0.45) # sáng hơn màu hành, ngả vàng
	var pulse := 0.5 + 0.5 * sin(clock * 4.0)
	var rx := 30.0 * s
	var ry_k := 0.3 # elip dẹt như bóng chân
	if not front:
		_xf(c, 0.0, Vector2(1.0, ry_k))
		# quầng sáng: nhiều vòng dày → mảnh, mờ → đậm
		for k in 3:
			var w: float = [14.0, 8.0, 3.0][k] * s
			var al: float = [0.18, 0.32, 0.95][k] * (0.7 + 0.3 * pulse) * alpha
			draw_arc(Vector2.ZERO, rx + 2.0 * s * pulse, 0, TAU, 48, Color(glow, al), w, true)
		# vòng sóng toả ra, lặp mỗi 1,2 s
		var wv := fposmod(clock / 1.2, 1.0)
		draw_arc(Vector2.ZERO, rx * (1.0 + 0.45 * wv), 0, TAU, 48, Color(glow, 0.6 * (1.0 - wv) * alpha), 2.0 * s, true)
	_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	# linh khí: mỗi hạt có góc cố định trên vòng (góc vàng), bay lên theo chu kì riêng
	for i in SEL_MOTES:
		var ang := float(i) * 2.39996 + float(u.id)
		var is_front := sin(ang) > 0.0 # nửa dưới elip = gần người xem
		if is_front != front:
			continue
		var period := 1.6 + 0.5 * fposmod(float(i) * 0.37, 1.0)
		var ph := fposmod(clock / period + float(i) / SEL_MOTES, 1.0)
		var base := c + Vector2(cos(ang) * rx * 0.9, sin(ang) * rx * 0.9 * ry_k)
		var p := base + Vector2(sin(clock * 2.0 + float(i)) * 4.0 * s * ph, -ph * 78.0 * s)
		var fade := sin(ph * PI) * alpha
		var r := (3.4 - 1.6 * ph) * s
		draw_circle(p, r * 2.4, Color(glow, 0.45 * fade)) # quầng màu linh căn
		draw_circle(p, r, Color(glow.lightened(0.7), fade)) # lõi gần trắng


## Vẽ sprite (đáy giữa ở center_bottom). Có viền tối mảnh quanh bóng nhân vật để chibi áo sáng không chìm vào nền cỏ.
## Có sheet idle (VK.idle_anim) thì vẽ khung theo đồng hồ; phase lệch nhịp để các nhân vật cùng loại không thở đồng loạt.
## kind: "idle" chạy theo đồng hồ chung + phase; "walk" chạy theo `at` (đồng hồ bước riêng của yêu), thiếu sheet walk thì
## lùi về idle rồi ảnh tĩnh.
## rim_sil: viền màu phẳng theo bóng sprite (bậc đệ tử) thay cho viền tối.
func sprite(path: String, center_bottom: Vector2, size: float, mod := Color.WHITE, rim_col := REALM_RIM[0], rim_w := SPRITE_RIM, phase := 0.0, kind := "idle", at := -1.0, rim_sil := false) -> void:
	var anim: Dictionary = VK.anim(path, kind)
	if anim.is_empty() and kind != "idle":
		anim = VK.anim(path, "idle")
		at = -1.0
	var t: Texture2D = anim.tex if not anim.is_empty() else VK.tex(path)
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
		var sil: Texture2D = _silhouette(t) if rim_sil else null
		for o in (RIM_DIRS8 if sil != null else RIM_DIRS4):
			_tex_draw(sil if sil != null else t, Rect2(r.position + o * rim_w, r.size), src, rim)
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
		var white := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		var res := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		res.blit_rect_mask(white, img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO) # trắng ở mọi điểm có alpha
		out = ImageTexture.create_from_image(res)
	_sil_cache[t] = out
	return out


func _tex_draw(t: Texture2D, r: Rect2, src: Rect2, mod: Color) -> void:
	if src.has_area():
		draw_texture_rect_region(t, r, src, mod)
	else:
		draw_texture_rect(t, r, false, mod)


## Ảnh đệ tử: mọi cảnh giới dùng chung ảnh của môn (2026-12-07); cảnh giới chỉ phân biệt bằng vòng trận pháp sau lưng.
func unit_sprite(u) -> String:
	return VK.SECT[u.sect].sprite


## Vẽ đệ tử theo cảnh giới: vòng trận pháp xoay chậm sau lưng (Trúc Cơ: vòng mây bạc ngọc; Kết Đan: vòng vàng + quả đan), vòng khí dưới chân (Trúc Cơ trở lên),
## rồi sprite chung của môn, cùng cỡ và viền tối mảnh như Luyện Khí.
func draw_unit_body(u, x: float, g: float, s: float, mod: Color) -> void:
	var rl: int = clampi(int(u.realm), 0, 2)
	var size: float = 88.0 * s * REALM_SCALE[rl]
	var a: float = mod.a
	if rl >= 1:
		# Vòng sau lưng: Trúc Cơ = vòng mây bạc ngọc (cùng nét vòng Kết Đan, khoét quả đan), Kết Đan = vòng vàng + quả đan
		var ring: Texture2D = VK.tex(AURA_TRUC_CO_BACK if rl == 1 else AURA_KET_DAN)
		if ring != null:
			var pulse := 0.85 + 0.15 * sin(clock * 2.0 + float(u.id))
			var orb := size * 1.25 * pulse
			_xf(Vector2(x, g - size * 0.5), clock * 0.4, Vector2.ONE)
			draw_texture_rect(ring, Rect2(-orb / 2.0, -orb / 2.0, orb, orb), false, Color(1, 1, 1, 0.45 * a)) # nhạt: đậm quá làm nhân vật trông mờ
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
		var foot_ring: Texture2D = VK.tex(AURA_TRUC_CO)
		if foot_ring != null:
			var fw := size * 0.95
			_xf(Vector2(x, g), 0.0, Vector2(1.0, 0.5))
			draw_texture_rect(foot_ring, Rect2(-fw / 2.0, -fw / 2.0, fw, fw), false, Color(1, 0.86, 0.5, 0.85 * a) if rl == 2 else Color(1, 1, 1, 0.75 * a))
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	var rim_col: Color = REALM_RIM[rl]
	var rim_w: float = REALM_RIM_W[rl]
	var q := int(u.get("q", 0))
	if q > 0: # viền nhân vật theo màu bậc (bóng phẳng, xem sprite rim_sil)
		rim_col = Color(VK.QUALITY[q].color, 0.95)
		rim_w = Q_RIM_W[q]
	if _pose.is_empty():
		sprite(unit_sprite(u), Vector2(x, g), size, mod, rim_col, rim_w, float(u.id) * 0.37, "idle", -1.0, q > 0)
		return
	# tuyệt kĩ: tư thế thi triển (ảnh 256², chân cùng chỗ ô idle) mờ chuyển với ô idle theo k
	var pk := clampf(float(_pose.k), 0.0, 1.0)
	if pk < 0.999: # mờ chuyển: ô idle đủ đậm bên dưới, tư thế (chưa viền) đè lên — tránh viền hai hình chồng nhau bẩn
		sprite(unit_sprite(u), Vector2(x, g), size, mod, rim_col, rim_w, float(u.id) * 0.37, "idle", -1.0, q > 0)
	var tex: Texture2D = _pose.tex
	var cb := Vector2(x, g)
	var tf := _sq != Vector2.ONE or _rot != 0.0
	if tf:
		_xf(cb, _rot, _sq)
		cb = Vector2.ZERO
	var r := Rect2(cb.x - size / 2.0, cb.y - size, size, size)
	var pm := Color(mod, mod.a * pk)
	if SPRITE_RIM > 0.0 and pm.a > 0.05 and pk >= 0.999:
		var sil: Texture2D = _silhouette(tex) if q > 0 else null
		for o in (RIM_DIRS8 if sil != null else RIM_DIRS4):
			draw_texture_rect(sil if sil != null else tex, Rect2(r.position + o * rim_w, r.size), false, Color(rim_col, rim_col.a * pm.a))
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
	if cranes == null or forest_map == "ink": # tranh thuỷ mặc đã vẽ sẵn đàn hạc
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
	if shake > 0.0:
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
	if _flash > 0.0: # chớp sáng cả sân (thiên lôi giáng): sáng gắt rồi tắt nhanh
		draw_rect(Rect2(0, 0, W, H), Color(_flash_col, 0.45 * _flash * _flash))
	_draw_hl_name()
	_draw_banner()
	_draw_hover_tip()


## Tooltip chỉ số + cảnh giới khi rê chuột lên đệ tử (chuẩn bị lẫn trong trận); ẩn khi đang kéo.
func _draw_hover_tip() -> void:
	if game == null or get_viewport().gui_is_dragging():
		return
	var lines: Array = []
	var anchor := Vector2.ZERO
	if battle != null:
		var f = battle_unit_at(_cam.affine_inverse() * hover_at) # sân đang phóng: đổi chuột về toạ độ sân
		if f == null:
			return
		lines = PlayUI.unit_tip(game, f.u, f)
		anchor = _cam * Vector2(xp(f.pos) + 30 * sc(f.row), gy(f.row) - 90 * sc(f.row))
	else:
		var u = unit_at(hover_at)
		if u == null:
			return
		lines = PlayUI.unit_tip(game, u)
		anchor = Vector2(xp(u.pos) + 30 * sc(u.row), gy(u.row) - 90 * sc(u.row))
	for i in lines.size():
		for k in TIP_GLYPH:
			lines[i] = String(lines[i]).replace(k, TIP_GLYPH[k])
	var fnt := font()
	var sizes := [14, 12, 12, 12]
	var w := 0.0
	for i in lines.size():
		w = maxf(w, fnt.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i]).x)
	var pad := 8.0
	var lh := 17.0
	var box := Rect2(anchor, Vector2(w + pad * 2, lh * lines.size() + pad * 2 - 2))
	# giữ trong khung sân: tràn phải thì lật sang trái người
	if box.end.x > W - 4:
		box.position.x = anchor.x - 60 * sc(1.0) - box.size.x
	box.position.x = clampf(box.position.x, 4, W - 4 - box.size.x)
	box.position.y = clampf(box.position.y, 4, H - 4 - box.size.y)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.065, 0.055, 0.92)
	sb.border_color = Color(GOLD, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, box)
	for i in lines.size():
		var col: Color = GOLD if i == 0 else (Color(0.93, 0.88, 0.8) if i == 1 else Color(0.85, 0.82, 0.76))
		_draw_tip_line(fnt, box.position + Vector2(pad, pad + 13 + lh * i), lines[i], sizes[i], col)


## Ký tự icon trong tooltip: ⚔ ⚡ không có glyph trong font → thay bằng † » (cùng bộ với panel Nhân vật).
const TIP_GLYPH := {"⚔": "†", "⚡": "»"}
## Màu icon chỉ số (khớp STAT_ICON của ui_play.gd).
const TIP_ICON_COL := {
	"♥": Color("#ff6b6b"), # máu
	"†": Color("#ffb347"), # công
	"»": Color("#6cc4ff"), # tốc đánh
	"➶": Color("#4fd6c0"), # tầm
	"✚": Color("#7ee07e"), # hồi máu
}


## Vẽ một dòng tooltip, icon chỉ số tô màu riêng, phần chữ còn lại màu col.
func _draw_tip_line(fnt: Font, at: Vector2, text: String, fs: int, col: Color) -> void:
	var run := ""
	var x := at.x
	for ch in text:
		if TIP_ICON_COL.has(ch):
			if run != "":
				draw_string(fnt, Vector2(x, at.y), run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
				x += fnt.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				run = ""
			draw_string(fnt, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TIP_ICON_COL[ch])
			x += fnt.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		else:
			run += ch
	if run != "":
		draw_string(fnt, Vector2(x, at.y), run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_banner() -> void:
	if banner_t <= 0.0 or banner_text == "":
		return
	var p := 1.0 - banner_t / banner_max
	var a := clampf(minf(p * 6.0, banner_t * 3.0), 0.0, 1.0)
	var s := 1.0 + (1.0 - clampf(p * 5.0, 0.0, 1.0)) * 0.6
	draw_rect(Rect2(0, H / 2.0 - 46, W, 80), Color(0, 0, 0, 0.45 * a))
	draw_set_transform(Vector2(W / 2.0, H / 2.0), 0.0, Vector2(s, s))
	draw_string_outline(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, 10, Color(0, 0, 0, 0.8 * a))
	draw_string(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, Color(banner_col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _realm_pips(c: Vector2, u) -> void:
	for i in int(u.realm):
		var p := c + Vector2((i - (u.realm - 1) / 2.0) * 12.0, 0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0)]), GOLD)


func _draw_unit_prep(u, x: float, row: float, alpha := 1.0, selected := false) -> void:
	var s := sc(row)
	var g := gy(row)
	var bob := sin(clock * 2.2 + float(u.id)) * 1.5
	q_ring(u, Vector2(x, g), s, alpha)
	if selected:
		_draw_sel_aura(u, Vector2(x, g), s, alpha, false)
	draw_unit_body(u, x, g + bob, s, haze(row, Color(1, 1, 1, alpha)))
	q_ring(u, Vector2(x, g), s, alpha, true)
	if selected:
		_draw_sel_aura(u, Vector2(x, g), s, alpha, true)
	_realm_pips(Vector2(x, g - 94 * s * REALM_SCALE[clampi(int(u.realm), 0, 2)]), u)
	if int(u.realm) == 0 and int(u.pts) > 1:
		ctext("tầng %d" % int(u.pts), Vector2(x, g - 90 * s), 10, Color(0.93, 0.88, 0.8, alpha))
	if u.pending:
		ctext("!", Vector2(x + 24 * s, g - 78 * s), 20, Color(1, 0.85, 0.4, alpha))
	if selected:
		ctext(VK.SECT[u.sect].name, Vector2(x, g + 16), 11, Color(1, 1, 1, alpha))


func _draw_prep() -> void:
	var dragging := get_viewport().gui_is_dragging()
	var z := zone_rect()
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	if dragging:
		draw_rect(z, Color(GOLD, 0.2 + 0.08 * pulse)) # mặt sân sáng nên cần đậm hơn mới thấy vùng xếp quân
		draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
		ctext("giữa sân", Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
	var f: Array = game.on_field()
	if f.is_empty() and not dragging:
		var stroke := VK.tex("res://assets/ui/brush_stroke.png")
		if stroke != null:
			# kiểu thuỷ mặc: chữ mực trên nền đất, nét cọ gạch dưới
			var hc := z.get_center()
			draw_texture_rect(stroke, Rect2(hc.x - 105, hc.y + 2, 230, 14), false, Color(1, 1, 1, 0.7))
			ctext("Bấm Chiêu mộ để nhận đệ tử", hc, 15, Color(0.2, 0.15, 0.11), false)
		else:
			ctext("Bấm Chiêu mộ để nhận đệ tử", z.get_center(), 13, Color(0.93, 0.88, 0.8))
	var drag_id := _drag_unit_id() if dragging else -1
	# vẽ theo độ sâu, kể cả bóng mờ nơi sẽ thả
	var items: Array = []
	for u in f:
		items.append([float(u.row), u, false])
	if dragging and drop_hover.get("mode", "") == "place":
		var du = game.get_unit(drag_id)
		if du != null:
			items.append([float(drop_hover.row), du, true])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		var u = it[1]
		var d: float = it[0]
		if it[2]:
			var gx := xp(float(drop_hover.pos))
			_draw_unit_prep(u, gx, d, 0.55, false)
			ctext("vị trí %.2f" % float(drop_hover.pos), Vector2(gx, gy(d) + 16), 10, GOLD)
			continue
		var a: float = (0.45 if dragging and u.id == drag_id else 1.0) * summon_fx.reveal(u.id)
		if a <= 0.0:
			continue # chưa tới lượt triệu hồi
		var merge_tgt: bool = drop_hover.get("mode", "") == "merge" and int(drop_hover.get("id", -1)) == u.id
		var mcol := _merge_col(u, drag_id) if merge_tgt else Color.TRANSPARENT
		if merge_tgt: # trận pháp hợp thành: nửa sau vòng + cột sáng sau lưng
			_draw_merge_aura(u, Vector2(xp(u.pos), gy(d)), sc(d), mcol, false)
		_draw_unit_prep(u, xp(u.pos), d, a, game.sel == u.id and not merge_tgt)
		if merge_tgt: # linh khí nửa trước + vành trước, đè lên chân
			_draw_merge_aura(u, Vector2(xp(u.pos), gy(d)), sc(d), mcol, true)
	# bảng xem trước của người sắp hợp
	if dragging and drag_id >= 0:
		if drop_hover.get("mode", "") == "merge":
			var t = game.get_unit(int(drop_hover.id))
			if t != null:
				_draw_merge_preview(t, Game.merge_preview_lines(game.merge_preview(t.id, drag_id)))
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


func _draw_battle() -> void:
	var alpha := clampf(acc / 0.1, 0.0, 1.0) if battle.over == "" else 1.0
	# Sát thương cận chiến và hiệu ứng dùng vị trí ở bước vừa xử lý.
	if battle.n == claw_tick:
		alpha = 1.0
	_alpha = alpha
	var scenes := _tk_scenes()
	var dim := 0.0
	for sc_ in scenes:
		dim = maxf(dim, float(sc_.dim))
	if dim > 0.01: # tuyệt kĩ tối sân (Ngự Lôi tụ mây)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.06, dim))
		_xf(Vector2.ZERO)
	# vẽ theo độ sâu (xa → gần) để có chiều sâu
	for v in battle.vfx: # lớp mặt đất của Địa Chấn (vết nứt, sóng, cột quake) nằm dưới chân nhân vật
		if v.kind == "dia_chan":
			_draw_dia_chan_floor(v)
		elif v.has("tran") and v.has("rt"):
			_draw_tran(v)
	for sc_ in scenes:
		sc_.draw_pass(self, "floor")
	_xf(Vector2.ZERO)
	var items: Array = []
	for u in battle.units:
		items.append([float(u.row), 0, u])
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
	for sc_ in scenes:
		sc_.draw_pass(self, "top")
	_xf(Vector2.ZERO)
	_draw_sparks()
	for f in battle.fx:
		var r: float = float(f.get("row", 1.0))
		var on_u: bool = f.get("on_unit", false)
		var p := Vector2(xp(f.pos) + f.jx, (gy(r) - 96 * sc(r) if on_u else gy(r) - 64 * sc(r)) + f.dy)
		var color := Color(f.col, clampf(f.life * 1.6, 0.0, 1.0))
		if f.get("skill", false): # tên chiêu nổi (passive_fx.callout / Actives._callout): không vẽ —
			continue # bị động không hiện tên; tên tuyệt kĩ chỉ hiện lúc phóng tới người ra chiêu (_draw_hl_name)
		if _uses_damage_font(f.text):
			_draw_damage_number(f.text, p, color, float(f.life), DAMAGE_SIZE.get(f.get("kind", ""), 22))
		else:
			ctext(f.text, p, 16 if f.big else 13, color)


func _draw_battle_unit(u, alpha := 1.0) -> void:
	if not u.alive:
		return # bị hạ: biến mất hẳn (cả bóng, vòng hành, thanh máu); hiệu ứng unit_die đã phát lúc gục
	# nội suy giữa hai bước mô phỏng: đệ tử giờ chạy trên sân
	var pl := _tk_place(u, Vector2(lerpf(float(u.get("prev_pos", u.pos)), float(u.pos), alpha), lerpf(float(u.get("prev_row", u.row)), float(u.row), alpha)))
	var d: float = pl.y
	var s := sc(d)
	var g := gy(d)
	var a := 1.0 if u.alive else 0.35
	var base_x := xp(pl.x)
	var lk := _tk_look(u) # tuyệt kĩ: tư thế thi triển, nén, ngả, nhún, bóng lướt
	var melee: bool = u.sect == "the"
	var st := _rst(u)
	var rs: float = REALM_SCALE[clampi(int(u.u.realm), 0, 2)]
	var body := 88.0 * s * rs
	var cx := base_x + _lunge(u.atk_t, 1.0, 18.0 if melee else -5.0) - _recoil(st) * s + float(lk.get("ox", 0.0))
	var by := g + (sin(clock * 2.4 + u.ord) * 1.5 if u.alive else 6.0)
	if lk.has("pose"):
		by -= float(lk.pose.hop) * 0.52 * s
	var dodge_p: float = 1.0 - st.dg / DODGE_T if st.dg > 0.0 else 1.0
	if st.dg > 0.0: # né: bóng mờ ở chỗ cũ, người lướt lùi ra sau rồi về
		sprite(unit_sprite(u.u), Vector2(cx, by), body, Color(0.75, 0.9, 1.0, 0.35 * (1.0 - dodge_p)), Color.TRANSPARENT, 0.0)
		cx -= sin(dodge_p * PI) * 16.0 * s
	bar(base_x - 26 * s, g - 98 * s * rs, 52 * s, _disp_hp(u) / u.max_hp, Color(0.44, 0.81, 0.54), 5.0, st.gh)
	q_ring(u.u, Vector2(cx, g), s, a)
	_draw_tk_cd(u, Vector2(cx, g), s, a)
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
			sprite(unit_sprite(u.u), Vector2(cx + float(gt[0]), by), body, Color(VK.EL_COLOR[u.el], float(gt[1])), Color.TRANSPARENT, 0.0)
	_sq = _squash(st)
	if float(lk.get("squash", 0.0)) != 0.0:
		var sq := float(lk.squash)
		_sq *= Vector2(1.0 + sq * 0.6, 1.0 - sq)
	_rot = -0.1 * sin((1.0 - st.ln / LEAN_T) * PI) if st.ln > 0.0 else 0.0 # ngả ra sau, xoay quanh chân
	_pose = lk.get("pose", {})
	if not _pose.is_empty():
		_rot += float(_pose.lean) * float(_pose.k)
	draw_unit_body(u.u, cx, by, s, haze(d, mod))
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


func _draw_enemy(e, alpha: float) -> void:
	var d = VK.ENEMY[e.type]
	var held_dead := _tk_dead.has(_rkey(e)) # gục vì tuyệt kĩ: vẽ như còn sống tới lúc đòn trúng trong cảnh
	var vis := bool(e.alive) or held_dead
	var pl := _tk_place(e, Vector2(lerpf(e.prev_pos, e.pos, alpha) if e.alive else e.pos, _enemy_depth(e, alpha)))
	var pos: float = pl.x
	var depth: float = pl.y
	var s := sc(depth)
	var sz: float = float(d.size) * s
	var st := _rst(e)
	var cx := ex(pos) + _lunge(e.atk_t, -1.0, 14.0) + _recoil(st) * s
	var by := gy(depth)
	var path := VK.enemy_tex(e.type)
	if e.alive and e.boss:
		cx -= _huyet_trao_lunge(e, _boss_k(path, sz)) # Huyết Trảo: lao tới
	var kind := "walk"
	var at := _walk_at(e)
	if e.type in ["nha", "thi", "vu"]:
		var elapsed := float(battle.t) + acc - float(e.get("bite_started", -1000.0))
		var bite := VK.anim(path, "bite")
		if e.alive and e.stun_t <= 0.0 and not bite.is_empty() and elapsed < float(bite.n) / bite.fps:
			kind = "bite"
			at = elapsed
		elif not _enemy_moving(e):
			kind = "idle"
			at = -1.0
	elif e.boss or e.type in ["lang", "ho", "quy"]:
		if e.alive and e.stun_t <= 0.0 and e.cd > 0.0 and (e.atk_t > 0.0 or not _enemy_moving(e)):
			var bite := VK.anim(path, "bite")
			if not bite.is_empty():
				kind = "bite"
				at = clampf(1.0 / e.aspd - e.cd + acc, 0.0, (bite.n - 1.0) / bite.fps)
		elif _enemy_moving(e):
			if not e.boss:
				kind = "stride" if e.type == "quy" else "run"
		else:
			kind = "idle"
			at = -1.0
	var beaming: bool = e.alive and e.get("beam", false) and Battle.beam_busy(e)
	if beaming: # Huyết Lang Quang: khung 1 tụ khí, khung 2 phun, khung 3 thu miệng
		var bite2 := VK.anim(path, "bite")
		if not bite2.is_empty():
			kind = "bite"
			at = (_beam_pose(e) + 0.5) / float(bite2.fps)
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
	if st.fl > 0.0: # chớp trắng (cả lúc vừa bị hạ)
		mod = Color(FLASH_MOD, mod.a)
	foot(Vector2(cx, by - 2), sz * 0.62, Color(VK.EL_COLOR[e.el], minf(mod.a, 1.0)))
	if e.get("shell_t", 0.0) > 0.0 and SkillVfx.sheet("huyen_giap", String(e.el), "boss").is_empty(): # Huyền Giáp vẽ tay khi thiếu sheet
		draw_arc(Vector2(cx, by - sz * 0.45), sz * 0.5 + sin(clock * 8.0) * 3.0, 0, TAU, 48, Color(0.5, 0.83, 1.0, 0.8), 4.0)
	_sq = _squash(st)
	var lift := _dia_chan_lift(e, sz)
	_rot = deg_to_rad(lift * 0.32 / maxf(sz * 0.85 / 225.0, 0.01)) # nhấc phần đầu (trái) lên, như demo
	if e.alive and e.boss:
		_rot += _vi_phong_rot(e) # Vĩ Phong Quét: lắc mình
	var howl = _ent_fx(e, "ho_hieu_lenh") if e.alive and e.boss else null
	if howl == null or _fx_f(howl) >= 53.0 or not _draw_howl(cx, by, sz, path, haze(depth, mod)):
		sprite(path, Vector2(cx, by - lift * 0.25), sz, haze(depth, mod), REALM_RIM[0], SPRITE_RIM, float(e.get("ord", 0)) * 0.53,
			kind, at)
	_sq = Vector2.ONE
	_rot = 0.0
	if beaming:
		_draw_beam_charge(e, cx, by, sz)
	if vis:
		var top_y := by - sz * (1.0 - _sprite_top(path)) # đỉnh thật của hình (bỏ khoảng trống trong khung)
		bar(cx - sz * 0.3, top_y - 5, sz * 0.6, _disp_hp(e) / e.max_hp, Color(0.94, 0.48, 0.42), 4.0, st.gh)
		if float(e.get("nc_t", 0.0)) > 0.0 and not _tk_hp0.has(_rkey(e)): # Nhuyễn Cân: vòng choáng váng tím
			_xf(Vector2(cx, top_y - 12), 0.0, Vector2(1.0, 0.35))
			draw_arc(Vector2.ZERO, 13.0 * s, clock * 4.0, clock * 4.0 + 4.4, 20, Color(0.85, 0.66, 0.94, 0.8), 2.0, true)
			_xf(Vector2.ZERO)
		if e.stun_t > 0.0 and e.alive and not _tk_hp0.has(_rkey(e)):
			for k in 3:
				var ang := clock * 5.0 + k * TAU / 3.0
				draw_circle(Vector2(cx + cos(ang) * 14.0, top_y - 16 + sin(ang) * 4.0), 3.0, Color(1, 0.84, 0.42))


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



## ── Huyết Lang Quang (Lang Vương) ── theo demo output/lang-vuong-chum-sang-demo-v3 (render.py).
## Miệng sói trong khung bite (toạ độ trên khung 288 px, gốc trái-trên) theo khung 0..3; khung 2 lệch phải 4 px.
const LANG_JAW := [Vector2(61, 263), Vector2(67, 262), Vector2(47, 254), Vector2(60, 265)]
const BEAM_COLS := [Color8(213, 20, 59), Color8(255, 90, 102), Color8(255, 245, 206)]


func _beam_pose(e) -> int:
	if e.beam_c > 0.0:
		return 1
	return 2 if e.beam_hold > Battle.BEAM_HOLD - 0.65 else 3


## Toạ độ màn hình của miệng sói khi boss (tâm chân cx, by, cỡ sz) ở khung pose.
func _lang_mouth(cx: float, by: float, sz: float, pose: int) -> Vector2:
	var j: Vector2 = LANG_JAW[pose] / 384.0
	return Vector2(cx - sz * 0.5 + j.x * sz, by - sz + j.y * sz)


static func _ease(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * (3.0 - 2.0 * v)


## Quả cầu huyết quang tụ ở miệng: lớn dần khi tụ khí, tắt nhanh sau khi phun. Hạt sáng xoáy hút vào tâm.
func _draw_beam_charge(e, cx: float, by: float, sz: float) -> void:
	var pose := _beam_pose(e)
	var ch: float
	if pose == 1:
		ch = _ease(1.0 - e.beam_c / Battle.BEAM_CHARGE)
	else:
		ch = 1.0 - _ease((Battle.BEAM_HOLD - e.beam_hold) / 0.45)
	if ch <= 0.01:
		return
	var k := sz / 288.0
	var c := _lang_mouth(cx, by, sz, pose)
	var r := (3.0 + 12.0 * ch) * k * (1.0 + 0.045 * sin(clock * 33.0))
	draw_circle(c, r * 2.6, Color(1.0, 0.06, 0.26, 0.18 * ch))
	draw_circle(c, r * 1.85, Color(1.0, 0.06, 0.26, 0.35 * ch))
	if pose == 1:
		for i in 24:
			var a0 := float(i) * 2.399
			var q := fposmod(float(i) * 0.137 - clock * 0.93 * (0.7 + 0.02 * i), 1.0)
			if q >= ch:
				continue
			var dd := r + q * 44.0 * k
			var ang := a0 + q * 0.65
			draw_circle(c + Vector2(cos(ang) * dd, sin(ang) * dd * 0.75), (0.65 + 1.1 * (1.0 - q)) * k * 1.4, Color8(255, 155, 104, 205))
	for l in [[1.0, Color8(217, 24, 63)], [0.8, Color8(255, 93, 84)], [0.53, Color8(255, 197, 122)], [0.29, Color8(255, 249, 221)]]:
		draw_circle(c, r * l[0], Color(l[1], ch))
	for kk in 2:
		var a := clock * 5.8 + PI * kk
		_xf(c, 0.0, Vector2(1.0, 0.8))
		draw_arc(Vector2.ZERO, r + 3.0 * k, a, a + 2.0, 12, Color8(255, 194, 133, roundi(245 * ch)), 2.0, true)
		_xf(Vector2.ZERO, 0.0, Vector2.ONE)


## Chùm sáng: vươn tới cổng trong 1/3 thời gian, giữ, rồi mảnh dần và tắt. Lõi răng cưa nhấp nháy theo clock.
func _draw_lang_beam(v, p: float) -> void:
	var depth: float = float(v.get("fr", 1.0))
	var sz: float = float(VK.ENEMY.lang_vuong.size) * sc(depth)
	var k := sz / 288.0
	var m := _lang_mouth(ex(v.from), gy(depth), sz, 2)
	var reach := _ease(p / 0.33)
	var power := reach * (1.0 - _ease((p - 0.68) / 0.3))
	if power <= 0.01:
		return
	var length := maxf(0.0, m.x - (xp(0.0) - 60.0)) * reach
	for gl in [[30.0, 0.07], [23.0, 0.09], [16.0, 0.12], [10.0, 0.16]]: # quầng mềm: chồng nhiều lớp mỏng thay cho blur
		var gc := Color(1.0, 0.05, 0.27, gl[1] * power)
		draw_line(m, m + Vector2(-length, -4.0 * k * reach), gc, maxf(1.0, 2.0 * gl[0] * power * k))
		draw_circle(m, gl[0] * power * k * 1.2, gc)
	var amps := [10.0, 6.0, 2.7]
	for ai in 3:
		var up := PackedVector2Array()
		var lo := PackedVector2Array()
		for s in 40:
			var u := float(s) / 39.0
			var half: float = 2.0 * amps[ai] * k * power * (0.48 + 0.65 * sin(u * PI * 0.6)) * (1.0 + 0.16 * sin(u * 39.0 - clock * 29.0))
			var cy := m.y - 4.0 * k * u * reach + 1.2 * k * sin(u * 18.0 - clock * 24.0) * u
			up.append(Vector2(m.x - length * u, cy - half))
			lo.append(Vector2(m.x - length * u, cy + half))
		lo.reverse()
		draw_colored_polygon(up + lo, BEAM_COLS[ai])
	if p < 0.25:
		draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.2, 0.3, 0.1 * (1.0 - p / 0.25)))

## ── Chiêu boss theo demo output/tuyet-ky-boss-phoi-hop-v4 (render.py, 30 khung/giây) ──
## Toạ độ demo tính bằng px với boss cao 148 px, đệ tử 64 px: nhân kb = chiều cao hình thật của boss / 148.
## Huyết Trảo: Lang Vương lao tới, hai dải chém chéo chữ X trên mục tiêu. Vĩ Phong Quét: Hồ Vương lắc mình, dải gió quét
## nửa elip phía trước. Cửu Vĩ Hiệu Lệnh: Hồ Vương đổi dáng hú (HOWL_PATH) + ba cung sóng âm; hồ con do battle.gd thả ở cuối sân.
## Dải dùng khung pixelfx boss_huyet_trao_hoa / boss_vi_phong_<hành> làm vân như demo.
const HOWL_PATH := "res://assets/enemies_chibi/ho_vuong_hu.png"
const HT_KU := 1.7 # Huyết Trảo: đệ tử demo 64 px → trên sân ~92·sc, phóng thêm cho to rõ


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


## Chiều cao hình thật của boss (bỏ khoảng trống khung) chia 148 px của demo.
func _boss_k(path: String, sz: float) -> float:
	return sz * (_sprite_bot(path) - _sprite_top(path)) / 148.0


## Dải lụa như ribbon() trong render.py: nền màu edge, phủ khung pixelfx (kéo theo khung bao) làm vân, lõi sáng ở giữa.
func _ribbon(pts: PackedVector2Array, widths: PackedFloat32Array, edge: Color, core: Color, alpha: float, sh: Dictionary, fi: int, core_w := 2.0) -> void:
	var n := pts.size()
	if n < 2 or alpha <= 0.0:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in n:
		var d := pts[mini(n - 1, k + 1)] - pts[maxi(0, k - 1)]
		var nr := Vector2(-d.y, d.x) / maxf(0.001, d.length())
		left.append(pts[k] + nr * widths[k])
		right.append(pts[k] - nr * widths[k])
	right.reverse()
	var poly := left + right
	draw_colored_polygon(poly, Color(edge, edge.a * alpha))
	if not sh.is_empty():
		var bb := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			bb = bb.expand(q)
		if bb.size.x > 1.0 and bb.size.y > 1.0:
			var f := clampi(fi, 0, int(sh.frames) - 1)
			@warning_ignore("integer_division")
			var src := Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
			var ts: Vector2 = sh.tex.get_size()
			var uvs := PackedVector2Array()
			for q in poly:
				uvs.append((src.position + (q - bb.position) / bb.size * src.size) / ts)
			draw_colored_polygon(poly, Color(1, 1, 1, alpha), uvs, sh.tex)
	draw_polyline(pts, Color(core, core.a * alpha), core_w, true)


## Huyết Trảo: hai dải chém chéo (khung 3–10 và 8–15), tắt dần từ khung 22 tới 34; vân double-slash màu máu.
func _draw_huyet_trao(v) -> void:
	var f := _fx_f(v)
	var alpha := clampf((34.0 - f) / 12.0, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var tr: float = float(v.get("tr", 1.0))
	var ku := HT_KU * sc(tr)
	var o := Vector2(ux(v.to), gy(tr))
	var sh := SkillVfx.sheet("huyet_trao", "Hỏa", "boss")
	var fi := roundi(clampf((f - 1.0) / 38.0, 0.0, 1.0) * (int(sh.get("frames", 1)) - 1))
	for s in 2:
		var end := clampf((f - 3.0 - 5.0 * s) / 7.0, 0.0, 1.0)
		if end < 0.05:
			continue
		var pts := PackedVector2Array()
		var ws := PackedFloat32Array()
		for k in 49:
			var u := end * k / 48.0
			var x := (-44.0 + 90.0 * u) if s == 0 else (46.0 - 90.0 * u)
			pts.append(o + Vector2(x, -87.0 + 83.0 * u) * ku)
			ws.append((1.0 + 4.5 * pow(sin(PI * u), 0.8)) * ku)
		_ribbon(pts, ws, Color8(178, 23, 48), Color8(255, 206, 167), alpha, sh, fi, 2.0 * ku)


## Vĩ Phong Quét: dải gió màu hành chạy nửa elip trước mặt boss (dưới → trước → trên) trong 18 khung, tắt từ khung 24 tới 37.
func _draw_vi_phong(v) -> void:
	var f := _fx_f(v)
	var head := clampf((f - 1.0) / 18.0, 0.0, 1.0)
	var alpha := clampf((37.0 - f) / 13.0, 0.0, 1.0)
	if head < 0.03 or alpha <= 0.0:
		return
	var e = v.get("ent")
	var type: String = String(e.type) if e != null else "ho_vuong"
	var pos: float = float(e.pos) if e != null else float(v.from)
	var row: float = float(e.row) if e != null else float(v.get("fr", 1.0))
	var path := VK.enemy_tex(type)
	var sz: float = float(VK.ENEMY[type].size) * sc(row)
	var kb := _boss_k(path, sz)
	var c := Vector2(ex(pos), gy(row) - sz * (1.0 - _sprite_bot(path))) + Vector2(-6.0, -24.0) * kb
	var pts := PackedVector2Array()
	var ws := PackedFloat32Array()
	for k in 81:
		var u := head * k / 80.0
		var th := PI * 0.5 + PI * u
		pts.append(c + Vector2(153.0 * cos(th), 58.0 * sin(th)) * kb)
		ws.append((0.6 + 8.0 * pow(sin(PI * u), 0.85)) * kb)
	var el := String(v.get("el", "Mộc"))
	var col: Color = VK.EL_COLOR.get(el, Color(0.22, 0.7, 0.57))
	var sh := SkillVfx.sheet("vi_phong", el, "boss")
	var fi := roundi(clampf((f - 1.0) / 38.0, 0.0, 1.0) * (int(sh.get("frames", 1)) - 1))
	_ribbon(pts, ws, col.darkened(0.25), col.lightened(0.75), alpha, sh, fi, 2.0 * kb)


## Góc lắc mình (rad) của boss khi Vĩ Phong Quét: ±8° trong 35 khung đầu.
func _vi_phong_rot(e) -> float:
	var v = _ent_fx(e, "vi_phong")
	return 0.0 if v == null else deg_to_rad(8.0 * sin(TAU * clampf(_fx_f(v) / 35.0, 0.0, 1.0)))


## Độ lao tới (px, về phía trái) của Lang Vương khi Huyết Trảo: 26 px demo trong 27 khung.
func _huyet_trao_lunge(e, kb: float) -> float:
	var v = _ent_fx(e, "huyet_trao")
	return 0.0 if v == null else 26.0 * kb * sin(PI * clampf(_fx_f(v) / 27.0, 0.0, 1.0))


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


## Cửu Vĩ Hiệu Lệnh: ba cung sóng âm toả lên-trái từ miệng hú (khung 2–21, 10–29, 18–37).
func _draw_hieu_lenh(v) -> void:
	var e = v.get("ent")
	if e == null or not e.alive:
		return
	var f := _fx_f(v)
	var row: float = float(e.row)
	var path := VK.enemy_tex(String(e.type))
	var sz: float = float(VK.ENEMY[e.type].size) * sc(row)
	var kb := _boss_k(path, sz)
	var m := Vector2(ex(float(e.pos)), gy(row) - sz * (1.0 - _sprite_bot(path))) + Vector2(-59.0, -109.0) * kb
	for p in 3:
		var q := (f - 2.0 - 8.0 * p) / 19.0
		if q > 0.0 and q < 1.0:
			draw_arc(m, (9.0 + 56.0 * q) * kb, deg_to_rad(190.0), deg_to_rad(252.0), 20, Color8(159, 253, 216, roundi(206 * sin(PI * q))), 2.5 * kb, true)


## ── Địa Chấn (Huyền Quy) ── port từ output/huyen-quy-dia-chan-pixelfx-v2/render.py (30 khung/giây, đòn ra ở khung 20).
## Tụ lực (s2_c > 0): boss nhấc phần đầu lên rồi dậm. Đòn ra (vfx dia_chan, sống 2,6 s): 11 vết nứt rẽ nhánh toả về
## phía trước (trái) từ chân trước boss, vệt nóng chạy theo, hai cung sóng chấn, ba cột nature/quake phun lần lượt dọc
## vết nứt, đá vụn văng và bụi bốc. Toạ độ demo (px, boss rộng 225 px) nhân k = cỡ boss trên sân / 225.
const DC_ERUPT := [[20, -8.0, 1.0, 42], [32, -188.0, 3.0, 36], [44, -368.0, 12.0, 36]] # [khung bắt đầu, dx, dy, số khung]


## Độ nhấc (px) của boss khi tụ lực Địa Chấn; 0 nếu không tụ.
func _dia_chan_lift(e, sz: float) -> float:
	var c: float = float(e.get("s2_c", 0.0))
	if c <= 0.0 or String(e.get("s2", "")) != "dia_chan" or not e.alive:
		return 0.0
	var w: float = float(Battle.S2.dia_chan.windup)
	var i := (1.0 - c / w) * 20.0 # khung demo 0..20
	return sin(PI * clampf((i - 4.0) / 16.0, 0.0, 1.0)) * 10.0 * sz * 0.85 / 225.0


## Dựng (một lần) vết nứt, đá vụn, bụi theo hạt giống cố định như demo; lưu vào v.
func _dc_build(v) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	var paths: Array = []
	var chips: Array = []
	var dust: Array = []
	for j in 11:
		var ang := (0.56 + j * 0.086) * PI
		var pts: Array = [Vector2.ZERO]
		for k in range(1, 15):
			ang += rng.randf_range(-0.21, 0.21)
			var pv: Vector2 = pts[pts.size() - 1]
			pts.append(Vector2(pv.x + cos(ang) * rng.randf_range(31.0, 43.0), pv.y + 0.31 * sin(ang) * 36.0 + rng.randf_range(-5.0, 5.0)))
		paths.append([pts, 0])
		for k in [4, 8, 10]:
			var x: float = pts[k].x
			var y: float = pts[k].y
			var twig: Array = [Vector2(x, y)]
			var sg := -1.0 if rng.randf() < 0.5 else 1.0
			for _n in 3:
				x -= rng.randf_range(8.0, 24.0)
				y += sg * rng.randf_range(4.0, 9.0)
				twig.append(Vector2(x, y))
			paths.append([twig, k])
		for k in [1, 4, 7, 10, 13]:
			chips.append([pts[k], 22 + k * 2 + rng.randi_range(0, 3), rng.randf_range(-20.0, 12.0), rng.randf_range(10.0, 32.0), rng.randf_range(2.0, 6.0)])
			dust.append([pts[k], 21 + k * 2, rng.randf_range(9.0, 22.0), rng.randf_range(-9.0, 9.0)])
	v.dc = {"paths": paths, "chips": chips, "dust": dust}


## Gốc (chân trước boss), hệ số k và khung demo hiện tại của một vfx Địa Chấn.
func _dc_frame(v) -> Array:
	if not v.has("dc"):
		_dc_build(v)
	var depth: float = float(v.get("fr", 1.0))
	var sz: float = float(VK.ENEMY.huyen_quy.size) * sc(depth)
	var k := sz * 0.85 / 225.0
	var o := Vector2(ex(v.from) - 73.0 * k, gy(depth))
	var i := 20.0 + (float(v.max) - float(v.life)) * 30.0
	return [o, k, i]


## Lớp mặt đất: vết nứt + vệt nóng, cung sóng chấn, cột quake (vẽ trước nhân vật).
func _draw_dia_chan_floor(v) -> void:
	var fr: Array = _dc_frame(v)
	var o: Vector2 = fr[0]
	var k: float = fr[1]
	var i: float = fr[2]
	var fade := clampf((85.0 - i) / 26.0, 0.0, 1.0)
	for pe in v.dc.paths:
		var pts: Array = pe[0]
		var start: int = pe[1]
		var progress := maxf(0.0, (i - 21.0) / 2.0 - start)
		for s in pts.size() - 1:
			var u := clampf(progress - s, 0.0, 1.0)
			if u <= 0.0:
				break
			var a: Vector2 = o + pts[s] * k
			var b: Vector2 = o + (pts[s] + (pts[s + 1] - pts[s]) * u) * k
			var wd := maxf(2.0, roundf(7.0 - (start + s) * 0.35)) * k
			draw_line(a, b, Color8(40, 29, 25, roundi(235 * fade)), wd)
			var heat := exp(-maxf(0.0, progress - s - 1.0) / 6.0) * fade
			draw_line(a + Vector2(0, 2 * k), b + Vector2(0, 2 * k), Color8(255, 190, 74, roundi(240 * heat)), 2.0 * k)
	for off in [0.0, 6.0]:
		var t: float = (i - 20.0 - off) / 36.0
		if t > 0.0 and t < 1.0:
			_xf(o, 0.0, Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, 520.0 * t * k, deg_to_rad(126.0), deg_to_rad(234.0), 32, Color8(255, 219, 150, roundi(195 * (1.0 - t))), 3.0 * k)
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	var sh := SkillVfx.sheet("dia_chan", "Thổ", "boss")
	if not sh.is_empty():
		for er in DC_ERUPT:
			var el := i - float(er[0])
			if el < 0.0 or el >= float(er[3]):
				continue
			var idx := roundi(el * (int(sh.frames) - 1) / (float(er[3]) - 1.0))
			var src := Rect2((idx % int(sh.cols)) * int(sh.fw), (idx / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
			var base := o + Vector2(er[1], er[2]) * k
			var size := Vector2(sh.fw, sh.fh) * k
			draw_texture_rect_region(sh.tex, Rect2(base - Vector2(size.x * 0.5, size.y), size), src)


## Lớp trên không: đá vụn văng, bụi bốc (vẽ sau nhân vật).
func _draw_dia_chan_air(v) -> void:
	var fr: Array = _dc_frame(v)
	var o: Vector2 = fr[0]
	var k: float = fr[1]
	var i: float = fr[2]
	for d in v.dc.dust:
		var t: float = (i - float(d[1])) / 27.0
		if t > 0.0 and t < 1.0:
			var rr: float = float(d[2]) * (0.4 + t) * k
			var c: Vector2 = o + (d[0] + Vector2(t * float(d[3]), -t * 20.0)) * k
			_xf(c, 0.0, Vector2(1.0, 0.5))
			var al := 108.0 * sin(PI * t) * (1.0 - t)
			draw_circle(Vector2.ZERO, rr * 1.3, Color8(211, 182, 143, roundi(al * 0.5)))
			draw_circle(Vector2.ZERO, rr, Color8(211, 182, 143, roundi(al)))
			_xf(Vector2.ZERO, 0.0, Vector2.ONE)
	for ch in v.dc.chips:
		var t: float = (i - float(ch[1])) / 19.0
		if t > 0.0 and t < 1.0:
			var p: Vector2 = o + Vector2(ch[0].x + float(ch[2]) * t, ch[0].y - 4.0 * float(ch[3]) * t * (1.0 - t)) * k
			var r: float = float(ch[4]) * k
			var al := roundi(255 * clampf((1.0 - t) * 4.0, 0.0, 1.0))
			var poly := PackedVector2Array([p + Vector2(-r, 0), p + Vector2(-k, -r), p + Vector2(r, -k), p + Vector2(k, r * 0.75)])
			draw_colored_polygon(poly, Color8(105, 78, 56, al))
			draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2]]), Color8(231, 195, 135, al), 1.0)


## Màu thân yêu theo trạng thái (thay cho vfx đồng hồ cũ): chậm = ngả lam băng, độc = ngả xanh lá, nhấp nháy nhẹ;
## vừa chậm vừa độc thì trộn hai màu. Chỉ hình ảnh.
const SLOW_MOD := Color(0.55, 0.8, 1.55)
const POISON_MOD := Color(0.6, 1.35, 0.45)


func _status_mod(e) -> Color:
	var slow: bool = e.slow_t > 0.0
	var psn: bool = float(e.get("psn_t", 0.0)) > 0.0
	if float(e.get("nc_t", 0.0)) > 0.0: # Nhuyễn Cân Tán: yếu đi — ngả tím hoa
		return Color.WHITE.lerp(Color(1.15, 0.8, 1.4), 0.5 + 0.15 * sin(clock * 3.0 + float(e.get("ord", 0))))
	if not slow and not psn:
		return Color.WHITE
	var col := SLOW_MOD.lerp(POISON_MOD, 0.5) if slow and psn else (SLOW_MOD if slow else POISON_MOD)
	var k := 0.8 + 0.2 * sin(clock * (6.0 if psn else 3.0) + float(e.get("ord", 0)))
	return Color.WHITE.lerp(col, k)


func _draw_vfx(v) -> void:
	if v.get("px", false):
		return
	var p: float = 1.0 - v.life / v.max # tiến độ 0→1
	var a: float = clampf(v.life / v.max * 1.5, 0.0, 1.0)
	var col: Color = v.col
	var fr: float = float(v.get("fr", 1.0))
	var tr: float = float(v.get("tr", 1.0))
	match v.kind:
		"kiem", "dan":
			var s := Vector2(ux(v.from) + 18, uy(fr) - 10)
			var t := Vector2(ex(v.to) - 10, ey(tr))
			var hp: float = clampf(p / 0.6, 0.0, 1.0)
			var head := s.lerp(t, hp)
			var tail := s.lerp(t, maxf(0.0, hp - 0.35))
			draw_line(tail, head, Color(col, 0.35 * a), 9.0, true)
			draw_line(tail, head, Color(1, 1, 1, a), 2.5, true)
			if p > 0.55:
				var sp := (p - 0.55) / 0.45
				draw_arc(t, 18 + sp * 10, -2.4, -0.2, 16, Color(1, 1, 1, a), 3.0, true)
		"loi":
			if p < 0.7:
				var s := Vector2(ux(v.from) + 10, uy(fr) - 30)
				var t := Vector2(ex(v.to), ey(tr))
				var pts := PackedVector2Array([s])
				for i in range(1, 6):
					pts.append(s.lerp(t, float(i) / 6) + Vector2(randf_range(-6, 6), randf_range(-12, 12)))
				pts.append(t)
				draw_polyline(pts, Color(col, 0.5 * a), 7.0, true)
				draw_polyline(pts, Color(1, 1, 0.85, a), 2.0, true)
				draw_circle(t, 10 * (1.0 - p), Color(1, 1, 0.8, 0.6 * a))
		"the":
			if p > 0.35:
				var t := Vector2(ex(v.to) - 14, ey(tr))
				var rp := (p - 0.35) / 0.65
				draw_arc(t, 8 + rp * 22, 0, TAU, 24, Color(1, 0.9, 0.6, a), 4.0 * (1.0 - rp) + 1.0, true)
				for i in 6:
					var ang := i * TAU / 6.0 + 0.3
					draw_line(t + Vector2(cos(ang), sin(ang)) * (10 + rp * 10), t + Vector2(cos(ang), sin(ang)) * (16 + rp * 18), Color(1, 0.95, 0.7, a), 2.0, true)
		"heal":
			var t := Vector2(ux(v.to), uy(tr))
			for i in 5:
				var x := t.x + (i - 2) * 9.0 + sin(p * 6.0 + i) * 3.0
				var y := t.y + 20 - p * 50 - i * 6
				draw_circle(Vector2(x, y), 3.5, Color(col, a))
				draw_line(Vector2(x - 4, y), Vector2(x + 4, y), Color(1, 1, 1, a), 1.5)
				draw_line(Vector2(x, y - 4), Vector2(x, y + 4), Color(1, 1, 1, a), 1.5)
			draw_line(Vector2(ux(v.from), uy(fr) - 10), t + Vector2(0, -10), Color(col, 0.25 * a), 3.0, true)
		"claw":
			var t := Vector2(ux(v.to) + 16, uy(tr))
			var ln := 26.0 * clampf(p * 2.5, 0.0, 1.0)
			for i in 3:
				var o := Vector2(i * 7.0 - 7.0, i * -3.0)
				draw_line(t + o + Vector2(10, -14), t + o + Vector2(10 - ln * 0.5, -14 + ln), Color(1, 0.35, 0.3, a), 3.0, true)
		"enemy_bolt": # Hắc Nha / Yêu Vu bắn từ xa: viên khí bay từ yêu tới đệ tử
			var s := Vector2(ex(v.from) - 10, ey(fr) - 6)
			var t := Vector2(ux(v.to) + 10, uy(tr))
			var hp: float = clampf(p / 0.7, 0.0, 1.0)
			var head := s.lerp(t, hp)
			draw_line(s.lerp(t, maxf(0.0, hp - 0.25)), head, Color(col, 0.45 * a), 6.0, true)
			draw_circle(head, 5.0, Color(col, a))
			draw_circle(head, 2.5, Color(1, 1, 1, a))
		"thi_boom": # Bạo Thi nổ: vòng lửa lan bán kính THI_R
			var t := Vector2(ex(v.to), ey(tr))
			var r := absf(xp(v.to + VK.THI_R) - xp(v.to)) * (0.35 + 0.65 * p)
			draw_circle(t, r, Color(col.lerp(Color(1, 0.5, 0.2), 0.5), 0.35 * a))
			draw_arc(t, r, 0, TAU, 32, Color(1, 0.85, 0.5, a), 3.0, true)
		"vu_heal": # Yêu Vu: vòng xanh lan bán kính VU_R
			var t := Vector2(ex(v.to), gy(tr))
			var r := absf(xp(v.to + VK.VU_R) - xp(v.to)) * p
			draw_arc(t, r, 0, TAU, 40, Color(col, 0.7 * a), 2.5, true)
			draw_arc(t, r * 0.6, 0, TAU, 32, Color(col, 0.35 * a), 1.5, true)
		"van_kiem":
			var t := Vector2(ex(v.to), ey(tr))
			for i in 4:
				var sx := t.x + (i - 1.5) * 12.0
				var fall := clampf(p * 1.4 - i * 0.08, 0.0, 1.0)
				var top := Vector2(sx - 30, -20).lerp(t + Vector2((i - 1.5) * 6.0, 0), fall)
				draw_line(top - Vector2(-12, -34).normalized() * 30, top, Color(col, 0.4 * a), 7.0, true)
				draw_line(top - Vector2(-12, -34).normalized() * 30, top, Color(1, 1, 1, a), 2.0, true)
		"thien_loi":
			var t := Vector2(ex(v.to), ey(tr) + 10)
			if p < 0.5:
				var pts := PackedVector2Array([Vector2(t.x + randf_range(-20, 20), 0)])
				for i in range(1, 7):
					pts.append(Vector2(t.x + randf_range(-16, 16), t.y * i / 7.0))
				pts.append(t)
				draw_polyline(pts, Color(1, 0.95, 0.6, 0.5 * a), 10.0, true)
				draw_polyline(pts, Color(1, 1, 1, a), 3.0, true)
				draw_rect(Rect2(0, 0, W, H), Color(1, 1, 0.9, 0.12 * (1.0 - p * 2.0)))
		"lang_beam":
			_draw_lang_beam(v, p)
		"huyet_trao":
			_draw_huyet_trao(v)
		"vi_phong":
			_draw_vi_phong(v)
		"ho_hieu_lenh":
			_draw_hieu_lenh(v)
		"dia_chan":
			_draw_dia_chan_air(v)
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


## Lưu Tinh Nhất Kiếm: kiếm lao xuống nhanh dần với vệt sao băng màu hành + tàn lửa; chạm đích (p = LUU_TINH_LAND)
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
		for i in n: # vệt: quầng màu hành rộng, thân sáng, lõi trắng — thon và mờ dần về đuôi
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
		col = Color(VK.EL_COLOR.get(String(v.get("el", "")), Color.WHITE))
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
	var col: Color = VK.EL_COLOR.get(String(v.get("el", "")), Color.WHITE)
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


## Vòng hồi chiêu tuyệt kĩ dưới chân (đầy, sáng = sắp dùng). Chỉ vẽ.
func _draw_tk_cd(u, c: Vector2, s: float, a: float) -> void:
	if battle == null or not u.has("tk") or not Battle.TK_ON:
		return
	var cdv: float = Actives.cd(String(u.tk), int(u.tk_lv))
	var left: float = maxf(0.0, float(u.act_next) - battle.t)
	var fill: float = clampf(1.0 - left / cdv, 0.0, 1.0)
	_xf(c, 0.0, Vector2(1.0, 0.4))
	draw_arc(Vector2.ZERO, 34.0 * s, -PI / 2.0, -PI / 2.0 + TAU, 40, Color(0, 0, 0, 0.35 * a), 3.0 * s, true)
	if fill > 0.0:
		draw_arc(Vector2.ZERO, 34.0 * s, -PI / 2.0, -PI / 2.0 + TAU * fill, 40, Color(VK.EL_COLOR[u.el], (0.95 if fill >= 0.98 else 0.6) * a), 3.0 * s, true)
	_xf(Vector2.ZERO, 0.0, Vector2.ONE)
