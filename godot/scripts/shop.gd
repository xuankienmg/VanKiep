extends RefCounted
## Phường Thị: hàng bán mỗi pha chuẩn bị, túi đan, các món đang có hiệu lực và tổng hiệu ứng eff().
## Thuần logic (không Node, không UI). Luồng ngẫu nhiên riêng nên không làm lệch bàn quay.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Relics = preload("res://scripts/relics.gd")
const ITEMS_PATH := "res://data/items.json"
const COUNTER_SLOTS := 3
const MERCHANT_SLOTS := 4
## Thương nhân có thể đến ở đợt chia hết MERCHANT_EVERY (3 → đợt 3, 6, …, 30). 0 = không bao giờ đến.
static var MERCHANT_EVERY := 3
## Xác suất thương nhân vắng mặt ở một đợt lẽ ra ghé (mỗi lần rút độc lập). 0 = luôn ghé.
static var MERCHANT_SKIP := 0.3
## Trọng số phẩm cổ vật (Phàm, Linh, Tiên, Thần) theo nhóm lần đến: 1–3, 4–6, 7+.
const RELIC_TIER_W := [[60, 35, 5, 0], [35, 40, 20, 5], [20, 35, 30, 15]]
## Mỗi ô Quầy Đan có xác suất này thành cổ vật (chỉ Phàm/Linh khí, trọng số như thương nhân). 0 = tắt.
static var COUNTER_RELIC_CHANCE := 0.1
## Trọng số phẩm cổ vật thưởng boss (Phàm, Linh, Tiên, Thần, Hỗn Độn).
const BOSS_RELIC_W := {10: [0, 0, 70, 30], 20: [0, 0, 0, 60, 40]}
var relic_rng := RandomNumberGenerator.new()
## Luồng riêng cho việc thương nhân có ghé hay không: không làm lệch hàng bày bán.
var merch_rng := RandomNumberGenerator.new()
var offer_ver := 0
const BAG_MAX := 3
const REFRESH_BASE := 3
const REFRESH_STEP := 2
## Thuế sưu tầm: giá cổ vật × (1 + RELIC_TAX × số cổ vật đang có). 0 = tắt.
static var RELIC_TAX := 0.15

static var _items: Dictionary = {}

var rng := RandomNumberGenerator.new()
## Ô hàng: {"id", "sect", "sold"}. sect gán khi rút với món sect_pick (Nhất Môn Phù, đệ tử).
var slots: Array = []
## Món đang hiệu lực: {"id", "sect", "dur": forever|waves|spins, "left"}; left = -1 với vĩnh viễn.
var active: Array = []
## Đan dược chưa dùng: {"id"}.
var bag: Array = []
## Cổ vật đang sở hữu (relics.gd).
var relics = Relics.new()
## Môn đang có trong đội (Game đặt trước khi rút hàng) — Tuyển Tú lọc cổ vật theo môn.
var team_sects: Array = []
var refreshes := 0
var mods: Dictionary = {}
var held := -1 # ô thương nhân đang ghim (Ký Gửi), -1 = không
var bought_this_wave := 0
var wave := 1 # đợt mà hàng đang phục vụ (Game đặt trước restock) — dùng cho Tuyển Tú
var relic_offer: Array = [] # thắng boss / hết chặng đường: id cổ vật để chọn 1 (choose_relic); rỗng = không có bảng chọn
var relic_src := "boss" # nguồn của relic_offer: "boss" | "route", chỉ để hiện chữ
## Đan đột phá đang có đệ tử Viên Mãn cần (Game.needed_pills, Game đặt trước restock; refresh tự đọc):
## mỗi lần rút hàng đảm bảo các đan này có trên kệ.
var need_pills: Array = []
## Cảnh giới cao nhất trong đội (Game.max_realm), Game đặt trước restock; refresh tự đọc.
var max_realm := 0
## Kệ Thương Nhân Thần Bí: {"id", "sect", "sold", "free"}; rỗng khi đợt này thương nhân không đến.
var merch: Array = []
## Đợt mà kệ thương nhân hiện tại thuộc về (-1 = chưa rút); đánh lại cùng đợt thì giữ kệ, kể cả khi vắng mặt.
var merch_wave := -1
## Món ghim (Ký Gửi) chờ lần thương nhân đến sau; {} = không có.
var merch_keep: Dictionary = {}


## Mọi món tra được bằng id: items.json (đan, bùa có thời hạn, đệ tử) + relics.json (cổ vật, kind "co_vat").
static func items() -> Dictionary:
	if _items.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
		for it in j.items:
			_items[it.id] = it
		for id in Relics.all():
			_items[id] = Relics.all()[id]
	return _items


static func item(id: String) -> Dictionary:
	return items()[id]


## Tên món / cổ vật (locale/vi.po, khoá name.item.<id>).
static func item_name(id: String) -> String:
	return Txt.t("name.item." + id)


## Mô tả món / cổ vật (locale/vi.po, khoá item.<id>).
static func desc(id: String) -> String:
	return Txt.t("item." + id)


func _init(seed_val: int, m: Dictionary = {}) -> void:
	rng.seed = seed_val * 7919 + 17
	relic_rng.seed = seed_val * 7919 + 31
	merch_rng.seed = seed_val * 7919 + 43
	mods = m


func bag_max() -> int:
	return BAG_MAX + int(mods.get("bag_add", 0))


func slot_count() -> int:
	return COUNTER_SLOTS + int(mods.get("slots_add", 0))


var miss_discount := 0


func shelf(name: String) -> Array:
	return merch if name == "merch" else slots


## Giá ô idx của kệ: giá gốc (cổ vật × thuế sưu tầm) → Thiên Cơ Thương Đạo → Khách Quen → miss_discount; sàn 1, quà = 0.
func price(idx: int, sh := "counter") -> int:
	var s: Dictionary = shelf(sh)[idx]
	if s.get("free", false):
		return 0
	var it := item(s.id)
	var raw := float(it.price) # giá gốc, không nhân theo đợt
	if it.kind == "co_vat":
		raw *= 1.0 + RELIC_TAX * relics.owned.size()
	var p := maxi(1, roundi(raw))
	if mods.get("way", "") == "trade":
		p = maxi(1, roundi(p * 0.7))
	var disc := int(mods.get("first_buy_discount", 0))
	if disc > 0 and bought_this_wave == 0:
		p = maxi(1, p - disc)
	if miss_discount > 0:
		p = maxi(1, p - miss_discount)
	return p


func has_active(id: String) -> bool:
	return relics.has(id) or active.any(func(a): return a.id == id)


## Hàng Quầy Đan: đan có realm ≤ max_realm, bùa có thời hạn chưa hiệu lực (bùa gán môn: còn môn chưa có).
func _counter_pool() -> Array:
	var out := []
	for id in items():
		var it: Dictionary = items()[id]
		if it.kind == "dan":
			if int(it.get("realm", 0)) <= max_realm:
				out.append(id)
		elif it.kind == "bua":
			if it.get("sect_pick", false):
				if not _free_sects(id).is_empty():
					out.append(id)
			elif not has_active(id):
				out.append(id)
	return out


## Các môn có thể gán cho món id khi bày bán: bùa gán môn không lặp lại môn đang hiệu lực.
func _free_sects(id: String) -> Array:
	if item(id).kind != "bua":
		return VK.available_sects(mods)
	return VK.available_sects(mods).filter(func(k): return not active.any(func(a): return a.id == id and a.sect == k))


## Đợt thương nhân có thể ghé; có ghé thật hay không xem merch (MERCHANT_SKIP).
static func is_merchant_wave(w: int) -> bool:
	return MERCHANT_EVERY > 0 and w > 0 and w % MERCHANT_EVERY == 0


## Lần đến thứ mấy của thương nhân ở đợt w (1, 2, …); lần vắng mặt vẫn tính, phẩm cổ vật theo tiến độ ván.
static func visit_of(w: int) -> int:
	return w / MERCHANT_EVERY if MERCHANT_EVERY > 0 else 0


## Trọng số phẩm 0..3 ở lần đến visit; Bảo Các (rarity_add.hiem) nhân Tiên và Thần.
func merchant_tier_w(visit: int) -> Array:
	var w: Array = RELIC_TIER_W[0 if visit <= 3 else (1 if visit <= 6 else 2)].duplicate()
	var add := int(mods.get("rarity_add", {}).get("hiem", 0))
	w[2] = int(w[2]) * (1 + add)
	w[3] = int(w[3]) * (1 + add)
	return w


func _relic_slot(id: String) -> Dictionary:
	return {"id": id, "sect": "", "sold": false, "free": false}


## Rút kệ thương nhân cho đợt wave. Rời đợt có thương nhân: món ghim chưa bán → merch_keep.
## Vắng mặt (MERCHANT_SKIP): kệ rỗng, món ghim chờ tiếp lần sau.
func _roll_merch() -> void:
	if merch_wave == wave and is_merchant_wave(wave):
		return
	if held >= 0 and held < merch.size() and not merch[held].sold:
		merch_keep = merch[held].duplicate()
		merch_keep.free = false
	held = -1
	merch = []
	merch_wave = -1
	if not is_merchant_wave(wave):
		return
	merch_wave = wave
	if merch_rng.randf() < MERCHANT_SKIP:
		return
	if not merch_keep.is_empty():
		var kd: Dictionary = item(merch_keep.id)
		# cổ vật ghim đã sở hữu rồi thì bỏ (không lặp lại)
		if not (kd.kind == "co_vat" and relics.has(merch_keep.id)):
			merch.append(merch_keep)
		merch_keep = {}
	var tw := merchant_tier_w(visit_of(wave))
	var taken: Array = merch.map(func(x): return x.id) + slots.map(func(x): return x.id) # không trùng Quầy Đan
	var want_sect: bool = mods.get("shop_relic_sect", false) # Tuyển Tú: chắc có 1 cổ vật của môn trong đội
	while merch.size() < MERCHANT_SLOTS:
		var pick := ""
		if want_sect:
			want_sect = false
			if not merch.any(func(x): return Relics.sect_of(x.id) != "" and team_sects.has(Relics.sect_of(x.id))):
				pick = _pick_relic([1, 1, 1, 1], taken, true)
		if pick == "":
			pick = _pick_relic(tw, taken)
		if pick == "":
			break
		taken.append(pick)
		merch.append(_relic_slot(pick))


## Thắng boss (không phải đợt cuối): rút n cổ vật khác nhau chưa sở hữu, nghiêng về phẩm cao (BOSS_RELIC_W).
func roll_relic_offer(n: int) -> void:
	offer_ver += 1
	relic_offer = []
	relic_src = "boss"
	var boss_wave := wave - 1
	if not BOSS_RELIC_W.has(boss_wave):
		return
	for i in n:
		var pick := _pick_relic(BOSS_RELIC_W[boss_wave], relic_offer, false, relic_rng)
		if pick == "":
			break
		relic_offer.append(pick)
	# Chỉ thay một ô nếu rút theo trọng số mà chưa có Hỗn Độn.
	if boss_wave == 20 and not relic_offer.is_empty() and not relic_offer.any(func(id): return Relics.tier_of(id) == 4):
		var chaos := _pick_relic([0, 0, 0, 0, 1], relic_offer, false, relic_rng)
		if chaos != "":
			relic_offer[relic_rng.randi_range(0, relic_offer.size() - 1)] = chaos


## Thưởng cuối chặng: n cổ vật khác nhau đúng bậc tier, chưa sở hữu. Kho thiếu thì bày số còn lại.
func roll_tier_offer(tier: int, n: int) -> void:
	offer_ver += 1
	relic_offer = []
	relic_src = "route"
	var tw := []
	tw.resize(tier + 1)
	tw.fill(0)
	tw[tier] = 1
	for i in n:
		var pick := _pick_relic(tw, relic_offer, false, relic_rng)
		if pick == "":
			break
		relic_offer.append(pick)


## Chọn 1 cổ vật trong bảng thưởng (boss / đường); các món còn lại mất.
func choose_relic(id: String) -> bool:
	if not relic_offer.has(id):
		return false
	relics.add(id)
	relic_offer = []
	return true


## Tuyển Tú (`shop_relic_sect`): cổ vật của môn không có trong đội không được bày.
func _relic_ok(id: String, sect_only := false) -> bool:
	var s := Relics.sect_of(id)
	if sect_only:
		return s != "" and team_sects.has(s)
	return s == "" or not mods.get("shop_relic_sect", false) or team_sects.has(s)


## Cổ vật có nên bày / tặng không. Cổ vật riêng của môn chưa mở trong Cây Truyền Thừa (Ngự Thú, Trận Đạo, Khôi Lỗi): không.
## Luyện Hư Đỉnh thừa khi cây đã đưa khí vận về sàn 1 lần trượt (Khí Vận Hanh Thông): không bày, không tặng —
## trừ khi đang có món ghép cặp với nó (cặp vẫn cho hiệu ứng riêng).
func relic_useful(id: String) -> bool:
	var s := Relics.sect_of(id)
	if s != "" and not VK.available_sects(mods).has(s):
		return false
	if int(mods.get("qi_need_add", 0)) >= 0 or not item(id).effects.any(func(e): return e.stat == "qi_need_minus"):
		return true
	return relics.matches_owned(id)


## Rút một cổ vật chưa sở hữu, không nằm trong taken, theo trọng số phẩm tw (Phàm..Thần); "" nếu hết.
## sect_only: chỉ cổ vật của môn đang có trong đội.
func _pick_relic(tw: Array, taken: Array, sect_only := false, stream: RandomNumberGenerator = null) -> String:
	if stream == null:
		stream = rng
	var by_tier := []
	var total := 0
	for t in tw.size():
		var ids: Array = Relics.ids_of_tier(t).filter(func(id): return not relics.has(id) and not taken.has(id) and _relic_ok(id, sect_only) and relic_useful(id))
		by_tier.append(ids)
		if not ids.is_empty():
			total += int(tw[t])
	if total <= 0:
		return ""
	var r := stream.randi_range(0, total - 1)
	var tier := 0
	for t in tw.size():
		if by_tier[t].is_empty():
			continue
		r -= int(tw[t])
		if r < 0:
			tier = t
			break
	return by_tier[tier][stream.randi_range(0, by_tier[tier].size() - 1)]


## Hàng mới cho đợt mới: rút lại Quầy Đan, giá làm mới về gốc; Thương Nhân rút ở _roll_merch (Task 4).
func restock() -> void:
	refreshes = 0
	bought_this_wave = 0
	_roll_counter()
	_roll_merch()


## Rút slot_count() ô: mỗi ô COUNTER_RELIC_CHANCE ra cổ vật, còn lại rút đều từ _counter_pool (không trùng);
## rồi đảm bảo đan đột phá đang cần.
func _roll_counter() -> void:
	slots = []
	var pool := _counter_pool()
	var tw := merchant_tier_w(maxi(1, visit_of(wave)))
	tw = [tw[0], tw[1], 0, 0] # Quầy Đan chỉ ra cổ vật Phàm/Linh khí
	var taken: Array = merch.map(func(x): return x.id)
	for i in slot_count():
		if rng.randf() < COUNTER_RELIC_CHANCE:
			var rel := _pick_relic(tw, taken)
			if rel != "":
				taken.append(rel)
				slots.append(_relic_slot(rel))
				continue
		if pool.is_empty():
			break
		var pick: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		var s := {"id": pick, "sect": "", "sold": false, "free": false}
		if item(pick).get("sect_pick", false):
			var fs := _free_sects(pick)
			s.sect = fs[rng.randi_range(0, fs.size() - 1)]
		slots.append(s)
	_ensure_pills()


## Đan đột phá cần (need_pills) chưa có trên kệ thì thay vào ô cuối không phải đan cần khác.
## Không rút ngẫu nhiên → không lệch luồng cửa hàng.
func _ensure_pills() -> void:
	for pid in need_pills:
		if slots.any(func(x): return x.id == pid and not x.sold):
			continue
		for i in range(slots.size() - 1, -1, -1):
			if need_pills.has(slots[i].id):
				continue
			slots[i] = {"id": pid, "sect": "", "sold": false, "free": false}
			break


func refresh_cost() -> int:
	if refreshes == 0 and mods.get("first_refresh_free", false):
		return 0
	var base := maxi(1, REFRESH_BASE + int(mods.get("refresh_base_add", 0))) + REFRESH_STEP * refreshes
	return base


## Làm mới Quầy Đan (Thương Nhân không làm mới được).
func refresh(g) -> bool:
	var c := refresh_cost()
	if g.phase != "prep" or g.stones < c:
		return false
	g.stones -= c
	refreshes += 1
	need_pills = g.needed_pills()
	max_realm = g.max_realm()
	team_sects = g.team_sects()
	_roll_counter()
	return true


func can_buy(g, idx: int, sh := "counter") -> bool:
	var arr := shelf(sh)
	if idx < 0 or idx >= arr.size() or arr[idx].sold or g.phase != "prep":
		return false
	var it := item(arr[idx].id)
	if it.kind == "co_vat" and relics.has(it.id):
		return false
	if g.stones < price(idx, sh):
		return false
	return it.kind != "dan" or bag.size() < bag_max()


func buy(g, idx: int, sh := "counter") -> bool:
	if not can_buy(g, idx, sh):
		return false
	var s: Dictionary = shelf(sh)[idx]
	var it := item(s.id)
	var p := price(idx, sh)
	g.stones -= p
	s.sold = true
	if p > 0:
		bought_this_wave += 1
		miss_discount = 0
	if sh == "merch" and held == idx:
		held = -1
	match it.kind:
		"dan":
			bag.append({"id": s.id})
		"de_tu":
			g.recruit(s.sect, int(it.pts), rng) # rng của cửa hàng: không làm lệch bàn quay
		_:
			grant(s.id, s.sect)
	g.add_log(Txt.t("log.buy", {"item": item_name(it.id), "n": int(p)}))
	return true


## Ký Gửi: ghim/bỏ ghim ô thương nhân idx (chưa bán) — món còn ở lần thương nhân đến sau. Tối đa 1 ô.
func toggle_hold(idx: int) -> bool:
	if not mods.get("shop_hold", false) or idx < 0 or idx >= merch.size() or merch[idx].sold:
		return false
	held = -1 if held == idx else idx
	return true


## Đan Thương: bán đan trong túi lấy nửa giá (làm tròn xuống).
func sell_pill(g, bag_idx: int) -> bool:
	if not mods.get("sell_pill", false) or bag_idx < 0 or bag_idx >= bag.size() or g.phase != "prep":
		return false
	var it := item(bag[bag_idx].id)
	var gain := int(it.price) / 2
	g.stones += gain
	bag.remove_at(bag_idx)
	g.add_log(Txt.t("log.sell", {"item": item_name(it.id), "n": gain}))
	return true


## Thêm món vào danh sách hiệu lực (mua, hoặc Trấn Sơn Chi Bảo tặng lúc vào ván). Cổ vật vào relics.
func grant(id: String, sect := "") -> void:
	if item(id).kind == "co_vat":
		relics.add(id)
		return
	var d: Dictionary = item(id).duration
	var left := -1
	if d.type == "waves" or d.type == "spins":
		left = int(d.n)
	active.append({"id": id, "sect": sect, "dur": d.type, "left": left})


func pill_needs_target(bag_idx: int) -> bool:
	return item(bag[bag_idx].id).effects.any(func(e): return e.stat == "pts_add" or e.stat == "breakthrough")


## Đan có dùng được cho đệ tử target không: đan đột phá chỉ cho người Viên Mãn đúng cảnh giới;
## Tẩy Tủy Đan không dùng cho người đang Viên Mãn (tu vi dư vô ích tới khi đột phá).
func pill_fits(g, bag_idx: int, target) -> bool:
	for e in item(bag[bag_idx].id).effects:
		match e.stat:
			"breakthrough":
				if target == null or g.break_pill(target) != bag[bag_idx].id or g.kiep_block(target) != "":
					return false
			"pts_add":
				if target == null or g.bottleneck(target):
					return false
	return true


## Đan hồi máu tông môn (Hồi Linh Đan) vô dụng khi máu đã đầy.
func pill_blocked(g, bag_idx: int) -> bool:
	if g.trial("pills"):
		return true
	return item(bag[bag_idx].id).effects.any(func(e): return e.stat == "veins_add") and (g.veins >= g.vein_max or g.way == "war")


## Dùng đan trong pha chuẩn bị. Tẩy Tủy Đan cần target_id hợp lệ; Hồi Linh Đan cần máu chưa đầy;
## không dùng được thì không mất đan.
func use_pill(g, bag_idx: int, target_id := -1) -> bool:
	if bag_idx < 0 or bag_idx >= bag.size() or g.phase != "prep":
		return false
	var it := item(bag[bag_idx].id)
	var target = g.get_unit(target_id)
	if pill_needs_target(bag_idx) and not pill_fits(g, bag_idx, target):
		return false
	if pill_blocked(g, bag_idx):
		return false
	if it.has("use_waves"):
		active.append({"id": it.id, "sect": "", "dur": "waves", "left": int(it.use_waves) + int(eff("pill_wave_add")),
			"power": 1.0 + eff("pill_buff_pct") / 100.0})
	else:
		for e in it.effects:
			match e.stat:
				"veins_add":
					g.veins = mini(g.vein_max, g.veins + int(e.value))
				"pts_add":
					g.set_pts(target, mini(int(target.pts) + int(e.value), g.unit_threshold(target)))
				"breakthrough":
					g.start_break(target)
	bag.remove_at(bag_idx)
	if mods.get("alchemy",false):
		g.pill_stacks = mini(5,g.pill_stacks + 1)
	g.add_log(Txt.t("log.use", {"item": item_name(it.id)}))
	return true


## Tổng giá trị hiệu ứng stat từ các món đang hiệu lực. sect rỗng: chỉ tính hiệu ứng cả đội;
## sect có giá trị: tính hiệu ứng cả đội + hiệu ứng riêng của môn đó.
func eff(stat: String, sect := "") -> float:
	var tot := 0.0
	for a in active:
		for e in item(a.id).effects:
			if e.stat != stat:
				continue
			var es: String = e.get("sect", "")
			if es == "*":
				es = a.sect
			if es == "" or es == sect:
				tot += float(e.value) * float(a.get("power", 1.0))
	return tot + relics.eff(stat, sect)


func on_wave_end() -> void:
	_tick("waves")
	restock()


func on_spin() -> void:
	_tick("spins")


func _tick(kind: String) -> void:
	for a in active:
		if a.dur == kind:
			a.left -= 1
	active = active.filter(func(a): return a.left != 0)
