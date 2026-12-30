extends RefCounted
## Bot dùng chung cho sim_test và balance: (mua hàng) → chiêu mộ hết tiền (+ Cải vận / Cải Mệnh khi trượt) → hợp thành ⇄ đan đột phá (làm mới kệ khi thiếu) → đánh.
## Tất định: chỉ dùng luồng ngẫu nhiên của Game.

const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")
const VK = preload("res://scripts/data.gd")
const Actives = preload("res://scripts/actives.gd")
const Relics = preload("res://scripts/relics.gd")

## Chiến lược chọn thẻ đột phá (spec v2 §7):
## "first" = ưu tiên Tăng lực (thẻ đầu mọi lượt); "hoa" = Hoá nếu có, còn lại thẻ đầu;
## "random" = rút bằng RNG riêng (seed RAND_SEED ^ seed ván, không đụng luồng của Game); "synergy" = lượt công pháp
## ưu tiên công pháp nhóm tuyệt kĩ (bổ trợ chiêu đang có), rồi công pháp đồng môn khi có đồng môn trên sân trong tầm,
## hoà thẻ đầu. Đủ ô buff mà chọn Tăng lực: thay buff cũ nhất.
static var BOON_PICK := "first"
static var RAND_SEED := 7
static var ROUTE_PICK := [0, 0] # chỉ số đường bot chọn ở từng chặng
static var rng := RandomNumberGenerator.new()
## Kiểu công pháp nhóm tuyệt kĩ / nhóm đồng môn (chiến lược synergy).
const TK_TYPES := ["tk_cast_heal", "tk_charge_on_hurt", "tk_execute", "tk_charge_stacks", "tk_ally_cdr"]
const KIN_TYPES := ["kin_bond", "kin_link", "guard_behind"]


static func play(s: int, m: Dictionary, do_merge := true, do_shop := true):
	var G = Game.new(s, m)
	rng.seed = RAND_SEED ^ s
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		pick_relic(G)
		pick_route(G)
		if do_shop:
			shop_turn(G)
			if do_merge: # đan đột phá trước chiêu mộ: người Viên Mãn kẹt lâu hơn đáng giá hơn một lần quay
				buy_pills(G)
				if use_pills(G):
					choose_boons(G)
			merchant_turn(G) # cổ vật sau đan đột phá
		recruit_turn(G)
		if do_merge:
			merge_all(G)
			for _k in 3: # hợp xong có thể thêm người Viên Mãn → tìm đan, đột phá, hợp tiếp
				if not do_shop:
					break
				buy_pills(G)
				if not use_pills(G):
					break
				choose_boons(G) # chọn thẻ đột phá trước: còn lượt thì không hợp thành được
				merge_all(G)
		G.fit_cap() # vượt giới hạn đệ tử: hợp cùng môn / tán công người yếu nhất
		choose_boons(G) # thẻ đột phá / bị động Trúc Cơ theo BOON_PICK
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G


## Chọn hết lượt đang chờ theo _pick (BOON_PICK); Tăng lực lúc đủ ô buff thì thay buff cũ nhất;
## bảng giữ/thay như Game.auto_choose_all.
static func choose_boons(G) -> void:
	for u in G.units:
		var guard := 0
		while guard < 32 and (not u.choice.is_empty() or not u.get("swap", []).is_empty()):
			guard += 1
			var h: Dictionary = Game.boon_head(u)
			if not u.choice.is_empty():
				var c: String = _pick(G, u, h)
				if String(h.get("kind", "pas")) == "tk":
					G.pick_boon(u.id, c, Actives.unit_buffs(u)[0] if Game.needs_replace(u, c) else "")
				else:
					G.choose_passive(u.id, c)
			while not u.get("swap", []).is_empty(): # như Game.auto_choose_all: giữ nguyên bị động đang có
				G.resolve_swap(u.id, "")



## Thẻ bot chọn ở lượt h của u theo BOON_PICK.
static func _pick(G, u, h: Dictionary) -> String:
	var ch: Array = u.choice
	if BOON_PICK == "random":
		return ch[rng.randi_range(0, ch.size() - 1)]
	if String(h.get("kind", "pas")) == "tk":
		return "tkh" if BOON_PICK == "hoa" and ch.has("tkh") else ch[0]
	if BOON_PICK == "synergy":
		for c in ch:
			if _cp_type(c) in TK_TYPES:
				return c
		for c in ch:
			if _cp_type(c) in KIN_TYPES:
				var r: float = float(VK.PASSIVES[c].fx3[0].get("r", 1.5))
				if G.units.any(func(o): return o != u and o.sect == u.sect and float(o.pos) >= 0.0 and Vector2(float(o.pos) - float(u.pos), float(o.row) - float(u.row)).length() <= r + 1e-6):
					return c
	return ch[0]


static func _cp_type(id: String) -> String:
	return String(VK.PASSIVES[id].fx3[0].type) if VK.PASSIVES.has(id) else ""


## Chiêu mộ hết tiền. Lần quay không ra ai: Cải Mệnh (cây) rồi Cải vận (miễn phí mỗi đợt) vào cung thiếu một ô
## để khép đường; tiêu hết tiền mà còn lượt Cải vận thì dùng nốt trên bàn cuối.
static func recruit_turn(G) -> void:
	var keep := _reserve(G)
	while G.stones >= G.spin_cost() and G.stones - G.spin_cost() >= keep and G.stones > 0:
		var n0: int = G.units.size()
		G.spin()
		if G.units.size() == n0:
			_fix_board(G)
	var guard := 0
	while guard < 8 and G.can_reroll() and _fix_board(G):
		guard += 1


## Đổi một cung thiếu đúng một ô để khép đường (ưu tiên cung khép được nhiều môn). Trả true nếu đã đổi.
static func _fix_board(G) -> bool:
	var near: Dictionary = G.near_cells()
	if near.is_empty():
		return false
	var best := -1
	for i in near:
		if best < 0 or near[i].size() > near[best].size():
			best = i
	if G.can_change_fate(best):
		return G.change_fate(best)
	if G.can_reroll(best):
		return G.reroll_cell(best)
	return false


## Số viên mỗi loại đan đột phá còn thiếu (người Viên Mãn cần trừ số đã có trong túi).
static func _pill_short(G) -> Dictionary:
	var out := {}
	for u in G.units:
		var p: String = Game.break_pill(u)
		if p != "":
			out[p] = int(out.get(p, 0)) + 1
	for b in G.shop.bag:
		if out.has(b.id):
			out[b.id] = int(out[b.id]) - 1
	for p in out.keys():
		if int(out[p]) <= 0:
			out.erase(p)
	return out


## Mua đan đột phá còn thiếu; kệ không có thì làm mới kệ (kệ luôn bày đan đang cần) khi đủ tiền làm mới + mua.
static func buy_pills(G) -> void:
	var sh = G.shop
	if G.trial("pills"):
		return
	for _k in 6:
		var short := _pill_short(G)
		if short.is_empty():
			return
		var bought := false
		for i in sh.slots.size():
			var s: Dictionary = sh.slots[i]
			if not s.sold and short.has(s.id) and sh.buy(G, i):
				bought = true
				break
		if bought:
			continue
		var cheapest := 1 << 30
		for p in short:
			cheapest = mini(cheapest, int(Shop.item(p).price))
		if G.stones < sh.refresh_cost() + cheapest or not sh.refresh(G):
			return


## Luật mua đơn giản: dùng đan có sẵn; mua món đắt nhất còn giữ được tiền cho 1 lần quay;
## đệ tử chỉ mua khi đội < 3 người; Hồi Linh Đan chỉ khi máu ≤ 6; bùa theo môn chỉ khi có người môn đó.
## Đội chưa đủ 3 người: chỉ mua đệ tử / đan đột phá / Hồi Linh Đan, còn lại dồn tiền chiêu mộ.
static func shop_turn(G) -> void:
	var sh = G.shop
	use_pills(G)
	var bought := true
	while bought:
		bought = false
		var order := range(sh.slots.size())
		order.sort_custom(func(a, b): return sh.price(a) > sh.price(b))
		for i in order:
			var s: Dictionary = sh.slots[i]
			if s.sold:
				continue
			var it: Dictionary = Shop.item(s.id)
			if it.kind == "de_tu" and G.units.size() >= 3:
				continue
			if s.id == "hoi_linh_dan" and G.veins > 6:
				continue
			var is_core: bool = it.kind == "de_tu" or s.id == "hoi_linh_dan" or it.effects.any(func(e): return e.stat == "breakthrough")
			if G.units.size() < 3 and not is_core:
				continue
			var is_break: bool = it.effects.any(func(e): return e.stat == "breakthrough")
			if is_break and not G.needed_pills().has(s.id):
				continue
			var sect_need := ""
			for e in it.effects:
				if e.has("sect") and e.sect != "*":
					sect_need = e.sect
			if sect_need != "" and not G.units.any(func(u): return u.sect == sect_need):
				continue
			if G.stones - sh.price(i) < G.spin_cost() and it.kind != "de_tu" and not is_break:
				continue
			if sh.buy(G, i):
				bought = true
				break


## Hợp người phẩm thấp vào người phẩm cao hơn (người nhận giữ phẩm); cùng phẩm thì tu vi thấp vào tu vi cao. Hợp tới khi hết cặp.
static func merge_all(G) -> void:
	var merged := true
	while merged:
		merged = false
		for u in G.units:
			for o in G.units:
				var uq := int(u.get("q", 0))
				var oq := int(o.get("q", 0))
				if u.id != o.id and G.can_merge(u.id, o.id) and (uq > oq or (uq == oq and u.pts >= o.pts)):
					G.merge(u.id, o.id)
					merged = true
					break
			if merged:
				break


## Dùng đan trong túi: đan cần người nhận thì cho người tu vi cao nhất dùng được (đan đột phá: người Viên Mãn đúng cảnh).
## Trả true nếu có đệ tử đột phá.
static func use_pills(G) -> bool:
	var sh = G.shop
	var broke := false
	for i in range(sh.bag.size() - 1, -1, -1):
		if Game.KIEP_ON and Game.BREAK_PILL.find(sh.bag[i].id) >= 1 and VK.boss_waves().has(G.wave):
			continue # độ kiếp: để dành qua đợt boss
		var best = null
		for u in G.units:
			if (not sh.pill_needs_target(i) or sh.pill_fits(G, i, u)) and (best == null or int(u.pts) > int(best.pts)):
				best = u
		var r0: int = int(best.realm) if best != null else 0
		if sh.use_pill(G, i, best.id if best != null else -1) and best != null and int(best.realm) > r0:
			broke = true
	return broke


## Tiền giữ lại khi chiêu mộ nếu đợt kế có thương nhân: giá cổ vật Phàm rẻ nhất × k(đợt kế) × thuế hiện tại.
static func _reserve(G) -> int:
	if G.units.size() < 3:
		return 0
	var nw: int = G.wave + 1
	if not Shop.is_merchant_wave(nw):
		return 0
	var cheapest := 1 << 30
	for id in Relics.ids_of_tier(0):
		if not G.shop.relics.has(id):
			cheapest = mini(cheapest, int(Shop.item(id).price))
	if cheapest == 1 << 30:
		return 0
	return roundi(cheapest * (1.0 + Shop.RELIC_TAX * G.shop.relics.owned.size()))


## Thương nhân: mua cổ vật phẩm cao nhất mua được (cùng phẩm thì rẻ hơn trước), rồi đệ tử nếu đội < giới hạn.
## Thưởng boss: chọn cổ vật phẩm cao nhất trong bảng.
static func pick_relic(G) -> void:
	var offer: Array = G.shop.relic_offer
	if offer.is_empty():
		return
	var best: String = offer[0]
	for id in offer:
		var delta := int(Shop.item(id).tier) - int(Shop.item(best).tier)
		if delta > 0 or (delta == 0 and G.shop.relics.matches_owned(id) and not G.shop.relics.matches_owned(best)):
			best = id
	G.choose_relic(best)


## Ngã rẽ: chọn đường theo ROUTE_PICK của chặng.
static func pick_route(G) -> void:
	if G.phase == "route_pick":
		G.pick_route(G.route_offer[ROUTE_PICK[G.Routes.leg_at(G.wave)]])


static func merchant_turn(G) -> void:
	var sh = G.shop
	var bought := true
	while bought:
		bought = false
		var order := []
		for i in sh.merch.size():
			if not sh.merch[i].sold:
				order.append(i)
		order.sort_custom(func(a, b):
			var ia: Dictionary = Shop.item(sh.merch[a].id)
			var ib: Dictionary = Shop.item(sh.merch[b].id)
			var ta := int(ia.get("tier", -1))
			var tb := int(ib.get("tier", -1))
			if ta != tb:
				return ta > tb
			var pair_a: bool = sh.relics.matches_owned(ia.id)
			var pair_b: bool = sh.relics.matches_owned(ib.id)
			return pair_a if pair_a != pair_b else sh.price(a, "merch") < sh.price(b, "merch"))
		for i in order:
			var it: Dictionary = Shop.item(sh.merch[i].id)
			if it.kind == "de_tu" and G.units.size() >= G.unit_cap():
				continue
			if it.kind == "co_vat":
				if G.units.size() < 3:
					continue
				var pr: int = sh.price(i, "merch")
				if pr > 0 and G.stones - pr < G.spin_cost():
					continue
				var sects := it.effects.filter(func(e): return e.has("sect")).map(func(e): return e.sect) as Array
				if not sects.is_empty() and not G.units.any(func(u): return sects.has(u.sect)):
					continue
			if sh.buy(G, i, "merch"):
				bought = true
				break
