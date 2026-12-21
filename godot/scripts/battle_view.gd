extends Control
## Sơn môn duy nhất, 3 hàng: vẽ đội hình lúc chuẩn bị (kéo-thả tự do) và trận đấu có hiệu ứng + âm thanh.

signal finished
signal unit_clicked(unit_id: int)
signal realm_badge_clicked(unit_id: int)
signal unit_placed(unit_id: int, pos: float, depth: float)
signal unit_merged(target_id: int, donor_id: int)

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const SummonFx = preload("res://scripts/summon_fx.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Battle = preload("res://scripts/battle.gd")
const YeuFx = preload("res://scripts/yeu_fx.gd")
const _PFX = preload("res://scripts/passive_fx.gd") # chỉ đọc (kin_count) cho hình Vạn Hoa Kiếm Trận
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
var battle = null:
	set(v):
		if v == null and battle != null: # hết trận / bỏ ván (UI gán thẳng null): dọn cảnh tuyệt kĩ, node shader của cảnh
			battle = null
			_hl_reset()
			_fx_hide_all()
		battle = v
## Đồng hồ bước của từng yêu (khoá = e.ord): chỉ chạy khi yêu đang di chuyển, theo tốc độ trận × tốc độ yêu.
var _walk_t := {}
var _unit_stride := {}
var _last_stride := {}
const WALK_REF_SP := 1.5 # yêu tốc độ này phát sheet walk đúng fps gốc
var sfx = null
var forest_map := VK.BG_DEFAULT_FOREST
var _ink_scene := preload("res://scripts/ink_forest.gd").new()
var speed := 1.0
var acc := 0.0
var claw_tick := -1
var notified := false
var clock := 0.0
var drop_hover: Dictionary = {}
var hover_at := Vector2(-9999, -9999) # vị trí chuột trên sân (để hiện tooltip đệ tử); ngoài sân = -9999
var drop_at := Vector2(-9999, -9999) # điểm thả đang xét gần nhất (toạ độ sân)
var press_id := -1
var _pressed_badge := -1
var _badge_rects := {}
var shake := 0.0
var banner_text := ""
var banner_detail := ""
var _enemy_labels: Array = []
var _enemy_bars: Array[Rect2] = []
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
const HL_NAME_K := 1.1 # cỡ tên chiêu so với tên bị động
const TK_FREEZE_MAX := 0.72 # trần một lần đứng hình (giây thật)
const TK_FREEZE_MAX_FAST := 0.36 # trần ở 4×
const TK_FREEZE_MIN := 0.12
## vfx tới sau lúc ra chiêu mà cảnh vẽ thay (đạo Lục Mạch, thiên lôi giáng, tia lan).
const TK_FOLLOW := ["tk_luc_mach", "tk_ngu_loi", "tk_ngu_loi_lan", "tk_dai_canh_hit"]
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
var _cam_c := Vector2(W / 2.0, H / 2.0)
var _slow := 1.0 # hệ số tốc trận hiện tại (0 = đứng, 1 = thường)
var _alpha := 1.0 # nội suy giữa hai bước trận (cảnh đọc để đặt hiệu ứng theo người)
var _tk_add: Control = null # lớp con hoà cộng sáng của cảnh
var _tk_ui: Control = null # lớp con chữ trạng thái của cảnh
var _yeu = null # lớp con (trong _atk_sh): kĩ năng yêu thú — hồn khí + dải khí theo output/Yeu-Thu-v3 (yeu_fx.gd)
var _atk_sh: Node2D = null # lớp con: vòng chém shader của đánh thường Kiếm tu (_chem_update)
var _arrays := preload("res://scripts/tran_fx.gd").new()
var _chem: Array = [] # ColorRect dùng lại cho vòng chém
var _kv_dom: Array = [] # ColorRect ranh giới vực thường trực quanh Kiếm tu Kiếm Vực (_kv_domain, v2)
var _kv_mk: Array = [] # ColorRect (+ Label) dấu kiếm chéo "+20%" trên yêu trong vực (_kv_domain, v2)
var _ebar_y := {} # _rkey(yêu) → toạ độ y thanh máu khung trước (dấu Kiếm Vực đặt ngay trên)
var _lk_bolt: Array = [] # ColorRect cột sét Lôi Kiếp (_lk_update)
var _lk_vp: SubViewport = null # mây giông Lôi Kiếp, vẽ ở lớp sàn (_lk_floor)
var _lk_cloud: ColorRect = null
var _lb_au: Array = [] # ColorRect hào quang thường trực Lôi Bạo Thể (_lb_aura, v2)
var _vl: Array = [] # ColorRect sóng ngọc Vạn Linh Đan Hải (_vl_update)
var _vl_heal: Array = [] # ColorRect vòng hồi trên người được hồi (_vl_update)
var _dc_ring: Array = [] # ColorRect vòng hồi Dịch Cân Kinh (_dc_update)
var _dc: Dictionary = {} # _rkey(đệ tử) → trạng thái giáp Dịch Cân {cr, t0, hit, broken, last, full} (_dc_update)
var _dc_b = null # trận đang theo dõi (đổi trận thì xoá trạng thái)
var _dh: Array = [] # ColorRect nhát chém Nhất Kiếm Đoạn Hồn (_dh_update)
var _hg_ring: Array = [] # ColorRect vòng trận thường trực quanh người Hộ Giáo (_hg_aura, v2)
var _hg_av: Array = [] # [SubViewport, Sprite2D] pháp tướng vàng sau lưng người Hộ Giáo (_hg_floor, v2)
var _hg: Array = [] # ColorRect khiên + luồng Hộ Giáo Pháp Tướng (_hg_update)
var _lb: Array = [] # ColorRect vòng nổ lan Lôi Bạo Thể mỗi vfx loi_bao_hit (_lb_update)
var _bt_vp: Array = [] # [SubViewport, ColorRect] đất nứt Bàn Thạch Trấn Địa (_bt_floor)
var _bt_dust: Array = [] # ColorRect bụi Bàn Thạch (_bt_update)
var _ncm: Array = [] # ColorRect dấu dễ vỡ Nhuyễn Cân Thực Cốt (_ncm_update)
var _tld: Array = [] # ColorRect hút máu Tụ Linh Phản Sát (_tld_update)
var _ltp: Array = [] # ColorRect tia kéo Lôi Trận Hấp Dẫn (_ltp_update)
var _lmc: Array = [] # ColorRect nổ chí mạng Lục Mạch Quy Nhất (_lmc_update)
var _ct: Array = [] # mỗi vfx Chưởng Tâm Lôi: [ColorRect cánh sét, Label "Lôi ấn ×N"] (_ct_update)
var _tt: Array = [] # ColorRect Tru Tiên hoàn hồi chiêu (_tt_update)
var _tt_cut: Array = [] # ColorRect kiếm kết liễu Tru Tiên (_tt_update, v2)
var _vh: Array = [] # ColorRect ấn Vạn Hoa Kiếm Trận trên đầu Kiếm tu đang cộng hưởng (_vh_update)
var _ln: Array = [] # ColorRect Cửu Thiên Lôi Ngục: ấn sét ở hai đầu + sét giáng yêu (_ln_update)
var _bk: Array = [] # ColorRect hương Bạo Khí Đan Hương (_bk_update)
var _hpk: Array = [] # mỗi lần nạp Hộ Pháp Kim Thân: [ColorRect thanh, ColorRect chân] (_hpk_update)
var _lv: Array = [] # mỗi Kiếm tu đang Lăng Ba: [ColorRect sóng, 4 Sprite2D bóng mờ] (_lv_update)
var _lv_in: Dictionary = {} # _rkey(đệ tử) → battle.t lúc bắt đầu đứng một mình (bóng mờ hiện dần)
var _pm: Array = [] # ColorRect Phục Ma (_pm_update)
var _lt: Array = [] # ColorRect khiên Long Tượng (_lt_update)
var _dk: Array = [] # ColorRect bùng độc Độc Kinh (_dk_update)
var _kv: Array = [] # mỗi vfx Kiếm Vực: [ColorRect vòng trận, 8 ColorRect kiếm] (_kv_update)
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
	banner_detail = ""
	banner_text = text
	banner_col = col
	banner_t = dur
	banner_max = dur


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
	_bb_t = maxf(0.0, _bb_t - rdt)
	# parallax: theo chuột khi ở trong khung, cộng lắc rất chậm; làm mượt để không giật
	var target := Vector2(sin(clock * 0.21) * PARALLAX_SWAY, 0.0)
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp):
		target.x += clampf(mp.x / W * 2.0 - 1.0, -1.0, 1.0) * (1.0 - PARALLAX_SWAY)
		target.y = mp.y / H * 2.0 - 1.0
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
				var mute: bool = not PASSIVE_FX and is_passive_vfx(String(v.kind))
				if not mute:
					_vfx_sound(v)
				if mute:
					v.hid = true # tắt hình + âm bị động: các hàm _xx_update / tran_fx bỏ qua v.hid
					v.px = true # _draw_vfx cũng bỏ
				elif String(v.kind).begins_with("sk_"):
					skill_vfx.play(v)
				elif ACTIVE_FX.has(v.kind):
					_play_active(v)
				elif v.kind == "kiem" or TAM.has(v.kind): # chém ngang / đòn 3 môn tự vẽ: kéo dài cho đủ nhịp demo (0,45 s), chỉ hình ảnh
					v.life = CHEM_DUR
					v.max = CHEM_DUR
				elif YeuFx.EXT_LIFE.has(v.kind): # Tự Bạo / Hồi Phục / đánh thường yêu / Địa Chấn: kéo dài cho đủ nhịp demo Yêu Thú v3, chỉ hình ảnh
					v.life = float(YeuFx.EXT_LIFE[v.kind])
					v.max = v.life
				elif v.kind == "lang_charge": # tụ khí Huyết Lang Quang: đệm tới lúc vfx phun tới (không hở khung)
					v.pad = YeuFx.CHARGE_PAD
					v.life += v.pad
					v.max += v.pad
				elif ATTACK_FX.has(v.kind) and not ATTACK_FX[v.kind].get("custom", false) and not SkillVfx.sheet(v.kind, String(v.get("el", "")), "atk").is_empty():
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
				snd(s, randf_range(0.95, 1.05), -7.0) # lớp phủ khắc hệ: nhỏ hơn đòn chính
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
				var timeout: bool = battle.t >= battle.TIME_LIMIT
				banner_detail = "%s   ·   −%d linh mạch   ·   %s" % [
					"Hết giờ" if timeout else "Đội hình bị hạ", battle.veins_lost,
					"Ưu tiên tăng sát thương" if timeout else "Thử đưa Thể tu lên trước"]
				snd("lose")
			finished.emit()
	queue_redraw()
	if _tk_add != null:
		_tk_add.queue_redraw()
		_tk_ui.queue_redraw()


func _vfx_sound(v) -> void:
	match v.kind:
		"the": snd("hit_the")
		"tk_hong_chan": snd("ult_the", 1.12, -6.0)
		"tk_minh_vuong_phan_chan": snd("ult_the", 1.35, -4.0)
		"kiem": snd("hit_kiem")
		"loi": snd("hit_loi")
		"dan": snd("hit_dan")
		"heal", "van_linh": snd("heal")
		"claw": snd("claw", randf_range(0.8, 1.2))
		"enemy_bolt": snd("zap", randf_range(1.3, 1.5), -6.0)
		"thi_boom":
			snd("punch", 0.6)
			shake = maxf(shake, 0.4)
		"vu_heal": snd("heal", 0.8, -4.0)
		"van_kiem", "doan_hon": snd("ult_kiem")
		"thien_loi", "loi_kiep": snd("ult_loi")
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
		_hl = {"u": cu, "name": Actives.hoa_name(String(rec.skill)) if bool(cu.get("tk_hoa", false)) else String(VK.ACTIVES[rec.skill].name), "t": 0.0, "out": -1.0}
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
			_tk_flush(s.rec)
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
	if not mine and not out.has("pose") and e.get("is_unit", false) and String(e.get("tk", "")) == "the.minh_vuong" and float(e.get("tk_sh_t", 0.0)) > 0.0 and _d25_idle(unit_sprite(e)).is_empty():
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
	if not can_edit() or _pressed_badge >= 0 or _badge_at(at) >= 0:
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
	var blk = blocked_candidate(at, did) # Giữ lý do khi rê chuột, báo con trỏ không thể thả.
	if blk != null:
		drop_hover = {"mode": "blocked", "id": blk.id, "unit": did}
		return false
	if zone_rect().has_point(at):
		drop_hover = {"mode": "place", "pos": game.snap_pos(pos_from_x(at.x)), "row": depth_from_y(at.y), "unit": did}
		return true
	return false


func _drop_data(at: Vector2, data) -> void:
	if not _can_drop_data(at, data):
		return
	var h := drop_hover
	drop_hover = {}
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
const DAMAGE_SIZE := {"crit": 30, "khac": 28, "": 22, "bi": 18, "hurt": 19, "heal": 19}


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
	if fill > 0:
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


## Hộ Giáo Pháp Tướng (output/ho-giao-demo-v1, shader ho_giao): vfx "ho_giao" (from = người Hộ Giáo, to = đồng đội được che,
## sống HG_DUR) → khiên vàng trên đồng đội + luồng sáng chạy về người Hộ Giáo. Demo: ảnh nhân vật cao 220 px, khung 768×384
## quanh tâm ảnh đồng đội (528,192), người Hộ Giáo bên trái 354 px; ở đây khung nới để chứa người Hộ Giáo ở bất kì đâu.
## v2 (output/ho-giao-demo-v2): thêm vòng trận vàng thường trực (shader ho_giao_ring, bán kính = bán kính che 1,5) và pháp tướng
## vàng (ảnh người Hộ Giáo qua shader ho_giao_avatar, cao 320/207 ảnh thật, lệch (−36,−193) so với chân, render SubViewport, vẽ
## ở lớp sàn sau lưng nhân vật) quanh mỗi đệ tử còn sống có thần thông ho_giao trong trận; cả hai loé khi vừa che đòn (pulse theo
## vfx ho_giao gần nhất có ent = người đó). Khiên (ho_giao.gdshader) không đổi so với v1; luồng nối đồng đội → người Hộ Giáo tắt
## (uniform link = 0, không vẽ dây liên kết giữa đồng đội).
const HG_DUR := 0.8
const HG_RING := "res://assets/fx/shader/ho_giao_ring.gdshader"
const HG_AVATAR := "res://assets/fx/shader/ho_giao_avatar.gdshader"


## Người Hộ Giáo đang đứng trong trận: [[đệ tử, pulse], ...].
func _hg_guards() -> Array:
	var out: Array = []
	if battle == null:
		return out
	for u in battle.units:
		if not u.alive or String(u.get("ult", "")) != "ho_giao":
			continue
		var age := 99.0
		for v in battle.vfx:
			if v.kind == "ho_giao" and v.get("ent") == u:
				age = minf(age, float(v.max) - float(v.life))
		out.append([u, exp(-absf(age - 0.49) * 9.0)])
	return out


func _hg_aura() -> void:
	var gs := _hg_guards()
	while _hg_ring.size() < gs.size():
		if not ResourceLoader.exists(HG_RING):
			return
		_hg_ring.append(_kv_rect(HG_RING))
	var r: float = float(VK.ULTS.ho_giao.r)
	for n in _hg_ring.size():
		var cr: ColorRect = _hg_ring[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n][0]
		var row: float = float(u.row)
		var kr := r * 76.0 / 321.0 # vòng trận khớp bán kính che
		var kc := 88.0 * sc(row) / 207.0 # theo cỡ ảnh nhân vật
		var feet := Vector2(ux(float(u.pos)), gy(row))
		cr.size = Vector2(700, 456) * kr
		cr.position = feet - Vector2(350, 362) * kr
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("pulse", gs[n][1])
		mt.set_shader_parameter("hoff", Vector2(36, 222) * kc / kr)


func _hg_floor() -> void:
	var gs := _hg_guards()
	while _hg_av.size() < gs.size():
		if not ResourceLoader.exists(HG_AVATAR):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị cộng/nhân alpha hai lần
		sh.code = (load(HG_AVATAR) as Shader).code.replace("render_mode unshaded, blend_add;", "render_mode unshaded, blend_disabled;")
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		var sp := Sprite2D.new()
		sp.centered = false
		sp.region_enabled = true
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := ShaderMaterial.new()
		m.shader = sh
		sp.material = m
		vp.add_child(sp)
		add_child(vp)
		_hg_av.append([vp, sp])
	_xf(Vector2.ZERO)
	for n in gs.size():
		var u = gs[n][0]
		var row: float = float(u.row)
		var kc := 88.0 * sc(row) / 207.0
		var an: Dictionary = VK.anim(unit_sprite(u), "idle")
		var tex: Texture2D
		var reg: Rect2
		var grid := Vector2.ONE
		if not an.is_empty():
			var fr: int = posmod(int(floor(clock * float(an.fps))), int(an.n))
			tex = an.tex
			reg = Rect2((fr % int(an.cols)) * float(an.w), (fr / int(an.cols)) * float(an.h), float(an.w), float(an.h))
			grid = Vector2(float(tex.get_width()) / float(an.w), float(tex.get_height()) / float(an.h))
		else:
			tex = VK.tex(unit_sprite(u))
			if tex == null:
				continue
			reg = Rect2(Vector2.ZERO, tex.get_size())
		var hgt := 320.0 * kc
		var wdt := hgt * reg.size.x / reg.size.y
		var vp: SubViewport = _hg_av[n][0]
		var sp: Sprite2D = _hg_av[n][1]
		vp.size = Vector2i(maxi(8, ceili(wdt)), maxi(8, ceili(hgt)))
		sp.texture = tex
		sp.region_rect = reg
		sp.scale = Vector2.ONE * hgt / reg.size.y
		var mt: ShaderMaterial = sp.material
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("pulse", gs[n][1])
		mt.set_shader_parameter("grid", grid)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := Vector2(ux(float(u.pos)), gy(row)) + Vector2(-36.0, -193.0 + 4.0 * sin(clock * 2.0)) * kc
		draw_texture_rect(vp.get_texture(), Rect2(c - Vector2(wdt, hgt) * 0.5, Vector2(wdt, hgt)), false)
const HG_SHADER := "res://assets/fx/shader/ho_giao.gdshader"


func _hg_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "ho_giao" and not v.get("hid", false):
				live.append(v)
	while _hg.size() < live.size():
		var sh: Shader = _hg[0].material.shader if not _hg.is_empty() else load(HG_SHADER)
		if sh == null:
			return
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		mt.shader = sh
		cr.material = mt
		_atk_sh.add_child(cr)
		_hg.append(cr)
	for i in _hg.size():
		var cr: ColorRect = _hg[i]
		if i >= live.size():
			cr.visible = false
			continue
		var v = live[i]
		var age: float = float(v.max) - float(v.life)
		var fr: float = float(v.get("fr", 1.0))
		var tr: float = float(v.get("tr", 1.0))
		var k := 88.0 * sc(tr) / 220.0 # px sân / px demo (theo cỡ ảnh đồng đội)
		var c := Vector2(ux(float(v.to)), gy(tr) - 44.0 * sc(tr))
		var g := Vector2(ux(float(v.from)), gy(fr) - 44.0 * sc(fr))
		var gp := (g - c) / k
		var lo := Vector2(minf(-240.0, gp.x - 70.0), minf(-192.0, gp.y - 70.0))
		var hi := Vector2(maxf(240.0, gp.x + 70.0), maxf(192.0, gp.y + 70.0))
		cr.visible = age >= 0.0 and age < HG_DUR
		cr.position = c + lo * k
		cr.size = (hi - lo) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", age)
		mt.set_shader_parameter("extent", hi - lo)
		mt.set_shader_parameter("anchor", -lo)
		mt.set_shader_parameter("gpos", gp)


## Lôi Kiếp (thần thông Lôi tu, output/loi-kiep-demo-v1, shader loi_kiep_cloud / loi_kiep_bolt): mỗi yêu trúng một vfx "loi_kiep"
## (ent = yêu, seed, sống 1,42 s) → mây giông phủ cả sân (một lớp theo vfx mới nhất, SubViewport nửa độ phân giải, vẽ ở lớp sàn —
## _lk_floor) + cột sét từ mép trên sân giáng xuống chân yêu trong LK_BOLT s (_lk_update). Demo: Lôi tu rộng 202 px, khung sét
## 252 px ngang. Chữ "Lôi Kiếp!" dùng add_fx của trận; pha tụ mây trước đòn và yêu loé tím của gói không port.
const LK_BOLT := 0.76
const LK_CLOUD := "res://assets/fx/shader/loi_kiep_cloud.gdshader"
const LK_SHADER := "res://assets/fx/shader/loi_kiep_bolt.gdshader"


func _lk_live() -> Array:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_kiep" and not v.get("hid", false):
				live.append(v)
	return live


func _lk_floor() -> void:
	var age := INF
	for v in _lk_live():
		age = minf(age, float(v.max) - float(v.life))
	if age == INF or age >= 1.42:
		return
	if _lk_vp == null:
		if not ResourceLoader.exists(LK_CLOUD):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị nhân alpha hai lần
		sh.code = (load(LK_CLOUD) as Shader).code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		_lk_vp = SubViewport.new()
		_lk_vp.transparent_bg = true
		_lk_vp.disable_3d = true
		_lk_vp.size = Vector2i(480, 240)
		_lk_cloud = ColorRect.new()
		_lk_cloud.size = Vector2(480, 240)
		var m := ShaderMaterial.new()
		m.shader = sh
		_lk_cloud.material = m
		_lk_vp.add_child(_lk_cloud)
		add_child(_lk_vp)
	(_lk_cloud.material as ShaderMaterial).set_shader_parameter("age", maxf(age, 0.0))
	_lk_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_xf(Vector2.ZERO)
	draw_texture_rect(_lk_vp.get_texture(), Rect2(0, 0, W, W * 0.5), false)


func _lk_update() -> void:
	var live: Array = []
	for v in _lk_live():
		if float(v.max) - float(v.life) < LK_BOLT:
			live.append(v)
	while _lk_bolt.size() < live.size():
		if not ResourceLoader.exists(LK_SHADER):
			return
		_lk_bolt.append(_kv_rect(LK_SHADER))
	for n in _lk_bolt.size():
		var cr: ColorRect = _lk_bolt[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var row: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(row) / 202.0
		var ft := Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(row))
		var foot: float = maxf(ft.y, 40.0) / k # chân yêu tính từ mép trên sân, px demo
		var ext := Vector2(252.0, foot + 40.0)
		cr.visible = t >= 0.0
		cr.size = ext * k
		cr.position = Vector2(ft.x - 126.0 * k, 0.0)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("seed", float(v.get("seed", 3.0)))
		mt.set_shader_parameter("foot", foot)
		mt.set_shader_parameter("extent", ext)


## Vạn Linh Đan Hải (thần thông Đan sư, output/van-linh-dan-hai-demo-v1, shader van_linh_sea / van_linh_heal): vfx "van_linh"
## (ent = Đan sư, sống 2,1 s) → ba sóng ngọc lan khắp sân từ chân Đan sư + hoa sen ở tâm (khung = cả sân, k theo ảnh rộng
## 194 px demo); mỗi đồng đội được hồi một vfx "van_linh_heal" (ent = người đó, sống 1,75 s) → vòng ngọc dưới chân + đốm sáng
## bay lên (ảnh rộng 178). Chữ "Vạn Linh!" và số hồi dùng add_fx/add_num của trận; vệt vàng trên thanh máu của gói không port.
func _vl_update() -> void:
	var seas: Array = []
	var heals: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "van_linh" and not v.get("hid", false):
				seas.append(v)
			elif v.kind == "van_linh_heal" and not v.get("hid", false):
				heals.append(v)
	var sea_sh := "res://assets/fx/shader/van_linh_sea.gdshader"
	var heal_sh := "res://assets/fx/shader/van_linh_heal.gdshader"
	if not ResourceLoader.exists(sea_sh) or not ResourceLoader.exists(heal_sh):
		return
	while _vl.size() < seas.size():
		_vl.append(_kv_rect(sea_sh))
	while _vl_heal.size() < heals.size():
		_vl_heal.append(_kv_rect(heal_sh))
	for n in _vl.size():
		var cr: ColorRect = _vl[n]
		cr.visible = n < seas.size()
		if not cr.visible:
			continue
		var v = seas[n]
		var u = v.get("ent")
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var k := 88.0 * sc(row) / 194.0
		var ft := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row))
		cr.position = Vector2.ZERO
		cr.size = Vector2(W, H)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", float(v.max) - float(v.life))
		mt.set_shader_parameter("origin", ft / k)
		mt.set_shader_parameter("extent", Vector2(W, H) / k)
	for n in _vl_heal.size():
		var cr: ColorRect = _vl_heal[n]
		cr.visible = n < heals.size()
		if not cr.visible:
			continue
		var v = heals[n]
		var o = v.get("ent")
		var row: float = float(o.row) if o != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(row) / 178.0
		var ft := Vector2(ux(float(o.pos) if o != null else float(v.to)), gy(row))
		cr.size = Vector2(218, 252) * k
		cr.position = ft - Vector2(109, 203) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Dịch Cân Kinh (bị động Thể tu, output/dich-can-kinh-demo-v1, shader van_linh_heal — trùng healing.gdshader của gói — và
## dich_can_armor): vfx "dich_can" (ent = Thể tu, amt = giáp nhận, sống 1,75 s) → vòng hồi ngọc dưới chân (×1,51) + giáp vàng bao
## người, giữ tới khi u.shield về 0 (rồi vỡ văng DC_BREAK s). Trúng đòn = giáp giảm so với khung trước → loé. Sáng theo giáp
## còn lại / giáp lúc nhận. Thời gian theo battle.t. Demo: ảnh Thể tu rộng 242 px, giáp 442×420 quanh tâm khung ảnh. Chữ "+N máu"
## dùng add_num của trận; nhãn "Giáp N" và thanh giáp của gói không port.
const DC_BREAK := 0.68


func _dc_update() -> void:
	if battle != _dc_b:
		for key in _dc:
			(_dc[key].cr as ColorRect).queue_free()
		_dc.clear()
		_dc_b = battle
	var heal_sh := "res://assets/fx/shader/van_linh_heal.gdshader"
	var arm_sh := "res://assets/fx/shader/dich_can_armor.gdshader"
	if not ResourceLoader.exists(heal_sh) or not ResourceLoader.exists(arm_sh):
		return
	var rings: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind != "dich_can" or v.get("ent") == null or v.get("hid", false):
				continue
			var age: float = float(v.max) - float(v.life)
			rings.append(v)
			var key = _rkey(v.ent)
			if not _dc.has(key) or float(_dc[key].t0) < float(battle.t) - age - 1e-4: # lần nhận giáp mới
				var st: Dictionary = _dc.get(key, {})
				if st.is_empty():
					st.cr = _kv_rect(arm_sh)
				st.t0 = float(battle.t) - age
				st.hit = -10.0
				st.broken = -1.0
				st.full = maxf(float(v.get("amt", 1.0)), float(v.ent.get("shield", 0.0)))
				st.last = float(v.ent.get("shield", 0.0))
				st.u = v.ent
				_dc[key] = st
	while _dc_ring.size() < rings.size():
		_dc_ring.append(_kv_rect(heal_sh))
	for n in _dc_ring.size():
		var cr: ColorRect = _dc_ring[n]
		cr.visible = n < rings.size()
		if not cr.visible:
			continue
		var u = rings[n].ent
		var row: float = float(u.row)
		var k := 88.0 * sc(row) / 242.0 * 1.51
		cr.size = Vector2(218, 252) * k
		cr.position = Vector2(ux(float(u.pos)), gy(row)) - Vector2(109, 203) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(rings[n].max) - float(rings[n].life))
	var now: float = float(battle.t) if battle != null else 0.0
	for key in _dc:
		var st: Dictionary = _dc[key]
		var cr: ColorRect = st.cr
		var u = st.u
		var sh: float = float(u.get("shield", 0.0)) if u.alive else 0.0
		if float(st.broken) < 0.0:
			if sh < float(st.last) - 1e-4:
				st.hit = now
			if sh <= 1e-4:
				st.broken = now
		st.last = sh
		var gone: bool = float(st.broken) >= 0.0 and now - float(st.broken) >= DC_BREAK
		cr.visible = not gone and u.alive
		if not cr.visible:
			continue
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 242.0
		cr.size = Vector2(442, 420) * k
		cr.position = Vector2(ux(float(u.pos)), gy(row) - size * 0.5) - cr.size * 0.5
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", now - float(st.t0))
		mt.set_shader_parameter("hit", now - float(st.hit))
		mt.set_shader_parameter("strength", clampf(sh / maxf(float(st.full), 1e-4), 0.0, 1.0))
		mt.set_shader_parameter("fracture", now - float(st.broken) if float(st.broken) >= 0.0 else -1.0)


## Nhất Kiếm Đoạn Hồn (thần thông Kiếm tu, output/nhat-kiem-doan-hon-demo-v1, shader doan_hon): vfx "doan_hon" (ent = yêu bị chém,
## sống DH_DUR) → nhát chém cong ở tâm thân yêu, bám theo yêu. Demo: Kiếm tu rộng 222 px, khung 742×480 quanh tâm thân yêu.
## Chữ "Đoạn Hồn!" dùng add_fx của trận; yêu loé đỏ do phản ứng nhận đòn sẵn có; nhún người Kiếm tu của gói không port.
const DH_DUR := 0.76
const DH_SHADER := "res://assets/fx/shader/doan_hon.gdshader"


func _dh_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "doan_hon" and not v.get("hid", false):
				live.append(v)
	while _dh.size() < live.size():
		if not ResourceLoader.exists(DH_SHADER):
			return
		_dh.append(_kv_rect(DH_SHADER))
	for n in _dh.size():
		var cr: ColorRect = _dh[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(tr) / 222.0
		var c := Vector2(ex(float(e.pos) if e != null else float(v.to)), ey(tr))
		cr.visible = t >= 0.0 and t < DH_DUR
		cr.size = Vector2(742, 480) * k
		cr.position = c - Vector2(371, 240) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("height", 240.0)


## Bàn Thạch Trấn Địa (thần thông Thể tu, output/ban-thach-tran-dia-demo-v1): vfx "ban_thach" (ent = Thể tu, r = bán kính, sống
## BT_DUR) → đất nứt nóng đỏ + sóng chấn dưới chân (shader ban_thach_fault qua SubViewport, vẽ ở lớp sàn — _bt_floor), vành bụi
## trên nhân vật (ban_thach_dust — _bt_update), 52 hòn đá văng (_bt_rocks). Demo: bán kính r = 300 px → k = r·76/300.
## Chữ "Trấn Địa!" dùng add_fx của trận; nhảy dậm trước đòn và sao choáng của gói không port (trận ra hiệu ứng lúc trúng).
const BT_DUR := 2.6
const BT_FAULT := "res://assets/fx/shader/ban_thach_fault.gdshader"
const BT_DUST := "res://assets/fx/shader/ban_thach_dust.gdshader"


func _bt_live() -> Array:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "ban_thach" and not v.get("hid", false):
				live.append(v)
	return live


## Chỗ dậm (chân Thể tu) và hệ số demo px → px sân.
func _bt_at(v) -> Array:
	var u = v.get("ent")
	var row: float = float(u.row) if u != null else float(v.fr)
	var p := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row))
	return [p, float(v.get("r", 1.2)) * 76.0 / 300.0]


func _bt_floor() -> void:
	var live := _bt_live()
	while _bt_vp.size() < live.size():
		if not ResourceLoader.exists(BT_FAULT):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị nhân alpha hai lần
		sh.code = (load(BT_FAULT) as Shader).code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		var cr := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = sh
		cr.material = m
		vp.add_child(cr)
		add_child(vp)
		_bt_vp.append([vp, cr])
	_xf(Vector2.ZERO)
	for n in live.size():
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var at := _bt_at(v)
		var k: float = at[1]
		var vp: SubViewport = _bt_vp[n][0]
		var cr: ColorRect = _bt_vp[n][1]
		var sz := Vector2i(clampi(ceili(720.0 * k), 32, 1024), clampi(ceili(312.0 * k), 16, 448))
		vp.size = sz
		cr.size = Vector2(sz)
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		draw_texture_rect(vp.get_texture(), Rect2(at[0] - Vector2(360, 156) * k, Vector2(720, 312) * k), false)


func _bt_update() -> void:
	var live := _bt_live()
	while _bt_dust.size() < live.size():
		if not ResourceLoader.exists(BT_DUST):
			return
		_bt_dust.append(_kv_rect(BT_DUST))
	for n in _bt_dust.size():
		var cr: ColorRect = _bt_dust[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var at := _bt_at(v)
		var k: float = at[1]
		cr.visible = t < 1.27
		cr.size = Vector2(772, 354) * k
		cr.position = at[0] - Vector2(386, 209) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


func _bt_rocks() -> void:
	_xf(Vector2.ZERO)
	for v in _bt_live():
		var t: float = float(v.max) - float(v.life)
		if t > 1.0:
			continue
		var at := _bt_at(v)
		var o: Vector2 = at[0]
		var k: float = at[1]
		for i in 52:
			var a := i * 2.4
			var sd := fposmod(i * 0.618, 1.0)
			var w := (t - 0.18 * sd) / (0.32 + 0.48 * fposmod(i * 0.37, 1.0))
			if w < 0.0 or w > 1.0:
				continue
			var pt := o + (Vector2(cos(a), sin(a) * 0.39) * (40.0 + sd * 119.0 + w * 156.0) - Vector2(0, 4.0 * w * (1.0 - w) * (31.0 + sd * 101.0))) * k
			var rock := PackedVector2Array()
			for j in 5:
				rock.append(pt + Vector2.from_angle(j * TAU / 5.0 + i + w * 6.0) * (3.0 + sd * 7.0) * k * Vector2(1.0, 0.7))
			draw_colored_polygon(rock, Color("633d29"))
			draw_polyline(PackedVector2Array([rock[0], rock[1], rock[2]]), Color("ffc070"), maxf(1.0, 1.6 * k * 2.0), true)


## Nhuyễn Cân Thực Cốt (Hoá Nhuyễn Cân, output/nhuyen-can-thuc-cot-demo-v1, shader nhuyen_can_mark): vfx "nhuyen_can_mark" (ent = yêu
## bị đánh dấu, sống = thời hạn khuếch đại) → dấu dễ vỡ bám theo yêu; tắt khi yêu gục / hết khuếch đại; mỗi yêu chỉ vẽ dấu mới
## nhất. Demo: yêu rộng 199 px, khung 326×374, tâm thân (163,210), chân thấp hơn tâm 0,32 × rộng.
func _ncm_update() -> void:
	var live: Array = []
	if battle != null:
		var seen := {}
		for i in range(battle.vfx.size() - 1, -1, -1):
			var v = battle.vfx[i]
			if v.kind != "nhuyen_can_mark":
				continue
			var e = v.get("ent")
			if e == null or not e.alive or Actives.amp(e) <= 0.0 or seen.has(e.ord):
				continue
			seen[e.ord] = true
			live.append(v)
	while _ncm.size() < live.size():
		var sh := "res://assets/fx/shader/nhuyen_can_mark.gdshader"
		if not ResourceLoader.exists(sh):
			return
		_ncm.append(_kv_rect(sh))
	for n in _ncm.size():
		var cr: ColorRect = _ncm[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.ent
		var tr: float = float(e.row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 199.0
		cr.visible = t >= 0.0
		cr.size = Vector2(326, 374) * k
		cr.position = Vector2(ex(float(e.pos)), gy(tr) - 0.32 * sz) - Vector2(163, 210) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("life", float(v.max))


## Tụ Linh Phản Sát (Hoá Tụ Linh, output/tu-linh-phan-sat-demo-v1, shader tu_linh_drain): vfx "tu_linh_drain" (ent = yêu bị hút,
## sống TLD_DUR) → hoa máu xoáy vào tâm thân yêu. Demo: yêu rộng 220 px, khung 360×356 quanh tâm. Trận đồ vẫn do cảnh
## tuyệt kĩ Tụ Linh vẽ (lotus.gdshader của gói không dùng).
const TLD_DUR := 0.77
const TLD_SHADER := "res://assets/fx/shader/tu_linh_drain.gdshader"


func _tld_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tu_linh_drain":
				live.append(v)
	while _tld.size() < live.size():
		if not ResourceLoader.exists(TLD_SHADER):
			return
		_tld.append(_kv_rect(TLD_SHADER))
	for n in _tld.size():
		var cr: ColorRect = _tld[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 220.0
		cr.visible = t >= 0.0 and t < TLD_DUR
		cr.size = Vector2(360, 356) * k
		cr.position = Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(tr) - sz * 0.45) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


## Lôi Trận Hấp Dẫn (Hoá Lôi Trận, output/loi-tran-hap-dan-demo-v1, shader loi_tran_pull): vfx "loi_tran_pull" (ent = Lôi tu,
## tgt = yêu bị kéo, sống LTP_DUR) → tia sét từ tay Lôi tu tới tâm thân yêu, bám hai đầu. Demo: Lôi tu rộng 211 px, tay ở
## (58,−49) so với tâm khung ảnh; khung tia (reach+120)×148, gốc (60,74). Trận đồ vẫn do cảnh tuyệt kĩ Lôi Trận vẽ
## (field.gdshader của gói không dùng).
const LTP_DUR := 0.43
const LTP_SHADER := "res://assets/fx/shader/loi_tran_pull.gdshader"


func _ltp_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_tran_pull":
				live.append(v)
	while _ltp.size() < live.size():
		if not ResourceLoader.exists(LTP_SHADER):
			return
		_ltp.append(_kv_rect(LTP_SHADER))
	for n in _ltp.size():
		var cr: ColorRect = _ltp[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var o = v.get("tgt")
		var fr: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var tr: float = float(o.row) if o != null else float(v.get("tr", 1.0))
		var size := 88.0 * sc(fr)
		var k := size / 211.0
		var a := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(fr) - size * 0.5) + Vector2(58, -49) * k
		var b := Vector2(ex(float(o.pos) if o != null else float(v.to)), ey(tr))
		var reach := maxf(20.0, a.distance_to(b) / k)
		cr.visible = t >= 0.0 and t < LTP_DUR
		cr.size = Vector2(reach + 120.0, 148.0) * k
		cr.pivot_offset = Vector2(60, 74) * k # gốc tia
		cr.position = a - cr.pivot_offset
		cr.rotation = a.angle_to_point(b)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("reach", reach)
		mt.set_shader_parameter("seed", float(n) * 17.0)


## Lục Mạch Quy Nhất (Hoá Lục Mạch, output/luc-mach-quy-nhat-demo-v1, shader luc_mach_crit): vfx "luc_mach_crit" (to/tr = đích đạo
## cuối, ent = yêu đó để lấy cỡ, sống LMC_DUR) → nổ chí mạng ở tâm thân yêu. Demo: yêu rộng 236 px, khung 460×420 quanh tâm.
## Tia kiếm vẫn do cảnh tuyệt kĩ vẽ (tk_scene._s_luc_mach); beam.gdshader của gói không dùng.
const LMC_DUR := 0.8
const LMC_SHADER := "res://assets/fx/shader/luc_mach_crit.gdshader"


func _lmc_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "luc_mach_crit":
				live.append(v)
	while _lmc.size() < live.size():
		if not ResourceLoader.exists(LMC_SHADER):
			return
		_lmc.append(_kv_rect(LMC_SHADER))
	for n in _lmc.size():
		var cr: ColorRect = _lmc[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var tr: float = float(v.get("tr", 1.0))
		var e = v.get("ent")
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 236.0
		cr.visible = t >= 0.0 and t < LMC_DUR
		cr.size = Vector2(460, 420) * k
		cr.position = Vector2(ex(float(v.to)), gy(tr) - sz * 0.45) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


## Chưởng Tâm Lôi (output/chuong-tam-loi-demo-v1, shader chuong_tam_loi): vfx "chuong_tam_loi" (ent = Lôi tu, n = số lôi ấn dồn,
## sống CT_DUR) → chữ "Lôi ấn ×N" bật lên trên đầu, hai bên cánh sét tím + tia vàng. Demo: ảnh cao 224 px, chữ cỡ 36 ở
## 140 px trên tâm ảnh rồi bay thêm 62 px; khung sét 456×122 quanh tâm chữ, khoảng hở = nửa rộng chữ + lề.
const CT_DUR := 1.4
const CT_SHADER := "res://assets/fx/shader/chuong_tam_loi.gdshader"
const CT_FONT := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")
const CT_SIZE := 18 # cỡ chữ trên sân (demo 36 ở người cao 224 — thu theo người thì quá nhỏ)


func _ct_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "chuong_tam_loi" and not v.get("hid", false):
				live.append(v)
	while _ct.size() < live.size():
		if not ResourceLoader.exists(CT_SHADER):
			return
		var lb := Label.new()
		lb.add_theme_font_override("font", CT_FONT)
		lb.add_theme_font_size_override("font_size", CT_SIZE)
		lb.add_theme_color_override("font_color", Color("ffdf74"))
		lb.add_theme_color_override("font_outline_color", Color("2a1241"))
		lb.add_theme_constant_override("outline_size", 5)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fl := _kv_rect(CT_SHADER)
		_atk_sh.add_child(lb) # sau cánh sét: chữ nằm trên
		_ct.append([fl, lb])
	for n in _ct.size():
		var fl: ColorRect = _ct[n][0]
		var lb: Label = _ct[n][1]
		if n >= live.size():
			fl.visible = false
			lb.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var kf := float(CT_SIZE) / 36.0 # cánh sét theo cỡ chữ
		var anchor := Vector2(ux(pos), gy(row) - size * 0.5) - Vector2(0, (140.0 + 20.0 * smoothstep(0.0, 0.15, t)) * k + 42.0 * kf * smoothstep(0.13, 1.37, t))
		lb.text = "Lôi ấn ×%d" % int(v.get("n", 0))
		var tw: float = CT_FONT.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, CT_SIZE).x
		lb.size = Vector2(tw + 40.0, CT_SIZE * 2.0)
		lb.pivot_offset = lb.size * 0.5
		lb.position = anchor - lb.pivot_offset
		lb.scale = Vector2.ONE * (0.74 + 0.36 * smoothstep(0.0, 0.1, t) - 0.10 * smoothstep(0.1, 0.24, t))
		lb.modulate.a = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.94, 1.4, t))
		lb.visible = t >= 0.0 and t < CT_DUR
		fl.visible = t >= 0.0 and t < 1.25
		fl.size = Vector2(456, 122) * kf
		fl.position = anchor - fl.size * 0.5
		var mt: ShaderMaterial = fl.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("gap", tw * 0.5 / kf + 9.0)


## Tru Tiên Kiếm Ý (output/tru-tien-demo-v1, shader tru_tien): vfx "tru_tien" (ent = Kiếm tu được hoàn hồi chiêu, sống TT_DUR)
## → vòng kiếm khí lam xoay ngược + ấn kiếm vàng bay lên. Demo: ảnh cao 224 px, khung 540×480, tâm khung ảnh ở (270,282).
## v2 (output/tru-tien-demo-v2): vòng hoàn hồi chiêu làm lại; thêm vfx "tru_tien_cut" (ent = yêu bị kết liễu, sống 1 s) → kiếm đỏ cắm
## xuống tâm thân yêu (khung 492×480, tâm (246,272), yêu rộng 249). Chữ "Tru!" dùng add_fx của trận.
const TT_DUR := 0.8
const TT_SHADER := "res://assets/fx/shader/tru_tien.gdshader"
const TT_CUT := "res://assets/fx/shader/tru_tien_cut.gdshader"


var _hong_chan: Array[ColorRect] = []
var _phan_chan: Array[ColorRect] = []

## Sóng phản chấn và mảnh chuông dùng chung tâm chân Thể tu của demo V1.
func _phan_chan_update() -> void:
	var n := 0
	if battle != null:
		for v in battle.vfx:
			if v.kind != "tk_minh_vuong_phan_chan" or v.get("hid", false):
				continue
			if n == _phan_chan.size():
				_phan_chan.append(_kv_rect("res://assets/fx/shader/minh_vuong_phan_chan.gdshader"))
			var cr := _phan_chan[n]
			n += 1
			var row := float(v.fr)
			var k := 88.0 * sc(row) / (256.0 * 0.88)
			var age := float(v.max) - float(v.life)
			var feet := Vector2(ux(v.from), gy(row))
			cr.visible = age >= 0.0 and age < 0.74
			cr.size = Vector2(1120, 720) * k
			cr.position = feet + _shake_off - Vector2(560, 546) * k
			cr.material.set_shader_parameter("age", age)
			if age >= 0.0:
				_bell_shards(feet, k, age)
	for i in range(n, _phan_chan.size()):
		_phan_chan[i].visible = false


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

## Chỉ phát khi nhịp phụ trúng yêu. Neo tại vị trí gầm, không chạy lại cảnh Sư Tử Hống.
func _hong_chan_update() -> void:
	var n := 0
	if battle != null:
		for v in battle.vfx:
			if v.kind != "tk_hong_chan" or v.get("hid", false):
				continue
			if n == _hong_chan.size():
				_hong_chan.append(_kv_rect("res://assets/fx/shader/hong_chan.gdshader"))
			var cr := _hong_chan[n]
			n += 1
			var row := float(v.fr)
			var k := 88.0 * sc(row) / (256.0 * 0.96)
			cr.visible = true
			cr.size = Vector2(760, 580) * k
			cr.position = Vector2(ux(v.from), gy(row)) - Vector2(310, 450) * k
			cr.material.set_shader_parameter("age", float(v.max) - float(v.life))
	for i in range(n, _hong_chan.size()):
		_hong_chan[i].visible = false


func _tt_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tru_tien" and not v.get("hid", false):
				live.append(v)
	while _tt.size() < live.size():
		if not ResourceLoader.exists(TT_SHADER):
			return
		_tt.append(_kv_rect(TT_SHADER))
	for n in _tt.size():
		var cr: ColorRect = _tt[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		cr.visible = t >= 0.0 and t < TT_DUR
		cr.size = Vector2(540, 480) * k
		cr.position = Vector2(ux(pos), gy(row) - size * 0.5) - Vector2(270, 282) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)
	var cuts: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tru_tien_cut" and not v.get("hid", false):
				cuts.append(v)
	while _tt_cut.size() < cuts.size():
		if not ResourceLoader.exists(TT_CUT):
			return
		_tt_cut.append(_kv_rect(TT_CUT))
	for n in _tt_cut.size():
		var cr: ColorRect = _tt_cut[n]
		cr.visible = n < cuts.size()
		if not cr.visible:
			continue
		var v = cuts[n]
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 249.0
		cr.size = Vector2(492, 480) * k
		cr.position = Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(tr) - sz * 0.45) - Vector2(246, 272) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Lăng Ba Vi Bộ (output/lang-ba-demo-v1, shader lang_ba / lang_ba_echo): vfx "lang_ba" (ent = Kiếm tu, sống LV_DUR) → sóng nước lam
## dưới chân + luồng xoáy + hạt, và 4 bóng mờ lam (khung idle chậm 1..4 khung) lướt sang hai bên. Demo: ảnh cao 224 px, khung
## 600×384 quanh tâm khung ảnh (300,201); bóng i lệch ±(97 − 10i) px demo, sống 0,84 s, trễ 0,065 s mỗi bóng.
## v2 (output/lang-ba-demo-v2): bóng mờ thường trực khi đứng một mình (luật như PassiveFx.is_alone với r của alone_bonus,
## tính lúc vẽ; hiện dần 0,2 s): bóng 0–1 lắc ±(39 + 7·sin) px, mờ ~0,27; mỗi vfx "lang_ba" (nhịp 4 s / né) bóng lướt thêm
## (89 − 9i) px khi né (v.dodge), (29 − 3i) px khi chỉ là nhịp; sóng nước lang_ba.gdshader v2.
const LV_DUR := 1.52
const LV_SHADER := "res://assets/fx/shader/lang_ba.gdshader"
const LV_ECHO := "res://assets/fx/shader/lang_ba_echo.gdshader"


## Vạn Hoa Kiếm Trận (output/van-hoa-kiem-tran-demo-v1, shader van_hoa): thường trực — Kiếm tu có kin_bond (bạo kích) và có
## đồng môn trong r (PassiveFx.kin_count, tính lúc vẽ) thì ấn hoa + kiếm nổi trên thanh máu của nó và của tối đa "max" đồng môn
## gần nhất. Không vẽ dây nối. Khung 184×122 demo; demo người rộng ~200 → k = 88·sc/200; đặt trên thanh máu để khỏi che.
const VH_SHADER := "res://assets/fx/shader/van_hoa.gdshader"
const VH_MAX := 6 # tối đa số ấn hiện cùng lúc (chống rối hình)


func _vh_update() -> void:
	var spots: Array = [] # [đệ tử, pha]
	if battle != null and PASSIVE_FX:
		var seen := {}
		for u in battle.units:
			if not u.alive:
				continue
			for e in u.get("fxt", {}).get("kin_bond", []):
				if not e.has("crit") or _PFX.kin_count(battle, u, e) <= 0:
					continue
				if not seen.has(u.ord):
					seen[u.ord] = true
					spots.append(u)
				var kin: Array = battle.units.filter(func(o): return o != u and o.alive and o.sect == u.sect and battle.dist(o, u) <= float(e.r) + 1e-6)
				kin.sort_custom(func(x, y): return battle.dist(x, u) < battle.dist(y, u))
				for o in kin.slice(0, int(e.max)):
					if not seen.has(o.ord):
						seen[o.ord] = true
						spots.append(o)
				break
	spots = spots.slice(0, VH_MAX)
	while _vh.size() < spots.size():
		if not ResourceLoader.exists(VH_SHADER):
			return
		_vh.append(_kv_rect(VH_SHADER))
	for n in _vh.size():
		var cr: ColorRect = _vh[n]
		cr.visible = n < spots.size()
		if not cr.visible:
			continue
		var u = spots[n]
		var row: float = float(u.row)
		var s := sc(row)
		var k := 88.0 * s / 200.0
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)])
		cr.size = Vector2(184, 122) * k
		cr.position = Vector2(ux(float(u.pos)), bar_y - 26.0 * s) - Vector2(92, 61) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", clock + float(u.ord) * 0.7)


## Cửu Thiên Lôi Ngục (output/cuu-thien-loi-nguc-demo-v1, shader loi_nguc): vfx "loi_nguc" (ent/ent2 = hai Lôi phù sư, hits = yêu
## bị sét nối đánh, sống 0,68 s) → ấn sét + vòng sét ở hai đầu (victim=false) và sét giáng dọc thân từng yêu (victim=true).
## Không vẽ tia nối giữa hai người. Khung 204×274 demo quanh tâm hình; người rộng 186, sói rộng 151.
const LN_SHADER := "res://assets/fx/shader/loi_nguc.gdshader"


func _ln_update() -> void:
	var items: Array = [] # [tâm, k, victim, seed, age]
	if battle != null:
		for v in battle.vfx:
			if v.kind != "loi_nguc" or v.get("hid", false):
				continue
			var t: float = float(v.max) - float(v.life)
			var i := 0
			for u in [v.get("ent"), v.get("ent2")]:
				if u == null:
					continue
				var size := 88.0 * sc(float(u.row))
				items.append([Vector2(ux(float(u.pos)), gy(float(u.row)) - size * 0.5), size / 186.0, false, i * 17.0, t])
				i += 1
			for e in v.get("hits", []):
				var er: float = float(e.row)
				var esz: float = float(VK.ENEMY[e.type].size) * sc(er) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(er)
				items.append([Vector2(ex(float(e.pos)), gy(er) - esz * 0.4), esz / 151.0, true, i * 17.0, t])
				i += 1
	while _ln.size() < items.size():
		if not ResourceLoader.exists(LN_SHADER):
			return
		_ln.append(_kv_rect(LN_SHADER))
	for n in _ln.size():
		var cr: ColorRect = _ln[n]
		cr.visible = n < items.size()
		if not cr.visible:
			continue
		var it: Array = items[n]
		var k: float = it[1]
		cr.size = Vector2(204, 274) * k
		cr.position = it[0] - Vector2(102, 137) * k
		var mt := cr.material as ShaderMaterial
		mt.set_shader_parameter("age", it[4])
		mt.set_shader_parameter("victim", it[2])
		mt.set_shader_parameter("seed", it[3])


## Bạo Khí Đan Hương (output/bao-khi-dan-huong-demo-v1, shader bao_khi): vfx "bao_khi" (ent = Đan sư, sống 2,82 s, chỉ khi có
## đồng đội được giảm hồi chiêu) → hương đan lục/vàng toả quanh chân. Khung 960×480 demo, chân ở (480,313) trong khung
## (uniform center), Đan sư rộng 201. Chữ "−N giây hồi chiêu" trên từng đồng đội dùng add_fx của trận.
const BK_SHADER := "res://assets/fx/shader/bao_khi.gdshader"


func _bk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "bao_khi" and not v.get("hid", false):
				live.append(v)
	while _bk.size() < live.size():
		if not ResourceLoader.exists(BK_SHADER):
			return
		var cr := _kv_rect(BK_SHADER)
		(cr.material as ShaderMaterial).set_shader_parameter("center", Vector2(480, 313))
		_bk.append(cr)
	for n in _bk.size():
		var cr: ColorRect = _bk[n]
		cr.visible = n < live.size()
		if not cr.visible:
			continue
		var v = live[n]
		var u = v.get("ent")
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var k := 88.0 * sc(row) / 201.0
		cr.size = Vector2(960, 480) * k
		cr.position = Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row)) - Vector2(480, 313) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Hộ Pháp Kim Thân (công pháp Trúc Cơ Thể tu, output/ho-phap-kim-than-demo-v1, shader ho_phap): vfx "ho_phap" (ent = Thể tu,
## sống 0,8 s) mỗi lần mất đủ 10% máu → giảm hồi chiêu. Hai ColorRect cùng shader: (1) vệt sáng chạy dọc thanh hồi chiêu
## tới đầu thanh (tip = phần đã đầy sau khi giảm, _tk_fill) + tia toé ở đầu; (2) vòng vàng loang + đốm bốc lên ở chân.
## Demo: Thể tu rộng 242 px, khung 400×340; thanh bắt đầu x 94, y 57.5; tâm vòng chân (200, 298) cao hơn chân 8 px.
## Thanh trong trận hẹp hơn demo (52·s so với 212 px) nên tip đổi theo bề rộng thanh thật; số "−N" và chớp đỏ là phản ứng nhận đòn sẵn có.
const HPK_SHADER := "res://assets/fx/shader/ho_phap.gdshader"


func _hpk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "ho_phap" and v.get("ent") != null and not v.get("hid", false) and v.ent.alive:
				live.append(v)
	while _hpk.size() < live.size():
		if not ResourceLoader.exists(HPK_SHADER):
			return
		var bar_r := _kv_rect(HPK_SHADER)
		(bar_r.material as ShaderMaterial).set_shader_parameter("foot_on", 0.0)
		var foot_r := _kv_rect(HPK_SHADER)
		(foot_r.material as ShaderMaterial).set_shader_parameter("bar_on", 0.0)
		_hpk.append([bar_r, foot_r])
	for n in _hpk.size():
		var on := n < live.size()
		for cr in _hpk[n]:
			(cr as ColorRect).visible = on
		if not on:
			continue
		var v = live[n]
		var u = v.ent
		var row: float = float(u.row)
		var s := sc(row)
		var k := 88.0 * s / 242.0
		var age: float = float(v.max) - float(v.life)
		var x := ux(float(u.pos))
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)]) + 6.0 + 1.5
		var bar_w: float = 52.0 * s / k # bề rộng thanh thật, đổi sang px demo
		var fill := maxf(_tk_fill(u), 0.0)
		var bar_r: ColorRect = _hpk[n][0]
		bar_r.size = Vector2(400, 340) * k
		bar_r.position = Vector2(x - 26.0 * s, bar_y) - Vector2(94, 57.5) * k
		var mb: ShaderMaterial = bar_r.material
		mb.set_shader_parameter("age", age)
		mb.set_shader_parameter("tip", 94.0 + bar_w * fill)
		var foot_r: ColorRect = _hpk[n][1]
		foot_r.size = Vector2(400, 340) * k
		foot_r.position = Vector2(x, gy(row) - 8.0 * k) - Vector2(200, 298) * k
		(foot_r.material as ShaderMaterial).set_shader_parameter("age", age)


## Chưởng Tâm Lôi v3 (output/chuong-tam-loi-demo-v3): thường trực — Lôi tu có tk_charge_stacks đang nạp lôi ấn (u.lt_st > 0)
## thì chữ "Lôi ấn ×N" tím nhạt nằm ngay trên thanh máu (demo: cỡ 20, tâm 23 px trên tâm thanh, người rộng 225).
func _ct_stacks() -> void:
	if battle == null:
		return
	_xf(Vector2.ZERO)
	for u in battle.units:
		var n := int(u.get("lt_st", 0))
		if not u.alive or n <= 0 or u.get("fxt", {}).get("tk_charge_stacks", []).is_empty():
			continue
		var row: float = float(u.row)
		var s := sc(row)
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)])
		var fs := maxi(12, roundi(15.0 * s))
		var txt := "Lôi ấn ×%d" % n
		var tw := CT_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(ux(float(u.pos)) - tw * 0.5, bar_y - 4.0)
		draw_string_outline(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, roundi(fs * 0.26)), Color("20122f"))
		draw_string(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ead4ff"))


func _lv_update() -> void:
	var live: Array = [] # [đệ tử, giây từ nhịp gần nhất, giây từ lần né gần nhất, độ hiện]
	var now: float = float(battle.t) if battle != null else 0.0
	if battle != null and PASSIVE_FX:
		var seen := {}
		for u in battle.units:
			if not u.alive:
				continue
			var es: Array = u.get("fxt", {}).get("alone_bonus", [])
			if es.is_empty():
				continue
			var alone := true
			for o in battle.units:
				if o != u and o.alive and battle.dist(o, u) <= float(es[0].r) + 1e-6:
					alone = false
					break
			var key = _rkey(u)
			if not alone:
				continue
			if not _lv_in.has(key):
				_lv_in[key] = now
			seen[key] = true
			var t := 99.0
			var dt := 99.0
			for v in battle.vfx:
				if v.kind == "lang_ba" and v.get("ent") == u:
					var age: float = float(v.max) - float(v.life)
					t = minf(t, age)
					if v.get("dodge", false):
						dt = minf(dt, age)
			live.append([u, t, dt, smoothstep(0.0, 0.2, now - float(_lv_in[key]))])
		for key in _lv_in.keys():
			if not seen.has(key):
				_lv_in.erase(key)
	else:
		_lv_in.clear()
	while _lv.size() < live.size():
		if not ResourceLoader.exists(LV_SHADER) or not ResourceLoader.exists(LV_ECHO):
			return
		var set_: Array = [_kv_rect(LV_SHADER)]
		var esh: Shader = load(LV_ECHO)
		for i in 4:
			var sp := Sprite2D.new()
			sp.region_enabled = true
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var mt := ShaderMaterial.new()
			mt.shader = esh
			sp.material = mt
			_atk_sh.add_child(sp)
			set_.append(sp)
		_lv.append(set_)
	for n in _lv.size():
		var set_: Array = _lv[n]
		if n >= live.size():
			for c in set_:
				c.visible = false
			continue
		var u = live[n][0]
		var t: float = live[n][1]
		var dt: float = live[n][2]
		var strength: float = live[n][3]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var c := Vector2(ux(float(u.pos)), gy(row) - size * 0.5)
		var aura: ColorRect = set_[0]
		aura.visible = t < LV_DUR
		aura.size = Vector2(600, 384) * k
		aura.position = c - Vector2(300, 201) * k
		(aura.material as ShaderMaterial).set_shader_parameter("age", t)
		var an: Dictionary = VK.anim(unit_sprite(u), "idle")
		var evade := dt < LV_DUR
		var ph: float = clock + float(u.u.id if u.has("u") else u.get("id", 0)) * 0.37
		for i in 4:
			var sp: Sprite2D = set_[i + 1]
			var f := clampf((t - 0.048 * i) / 0.81, 0.0, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			var base := (39.0 + 7.0 * sin(clock * 4.0 + i)) if i < 2 else 0.0
			var sweep := sin(PI * pow(f, 0.64))
			var travel := (89.0 - 9.0 * i) if evade else (29.0 - 3.0 * i)
			var op := (0.27 + 0.045 * sin(clock * 5.0 + i)) if i < 2 else 0.0
			var a := strength * (op + (0.23 if evade else 0.12) * sweep)
			sp.visible = not an.is_empty() and a > 0.001
			if not sp.visible:
				continue
			var fr: int = posmod(int(floor(ph * an.fps)) - 2 - 2 * i, an.n)
			sp.texture = an.tex
			sp.region_rect = Rect2((fr % an.cols) * an.w, (fr / an.cols) * an.h, an.w, an.h)
			sp.scale = Vector2.ONE * size / float(an.h)
			sp.position = c + Vector2(side * (base * strength + travel * sweep), -6.0 * sin(clock * 3.0 + i) - 13.0 * sweep) * k
			sp.modulate = Color(1, 1, 1, a)


## Kim Cang Phục Ma Công (output/phuc-ma-demo-v1, shader phuc_ma): vfx "phuc_ma" (ent = Thể tu, r = bán kính đồng môn, sống PM_DUR)
## → dòng khí vàng từ tối đa 3 đồng môn (cùng môn, còn sống, trong r — tính lúc vẽ) chảy về, vòng vàng dưới chân, cột sáng + đốm.
## Demo: ảnh Thể tu cao 224 px, khung 600×384 quanh tâm khung ảnh (300,201); khung nới để chứa đồng môn ở xa.
## v2 (output/phuc-ma-demo-v2): vòng bùng khung cố định (bỏ dòng khí). Dây liên kết đồng môn (bond.gdshader) của gói không dùng
## theo yêu cầu.
const PM_DUR := 1.62
const PM_SHADER := "res://assets/fx/shader/phuc_ma.gdshader"


func _pm_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "phuc_ma" and not v.get("hid", false):
				live.append(v)
	while _pm.size() < live.size():
		if not ResourceLoader.exists(PM_SHADER):
			return
		_pm.append(_kv_rect(PM_SHADER))
	for n in _pm.size():
		var cr: ColorRect = _pm[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var c := Vector2(ux(pos), gy(row) - size * 0.5)
		cr.visible = t >= 0.0 and t < PM_DUR
		cr.size = Vector2(600, 384) * k
		cr.position = c - Vector2(300, 201) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


## Long Tượng (output/long-tuong-demo-v1, shader long_tuong): vfx "long_tuong" (ent = người được che, sống LT_DUR) → khiên cung
## hổ phách quay về phía yêu + ấn đầu voi. Demo: ảnh nhân vật cao 220 px, khung 480×420 quanh tâm khung ảnh.
## v2 (output/long-tuong-demo-v2): khiên thường trực (mờ) trên mỗi đồng đội đang trong tầm che của một Thể tu (luật như
## PassiveFx.guard_dr, tính lúc vẽ — _lt_guard); khi đỡ đòn (vfx "long_tuong" ent = người được che) khiên loé + luồng sáng từ
## người che. Khung 672×420 px demo, tâm khung ảnh người được che ở (240,210). Luồng từ người che tắt (uniform link = 0, không vẽ
## dây liên kết giữa đồng đội).
const LT_DUR := 0.8
const LT_SHADER := "res://assets/fx/shader/long_tuong.gdshader"


## Người che và mã công pháp có mức giảm cao nhất, như PassiveFx.guard_dr.
func _lt_guard(tgt):
	var best = null
	var g := 0.0
	for s in battle.units:
		if s == tgt or not s.alive or float(s.pos) <= float(tgt.pos) + 1e-6:
			continue
		for e in s.get("fxt", {}).get("guard_behind", []):
			if absf(float(s.row) - float(tgt.row)) <= float(e.depth) + 1e-6 and battle.dist(s, tgt) <= float(e.r) + 1e-6 \
					and float(e.pct) > g:
				g = float(e.pct)
				best = [s, e.get("src", "")]
	return best


func _lt_update() -> void:
	var live: Array = [] # [người được che, người che, giây từ lần đỡ đòn gần nhất]
	if battle != null and PASSIVE_FX:
		for u in battle.units:
			if not u.alive:
				continue
			var guard = _lt_guard(u)
			if guard == null:
				continue
			var s = guard[0]
			var age := 99.0
			for v in battle.vfx:
				if v.kind == "long_tuong" and v.get("ent") == u:
					age = minf(age, float(v.max) - float(v.life))
			if guard[1] == "tran.tran_nhan":
				_arrays.guard(s, u, age)
			else:
				live.append([u, s, age])
	while _lt.size() < live.size():
		if not ResourceLoader.exists(LT_SHADER):
			return
		_lt.append(_kv_rect(LT_SHADER))
	for n in _lt.size():
		var cr: ColorRect = _lt[n]
		cr.visible = n < live.size()
		if not cr.visible:
			continue
		var u = live[n][0]
		var s = live[n][1]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 220.0
		var c := Vector2(ux(float(u.pos)), gy(row) - size * 0.5)
		var sc_ := Vector2(ux(float(s.pos)), gy(float(s.row)) - 44.0 * sc(float(s.row)))
		cr.size = Vector2(672, 420) * k
		cr.position = c - Vector2(240, 210) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", live[n][2])
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("source", (sc_ - c) / k)


## Độc Kinh (output/doc-kinh-demo-v1, shader doc_kinh): vfx "doc_kinh" (from/fr = chỗ yêu gục, r = bán kính hồi, sống DK_DUR)
## → vòng hồi ngọc trên sàn đúng bán kính + khói độc tím bốc lên. Demo: 1 ô sân = 180 px demo, khung 720×444, chân ở (360,326).
## v2 (output/doc-kinh-demo-v2): shader lúc gục làm lại (khói cuộn + hoa độc); thêm chữ "Độc ×N" + DK_PIPS giọt độc trên thanh
## máu yêu đang có Độc Kinh (N = số lớp e.dk + 1 nếu đang trúng độc thường — độc thường chiếm một chỗ), _dk_stacks.
const DK_DUR := 1.92
const DK_PIPS := 3 # dự phòng; số giọt lấy theo VK.ULTS.doc_kinh.layers
const DK_SHADER := "res://assets/fx/shader/doc_kinh.gdshader"


func _dk_stacks() -> void:
	if battle == null:
		return
	_xf(Vector2.ZERO)
	for e in battle.enemies:
		if not e.alive or e.get("dk", []).is_empty():
			continue
		var n: int = e.dk.size() + (1 if float(e.get("psn_t", 0.0)) > 0.0 else 0)
		var row: float = float(e.row)
		var s := 0.75 * sc(row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(row) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(row)
		var base := Vector2(ex(float(e.pos)), float(_ebar_y.get(_rkey(e), gy(row) - sz)) - 11.0 * s - 3.0)
		for i in int(VK.ULTS.doc_kinh.get("layers", DK_PIPS)):
			var c := base + Vector2((i - 1) * 27.0 * s, 0.0)
			var pts := PackedVector2Array()
			for j in 32:
				var a := j * TAU / 32.0
				pts.append(c + Vector2(9.0 * cos(a) * (1.0 + 0.46 * sin(a)), 13.0 * sin(a)) * s)
			var lit := i < n
			draw_colored_polygon(pts, Color("c34aff") if lit else Color("261d32"))
			pts.append(pts[0])
			draw_polyline(pts, Color("ffc7ff") if lit else Color("84688d"), maxf(1.0, 2.0 * s), true)
			if lit:
				draw_circle(c + Vector2(-3, 3) * s, 2.6 * s, Color.WHITE)
		var fs := maxi(12, roundi(27.0 * s))
		var txt := "Độc ×%d" % n
		var tw := CT_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := base + Vector2(-tw * 0.5, -16.0 * s - 4.0)
		draw_string_outline(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, roundi(fs * 0.26)), Color("281636"))
		draw_string(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f6c5ff"))


func _dk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "doc_kinh" and not v.get("hid", false):
				live.append(v)
	while _dk.size() < live.size():
		if not ResourceLoader.exists(DK_SHADER):
			return
		_dk.append(_kv_rect(DK_SHADER))
	for n in _dk.size():
		var cr: ColorRect = _dk[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var k := 76.0 / 180.0 # px sân / px demo (một ô sân)
		cr.visible = t >= 0.0 and t < DK_DUR
		cr.size = Vector2(720, 444) * k
		cr.position = Vector2(ex(float(v.from)), gy(float(v.get("fr", 1.0)))) - Vector2(360, 326) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("radius", float(v.get("r", 1.5)) * 180.0)


## Lôi Bạo Thể (output/loi-bao-the-demo-v1, shader loi_bao_aura / loi_bao_splash): vfx "loi_bao" (ent = Lôi tu, to/tr = mục tiêu,
## r = bán kính nổ lan, sống LB_DUR) → hào quang sét tím quanh Lôi tu + vòng nổ tím ở mục tiêu (LB_SPLASH giây đầu).
## Demo: ảnh nhân vật rộng 232 px, hào quang 460² quanh tâm khung ảnh; vòng nổ bán kính ngang 195 px demo = bán kính nổ lan.
## v2 (output/loi-bao-the-demo-v2): hào quang thường trực quanh mỗi Lôi tu còn sống có thần thông (_lb_aura: phase = clock,
## age = từ vfx "loi_bao" gần nhất của người đó — nhịp bùng 4 s; ảnh rộng 206 px demo); vòng nổ ở MỖI đòn nổ lan: vfx
## "loi_bao_hit" (ent = Lôi tu, to/tr = mục tiêu, r = bán kính, sống LB_SPLASH) — 1 đơn vị sân = 146 px demo ngang.
const LB_DUR := 1.32
const LB_SPLASH := 0.46
const LB_AURA := "res://assets/fx/shader/loi_bao_aura.gdshader"
const LB_BLAST := "res://assets/fx/shader/loi_bao_splash.gdshader"


func _lb_aura() -> void:
	var gs: Array = []
	if battle != null:
		for u in battle.units:
			if not u.alive or String(u.get("ult", "")) != "loi_bao":
				continue
			var age := 99.0
			for v in battle.vfx:
				if v.kind == "loi_bao" and v.get("ent") == u:
					age = minf(age, float(v.max) - float(v.life))
			gs.append([u, age])
	while _lb_au.size() < gs.size():
		if not ResourceLoader.exists(LB_AURA):
			return
		_lb_au.append(_kv_rect(LB_AURA))
	for n in _lb_au.size():
		var cr: ColorRect = _lb_au[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n][0]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		cr.size = Vector2(460, 460) * size / 206.0
		cr.position = Vector2(ux(float(u.pos)), gy(row) - size * 0.5) - cr.size * 0.5
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("phase", clock + float(u.ord) * 1.7)
		mt.set_shader_parameter("age", gs[n][1])


func _lb_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_bao_hit" and not v.get("hid", false):
				live.append(v)
	while _lb.size() < live.size():
		if not ResourceLoader.exists(LB_BLAST):
			return
		_lb.append(_kv_rect(LB_BLAST))
	for n in _lb.size():
		var blast: ColorRect = _lb[n]
		if n >= live.size():
			blast.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var r: float = float(v.get("r", 1.6))
		var tr: float = float(v.get("tr", 1.0))
		var kb := 76.0 / 146.0 # px sân / px demo (1 đơn vị sân = 146 px demo)
		var ext := Vector2(146.0, 118.0) * r * 2.0 + Vector2(80, 80)
		blast.visible = t >= 0.0 and t < LB_SPLASH
		blast.size = ext * kb
		blast.position = Vector2(ex(float(v.to)), ey(tr)) - blast.size * 0.5
		var mt: ShaderMaterial = blast.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("radius", r)
		mt.set_shader_parameter("extent", ext)


## Kiếm Vực (output/kiem-vuc-demo-v1, shader kiem_vuc_aura / kiem_vuc_blade): vfx "kiem_vuc" (ent = Kiếm tu, sống KV_DUR)
## → vòng trận ngọc trên sàn đúng tầm + 8 thanh kiếm ngọc xoay quanh người. Demo: ảnh nhân vật rộng 207 px, chân ở tâm,
## vòng bán kính 268,8 px demo = tầm 1,6. Lớp _atk_sh nằm trên nhân vật: kiếm đang ở phía sau người thì làm mờ (KV_BACK).
## v2 (output/kiem-vuc-demo-v2): kiếm xoay gần hơn (bán kính 164), nhỏ hơn (0,73 + 0,08·sâu), độ sáng ×0,65 (KV_BLADE_K);
## thêm ranh giới vực thường trực (kiem_vuc_domain) quanh mỗi Kiếm tu còn sống có thần thông, và dấu kiếm chéo + "+20%"
## (kiem_vuc_mark) trên thanh máu mỗi yêu có e.kv > 0 (_kv_domain).
const KV_DUR := 1.62
const KV_BACK := 0.45
const KV_BLADE_K := 0.65
const KV_DOMAIN := "res://assets/fx/shader/kiem_vuc_domain.gdshader"
const KV_MARK := "res://assets/fx/shader/kiem_vuc_mark.gdshader"
const KV_AURA := "res://assets/fx/shader/kiem_vuc_aura.gdshader"
const KV_BLADE := "res://assets/fx/shader/kiem_vuc_blade.gdshader"


func _kv_rect(path: String) -> ColorRect:
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = load(path)
	cr.material = mt
	_atk_sh.add_child(cr)
	return cr


func _kv_domain() -> void:
	var gs: Array = []
	var es: Array = []
	if battle != null:
		for u in battle.units:
			if u.alive and String(u.get("ult", "")) == "kiem_vuc":
				gs.append(u)
		for e in battle.enemies:
			if e.alive and float(e.get("kv", 0.0)) > 0.0:
				es.append(e)
	while _kv_dom.size() < gs.size():
		if not ResourceLoader.exists(KV_DOMAIN):
			return
		_kv_dom.append(_kv_rect(KV_DOMAIN))
	for n in _kv_dom.size():
		var cr: ColorRect = _kv_dom[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n]
		var kr := float(u.range) * 76.0 / 268.8
		cr.size = Vector2(600, 220) * kr
		cr.position = Vector2(ux(float(u.pos)), gy(float(u.row))) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("phase", clock)
	while _kv_mk.size() < es.size():
		if not ResourceLoader.exists(KV_MARK):
			return
		var cr := _kv_rect(KV_MARK)
		var lb := Label.new()
		lb.add_theme_font_override("font", CT_FONT)
		lb.add_theme_color_override("font_color", Color("ffdc78"))
		lb.add_theme_color_override("font_outline_color", Color("112932"))
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.add_child(lb)
		_kv_mk.append(cr)
	var txt := "+%d%%" % roundi(float(VK.ULTS.kiem_vuc.amp) * 100.0)
	for n in _kv_mk.size():
		var cr: ColorRect = _kv_mk[n]
		cr.visible = n < es.size()
		if not cr.visible:
			continue
		var e = es[n]
		var row: float = float(e.row)
		var km := 0.42 * sc(row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(row) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(row)
		var bar_y: float = float(_ebar_y.get(_rkey(e), gy(row) - sz))
		cr.size = Vector2(148, 110) * km
		cr.position = Vector2(ex(float(e.pos)), bar_y - 3.0 + 3.0 * sin(clock * 4.0 + float(e.ord))) - Vector2(74, 66) * km
		(cr.material as ShaderMaterial).set_shader_parameter("phase", clock)
		var lb: Label = cr.get_child(0)
		var fs := maxi(10, roundi(22.0 * km * 1.4))
		lb.text = txt
		lb.add_theme_font_size_override("font_size", fs)
		lb.add_theme_constant_override("outline_size", maxi(3, roundi(fs * 0.27)))
		lb.size = Vector2(148.0 * km + 40.0, fs * 1.6)
		lb.position = Vector2(-20.0, -fs * 1.6 - 2.0 + 10.0 * km) # chữ ngay trên hai kiếm
		lb.material = null


func _kv_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "kiem_vuc" and not v.get("hid", false):
				live.append(v)
	while _kv.size() < live.size():
		if not ResourceLoader.exists(KV_AURA) or not ResourceLoader.exists(KV_BLADE):
			return
		var set_: Array = [_kv_rect(KV_AURA)]
		for i in 8:
			set_.append(_kv_rect(KV_BLADE))
		_kv.append(set_)
	for n in _kv.size():
		var set_: Array = _kv[n]
		if n >= live.size():
			for cr in set_:
				cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var rng: float = float(u.range) if u != null and u.has("range") else 1.6
		var ft := Vector2(ux(pos), gy(row))
		var kr := rng * 76.0 / 268.8 # vòng: px sân / px demo theo tầm thật
		var kb := 88.0 * sc(row) / 207.0 # kiếm: theo cỡ người
		var ring: ColorRect = set_[0]
		ring.visible = t >= 0.0 and t < KV_DUR
		ring.size = Vector2(660, 276) * kr
		ring.position = ft - ring.size * 0.5
		(ring.material as ShaderMaterial).set_shader_parameter("age", t)
		for i in 8:
			var bl: ColorRect = set_[i + 1]
			var a := TAU * i / 8.0 + t * 0.86 + 0.46 * smoothstep(0.0, 0.45, t)
			var depth := sin(a)
			var age := t - 0.032 * (i % 4)
			bl.visible = age >= 0.0 and age < 1.48
			if not bl.visible:
				continue
			var r := 164.0 - 78.0 * (1.0 - smoothstep(0.0, 0.29, age)) + 31.0 * smoothstep(1.0, 1.48, age)
			var c := ft + Vector2(r * cos(a), r * 0.32 * depth - 95.0 + 6.0 * sin(5.0 * t + i)) * kb
			bl.size = Vector2(100, 240) * kb
			bl.pivot_offset = bl.size * 0.5
			bl.position = c - bl.pivot_offset
			bl.rotation = 0.22 * cos(a)
			bl.scale = Vector2.ONE * (0.73 + 0.08 * depth)
			var mt: ShaderMaterial = bl.material
			mt.set_shader_parameter("age", age)
			mt.set_shader_parameter("dim", KV_BLADE_K * (1.0 if depth > 0.0 else lerpf(1.0, KV_BACK, smoothstep(0.0, 0.35, -depth))))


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
	"dan": [2, Color("56f6ac"), 15.0, Vector2(120, -71), 0.255],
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
	var en := smoothstep(0.03, 0.092, age) * (1.0 - smoothstep(0.145, 0.224, age)) * (0.65 + 0.35 * cos((age - 0.109) * 101.0))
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
	draw_polyline(pts, Color(col, alpha * 0.069), width * 6.0, true)
	draw_polyline(pts, Color(col, alpha * 0.25), width * 2.7, true)
	draw_polyline(pts, Color(col, alpha * 0.75), width * 1.36, true)
	draw_polyline(pts, Color(col.lerp(Color.WHITE, 0.87), alpha), maxf(0.7, width * 0.49), true)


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


## Ảnh đệ tử: mọi cảnh giới dùng chung ảnh của môn (2026-12-07); cảnh giới chỉ phân biệt bằng vòng trận pháp sau lưng.
func unit_sprite(u) -> String:
	return VK.SECT[u.sect].sprite


## Vẽ đệ tử theo cảnh giới: vòng trận pháp xoay chậm sau lưng (Trúc Cơ: vòng mây bạc ngọc; Kết Đan: vòng vàng + quả đan), vòng khí dưới chân (Trúc Cơ trở lên),
## rồi sprite chung của môn, cùng cỡ và viền tối mảnh như Luyện Khí.
func draw_unit_body(u, x: float, g: float, s: float, mod: Color, action := "idle", at := -1.0) -> void:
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
	# Khi dùng lại tư thế đứng, giữ nguyên shader qua cả nhịp nghiêng và bật nhảy.
	if _pose.is_empty() or _pose.get("use_idle", false):
		sprite(unit_sprite(u), Vector2(x, g), size, mod, rim_col, rim_w, float(u.id) * 0.37, action, at, q > 0)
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
		var badge_id := _badge_at(hover_at)
		var u = game.get_unit(badge_id) if badge_id >= 0 else unit_at(hover_at)
		if u == null:
			return
		lines = PlayUI.unit_tip(game, u)
		anchor = Vector2(xp(u.pos) + 30 * sc(u.row), gy(u.row) - 90 * sc(u.row))
	for i in lines.size():
		for k in TIP_GLYPH:
			lines[i] = String(lines[i]).replace(k, TIP_GLYPH[k])
	var fnt := font()
	var w := 0.0
	for i in lines.size():
		w = maxf(w, fnt.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if i == 0 else 12).x)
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
		_draw_tip_line(fnt, box.position + Vector2(pad, pad + 13 + lh * i), lines[i], 14 if i == 0 else 12, col)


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
	_draw_boss_banner()
	if banner_t <= 0.0 or banner_text == "":
		return
	var p := 1.0 - banner_t / banner_max
	var a := clampf(minf(p * 6.0, banner_t * 3.0), 0.0, 1.0)
	var s := 1.0 + (1.0 - clampf(p * 5.0, 0.0, 1.0)) * 0.6
	draw_rect(Rect2(0, H / 2.0 - 46, W, 106 if banner_detail != "" else 80), Color(0.06, 0.035, 0.025, (0.85 if banner_detail != "" else 0.45) * a))
	draw_set_transform(Vector2(W / 2.0, H / 2.0), 0.0, Vector2(s, s))
	draw_string_outline(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, 10, Color(0, 0, 0, 0.8 * a))
	draw_string(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, Color(banner_col, a))
	if banner_detail != "":
		draw_set_transform(Vector2(W / 2.0, H / 2.0), 0.0, Vector2.ONE)
		draw_string_outline(font(), Vector2(-475, 44), banner_detail, HORIZONTAL_ALIGNMENT_CENTER, 950, 19, 5, Color(0, 0, 0, a))
		draw_string(font(), Vector2(-475, 44), banner_detail, HORIZONTAL_ALIGNMENT_CENTER, 950, 19, Color(1, 0.92, 0.78, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _realm_pips(c: Vector2, u) -> void:
	for i in int(u.realm):
		var p := c + Vector2((i - (u.realm - 1) / 2.0) * 12.0, 0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0)]), GOLD)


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
	draw_string(PlayUI.BADGE_FONT, rect.position + Vector2(0, 14), "Viên Mãn", HORIZONTAL_ALIGNMENT_CENTER, 72, 12, col)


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
	if not Game.bottleneck(u) and int(u.realm) == 0 and int(u.pts) > 1:
		ctext("tầng %d" % int(u.pts), Vector2(x, g - 90 * s), 10, Color(0.93, 0.88, 0.8, alpha))
	if u.pending:
		ctext("!", Vector2(x + 24 * s, g - 78 * s), 20, Color(1, 0.85, 0.4, alpha))
	if selected:
		ctext(VK.SECT[u.sect].name, Vector2(x, g + 16), 11, Color(1, 1, 1, alpha))


func _draw_prep() -> void:
	_badge_rects.clear()
	var dragging := get_viewport().gui_is_dragging()
	var z := zone_rect()
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	if dragging:
		draw_rect(z, Color(GOLD, 0.2 + 0.08 * pulse)) # mặt sân sáng nên cần đậm hơn mới thấy vùng xếp quân
		draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
		ctext("giữa sân", Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
	var f: Array = game.on_field()
	if game.mods.get("line",false):
		var groups := preload("res://scripts/formations.gd").detect(f,game.mods)
		var links := {}
		for key in groups:
			for pair in groups[key].links:
				links[pair] = links.get(pair,false) or key == game.formation_focus
		for pair in links:
			var first = game.get_unit(pair.x)
			var second = game.get_unit(pair.y)
			var start := Vector2(xp(first.pos),gy(first.row))
			var finish := Vector2(xp(second.pos),gy(second.row))
			draw_line(start,finish,Color(0.03,0.14,0.18,0.68),5,true)
			var color := GOLD if links[pair] else Color("#66ffdc")
			draw_line(start,finish,color,2,true)
			for point in [start,finish]:
				draw_circle(point,5,Color("#143033"))
				draw_circle(point,3,color)
			draw_circle(start.lerp(finish,fmod(clock * 0.6,1.0)),2.5,Color.WHITE)
		if not groups.is_empty():
			var names := PackedStringArray()
			for key in groups:
				var text: String = preload("res://scripts/formations.gd").NAMES[key]
				names.append(text + (" +50%" if key == game.formation_focus else ""))
			var tag := "  ·  ".join(names.slice(0,2))
			if names.size() > 2:
				tag += "  +%d" % (names.size()-2)
			ctext(tag,Vector2(z.get_center().x,106),13,Color("#b7ffdc"))
	if game.heir_id >= 0:
		var heir = game.get_unit(game.heir_id)
		if heir != null and heir.pos >= 0:
			ctext("Chân Truyền", Vector2(xp(heir.pos),gy(heir.row)+22),12,GOLD)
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
	# Vẽ sau nhân vật để vùng bấm trùng với badge đang thấy.
	if not dragging:
		for it in items:
			var u = it[1]
			if Game.bottleneck(u) and summon_fx.reveal(u.id) >= 1.0:
				_draw_realm_badge(u, xp(u.pos), gy(u.row) - 94 * sc(u.row) - (19.0 if u.realm > 0 else 9.0))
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


## Chống rối hình khi nhiều hiệu ứng bị động/thần thông cùng nổ (chỉ hiển thị, không đụng luật):
## (A) FX_CAP — mỗi loại vfx chỉ vẽ tối đa N cái cùng lúc; cái vượt trần được đánh dấu v.hid ngay lần đầu thấy và bỏ hẳn
##     (không hiện giữa chừng khi cái cũ tan); các hàm _xx_update bỏ qua v.hid.
## (B) đếm số lần kích hoạt bị động/thần thông đang diễn (vfx thuộc FX_BURST, không tính cái bị trần A bỏ, không tính dấu
##     thường trực); quá FX_DIM_N thì giảm sáng chung
##     √(FX_DIM_N / n), sàn FX_DIM_MIN — tránh cộng sáng cháy trắng.
## (C) đang trình diễn tuyệt kĩ (_tk_cur) thì nhân thêm FX_TK_K để chiêu nổi lên trên.
## Hệ số chung đặt vào biến shader toàn cục vk_fx_k (project.godot [shader_globals]); đổi mượt FX_DIM_RATE/giây.
const FX_CAP := {"ho_giao": 3, "loi_kiep": 4, "van_linh": 2, "van_linh_heal": 5, "doan_hon": 3, "ban_thach": 2, "chuong_tam_loi": 2, "tru_tien": 2, "tru_tien_cut": 3, "bao_khi": 2, "phuc_ma": 3, "doc_kinh": 3, "loi_bao_hit": 3, "kiem_vuc": 3, "ho_phap": 3}
static var FX_GUARD := true # tắt = hành vi cũ (chụp so sánh trước/sau)
## Hình bị động (chỉ hiển thị, luật vẫn chạy): false = không phát sprite sk_*, hình riêng công pháp Trúc Cơ (PASSIVE_VFX),
## trận đồ bị động Trận tu (kind "tran.*") và các hình thường trực Vạn Hoa / Lăng Ba / Long Tượng / Trận Nhãn / Phục Ma /
## Dịch Cân. Giữ: tên bị động nét bút, chữ "Lôi ấn ×N", thần thông Kết Đan.
static var PASSIVE_FX := false
const PASSIVE_VFX := ["phuc_ma", "lang_ba", "long_tuong", "ho_phap", "dich_can", "bao_khi", "chuong_tam_loi", "loi_nguc", "tru_tien", "tru_tien_cut"]


static func is_passive_vfx(kind: String) -> bool:
	return kind.begins_with("sk_") or kind.begins_with("tran.") or kind in PASSIVE_VFX
const FX_DIM_N := 3
const FX_DIM_MIN := 0.4
const FX_TK_K := 0.3
const FX_LAYER_A := 0.6 # độ đục tối thiểu của lớp shader hiệu ứng (_atk_sh/_tk_sh) khi hình dày — để thấy đệ tử và yêu
const FX_TK_LAYER_A := 0.69
const FX_DIM_RATE := 5.0
const FX_BURST := ["ho_giao", "kiem_vuc", "loi_bao", "loi_bao_hit", "doc_kinh", "long_tuong", "phuc_ma", "lang_ba", "tru_tien", "tru_tien_cut", "chuong_tam_loi", "ban_thach", "doan_hon", "loi_kiep", "van_linh", "van_linh_heal", "dich_can", "loi_nguc", "bao_khi", "ho_phap"]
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
	_arrays.begin()
	if not battle.lightning.is_empty():
		var mark: Dictionary = battle.lightning
		var origin := Vector2(xp(mark.pos),gy(mark.row))
		_xf(origin,0,Vector2(xp(1)-xp(0),gy(1)-gy(0)))
		draw_circle(Vector2.ZERO,1.2,Color(0.65,0.25,1,0.22))
		draw_arc(Vector2.ZERO,1.2,0,TAU,64,Color("#efbaff"),0.04,true)
		_xf(Vector2.ZERO,0,Vector2.ONE)
		ctext("Thiên Lôi",origin-Vector2(0,70),14,Color("#f3bcff"))
	_enemy_bars.clear()
	_enemy_labels.clear()
	_fx_mark()
	_fx_dim()
	_chem_update()
	_hg_update()
	_hg_aura()
	_kv_domain()
	_dh_update()
	_dc_update()
	_vl_update()
	_lb_aura()
	_lk_update()
	_kv_update()
	_lb_update()
	_dk_update()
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
	_ncm_update()
	_bt_update()
	_tam_update()
	_yeu.update()
	var alpha := clampf(acc / 0.1, 0.0, 1.0) if battle.over == "" else 1.0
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
	_lk_floor() # Lôi Kiếp: mây giông phủ trời, dưới nhân vật
	_hg_floor() # Hộ Giáo: pháp tướng vàng sau lưng
	_bt_floor() # Bàn Thạch Trấn Địa: đất nứt dưới chân
	_arrays.floor_pass(self)
	_yeu.draw_floor(self) # Huyết Trảo quầng đỏ, Địa Chấn đất nứt + đá nhô (Huyet-Trao-v3 / Dia-Chan-v3, yeu_fx.gd)
	_xf(Vector2.ZERO)
	var items: Array = []
	for u in battle.units:
		items.append([float(u.row), 0, u])
	for pet in battle.companions:
		if pet.alive and pet.owner.alive:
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
	_bt_rocks() # Bàn Thạch Trấn Địa: đá văng
	_dk_stacks() # Độc Kinh: "Độc ×N" + giọt độc trên yêu
	_ct_stacks() # Chưởng Tâm Lôi v3: "Lôi ấn ×N" trên thanh máu Lôi tu
	_yeu.draw_rubble(self) # đá văng Tự Bạo / Địa Chấn (kĩ năng yêu thú, yeu_fx.gd)
	for sc_ in scenes:
		sc_.draw_pass(self, "top")
	_xf(Vector2.ZERO)
	_draw_sparks()


var _text_boxes: Array[Rect2] = []


# Dùng chung cho số sát thương, hồi máu và chữ trạng thái. p là chân chữ.
func _place_text(p: Vector2, size: Vector2) -> Vector2:
	var box := Rect2(p - Vector2(size.x * 0.5, size.y - 3), size)
	for lane in 6:
		var blocked := false
		for prev in _text_boxes:
			if prev.intersects(box):
				blocked = true
				break
		if not blocked or box.position.y < size.y + 5 or lane == 5:
			break
		box.position.y -= size.y
	_text_boxes.append(box)
	return Vector2(p.x, box.end.y - 3)


func _draw_combat_ui() -> void:
	_tk_ui.draw_set_transform(_shake_off, 0.0, Vector2.ONE)
	_draw_enemy_labels()
	_text_boxes.assign(_enemy_bars)
	if _hl != null:
		_text_boxes.append(_hl_name_rect())
	for f in battle.fx:
		var r: float = float(f.get("row", 1.0))
		var on_u: bool = f.get("on_unit", false)
		var p := Vector2(xp(f.pos) + f.jx, (gy(r) - 96 * sc(r) if on_u else gy(r) - 64 * sc(r)) + f.dy)
		var color := Color(f.col, clampf(f.life * 1.6, 0.0, 1.0))
		if f.get("skill", false): # tên chiêu nổi (passive_fx.callout / Actives._callout): không vẽ —
			continue # bị động không hiện tên; tên tuyệt kĩ chỉ hiện lúc phóng tới người ra chiêu (_draw_hl_name)
		if _uses_damage_font(f.text):
			var size := int(DAMAGE_SIZE.get(f.get("kind", ""), 22))
			var width := DAMAGE_FONT.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			p = _place_text(p, Vector2(width * 1.22 + 5, size + 2))
			_draw_damage_number(f.text, p, color, float(f.life), size)
		else:
			var size := 16 if f.big else 13
			p = _place_text(p, font().get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size))
			_tk_ui.draw_string_outline(font(), p - Vector2(140,0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 280, size, 4, Color(0,0,0,color.a))
			_tk_ui.draw_string(font(), p - Vector2(140,0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 280, size, color)


func _draw_companion(p) -> void:
	var foot := Vector2(xp(p.pos),gy(p.row))
	var height := (72.0 if p.power_until > battle.t else 49.0) * sc(p.row)
	var path := "res://assets/characters/linh_ho.png" if p.fox else "res://assets/characters/moc_ngau.png"
	var tint := Color("#83ffd5") if p.fox else Color("#ffd284")
	if not p.fox:
		draw_line(foot-Vector2(0,height*0.8),Vector2(xp(p.owner.pos),gy(p.owner.row)-53),Color(tint,0.48),1.0,true)
	var rect := Rect2(foot-Vector2(height*0.5,height),Vector2.ONE*height)
	draw_texture_rect(VK.tex(path),rect,false)
	draw_rect(Rect2(foot+Vector2(-15,2),Vector2(30,4)),Color("#241e1e"))
	draw_rect(Rect2(foot+Vector2(-14,3),Vector2(28*p.hp/p.max_hp,2)),tint)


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
		return # bị hạ: biến mất hẳn (cả bóng, vòng hành, thanh máu); hiệu ứng unit_die đã phát lúc gục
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
	var rs: float = REALM_SCALE[clampi(int(u.u.realm), 0, 2)]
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
	_hp_bar(self, hp_track, _disp_hp(u) / u.max_hp, st.gh, Color("#50d9a1"))
	_draw_tk_bar(u, hp_track.position.x, hp_track.end.y + 2, hp_track.size.x, a)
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
			sprite(unit_sprite(u.u), Vector2(cx + float(gt[0]), by), body, Color(VK.EL_COLOR[u.el], float(gt[1])), Color.TRANSPARENT, 0.0)
	_sq = _squash(st)
	if float(lk.get("squash", 0.0)) != 0.0:
		var sq := float(lk.squash)
		_sq *= Vector2(1.0 + sq * 0.6, 1.0 - sq)
	_rot = -0.1 * sin((1.0 - st.ln / LEAN_T) * PI) if st.ln > 0.0 else 0.0 # ngả ra sau, xoay quanh chân
	_pose = lk.get("pose", {})
	var action := "idle"
	var at := -1.0
	if _pose.is_empty() and VK.USE_CHIBI:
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
	elif _pose.is_empty():
		if float(chem[0]) > 0.022 and float(chem[0]) < 0.33:
			_pose = _chem_pose(float(chem[1]))
		elif u.sect == "dan" and float(tam[0]) > 0.0 and float(tam[0]) < 0.38:
			_pose = _tam_pose()
	if not _pose.is_empty():
		_rot += float(_pose.lean) * float(_pose.k)
	draw_unit_body(u.u, cx, by, s, haze(d, mod), action, at)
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
const BOSS_TITLE := {"lang_vuong": "Huyết Nguyệt Chi Chủ", "ho_vuong": "Cửu Vĩ Yêu Hậu", "huyen_quy": "Trấn Địa Cổ Thú"}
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
	_bb_sub = String(BOSS_TITLE.get(String(e.type), ""))
	_bb_t = BOSS_BANNER_T
	shake = maxf(shake, 1.0 if e.type == "huyen_quy" else 0.7)


## Băng tên boss kiểu nét bút mực (dùng CALLOUT_BRUSH): nét quét trái → phải, tên serif vàng ngà, danh hiệu tím.
func _draw_boss_banner() -> void:
	if _bb_t <= 0.0 or _bb_name == "":
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var age := BOSS_BANNER_T - _bb_t
	var a := clampf(minf(age / 0.15, _bb_t / 0.45), 0.0, 1.0)
	var cf := callout_font()
	var fs := 34
	var tw: float = cf.get_string_size(_bb_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := tw + 190.0
	var bh := 104.0
	var c := Vector2(W / 2.0, H * 0.3)
	var wipe := clampf(age / 0.32, 0.0, 1.0)
	var ts: Vector2 = CALLOUT_BRUSH.get_size()
	draw_texture_rect_region(CALLOUT_BRUSH, Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw * wipe, bh),
		Rect2(0, 0, ts.x * wipe, ts.y), Color(1, 1, 1, a))
	var ta := a * clampf((age - 0.14) / 0.2, 0.0, 1.0)
	var tx := lerpf(-10.0, 0.0, clampf((age - 0.14) / 0.2, 0.0, 1.0))
	var o := Vector2(c.x - 350 + tx, c.y + 8)
	draw_string_outline(cf, o, _bb_name, HORIZONTAL_ALIGNMENT_CENTER, 700, fs, 4, Color(0.05, 0.02, 0.01, 0.7 * ta))
	draw_string(cf, o, _bb_name, HORIZONTAL_ALIGNMENT_CENTER, 700, fs, Color(CALLOUT_TXT, ta))
	if _bb_sub != "":
		var sa := a * clampf((age - 0.3) / 0.25, 0.0, 1.0)
		var so := Vector2(c.x - 350, c.y + 32)
		draw_string_outline(cf, so, "— " + _bb_sub + " —", HORIZONTAL_ALIGNMENT_CENTER, 700, 15, 4, Color(0.04, 0.02, 0.01, 0.8 * sa))
		draw_string(cf, so, "— " + _bb_sub + " —", HORIZONTAL_ALIGNMENT_CENTER, 700, 15, Color(BOSS_SUB_COL, sa))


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
	var cx := ex(pos) + _recoil(st) * s
	if not d.has("gait"):
		cx += _lunge(e.atk_t, -1.0, 14.0)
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
		var stride: Vector2 = _last_stride.get(e.ord, Vector2(-1.0, 0.0))
		var since_step := _vt() - stride.x
		var active: bool = e.alive and e.stun_t <= 0.0
		var striking: bool = active and not clip.is_empty() and elapsed < float(clip.n) / clip.fps
		# Hai lần đặt chân mỗi chu kỳ. Hãm về lần gần nhất trước khi vồ, không trộn hai hình.
		if active and since_step < 0.075 and (not striking or elapsed < 0.06):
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
			cx -= 14.0 * reach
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
	if e.alive:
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
	if st.fl > 0.0: # chớp trắng (cả lúc vừa bị hạ)
		mod = Color(FLASH_MOD, mod.a)
	foot(Vector2(cx, by - 2), sz * 0.62, Color(VK.EL_COLOR[e.el], minf(mod.a, 1.0)))
	_sq = _squash(st)
	var lift: float = float(bp[1]) * kb + body_lift
	_rot = float(bp[2])
	if d.has("gait"):
		_rot += 0.04 * bounce - 0.22 * swipe
		_sq *= Vector2(1.0 + swipe * 0.09, 1.0 - swipe * 0.06)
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
		var top_y := by - sz * (1.0 - _sprite_top(path)) # đỉnh thật của hình (bỏ khoảng trống trong khung)
		var height := 6.0 if e.boss else 4.0
		var track := Rect2(cx - sz * 0.3, top_y - height - 4, sz * 0.6, height)
		var bounds := track.grow_individual(9, 4, 8, 4)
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
		_ebar_y[_rkey(e)] = track.position.y
		_enemy_labels.append([e, track, st.gh])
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
func _beam_u(e) -> float:
	return -float(e.beam_c) if float(e.beam_c) > 0.0 else Battle.BEAM_HOLD - float(e.beam_hold)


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


func _draw_vfx(v) -> void:
	if v.get("px", false):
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
			draw_line(start.lerp(tip,maxf(0,p-0.28)),point,Color(tint,a),3.0,true)
			draw_circle(point,4.0,tint)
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
			draw_line(Vector2(ux(v.from), uy(fr) - 10), t + Vector2(0, -10), Color(col, 0.25 * a), 3.0, true)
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


## Phần hồi chiêu tuyệt kĩ đã đầy 0 → 1 (-1 = không có tuyệt kĩ / tắt).
func _tk_fill(u) -> float:
	if battle == null or not u.has("tk") or not Battle.TK_ON:
		return -1.0
	var nxt: float = float(u.act_next)
	# chưa dùng lần nào: thanh chạy từ đầu trận tới lần đầu (VK.ACTIVES.first), không theo hồi chiêu
	var t0: float = 0.0 if absf(nxt - float(VK.ACTIVES[u.tk].first)) < 1e-4 else nxt - Actives.cd(String(u.tk), int(u.tk_lv))
	return clampf((battle.t - t0) / maxf(nxt - t0, 0.001), 0.0, 1.0)


## Thanh hồi chiêu tuyệt kĩ mảnh ngay dưới thanh máu (màu hành; đầy thì nhấp nháy sáng). Chỉ vẽ.
func _draw_tk_bar(u, x: float, y: float, w: float, a: float) -> void:
	var fill := _tk_fill(u)
	if fill < 0.0:
		return
	var h := 3.0
	draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.6 * a))
	var col: Color = VK.EL_COLOR[u.el]
	if fill >= 0.999:
		var pu := 0.5 + 0.5 * sin(clock * 10.0)
		draw_rect(Rect2(x, y, w, h), Color(col.lerp(Color.WHITE, 0.35 + 0.35 * pu), a))
		draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), Color(col, 0.35 * pu * a), false, 1.0)
	elif fill > 0.0:
		draw_rect(Rect2(x, y, w * fill, h), Color(col, 0.85 * a))


