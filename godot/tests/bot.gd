extends RefCounted
## Bot dùng chung cho sim_test và balance: (mua hàng) → chiêu mộ hết tiền → hợp thành → đánh.
## Tất định: chỉ dùng luồng ngẫu nhiên của Game.

const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")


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
		G.fit_cap() # vượt giới hạn đệ tử: hợp cùng môn / tán công người yếu nhất
		G.auto_choose_all() # chọn bị động Trúc Cơ theo môn đầu tiên trong bảng
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G


## Luật mua đơn giản: dùng đan có sẵn; mua món đắt nhất còn giữ được tiền cho 1 lần quay;
## đệ tử chỉ mua khi đội < 3 người; Hồi Linh Đan chỉ khi máu ≤ 6; bùa theo môn chỉ khi có người môn đó.
static func shop_turn(G) -> void:
	var sh = G.shop
	for i in range(sh.bag.size() - 1, -1, -1):
		var best = null
		for u in G.units:
			if best == null or int(u.pts) > int(best.pts):
				best = u
		sh.use_pill(G, i, best.id if best != null else -1)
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
			var sect_need := ""
			for e in it.effects:
				if e.has("sect") and e.sect != "*":
					sect_need = e.sect
			if sect_need != "" and not G.units.any(func(u): return u.sect == sect_need):
				continue
			if G.stones - sh.price(i) < G.spin_cost() and it.kind != "de_tu":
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
