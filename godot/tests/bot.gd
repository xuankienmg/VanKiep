extends RefCounted
## Bot dùng chung cho sim_test và balance: (mua hàng) → chiêu mộ hết tiền → hợp thành → đánh.
## Tất định: chỉ dùng luồng ngẫu nhiên của Game.

const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")
const VK = preload("res://scripts/data.gd")
const Actives = preload("res://scripts/actives.gd")

## Chiến lược chọn thẻ đột phá (spec v2 §7):
## "first" = ưu tiên Tăng lực (thẻ đầu mọi lượt); "hoa" = Hoá nếu có, còn lại thẻ đầu;
## "random" = rút bằng RNG riêng (seed RAND_SEED ^ seed ván, không đụng luồng của Game); "synergy" = lượt công pháp
## ưu tiên công pháp nhóm tuyệt kĩ (bổ trợ chiêu đang có), rồi công pháp đồng môn khi có đồng môn trên sân trong tầm,
## hoà thẻ đầu. Thần thông: ULT_PICK (random: ngẫu nhiên). Đủ ô buff mà chọn Tăng lực: thay buff cũ nhất.
static var BOON_PICK := "first"
static var RAND_SEED := 7
static var rng := RandomNumberGenerator.new()
## Kiểu công pháp nhóm tuyệt kĩ / nhóm đồng môn (chiến lược synergy).
const TK_TYPES := ["tk_cast_heal", "tk_charge_on_hurt", "tk_execute", "tk_charge_stacks", "tk_ally_cdr"]
const KIN_TYPES := ["kin_bond", "kin_link", "guard_behind"]
## Thần thông bot chọn ở lượt Kết Đan: chỉ số trong VK.SECT_ULTS[môn] (0 = thần thông cũ).
static var ULT_PICK := 0


static func play(s: int, m: Dictionary, do_merge := true, do_shop := true):
	var G = Game.new(s, m)
	rng.seed = RAND_SEED ^ s
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		if do_shop:
			shop_turn(G)
		while G.stones >= G.spin_cost() and G.stones > 0:
			G.spin()
		if do_merge:
			merge_all(G)
			if do_shop and use_pills(G): # đột phá xong lại hợp tiếp được
				choose_boons(G) # chọn thẻ đột phá trước: còn lượt thì không hợp thành được
				merge_all(G)
		G.fit_cap() # vượt giới hạn đệ tử: hợp cùng môn / tán công người yếu nhất
		choose_boons(G) # thẻ đột phá / bị động Trúc Cơ theo BOON_PICK
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G


## Chọn hết lượt đang chờ theo _pick (BOON_PICK / ULT_PICK); Tăng lực lúc đủ ô buff thì thay buff cũ nhất;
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
			while not u.get("swap", []).is_empty(): # như Game.auto_choose_all: thay bị động cấp thấp nhất nếu bị động mới cao hơn
				var e: Array = u.swap[0]
				var low := ""
				for id in u.skills:
					if low == "" or int(u.skills[id]) < int(u.skills[low]):
						low = id
				G.resolve_swap(u.id, low if low != "" and int(e[1]) > int(u.skills[low]) else "")


## Thẻ bot chọn ở lượt h của u theo BOON_PICK / ULT_PICK.
static func _pick(G, u, h: Dictionary) -> String:
	var ch: Array = u.choice
	if BOON_PICK == "random":
		return ch[rng.randi_range(0, ch.size() - 1)]
	if String(h.get("kind", "pas")) == "tk":
		return "tkh" if BOON_PICK == "hoa" and ch.has("tkh") else ch[0]
	if int(h.get("realm", 1)) >= 2:
		return ch[ULT_PICK % ch.size()]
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


## Luật mua đơn giản: dùng đan có sẵn; mua món đắt nhất còn giữ được tiền cho 1 lần quay;
## đệ tử chỉ mua khi đội < 3 người; Hồi Linh Đan chỉ khi máu ≤ 6; bùa theo môn chỉ khi có người môn đó.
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
		var best = null
		for u in G.units:
			if (not sh.pill_needs_target(i) or sh.pill_fits(G, i, u)) and (best == null or int(u.pts) > int(best.pts)):
				best = u
		var r0: int = int(best.realm) if best != null else 0
		if sh.use_pill(G, i, best.id if best != null else -1) and best != null and int(best.realm) > r0:
			broke = true
	return broke
