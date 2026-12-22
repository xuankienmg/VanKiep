extends RefCounted
## Mỗi ván nhận một bản sao luật. Mở Kiếp chỉ cho phép chọn, không tự tăng độ khó.
## Mốc số nút đã mở của từng cảnh giới cây (tên: name.rank.<mốc>).
const RANKS := [0, 5, 15, 30, 50, 70, 90, 100, 109]
## Id các Đại Đạo. Chữ ở locale/vi.po: name.way.<id>, way.<id>, way_variant.<id>.
const WAYS := ["fate", "trade", "body", "arts", "one", "array", "life", "war"]
const MAX_REWARD := 150
const Txt = preload("res://scripts/text.gd")


static func way_name(id: String) -> String:
	return Txt.t("name.way." + id)


## Tên cảnh giới cây theo mốc trong RANKS.
static func rank_name(threshold: int) -> String:
	return Txt.t("name.rank.%d" % threshold)


static func rank(peak: int) -> int:
	var current := 0
	for threshold in RANKS:
		if peak >= threshold:
			current = threshold
	return current


static func progress(peak: int) -> String:
	var title := rank_name(rank(peak))
	for threshold in RANKS:
		if threshold > peak:
			return Txt.t("ui.rank_progress", {"rank": title, "n": peak, "need": threshold, "next": rank_name(threshold)})
	return Txt.t("ui.rank_max", {"rank": title})


static func configure(meta, way: String, trials: Array, variant := false, ultimate := false) -> Dictionary:
	var m: Dictionary = meta.mods()
	if meta.peak < 50 or not WAYS.has(way):
		way = ""
	m.way = way
	if way == "one":
		m.heir = true
	if way == "array":
		m.line = true
	m.trials = {}
	var bonus := 0
	for id in trials:
		if not meta.is_owned(id) or not meta.nodes[id].has("trial") or m.trials.has(id):
			continue
		if id == "kn.boss" and meta.peak < 70:
			continue
		m.trials[id] = true
		bonus += int(meta.nodes[id].trial)
	m.variant = variant and way != "" and meta.peak >= 90
	if m.variant:
		m.start_stones -= 10
		match way:
			"fate": m.miss_refund += 2
			"trade": m.first_buy_discount += 2
			"body": m.all_stats.hp = m.all_stats.get("hp",0) + 10
			"arts": m.offer_add += 1
			"life":
				m.start_veins += 2
				m.cap_veins += 2
			"war": m.all_stats.atk_pct = m.all_stats.get("atk_pct",0) + 10
	m.ultimate = ultimate and meta.peak >= 100 and m.trials.size() == 8
	m.trial_bonus = mini(MAX_REWARD,bonus)
	return m
