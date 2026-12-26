extends RefCounted
## Trạng thái một ván và mọi hành động ở giai đoạn chuẩn bị (không phụ thuộc UI).

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Battle = preload("res://scripts/battle.gd")
const Shop = preload("res://scripts/shop.gd")
const Relics = preload("res://scripts/relics.gd")
const Passives = preload("res://scripts/passives.gd")
const Actives = preload("res://scripts/actives.gd")
const Routes = preload("res://scripts/routes.gd")

var seed_val := 0
var rng := RandomNumberGenerator.new() # luồng ngẫu nhiên riêng của Tông Môn Chiêu Mộ
var skill_rng := RandomNumberGenerator.new() # luồng riêng cho bảng chọn Trúc Cơ: không làm lệch luồng của bàn quay
var q_rng := RandomNumberGenerator.new() # luồng riêng rút phẩm chất: không làm lệch luồng của bàn quay
var roll_rng := RandomNumberGenerator.new() # luồng riêng rút chỉ số bẩm sinh (u.roll): không làm lệch các luồng khác
var tk_rng := RandomNumberGenerator.new() # luồng riêng rút tuyệt kĩ khi chiêu mộ: không làm lệch luồng của bàn quay
const OMEN_RATE := 0.30
const ENCOUNTER_RATE := 0.20
var omen_rng := RandomNumberGenerator.new()
var encounter_rng := RandomNumberGenerator.new()
var omen_cell := -1
var encounter := {}
var boon_rng := RandomNumberGenerator.new() # luồng riêng rút thẻ tuyệt kĩ khi đột phá: không làm lệch tk_rng (chiêu mộ)
## Thẻ đột phá (Boon, spec 2026-12-16-bi-dong-ba-canh-gioi-v2): false = hành vi cũ (chỉ bảng chọn Trúc Cơ), dùng làm đối chứng khi đo.
static var BOON_ON := true
## Ngã rẽ lộ trình (núm cho test: false = mọi ván đi theo VK.WAVES).
static var ROUTES_ON := true
const ROUTE_NO_RELIC := 10 # linh thạch thay thưởng khi hết cổ vật đúng bậc
const Formations = preload("res://scripts/formations.gd")
var heir_id := -1
var formation_focus := ""
var pill_stacks := 0
var boss_reroll := false
var sects: Array = []
var mods: Dictionary = {}
var way := ""
var trials := {}


func trial(key: String) -> bool:
	return trials.has("kn." + key)


func evolve_passive(uid: int, key: String) -> bool:
	var u = get_unit(uid)
	if phase != "prep" or not mods.get("evolve",false) or u == null or u.realm < 1:
		return false
	if not u.get("evolved","").is_empty() or not VK.PASSIVES.has(key) or not u.skills.has(key):
		return false
	u.evolved = key
	add_log(Txt.t("log.evolve", {"skill": skill_name(key)}))
	return true


func _income(value: int, reward: bool) -> int:
	var factor := 0.8 if trial("poverty") else 1.0
	if way == "life":
		factor *= 0.75
	if reward and way == "trade":
		factor *= 0.8
	return roundi(value * factor)

var stones := 50
## Số lần chiêu mộ trả giá đầy đủ: giá = SPIN_BASE + SPIN_STEP × paid_spins.
var paid_spins := 0
const SPIN_BASE := 10
const SPIN_STEP := 5
## Ván mới có sẵn 1 Thể tu không (luật hiện hành: không; các test cũ bật lại để dùng units[0]).
static var STARTER_UNIT := false
var stone_cap := VK.STONE_CAP
var veins := 10
var vein_max := VK.VEIN_MAX
var wave := 1
var miss := 0
## Tụ Linh giữ tiến độ qua các đợt, chỉ tích khi quay cả bàn trượt.
const SPIRIT_MAX := 3
var spirit := 0


func spirit_ready() -> bool:
	return mods.get("tu_linh", false) and spirit >= SPIRIT_MAX
var rerolls_used := 0 # số lượt Cải vận — rút lại 1 cung (reroll_cell) đã dùng trong đợt (tối đa reroll_max())
var grid: Array = []
var hits: Array = [] # chỉ số đường trúng (trong LINES) ở bước cuối của lần chiêu mộ gần nhất
var hit_cells: Array = [] # các ô (0–8) thuộc những đường đó — để làm sáng trên bàn
## Trung cung (ô 4, "viên chính") không bao giờ ra Tạp khí.
const CENTER := 4
## 12 đường xét trúng trên bàn 3×3: 3 hàng (trên → dưới), 3 cột (trái → phải), 2 chéo,
## rồi 4 cung tròn quanh ô góc trên vòng Bát Quái (Bắc–Đông Bắc–Đông, Đông–Đông Nam–Nam, Nam–Tây Nam–Tây,
## Tây–Tây Bắc–Bắc) — để mọi bộ ba cung liền nhau trên vòng đều tính. Phần tử giữa luôn là cung giữa đường.
const LINES := [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6],
	[1, 2, 5], [5, 8, 7], [7, 6, 3], [3, 0, 1]]
## Số đợt một ván (= VK.WAVES.size()); thắng đợt cuối là thắng ván.
const WAVE_COUNT := 30
## Đạo Vận cuối ván: mỗi boss đã hạ, và khi thắng ván.
const DAO_VAN_PER_BOSS := 2
const DAO_VAN_WIN := 4
## Chỉ xét 3 hàng ngang như luật cũ (để bộ cân bằng so sánh; luật hiện hành = false).
static var ONLY_ROWS := false
## Số đường trúng cùng lúc (trong một bước rơi) để được Tam Tài Hội Tụ.
const TAM_TAI_LINES := 3
## Núm kinh tế (static var để bot cân bằng chỉnh thử).
static var TAM_TAI_STONES := 5
static var WAVE_REWARD_BASE := 15
static var WAVE_REWARD_PER := 4
static var DISCARD_PER_PTS := 2
## Phụ thu gỡ thế cho lần thua thứ 1, 2, 3+ liên tiếp (còn máu). Chuỗi vượt bảng dùng phần tử cuối.
static var LOSS_STREAK_BONUS := [0, 5, 10]
var loss_streak := 0 # số đợt thua liên tiếp (còn máu); thắng thì về 0
## Yêu triều cảm ứng: hệ số nhân số yêu thường và máu/công boss, tự chỉnh theo kết quả đợt trước (update_surge).
## Thắng mà đội còn ≥ SURGE_EASY máu → +SURGE_STEP; thắng sát (< SURGE_HARD máu) → −SURGE_STEP; thua → −2 × SURGE_STEP.
## Kẹp trong [SURGE_MIN, SURGE_MAX]. SURGE_STEP = 0 là tắt.
static var SURGE_STEP := 0.08 # 2026-12-11: 0,05 → 0,08
static var SURGE_MIN := 0.85
static var SURGE_MAX := 1.6 # 2026-12-11: 1,3 → 1,6
static var SURGE_EASY := 0.7
static var SURGE_HARD := 0.3
var surge := 1.0
var steps: Array = [] # các bước rơi của lần chiêu mộ gần nhất (cho hiệu ứng)
const MAX_COMBO := 2
var qi := false
var shop # Phường Thị của ván (shop.gd)
var units: Array = []
## Khu vực chuẩn bị: từ cổng (0) đến giữa sân (5), độ sâu 0 (xa) → 2 (gần). Xếp ở bất kỳ đâu; giới hạn số người chỉ chặn vào trận (unit_cap).
const FIELD_MIN := 0.5
const FIELD_MAX := 5.0
const DEPTH_MAX := 2.0
const OVERLAP := 0.5 # thả lệch chân người khác dưới mức này (cả ngang lẫn sâu) là nhắm người đó: hợp thành / đổi chỗ
## Khoảng cách tối thiểu giữa hai đệ tử để không che hình nhau: gần hơn cả ngang lẫn sâu thì chỗ thả tự dịch ra.
const GAP_POS := 0.9 # ≈ 68 px sân = bề ngang thân
const GAP_ROW := 0.8 # ≈ 43 px sân: người đứng sau còn lộ đầu và vai
const ROW_K := 0.71 # 1 độ sâu = 54 px, 1 vị trí = 76 px (battle_view: gy / xp) → đo khoảng cách theo màn
const EPS := 0.001 # bù sai số dấu phẩy động (2,0 − 1,6 = 0,3999…)
## Chỗ trống đầu tiên cho đệ tử mới: vị trí 2,0 lùi về 0,5 rồi tiến tới 5,0 (bước 0,5);
## mỗi vị trí thử độ sâu 1,0 → 0,4 → 1,6 → 0 → 2,0. Thứ tự cố định → tất định.
const SPOT_POS := [2.0, 1.5, 1.0, 0.5, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0]
const SPOT_DEPTH := [1.0, 0.4, 1.6, 0.0, 2.0]
## Hợp thành (luật 2026-12-16): đệ tử chiêu mộ có tu vi mặc định 1 (mọi phẩm); hợp thành cộng tu vi người bị hợp.
## Mốc tuyệt đối: Luyện Khí đủ TRUC_CO_PTS, Trúc Cơ đủ KET_DAN_PTS, Kết Đan đủ NGUYEN_ANH_PTS, Nguyên Anh đủ VIEN_MAN_PTS (trần) → "Viên Mãn" (bình cảnh):
## không nhận hợp thành nữa; phải dùng đan đột phá (BREAK_PILL, mua ở Phường Thị) mới lên cảnh giới kế. Nguyên Anh Viên Mãn là trần.
## (static var để bộ cân bằng chỉnh thử được; giá trị mặc định là luật hiện hành)
static var TRUC_CO_PTS := 5
static var KET_DAN_PTS := 10
static var NGUYEN_ANH_PTS := 18
static var VIEN_MAN_PTS := 28
## Đan đột phá theo cảnh giới hiện tại (0 Luyện Khí → Trúc Cơ, 1 → Kết Đan, 2 → Nguyên Anh).
const BREAK_PILL := ["truc_co_dan", "ket_dan_dan", "nguyen_anh_dan"]
static var PTS_BONUS := 0.25 # hệ số HP/sát thương/hồi máu cộng mỗi tu vi thêm (trước 2026-12-04: 1,0)
## Số bị động tối đa mỗi đệ tử. Đủ rồi mà có bị động mới (hợp thành, Trúc Cơ) → vào hàng chờ `swap`: giữ nguyên hoặc thay 1 bị động cũ.
static var MAX_PASSIVES := 5
## Giới hạn đệ tử: MAX_UNITS_BASE cố định cả ván, + cây/Phường Thị (`unit_cap_add`; cây có 3 nút +1), không vượt MAX_UNITS_CAP.
## Chiêu mộ vẫn được khi đầy; vượt giới hạn thì phải hợp thành / tán công trước khi vào trận.
static var MAX_UNITS_BASE := 7
static var MAX_UNITS_CAP := 10
const SHINY_RATE := 0.01
const SHINY_SPEED := 15


# Independent roll per recruit, reproducible after loading a run.
func roll_shiny(uid: int) -> bool:
	var stream := RandomNumberGenerator.new()
	stream.seed = hash([seed_val, uid, "shiny"])
	return stream.randf() < SHINY_RATE


var nid := 1
var sel := -1
var log_lines: Array = []
var phase := "prep" # prep | battle | relic_pick | route_pick | end
## Đợt của ván này: VK.WAVES, các đợt của chặng thay theo đường đã chọn.
var waves: Array = VK.WAVES.duplicate(true)
var route_offer: Array = [] # id đường đang chờ chọn (pha "route_pick"); rỗng = không có ngã rẽ
var routes_taken := {} # chỉ số chặng → id đường
var routes_paid: Array = [] # chỉ số chặng đã trả thưởng
var result := ""
var first_merge_used := false
var leak_block_used := false
var first_quality_used := false # Thiên Phú đã áp cho đệ tử đầu tiên
var dao_van_earned := 0
var dao_van_breakdown: Array = []
var stats := {
	"early": 0, "recruited": 0, "spins": 0, "combos": 0,
	"spend": {"boi": 0, "spin": 0}, "ket_dan": [], "merges": 0, "lost_waves": 0,
	"bosses": [], # các đợt boss đã thắng (10/20/30)
	"q_counts": [0, 0, 0, 0], # số đệ tử chiêu mộ trên bàn theo bậc (Ngoại môn..Thiên kiêu)
	"q_early": 0, # phẩm cao nhất chiêu mộ được trong 5 đợt đầu (đo may mắn sớm, balance.gd)
}
## Thống kê sát thương (id đệ tử → số): đợt vừa đánh xong / cộng dồn cả ván. Chỉ để hiển thị.
var dmg_wave := {}
var dmg_run := {}
var cur_battle: WeakRef = null # trận do begin_battle tạo (WeakRef: Battle giữ g → tránh vòng tham chiếu), finish_wave đọc dmg_by rồi bỏ


func _init(s: int, m: Dictionary = {}) -> void:
	seed_val = s
	rng.seed = s
	skill_rng.seed = s ^ 0x5EED
	q_rng.seed = s ^ 0x9A11
	tk_rng.seed = s ^ 0x7C1D
	roll_rng.seed = s ^ 0x57A7
	omen_rng.seed = s ^ 0x42A7
	encounter_rng.seed = s ^ 0xC0DE
	boon_rng.seed = s ^ 0xB00E
	mods = m
	_next_omen()
	sects = VK.available_sects(mods)
	way = m.get("way","")
	trials = m.get("trials",{})
	shop = Shop.new(s, mods)
	shop.relics.pair_activated.connect(_log_pair)
	stones += int(mods.get("start_stones", 0))
	stone_cap += int(mods.get("cap_stones", 0))
	veins += int(mods.get("start_veins", 0))
	vein_max += int(mods.get("cap_veins", 0))
	if trial("veins"):
		vein_max = maxi(1, floori(vein_max * 0.7))
		veins = mini(vein_max,maxi(1,floori(veins * 0.7)))
	if mods.get("ultimate",false):
		veins = 1
		vein_max = 1
	if STARTER_UNIT:
		var u := make_unit("the")
		u.starter = true
		_apply_starter_mods(u)
		_apply_first_quality(u)
		u.pos = FIELD_MAX # Thể tu khởi đầu đứng ở đầu sân (FIELD_MAX, giáp giữa sân)
		units.append(u)
		add_log(Txt.t("log.new_run"))
	else:
		add_log(Txt.t("log.new_run_empty"))
	for i in int(mods.get("start_unit", 0)):
		var sect: String = sects[rng.randi_range(0, sects.size()-1)] # luôn rút để không lệch luồng ngẫu nhiên
		if i == 0 and bool(mods.get("choose_starter_sect", false)) and sects.has(String(mods.get("starter_sect", ""))):
			sect = String(mods.starter_sect)
		var extra := make_unit(sect)
		extra.starter = true
		_apply_starter_mods(extra)
		_apply_first_quality(extra)
		var sp := free_spot()
		extra.pos = sp.x
		extra.row = sp.y
		units.append(extra)
		add_log(Txt.t("log.extra_unit", {"sect": VK.sect_name(extra.sect), "pts": int(extra.pts)}))
	if way == "one" and not units.is_empty():
		heir_id = units[0].id
	for id in mods.get("start_items", []):
		# Song Tu: đan có sẵn trong túi đan (không vượt sức chứa túi)
		if shop.bag.size() < shop.bag_max():
			shop.bag.append({"id": id})
			add_log(Txt.t("log.start_item", {"item": Shop.item_name(id)}))
	for i in int(mods.get("start_relic", 0)):
		var pool: Array = Relics.ids_of_tier(1).filter(func(id): return not shop.relics.has(id) and shop.relic_useful(id))
		if not pool.is_empty():
			var r: String = pool[shop.rng.randi_range(0, pool.size() - 1)]
			shop.grant(r)
			add_log(Txt.t("log.start_relic", {"item": Shop.item_name(r)}))
	shop.max_realm = max_realm()
	shop.team_sects = team_sects()
	shop.restock()


# ---------- tiện ích ----------
## r: luồng ngẫu nhiên để rút bị động; mặc định là rng của bàn quay. Cửa hàng truyền rng riêng
## để mua đệ tử không làm lệch bàn quay.
func make_unit(sect: String, r: RandomNumberGenerator = null) -> Dictionary:
	if r == null:
		r = rng
	var pool: Array = VK.pool(sect, "luyen_khi", mods.get("passives_unlocked", []))
	var passive: String = pool[r.randi_range(0, pool.size() - 1)] # rút trong 3 skill Luyện Khí của môn (vẫn đúng một lần dùng rng)
	# skills: id bị động đang sở hữu → 1 (kĩ năng không còn cấp riêng: bậc theo cảnh giới, Passives.eff_lv); có thể sở hữu
	# bị động của môn khác. choice: bảng chọn Trúc Cơ đang chờ (id skill). swap: bị động mới chờ quyết (đã đủ MAX_PASSIVES) — [id, 1].
	# tk / tk_up: tuyệt kĩ chủ động (VK.ACTIVES, rút bằng tk_rng) và số thẻ Thăng Cấp đã nhận (0/1); bậc = Actives.unit_lv.
	# boons: lượt chọn thẻ đột phá còn chờ [{realm, kind: "tk"|"pas"}] — lượt đầu đang hiện thì thẻ nằm ở choice.
	# tk_buffs: buff tuyệt kĩ thường trực [{id, realm}] (realm = cảnh giới của lượt đã nhận, cho luật hợp thành).
	var u := {"id": nid, "sect": sect, "realm": 0, "pts": 1, "q": 0, "skills": {passive: 1}, "choice": [], "swap": [], "pending": false, "pos": -1.0, "row": 1.0, "starter": false,
		"tk": Actives.roll(sect, tk_rng), "tk_up": 0, "boons": [], "tk_buffs": [], "tk_hoa": false, "tk_hoa_realm": 0}
	u["roll"] = _roll_stats()
	u["arts"] = way == "arts"
	u["no_pills"] = trial("pills")
	if u.arts and pool.size() > 1:
		u.skills[pool[(pool.find(passive)+1) % pool.size()]] = 1
	if mods.get("inherit", false) and nid % 3 == 0:
		for mentor in units:
			if mentor.sect == sect:
				for key in mentor.skills:
					if not u.skills.has(key):
						u.skills[key] = 1
						break
			if u.skills.size() > (2 if u.arts else 1):
				break
	nid += 1
	return u


func add_log(m: String) -> void:
	log_lines.push_front(m)
	if log_lines.size() > 60:
		log_lines.pop_back()


func get_unit(id: int):
	for u in units:
		if u.id == id:
			return u
	return null


func on_field() -> Array:
	var f := units.filter(func(u): return u.pos >= 0.0)
	f.sort_custom(func(a, b): return a.row < b.row if a.row != b.row else a.pos < b.pos)
	return f


func choose_heir(id: int) -> bool:
	if phase != "prep" or not mods.get("heir", false) or get_unit(id) == null:
		return false
	heir_id = -1 if heir_id == id else id
	return true


func remove_unit(id: int) -> void:
	if heir_id == id:
		heir_id = -1
	units = units.filter(func(u): return u.id != id)
	if sel == id:
		sel = -1
	dmg_run.erase(id)
	dmg_wave.erase(id)


## Cộng bảng sát thương b vào bản sao của a (cùng hành vi PlayUI.dmg_merge; game.gd không preload play_ui.gd).
static func dmg_add(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = float(out.get(k, 0.0)) + float(b[k])
	return out


## Chuyển số sát thương của from_id sang to_id (hợp thành).
func _move_dmg(from_id: int, to_id: int) -> void:
	for d in [dmg_run, dmg_wave]:
		if d.has(from_id):
			d[to_id] = float(d.get(to_id, 0.0)) + float(d[from_id])
			d.erase(from_id)


## Cấp của bị động id ("the.a"…), 0 nếu chưa có.
static func skill_level(u, id: String) -> int:
	return int(u.skills.get(id, 0))


static func skill_name(id: String) -> String:
	return VK.passive_name(id)


## Tổng chỉ số cộng từ bị động: stat = "atk" | "hp" | "heal" | "aspd_pct". Mỗi skill cộng stats × bậc theo cảnh giới.
## Bị động kế thừa từ môn khác không cộng chỉ số (Passives.stat_active).
static func skill_bonus(u, stat: String) -> int:
	var tot := 0
	for id in u.skills:
		if not Passives.stat_active(u, id):
			continue
		tot += roundi(int(VK.PASSIVES[id].stats.get(stat, 0)) * Passives.eff_lv(u, id) * VK.skill_factor(u)) # bậc theo cảnh giới
	return tot


## Chữ mô tả chỉ số bị động id ở cấp lv, vd "+48 máu", "+1 công +8 máu".
static func passive_stat_text(id: String, lv: int) -> String:
	return Passives.stat_text(id, lv)


## Chỉ số cộng thêm từ cây cho môn của u (stat: hp, atk, aspd_pct, range, heal, slow, dr).
func sect_stat(u, stat: String) -> float:
	return float(mods.get("sect_stats", {}).get(u.sect, {}).get(stat, 0.0))


## Chỉ số cộng thêm từ cây cho mọi đệ tử (hp, hp_pct, atk_pct).
func all_stat(stat: String) -> float:
	return float(mods.get("all_stats", {}).get(stat, 0.0))


## Phẩm chất: hệ số công/máu/hồi theo q (0 Ngoại môn → 3 Thiên kiêu). Núm cân bằng.
## Sức mạnh bị động theo phẩm nằm ở Passives.Q_SKILL.
static var Q_MULT := [1.0, 1.15, 1.45, 1.9]
## Phẩm chất: hệ số tốc đánh và tầm cộng thêm (ô) theo q. Núm cân bằng.
static var Q_ASPD := [1.0, 1.05, 1.1, 1.2]
static var Q_RANGE := [0.0, 0.0, 0.25, 0.5]
## Trọng số rút phẩm [Ngoại môn, Nội môn, Chân truyền, Thiên kiêu] theo n = số cung cùng môn với đường trúng (6 dùng cho 6–8). Núm cân bằng.
## Thang ×10 (tổng 1000). 2026-12-07: Chân truyền/Thiên kiêu mạnh hơn → tỉ lệ ra hai phẩm này giảm một nửa, phần bớt dồn về Ngoại môn.
static var Q_WEIGHTS := {
	3: [730, 240, 25, 5],
	4: [575, 350, 60, 15],
	5: [440, 420, 110, 30],
	6: [325, 450, 165, 60],
	9: [0, 0, 0, 100],
}


## Chỉ số bẩm sinh: mỗi đệ tử rút riêng máu, công, tốc đánh, tầm một lần lúc tạo (u.roll = khoá → -1..1, 0 = đúng chỉ số
## gốc của môn); độc lập với phẩm, hợp thành giữ của người nhận. STAT_ROLL = false: mọi chỉ số đúng gốc (test số cũ).
const STAT_KEYS := ["hp", "atk", "aspd", "range"]
static var STAT_ROLL := true
## Biên độ ± (tỉ lệ) quanh chỉ số gốc. Núm cân bằng.
static var STAT_SPREAD := {"hp": 0.15, "atk": 0.15, "aspd": 0.10}
## Biên độ ± của tầm (ô): môn cận chiến (tầm gốc < MELEE_RANGE) hẹp hơn vì yêu áp sát ở Battle.UNIT_GAP.
static var RANGE_SPREAD := 0.3
static var RANGE_SPREAD_MELEE := 0.1
const MELEE_RANGE := 2.0


## Luôn rút đủ 4 lần trên roll_rng, kể cả khi STAT_ROLL tắt.
func _roll_stats() -> Dictionary:
	var out := {}
	for key in STAT_KEYS:
		var r := roll_rng.randf_range(-1.0, 1.0)
		out[key] = r if STAT_ROLL else 0.0
	return out


static func stat_roll(u, key: String) -> float:
	return clampf(float(u.get("roll", {}).get(key, 0.0)), -1.0, 1.0)


## Chỉ số của môn tại vị trí r (-1..1) trong khoảng dao động, chưa nhân tu vi / phẩm / bị động.
static func stat_at(sect: String, key: String, r: float) -> float:
	var base := float(VK.SECT[sect]["dmg" if key == "atk" else key])
	if key == "range":
		return base + r * (RANGE_SPREAD_MELEE if base < MELEE_RANGE else RANGE_SPREAD)
	return base * (1.0 + r * float(STAT_SPREAD[key]))


static func base_stat(u, key: String) -> float:
	return stat_at(u.sect, key, stat_roll(u, key))


## Bậc 1..5 của chỉ số bẩm sinh: khoảng dao động chia năm phần bằng nhau.
static func stat_tier(u, key: String) -> int:
	return clampi(floori((stat_roll(u, key) + 1.0) * 2.5) + 1, 1, 5)


func q_mult(u) -> float:
	return (VK.PEERLESS_STATS if u.get("shiny", false) else 1.0) * float(Q_MULT[clampi(int(u.get("q", 0)), 0, Q_MULT.size() - 1)])


## Rút phẩm (0..3) theo n = số cung cùng môn với đường trúng; luôn rút đúng một lần trên q_rng.
func roll_quality(n: int) -> int:
	var key := 9 if n >= 9 else (6 if n >= 6 else maxi(3, n))
	var w: Array = Q_WEIGHTS[key]
	var total := 0
	for x in w:
		total += int(x)
	var r := q_rng.randi_range(1, maxi(1, total))
	for i in w.size():
		r -= int(w[i])
		if r <= 0:
			return i
	return 0


## Hệ số tu vi: mỗi điểm sau điểm đầu cộng PTS_BONUS, mọi cảnh giới như nhau (cảnh giới cao chỉ cần nhiều điểm hơn).
func pts_mult(u) -> float:
	return 1.0 + PTS_BONUS * float(int(u.pts) - 1)


func _team_bonus(u) -> float:
	var bonus := 0.15 if heir_id >= 0 and u.get("id",-1) == heir_id else 0.0
	if mods.get("elite", false) and int(u.get("preview_count", on_field().size())) <= 6:
		bonus += 0.2
	if way == "one" and heir_id >= 0 and u.get("id",-1) == heir_id:
		bonus += 1.25 if mods.get("variant",false) else 1.0
	return bonus


func _relic_stats(u) -> float:
	var pct := float(shop.eff("realm_stat_pct")) if int(u.realm) >= 2 else 0.0
	var four := float(shop.eff("four_sect_pct")) # Thái Cực Đồ: đủ 4 môn khác nhau trên sân
	if four > 0.0:
		var on := {}
		for member in units:
			if member.pos >= 0:
				on[member.sect] = true
		if on.size() >= 4:
			pct += four
	return 1.0 + pct / 100.0


func u_max_hp(u) -> float:
	var h: float = base_stat(u, "hp") + float(skill_bonus(u, "hp")) + sect_stat(u, "hp") + all_stat("hp")
	h *= pts_mult(u) * q_mult(u)
	if u.realm >= 2:
		h *= 1.25
	if way == "body":
		h *= 1.4
	if u.get("evolved","") != "" and u.sect == "the":
		h *= 1.12
	h *= 1.0 + _team_bonus(u) + pill_stacks * 0.01 + (u.skills.size() * 0.03 if mods.get("body",false) else 0.0)
	return h * _relic_stats(u) * (1.0 + shop.eff("hp_pct", u.sect) / 100.0) * (1.0 + all_stat("hp_pct") / 100.0)


func u_dmg(u) -> float:
	var d: float = base_stat(u, "atk") + float(skill_bonus(u, "atk")) + sect_stat(u, "atk")
	if way == "war":
		d *= 1.4
	if u.get("evolved","") != "" and u.sect == "kiem":
		d *= 1.12
	return d * _relic_stats(u) * (1.0 + _team_bonus(u)) * pts_mult(u) * q_mult(u) * (1.0 + shop.eff("atk_pct", u.sect) / 100.0) * (1.0 + all_stat("atk_pct") / 100.0)


## Tốc đánh: số đòn mỗi giây (Đan sư: số lần hồi máu mỗi giây).
func u_aspd(u) -> float:
	var pct := minf(float(VK.FX_CAPS.aspd_pct), float(skill_bonus(u, "aspd_pct")) + sect_stat(u, "aspd_pct"))
	return (0.85 if way == "body" else 1.0) * base_stat(u, "aspd") * (1.0 + pct / 100.0) * (1.0 + shop.eff("aspd_pct", u.sect) / 100.0) * float(Q_ASPD[_q(u)]) * (1.0 + SHINY_SPEED / 100.0 if u.get("shiny", false) else 1.0)


## Tầm đánh (ô trên sân, đo theo khoảng cách thẳng cả ngang lẫn độ sâu).
func u_range(u) -> float:
	return base_stat(u, "range") + shop.eff("range_add", u.sect) + sect_stat(u, "range") + float(Q_RANGE[_q(u)])


func _q(u) -> int:
	return clampi(int(u.get("q", 0)), 0, Q_MULT.size() - 1)


func u_heal(u) -> float:
	var raw_heal := VK.DAN_HEAL_BASE + float(skill_bonus(u, "heal")) + sect_stat(u, "heal")
	return (1.15 if u.get("evolved","") != "" and u.sect == "dan" else 1.0) * raw_heal * pts_mult(u) * q_mult(u) * (1.0 + shop.eff("heal_pct") / 100.0) * VK.DAN_HEAL_MULT


# ---------- Tông Môn Chiêu Mộ ----------
## Số lần trượt liên tiếp để Khí vận tích tụ (Luyện Hư Đỉnh: 1).
func qi_need() -> int:
	return maxi(1, 2 - int(shop.eff("qi_need_minus")) + int(mods.get("qi_need_add", 0)))


## Giá chiêu mộ: SPIN_BASE + SPIN_STEP × paid_spins, giảm theo item (Bát Quái La Bàn), tối thiểu 1.
func spin_cost() -> int:
	if spirit_ready() or (bool(mods.get("first_spin_free", false)) and stats.spins == 0):
		return 0
	var base := SPIN_BASE + SPIN_STEP * paid_spins
	var k: float = 1.0 - shop.eff("spin_discount_pct") / 100.0
	if paid_spins == 0: # Đại Diễn: lần quay trả phí đầu tiên của mỗi đợt (paid_spins reset mỗi đợt)
		k *= 1.0 - float(mods.get("wave_first_spin_discount_pct", 0)) / 100.0
	return maxi(1, roundi(base * k * (1.2 if way == "fate" else 1.0)))


## Trọng số rút mỗi ô: mỗi môn phái SECT_WEIGHT, Tạp khí TAP_WEIGHT (+ tap_weight của cây kĩ năng).
const SECT_WEIGHT := 22
const TAP_WEIGHT := 24 # trước 12; tăng để chiêu mộ khó trúng hơn


## Trọng số rút mỗi ô: môn phái SECT_WEIGHT (× bùa Nhất Môn), Tạp khí TAP_WEIGHT + cây kĩ năng (× bùa Tụ Khí).
func sym_weights() -> Dictionary:
	var w := {}
	for k in sects:
		var mul := 1.3 if k == favored else 1.0 # Chủ Môn
		w[k] = maxi(0, roundi(SECT_WEIGHT * (1.0 + shop.eff("sect_weight_pct", k) / 100.0) * mul))
	var tap := maxi(0, TAP_WEIGHT + int(mods.get("tap_weight", 0)))
	w["tap"] = maxi(0, roundi(tap * (1.0 + shop.eff("tap_weight_pct") / 100.0)))
	return w


## Rút theo thứ tự the → kiem → loi → dan → tap (không item thì giống hệt luật cũ, cùng seed cùng bàn).
func roll_sym() -> String:
	var w := sym_weights()
	var total := 0
	for k in w:
		total += int(w[k])
	var r := rng.randi_range(0, total - 1)
	for k in sects + ["tap"]:
		if r < int(w[k]):
			return k
		r -= int(w[k])
	return "tap"


## Rút cho ô i: mọi cung (kể cả trung cung, từ 2026-12-06) đều rút như nhau, có thể ra Tạp khí.
func roll_cell(_i: int) -> String:
	return roll_sym()


var swap_used := false # Hoán Cung đã dùng trong đợt
var favored := "" # Chủ Môn: môn ưu tiên của đợt
var wave_spins := 0 # số lần chiêu mộ trong đợt hiện tại


## Rút bàn cho lần chiêu mộ kế trên rng: 9 ô (roll_cell), rồi Khí vận đè hàng giữa.
## Dùng chung cho spin và preview_center — cây trống thì thứ tự rút y hệt luật gốc.
func _draw_grid() -> Array:
	var gr: Array = []
	for i in 9:
		gr.append(roll_cell(i))
	if miss >= qi_need() or spirit_ready():
		var s: String = sects[rng.randi_range(0, sects.size()-1)]
		gr[3] = s
		gr[4] = s
		gr[5] = s
	return gr


## Tiên Tri: ký hiệu trung cung (ô 4) của lần chiêu mộ kế (đã tính Khí vận); không đổi trạng thái. "" nếu không có nút.
func preview_center() -> String:
	if not bool(mods.get("preview_col", false)):
		return ""
	var saved := rng.state
	var gr := _draw_grid()
	rng.state = saved
	return gr[CENTER]


## Vòng ngoài của bàn theo chiều kim đồng hồ.
const RING := [0, 1, 2, 5, 8, 7, 6, 3]


## Hai cung liền nhau trên vòng Bát Quái: kề nhau trên vòng ngoài, hoặc một trong hai là trung cung.
static func cells_adjacent(a: int, b: int) -> bool:
	if a == b or mini(a, b) < 0 or maxi(a, b) > 8:
		return false
	return a == CENTER or b == CENTER or absi(RING.find(a) - RING.find(b)) in [1, RING.size() - 1]


## Hoán Cung: 1 lần mỗi đợt, miễn phí, cần đã có bàn. a = b = -1: chỉ hỏi còn dùng được không.
## Bàn còn đường trúng (combo chạm trần) thì không cho đổi, tránh nhận lại đệ tử của đường đã tính.
func can_swap(a := -1, b := -1) -> bool:
	if not bool(mods.get("swap_cell", false)) or phase != "prep" or swap_used or grid.size() != 9 or not line_hits(grid).is_empty():
		return false
	return (a == -1 and b == -1) or (cells_adjacent(a, b) and grid[a] != grid[b])


## Đổi chỗ hai cung liền nhau rồi xét đường + combo như Cải vận: không tính là một lần chiêu mộ, không đổi Khí vận.
func swap_cells(a: int, b: int) -> bool:
	if a < 0 or not can_swap(a, b):
		return false
	swap_used = true
	fate_power = 0
	var gr := grid.duplicate()
	gr[a] = grid[b]
	gr[b] = grid[a]
	if not _resolve(gr):
		add_log(Txt.t("log.swap_miss"))
	return true


## Chủ Môn: chọn môn ưu tiên (trọng số ×1,3) trước lần chiêu mộ đầu của đợt.
func set_favored(sect: String) -> bool:
	if not bool(mods.get("favored_sect", false)) or phase != "prep" or wave_spins > 0 or not sects.has(sect):
		return false
	favored = sect
	return true


func spin() -> void:
	if phase != "prep":
		return
	var cost := spin_cost()
	if stones < cost:
		add_log(Txt.t("log.no_stones"))
		return
	stones -= cost
	var empowered := spirit_ready()
	if cost > 0 and not empowered:
		paid_spins += 1
	stats.spins += 1
	wave_spins += 1
	qi = miss >= qi_need()
	var gr := _draw_grid()
	if empowered:
		spirit = 0
		add_log(Txt.t("log.spirit_spin"))
	var any_hit := _resolve(gr, omen_cell)
	_next_omen()
	fate_power = 0
	if not any_hit:
		if mods.get("tu_linh", false):
			spirit = mini(SPIRIT_MAX, spirit + 1)
		if mods.get("cai_menh", false) and not near_cells().is_empty():
			fate_power = 1
		miss += 1
		if mods.get("trade",false):
			shop.miss_discount = mini(3, shop.miss_discount + 1)
		var rf := mini(int(mods.get("miss_refund", 0)), cost)
		if rf > 0:
			stones += rf
			add_log(Txt.t("log.miss_refund", {"n": rf}))
		else:
			add_log(Txt.t("log.miss"))
	else:
		miss = 0
	shop.on_spin()


## Số lượt rút lại 1 cung mỗi đợt: 1 + cây (Tái Chuyển, mods respin_add).
func reroll_max() -> int:
	return 1 + int(shop.eff("reroll_add")) + int(mods.get("respin_add", 0)) + int(boss_reroll) + (2 if way == "fate" else 0)


## Số lần rơi tối đa mỗi lần chiêu mộ: MAX_COMBO + cây (Liên Hoàn).
func max_combo() -> int:
	return MAX_COMBO + int(mods.get("max_combo_add", 0))


## Rút lại 1 cung: miễn phí, reroll_max() lần mỗi đợt, chỉ khi đã có bàn. i = -1: hỏi còn lượt không (chưa chọn cung).
## Không tính vào Khí vận (miss giữ nguyên) và không tính là một lần chiêu mộ.
func can_reroll(i := -1) -> bool:
	if i < -1 or i > 8:
		return false
	return phase == "prep" and rerolls_used < reroll_max() and grid.size() == 9


## Số lần thử tối đa để ký hiệu mới khác ký hiệu cũ (vẫn tất định: rút tiếp trên rng).
const REROLL_TRIES := 16
var fate_power := 0


## Mỗi ô thiếu có thể khép nhiều đường. Hai ô Tạp khí không tạo cơ hội.
func near_cells() -> Dictionary:
	var targets := {}
	if grid.size() != 9 or not line_hits(grid).is_empty():
		return targets
	for li in (3 if ONLY_ROWS else LINES.size()):
		var line: Array = LINES[li]
		for j in 3:
			var sect: String = grid[line[(j + 1) % 3]]
			if sect != "tap" and sect == grid[line[(j + 2) % 3]]:
				var i: int = line[j]
				if not targets.has(i):
					targets[i] = []
				if not targets[i].has(sect):
					targets[i].append(sect)
	return targets


func can_change_fate(i: int) -> bool:
	return phase == "prep" and mods.get("cai_menh", false) and fate_power > 0 and near_cells().has(i)


func change_fate(i: int) -> bool:
	if not can_change_fate(i):
		return false
	fate_power = 0
	var won := _resolve(_redraw_cell(i))
	add_log(Txt.t("log.fate_hit" if won else "log.fate_miss"))
	return true


## Bàn sau khi rút lại cung i. no_tap (Hoành Chuyển): không nhận Tạp khí.
func _redraw_cell(i: int, no_tap := false) -> Array:
	var gr := grid.duplicate()
	for attempt in REROLL_TRIES + 1:
		gr[i] = roll_cell(i)
		if gr[i] != grid[i] and not (no_tap and gr[i] == "tap"):
			return gr
	if no_tap: # hết lượt thử: rút đều trong các môn khác
		var pool: Array = sects.filter(func(s): return s != grid[i])
		if not pool.is_empty():
			gr[i] = pool[rng.randi_range(0, pool.size() - 1)]
	return gr


## Rút lại ký hiệu của cung i (0–8) trên rng của bàn, các cung khác giữ nguyên; ký hiệu mới luôn khác cũ
## (Tạp khí cũng có thể ra, kể cả ở trung cung). ◇ Hoành Chuyển (mods reroll_no_tap): không ra Tạp khí.
## Xong xét đường + combo như chiêu mộ.
func reroll_cell(i: int) -> bool:
	if i < 0 or not can_reroll(i):
		return false
	rerolls_used += 1
	stats["rerolls"] = int(stats.get("rerolls", 0)) + 1
	fate_power = 0
	if not _resolve(_redraw_cell(i, bool(mods.get("reroll_no_tap", false)))):
		add_log(Txt.t("log.reroll_miss"))
	return true


func _next_omen() -> void:
	omen_cell = omen_rng.randi_range(0, 8) if mods.get("thien_co", false) and omen_rng.randf() < OMEN_RATE else -1


## Hai ứng viên chia sẻ mọi thuộc tính ngoài tuyệt kĩ. Mặc định giữ người đầu trong mô phỏng.
func choose_encounter(uid: int, tk: String) -> bool:
	if phase != "prep" or encounter.is_empty() or encounter.uid != uid or not encounter.options.has(tk):
		return false
	var u = get_unit(uid)
	if u == null or u.tk != encounter.options[0]:
		return false
	u.tk = tk
	encounter = {}
	add_log(Txt.t("log.encounter", {"sect": VK.sect_name(u.sect), "skill": Actives.tk_name(tk)}))
	return true


func _resolve(gr: Array, omen := -1) -> bool:
	encounter = {}
	# Đánh giá 12 đường (3 hàng, 3 cột, 2 chéo, 4 cung tròn quanh ô góc) + combo kiểu rơi: mọi ô thuộc đường trúng biến mất,
	# trong từng cột ô còn lại dồn xuống, ô mới rơi vào từ trên. Tối đa MAX_COMBO lần rơi mỗi lần chiêu mộ.
	# Ô mới rút trên luồng ngẫu nhiên của bàn (cột trái → phải) → vẫn tất định.
	steps = []
	var cur: Array = gr
	var any_hit := false
	var combo := 0
	var h: Array = []
	var cells: Array = []
	while true:
		h = line_hits(cur)
		cells = line_cells(h)
		if h.size() >= TAM_TAI_LINES:
			var tt := TAM_TAI_STONES + int(mods.get("tam_tai_add", 0))
			stones += tt
			add_log(Txt.t("log.triad", {"n": tt}))
		if combo > 0 and not h.is_empty():
			stats.combos += 1
			add_log(Txt.t("log.combo", {"n": int(combo + 1)}))
		steps.append({"grid": cur.duplicate(), "hits": h.duplicate(), "cells": cells.duplicate(), "recruits": [], "recruit_ids": []})
		if h.is_empty():
			break
		any_hit = true
		if combo >= max_combo():
			break
		combo += 1
		var ng: Array = cur.duplicate()
		for c in 3:
			var surv: Array = []
			for r in 3:
				if not cells.has(r * 3 + c):
					surv.append(cur[r * 3 + c])
			var col: Array = []
			for k in 3 - surv.size():
				col.append(roll_sym())
			col.append_array(surv)
			for r in 3:
				ng[r * 3 + c] = col[r]
		cur = ng
	# mỗi đường trúng (kể cả ở các bước combo) ra 1 đệ tử tu vi 1 của môn đó, theo thứ tự bước rơi rồi thứ tự đường
	var candidate = null
	for st in steps:
		st.omen_uid = -1
		for li in st.hits:
			var s: String = st.grid[LINES[li][0]]
			var n: int = st.grid.count(s) # số cung cùng môn ở bước rơi này
			var q := roll_quality(n)
			var upgraded: bool = omen >= 0 and LINES[li].has(omen) and q < VK.QUALITY.size() - 1
			if upgraded:
				q += 1
				omen = -1
			var nu := recruit(s, 1, null, q)
			q = nu.q
			stats.q_counts[q] += 1
			if wave <= 5:
				stats.q_early = maxi(int(stats.q_early), q)
			if upgraded:
				st.omen_uid = nu.id
				add_log(Txt.t("log.omen_up", {"sect": VK.sect_name(s), "quality": VK.unit_quality(nu)}))
			if candidate == null or nu.q > candidate.q:
				candidate = nu
			st.recruits.append(s)
			st.recruit_ids.append(nu.id)
		omen = -1 # chỉ bàn đầu tiên, không áp dụng lại sau khi các ô rơi
	if candidate != null and mods.get("co_duyen", false) and encounter_rng.randf() < ENCOUNTER_RATE:
		var options := Actives.pool(candidate.sect)
		options.erase(candidate.tk)
		if not options.is_empty():
			var other: String = options[encounter_rng.randi_range(0, options.size() - 1)]
			encounter = {"uid": candidate.id, "options": [candidate.tk, other]}
	grid = cur
	hits = h
	hit_cells = cells
	return any_hit


## Các đường trúng trên bàn g (chỉ số trong LINES): ba ô cùng một biểu tượng môn phái (Tạp khí không tính).
func line_hits(g: Array) -> Array:
	var out := []
	for li in (3 if ONLY_ROWS else LINES.size()):
		var l: Array = LINES[li]
		var a: String = g[l[0]]
		if a != "tap" and a == g[l[1]] and a == g[l[2]]:
			out.append(li)
	return out


## Tập ô (0–8, tăng dần) thuộc các đường trúng.
static func line_cells(line_ids: Array) -> Array:
	var out := []
	for li in line_ids:
		for i in LINES[li]:
			if not out.has(i):
				out.append(i)
	out.sort()
	return out


## Chiêu mộ: đệ tử mới ra sân ngay ở chỗ trống đầu tiên. Tu vi khởi đầu mặc định 1, không phụ thuộc phẩm (pts > 1: cửa hàng).
## r: xem make_unit. Trả về đệ tử đó.
func recruit(sect: String, pts := 1, r: RandomNumberGenerator = null, q := 0) -> Dictionary:
	var u := make_unit(sect, r)
	u.shiny = q == 4 or roll_shiny(u.id)
	u.q = 3 if u.shiny else q
	_apply_first_quality(u)
	if pts > 1:
		set_pts(u, pts)
	if u.pts < unit_threshold(u):
		set_pts(u, mini(unit_threshold(u), int(u.pts) + int(shop.eff("recruit_pts_add"))))
	stats.recruited += 1
	if wave <= 2:
		stats.early += 1
	var sp := free_spot()
	u.pos = sp.x
	u.row = sp.y
	units.append(u)
	if way == "one" and heir_id == -1:
		heir_id = u.id
	sel = u.id
	add_log(Txt.t("log.recruit_quality" if int(u.q) > 0 else "log.recruit",
		{"quality": VK.unit_quality(u), "sect": VK.sect_name(sect), "realm": realm_name(u)}))
	return u


## Tiên Thiên: cộng tu vi khởi đầu cho một đệ tử khởi đầu.
func _apply_starter_mods(u: Dictionary) -> void:
	var add := int(mods.get("start_unit_pts", 0))
	if add > 0:
		set_pts(u, int(u.pts) + add)


## Thiên Phú: đệ tử đầu tiên của ván ít nhất là Nội môn.
func _apply_first_quality(u: Dictionary) -> void:
	if first_quality_used or not bool(mods.get("starter_quality", false)):
		return
	first_quality_used = true
	if int(u.q) < 1:
		u.q = 1
		add_log(Txt.t("log.talent_quality", {"sect": VK.sect_name(u.sect), "quality": VK.quality_name(1)}))


## Đặt tu vi cho u (cửa hàng, đan dược, Truyền Công), tối đa VIEN_MAN_PTS. Cảnh giới KHÔNG tự lên (cần đan đột phá);
## auto_realm = true (Admin, test): lên thẳng cảnh giới theo tu vi như đã dùng đủ đan.
func set_pts(u: Dictionary, pts: int, auto_realm := false) -> void:
	u.pts = clampi(pts, 1, VIEN_MAN_PTS)
	if auto_realm:
		_raise_realm(u, maxi(int(u.realm), realm_for(int(u.pts) - int(u.get("arts",false)))))


## Lên cảnh giới r (> hiện tại): lần đầu qua Trúc Cơ mở bảng chọn bị động; lần đầu tới Kết Đan ghi thống kê.
func _raise_realm(u: Dictionary, r: int) -> void:
	var old_realm: int = int(u.realm)
	if r <= old_realm:
		return
	u.realm = r
	add_log(Txt.t("log.realm_up", {"sect": VK.sect_name(u.sect), "realm": VK.realm_name(r)}))
	if BOON_ON:
		for rr in range(old_realm + 1, r + 1):
			queue_boons(u, rr)
	elif old_realm == 0 and r >= 1:
		offer_truc_co(u)
	if old_realm < 2 and r >= 2:
		stats.ket_dan.append(VK.sect_name(u.sect))


## Đột phá bằng đan: u phải đang Viên Mãn (bình cảnh) và chưa tới Kết Đan. Trả true nếu lên cảnh giới.
func breakthrough(u: Dictionary) -> bool:
	if break_pill(u) == "":
		return false
	_raise_realm(u, int(u.realm) + 1)
	return true


# ---------- đội hình: xếp tự do trong khu vực chuẩn bị ----------
func toggle_select(id: int) -> void:
	sel = -1 if sel == id else id


func snap_pos(p: float) -> float:
	return clampf(snappedf(p, 0.01), FIELD_MIN, FIELD_MAX)


## Đặt đệ tử quanh vị trí p (0,5 → 5), độ sâu row (0 → 2) (vượt unit_cap vẫn đặt được, chỉ không được vào trận).
## Chỗ đứng thật do drop_spot() quyết định: trúng chân người khác thì đổi chỗ, sát quá thì dịch ra chỗ trống gần nhất.
## Người được đặt chưa đứng đâu (chỉ xảy ra trong test) thì người bị đổi dời sang chỗ trống đầu tiên.
func place(id: int, p: float, row := 1.0) -> bool:
	var u = get_unit(id)
	if u == null:
		return false
	var from := Vector2(float(u.pos), float(u.row))
	var spot := drop_spot(id, p, row)
	var occ = get_unit(int(spot.swap))
	u.pos = spot.pos
	u.row = spot.row
	if occ != null:
		if from.x < 0.0:
			occ.pos = -1.0 # tạm rời sân để free_spot() không tính người này
			from = free_spot()
		occ.pos = from.x
		occ.row = from.y
	sel = id
	return true


## Thả đệ tử id ở (p, row) thì đứng đâu: {pos, row, swap}. swap = id người sẽ đổi chỗ (−1 = không có); đổi chỗ thì
## đứng đúng chỗ người đó. Không đổi trạng thái: sân dùng để vẽ dấu chỗ đứng, place() dùng để đặt thật.
func drop_spot(id: int, p: float, row: float) -> Dictionary:
	p = snap_pos(p)
	row = clampf(row, 0.0, DEPTH_MAX)
	var occ = occupant(p, row, id)
	if occ != null:
		return {"pos": float(occ.pos), "row": float(occ.row), "swap": int(occ.id)}
	var at := _fit_spot(p, row, id)
	return {"pos": at.x, "row": at.y, "swap": -1}


## Chỗ gần (p, row) nhất mà không che hình ai (đo theo màn). Vùng cấm quanh mỗi người là hình chữ nhật nên chỗ gần nhất luôn có
## toạ độ là p / row hoặc mép một vùng cấm. Sân chật quá thì giảm dần khoảng cách.
func _fit_spot(p: float, row: float, except_id: int) -> Vector2:
	for k in [1.0, 0.8, 0.6]:
		var xs := [p]
		var ys := [row]
		for o in units:
			if o.id == except_id or o.pos < 0.0:
				continue
			for side in [-1.0, 1.0]:
				var x: float = float(o.pos) + side * GAP_POS * k
				var y: float = float(o.row) + side * GAP_ROW * k
				if x >= FIELD_MIN - EPS and x <= FIELD_MAX + EPS:
					xs.append(clampf(x, FIELD_MIN, FIELD_MAX))
				if y >= -EPS and y <= DEPTH_MAX + EPS:
					ys.append(clampf(y, 0.0, DEPTH_MAX))
		var best := Vector2(-1, -1)
		var best_d := INF
		for x in xs:
			for y in ys:
				var d := Vector2(x - p, (y - row) * ROW_K).length_squared()
				if d < best_d - EPS * EPS and _clear(x, y, except_id, k):
					best = Vector2(x, y)
					best_d = d
		if best.x >= 0.0:
			return best
	return Vector2(p, row)


## Không ai đứng trong khoảng GAP_POS × GAP_ROW (nhân k) quanh (p, row).
func _clear(p: float, row: float, except_id: int, k := 1.0) -> bool:
	for o in units:
		if o.id != except_id and o.pos >= 0.0 and absf(float(o.pos) - p) < GAP_POS * k - EPS and absf(float(o.row) - row) < GAP_ROW * k - EPS:
			return false
	return true


## Chỗ đứng cho đệ tử mới: ô đầu tiên trong SPOT_* không che hình ai; hết thì ô chưa ai đứng đè (OVERLAP). Sân kín: (FIELD_MIN; 1,0).
func free_spot() -> Vector2:
	for p in SPOT_POS:
		for d in SPOT_DEPTH:
			if _clear(p, d, -1):
				return Vector2(p, d)
	for p in SPOT_POS:
		for d in SPOT_DEPTH:
			if occupant(p, d, -1) == null:
				return Vector2(p, d)
	return Vector2(FIELD_MIN, 1.0)


## Người có chân gần (p, row) nhất trong khoảng OVERLAP: thả vào đó là nhắm người này (hợp thành / đổi chỗ).
func occupant(p: float, row: float, except_id: int):
	var best = null
	var best_d := INF
	for o in on_field():
		var dx := absf(float(o.pos) - p)
		var dy := absf(float(o.row) - row)
		if o.id == except_id or dx >= OVERLAP - EPS or dy >= OVERLAP - EPS:
			continue
		var d := Vector2(dx, dy * ROW_K).length_squared()
		if d < best_d:
			best = o
			best_d = d
	return best


var washed := false # Tẩy Tủy đã dùng trong đợt
var wash_old := {} # {uid, roll}: bộ chỉ số trước khi tẩy, đổi lại được tới khi vào trận


func can_wash(id: int) -> bool:
	var u = get_unit(id)
	return bool(mods.get("wash_roll", false)) and not washed and phase == "prep" and u != null and int(u.realm) == 0


## Tẩy Tủy: rút lại chỉ số bẩm sinh của 1 đệ tử Luyện Khí, 1 lần mỗi đợt.
func wash(id: int) -> bool:
	if not can_wash(id):
		return false
	var u = get_unit(id)
	wash_old = {"uid": id, "roll": u.roll.duplicate()}
	u.roll = _roll_stats()
	washed = true
	add_log(Txt.t("log.wash", {"sect": VK.sect_name(u.sect)}))
	return true


func can_wash_undo(id: int) -> bool:
	return phase == "prep" and int(wash_old.get("uid", -1)) == id and get_unit(id) != null


## Lấy lại bộ chỉ số trước khi tẩy (lượt tẩy của đợt vẫn tính là đã dùng).
func wash_undo(id: int) -> bool:
	if not can_wash_undo(id):
		return false
	get_unit(id).roll = wash_old.roll
	wash_old = {}
	return true


## Đồng môn nhận Truyền Công: tu vi cao nhất, hoà → id nhỏ nhất; null nếu không có.
func _truyen_target(u):
	var best = null
	for o in units:
		if o.id != u.id and o.pos >= 0.0 and o.sect == u.sect and (best == null or int(o.pts) > int(best.pts) or (int(o.pts) == int(best.pts) and o.id < best.id)):
			best = o
	return best


func can_truyen_cong(id: int) -> bool:
	var u = get_unit(id)
	return phase == "prep" and bool(mods.get("truyen_cong", false)) and u != null and int(u.pts) >= 3 and _truyen_target(u) != null


## Phế bỏ đệ tử: nhận linh thạch; truyen = Truyền Công (nếu được): đồng môn +tu vi/3 thay vì linh thạch.
func tan_cong(id: int, truyen := false) -> void:
	var u = get_unit(id)
	if u == null:
		return
	if truyen and can_truyen_cong(id):
		var t = _truyen_target(u)
		var tc_gain: int = int(u.pts) / 3
		remove_unit(id)
		set_pts(t, int(t.pts) + tc_gain)
		add_log(Txt.t("log.transfer", {"sect": VK.sect_name(t.sect), "n": tc_gain}))
		return
	remove_unit(id)
	var gain: int = discard_gain(u)
	stones += gain
	add_log(Txt.t("log.discard", {"sect": VK.sect_name(u.sect), "n": gain}))


## Hệ số linh thạch giải tán theo phẩm q (0 Ngoại môn → 3 Thiên kiêu). Núm kinh tế.
static var DISCARD_Q := [1.0, 1.25, 1.5, 2.0]


static func discard_q(u) -> float:
	return float(DISCARD_Q[clampi(int(u.get("q", 0)), 0, DISCARD_Q.size() - 1)])


## Linh thạch nhận khi phế bỏ u (không tính cây): tu vi × giá mỗi tu vi × hệ số phẩm.
static func discard_value(u) -> int:
	return roundi(DISCARD_PER_PTS * int(u.pts) * discard_q(u))


## Linh thạch nhận khi phế bỏ u (2/tu vi + cây Hoàn Nguyên) × hệ số phẩm `DISCARD_Q`.
func discard_gain(u) -> int:
	return roundi((DISCARD_PER_PTS + int(mods.get("discard_add", 0))) * int(u.pts) * discard_q(u))


## Lãi cuối đợt (Sinh Lợi): +1 mỗi `per` linh thạch đang giữ, tối đa `max`.
func interest_gain() -> int:
	var it: Dictionary = mods.get("interest", {})
	var per := int(it.get("per", 0))
	var relic_per := int(shop.eff("interest_per"))
	if relic_per > 0:
		per = mini(per, relic_per) if per > 0 else relic_per
	if per <= 0:
		return 0
	return _income(mini(int(it.get("max", 0)) + int(shop.eff("interest_cap_add")), stones / per),false)


## Thưởng vượt đợt hiện tại. Phần gốc (BASE + PER × đợt) nhân reward_mult() — co theo sức đội; cộng thêm từ
## Phường Thị / cây kĩ năng giữ nguyên.
## Cảnh giới cao nhất trong đội (0 Luyện Khí .. 2 Kết Đan) — Quầy Đan chỉ bày đan có realm ≤ giá trị này.
## Các môn đang có trong đội (không trùng) — Tuyển Tú lọc cổ vật theo môn.
func team_sects() -> Array:
	var out := []
	for u in units:
		if not out.has(u.sect):
			out.append(u.sect)
	return out


func max_realm() -> int:
	var r := 0
	for u in units:
		r = maxi(r, int(u.realm))
	return r


func wave_reward() -> int:
	var base := roundi(float(WAVE_REWARD_BASE + WAVE_REWARD_PER * wave) * reward_mult())
	return _income(base + int(shop.eff("wave_reward_add")) + int(mods.get("wave_reward_add", 0)),true)


## Kinh tế co giãn (2026-12-11): tính lại mỗi đợt theo yêu triều cảm ứng (surge — đo sức đội qua kết quả các đợt
## trước). Đội đang thắng dễ (surge > 1) nhận ít thưởng hơn để không giàu lên quá nhanh; đội chật vật (surge < 1)
## được bù. Hệ số = 1 − REWARD_SURGE_K × (surge − 1), kẹp [REWARD_MULT_MIN, REWARD_MULT_MAX]. K = 0 là tắt.
static var REWARD_SURGE_K := 1.0
static var REWARD_MULT_MIN := 0.7
static var REWARD_MULT_MAX := 1.15


func reward_mult() -> float:
	return clampf(1.0 - REWARD_SURGE_K * (surge - 1.0), REWARD_MULT_MIN, REWARD_MULT_MAX)


## Phụ thu gỡ thế khi đang có chuỗi thua k (k ≥ 1).
func loss_streak_bonus(k: int) -> int:
	if k <= 0:
		return 0
	return int(LOSS_STREAK_BONUS[mini(k, LOSS_STREAK_BONUS.size()) - 1]) + int(mods.get("loss_streak_add", 0))


## Ván có kết thúc sau đợt hiện tại với kết quả res không.
func run_ends(res: String) -> bool:
	return (res == "win" and wave == WAVE_COUNT) or (res == "lose" and veins <= 0)


## Linh thạch nhận khi kết thúc đợt hiện tại với kết quả res (gọi TRƯỚC finish_wave). Hết ván thì 0.
func wave_end_reward(res: String) -> int:
	if run_ends(res):
		return 0
	if res == "win":
		return wave_reward()
	return wave_reward() + _income(loss_streak_bonus(loss_streak + 1),true)


# ---------- hợp thành & cảnh giới ----------
## "Luyện Khí tầng 3", "Trúc Cơ", "Kết Đan"; đủ mốc (bình cảnh) thì "<cảnh giới> Viên Mãn".
static func realm_name(u) -> String:
	if bottleneck(u):
		return Txt.t("ui.unit.realm_full", {"realm": VK.realm_name(int(u.realm))})
	if int(u.realm) == 0:
		return Txt.t("ui.unit.realm_level", {"n": int(u.pts)})
	return VK.realm_name(int(u.realm))


## Mốc tu vi phải đạt ở cảnh giới realm (đủ mốc = Viên Mãn).
static func realm_cap(realm: int) -> int:
	return [TRUC_CO_PTS, KET_DAN_PTS, NGUYEN_ANH_PTS, VIEN_MAN_PTS][clampi(realm, 0, 3)]


## Mốc của cảnh giới trước (đáy thanh tiến độ).
static func realm_floor(realm: int) -> int:
	return [0, TRUC_CO_PTS, KET_DAN_PTS, NGUYEN_ANH_PTS][clampi(realm, 0, 3)]


## Mốc Viên Mãn ở cảnh giới realm; đường arts +1, trừ cảnh giới cuối (trần).
static func threshold(realm: int, arts: bool) -> int:
	return realm_cap(realm) + (1 if arts and realm < VK.REALM_COUNT - 1 else 0)


static func unit_threshold(u) -> int:
	return threshold(int(u.realm), bool(u.get("arts", false)))


## Đang Viên Mãn (đủ mốc cảnh giới hiện tại): không nhận hợp thành tới khi đột phá.
static func bottleneck(u) -> bool:
	return int(u.pts) >= unit_threshold(u)


## Đan cần để đột phá (id trong items.json); rỗng nếu chưa Viên Mãn hoặc đã ở cảnh giới cuối (trần).
static func break_pill(u) -> String:
	if int(u.realm) >= BREAK_PILL.size() or not bottleneck(u):
		return ""
	return BREAK_PILL[int(u.realm)]


## Các đan đột phá đang có người cần (Phường Thị đảm bảo bày bán).
func needed_pills() -> Array:
	if trial("pills"):
		return []
	var out := []
	for u in units:
		var p := break_pill(u)
		if p != "" and not out.has(p):
			out.append(p)
	return out


static func realm_for(pts: int) -> int:
	if pts >= NGUYEN_ANH_PTS:
		return 3
	if pts >= KET_DAN_PTS:
		return 2
	if pts >= TRUC_CO_PTS:
		return 1
	return 0


## Người nhận có tu vi pts ở cảnh giới realm còn nhận hợp thành được không (chưa Viên Mãn).
static func merge_ok(pts: int, realm: int) -> bool:
	return pts < realm_cap(realm)


## Lý do không hợp được (khác môn, người nhận đang Viên Mãn); rỗng nếu hợp được (hoặc thiếu người / cùng người — can_merge lo).
func merge_block_reason(target_id: int, donor_id: int) -> String:
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	if t == null or d == null or t.id == d.id:
		return ""
	if t.sect != d.sect:
		return Txt.t("merge.block_sect")
	if BOON_ON and (has_pending(t) or has_pending(d)): # BOON_ON = false: giữ luật cũ (hợp được khi còn bảng chọn)
		return Txt.t("merge.block_choice")
	if not bottleneck(t):
		return ""
	if int(t.realm) >= BREAK_PILL.size():
		return Txt.t("merge.block_cap", {"realm": realm_name(t)})
	return Txt.t("merge.block_pill", {"realm": realm_name(t), "pill": Shop.item_name(BREAK_PILL[int(t.realm)])})


## Chỉ hợp được đệ tử cùng môn, người nhận chưa Viên Mãn (luật 2026-12-16).
func can_merge(target_id: int, donor_id: int) -> bool:
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	return t != null and d != null and t.id != d.id and merge_block_reason(target_id, donor_id) == ""


## Tu vi người nhận được cộng khi hợp với người bị hợp d (dùng chung cho merge và merge_preview).
func merge_gain(d) -> int:
	var gain: int = d.pts
	if not first_merge_used:
		gain += int(mods.get("merge_bonus_first", 0))
	return gain


## Bị động sau khi d hợp vào t (không đổi trạng thái). Kĩ năng không còn cấp: hợp thành không tăng bậc bị động.
## Cùng môn: t học mọi bị động của d mà t chưa có (dư MAX_PASSIVES thì vào hàng chờ, cap_skills).
## Khác môn (game không còn cho hợp khác môn — can_merge chặn; nhánh này giữ cho Song Truyền, xem docs/TODO.md): t học 1 bị động
## của d mà t chưa có (đứng trước trong kho).
static func merged_skills(t, d, two := false) -> Dictionary:
	var out: Dictionary = t.skills.duplicate()
	if t.sect == d.sect:
		for id in d.skills:
			out[id] = 1
	else:
		var n := 0
		for id in VK.PASSIVES:
			if n < (2 if two else 1) and d.skills.has(id) and not out.has(id):
				out[id] = 1
				n += 1
	return out


## Phẩm sau khi d hợp vào t: phẩm cao hơn.
static func merged_q(t, d) -> int:
	return maxi(int(t.get("q", 0)), int(d.get("q", 0)))


## Xem trước kết quả hợp thành, không đổi trạng thái. Rỗng nếu không hợp được.
## Trả về: pts_from/pts_to, pct_from/pct_to (% chỉ số cộng thêm), realm_from/realm_to,
## name_to (tên cảnh giới sau khi hợp), learned ([id, 1] bị động học mới),
## inherit (tên bị động học mới), d_atk/d_hp (công/máu cộng thêm từ bị động, chưa nhân tu vi),
## tk_from, tk_to (tuyệt kĩ trước/sau), tk_up_to (Thăng Cấp sau khi hợp), left (số tu vi còn thiếu tới cảnh giới kế, -1 nếu đã Kết Đan), move_to_field,
## q_from/q_to (phẩm trước/sau khi hợp).
func merge_preview(target_id: int, donor_id: int) -> Dictionary:
	if not can_merge(target_id, donor_id):
		return {}
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	var s: Dictionary = VK.SECT[t.sect]
	var pts_to: int = mini(VIEN_MAN_PTS, int(t.pts) + merge_gain(d))
	var realm_to: int = int(t.realm) # cảnh giới chỉ lên bằng đan đột phá
	var cross: bool = t.sect != d.sect
	var q_to := merged_q(t, d)
	# Song Truyền (cross_merge_two): bị động thứ hai cũng qua trần MAX_PASSIVES như mọi bị động mới — dư thì vào hàng chờ swap.
	var split := cap_skills(t.skills, merged_skills(t, d, bool(mods.get("cross_merge_two", false))))
	var after: Dictionary = split.kept
	var learned := []
	var inherit := []
	for id in after:
		if not t.skills.has(id):
			learned.append([id, 1])
			inherit.append(skill_name(id))
	# chỉ số thật trước/sau khi hợp (máu, công) — giao diện hiện số, không hiện %
	var sim := {"shiny": t.get("shiny", false) or d.get("shiny", false), "arts": t.get("arts",false), "evolved": t.get("evolved",""), "id": t.id, "preview_count": on_field().size() - int(d.pos >= 0.0), "sect": t.sect, "skills": after, "pts": pts_to, "realm": realm_to, "q": q_to, "roll": t.get("roll", {})} # chỉ số bẩm sinh giữ của người nhận
	var left: int = maxi(0, unit_threshold(sim) - pts_to)
	var pill := break_pill(sim)
	var tk: Array = Actives.merged(t, d)
	var mb: Dictionary = Actives.merged_buffs(t, d, tk[0])
	var mh: Dictionary = Actives.merged_hoa(t, d, tk[0])
	return {
		"buffs_to": mb.buffs.map(func(e): return String(e.id)), "buffs_lost": mb.lost,
		"hoa_from": Actives.is_hoa(t), "hoa_to": bool(mh.hoa), "hoa_lost": mh.lost,
		"sect": t.sect, "pts_from": int(t.pts), "pts_to": pts_to,
		"pct_from": int(round((pts_mult(t) - 1.0) * 100.0)),
		"pct_to": int(round((pts_mult({"pts": pts_to}) - 1.0) * 100.0)),
		"realm_from": int(t.realm), "realm_to": realm_to,
		"name_to": realm_name({"realm": realm_to, "pts": pts_to}),
		"learned": learned, "inherit": inherit, "over": split.over,
		"truc_co": int(t.realm) < 1 and realm_to >= 1,
		"d_atk": skill_bonus({"sect": t.sect, "skills": after}, "atk") - skill_bonus(t, "atk"),
		"d_hp": skill_bonus({"sect": t.sect, "skills": after}, "hp") - skill_bonus(t, "hp"),
		"hp_from": ceili(u_max_hp(t)), "hp_to": ceili(u_max_hp(sim)),
		"atk_from": u_dmg(t), "atk_to": u_dmg(sim),
		"tk_from": Actives.unit_tk(t), "tk_to": tk[0], "tk_up_to": tk[1],
		"free_break": trial("pills"), "left": left, "vien_man": left == 0, "pill": Shop.item_name(pill) if pill != "" else "",
		"move_to_field": d.pos >= 0.0 and t.pos < 0.0,
		"cross": cross, "sect_to": VK.sect_name(t.sect), "sect_from": VK.sect_name(d.sect),
		"promoted": d.get("shiny", false) and not t.get("shiny", false), "q_from": int(t.get("q", 0)), "q_to": q_to,
	}


## Các dòng chữ ngắn mô tả bản xem trước (dùng cho nhãn khi kéo và nút hợp thành).
static func merge_preview_lines(p: Dictionary) -> Array:
	if p.is_empty():
		return []
	var lines := [Txt.t("merge.stats", {"pts": int(p.pts_from), "pts_to": int(p.pts_to), "hp": int(p.hp_from), "hp_to": int(p.hp_to), "atk": "%.1f" % p.atk_from, "atk_to": "%.1f" % p.atk_to})]
	if p.realm_to > p.realm_from:
		lines.append(Txt.t("merge.realm_up_pick" if p.get("truc_co", false) else "merge.realm_up", {"realm": p.name_to}))
	elif p.left > 0:
		lines.append(Txt.t("merge.left", {"realm": p.name_to, "n": int(p.left)}))
	elif String(p.get("pill", "")) != "":
		lines.append(Txt.t("merge.free_break" if p.get("free_break",false) else "merge.need_pill", {"realm": p.name_to, "pill": p.pill}))
	else:
		lines.append(p.name_to)
	var tk_to := String(p.get("tk_to", ""))
	if tk_to != "" and tk_to != String(p.tk_from):
		lines.append(Txt.t("merge.skill", {"skill": Actives.tk_name(tk_to)}))
	if bool(p.get("hoa_to", false)) and not bool(p.get("hoa_from", false)) and tk_to != "":
		lines.append(Txt.t("merge.hoa", {"skill": Actives.hoa_name(tk_to)}))
	var lost: Array = p.get("buffs_lost", []).map(func(b): return Actives.buff_name(b))
	lost.append_array(p.get("hoa_lost", []).map(func(n): return Txt.t("merge.lost_hoa", {"skill": String(n)})))
	if not lost.is_empty():
		lines.append(Txt.t("merge.lost", {"list": Txt.list(lost)}))
	var owner := {"sect": String(p.get("sect", ""))}
	for e in p.get("learned", []):
		var st: String = Passives.stat_note(e[0], Passives.realm_lv(int(p.get("realm_to", 0))), Passives.stat_active(owner, e[0]))
		lines.append(Txt.t("merge.learn_stat" if st != "" else "merge.learn", {"skill": skill_name(e[0]), "stat": st}))
	for e in p.get("over", []):
		lines.append(Txt.t("merge.over", {"n": MAX_PASSIVES, "skill": skill_name(e[0])}))
	if p.get("promoted", false):
		lines.append(Txt.t("merge.quality", {"quality": Txt.t("quality.peerless")}))
	elif int(p.get("q_to", 0)) != int(p.get("q_from", 0)):
		lines.append(Txt.t("merge.quality", {"quality": VK.quality_name(int(p.q_to))}))
	return lines


## Hợp thành: người bị hợp biến mất, người nhận cộng tu vi, bị động đổi theo merged_skills, có thể lên cảnh giới.
## Chỉ hợp cùng môn (can_merge); lấy phẩm cao hơn (merged_q);
## chỉ số bẩm sinh (roll) giữ của người nhận.
func merge(target_id: int, donor_id: int) -> bool:
	if not can_merge(target_id, donor_id):
		return false
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	var gain: int = merge_gain(d)
	var promoted: bool = d.get("shiny", false) and not t.get("shiny", false)
	if promoted:
		t.shiny = true
	first_merge_used = true
	t.pts = mini(VIEN_MAN_PTS, int(t.pts) + gain)
	var cross: bool = t.sect != d.sect
	# Song Truyền (cross_merge_two): bị động thứ hai cũng qua trần MAX_PASSIVES như mọi bị động mới — dư thì vào hàng chờ swap.
	var split := cap_skills(t.skills, merged_skills(t, d, bool(mods.get("cross_merge_two", false))))
	var after: Dictionary = split.kept
	var changes := []
	for id in after:
		if not t.skills.has(id):
			changes.append(Txt.t("log.change.learn", {"skill": skill_name(id)}))
	t.skills = after
	var tk: Array = Actives.merged(t, d)
	var mb: Dictionary = Actives.merged_buffs(t, d, tk[0]) # cách (a): buff của nguồn nhận ở mốc cao hơn đích bị bỏ
	var mh: Dictionary = Actives.merged_hoa(t, d, tk[0]) # Hoá đi theo chiêu; cách (a) như buff
	t.tk = tk[0]
	t.tk_up = tk[1]
	t.tk_buffs = mb.buffs
	if bool(mh.hoa) and not Actives.is_hoa(t):
		changes.append(Txt.t("log.change.hoa", {"skill": Actives.hoa_name(tk[0])}))
	t.tk_hoa = bool(mh.hoa)
	t.tk_hoa_realm = int(mh.realm)
	var lost: Array = mb.lost.map(func(b): return Actives.buff_name(b))
	lost.append_array(mh.lost.map(func(n): return Txt.t("merge.lost_hoa", {"skill": String(n)})))
	if not lost.is_empty():
		changes.append(Txt.t("log.change.lost", {"list": Txt.list(lost)}))
	var q_to := merged_q(t, d)
	if promoted or q_to != int(t.get("q", 0)):
		changes.append(Txt.t("log.change.quality", {"quality": Txt.t("quality.peerless") if promoted else VK.quality_name(q_to)}))
	t.q = q_to
	queue_swap(t, split.over)
	if d.pos >= 0.0 and t.pos < 0.0:
		t.pos = d.pos # người nhận đứng vào chỗ của người bị hợp
		t.row = d.row
	_move_dmg(donor_id, t.id)
	remove_unit(donor_id)
	sel = t.id
	stats.merges += 1
	add_log(Txt.t((("log.merge_cross" if cross else "log.merge") if changes.is_empty() else ("log.merge_cross_changes" if cross else "log.merge_changes")),
		{"sect": VK.sect_name(t.sect), "pts": int(t.pts), "from": VK.sect_name(d.sect), "changes": Txt.list(changes)}))
	if break_pill(t) != "":
		add_log(Txt.t("log.full_free" if trial("pills") else "log.full_pill", {"sect": VK.sect_name(t.sect), "realm": realm_name(t), "pill": Shop.item_name(break_pill(t))}))
	return true


## Mở bảng chọn bị động Trúc Cơ cho u (dùng skill_rng riêng); dùng chung cho merge và set_pts.
func offer_truc_co(u: Dictionary) -> void:
	u.choice = Passives.offer(u, skill_rng, mods.get("passives_unlocked", []), int(mods.get("offer_add", 0)))
	if not u.choice.is_empty():
		add_log(Txt.t("log.offer_passive", {"sect": VK.sect_name(u.sect), "n": u.choice.size()}))


var offer_reroll_used := false


func can_reroll_offer(unit_id: int) -> bool:
	var u = get_unit(unit_id)
	if u == null or u.choice.is_empty():
		return false
	return bool(mods.get("offer_reroll", false)) and not offer_reroll_used


## Tái Ngộ: rút lại bảng chọn đang hiện của đệ tử (1 lần mỗi ván). Lượt tuyệt kĩ rút bằng boon_rng, lượt bị động bằng
## skill_rng; thử vài lần để ra bộ thẻ khác bộ cũ (kho quá ít thì có thể trùng).
func reroll_offer(unit_id: int) -> bool:
	if not can_reroll_offer(unit_id):
		return false
	offer_reroll_used = true
	var u = get_unit(unit_id)
	var old: Array = u.choice.duplicate()
	var head := boon_head(u)
	for i in 8:
		u.choice = _draw_boon(u, head) if not head.is_empty() else Passives.offer(u, skill_rng, mods.get("passives_unlocked", []), int(mods.get("offer_add", 0)))
		if u.choice != old:
			break
	add_log(Txt.t("log.reoffer", {"sect": VK.sect_name(u.sect)}))
	return true


# ---------- thẻ đột phá (Boon) ----------
## Mỗi lần lên cảnh giới realm: một lượt thẻ tuyệt kĩ; riêng Trúc Cơ thêm lượt bị động (công pháp của môn + công pháp chung).
func queue_boons(u: Dictionary, realm: int) -> void:
	if not u.has("boons"):
		u.boons = []
	u.boons.append({"realm": realm, "kind": "tk"})
	if realm == 1:
		u.boons.append({"realm": realm, "kind": "pas"})
	_advance_boons(u)


## Lượt đang hiện (hoặc sắp hiện) của u; {} nếu không còn lượt.
static func boon_head(u) -> Dictionary:
	var q: Array = u.get("boons", [])
	return q[0] if not q.is_empty() else {}


## Rút thẻ cho lượt head (chỉ gọi khi lượt lên đầu hoặc Tái Ngộ).
func _draw_boon(u: Dictionary, head: Dictionary) -> Array:
	if String(head.get("kind", "")) == "tk":
		return Actives.offer_tk(u, boon_rng)
	return Passives.offer(u, skill_rng, mods.get("passives_unlocked", []), int(mods.get("offer_add", 0)))


## Lượt đầu chưa có thẻ thì rút; lượt không còn thẻ nào thì bỏ qua. Chờ xong bảng giữ/thay (swap) mới rút lượt kế.
func _advance_boons(u: Dictionary) -> void:
	if not u.choice.is_empty() or not u.get("swap", []).is_empty():
		return
	var q: Array = u.get("boons", [])
	while not q.is_empty():
		var cards := _draw_boon(u, q[0])
		if cards.is_empty():
			q.pop_front()
			continue
		u.choice = cards
		var what := "log.boon_skill" if String(q[0].kind) == "tk" else "log.boon_passive"
		add_log(Txt.t(what, {"sect": VK.sect_name(u.sect), "realm": VK.realm_name(int(q[0].realm)), "n": cards.size()}))
		return


## Chọn thẻ card ở lượt tuyệt kĩ đang hiện của u. False nếu không đúng lượt / thẻ không có trong bảng (không đổi gì).
## replace = id buff cũ bị thay khi thẻ Tăng lực đến lúc đã đủ ô (bắt buộc trong trường hợp đó, xem needs_replace).
## ver = choice_ver lúc giao diện hiện bảng (−1 = không kiểm); khác phiên bản hiện tại thì từ chối (nhấn kép / thẻ cũ).
func pick_boon(unit_id: int, card: String, replace := "", ver := -1) -> bool:
	var u = get_unit(unit_id)
	if u == null or String(boon_head(u).get("kind", "")) != "tk" or not u.choice.has(card):
		return false
	if ver >= 0 and ver != choice_ver(u):
		return false
	if needs_replace(u, card) and not Actives.unit_buffs(u).has(replace):
		return false
	var realm := int(boon_head(u).realm)
	if card == "tkh" or card.begins_with("tks:"):
		var result := Actives.transform_result(u, card, realm)
		u.merge(result.state, true)
		if card == "tkh":
			add_log(Txt.t("log.got_hoa", {"sect": VK.sect_name(u.sect), "skill": Actives.unit_tk_name(u)}))
		else:
			add_log(Txt.t("log.switch_skill", {"sect": VK.sect_name(u.sect), "skill": Actives.unit_tk_name(u)}))
	elif card.begins_with("tkb:"):
		var b := card.substr(4)
		if b == "lv":
			u.tk_up = 1
		elif needs_replace(u, card):
			var i: int = Actives.unit_buffs(u).find(replace)
			u.tk_buffs[i] = {"id": b, "realm": realm}
			add_log(Txt.t("log.drop_buff", {"sect": VK.sect_name(u.sect), "buff": Actives.buff_name(replace)}))
		else:
			u.tk_buffs.append({"id": b, "realm": realm})
		add_log(Txt.t("log.got_buff", {"sect": VK.sect_name(u.sect), "buff": Actives.buff_name(b), "skill": Actives.tk_name(Actives.unit_tk(u))}))
	else:
		return false
	u.choice = []
	u.boons.pop_front()
	_advance_boons(u)
	return true


## Thẻ Tăng lực card (không phải Thăng Cấp) cần chọn buff cũ để thay vì u đã đủ VK.TK_BUFF_SLOTS buff.
static func needs_replace(u, card: String) -> bool:
	return card.begins_with("tkb:") and card != "tkb:lv" and Actives.unit_buffs(u).size() >= VK.TK_BUFF_SLOTS


## Phiên bản bảng chọn đang hiện của u: đổi khi rút / rút lại / sang lượt. Giao diện gửi kèm khi chọn để chặn
## nhấn kép hoặc thẻ của bảng đã thay (pick_boon / choose_passive tham số ver).
static func choice_ver(u) -> int:
	return hash([u.get("choice", []), u.get("boons", []).size(), u.get("swap", []).size(), u.get("skills", {}).size(), u.get("tk_buffs", []).size(), int(u.get("tk_up", 0))])


## Còn lựa chọn (thẻ đột phá, bảng chọn, giữ/thay) chưa xong.
static func has_pending(u) -> bool:
	return not u.choice.is_empty() or not u.get("swap", []).is_empty() or not u.get("boons", []).is_empty()


## ---------- giới hạn đệ tử ----------
## Số đệ tử tối đa được vào trận ở đợt hiện tại.
func unit_cap() -> int:
	if way == "one" or trial("alone"):
		return 5
	return mini(MAX_UNITS_CAP, MAX_UNITS_BASE + int(mods.get("unit_cap_add", 0)) + int(shop.eff("unit_cap_add")))


## Số người vượt giới hạn (0 nếu chưa vượt).
func over_cap() -> int:
	return maxi(0, units.size() - unit_cap())


## Id những người "dư": vào tông môn sau cùng (id lớn nhất) — chỉ để đánh dấu trên UI.
func over_cap_ids() -> Array:
	var n := over_cap()
	if n == 0:
		return []
	var ids: Array = units.map(func(u): return u.id)
	ids.sort()
	return ids.slice(ids.size() - n)


## Tới đầu một chặng chưa chọn đường thì mở ngã rẽ. Người gọi tự đặt phase = next_phase().
func offer_route() -> void:
	var leg := Routes.leg_at(wave)
	route_offer = Routes.options(leg) if ROUTES_ON and not routes_taken.has(leg) else []


## Pha kế trong lúc chuẩn bị: nhận thưởng cổ vật → chọn đường → chuẩn bị.
func next_phase() -> String:
	if not shop.relic_offer.is_empty():
		return "relic_pick"
	return "route_pick" if not route_offer.is_empty() else "prep"


func pick_route(id: String) -> bool:
	if phase != "route_pick" or not route_offer.has(id):
		return false
	waves = Routes.with_route(waves, id)
	routes_taken[Routes.leg_of(id)] = id
	route_offer = []
	phase = next_phase()
	add_log(Txt.t("log.route", {"route": Routes.title(id)}))
	return true


## Trả thưởng của chặng vừa đi hết (leg = -1: không phải cuối chặng). Đan không vào túi được thì đổi theo giá gốc.
func _pay_route(leg: int) -> void:
	if not routes_taken.has(leg) or routes_paid.has(leg):
		return
	routes_paid.append(leg)
	var rw: Dictionary = Routes.route(routes_taken[leg]).reward
	var cash := 0
	if rw.type == "relic":
		shop.roll_tier_offer(int(rw.tier), int(rw.n))
		if shop.relic_offer.is_empty():
			cash = ROUTE_NO_RELIC
	else:
		var got := 0
		for i in int(rw.n):
			if trial("pills") or shop.bag.size() >= shop.bag_max():
				cash += int(Shop.item(rw.item).price)
			else:
				shop.bag.append({"id": rw.item})
				got += 1
		if got > 0:
			add_log(Txt.t("log.route_pill", {"n": got, "item": Shop.item_name(rw.item)}))
	if cash > 0:
		stones += cash
		add_log(Txt.t("log.route_cash", {"n": cash}))


## Vào trận được khi: đang chuẩn bị, không còn bảng chọn chờ, không vượt giới hạn đệ tử.
func can_begin_battle() -> bool:
	return phase == "prep" and pending_choice_ids().is_empty() and over_cap() == 0 and shop.relic_offer.is_empty() and route_offer.is_empty()


## Kế hoạch "Tự sắp xếp" để về đúng giới hạn: mỗi bước {"op": "merge", "t", "d"} hoặc {"op": "tan", "id"}.
## Ưu tiên hợp cùng môn (người yếu nhất vào người mạnh nhất cùng môn); hết cặp cùng môn thì tán công người yếu nhất.
## "Yếu" = phẩm thấp, rồi tu vi thấp, rồi id lớn (vào sau). Không đổi trạng thái — fit_cap() mới thực hiện.
## Chỉ chọn người nhận chưa Viên Mãn (merge_ok trên tu vi giả lập; tu vi cộng như merge_gain, kể cả Ngộ Tính lần hợp đầu).
func fit_cap_plan() -> Array:
	var plan := []
	var bonus_left := not first_merge_used
	var left: Array = units.map(func(u): return {"id": u.id, "sect": u.sect, "q": 4 if u.get("shiny", false) else int(u.get("q", 0)), "pts": int(u.pts), "realm": int(u.realm), "busy": BOON_ON and has_pending(u)})
	var weaker := func(a, b): # a yếu hơn b?
		if a.q != b.q:
			return a.q < b.q
		if a.pts != b.pts:
			return a.pts < b.pts
		return a.id > b.id
	var n := maxi(0, left.size() - unit_cap())
	while n > 0:
		left.sort_custom(weaker)
		var step := {}
		for d in left: # yếu nhất trước
			for i in range(left.size() - 1, -1, -1): # mạnh nhất cùng môn
				var t = left[i]
				if t.id != d.id and t.sect == d.sect and not t.busy and not d.busy and int(t.pts) < threshold(int(t.realm), way == "arts"):
					step = {"op": "merge", "t": t.id, "d": d.id}
					t.pts = mini(VIEN_MAN_PTS, t.pts + d.pts + (int(mods.get("merge_bonus_first", 0)) if bonus_left else 0))
					t.q = maxi(t.q, d.q) # kết quả lấy phẩm cao hơn (merged_q)
					bonus_left = false
					break
			if not step.is_empty():
				break
		if step.is_empty():
			step = {"op": "tan", "id": left[0].id}
		var gone: int = step.get("d", step.get("id", -1))
		left = left.filter(func(x): return x.id != gone)
		plan.append(step)
		n -= 1
	return plan


## Mô tả kế hoạch cho tooltip nút "Tự sắp xếp".
func fit_cap_lines(plan: Array) -> Array:
	var out := []
	for s in plan:
		if s.op == "merge":
			var t = get_unit(s.t)
			var d = get_unit(s.d)
			out.append(Txt.t("ui.fit.merge", {"from": VK.sect_name(d.sect), "from_pts": int(d.pts), "to": VK.sect_name(t.sect), "to_pts": int(t.pts)}))
		else:
			var u = get_unit(s.id)
			out.append(Txt.t("ui.fit.discard", {"sect": VK.sect_name(u.sect), "pts": int(u.pts), "n": int(discard_gain(u))}))
	return out


## Thực hiện fit_cap_plan(). Hợp thành có thể mở bảng chọn Trúc Cơ / giữ-thay bị động (như hợp tay).
func fit_cap() -> void:
	if phase != "prep":
		return
	for s in fit_cap_plan():
		if s.op == "merge":
			merge(s.t, s.d)
		else:
			tan_cong(s.id)


## Id các đệ tử còn bảng chọn đang chờ (Trúc Cơ hoặc giữ/thay bị động); còn thì chưa được vào trận.
## Chọn cổ vật thưởng boss (bảng chọn sau đợt boss).
func _log_pair(id: String) -> void:
	add_log(Txt.t("log.pair", {"pair": Relics.pair_name(id)}))


func choose_relic(id: String, ver := -1) -> bool:
	if ver >= 0 and ver != shop.offer_ver:
		return false
	if not shop.choose_relic(id):
		return false
	phase = next_phase()
	add_log(Txt.t("log.route_relic" if shop.relic_src == "route" else "log.boss_relic", {"item": shop.item_name(id)}))
	return true


func pending_choice_ids() -> Array:
	return units.filter(func(u): return has_pending(u)).map(func(u): return u.id)


## Tách bị động sau khi đổi (after) theo trần MAX_PASSIVES: bị động đã có (before) luôn giữ (kể cả lên cấp);
## bị động mới được nhận theo thứ tự cho tới khi đủ, phần dư vào `over` ([id, cấp]) để người chơi quyết.
static func cap_skills(before: Dictionary, after: Dictionary) -> Dictionary:
	var kept := {}
	var over := []
	for id in after:
		if before.has(id):
			kept[id] = after[id]
	for id in after:
		if before.has(id):
			continue
		if kept.size() < MAX_PASSIVES:
			kept[id] = after[id]
		else:
			over.append([id, int(after[id])])
	return {"kept": kept, "over": over}


## Đưa bị động dư vào hàng chờ của u (trùng id thì giữ cấp cao hơn).
func queue_swap(u: Dictionary, over: Array) -> void:
	if over.is_empty():
		return
	if not u.has("swap"):
		u.swap = []
	for e in over:
		var found := false
		for q in u.swap:
			if q[0] == e[0]:
				q[1] = maxi(int(q[1]), int(e[1]))
				found = true
		if not found:
			u.swap.append([e[0], int(e[1])])
		add_log(Txt.t("log.swap_ask", {"sect": VK.sect_name(u.sect), "n": MAX_PASSIVES, "skill": skill_name(e[0])}))


## Quyết bị động đầu hàng chờ: replace_id "" = giữ bị động hiện có (bỏ bị động mới); khác "" = bỏ replace_id, học bị động mới.
func resolve_swap(unit_id: int, replace_id: String) -> bool:
	var u = get_unit(unit_id)
	if u == null or u.get("swap", []).is_empty():
		return false
	if replace_id != "" and not u.skills.has(replace_id):
		return false
	var e: Array = u.swap.pop_front()
	if replace_id == "":
		add_log(Txt.t("log.swap_keep", {"sect": VK.sect_name(u.sect), "skill": skill_name(e[0])}))
	else:
		if u.get("evolved","") == replace_id:
			u.evolved = ""
		u.skills.erase(replace_id)
		u.skills[e[0]] = 1
		add_log(Txt.t("log.swap_done", {"sect": VK.sect_name(u.sect), "old": skill_name(replace_id), "skill": skill_name(e[0])}))
	_advance_boons(u)
	return true


## Chọn skill_id trong bảng chọn Trúc Cơ của đệ tử (đã có thì không đổi gì). False nếu không hợp lệ.
func choose_passive(unit_id: int, skill_id: String, ver := -1) -> bool:
	var u = get_unit(unit_id)
	if u == null or not u.choice.has(skill_id) or String(boon_head(u).get("kind", "pas")) != "pas":
		return false
	if ver >= 0 and ver != choice_ver(u):
		return false
	u.choice = []
	if not u.get("boons", []).is_empty():
		u.boons.pop_front()
	if not u.skills.has(skill_id) and u.skills.size() >= MAX_PASSIVES:
		queue_swap(u, [[skill_id, 1]]) # đủ bị động: hỏi giữ nguyên hay thay (xong mới rút lượt kế)
		return true
	u.skills[skill_id] = 1
	add_log(Txt.t("log.got_passive", {"sect": VK.sect_name(u.sect), "skill": skill_name(skill_id)}))
	_advance_boons(u)
	return true


## Bot/test: mọi bảng chọn đang chờ → chọn phần tử đầu (skill Trúc Cơ theo môn đầu tiên trong bảng);
## hàng chờ giữ/thay: giữ nguyên bị động đang có (kĩ năng không còn cấp để so).
func auto_choose_all() -> void:
	for u in units:
		var guard := 0
		while guard < 32 and (not u.choice.is_empty() or not u.get("swap", []).is_empty()):
			guard += 1
			if not u.choice.is_empty():
				if String(boon_head(u).get("kind", "pas")) == "tk":
					var c0: String = u.choice[0] # thẻ đầu = Tăng lực; đủ ô buff thì thay buff cũ nhất
					pick_boon(u.id, c0, Actives.unit_buffs(u)[0] if needs_replace(u, c0) else "")
				else:
					choose_passive(u.id, u.choice[0])
			while not u.get("swap", []).is_empty():
				resolve_swap(u.id, "")



# ---------- trận ----------
## Chỉnh yêu triều cảm ứng sau một đợt. hp_ratio = phần máu đội còn lại cuối trận (0..1), −1 = không rõ (chỉ xét thua).
func update_surge(res: String, hp_ratio: float) -> void:
	var d := 0.0
	if res == "lose":
		d = -2.0 * SURGE_STEP
	elif hp_ratio >= SURGE_EASY:
		d = SURGE_STEP
	elif hp_ratio >= 0.0 and hp_ratio < SURGE_HARD:
		d = -SURGE_STEP
	var prev := surge
	surge = clampf(surge + d, SURGE_MIN, SURGE_MAX)
	if not is_equal_approx(prev, surge):
		add_log(Txt.t("log.surge", {"from": "%.2f" % prev, "to": "%.2f" % surge}))


func begin_battle():
	phase = "battle"
	encounter = {}
	fate_power = 0
	wash_old = {}
	var b = Battle.new(self)
	cur_battle = weakref(b)
	return b


## Thua trận mất máu (đã trừ trong trận); còn máu thì nhận thưởng đợt + phụ thu chuỗi thua (gỡ thế) rồi
## khiêu chiến lại chính đợt đó (không sang đợt kế). Hết máu, hoặc thắng đợt cuối (Huyền Quy, đợt WAVE_COUNT), là hết ván. Thắng đợt boss thì ghi vào stats.bosses.
## Mỗi đợt mới, giá chiêu mộ quay về SPIN_BASE.
## Đạo Vận: vượt N đợt → N / 3, mỗi boss đã hạ +DAO_VAN_PER_BOSS, thắng ván +DAO_VAN_WIN, mỗi Kết Đan +1 (+dao_van_per_ket_dan: Kết Đan Đạo Quả), Đạo Tâm thưởng theo boss và thắng ván.
func finish_wave(res: String) -> void:
	if res == "win":
		var count := int(shop.eff("wave_pts_low"))
		if count > 0:
			var eligible := units.filter(func(u): return u.pts < unit_threshold(u))
			eligible.sort_custom(func(a, b): return a.pts < b.pts if a.pts != b.pts else a.id < b.id)
			for u in eligible.slice(0, count):
				set_pts(u, int(u.pts) + 1)
	var bt = cur_battle.get_ref() if cur_battle != null else null
	cur_battle = null
	if bt != null:
		dmg_wave = bt.dmg_by.duplicate()
		dmg_run = dmg_add(dmg_run, dmg_wave)
	var reward := wave_end_reward(res) # theo yêu triều của đợt vừa đánh (khớp số hiện trên giao diện trước trận)
	var rmult := reward_mult()
	update_surge(res, bt.team_hp_ratio() if bt != null else -1.0)
	if res == "win" and VK.boss_waves().has(wave):
		stats.bosses.append(wave)
		if mods.get("defy",false) and not mods.get("ultimate",false) and stats.bosses.size() <= 2:
			vein_max += 1
			if way != "war":
				veins += 1
			add_log(Txt.t("log.cap_veins"))
	if run_ends(res):
		var run_lost := res == "lose"
		phase = "end"
		result = "lose" if run_lost else "win"
		var cleared := wave - 1 if res == "lose" else WAVE_COUNT
		dao_van_breakdown = [[Txt.t("ui.reward.waves", {"n": cleared}), cleared / 3]]
		if not stats.bosses.is_empty():
			dao_van_breakdown.append([Txt.t("ui.reward.bosses", {"n": stats.bosses.size()}), DAO_VAN_PER_BOSS * stats.bosses.size()])
		if result == "win":
			dao_van_breakdown.append([Txt.t("ui.reward.win"), DAO_VAN_WIN])
		if not stats.ket_dan.is_empty():
			var per_kd := 1 + int(mods.get("dao_van_per_ket_dan", 0))
			dao_van_breakdown.append([Txt.t("ui.reward.ket_dan", {"n": stats.ket_dan.size()}), stats.ket_dan.size() * per_kd])
		if int(mods.get("dao_van_per_run", 0)) > 0:
			dao_van_breakdown.append([Txt.t("ui.reward.dao_tam"), int(mods.dao_van_per_run)])
		if mods.get("dao_boss",false):
			var extra := mini(2, stats.bosses.size()) + (2 if result == "win" else 0)
			if extra > 0:
				dao_van_breakdown.append([Txt.t("ui.reward.dao_tam"), extra])
		dao_van_earned = 0
		for b in dao_van_breakdown:
			dao_van_earned += int(b[1])
		if mods.get("ultimate",false) and result == "win":
			dao_van_breakdown.append([Txt.t("ui.reward.ultimate"),0])
		if cleared >= 3 and not trials.is_empty():
			var pct := mini(150,int(mods.get("trial_bonus",0)))
			var extra_reward := roundi(dao_van_earned * pct / 100.0)
			dao_van_breakdown.append([Txt.t("ui.reward.trials", {"pct": pct}),extra_reward])
			dao_van_earned += extra_reward
		return
	var interest := interest_gain()
	# reward đã tính trước update_surge
	stones += reward
	if interest > 0:
		stones += interest
	if way == "life" and res == "win":
		veins = mini(vein_max,veins+1)
	var boss_heal := way != "war" and res == "win" and VK.boss_waves().has(wave) and int(mods.get("boss_veins", 0)) > 0
	if boss_heal:
		veins = mini(vein_max, veins + int(mods.boss_veins))
	var every := int(mods.get("leak_block_every", 0))
	if res == "win" and every > 0 and wave % every == 0:
		leak_block_used = false
	if res == "win":
		loss_streak = 0
		add_log(Txt.t("log.wave_win" if is_equal_approx(rmult, 1.0) else "log.wave_win_surge", {"wave": wave, "n": reward, "mult": "%.2f" % rmult}))
	else:
		loss_streak += 1
		stats.lost_waves += 1
		var bonus := _income(loss_streak_bonus(loss_streak),true)
		add_log(Txt.t("log.wave_lose_bonus" if bonus > 0 else "log.wave_lose", {"wave": wave, "streak": loss_streak, "veins": veins, "n": reward, "bonus": bonus}))
	if interest > 0:
		add_log(Txt.t("log.interest", {"n": interest}))
	if boss_heal:
		add_log(Txt.t("log.boss_veins", {"n": int(mods.boss_veins)}))
	paid_spins = 0
	rerolls_used = 0
	boss_reroll = mods.get("cycle",false) and res == "win" and VK.boss_waves().has(wave)
	swap_used = false
	favored = ""
	wave_spins = 0
	washed = false
	wash_old = {}
	if res == "win":
		wave += 1 # thua thì giữ nguyên đợt: khiêu chiến lại
	grid = []
	hits = []
	hit_cells = []
	qi = false
	shop.wave = wave # hàng mới phục vụ đợt tới (hoặc đợt đánh lại)
	shop.max_realm = max_realm()
	shop.team_sects = team_sects()
	if res == "win" and VK.boss_waves().has(wave - 1):
		shop.roll_relic_offer(3 + (1 if bool(mods.get("boss_free_rare", false)) else 0)) # thưởng boss: chọn 1 cổ vật (Vạn Bảo Lâu +1 lựa chọn)
	if res == "win":
		_pay_route(Routes.leg_ending(wave - 1)) # trước next_phase: nhận cổ vật rồi mới chọn đường
	shop.need_pills = needed_pills()
	shop.on_wave_end()
	offer_route()
	phase = next_phase()
