extends RefCounted
## Mỗi ván nhận một bản sao luật. Mở Kiếp chỉ cho phép chọn, không tự tăng độ khó.
const RANKS := {0:"Phàm Môn", 5:"Luyện Khí", 15:"Trúc Cơ", 30:"Kết Đan", 50:"Nguyên Anh", 70:"Hóa Thần", 90:"Luyện Hư", 100:"Đại Thừa", 109:"Phi Thăng"}
const WAYS := {
	"fate":["Thiên Cơ Đạo","Thêm 2 Cải vận mỗi đợt · Giá chiêu mộ +20%"],
	"trade":["Thương Đạo","Giá hàng −30% · Thưởng đợt −20%"],
	"body":["Bá Thể Đạo","Máu +40% · Tốc đánh và tốc hồi thường −15%"],
	"arts":["Vạn Pháp Đạo","Thêm 1 bị động bẩm sinh · Mốc đột phá tăng 1 tu vi"],
	"one":["Độc Tôn Đạo","Chân Truyền +100% máu và công · Tối đa 5 người"],
	"array":["Trận Đạo","Hiệu quả trận pháp +80% · Ngoài trận giảm 15% công"],
	"life":["Trường Sinh Đạo","Thắng hồi 1 linh mạch · Thưởng đợt và lãi −25%"],
	"war":["Tu La Đạo","Công +40% · Không hồi linh mạch"]
}
const VARIANTS := {
	"fate":"Hoàn thêm 2 linh thạch khi trượt",
	"trade":"Món đầu mỗi đợt giảm thêm 2",
	"body":"Toàn đội thêm 10 máu",
	"arts":"Thêm 1 lựa chọn bị động",
	"one":"Chân Truyền thêm 25% máu và công",
	"array":"Các thế trận mạnh thêm 20 điểm %",
	"life":"Linh mạch đầu ván và tối đa +2",
	"war":"Toàn đội thêm 10% công"
}
const MAX_REWARD := 150


static func rank(peak: int) -> int:
	var current := 0
	for threshold in RANKS:
		if peak >= threshold:
			current = threshold
	return current


static func progress(peak: int) -> String:
	var title: String = RANKS[rank(peak)]
	for threshold in RANKS:
		if threshold > peak:
			return "%s · %d/%d → %s" % [title, peak, threshold, RANKS[threshold]]
	return title + " · Viên mãn"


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
