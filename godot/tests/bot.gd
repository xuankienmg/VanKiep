extends RefCounted
## Bot dùng chung cho sim_test và balance: (mua hàng) → chiêu mộ hết tiền → hợp thành → đánh.
## Tất định: chỉ dùng luồng ngẫu nhiên của Game.

const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")

## Chiến lược chọn thẻ đột phá (spec v2 §7): "first" = thẻ đầu (ưu tiên Tăng lực), "hoa" = chọn Hoá nếu có, còn lại thẻ đầu.
static var BOON_PICK := "first"


static func play(s: int, m: Dictionary, do_merge := true, do_shop := true):
	var G = Game.new(s, m)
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


## Chọn hết lượt đang chờ: theo BOON_PICK cho lượt tuyệt kĩ có thẻ Hoá, phần còn lại để Game.auto_choose_all (thẻ đầu).
static func choose_boons(G) -> void:
	if BOON_PICK == "hoa":
		for u in G.units:
			var guard := 0
			while guard < 8 and String(Game.boon_head(u).get("kind", "")) == "tk" and u.choice.has("tkh"):
				guard += 1
				G.pick_boon(u.id, "tkh")
	G.auto_choose_all()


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
