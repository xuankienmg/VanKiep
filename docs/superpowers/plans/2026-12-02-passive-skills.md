# Bộ kĩ năng bị động 5 cấp Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thay hệ bị động 8 skill bằng 29 skill 5 cấp (chỉ số theo cấp + hiệu ứng mở ở Lv3/Lv5), bảng chọn Trúc Cơ 1-trong-3, hiệu ứng hình ảnh lấy từ pixelfx.

**Architecture:** Dữ liệu skill nằm trong bảng `VK.PASSIVES` (`data.gd`). `passives.gd` là hàm thuần truy vấn bảng đó (chỉ số, hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, mô tả). `passive_fx.gd` chứa mọi điểm móc hiệu ứng trong trận; `battle.gd` chỉ gọi các điểm móc. Xác suất dùng **bộ tích lũy tất định** (không random). Hiệu ứng pixelfx chỉ là lớp hiển thị: `battle.gd` phát sự kiện `vfx` (kind bắt đầu `sk_`), `skill_vfx.gd` phát sprite sheet.

**Tech Stack:** Godot 4.7 / GDScript (indent bằng **tab**), Node 18+ cho công cụ xuất pixelfx, repo pixelfx ở `D:\pixelfx`.

**Đặc tả:** `docs/superpowers/specs/2026-12-02-passive-skills-design.md` (đọc trước khi làm).

---

## Quy ước chung cho mọi task

- Đặt biến `GODOT` trỏ tới binary Godot 4.7 (CLAUDE.md: Godot không có trong PATH). Ví dụ trong Git Bash: `export GODOT="/c/path/to/Godot_v4.7.exe"`.
- Mọi lệnh chạy từ thư mục gốc `D:\VanKiep`.
- Test mới nằm trong `godot/tests/passive_test.gd` (SceneTree script, hàm `check(cond, name)` in PASS/FAIL). Test cũ nằm trong `godot/tests/sim_test.gd` và phải được cập nhật ở những chỗ plan chỉ ra.
- Lệnh chạy test mới: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`. Lệnh chạy test cũ: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd`. Cả hai thoát mã 1 nếu có FAIL.
- **Chỉ `git add` đúng các file của task.** Cây làm việc có rất nhiều file `.import` đang sửa dở không liên quan: tuyệt đối không dùng `git add -A` hoặc `git add .`.
- Mỗi commit kết thúc bằng dòng `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` (dùng thêm một `-m`).
- Tên identifier: `PassiveFx` = `scripts/passive_fx.gd` (logic trận), `Passives` = `scripts/passives.gd` (truy vấn dữ liệu), `SkillVfx` = `scripts/skill_vfx.gd` (hiển thị).

## Bản đồ file

| File | Việc |
|---|---|
| `godot/scripts/data.gd` | Sửa: thêm `MAX_LV`, `PASSIVES` (29 skill), `HANH_ID`, `FX_TYPES`, `FX_CAPS`, `FX_VFX`, hàm `pool()`; cuối cùng gỡ `PASSIVE_STATS`, `PASSIVE_SPECIAL`, `DAN_HEAL_PER_LV`, `SECT[..].skills` |
| `godot/scripts/passives.gd` | **Tạo**: `effects`, `effect_active`, `offer`, `stat_text`, `fx_text`, `tooltip` |
| `godot/scripts/game.gd` | Sửa: chỉ số 4 loại, `make_unit`, `merged_skills` (cấp 5, mọi tầng), `merge_preview`, `merge` (bảng chọn Trúc Cơ), `skill_rng`, `choose_passive`, `auto_choose_all`; xoá `has_skill` |
| `godot/scripts/passive_fx.gd` | **Tạo**: trạng thái, bộ tích lũy, mọi điểm móc hiệu ứng |
| `godot/scripts/battle.gd` | Sửa: gọi `PassiveFx` ở `_init`, `hit`, `step` (đầu đợt, tick, đánh, hồi máu, diệt yêu) |
| `godot/scripts/skill_vfx.gd` | **Tạo**: lớp phát sprite sheet pixelfx |
| `godot/scripts/battle_view.gd` | Sửa: gắn `skill_vfx`, phát khi gặp vfx `sk_*` |
| `godot/scripts/main.gd` | Sửa: tab Kĩ năng, bảng chọn Trúc Cơ, chặn bắt đầu đợt khi còn lựa chọn |
| `tools/fx_palettes.mjs`, `tools/export_skill_fx.mjs`, `tools/skill_fx_config.json` | **Tạo**; `tools/export_summon_fx.mjs` đổi sang dùng `fx_palettes.mjs` |
| `godot/assets/fx/skill_<kind>_<hành>.png/.json` | **Sinh ra** bởi công cụ (80 cặp file) |
| `godot/tests/passive_test.gd` | **Tạo**: test dữ liệu, luật, hiệu ứng, hình ảnh |
| `godot/tests/sim_test.gd`, `godot/tests/balance.gd` | Sửa cho khớp luật mới |
| `van-kiep-dac-ta.md`, `CLAUDE.md`, `godot/assets/MANIFEST.md`, spec | Đồng bộ tài liệu |

---

# Giai đoạn 1 — Dữ liệu và chỉ số

### Task 1: Bảng `PASSIVES` trong `data.gd` và test dữ liệu

**Files:**
- Modify: `godot/scripts/data.gd` (thêm sau khối `PASSIVE_SPECIAL`/`DAN_HEAL_PER_LV`, hiện ở dòng 47–68; **chưa xoá** hằng cũ)
- Create: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test dữ liệu (sẽ fail)**

Tạo `godot/tests/passive_test.gd`:

```gdscript
extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/passive_test.gd
## Kiểm thử bộ bị động 5 cấp (đặc tả docs/superpowers/specs/2026-12-02-passive-skills-design.md).

const VK = preload("res://scripts/data.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_data()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu bị động")
	check(VK.PASSIVES.size() == 29, "Có 29 skill")
	var tiers := {"luyen_khi": 0, "truc_co_mon": 0, "truc_co_hanh": 0}
	for id in VK.PASSIVES:
		tiers[VK.PASSIVES[id].tier] += 1
	check(tiers.luyen_khi == 12 and tiers.truc_co_mon == 12 and tiers.truc_co_hanh == 5, "12 Luyện Khí + 12 Trúc Cơ theo môn + 5 ngũ hành")
	for sect in VK.SECT_KEYS:
		check(VK.pool(sect, "luyen_khi").size() == 3, "%s: 3 skill Luyện Khí" % sect)
		check(VK.pool(sect, "truc_co_mon").size() == 3, "%s: 3 skill Trúc Cơ theo môn" % sect)
	for el in VK.ELS:
		check(VK.PASSIVES.has(VK.HANH_ID[el]) and VK.PASSIVES[VK.HANH_ID[el]].element == el, "Có skill ngũ hành %s" % el)
	var ids_ok := true
	for id in ["the.a", "the.b", "kiem.a", "kiem.b", "loi.a", "loi.b", "dan.a", "dan.b"]:
		if not VK.PASSIVES.has(id):
			ids_ok = false
	check(ids_ok, "Giữ nguyên 8 id cũ")
	check(VK.pool("the", "luyen_khi")[0] == "the.a" and VK.pool("the", "luyen_khi")[1] == "the.b", "a, b đứng đầu kho của môn")
	check(VK.PASSIVES["dan.b"].tier == "truc_co_mon", "Hộ Tâm Đan chuyển sang Trúc Cơ")
	var fx_ok := true
	var stat_ok := true
	for id in VK.PASSIVES:
		var p: Dictionary = VK.PASSIVES[id]
		for k in p.stats:
			if not ["atk", "hp", "heal", "aspd_pct"].has(k):
				stat_ok = false
		check(p.fx3.size() > 0 and p.fx5.size() > 0, "%s có hiệu ứng Lv3 và Lv5" % id)
		for key in ["fx3", "fx5"]:
			for e in p[key]:
				if not VK.FX_TYPES.has(e.type):
					fx_ok = false
	check(stat_ok, "Chỉ số chỉ gồm atk/hp/heal/aspd_pct (không có thủ)")
	check(fx_ok, "Mọi kiểu hiệu ứng nằm trong FX_TYPES")
	for type in VK.FX_VFX:
		check(VK.FX_TYPES.has(type), "FX_VFX chỉ chứa kiểu hợp lệ: %s" % type)
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: lỗi `Invalid access to property or key 'PASSIVES'` (script lỗi, mã thoát khác 0).

- [ ] **Step 3: Thêm dữ liệu vào `data.gd`**

Trong `godot/scripts/data.gd`, ngay **sau** dòng `const DAN_HEAL_PER_LV := 4.0` (dòng 68), chèn:

```gdscript
## ---- Bộ bị động 5 cấp (đặc tả 2026-12-02-passive-skills-design.md) ----
## stats = chỉ số cộng MỖI CẤP cho mọi người sở hữu (kể cả khác môn): atk (công), hp (máu), heal (hồi máu), aspd_pct (% tốc đánh).
## fx3 / fx5 = hiệu ứng mở ở Lv3 / Lv5 (Lv5 THAY Lv3, không cộng chồng). Tham số xác suất `rate` chạy theo bộ tích lũy tất định.
## luyen_khi + truc_co_mon: hiệu ứng chỉ hoạt động khi người sở hữu cùng môn. truc_co_hanh: hoạt động với mọi người sở hữu.
## Thứ tự khai báo quan trọng: a, b đứng đầu kho mỗi môn (dùng để phá hoà khi hợp thành khác môn).
const MAX_LV := 5
const HANH_ID := {"Kim": "hanh.kim", "Mộc": "hanh.moc", "Thủy": "hanh.thuy", "Hỏa": "hanh.hoa", "Thổ": "hanh.tho"}
const FX_TYPES := [
	"extra_strike", "bounce", "chain", "crit", "pierce", "blast", "stun_on_hit", "slow_override", "thorns",
	"shield_start", "dodge", "regen", "on_hit_heal", "bonus_vs_status", "execute", "aura_aspd",
	"heal_speed", "heal_targets", "heal_crit", "heal_hot", "heal_dr", "team_shield_pulse",
	"wave_buff", "on_kill_heal", "hit_slow_attacker", "aura_power", "low_hp_dr",
]
## Trần cộng dồn (theo kiểu hiệu ứng; tỉ lệ tính 0–1, aspd_pct tính %, dr = tổng giảm sát thương nhận).
const FX_CAPS := {
	"crit": 0.75, "extra_strike": 0.6, "stun_on_hit": 0.5, "dodge": 0.5, "heal_crit": 0.75,
	"dr": 0.5, "slow": 0.9, "aspd_pct": 100.0,
}
## Kiểu hiệu ứng → kind vfx (lớp hiển thị chơi sprite sheet pixelfx `assets/fx/skill_<kind bỏ sk_>_<hành>.png`).
const FX_VFX := {
	"extra_strike": "sk_double_slash", "bounce": "sk_chain_bolt", "chain": "sk_chain_bolt", "crit": "sk_crit_hit",
	"pierce": "sk_pierce", "blast": "sk_thunder_blast", "stun_on_hit": "sk_stun", "slow_override": "sk_slow",
	"hit_slow_attacker": "sk_slow", "thorns": "sk_thorns", "shield_start": "sk_shield", "team_shield_pulse": "sk_shield",
	"heal_dr": "sk_guard", "low_hp_dr": "sk_guard", "dodge": "sk_dodge", "on_hit_heal": "sk_heal_pop",
	"heal_hot": "sk_heal_pop", "regen": "sk_heal_pop", "on_kill_heal": "sk_bloom", "heal_crit": "sk_heal_ring",
	"heal_targets": "sk_heal_ring", "aura_aspd": "sk_aura", "aura_power": "sk_aura", "wave_buff": "sk_aura",
	"execute": "sk_exec_spark", "bonus_vs_status": "sk_exec_spark",
}
const PASSIVES := {
	# ---------- Thể tu ----------
	"the.a": {"name": "Bất Hoại Thể", "tier": "luyen_khi", "sect": "the", "stats": {"hp": 24},
		"fx3": [{"type": "regen", "pct": 0.01}], "fx5": [{"type": "regen", "pct": 0.02}]},
	"the.b": {"name": "Kim Chung Tráo", "tier": "luyen_khi", "sect": "the", "stats": {"hp": 16},
		"fx3": [{"type": "shield_start", "pct": 0.20}], "fx5": [{"type": "shield_start", "pct": 0.35}]},
	"the.thiet_bo": {"name": "Thiết Bố Sam", "tier": "luyen_khi", "sect": "the", "stats": {"hp": 8, "atk": 2},
		"fx3": [{"type": "thorns", "pct": 0.20, "rate": 1.0}], "fx5": [{"type": "thorns", "pct": 0.40, "rate": 1.0}]},
	"the.long_tuong": {"name": "Long Tượng Bát Nhã Công", "tier": "truc_co_mon", "sect": "the", "stats": {"hp": 20, "atk": 2},
		"fx3": [{"type": "extra_strike", "rate": 0.20, "dmg_pct": 0.60}], "fx5": [{"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.00}]},
	"the.dich_can": {"name": "Dịch Cân Kinh", "tier": "truc_co_mon", "sect": "the", "stats": {"hp": 30},
		"fx3": [{"type": "on_hit_heal", "flat": 3.0}], "fx5": [{"type": "on_hit_heal", "flat": 6.0}]},
	"the.phuc_ma": {"name": "Kim Cang Phục Ma Công", "tier": "truc_co_mon", "sect": "the", "stats": {"atk": 2, "hp": 10},
		"fx3": [{"type": "bonus_vs_status", "pct": 0.30}], "fx5": [{"type": "bonus_vs_status", "pct": 0.60}]},
	# ---------- Kiếm tu ----------
	"kiem.a": {"name": "Nhất Kiếm Phá", "tier": "luyen_khi", "sect": "kiem", "stats": {"atk": 4},
		"fx3": [{"type": "crit", "rate": 0.10, "mult": 2.0}], "fx5": [{"type": "crit", "rate": 0.20, "mult": 2.0}]},
	"kiem.b": {"name": "Phân Quang Kiếm", "tier": "luyen_khi", "sect": "kiem", "stats": {"atk": 2},
		"fx3": [{"type": "bounce", "n": 1, "dmg_pct": 0.60}], "fx5": [{"type": "bounce", "n": 2, "dmg_pct": 0.80}]},
	"kiem.doc_co": {"name": "Độc Cô Cửu Kiếm", "tier": "luyen_khi", "sect": "kiem", "stats": {"atk": 1, "aspd_pct": 5},
		"fx3": [{"type": "extra_strike", "rate": 0.20, "dmg_pct": 0.60}], "fx5": [{"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.00}]},
	"kiem.thanh_lien": {"name": "Thanh Liên Kiếm Ca", "tier": "truc_co_mon", "sect": "kiem", "stats": {"atk": 3, "hp": 10},
		"fx3": [{"type": "pierce", "every": 4, "dmg_pct": 1.0}], "fx5": [{"type": "pierce", "every": 3, "dmg_pct": 1.0}]},
	"kiem.lang_ba": {"name": "Lăng Ba Vi Bộ", "tier": "truc_co_mon", "sect": "kiem", "stats": {"aspd_pct": 8, "hp": 8},
		"fx3": [{"type": "dodge", "rate": 0.15}], "fx5": [{"type": "dodge", "rate": 0.30}]},
	"kiem.tru_tien": {"name": "Tru Tiên Kiếm Ý", "tier": "truc_co_mon", "sect": "kiem", "stats": {"atk": 5},
		"fx3": [{"type": "execute", "pct": 0.50, "threshold": 0.30}], "fx5": [{"type": "execute", "pct": 1.00, "threshold": 0.40}]},
	# ---------- Lôi phù sư ----------
	"loi.a": {"name": "Định Thân Phù", "tier": "luyen_khi", "sect": "loi", "stats": {"atk": 1, "hp": 8},
		"fx3": [{"type": "slow_override", "amt": 0.45}], "fx5": [{"type": "slow_override", "amt": 0.60}]},
	"loi.b": {"name": "Ngũ Lôi Chính Pháp", "tier": "luyen_khi", "sect": "loi", "stats": {"atk": 4},
		"fx3": [{"type": "chain", "n": 1, "dmg_pct": 0.50, "radius": 1.0}], "fx5": [{"type": "chain", "n": 2, "dmg_pct": 0.70, "radius": 1.0}]},
	"loi.tu_tieu": {"name": "Tử Tiêu Thần Lôi", "tier": "luyen_khi", "sect": "loi", "stats": {"atk": 2, "aspd_pct": 5},
		"fx3": [{"type": "stun_on_hit", "rate": 0.15, "dur": 0.5, "boss_dur": 0.25}], "fx5": [{"type": "stun_on_hit", "rate": 0.25, "dur": 0.8, "boss_dur": 0.4}]},
	"loi.oanh_dinh": {"name": "Ngũ Lôi Oanh Đỉnh", "tier": "truc_co_mon", "sect": "loi", "stats": {"atk": 4},
		"fx3": [{"type": "blast", "every": 4, "dmg_pct": 0.80, "radius": 1.0}], "fx5": [{"type": "blast", "every": 3, "dmg_pct": 1.20, "radius": 1.0}]},
	"loi.dan_loi": {"name": "Dẫn Lôi Quyết", "tier": "truc_co_mon", "sect": "loi", "stats": {"aspd_pct": 6, "hp": 8},
		"fx3": [{"type": "aura_aspd", "pct": 0.10, "radius": 2.0}], "fx5": [{"type": "aura_aspd", "pct": 0.20, "radius": 2.0}]},
	"loi.ho_the": {"name": "Lôi Điện Hộ Thể", "tier": "truc_co_mon", "sect": "loi", "stats": {"hp": 28},
		"fx3": [{"type": "thorns", "flat": 5.0, "rate": 0.25, "slow": 0.30, "dur": 1.0}], "fx5": [{"type": "thorns", "flat": 8.0, "rate": 0.40, "slow": 0.30, "dur": 1.0}]},
	# ---------- Đan sư ----------
	"dan.a": {"name": "Hồi Xuân Đan", "tier": "luyen_khi", "sect": "dan", "stats": {"hp": 12, "heal": 4},
		"fx3": [{"type": "heal_speed", "pct": 0.15}], "fx5": [{"type": "heal_speed", "pct": 0.30}]},
	"dan.thanh_tam": {"name": "Thanh Tâm Chú", "tier": "luyen_khi", "sect": "dan", "stats": {"hp": 18},
		"fx3": [{"type": "heal_dr", "pct": 0.15, "dur": 3.0}], "fx5": [{"type": "heal_dr", "pct": 0.25, "dur": 3.0}]},
	"dan.bo_de": {"name": "Bồ Đề Cam Lộ", "tier": "luyen_khi", "sect": "dan", "stats": {"hp": 10, "heal": 2},
		"fx3": [{"type": "heal_hot", "per_sec": 2.0, "dur": 3.0}], "fx5": [{"type": "heal_hot", "per_sec": 4.0, "dur": 3.0}]},
	"dan.b": {"name": "Hộ Tâm Đan", "tier": "truc_co_mon", "sect": "dan", "stats": {"hp": 20, "heal": 1},
		"fx3": [{"type": "heal_targets", "n": 2}], "fx5": [{"type": "heal_targets", "n": 3}]},
	"dan.dieu_thu": {"name": "Diệu Thủ Hồi Xuân", "tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 4, "hp": 10},
		"fx3": [{"type": "heal_crit", "rate": 0.20, "mult": 2.0}], "fx5": [{"type": "heal_crit", "rate": 0.35, "mult": 2.0}]},
	"dan.bach_thao": {"name": "Bách Thảo Quyết", "tier": "truc_co_mon", "sect": "dan", "stats": {"heal": 3, "hp": 12},
		"fx3": [{"type": "team_shield_pulse", "every": 5.0, "amt": 10.0}], "fx5": [{"type": "team_shield_pulse", "every": 5.0, "amt": 20.0}]},
	# ---------- Ngũ hành (Trúc Cơ theo linh căn; hiệu ứng áp dụng cho mọi môn) ----------
	"hanh.kim": {"name": "Canh Kim Thần Quang", "tier": "truc_co_hanh", "element": "Kim", "stats": {"atk": 2, "hp": 10},
		"fx3": [{"type": "wave_buff", "pct": 0.25, "dur": 6.0}], "fx5": [{"type": "wave_buff", "pct": 0.50, "dur": 8.0}]},
	"hanh.moc": {"name": "Ất Mộc Trường Sinh", "tier": "truc_co_hanh", "element": "Mộc", "stats": {"hp": 24, "heal": 2},
		"fx3": [{"type": "on_kill_heal", "pct": 0.05}], "fx5": [{"type": "on_kill_heal", "pct": 0.10}]},
	"hanh.thuy": {"name": "Quý Thủy Huyền Băng", "tier": "truc_co_hanh", "element": "Thủy", "stats": {"hp": 22},
		"fx3": [{"type": "hit_slow_attacker", "amt": 0.20, "dur": 2.0}], "fx5": [{"type": "hit_slow_attacker", "amt": 0.35, "dur": 3.0}]},
	"hanh.hoa": {"name": "Ly Hỏa Thần Công", "tier": "truc_co_hanh", "element": "Hỏa", "stats": {"atk": 3, "heal": 2},
		"fx3": [{"type": "aura_power", "pct": 0.10, "radius": 1.5}], "fx5": [{"type": "aura_power", "pct": 0.20, "radius": 1.5}]},
	"hanh.tho": {"name": "Hậu Thổ Bàn Thạch", "tier": "truc_co_hanh", "element": "Thổ", "stats": {"hp": 32},
		"fx3": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.15}], "fx5": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.25}]},
}


## Id các skill của một môn theo tầng ("luyen_khi" | "truc_co_mon"), đúng thứ tự khai báo.
static func pool(sect: String, tier: String) -> Array:
	var out: Array = []
	for id in PASSIVES:
		var p: Dictionary = PASSIVES[id]
		if p.tier == tier and p.get("sect", "") == sect:
			out.append(id)
	return out
```

- [ ] **Step 4: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`, cuối cùng `== Kết quả: 0 FAIL`.

- [ ] **Step 5: Chạy lại test cũ để chắc chưa phá gì**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: không có `FAIL` (task này chỉ thêm hằng, chưa đổi hành vi).

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/data.gd godot/tests/passive_test.gd
git commit -m "feat(passives): bảng PASSIVES 29 skill 5 cấp trong data.gd" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 2: `passives.gd` — truy vấn dữ liệu

**Files:**
- Create: `godot/scripts/passives.gd`
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Trong `passive_test.gd`, thêm dòng preload dưới `const VK`:

```gdscript
const Passives = preload("res://scripts/passives.gd")
```

Thêm `test_passives()` vào `_init` ngay sau `test_data()`, và thêm hàm:

```gdscript
func test_passives() -> void:
	print("== Passives: hiệu ứng đang hiệu lực")
	var lv1 := {"sect": "kiem", "skills": {"kiem.doc_co": 2}}
	check(Passives.effects(lv1).is_empty(), "Lv2: chưa có hiệu ứng")
	var lv3 := {"sect": "kiem", "skills": {"kiem.doc_co": 3}}
	var e3: Array = Passives.effects(lv3)
	check(e3.size() == 1 and e3[0].type == "extra_strike" and is_equal_approx(e3[0].rate, 0.20) and e3[0].src == "kiem.doc_co", "Lv3: hiệu ứng Lv3, gắn id nguồn")
	var lv4 := {"sect": "kiem", "skills": {"kiem.doc_co": 4}}
	check(Passives.effects(lv4)[0].rate == 0.20, "Lv4 vẫn dùng tham số Lv3")
	var lv5 := {"sect": "kiem", "skills": {"kiem.doc_co": 5}}
	check(is_equal_approx(Passives.effects(lv5)[0].rate, 0.35) and is_equal_approx(Passives.effects(lv5)[0].dmg_pct, 1.0), "Lv5 THAY Lv3 (không cộng chồng)")
	check(Passives.effects({"sect": "kiem", "skills": {"kiem.doc_co": 9}})[0].rate == 0.35, "Cấp quá 5 vẫn tính như Lv5")
	var cross := {"sect": "the", "skills": {"kiem.doc_co": 5}}
	check(Passives.effects(cross).is_empty(), "Skill theo môn: khác môn không có hiệu ứng")
	var hanh := {"sect": "dan", "skills": {"hanh.kim": 3}}
	check(Passives.effects(hanh).size() == 1 and Passives.effects(hanh)[0].type == "wave_buff", "Skill ngũ hành: mọi môn đều có hiệu ứng")
	check(Passives.effect_active(cross, "kiem.doc_co") == false and Passives.effect_active(hanh, "hanh.kim"), "effect_active theo môn / ngũ hành")

	print("== Passives: bảng chọn Trúc Cơ")
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var u := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.a": 1}}
	var offer: Array = Passives.offer(u, rng)
	check(offer.size() == 3 and offer[2] == "hanh.hoa", "Bảng chọn: 2 skill theo môn + 1 skill theo linh căn (đứng cuối)")
	check(VK.PASSIVES[offer[0]].tier == "truc_co_mon" and VK.PASSIVES[offer[1]].tier == "truc_co_mon" and offer[0] != offer[1], "2 skill đầu là Trúc Cơ theo môn, khác nhau")
	check(VK.PASSIVES[offer[0]].sect == "kiem" and VK.PASSIVES[offer[1]].sect == "kiem", "Skill theo môn đúng môn của đệ tử")
	var u2 := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.thanh_lien": 1, "hanh.hoa": 1}}
	var offer2: Array = Passives.offer(u2, rng)
	check(offer2.size() == 2 and not offer2.has("kiem.thanh_lien") and not offer2.has("hanh.hoa"), "Không đưa skill đã sở hữu")
	var u3 := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.thanh_lien": 1, "kiem.lang_ba": 1, "kiem.tru_tien": 1, "hanh.hoa": 1}}
	check(Passives.offer(u3, rng).is_empty(), "Sở hữu hết thì không còn lựa chọn")
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 77
	r2.seed = 77
	check(Passives.offer(u, r1) == Passives.offer(u, r2), "Cùng seed → cùng bảng chọn (tất định)")

	print("== Passives: mô tả")
	check(Passives.stat_text("the.a", 2) == "+48 máu", "stat_text một chỉ số")
	check(Passives.stat_text("loi.a", 1) == "+1 công +8 máu", "stat_text nhiều chỉ số")
	check(Passives.stat_text("kiem.doc_co", 2) == "+2 công +10% tốc đánh", "stat_text có tốc đánh")
	check(Passives.stat_text("dan.a", 3) == "+36 máu +12 hồi máu", "stat_text có hồi máu")
	var all_text := true
	for id in VK.PASSIVES:
		for key in ["fx3", "fx5"]:
			for e in VK.PASSIVES[id][key]:
				if Passives.fx_text(e) == "":
					all_text = false
	check(all_text, "Mọi hiệu ứng đều có mô tả")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.2, "dmg_pct": 0.6}) == "khoảng mỗi 5 lần đánh thêm 1 đòn (60% sát thương)", "Mô tả theo nhịp, không theo phần trăm xác suất")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.0}) == "khoảng mỗi 3 lần đánh thêm 1 đòn (100% sát thương)", "Nhịp làm tròn: 0,35 → mỗi 3 lần")
	var tip: String = Passives.tooltip("kiem.doc_co", 3)
	check(tip.contains("Lv3 (đã mở)") and tip.contains("Lv5 (chưa mở)"), "Tooltip ghi trạng thái từng mốc")
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: lỗi không tải được `res://scripts/passives.gd`.

- [ ] **Step 3: Tạo `godot/scripts/passives.gd`**

```gdscript
extends RefCounted
## Truy vấn bảng bị động VK.PASSIVES: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả.
## Hàm thuần (static), không giữ trạng thái — dùng chung cho game.gd, battle.gd và giao diện.

const VK = preload("res://scripts/data.gd")


## Skill id có hiệu ứng hoạt động với đệ tử u không (ngũ hành: mọi người; còn lại: cùng môn).
static func effect_active(u, id: String) -> bool:
	var p: Dictionary = VK.PASSIVES.get(id, {})
	if p.is_empty():
		return false
	return p.tier == "truc_co_hanh" or p.get("sect", "") == u.sect


## Hiệu ứng đang hiệu lực của đệ tử u (Lv5 thay Lv3). Mỗi phần tử là bản sao của dict hiệu ứng, thêm `src` = id skill.
static func effects(u) -> Array:
	var out: Array = []
	for id in u.skills:
		if not effect_active(u, id):
			continue
		var p: Dictionary = VK.PASSIVES[id]
		var lv: int = mini(VK.MAX_LV, int(u.skills[id]))
		var list: Array = p.fx5 if lv >= 5 else (p.fx3 if lv >= 3 else [])
		for e in list:
			var c: Dictionary = e.duplicate()
			c["src"] = id
			out.append(c)
	return out


## Bảng chọn khi Trúc Cơ: 2 skill Trúc Cơ theo môn chưa sở hữu (rút ngẫu nhiên bằng rng) + skill ngũ hành đúng linh căn
## (đứng cuối, nếu chưa sở hữu). Có thể ít hơn 3 phần tử nếu đã sở hữu bớt; rỗng nếu không còn gì để chọn.
static func offer(u, rng: RandomNumberGenerator) -> Array:
	var own: Array = VK.pool(u.sect, "truc_co_mon").filter(func(id): return not u.skills.has(id))
	var picks: Array = []
	while picks.size() < 2 and not own.is_empty():
		var i := rng.randi_range(0, own.size() - 1)
		picks.append(own[i])
		own.remove_at(i)
	var hid: String = VK.HANH_ID.get(u.el, "")
	if hid != "" and not u.skills.has(hid):
		picks.append(hid)
	return picks


## Chữ số gọn: 3.0 → "3", 0.25 → "0.25".
static func num(x: float) -> String:
	return str(int(round(x))) if is_equal_approx(x, round(x)) else str(snappedf(x, 0.01))


## Chỉ số cộng ở cấp lv, vd "+1 công +8 máu".
static func stat_text(id: String, lv: int) -> String:
	var st: Dictionary = VK.PASSIVES[id].stats
	var parts := []
	for k in [["atk", "công", ""], ["hp", "máu", ""], ["heal", "hồi máu", ""], ["aspd_pct", "tốc đánh", "%"]]:
		var v: int = int(st.get(k[0], 0))
		if v != 0:
			parts.append("+%d%s %s" % [v * lv, k[2], k[1]])
	return " ".join(parts)


static func _nhip(rate: float) -> String:
	return "khoảng mỗi %d lần" % maxi(1, roundi(1.0 / rate))


## Mô tả một hiệu ứng (xác suất hiển thị theo nhịp).
static func fx_text(e: Dictionary) -> String:
	match e.type:
		"extra_strike":
			return "%s đánh thêm 1 đòn (%d%% sát thương)" % [_nhip(e.rate), roundi(e.dmg_pct * 100.0)]
		"bounce":
			return "đòn nảy sang %d yêu khác (%d%% sát thương)" % [e.n, roundi(e.dmg_pct * 100.0)]
		"chain":
			return "sét lan %d lần sang yêu gần mục tiêu (%d%% sát thương)" % [e.n, roundi(e.dmg_pct * 100.0)]
		"crit":
			return "%s bạo kích (×%s sát thương)" % [_nhip(e.rate), num(e.mult)]
		"pierce":
			return "mỗi %d đòn, 1 đòn xuyên mọi yêu cùng hàng (%d%% sát thương)" % [e.every, roundi(e.dmg_pct * 100.0)]
		"blast":
			return "mỗi %d đòn, giáng sét nổ bán kính %s (%d%% sát thương)" % [e.every, num(e.radius), roundi(e.dmg_pct * 100.0)]
		"stun_on_hit":
			return "%s choáng %ss" % [_nhip(e.rate), num(e.dur)]
		"slow_override":
			return "làm chậm %d%%" % roundi(e.amt * 100.0)
		"thorns":
			if e.has("pct"):
				return "phản %d%% sát thương nhận" % roundi(e.pct * 100.0)
			return "%s bị đánh, giật kẻ đánh %s sát thương và làm chậm" % [_nhip(e.rate), num(e.flat)]
		"shield_start":
			return "đầu đợt có giáp bằng %d%% máu tối đa" % roundi(e.pct * 100.0)
		"dodge":
			return "%s né đòn của yêu" % _nhip(e.rate)
		"regen":
			return "hồi %s%% máu tối đa mỗi giây" % num(e.pct * 100.0)
		"on_hit_heal":
			return "mỗi đòn đánh hồi %s máu" % num(e.flat)
		"bonus_vs_status":
			return "+%d%% sát thương lên yêu đang choáng hoặc chậm" % roundi(e.pct * 100.0)
		"execute":
			return "+%d%% sát thương lên yêu dưới %d%% máu" % [roundi(e.pct * 100.0), roundi(e.threshold * 100.0)]
		"aura_aspd":
			return "đồng môn trong %s ô được +%d%% tốc đánh" % [num(e.radius), roundi(e.pct * 100.0)]
		"heal_speed":
			return "nhịp hồi nhanh hơn %d%%" % roundi(e.pct * 100.0)
		"heal_targets":
			return "mỗi nhịp hồi cho %d người" % e.n
		"heal_crit":
			return "%s nhịp hồi bạo kích (×%s)" % [_nhip(e.rate), num(e.mult)]
		"heal_hot":
			return "người được hồi nhận thêm +%s máu/giây trong %ss" % [num(e.per_sec), num(e.dur)]
		"heal_dr":
			return "người được hồi giảm %d%% sát thương nhận trong %ss" % [roundi(e.pct * 100.0), num(e.dur)]
		"team_shield_pulse":
			return "mỗi %ss, cả đội trong tầm được %s giáp" % [num(e.every), num(e.amt)]
		"wave_buff":
			return "đầu đợt: +%d%% công và hồi máu trong %ss" % [roundi(e.pct * 100.0), num(e.dur)]
		"on_kill_heal":
			return "mỗi khi toàn đội diệt 1 yêu, hồi %d%% máu tối đa" % roundi(e.pct * 100.0)
		"hit_slow_attacker":
			return "kẻ đánh mình bị chậm %d%% trong %ss" % [roundi(e.amt * 100.0), num(e.dur)]
		"aura_power":
			return "đồng đội trong %s ô được +%d%% công và hồi máu" % [num(e.radius), roundi(e.pct * 100.0)]
		"low_hp_dr":
			return "khi máu dưới %d%%, giảm %d%% sát thương nhận" % [roundi(e.threshold * 100.0), roundi(e.pct * 100.0)]
	return ""


## Chữ mô tả đủ của skill id ở cấp lv (dùng cho tooltip): chỉ số mỗi cấp + trạng thái hai mốc.
static func tooltip(id: String, lv: int) -> String:
	var p: Dictionary = VK.PASSIVES[id]
	var lines := ["Mỗi cấp: %s" % stat_text(id, 1)]
	for mark in [3, 5]:
		var key := "fx%d" % mark
		var texts := []
		for e in p[key]:
			texts.append(fx_text(e))
		lines.append("Lv%d (%s): %s" % [mark, "đã mở" if lv >= mark else "chưa mở", "; ".join(texts)])
	if p.tier != "truc_co_hanh":
		lines.append("Hiệu ứng chỉ hoạt động khi cùng môn; khác môn chỉ cộng chỉ số.")
	return "\n".join(lines)
```

- [ ] **Step 4: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`, `== Kết quả: 0 FAIL`.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/passives.gd godot/tests/passive_test.gd
git commit -m "feat(passives): passives.gd — hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, mô tả" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: `game.gd` — chỉ số, chiêu mộ, hợp thành (cấp 5, mọi tầng) và cập nhật test cũ

**Files:**
- Modify: `godot/scripts/game.gd` (preload dòng 4–5; `make_unit` 103–111; `has_skill`…`passive_stat_text` 139–169; `u_aspd` 193–196; `u_heal` 203–205; `merged_skills`/`merge_preview`/`merge_preview_lines`/`merge` 452–596)
- Modify: `godot/tests/sim_test.gd` (các khối được liệt kê ở Step 6)
- Modify: `godot/scripts/data.gd` (gỡ hằng cũ, Step 7)
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Trong `passive_test.gd`, thêm dưới các preload:

```gdscript
const Game = preload("res://scripts/game.gd")
```

Thêm `test_game_stats()` vào `_init` sau `test_passives()` và hàm:

```gdscript
func test_game_stats() -> void:
	print("== Game: chỉ số 4 loại")
	var g = Game.new(5)
	var u = g.make_unit("kiem")
	u.skills = {"kiem.doc_co": 2}
	u.pts = 1
	check(is_equal_approx(g.u_dmg(u), (VK.SECT.kiem.dmg + 2.0) * g.pts_mult(u)), "Công: +1 mỗi cấp Độc Cô")
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 1.10), "Tốc đánh: +5% mỗi cấp, 2 cấp = ×1,10")
	u.skills = {"kiem.lang_ba": 5, "kiem.doc_co": 5, "loi.dan_loi": 5, "loi.tu_tieu": 5}
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 2.0), "Tốc đánh: tổng %% bị chặn ở +100%% (FX_CAPS)")
	var d = g.make_unit("dan")
	d.skills = {"dan.a": 2, "dan.dieu_thu": 1}
	check(is_equal_approx(g.u_heal(d), (VK.DAN_HEAL_BASE + 8.0 + 4.0) * g.pts_mult(d)), "Hồi máu = nền + Σ chỉ số heal của mọi bị động")
	check(is_equal_approx(g.u_max_hp(d), (VK.SECT.dan.hp + 24.0 + 10.0) * g.pts_mult(d)), "Máu cộng từ bị động của cả hai skill")
	var cap := {"sect": "the", "skills": {"the.a": 9}}
	check(Game.skill_bonus(cap, "hp") == 24 * 5, "Cấp quá 5 chỉ tính 5 cấp")
	check(Game.skill_name("kiem.doc_co") == "Độc Cô Cửu Kiếm", "skill_name đọc từ PASSIVES")

	print("== Game: chiêu mộ rút trong 3 skill Luyện Khí")
	for sect in VK.SECT_KEYS:
		var seen := {}
		var shape_ok := true
		for i in 80:
			var nu = g.make_unit(sect)
			if nu.skills.size() != 1 or not VK.pool(sect, "luyen_khi").has(nu.skills.keys()[0]) or nu.skills.values()[0] != 1 or not nu.choice.is_empty():
				shape_ok = false
			seen[nu.skills.keys()[0]] = true
		check(shape_ok, "%s mới: 1 skill Luyện Khí Lv1, chưa có lựa chọn" % sect)
		check(seen.size() == 3, "%s: cả 3 skill Luyện Khí đều có thể được rút" % sect)
	var ga = Game.new(9)
	var gb = Game.new(9)
	var seq_a := []
	var seq_b := []
	for i in 10:
		seq_a.append(ga.rng.randi())
		seq_b.append(gb.rng.randi())
	check(seq_a == seq_b, "rng của bàn vẫn tất định theo seed")

	print("== Game: hợp thành, cấp tối đa 5")
	var gm = Game.new(11)
	var t = gm.make_unit("the")
	var dn = gm.make_unit("the")
	t.skills = {"the.a": 5}
	dn.skills = {"the.a": 1}
	gm.units.append_array([t, dn])
	var pv: Dictionary = gm.merge_preview(t.id, dn.id)
	check(pv.capped == ["the.a"], "Xem trước: báo skill đã đạt cấp tối đa")
	gm.merge(t.id, dn.id)
	check(t.skills == {"the.a": 5} and t.pts == 2, "Hợp thành vượt Lv5: giữ Lv5, vẫn cộng tu vi")
	var t2 = gm.make_unit("the")
	var d2 = gm.make_unit("the")
	t2.skills = {"the.a": 2}
	d2.skills = {"the.a": 1}
	gm.units.append_array([t2, d2])
	var pv2: Dictionary = gm.merge_preview(t2.id, d2.id)
	check(pv2.unlocks == [["the.a", 3]], "Xem trước: Lv2→3 báo mở hiệu ứng Lv3")
	check(Game.merge_preview_lines(pv2).has("Bất Hoại Thể: mở hiệu ứng Lv3"), "Dòng xem trước 'mở hiệu ứng Lv3'")
	var t3 = gm.make_unit("kiem")
	var d3 = gm.make_unit("the")
	t3.skills = {"kiem.a": 1}
	d3.skills = {"the.a": 2, "hanh.kim": 2}
	gm.units.append_array([t3, d3])
	gm.merge(t3.id, d3.id)
	check(t3.skills == {"kiem.a": 1, "the.a": 1}, "Khác môn: học 1 skill của người bị hợp ở cấp 1; hoà cấp (the.a Lv2, hanh.kim Lv2) thì lấy the.a đứng trước trong kho")
	var t4 = gm.make_unit("kiem")
	var d4 = gm.make_unit("the")
	t4.skills = {"kiem.a": 1}
	d4.skills = {"the.a": 2, "hanh.kim": 3}
	gm.units.append_array([t4, d4])
	gm.merge(t4.id, d4.id)
	check(t4.skills.has("hanh.kim") and t4.skills["hanh.kim"] == 1 and not t4.skills.has("the.a"), "Khác môn: chọn skill cấp cao nhất ở MỌI tầng (kể cả ngũ hành)")
	var t5 = gm.make_unit("kiem")
	var d5 = gm.make_unit("the")
	t5.skills = {"kiem.a": 1}
	d5.skills = {"the.b": 2, "the.a": 2}
	gm.units.append_array([t5, d5])
	gm.merge(t5.id, d5.id)
	check(t5.skills.has("the.a") and not t5.skills.has("the.b"), "Khác môn: hoà cấp thì lấy skill đứng trước trong kho (a trước b)")
```

(Dòng `check(...) if i == 0 else null` là một biểu thức hợp lệ trong GDScript: nó chỉ gọi `check` ở vòng đầu.)

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: FAIL/lỗi ở `test_game_stats` (vd `Invalid access to property 'choice'` hoặc `skill_bonus` đọc `PASSIVE_STATS`).

- [ ] **Step 3: Sửa `game.gd` — preload và biến**

Dòng 4–5, thay:

```gdscript
const VK = preload("res://scripts/data.gd")
const Battle = preload("res://scripts/battle.gd")
```
bằng:
```gdscript
const VK = preload("res://scripts/data.gd")
const Battle = preload("res://scripts/battle.gd")
const Passives = preload("res://scripts/passives.gd")
```

Dòng 8, ngay dưới `var rng := RandomNumberGenerator.new() # luồng ngẫu nhiên riêng của Tông Môn Chiêu Mộ`, thêm:

```gdscript
var skill_rng := RandomNumberGenerator.new() # luồng riêng cho bảng chọn Trúc Cơ: không làm lệch luồng của bàn quay
```

Trong `_init` (dòng 68–72), thay:
```gdscript
	seed_val = s
	rng.seed = s
```
bằng:
```gdscript
	seed_val = s
	rng.seed = s
	skill_rng.seed = s ^ 0x5EED
```

- [ ] **Step 4: Sửa `game.gd` — make_unit, chỉ số, tiện ích skill**

Thay toàn bộ `make_unit` (dòng 103–111) bằng:

```gdscript
func make_unit(sect: String) -> Dictionary:
	var el: String = VK.ELS[rng.randi_range(0, 4)]
	var pool: Array = VK.pool(sect, "luyen_khi")
	var passive: String = pool[rng.randi_range(0, pool.size() - 1)] # rút trong 3 skill Luyện Khí của môn (vẫn đúng một lần dùng rng)
	# skills: id bị động → cấp (1..MAX_LV); có thể sở hữu bị động của môn khác. choice: bảng chọn Trúc Cơ đang chờ (id skill).
	var u := {"id": nid, "sect": sect, "el": el, "realm": 0, "pts": 1, "skills": {passive: 1}, "choice": [], "pending": false, "pos": -1.0, "row": 1.0, "starter": false}
	nid += 1
	return u
```

Thay khối từ `## Có bị động "a"/"b" CỦA MÔN MÌNH không…` đến hết `passive_stat_text` (dòng 139–169) bằng:

```gdscript
## Cấp của bị động id ("the.a"…), 0 nếu chưa có.
static func skill_level(u, id: String) -> int:
	return int(u.skills.get(id, 0))


static func skill_name(id: String) -> String:
	return VK.PASSIVES[id].name


## Tổng chỉ số cộng từ mọi bị động: stat = "atk" | "hp" | "heal" | "aspd_pct". Mỗi skill tính tối đa MAX_LV cấp.
static func skill_bonus(u, stat: String) -> int:
	var tot := 0
	for id in u.skills:
		tot += int(VK.PASSIVES[id].stats.get(stat, 0)) * mini(VK.MAX_LV, int(u.skills[id]))
	return tot


## Chữ mô tả chỉ số bị động id ở cấp lv, vd "+48 máu", "+1 công +8 máu".
static func passive_stat_text(id: String, lv: int) -> String:
	return Passives.stat_text(id, lv)
```

Thay `u_aspd` (dòng 193–196) bằng:

```gdscript
## Tốc đánh: số đòn mỗi giây (Đan sư: số lần hồi máu mỗi giây) = gốc × (1 + Σ % tốc đánh của bị động, tối đa +100%).
func u_aspd(u) -> float:
	var pct := minf(float(VK.FX_CAPS.aspd_pct), float(skill_bonus(u, "aspd_pct")))
	return float(VK.SECT[u.sect].aspd) * (1.0 + pct / 100.0)
```

Thay `u_heal` (dòng 203–205) bằng:

```gdscript
func u_heal(u) -> float:
	return (VK.DAN_HEAL_BASE + float(skill_bonus(u, "heal")) + float(mods.get("dan_heal", 0.0))) * pts_mult(u)
```

- [ ] **Step 5: Sửa `game.gd` — hợp thành**

Thay `merged_skills` (kèm 3 dòng chú thích phía trên nó, dòng 452–476) bằng:

```gdscript
## Bị động sau khi d hợp vào t (không đổi trạng thái). Cấp tối đa MAX_LV.
## Cùng môn: mọi bị động t đang có +1 cấp; bị động d có mà t chưa có → học ở cấp của d.
## Khác môn: t học 1 bị động của d (cấp cao nhất ở MỌI tầng; hoà → đứng trước trong kho): cấp 1 nếu mới, có rồi thì +1 cấp.
static func merged_skills(t, d) -> Dictionary:
	var out: Dictionary = t.skills.duplicate()
	if t.sect == d.sect:
		for id in out:
			out[id] = mini(VK.MAX_LV, int(out[id]) + 1)
		for id in d.skills:
			if not out.has(id):
				out[id] = mini(VK.MAX_LV, int(d.skills[id]))
	else:
		var best := ""
		for id in VK.PASSIVES:
			if d.skills.has(id) and (best == "" or int(d.skills[id]) > int(d.skills[best])):
				best = id
		if best != "":
			out[best] = mini(VK.MAX_LV, int(out.get(best, 0)) + 1)
	return out
```

Trong `merge_preview`, thay dòng `var after := merged_skills(t, d, realm_to)` bằng `var after := merged_skills(t, d)`. Ngay sau vòng `for id in after:` (đang tạo `leveled`, `learned`, `inherit`), thêm khối tính `unlocks` và `capped`:

```gdscript
	var unlocks := []
	var capped := []
	for id in after:
		var before_lv: int = int(t.skills.get(id, 0))
		var lv: int = int(after[id])
		for mark in [3, 5]:
			if before_lv < mark and lv >= mark and Passives.effect_active(t, id):
				unlocks.append([id, mark])
		if before_lv >= VK.MAX_LV and t.sect == d.sect:
			capped.append(id)
```

Trong dict trả về của `merge_preview`, thêm hai khoá (đặt cạnh `"leveled": leveled, ...`):

```gdscript
		"unlocks": unlocks, "capped": capped,
		"truc_co": int(t.realm) < 1 and realm_to >= 1,
```

Trong `merge_preview_lines`, thay dòng tạo `t := "Đột phá %s"` (đoạn `if p.realm_to > p.realm_from:`) để thêm thông báo chọn bị động; thay:
```gdscript
			if p.ult != "":
				t += " · thần thông %s" % p.ult
			lines.append(t)
```
bằng:
```gdscript
			if p.ult != "":
				t += " · thần thông %s" % p.ult
			if p.get("truc_co", false):
				t += " · chọn 1 bị động mới"
			lines.append(t)
```
và ngay trước `return lines` (cuối hàm) thêm:
```gdscript
	for e in p.get("unlocks", []):
		lines.append("%s: mở hiệu ứng Lv%d" % [skill_name(e[0]), e[1]])
	if not p.get("capped", []).is_empty():
		lines.append("Đã đạt cấp tối đa: " + ", ".join(p.capped.map(func(id): return skill_name(id))))
```

Trong `merge`, thay `var after := merged_skills(t, d, 0) # bị động mới ở Trúc Cơ thêm riêng bên dưới (để ghi nhật ký)` bằng `var after := merged_skills(t, d)`. Thay khối đột phá (từ `if t.realm >= 1:` đến hết vòng `for k in ["a", "b"]` ghi log `lĩnh ngộ bị động mới`, tức 5 dòng ở cuối `if t.realm > old_realm:`) bằng:

```gdscript
			if old_realm == 0 and t.realm >= 1:
				t.choice = Passives.offer(t, skill_rng)
				if not t.choice.is_empty():
					add_log("%s đột phá Trúc Cơ: chọn 1 trong %d bị động mới." % [VK.SECT[t.sect].name, t.choice.size()])
```

(Giữ nguyên dòng `if t.realm == 2: stats.ket_dan.append(...)` ngay sau.)

- [ ] **Step 6: Sửa `sim_test.gd` cho khớp luật mới**

Thêm dưới dòng 6 (`const Meta = ...`): `const Passives = preload("res://scripts/passives.gd")`.

Các thay đổi (tìm theo nội dung, vì số dòng đổi):

a) Dòng ~239:
```gdscript
	check(a.pts == 6 and a.realm == 1 and a.skills.has("kiem.a") and a.skills.has("kiem.b"), "Hợp 5 lần → Trúc Cơ, tự nhận bị động mới (đủ 2 bị động)")
```
→
```gdscript
	check(a.pts == 6 and a.realm == 1 and a.choice.size() == 3, "Hợp 5 lần → Trúc Cơ, có bảng chọn 3 bị động đang chờ (không tự nhận)")
```

b) Khối ~251–256 (6 dòng: `var gd = Game.new(15)` … `check(all_heal, …)`) →
```gdscript
	var gd = Game.new(15)
	var seen_dan := {}
	for i in 60:
		for k in gd.make_unit("dan").skills:
			seen_dan[k] = true
	check(seen_dan.size() == 3 and seen_dan.has("dan.a") and seen_dan.has("dan.thanh_tam") and seen_dan.has("dan.bo_de"), "Đan sư mới rút 1 trong 3 bị động Luyện Khí (không còn cố định Hồi Xuân Đan)")
```

c) Dòng ~304 `check(gsk.make_unit("dan").skills == {"dan.a": 1}, "Đan sư mới có Hồi Xuân Đan cấp 1")` →
```gdscript
	check(VK.pool("dan", "luyen_khi").has(gsk.make_unit("dan").skills.keys()[0]), "Đan sư mới có 1 bị động Luyện Khí của Đan")
```

d) Khối ~346–352 (hai test `has_skill`, từ `# bị động khác môn: chỉ cộng chỉ số…` đến dòng `check(not Game.has_skill(fl, "a") and Game.has_skill(fl, "b"), …)`) →
```gdscript
	# bị động khác môn: chỉ cộng chỉ số, không có hiệu ứng riêng
	var ft = gsk.make_unit("the")
	ft.skills = {"loi.a": 3}
	check(Passives.effects(ft).is_empty() and Game.skill_level(ft, "loi.a") == 3, "Thể tu có Định Thân Phù Lv3 (bản chung): không có hiệu ứng riêng")
	var fl = gsk.make_unit("loi")
	fl.skills = {"loi.a": 3, "the.a": 3}
	check(Passives.effects(fl).size() == 1 and Passives.effects(fl)[0].type == "slow_override", "Lôi phù sư có hiệu ứng bị động môn mình (bản chung Thể tu thì không)")
```

e) Khối Trúc Cơ ~353–362: dòng `check(tcu.realm == 1 and tcu.skills == {"kiem.a": 3, "the.a": 1, "loi.b": 1, "kiem.b": 1}, "Trúc Cơ: nhận bị động môn mình còn thiếu ở cấp 1")` →
```gdscript
	check(tcu.realm == 1 and tcu.skills == {"kiem.a": 3, "the.a": 1, "loi.b": 1} and tcu.choice.size() == 3, "Trúc Cơ: không tự nhận bị động, có bảng chọn 3 skill")
```
(Việc chọn skill trong bảng được test ở Task 4.)

f) Khối Hộ Tâm Đan ~380–393 (từ `var gh = Game.new(17)` đến `check(healed == 2, "Hộ Tâm Đan: một lần hồi cho 2 người")`) →
```gdscript
	var gh = Game.new(17)
	var dn = gh.recruit("dan")
	dn.skills = {"dan.a": 1, "dan.b": 3}
	var k2 = gh.recruit("kiem")
	var k3 = gh.recruit("kiem")
	var k4 = gh.recruit("kiem")
	for kk in [k2, k3, k4]:
		kk.skills = {}
	var bh = gh.begin_battle()
	for x in bh.units:
		if x.sect != "dan":
			x.hp = x.max_hp * 0.5
	bh.step()
	var healed := 0
	for x in bh.units:
		if x.sect != "dan" and x.hp > x.max_hp * 0.5 + 0.01:
			healed += 1
	check(healed == 2, "Hộ Tâm Đan Lv3: một lần hồi cho 2 người")
```
(Bản `dan.b` ở Lv1–2 hồi 1 người và Lv5 hồi 3 người được test ở Task 7.)

- [ ] **Step 7: Gỡ hằng cũ khỏi `data.gd`**

Trong `data.gd`: xoá toàn bộ khối `PASSIVE_STATS` (dòng 47–58), `PASSIVE_SPECIAL` (59–65) và dòng `## Hồi máu của Đan sư = …` + `const DAN_HEAL_PER_LV := 4.0` (66, 68; **giữ** `const DAN_HEAL_BASE := 6.0`). Xoá dòng `"skills": {...},` trong cả 4 môn của `SECT` (dòng 21, 28, 35, 42).

Run: `grep -rn "PASSIVE_STATS\|PASSIVE_SPECIAL\|DAN_HEAL_PER_LV\|\.skills\[\|has_skill" godot/scripts godot/tests`
Expected: chỉ còn các hit trong `main.gd` (dòng ~991–994, sửa ở Task 8) và `battle.gd` (dòng 239, 244, 332, sửa ở Task 5–7). Tạm thời game **chưa chạy được trận** cho tới Task 7: không chạy `sim_test.gd` trận ở bước này, chỉ chạy test mới.

- [ ] **Step 8: Chạy test mới**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS` (các test dữ liệu, passives, game).

- [ ] **Step 9: Commit**

```bash
git add godot/scripts/game.gd godot/scripts/data.gd godot/tests/passive_test.gd godot/tests/sim_test.gd
git commit -m "feat(passives): game.gd dùng PASSIVES — 4 loại chỉ số, cấp 5, rút 1/3 Luyện Khí, hợp thành mọi tầng" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Trúc Cơ — bảng chọn, `choose_passive`, `auto_choose_all`

**Files:**
- Modify: `godot/scripts/game.gd` (thêm 3 hàm sau `merge`)
- Modify: `godot/tests/passive_test.gd`

(Phần tạo `u.choice` bằng `skill_rng` đã nằm trong `merge` ở Task 3.)

- [ ] **Step 1: Viết test (sẽ fail)**

Thêm `test_truc_co()` vào `_init` sau `test_game_stats()` và hàm:

```gdscript
func test_truc_co() -> void:
	print("== Trúc Cơ: bảng chọn")
	var g = Game.new(21)
	var a = g.make_unit("kiem")
	a.skills = {"kiem.a": 1}
	a.pts = 5
	var b = g.make_unit("kiem")
	b.skills = {}
	g.units.append_array([a, b])
	check(a.choice.is_empty(), "Trước khi đột phá: chưa có lựa chọn")
	g.merge(a.id, b.id)
	check(a.realm == 1 and a.choice.size() == 3, "Đột phá Trúc Cơ: 3 lựa chọn (2 theo môn + 1 theo hành)")
	check(a.choice[2] == VK.HANH_ID[a.el], "Lựa chọn thứ 3 là skill ngũ hành đúng linh căn")
	check(g.pending_choice_ids() == [a.id], "pending_choice_ids liệt kê đệ tử còn lựa chọn")
	check(not g.choose_passive(a.id, "the.a"), "Không chọn được skill ngoài bảng")
	check(not g.choose_passive(b.id, a.choice[0]), "Không chọn được cho người không có bảng chọn")
	var pick: String = a.choice[1]
	check(g.choose_passive(a.id, pick), "Chọn một skill trong bảng")
	check(a.skills.get(pick, 0) == 1 and a.choice.is_empty() and g.pending_choice_ids().is_empty(), "Skill được chọn nhận Lv1, bảng chọn đóng")
	check(not g.choose_passive(a.id, pick), "Không chọn lại lần hai")

	print("== Trúc Cơ: tự chọn cho bot")
	var g2 = Game.new(22)
	var c = g2.make_unit("loi")
	c.pts = 5
	var e = g2.make_unit("loi")
	g2.units.append_array([c, e])
	g2.merge(c.id, e.id)
	var first: String = c.choice[0]
	g2.auto_choose_all()
	check(c.skills.has(first) and c.choice.is_empty(), "auto_choose_all chọn skill theo môn đầu tiên trong bảng")

	print("== Trúc Cơ: nhảy thẳng lên Kết Đan vẫn có bảng chọn")
	var g3 = Game.new(23)
	var f = g3.make_unit("the")
	var big = g3.make_unit("the")
	big.pts = 10
	g3.units.append_array([f, big])
	g3.merge(f.id, big.id)
	check(f.realm == 2 and f.choice.size() > 0, "Từ Luyện Khí lên thẳng Kết Đan: vẫn được chọn bị động")

	print("== Trúc Cơ: skill_rng không làm lệch luồng của bàn")
	var s1 = Game.new(30)
	var s2 = Game.new(30)
	for gg in [s1, s2]:
		gg.units.append(gg.make_unit("kiem"))
		gg.units.append(gg.make_unit("kiem"))
		gg.units[0].pts = 5
	s1.merge(s1.units[0].id, s1.units[1].id) # s1 đột phá Trúc Cơ (dùng skill_rng), s2 thì không
	check(s1.units[0].realm == 1 and s2.units[0].realm == 0, "s1 Trúc Cơ, s2 vẫn Luyện Khí")
	check(s1.rng.randi() == s2.rng.randi(), "Sau khi đột phá, rng của bàn vẫn cùng dãy với ván không đột phá")
	var s3 = Game.new(31)
	var s4 = Game.new(31)
	var x1 = s3.make_unit("the")
	var x2 = s4.make_unit("the")
	x1.pts = 5
	x2.pts = 5
	var y1 = s3.make_unit("the")
	var y2 = s4.make_unit("the")
	s3.units.append_array([x1, y1])
	s4.units.append_array([x2, y2])
	s3.merge(x1.id, y1.id)
	s4.merge(x2.id, y2.id)
	check(x1.choice == x2.choice, "Cùng seed, cùng thao tác → cùng bảng chọn Trúc Cơ")
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: lỗi `Invalid call. Nonexistent function 'pending_choice_ids'` (hoặc `choose_passive`).

- [ ] **Step 3: Thêm hàm vào `game.gd`**

Ngay **sau** hàm `merge` (trước `func pick_relic`), thêm:

```gdscript
## Id các đệ tử còn bảng chọn Trúc Cơ đang chờ.
func pending_choice_ids() -> Array:
	return units.filter(func(u): return not u.choice.is_empty()).map(func(u): return u.id)


## Chọn skill_id trong bảng chọn Trúc Cơ của đệ tử; skill nhận ở Lv1. False nếu không hợp lệ.
func choose_passive(unit_id: int, skill_id: String) -> bool:
	var u = get_unit(unit_id)
	if u == null or not u.choice.has(skill_id):
		return false
	u.skills[skill_id] = 1
	u.choice = []
	add_log("%s lĩnh ngộ bị động %s." % [VK.SECT[u.sect].name, skill_name(skill_id)])
	return true


## Bot/test: mọi bảng chọn đang chờ → chọn phần tử đầu (skill Trúc Cơ theo môn đầu tiên trong bảng).
func auto_choose_all() -> void:
	for u in units:
		if not u.choice.is_empty():
			choose_passive(u.id, u.choice[0])
```

- [ ] **Step 4: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd godot/tests/passive_test.gd
git commit -m "feat(passives): bảng chọn Trúc Cơ 1-trong-3 (choose_passive, auto_choose_all, skill_rng riêng)" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

# Giai đoạn 2 — Hiệu ứng chiến đấu

### Task 5: `passive_fx.gd` lõi + hiệu ứng khi đánh (battle nối vào)

Task này làm: trạng thái, bộ tích lũy, `strike` (bạo kích, bonus, execute, buff công), `after_attack` (đánh thêm, nảy, lan, xuyên, sét nổ, choáng, hút máu khi đánh), `slow_amount`, và nối vào `battle.gd` (khởi tạo, khối đánh). Sau task này `battle.gd` chạy lại được (đã gỡ ba chỗ `has_skill` của Phân Quang Kiếm / Định Thân Phù; chỗ Hộ Tâm Đan sửa ở Task 7 — tạm thời giữ nguyên `has_skill` đó thay bằng 1 người).

**Files:**
- Create: `godot/scripts/passive_fx.gd`
- Modify: `godot/scripts/battle.gd`
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Thêm preload dưới các preload hiện có của `passive_test.gd`:

```gdscript
const Battle = preload("res://scripts/battle.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
```

Thêm hai hàm dùng chung (đặt dưới `check`):

```gdscript
## Dựng một trận thử: mỗi phần tử specs = [môn, {kĩ năng}, pos, row]. Một yêu đứng im (không đánh, rất nhiều máu) ở (3,5; 1,0).
## Trả về [battle, yêu]. Đệ tử và yêu cùng hành Thổ nên hệ số ngũ hành = 1.
func arena(specs: Array) -> Array:
	var g = Game.new(1)
	for s in specs:
		var u = g.make_unit(s[0])
		u.skills = s[1]
		u.el = "Thổ"
		u.pos = float(s[2])
		u.row = float(s[3])
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	return [b, add_dummy(b, 3.5, 1.0)]


## Thêm một yêu đứng im, không đánh, máu khổng lồ.
func add_dummy(b, pos: float, row: float):
	var e = b.spawn({"type": "quy", "el": "Thổ", "row": row}, pos)
	e.hp = 1e9
	e.max_hp = 1e9
	e.dmg = 0.0
	e.sp = 0.0
	return e


## Chạy từng bước tới khi đệ tử u đã đánh đủ n đòn (tối đa 600 bước).
func run_attacks(b, u, n: int) -> void:
	var guard := 0
	while u.atks < n and guard < 600:
		b.step()
		guard += 1


func vfx_count(b, kind: String) -> int:
	return b.vfx.filter(func(v): return v.kind == kind).size()
```

Thêm `test_fx_attack()` vào `_init` sau `test_truc_co()` và hàm:

```gdscript
func test_fx_attack() -> void:
	print("== Hiệu ứng: bộ tích lũy tất định")
	var f := {"acc": {}}
	var hits := 0
	for i in 10:
		if PassiveFx.proc(f, "k", 0.2):
			hits += 1
	check(hits == 2, "Tỉ lệ 20%: đúng 2 lần kích hoạt trong 10 cơ hội")
	var f2 := {"acc": {}}
	var seq := []
	for i in 12:
		seq.append(PassiveFx.proc(f2, "k", 0.35))
	check(seq.count(true) == 4 and seq[2] and seq[5] and seq[8] and seq[11], "Tỉ lệ 35%: 4 lần trong 12 cơ hội, vào cơ hội 3, 6, 9, 12")
	check(not PassiveFx.proc({"acc": {}}, "k", 0.0), "Tỉ lệ 0 không bao giờ kích hoạt")

	print("== Hiệu ứng: đánh thêm 2 đòn (Độc Cô Lv3)")
	var a1 := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	var b1 = a1[0]
	var e1 = a1[1]
	run_attacks(b1, b1.units[0], 10)
	check(vfx_count(b1, "sk_double_slash") == 2, "10 đòn → đúng 2 lần đánh thêm (đòn 5 và 10)")
	var lost1: float = 1e9 - e1.hp
	check(absf(lost1 - (10.0 * 11.0 + 2.0 * 11.0 * 0.6)) < 0.01, "Sát thương: 10 đòn × 11 + 2 đòn thêm × 60% (= %.1f)" % lost1)
	var a1b := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	run_attacks(a1b[0], a1b[0].units[0], 10)
	check(absf((1e9 - a1b[1].hp) - lost1) < 0.001, "Chạy lại cùng cấu hình: cùng kết quả (tất định)")
	var a1c := arena([["kiem", {"kiem.doc_co": 5}, 3.0, 1.0]])
	run_attacks(a1c[0], a1c[0].units[0], 12)
	check(vfx_count(a1c[0], "sk_double_slash") == 4, "Lv5 (35%): 12 đòn → 4 lần đánh thêm")
	var a1d := arena([["kiem", {"kiem.doc_co": 2}, 3.0, 1.0]])
	run_attacks(a1d[0], a1d[0].units[0], 10)
	check(vfx_count(a1d[0], "sk_double_slash") == 0, "Lv2: chưa có hiệu ứng")
	var a1e := arena([["the", {"kiem.doc_co": 5}, 3.0, 1.0]])
	run_attacks(a1e[0], a1e[0].units[0], 10)
	check(vfx_count(a1e[0], "sk_double_slash") == 0, "Khác môn: Thể tu giữ Độc Cô Lv5 vẫn không có hiệu ứng")

	print("== Hiệu ứng: nảy (Phân Quang Kiếm Lv3 / Lv5)")
	var a2 := arena([["kiem", {"kiem.b": 3}, 3.0, 1.0]])
	var e2b = add_dummy(a2[0], 4.0, 1.0)
	a2[0].step()
	check(absf((1e9 - a2[1].hp) - 14.0) < 0.01 and absf((1e9 - e2b.hp) - 8.4) < 0.01, "Lv3: đòn chính 14 lên yêu gần nhất, nảy ×1 sang yêu kế 60% = 8,4")
	var a2b := arena([["kiem", {"kiem.b": 5}, 3.0, 1.0]])
	var e2c = add_dummy(a2b[0], 4.0, 1.0)
	var e2d = add_dummy(a2b[0], 4.5, 1.0)
	a2b[0].step()
	check(absf((1e9 - e2c.hp) - 0.8 * 18.0) < 0.01 and absf((1e9 - e2d.hp) - 0.8 * 18.0) < 0.01, "Lv5: nảy ×2, mỗi đòn nảy 80%")

	print("== Hiệu ứng: bạo kích (Nhất Kiếm Phá Lv3)")
	var a3 := arena([["kiem", {"kiem.a": 3}, 3.0, 1.0]])
	run_attacks(a3[0], a3[0].units[0], 10)
	check(vfx_count(a3[0], "sk_crit_hit") == 1 and absf((1e9 - a3[1].hp) - (9.0 * 20.0 + 40.0)) < 0.01, "10 đòn: đúng 1 lần bạo kích (đòn 10), ×2 → 9×20 + 40")

	print("== Hiệu ứng: xuyên (Thanh Liên Kiếm Ca Lv3)")
	var a4 := arena([["kiem", {"kiem.thanh_lien": 3}, 3.0, 1.0]])
	var e4b = add_dummy(a4[0], 4.0, 1.0)
	var e4c = add_dummy(a4[0], 4.5, 1.0)
	var e4d = add_dummy(a4[0], 4.0, 0.0) # khác hàng
	run_attacks(a4[0], a4[0].units[0], 4)
	check(absf((1e9 - a4[1].hp) - 4.0 * 17.0) < 0.01, "Yêu gần nhất: 4 đòn chính")
	check(absf((1e9 - e4b.hp) - 17.0) < 0.01 and absf((1e9 - e4c.hp) - 17.0) < 0.01, "Đòn thứ 4 xuyên mọi yêu cùng hàng (100%)")
	check(e4d.hp == 1e9, "Yêu khác hàng không bị xuyên")

	print("== Hiệu ứng: sét nổ (Ngũ Lôi Oanh Đỉnh Lv3)")
	var a5 := arena([["loi", {"loi.oanh_dinh": 3}, 3.0, 1.0]])
	var e5b = add_dummy(a5[0], 4.0, 1.0)
	var e5c = add_dummy(a5[0], 5.2, 1.0)
	run_attacks(a5[0], a5[0].units[0], 4)
	check(absf((1e9 - a5[1].hp) - (4.0 * 17.0 + 13.6)) < 0.01, "Mục tiêu: 4 đòn + nổ 80%")
	check(absf((1e9 - e5b.hp) - 13.6) < 0.01 and e5c.hp == 1e9, "Nổ bán kính 1: yêu cách 0,5 trúng, yêu cách 1,7 không")

	print("== Hiệu ứng: lan sét (Ngũ Lôi Chính Pháp Lv3)")
	var a6 := arena([["loi", {"loi.b": 3}, 3.0, 1.0]])
	var e6b = add_dummy(a6[0], 4.0, 1.0)
	a6[0].step()
	check(absf((1e9 - e6b.hp) - 0.5 * 17.0) < 0.01, "Lan ×1 sang yêu gần mục tiêu, 50% sát thương")

	print("== Hiệu ứng: choáng (Tử Tiêu Thần Lôi Lv3)")
	var a7 := arena([["loi", {"loi.tu_tieu": 3}, 3.0, 1.0]])
	run_attacks(a7[0], a7[0].units[0], 6)
	check(a7[1].stun_t == 0.0, "6 đòn đầu chưa choáng")
	run_attacks(a7[0], a7[0].units[0], 7)
	check(is_equal_approx(a7[1].stun_t, 0.5) and vfx_count(a7[0], "sk_stun") == 1, "Đòn 7 (15% × 7 ≥ 1): choáng 0,5s")

	print("== Hiệu ứng: làm chậm (Định Thân Phù)")
	for pair in [[1, 0.25], [3, 0.45], [5, 0.60]]:
		var a8 := arena([["loi", {"loi.a": pair[0]}, 3.0, 1.0]])
		a8[0].step()
		check(is_equal_approx(a8[1].slow_amt, pair[1]), "Định Thân Phù Lv%d: chậm %d%%" % [pair[0], int(pair[1] * 100)])

	print("== Hiệu ứng: sát thương theo trạng thái mục tiêu")
	var a9 := arena([["the", {"the.phuc_ma": 3}, 3.0, 1.0]])
	var u9 = a9[0].units[0]
	check(is_equal_approx(PassiveFx.strike(a9[0], u9, a9[1], 10.0)[0], 10.0), "Phục Ma: yêu bình thường → 10")
	a9[1].stun_t = 1.0
	check(is_equal_approx(PassiveFx.strike(a9[0], u9, a9[1], 10.0)[0], 13.0), "Phục Ma Lv3: yêu đang choáng +30% → 13")
	var a9b := arena([["the", {"the.phuc_ma": 5}, 3.0, 1.0]])
	a9b[1].slow_t = 1.0
	check(is_equal_approx(PassiveFx.strike(a9b[0], a9b[0].units[0], a9b[1], 10.0)[0], 16.0), "Phục Ma Lv5: yêu đang chậm +60% → 16")
	var a10 := arena([["kiem", {"kiem.tru_tien": 3}, 3.0, 1.0]])
	a10[1].hp = a10[1].max_hp * 0.2
	check(is_equal_approx(PassiveFx.strike(a10[0], a10[0].units[0], a10[1], 10.0)[0], 15.0), "Tru Tiên Lv3: yêu dưới 30% máu +50% → 15")
	a10[1].hp = a10[1].max_hp * 0.35
	check(is_equal_approx(PassiveFx.strike(a10[0], a10[0].units[0], a10[1], 10.0)[0], 10.0), "Tru Tiên Lv3: 35% máu chưa tới ngưỡng 30%")
	var a10b := arena([["kiem", {"kiem.tru_tien": 5}, 3.0, 1.0]])
	a10b[1].hp = a10b[1].max_hp * 0.35
	check(is_equal_approx(PassiveFx.strike(a10b[0], a10b[0].units[0], a10b[1], 10.0)[0], 20.0), "Tru Tiên Lv5: ngưỡng 40%, +100% → 20")

	print("== Hiệu ứng: hồi máu khi đánh (Dịch Cân Kinh Lv3)")
	var a11 := arena([["the", {"the.dich_can": 3}, 3.0, 1.0]])
	var u11 = a11[0].units[0]
	u11.hp = u11.max_hp - 10.0
	a11[0].step()
	check(is_equal_approx(u11.hp, u11.max_hp - 7.0), "Mỗi đòn đánh hồi 3 máu")
```

Các số kỳ vọng được tính từ bảng skill: Độc Cô Lv3 → công (8 + 1×3) = 11; Phân Quang Lv3 → (8 + 2×3) = 14, Lv5 → (8 + 2×5) = 18; Nhất Kiếm Phá Lv3 → (8 + 4×3) = 20; Thanh Liên Lv3 → (8 + 3×3) = 17; Lôi Oanh Đỉnh Lv3 / Ngũ Lôi Chính Pháp Lv3 → (5 + 4×3) = 17.

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: lỗi không tải được `res://scripts/passive_fx.gd`.

- [ ] **Step 3: Tạo `godot/scripts/passive_fx.gd`**

```gdscript
extends RefCounted
## Hiệu ứng bị động trong trận (đặc tả 2026-12-02-passive-skills-design.md mục 2–5).
## Tất định: xác suất dùng bộ tích lũy (proc), không random. battle.gd gọi các điểm móc ở đây;
## chỉ phát sự kiện vfx cho lớp hiển thị (skill_vfx.gd), mô phỏng không đọc kết quả hình ảnh.

const VK = preload("res://scripts/data.gd")
const EPS := 1e-6
const VFX_MAX := 300 # trần số sự kiện vfx tồn đọng (bot chạy nhanh không có lớp hiển thị tiêu thụ)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_GOOD := Color(0.37, 0.78, 0.48)


## Gắn trạng thái hiệu ứng vào một đệ tử trong trận. effects = Passives.effects(u).
static func setup(f, effects: Array) -> void:
	var by := {}
	for e in effects:
		if not by.has(e.type):
			by[e.type] = []
		by[e.type].append(e)
	f["fxt"] = by
	f["acc"] = {}      # bộ tích lũy xác suất theo "<skill>:<kiểu>"
	f["cnt"] = {}      # bộ đếm đòn cho hiệu ứng "mỗi N đòn"
	f["atks"] = 0      # số đòn thường đã đánh trong đợt
	f["shield"] = 0.0  # giáp (hấp thụ sát thương trước máu)
	f["buff_pct"] = 0.0 # buff công và hồi máu đầu đợt
	f["buff_t"] = 0.0
	f["aura_aspd"] = 0.0
	f["aura_pow"] = 0.0
	f["dr_pct"] = 0.0  # giảm sát thương nhận tạm thời (từ Thanh Tâm Chú)
	f["dr_t"] = 0.0
	f["hot"] = 0.0     # hồi dần mỗi giây (từ Bồ Đề Cam Lộ)
	f["hot_t"] = 0.0
	f["pulse_next"] = 5.0


## Danh sách hiệu ứng kiểu type của f (rỗng nếu không có).
static func fx(f, type: String) -> Array:
	return f.get("fxt", {}).get(type, [])


## Bộ tích lũy: mỗi cơ hội cộng rate; đủ 1.0 thì kích hoạt và trừ 1.0.
static func proc(f, key: String, rate: float) -> bool:
	if rate <= 0.0:
		return false
	var a: float = float(f.acc.get(key, 0.0)) + rate
	if a >= 1.0 - 1e-9:
		f.acc[key] = a - 1.0
		return true
	f.acc[key] = a
	return false


## Bộ đếm "mỗi N lần": true ở lần thứ N rồi đếm lại từ 0.
static func count(f, key: String, every: int) -> bool:
	var c: int = int(f.cnt.get(key, 0)) + 1
	if c >= every:
		f.cnt[key] = 0
		return true
	f.cnt[key] = c
	return false


## Tỉ lệ thực của hiệu ứng e sau khi áp trần cộng dồn của kiểu đó (FX_CAPS): các nguồn cùng kiểu bị co theo tỉ lệ.
static func eff_rate(f, e) -> float:
	var r: float = float(e.get("rate", 0.0))
	var cap: float = float(VK.FX_CAPS.get(e.type, 0.0))
	if cap > 0.0:
		var tot := 0.0
		for o in fx(f, e.type):
			tot += float(o.get("rate", 0.0))
		if tot > cap:
			r *= cap / tot
	return r


## Hệ số công/hồi máu: buff đầu đợt (còn hạn) + aura Ly Hỏa.
static func power(f) -> float:
	var buff: float = float(f.get("buff_pct", 0.0)) if float(f.get("buff_t", 0.0)) > 0.0 else 0.0
	return 1.0 + buff + float(f.get("aura_pow", 0.0))


## Phát sự kiện vfx pixelfx cho lớp hiển thị. type = kiểu hiệu ứng (tra FX_VFX).
## cd > 0: mỗi cặp nguồn-đích chỉ phát lại sau cd giây. Trong một bước, cùng kind lên cùng mục tiêu chỉ phát một lần.
static func emit(b, type: String, src, tgt, cd := 0.0) -> void:
	var kind: String = VK.FX_VFX.get(type, "")
	if kind == "" or b.vfx.size() >= VFX_MAX:
		return
	var key := "%s:%d:%d" % [kind, int(src.ord), int(tgt.ord)]
	if b.fxdup.has(key):
		return
	if cd > 0.0:
		var last: float = float(b.fxlast.get(key, -999.0))
		if b.t < last + cd:
			return
		b.fxlast[key] = b.t
	b.fxdup[key] = true
	b.add_vfx(kind, src.pos, tgt.pos, VK.EL_COLOR[src.el], 0.8, src.row, tgt.row)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	v["el"] = src.el
	v["on_enemy"] = not tgt.is_unit


## Làm chậm khi đánh của Lôi phù sư: mặc định 25%, Định Thân Phù mở mốc thì lấy giá trị cao nhất.
static func slow_amount(u) -> float:
	var a := 0.25
	for e in fx(u, "slow_override"):
		a = maxf(a, float(e.amt))
	return a


## Sát thương một đòn của u lên tgt: base × (buff + aura) × (bonus trạng thái, kết liễu) × (bạo kích).
## Trả [sát thương, có bạo kích không].
static func strike(b, u, tgt, base: float) -> Array:
	var d: float = base * power(u)
	var mul := 1.0
	for e in fx(u, "bonus_vs_status"):
		if tgt.stun_t > 0.0 or tgt.slow_t > 0.0:
			mul += float(e.pct)
	var executed := false
	for e in fx(u, "execute"):
		if tgt.hp < tgt.max_hp * float(e.threshold):
			mul += float(e.pct)
			executed = true
	d *= mul
	if executed:
		emit(b, "execute", u, tgt, 1.0)
	var crit := false
	for e in fx(u, "crit"):
		if not crit and proc(u, e.src + ":crit", eff_rate(u, e)):
			d *= float(e.mult)
			crit = true
	return [d, crit]


## Gọi ngay sau đòn thường của u lên in_r[0] (đòn chính đã được thêm vào ev). in_r: yêu trong tầm, gần nhất trước.
## Các đòn phụ được thêm vào ev để battle.gd áp dụng bằng hit() (chịu ngũ hành như đòn thường).
static func after_attack(b, u, in_r: Array, ev: Array) -> void:
	u.atks += 1
	var tg = in_r[0]
	var base: float = u.dmg
	for e in fx(u, "extra_strike"):
		if proc(u, e.src + ":extra", eff_rate(u, e)):
			ev.append([u, tg, strike(b, u, tg, base * float(e.dmg_pct))[0]])
			emit(b, "extra_strike", u, tg)
	for e in fx(u, "bounce"):
		for i in mini(int(e.n), in_r.size() - 1):
			var o = in_r[i + 1]
			ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
			emit(b, "bounce", u, o)
	for e in fx(u, "chain"):
		var near: Array = b.enemies.filter(func(o): return o.alive and o != tg and b.dist(o, tg) <= float(e.radius) + EPS)
		near.sort_custom(func(x, y):
			var dx: float = b.dist(x, tg)
			var dy: float = b.dist(y, tg)
			return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
		for i in mini(int(e.n), near.size()):
			ev.append([u, near[i], strike(b, u, near[i], base * float(e.dmg_pct))[0]])
			emit(b, "chain", u, near[i])
	for e in fx(u, "pierce"):
		if count(u, e.src + ":pierce", int(e.every)):
			for o in in_r:
				if o != tg and absf(float(o.row) - float(tg.row)) <= 0.45:
					ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
					emit(b, "pierce", u, o)
	for e in fx(u, "blast"):
		if count(u, e.src + ":blast", int(e.every)):
			for o in b.enemies:
				if o.alive and b.dist(o, tg) <= float(e.radius) + EPS:
					ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
			emit(b, "blast", u, tg)
	for e in fx(u, "stun_on_hit"):
		if proc(u, e.src + ":stun", eff_rate(u, e)):
			tg.stun_t = maxf(tg.stun_t, float(e.boss_dur) if tg.boss else float(e.dur))
			emit(b, "stun_on_hit", u, tg)
	for e in fx(u, "on_hit_heal"):
		var amt := minf(float(e.flat), u.max_hp - u.hp)
		if amt > 0.0:
			u.hp += amt
			emit(b, "on_hit_heal", u, u, 3.0)
```

- [ ] **Step 4: Nối vào `battle.gd`**

(a) Dưới `const VK = preload("res://scripts/data.gd")` (dòng 8) thêm:

```gdscript
const Passives = preload("res://scripts/passives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
```

(b) Dưới `var vfx: Array = []` (dòng 36) thêm:

```gdscript
var fxdup := {} # khoá vfx đã phát trong bước hiện tại (gộp hiệu ứng trùng)
var fxlast := {} # lần phát vfx gần nhất theo khoá (cho hiệu ứng có thời gian chờ)
```

(c) Trong `_init`, thay khối `units.append({ ... })` (dòng 52–59) bằng:

```gdscript
		var f := {
			"is_unit": true, "u": u, "sect": u.sect, "el": u.el, "pos": float(u.pos), "row": float(u.row),
			"hp": mh, "max_hp": mh, "dmg": g.u_dmg(u), "range": g.u_range(u), "aspd": g.u_aspd(u),
			"cd": 0.0, "acd": 0.0, "inv_t": 0.0, "alive": true, "prev_pos": float(u.pos), "prev_row": float(u.row),
			"kt_used": false, "rev_used": false, "ult": u.realm == 2,
			"next_ult": 5.0 if u.sect == "kiem" else 3.0, "ord": ord, "hit_t": 0.0, "atk_t": 0.0,
			"act": u.realm >= 1, "act_next": float(VK.SECT[u.sect].active.first), "pm": g.pts_mult(u),
		}
		PassiveFx.setup(f, Passives.effects(u))
		units.append(f)
```

(d) Trong `step()`, thay khối đánh (từ `var in_r := in_range(u, enemies, u.range)` tới hết nhánh `if u.sect == "loi": ... slow_amt ...`, tức dòng 232–243) bằng:

```gdscript
			var in_r := in_range(u, enemies, u.range)
			if u.sect != "dan" and u.cd <= EPS and not in_r.is_empty():
				var s0: Array = PassiveFx.strike(self, u, in_r[0], u.dmg)
				ev.append([u, in_r[0], s0[0]])
				u.cd = 1.0 / (u.aspd * (1.0 + float(u.aura_aspd)))
				u.atk_t = 0.28
				add_vfx(u.sect, u.pos, in_r[0].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[0].row)
				if s0[1]:
					PassiveFx.emit(self, "crit", u, in_r[0])
				if u.sect == "loi":
					in_r[0].slow_t = 1.0
					in_r[0].slow_amt = minf(float(VK.FX_CAPS.slow), PassiveFx.slow_amount(u) + float(m.get("loi_slow", 0.0)))
				PassiveFx.after_attack(self, u, in_r, ev)
```

Nhánh `u.act`/`u.ult` ngay dưới giữ nguyên, và **giữ nguyên** các biến `in_r` được dùng ở đó.

(e) Trong khối hồi máu, thay `for o in c.slice(0, 2 if g.has_skill(u.u, "b") else 1):` (dòng 332) bằng `for o in c.slice(0, 1):` (tạm thời: Task 7 viết lại cả khối).

(f) Ở đầu `step()`, ngay sau dòng `t = n / 10.0` (dòng 200), thêm `fxdup.clear()`.

- [ ] **Step 5: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`. Nếu một test sai số lệch nhẹ, đọc lại bảng số ở Step 1 trước khi nghi ngờ code; **không** nới dung sai để làm test qua.

- [ ] **Step 6: Chạy test cũ**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: không `FAIL`. (Test Hộ Tâm Đan "một lần hồi cho 2 người" ở Lv3 sẽ **fail** ở bước này vì khối hồi máu chưa viết lại; đó là kỳ vọng và được sửa ở Task 7. Mọi test khác phải PASS.)

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/passive_fx.gd godot/scripts/battle.gd godot/tests/passive_test.gd
git commit -m "feat(passives): passive_fx.gd — bộ tích lũy tất định, hiệu ứng khi đánh (đánh thêm, nảy, lan, bạo kích, xuyên, nổ, choáng)" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Hiệu ứng phòng thủ, đầu đợt, aura, diệt yêu

**Files:**
- Modify: `godot/scripts/passive_fx.gd` (thêm hàm)
- Modify: `godot/scripts/battle.gd` (`hit`, `step`)
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Thêm `test_fx_defense()` vào `_init` sau `test_fx_attack()` và hàm:

```gdscript
func test_fx_defense() -> void:
	print("== Phòng thủ: giáp đầu đợt (Kim Chung Tráo Lv3)")
	var a1 := arena([["the", {"the.b": 3}, 3.0, 1.0]])
	var b1 = a1[0]
	var u1 = b1.units[0]
	b1.step()
	check(is_equal_approx(u1.shield, u1.max_hp * 0.20), "Đầu đợt có giáp = 20% máu tối đa (%.1f)" % u1.shield)
	var hp0: float = u1.hp
	var sh0: float = u1.shield
	b1.hit(a1[1], u1, 10.0)
	check(is_equal_approx(u1.hp, hp0) and is_equal_approx(u1.shield, sh0 - 10.0), "Giáp hấp thụ sát thương trước máu")
	b1.hit(a1[1], u1, sh0)
	check(is_equal_approx(u1.shield, 0.0) and is_equal_approx(u1.hp, hp0 - 10.0), "Giáp hết thì phần dư trừ máu")

	print("== Phòng thủ: né (Lăng Ba Vi Bộ Lv3)")
	var a2 := arena([["kiem", {"kiem.lang_ba": 3}, 3.0, 1.0]])
	var u2 = a2[0].units[0]
	u2.hp = 1000.0
	u2.max_hp = 1000.0
	for i in 20:
		a2[0].hit(a2[1], u2, 5.0)
	check(is_equal_approx(1000.0 - u2.hp, 17.0 * 5.0), "20 đòn, né 15%: đúng 3 đòn bị né (7, 14, 20)")
	check(vfx_count(a2[0], "sk_dodge") >= 1, "Phát vfx né")

	print("== Phòng thủ: giảm sát thương khi máu thấp (Hậu Thổ Lv3 / Lv5)")
	var a3 := arena([["the", {"hanh.tho": 3}, 3.0, 1.0]])
	var u3 = a3[0].units[0]
	u3.max_hp = 100.0
	u3.hp = 100.0
	a3[0].hit(a3[1], u3, 10.0)
	check(is_equal_approx(u3.hp, 90.0), "Máu ≥ 50%: nhận đủ")
	u3.hp = 40.0
	a3[0].hit(a3[1], u3, 10.0)
	check(is_equal_approx(u3.hp, 40.0 - 8.5), "Máu < 50%: giảm 15% → 8,5")
	var a3b := arena([["the", {"hanh.tho": 5}, 3.0, 1.0]])
	var u3b = a3b[0].units[0]
	u3b.max_hp = 100.0
	u3b.hp = 40.0
	a3b[0].hit(a3b[1], u3b, 10.0)
	check(is_equal_approx(u3b.hp, 40.0 - 7.5), "Lv5: giảm 25% → 7,5")
	var a3c := arena([["dan", {"hanh.tho": 3}, 3.0, 1.0]])
	var u3c = a3c[0].units[0]
	u3c.max_hp = 100.0
	u3c.hp = 40.0
	a3c[0].hit(a3c[1], u3c, 10.0)
	check(is_equal_approx(u3c.hp, 40.0 - 8.5), "Ngũ hành hoạt động cả với Đan sư")

	print("== Phòng thủ: phản sát thương")
	var a4 := arena([["the", {"the.thiet_bo": 3}, 3.0, 1.0]])
	a4[0].hit(a4[1], a4[0].units[0], 10.0)
	check(is_equal_approx(1e9 - a4[1].hp, 2.0), "Thiết Bố Sam Lv3: phản 20% của 10 = 2")
	var a4b := arena([["loi", {"loi.ho_the": 5}, 3.0, 1.0]])
	var u4b = a4b[0].units[0]
	u4b.max_hp = 1000.0
	u4b.hp = 1000.0
	for i in 5:
		a4b[0].hit(a4b[1], u4b, 1.0)
	check(is_equal_approx(1e9 - a4b[1].hp, 16.0) and a4b[1].slow_t > 0.0, "Lôi Điện Hộ Thể Lv5: 5 lần bị đánh (40%) → giật đúng 2 lần (lần 3 và 5), mỗi lần 8 sát thương + làm chậm")

	print("== Phòng thủ: làm chậm kẻ đánh (Quý Thủy Lv3)")
	var a5 := arena([["the", {"hanh.thuy": 3}, 3.0, 1.0]])
	a5[0].hit(a5[1], a5[0].units[0], 1.0)
	check(is_equal_approx(a5[1].slow_t, 2.0) and is_equal_approx(a5[1].slow_amt, 0.20), "Kẻ đánh mình bị chậm 20% trong 2s")

	print("== Đầu đợt: buff công (Canh Kim Lv3)")
	var a6 := arena([["kiem", {"hanh.kim": 3}, 3.0, 1.0]])
	a6[0].step()
	var u6 = a6[0].units[0]
	check(is_equal_approx(u6.buff_pct, 0.25) and u6.buff_t > 5.5, "Đầu đợt: +25% trong 6s")
	check(is_equal_approx(PassiveFx.strike(a6[0], u6, a6[1], 10.0)[0], 12.5), "Sát thương ×1,25 khi còn buff")
	for i in 62:
		a6[0].step()
	check(is_equal_approx(PassiveFx.strike(a6[0], u6, a6[1], 10.0)[0], 10.0), "Hết 6s: buff mất")

	print("== Hồi dần (Bất Hoại Thể Lv3)")
	var a7 := arena([["the", {"the.a": 3}, 3.0, 1.0]])
	var u7 = a7[0].units[0]
	u7.hp = u7.max_hp - 50.0
	var before: float = u7.hp
	for i in 10:
		a7[0].step()
	check(absf((u7.hp - before) - u7.max_hp * 0.01) < 0.01, "Hồi 1% máu tối đa mỗi giây")

	print("== Aura")
	var a8 := arena([["loi", {"loi.dan_loi": 3}, 3.0, 0.0], ["loi", {}, 3.0, 1.0], ["loi", {}, 5.0, 1.0], ["kiem", {}, 3.0, 0.5]])
	a8[0].step()
	var us = a8[0].units
	check(is_equal_approx(us[0].aura_aspd, 0.10) and is_equal_approx(us[1].aura_aspd, 0.10), "Dẫn Lôi: đồng môn trong 2 ô (kể cả chính mình) +10% tốc đánh")
	check(is_equal_approx(us[2].aura_aspd, 0.0), "Đồng môn ngoài 2 ô không nhận")
	check(is_equal_approx(us[3].aura_aspd, 0.0), "Khác môn không nhận aura của Dẫn Lôi")
	var a9 := arena([["dan", {"hanh.hoa": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0], ["kiem", {}, 5.0, 1.0]])
	a9[0].step()
	var us9 = a9[0].units
	check(is_equal_approx(us9[1].aura_pow, 0.10) and is_equal_approx(us9[0].aura_pow, 0.10), "Ly Hỏa: đồng đội trong 1,5 ô +10% công và hồi máu (mọi môn)")
	check(is_equal_approx(us9[2].aura_pow, 0.0), "Ngoài 1,5 ô không nhận")
	check(is_equal_approx(PassiveFx.power(us9[1]), 1.10), "power() cộng aura")

	print("== Giáp cả đội mỗi 5s (Bách Thảo Quyết Lv3)")
	var a10 := arena([["dan", {"dan.bach_thao": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	for i in 49:
		a10[0].step()
	check(is_equal_approx(a10[0].units[1].shield, 0.0), "Trước 5s: chưa có giáp")
	a10[0].step()
	a10[0].step()
	check(is_equal_approx(a10[0].units[1].shield, 10.0) and is_equal_approx(a10[0].units[0].shield, 10.0), "Giây 5: cả đội trong tầm được 10 giáp")

	print("== Diệt yêu hồi máu (Ất Mộc Trường Sinh Lv3)")
	var a11 := arena([["the", {"hanh.moc": 3}, 3.0, 1.0]])
	var u11 = a11[0].units[0]
	u11.hp = u11.max_hp - 50.0
	var h11: float = u11.hp
	PassiveFx.on_kill(a11[0])
	check(is_equal_approx(u11.hp, h11 + u11.max_hp * 0.05), "Mỗi yêu bị diệt: hồi 5% máu tối đa")
	var a12 := arena([["the", {"hanh.moc": 3}, 3.0, 1.0]])
	var u12 = a12[0].units[0]
	a12[1].hp = 1.0
	u12.hp = u12.max_hp - 50.0
	var h12: float = u12.hp
	a12[0].step()
	check(not a12[1].alive and is_equal_approx(u12.hp, h12 + u12.max_hp * 0.05), "Trong trận: diệt yêu thật cũng hồi máu")
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: lỗi `Nonexistent function 'on_kill'` hoặc FAIL ở các test giáp/né.

- [ ] **Step 3: Thêm vào `passive_fx.gd`** (nối thêm cuối file)

```gdscript


## Sát thương unit tgt nhận từ src: né → 0; giảm theo máu thấp / buff Thanh Tâm Chú (tổng giảm ≤ FX_CAPS.dr);
## rồi giáp hấp thụ trước máu. Trả sát thương còn trừ vào máu.
static func incoming(b, src, tgt, d: float) -> float:
	for e in fx(tgt, "dodge"):
		if proc(tgt, e.src + ":dodge", eff_rate(tgt, e)):
			b.add_fx(tgt.pos, "né", C_YEL, 0.0, false, true, tgt.row)
			emit(b, "dodge", tgt, tgt, 1.0)
			return 0.0
	var dr := 0.0
	for e in fx(tgt, "low_hp_dr"):
		if tgt.hp < tgt.max_hp * float(e.threshold):
			dr += float(e.pct)
	if float(tgt.get("dr_t", 0.0)) > 0.0:
		dr += float(tgt.get("dr_pct", 0.0))
	if dr > 0.0:
		d *= 1.0 - minf(dr, float(VK.FX_CAPS.dr))
	var sh: float = float(tgt.get("shield", 0.0))
	if sh > 0.0 and d > 0.0:
		var ab := minf(sh, d)
		tgt["shield"] = sh - ab
		d -= ab
		emit(b, "shield_start", tgt, tgt, 1.0)
	return d


## Sau khi unit tgt nhận d sát thương từ src (kẻ địch): phản sát thương, làm chậm kẻ đánh.
static func on_hit_taken(b, src, tgt, d: float) -> void:
	if src.get("is_unit", true) or not src.has("hp"):
		return
	for e in fx(tgt, "thorns"):
		if proc(tgt, e.src + ":thorns", float(e.get("rate", 1.0))):
			var dmg: float = float(e.pct) * d if e.has("pct") else float(e.flat)
			src.hp -= dmg
			b.add_fx(src.pos, str(snappedf(dmg, 0.1)), C_GOOD, 0.0, false, false, src.row)
			if e.has("slow"):
				src.slow_t = maxf(src.slow_t, float(e.get("dur", 1.0)))
				src.slow_amt = maxf(src.slow_amt, float(e.slow))
			emit(b, "thorns", tgt, src, 0.5)
	for e in fx(tgt, "hit_slow_attacker"):
		src.slow_t = maxf(src.slow_t, float(e.dur))
		src.slow_amt = maxf(src.slow_amt, float(e.amt))
		emit(b, "hit_slow_attacker", tgt, src, 1.0)


## Đầu đợt (bước đầu tiên): giáp đầu đợt, buff công/hồi máu.
static func wave_start(b) -> void:
	for u in b.units:
		for e in fx(u, "shield_start"):
			u.shield += u.max_hp * float(e.pct)
			emit(b, "shield_start", u, u)
		for e in fx(u, "wave_buff"):
			u.buff_pct = maxf(float(u.buff_pct), float(e.pct))
			u.buff_t = maxf(float(u.buff_t), float(e.dur))
			emit(b, "wave_buff", u, u)


## Mỗi bước (dt giây): hạn buff/giảm sát thương, hồi dần, aura, giáp cả đội theo nhịp.
static func tick(b, dt: float) -> void:
	var alive: Array = b.units.filter(func(o): return o.alive)
	for u in alive:
		u.buff_t = maxf(0.0, u.buff_t - dt)
		u.dr_t = maxf(0.0, u.dr_t - dt)
		for e in fx(u, "regen"):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(e.pct) * dt)
			emit(b, "regen", u, u, 4.0)
		if u.hot_t > 0.0:
			u.hot_t = maxf(0.0, u.hot_t - dt)
			u.hp = minf(u.max_hp, u.hp + float(u.hot) * dt)
	# aura: mỗi đồng đội nhận nguồn mạnh nhất cùng kiểu (kể cả từ chính mình)
	for u in alive:
		u.aura_aspd = 0.0
		u.aura_pow = 0.0
	for s in alive:
		for e in fx(s, "aura_aspd"):
			for o in alive:
				if o.sect == s.sect and b.dist(s, o) <= float(e.radius) + EPS:
					o.aura_aspd = maxf(float(o.aura_aspd), float(e.pct))
			emit(b, "aura_aspd", s, s, 3.0)
		for e in fx(s, "aura_power"):
			for o in alive:
				if b.dist(s, o) <= float(e.radius) + EPS:
					o.aura_pow = maxf(float(o.aura_pow), float(e.pct))
			emit(b, "aura_power", s, s, 3.0)
		for e in fx(s, "team_shield_pulse"):
			if b.t >= float(s.pulse_next) - EPS:
				s.pulse_next += float(e.every)
				for o in alive:
					if b.dist(s, o) <= float(s.range) + EPS:
						o.shield += float(e.amt) * float(s.pm)
						emit(b, "team_shield_pulse", s, o, 1.0)


## Mỗi khi một yêu bị diệt: đệ tử còn sống có Ất Mộc hồi máu.
static func on_kill(b) -> void:
	for u in b.units:
		if not u.alive:
			continue
		for e in fx(u, "on_kill_heal"):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(e.pct))
			emit(b, "on_kill_heal", u, u, 1.0)
```

- [ ] **Step 4: Nối vào `battle.gd`**

(a) Trong `hit()`, thay nhánh đệ tử nhận đòn:

```gdscript
		if tgt.is_unit:
			if tgt.inv_t > 0.0:
				add_fx(tgt.pos, "miễn", C_YEL, 0.0, false, true, tgt.row)
				return
			tgt.hp -= d
			if tgt.hp <= 0.0 and tgt.ult and tgt.sect == "the" and not tgt.kt_used:
				tgt.hp = 1.0
				tgt.inv_t = 2.0
				tgt.kt_used = true
				add_fx(tgt.pos, "Kim Thân!", C_YEL, -18.0, true, true, tgt.row)
```
bằng:
```gdscript
		if tgt.is_unit:
			if tgt.inv_t > 0.0:
				add_fx(tgt.pos, "miễn", C_YEL, 0.0, false, true, tgt.row)
				return
			d = PassiveFx.incoming(self, src, tgt, d) # né, giảm sát thương, giáp
			if d <= 0.0:
				return
			tgt.hp -= d
			if tgt.hp <= 0.0 and tgt.ult and tgt.sect == "the" and not tgt.kt_used:
				tgt.hp = 1.0
				tgt.inv_t = 2.0
				tgt.kt_used = true
				add_fx(tgt.pos, "Kim Thân!", C_YEL, -18.0, true, true, tgt.row)
			PassiveFx.on_hit_taken(self, src, tgt, d)
```

(b) Trong `step()`, ngay sau vòng
```gdscript
	for e in alive_e:
		e.slow_t = maxf(0.0, e.slow_t - DT)
		e.stun_t = maxf(0.0, e.stun_t - DT)
```
(dòng 208–210), thêm:

```gdscript
	if n == 0:
		PassiveFx.wave_start(self)
	PassiveFx.tick(self, DT)
```

(c) Trong vòng `for e in alive_e:` kiểm tra yêu chết (dòng ~286–292, đoạn `if e.alive and e.hp <= 0.0: ... killed.append(e) ...`), ngay sau dòng `note("Diệt %s%s." ...)` thêm `PassiveFx.on_kill(self)` (cùng mức thụt lề với `note`).

Lưu ý: yêu chết do phản sát thương (`src.hp -= dmg` trong `on_hit_taken`) cũng đi qua vòng kiểm tra này nên được tính là bị diệt.

- [ ] **Step 5: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`.

- [ ] **Step 6: Chạy test cũ**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: không `FAIL` ngoài test Hộ Tâm Đan Lv3 (sửa ở Task 7). Đặc biệt các test "Chỉ còn máu" (`not has("sh")`, nhận đủ sát thương với Kim Chung Tráo Lv1) phải PASS.

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/passive_fx.gd godot/scripts/battle.gd godot/tests/passive_test.gd
git commit -m "feat(passives): hiệu ứng phòng thủ, đầu đợt, aura, hồi dần, diệt yêu hồi máu" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Hồi máu của Đan sư (ưu tiên tỉ lệ máu thấp, số người, bạo kích, nhịp, hồi dần, giảm sát thương)

**Files:**
- Modify: `godot/scripts/passive_fx.gd` (thêm `heal_speed`, `heal_round`)
- Modify: `godot/scripts/battle.gd` (khối hồi máu)
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Thêm `test_fx_heal()` vào `_init` sau `test_fx_defense()` và hàm. Bố cục: Đan sư ở (3,1), ba Kiếm tu đứng quanh (không kĩ năng), yêu đứng im ở (3,5; 1).

```gdscript
## Đan sư + 3 Kiếm tu không kĩ năng; tất cả bị thương nhưng còn đủ máu để thấy hồi.
func heal_arena(dan_skills: Dictionary) -> Array:
	var a := arena([["dan", dan_skills, 3.0, 1.0], ["kiem", {}, 2.5, 0.0], ["kiem", {}, 3.5, 0.0], ["kiem", {}, 2.5, 2.0]])
	return a


func test_fx_heal() -> void:
	print("== Hồi máu: ưu tiên tỉ lệ máu thấp nhất")
	var a1 := heal_arena({"dan.a": 1})
	var us = a1[0].units
	us[1].max_hp = 100.0
	us[1].hp = 50.0
	us[2].max_hp = 100.0
	us[2].hp = 30.0
	us[3].max_hp = 100.0
	us[3].hp = 90.0
	a1[0].step()
	check(us[2].hp > 30.0 and us[1].hp == 50.0 and us[3].hp == 90.0, "Hồi 1 người: người có tỉ lệ máu thấp nhất (30%)")
	var a1b := heal_arena({"dan.a": 1})
	var ub = a1b[0].units
	ub[1].max_hp = 1000.0
	ub[1].hp = 500.0 # mất 500 nhưng tỉ lệ 50%
	ub[2].max_hp = 20.0
	ub[2].hp = 8.0 # chỉ mất 12 nhưng tỉ lệ 40%
	ub[3].max_hp = 100.0
	ub[3].hp = 100.0
	a1b[0].step()
	check(ub[2].hp > 8.0 and ub[1].hp == 500.0, "Xếp theo tỉ lệ, không theo số máu thiếu tuyệt đối")

	print("== Hồi máu: số người mỗi nhịp (Hộ Tâm Đan)")
	for pair in [[1, 1], [2, 1], [3, 2], [4, 2], [5, 3]]:
		var ah := heal_arena({"dan.a": 1, "dan.b": pair[0]})
		for x in ah[0].units:
			if x.sect != "dan":
				x.max_hp = 100.0
				x.hp = 50.0
		ah[0].step()
		var healed := 0
		for x in ah[0].units:
			if x.sect != "dan" and x.hp > 50.01:
				healed += 1
		check(healed == pair[1], "Hộ Tâm Đan Lv%d: hồi %d người" % [pair[0], pair[1]])
	var ah2 := heal_arena({"dan.b": 3})
	var ord_hp := [60.0, 20.0, 40.0]
	for i in 3:
		ah2[0].units[i + 1].max_hp = 100.0
		ah2[0].units[i + 1].hp = ord_hp[i]
	ah2[0].step()
	check(ah2[0].units[2].hp > 20.0 and ah2[0].units[3].hp > 40.0 and ah2[0].units[1].hp == 60.0, "2 người: lấy lần lượt từ tỉ lệ thấp lên (20%, 40%), bỏ 60%")

	print("== Hồi máu: bạo kích (Diệu Thủ Hồi Xuân Lv5)")
	var ac := heal_arena({"dan.dieu_thu": 5})
	var tg = ac[0].units[1]
	tg.max_hp = 1000.0
	tg.hp = 1.0
	var prev: float = tg.hp
	var deltas := []
	for i in 21:
		ac[0].step()
		if tg.hp > prev + 0.001:
			deltas.append(tg.hp - prev)
			prev = tg.hp
	check(deltas.size() == 3 and is_equal_approx(deltas[0], 26.0) and is_equal_approx(deltas[1], 26.0) and is_equal_approx(deltas[2], 52.0), "Nhịp hồi 1, 2 bình thường (26), nhịp 3 bạo kích ×2 (52): %s" % str(deltas))

	print("== Hồi máu: nhịp nhanh hơn (Hồi Xuân Đan Lv5)")
	var af := heal_arena({"dan.a": 5})
	var tf = af[0].units[1]
	tf.max_hp = 10000.0
	tf.hp = 1.0
	var n_heals := 0
	var pf: float = tf.hp
	for i in 100:
		af[0].step()
		if tf.hp > pf + 0.001:
			n_heals += 1
		pf = tf.hp
	check(n_heals >= 12 and n_heals <= 14, "Nhịp +30%%: ~13 lần hồi trong 10s (thực tế %d)" % n_heals)

	print("== Hồi máu: hồi dần và giảm sát thương (Bồ Đề / Thanh Tâm)")
	var ahot := heal_arena({"dan.bo_de": 3})
	var th = ahot[0].units[1]
	th.max_hp = 1000.0
	th.hp = 100.0
	ahot[0].step()
	check(is_equal_approx(th.hot, 2.0) and is_equal_approx(th.hot_t, 3.0), "Người được hồi có hồi dần +2/giây trong 3s")
	var adr := heal_arena({"dan.thanh_tam": 3})
	var td = adr[0].units[1]
	td.max_hp = 1000.0
	td.hp = 100.0
	adr[0].step()
	var hp_before: float = td.hp
	adr[0].hit(adr[1], td, 10.0)
	check(is_equal_approx(hp_before - td.hp, 8.5), "Người được hồi giảm 15% sát thương nhận: 10 → 8,5")
	td.hp = td.max_hp # đầy máu: Đan sư không hồi nữa nên buff không được làm mới
	for i in 32:
		adr[0].step()
	adr[0].hit(adr[1], td, 10.0)
	check(is_equal_approx(td.max_hp - td.hp, 10.0), "Hết 3s: buff giảm sát thương mất, nhận đủ 10")
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: FAIL ở "Hồi máu" (battle vẫn dùng cách xếp cũ, chỉ hồi 1 người).

- [ ] **Step 3: Thêm vào `passive_fx.gd`**

```gdscript


## Tổng % nhịp hồi nhanh hơn của Đan sư u.
static func heal_speed(u) -> float:
	var s := 0.0
	for e in fx(u, "heal_speed"):
		s += float(e.pct)
	return s


## Một nhịp hồi của Đan sư u lên danh sách c (đã xếp: tỉ lệ máu thấp nhất trước). Số người = Hộ Tâm Đan (mặc định 1).
static func heal_round(b, u, c: Array, low_mul: float) -> void:
	var n := 1
	for e in fx(u, "heal_targets"):
		n = maxi(n, int(e.n))
	for o in c.slice(0, n):
		var base: float = b.g.u_heal(u.u) * power(u)
		if o.hp < o.max_hp * 0.3:
			base *= low_mul
		for e in fx(u, "heal_crit"):
			if proc(u, e.src + ":hcrit", eff_rate(u, e)):
				base *= float(e.mult)
				b.add_fx(o.pos, "Bạo!", C_YEL, -20.0, true, true, o.row)
				emit(b, "heal_crit", u, o, 1.0)
				break
		var amt: float = minf(base, o.max_hp - o.hp)
		o.hp += amt
		b.add_vfx("heal", u.pos, o.pos, Color(0.5, 0.95, 0.75), 0.45, u.row, o.row)
		b.add_fx(o.pos, "+%d" % roundi(amt), C_BLUE, -12.0, false, true, o.row)
		for e in fx(u, "heal_hot"):
			o.hot = maxf(float(o.hot), float(e.per_sec))
			o.hot_t = maxf(float(o.hot_t), float(e.dur))
		for e in fx(u, "heal_dr"):
			o.dr_pct = maxf(float(o.dr_pct), float(e.pct))
			o.dr_t = maxf(float(o.dr_t), float(e.dur))
	if n > 1 and not c.is_empty():
		emit(b, "heal_targets", u, c[0], 1.0)
```

- [ ] **Step 4: Viết lại khối hồi máu trong `battle.gd`**

Thay toàn bộ khối từ dòng `# hồi máu` đến hết `u.atk_t = 0.28` của nó (dòng ~315–340, gồm `var low_mul`, vòng `for u in alive_u:` và bên trong) bằng:

```gdscript
	# hồi máu: ưu tiên người có tỉ lệ máu thấp nhất (hoà: thứ tự tạo)
	var low_mul: float = float(m.get("low_hp_heal_mult", 1.0))
	for u in alive_u:
		if u.sect != "dan":
			continue
		u.cd = maxf(0.0, u.cd - DT)
		if u.cd > EPS:
			continue
		var c := units.filter(func(o): return o != u and o.alive and dist(u, o) <= u.range + EPS and o.max_hp - o.hp > EPS)
		if c.is_empty():
			continue
		c.sort_custom(func(a, b):
			var ra: float = a.hp / a.max_hp
			var rb: float = b.hp / b.max_hp
			return ra < rb if absf(ra - rb) > EPS else a.ord < b.ord)
		PassiveFx.heal_round(self, u, c, low_mul)
		u.cd = 1.0 / (u.aspd * (1.0 + PassiveFx.heal_speed(u) + float(u.aura_aspd)))
		u.atk_t = 0.28
```

- [ ] **Step 5: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`.

- [ ] **Step 6: Chạy test cũ — phải xanh hoàn toàn**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: không còn `FAIL` nào (test Hộ Tâm Đan Lv3 hồi 2 người nay PASS).

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/passive_fx.gd godot/scripts/battle.gd godot/tests/passive_test.gd
git commit -m "feat(passives): hồi máu theo tỉ lệ máu thấp nhất, Hộ Tâm Đan 2-3 người, bạo kích, nhịp nhanh, hồi dần, giảm sát thương" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

# Giai đoạn 3 — Giao diện

### Task 8: Tab Kĩ năng và danh sách kết quả

**Files:**
- Modify: `godot/scripts/main.gd` (preload dòng 4–10; `_tab_skill` dòng 971–995)
- Modify: `godot/tests/passive_test.gd` (không cần test mới cho giao diện thuần; kiểm tra bằng grep + chạy ui_test)

- [ ] **Step 1: Thêm preload**

Trong `main.gd`, dưới dòng `const PlayUI = preload("res://scripts/play_ui.gd")` (dòng 10) thêm:

```gdscript
const Passives = preload("res://scripts/passives.gd")
```

- [ ] **Step 2: Viết lại `_tab_skill`**

Thay thân hàm từ dòng `# chỉ bị động đã có: môn mình trước…` đến hết hàm (dòng 978–995) bằng:

```gdscript
	# chỉ bị động đã có: bị động có hiệu ứng (cùng môn / ngũ hành) trước, rồi bị động khác môn (bản chung: chỉ cộng chỉ số)
	var order: Array = VK.PASSIVES.keys()
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y):
		var ox: bool = Passives.effect_active(u, x)
		var oy: bool = Passives.effect_active(u, y)
		return ox if ox != oy else order.find(x) < order.find(y))
	for id in ids:
		var lvl: int = mini(VK.MAX_LV, int(u.skills[id]))
		var active: bool = Passives.effect_active(u, id)
		var extra := "" if active else " (bản chung, chỉ cộng chỉ số)"
		var marks := ""
		if active:
			marks = " · Lv3 %s · Lv5 %s" % ["✓" if lvl >= 3 else "—", "✓" if lvl >= 5 else "—"]
		_skill_line(body, "[color=#f0c96a]◆[/color] [b]%s Lv%d/%d[/b] [color=%s]— %s%s%s[/color]" % [Game.skill_name(id), lvl, VK.MAX_LV, MUTED, Game.passive_stat_text(id, lvl), marks, extra], Passives.tooltip(id, lvl))
```

(Giữ nguyên phần đầu hàm: `var s = VK.SECT[u.sect]`, `var a`, hai khối thần thông/chủ động.)

- [ ] **Step 3: Cập nhật màn kết quả**

Ở khối "Đội hình cuối" (dòng ~1215–1218), thay
```gdscript
			sk_list.append("%s Lv%d" % [Game.skill_name(sk), int(u.skills[sk])])
```
(không đổi nội dung nhưng giữ cho chắc) — dòng này đã dùng `Game.skill_name` nên **không cần sửa**. Chỉ kiểm tra bằng:

Run: `grep -n "PASSIVE_STATS\|PASSIVE_SPECIAL\|DAN_HEAL_PER_LV\|has_skill\|\.skills\[id\.get_slice" godot/scripts/*.gd`
Expected: không còn dòng nào.

- [ ] **Step 4: Chạy các test headless**

Run:
```bash
"$GODOT" --headless --path godot -s res://tests/passive_test.gd
"$GODOT" --headless --path godot -s res://tests/sim_test.gd
"$GODOT" --headless --path godot -s res://tests/ui_test.gd
```
Expected: không `FAIL`.

- [ ] **Step 5: Kiểm tra bằng mắt**

Chạy game (`"$GODOT" --path godot`), khai quẻ lấy đệ tử, bấm đệ tử, mở tab **Kĩ năng**: mỗi bị động hiện `Lv x/5`, chỉ số, trạng thái mốc `Lv3 ✓/— · Lv5 ✓/—`; rê chuột ra tooltip có dòng "Lv3 (chưa mở): …". Hợp thành khác môn: dòng ghi "(bản chung, chỉ cộng chỉ số)". Ghi lại nếu chữ bị cắt quá nhiều.

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/main.gd
git commit -m "feat(passives): tab Kĩ năng hiện cấp x/5, mốc Lv3/Lv5 và tooltip hiệu ứng" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 9: Bảng chọn Trúc Cơ trong giao diện

**Files:**
- Modify: `godot/scripts/main.gd` (`start_battle` dòng 1034–1042; `_render_overlay` dòng 1275–1292; `_on_merge` dòng 1517–1532)

- [ ] **Step 1: Chặn bắt đầu đợt khi còn lựa chọn**

Trong `start_battle`, thay điều kiện đầu hàm:
```gdscript
	if G == null or G.phase != "prep" or rolling:
		return
```
bằng:
```gdscript
	if G == null or G.phase != "prep" or rolling or not G.pending_choice_ids().is_empty():
		return
```

- [ ] **Step 2: Thêm nhánh bảng chọn vào `_render_overlay`**

Thay `_render_overlay` (dòng 1275–1292) bằng:

```gdscript
func _render_overlay() -> void:
	clear(modal_box)
	if screen == "play" and G != null and G.phase == "relic":
		overlay.visible = true
		modal_box.add_child(heading("Chọn trận pháp / pháp bảo", 18))
		for r in VK.RELICS:
			if G.relics.has(r):
				continue
			var rid: String = r
			var b := btn("%s — %s" % [VK.RELICS[r][0], VK.RELICS[r][1]], func():
				G.pick_relic(rid)
				render_play()
				_render_overlay())
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 44
			modal_box.add_child(b)
	elif screen == "play" and G != null and G.phase == "prep" and bview.battle == null and not G.pending_choice_ids().is_empty():
		var uid: int = G.pending_choice_ids()[0]
		var u = G.get_unit(uid)
		overlay.visible = true
		modal_box.add_child(heading("%s %s đột phá Trúc Cơ: chọn 1 bị động" % [VK.SECT[u.sect].name, u.el], 18))
		for sid in u.choice:
			var skill_id: String = sid
			var p: Dictionary = VK.PASSIVES[skill_id]
			var tag := "Ngũ hành " + p.element if p.tier == "truc_co_hanh" else "Môn " + VK.SECT[u.sect].short
			var parts := []
			for e in p.fx3:
				parts.append(Passives.fx_text(e))
			var fx5 := []
			for e in p.fx5:
				fx5.append(Passives.fx_text(e))
			var b := btn("%s  [%s]\n%s mỗi cấp\nLv3: %s\nLv5: %s" % [p.name, tag, Passives.stat_text(skill_id, 1), "; ".join(parts), "; ".join(fx5)], func():
				G.choose_passive(uid, skill_id)
				sfx.play("unlock")
				render_play()
				_render_overlay())
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 96
			modal_box.add_child(b)
	else:
		overlay.visible = false
```

- [ ] **Step 3: Mở bảng chọn sau khi hợp thành**

Trong `_on_merge`, ngay sau dòng `render_play()` (dòng 1525) thêm `_render_overlay()`:

```gdscript
	G.merge(target_id, donor_id)
	render_play()
	_render_overlay() # đột phá Trúc Cơ: mở bảng chọn bị động
```

- [ ] **Step 4: Kiểm tra bằng mắt**

Chạy game; chơi cho tới khi hợp thành đủ để một đệ tử lên Trúc Cơ (có thể tạm đặt `Game.TRUC_CO_PTS := 2` khi thử, nhớ trả về 6). Kỳ vọng: hộp thoại 3 thẻ hiện ngay sau lần hợp thành đột phá, bấm một thẻ thì đóng và skill xuất hiện ở tab Kĩ năng ở Lv1; nút bắt đầu đợt không chạy khi hộp thoại còn mở (hộp thoại che toàn màn hình). Ghi lại lỗi bố cục nếu có.

- [ ] **Step 5: Chạy test headless**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd` và `ui_test.gd`
Expected: không `FAIL`.

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/main.gd
git commit -m "feat(passives): hộp thoại chọn bị động Trúc Cơ (1 trong 3), chặn bắt đầu đợt khi còn lựa chọn" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

# Giai đoạn 4 — Hình ảnh pixelfx, cân bằng, tài liệu

### Task 10: Công cụ xuất sprite sheet pixelfx

**Files:**
- Create: `tools/fx_palettes.mjs`
- Create: `tools/skill_fx_config.json`
- Create: `tools/export_skill_fx.mjs`
- Modify: `tools/export_summon_fx.mjs` (dùng chung bảng màu)
- Create (sinh ra): `godot/assets/fx/skill_<kind>_<hành>.png/.json` (80 cặp), cập nhật `godot/assets/fx/LICENSE-pixelfx.txt`

- [ ] **Step 1: Tách bảng màu dùng chung**

Tạo `tools/fx_palettes.mjs`:

```js
// Dải màu tối → sáng (8 màu như PAL.arcane gốc của pixelfx), theo màu linh căn trong data.gd (EL_COLOR).
export const PAL = {
  kim: ["#1a1206", "#3a2a0c", "#6a4c12", "#a8781e", "#d9a23c", "#ffd77a", "#fff4c8", "#ffffff"],
  moc: ["#06140a", "#0c2e16", "#175a2a", "#2a8a48", "#3fa772", "#8fe0a8", "#d8ffe4", "#ffffff"],
  thuy: ["#06101e", "#0c2240", "#164a80", "#2a72c0", "#4aa3e8", "#8fd0ff", "#d8f0ff", "#ffffff"],
  hoa: ["#1e0606", "#40100c", "#7a1a10", "#c0381a", "#e8574a", "#ff9a6a", "#ffe0c8", "#ffffff"],
  tho: ["#140c06", "#2e1c0c", "#5a3818", "#8a5a2a", "#c08a52", "#e8c08a", "#fff0d8", "#ffffff"],
};
```

Trong `tools/export_summon_fx.mjs`: xoá khối `const PAL = {...}` (dòng 18–25 cùng dòng chú thích phía trên nó) và thêm dòng import cạnh các import khác:

```js
import { PAL } from "./fx_palettes.mjs";
```

Kiểm tra không hỏng: Run `node tools/export_summon_fx.mjs D:/pixelfx` — Expected: in `ok → …godot/assets/fx/` và 5 file `summon_*.png/.json` không đổi nội dung (`git status godot/assets/fx` không hiện thay đổi; nếu hiện thay đổi nhị phân do tool sinh khác nhau từng lần thì `git checkout -- godot/assets/fx/summon_*` để giữ bản cũ).

- [ ] **Step 2: Tạo bảng cấu hình effect**

`tools/skill_fx_config.json` (khoá = kind bỏ tiền tố `sk_`, giá trị = id effect pixelfx):

```json
{
  "double_slash": "melee/double-slash",
  "chain_bolt": "lightning/chain-lightning",
  "crit_hit": "impacts/crit-hit",
  "pierce": "melee/thrust",
  "thunder_blast": "lightning/thunderclap",
  "stun": "status/stunned",
  "slow": "status/slowed",
  "thorns": "nature/thorns",
  "shield": "impacts/shield-block",
  "guard": "holy/divine-shield",
  "dodge": "status/haste",
  "heal_pop": "holy/heal",
  "bloom": "nature/healing-bloom",
  "heal_ring": "holy/heal-aoe",
  "aura": "holy/blessing",
  "exec_spark": "impacts/hit-spark"
}
```

- [ ] **Step 3: Tạo công cụ xuất**

`tools/export_skill_fx.mjs`:

```js
// Xuất hiệu ứng bị động (pixelfx, MIT) thành sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_skill_fx.mjs <thư mục repo pixelfx>
// Kết quả: godot/assets/fx/skill_<kind>_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";
import { PAL } from "./fx_palettes.mjs";

const pfx = process.argv[2] ? resolve(process.argv[2]) : "";
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_skill_fx.mjs <pixelfx repo dir>");
  process.exit(1);
}
const out = fileURLToPath(new URL("../godot/assets/fx/", import.meta.url));
const cfg = JSON.parse(readFileSync(fileURLToPath(new URL("./skill_fx_config.json", import.meta.url)), "utf8"));
mkdirSync(out, { recursive: true });

for (const [kind, id] of Object.entries(cfg)) {
  const name = id.split("/")[1];
  for (const [key, palette] of Object.entries(PAL)) {
    const tmp = mkdtempSync(join(tmpdir(), "pfx-"));
    try {
      execFileSync(process.execPath, [
        join(pfx, "tools", "render.mjs"), id,
        "--sheet", "--no-actor", "--out", tmp, "--opts", JSON.stringify({ palette }),
      ], { cwd: pfx, stdio: "inherit" });
      const dir = join(tmp, id.split("/")[0], name);
      copyFileSync(join(dir, `${name}.png`), join(out, `skill_${kind}_${key}.png`));
      copyFileSync(join(dir, `${name}.json`), join(out, `skill_${kind}_${key}.json`));
    } finally {
      rmSync(tmp, { recursive: true, force: true });
    }
  }
}

// Giấy phép MIT + ghi công; liệt kê effect đã dùng (giữ nguyên phần của hiệu ứng triệu hồi).
const used = Object.values(cfg).join(", ");
const lic = readFileSync(join(pfx, "LICENSE"), "utf8") + "\n\n" + readFileSync(join(pfx, "NOTICE.md"), "utf8");
writeFileSync(join(out, "LICENSE-pixelfx.txt"),
  "Hiệu ứng trong thư mục này xuất từ pixelfx (https://github.com/patch-gg/pixelfx), tô lại màu theo linh căn.\n" +
  "- summon_*: arcane/magic-circle-cast\n- skill_*: " + used + "\n\n" + lic);
console.log("ok →", out);
```

- [ ] **Step 4: Chạy công cụ**

Run: `node tools/export_skill_fx.mjs D:/pixelfx`
Expected: kết thúc bằng `ok → …/godot/assets/fx/`; `ls godot/assets/fx | grep -c "^skill_.*\.png$"` in `80`; mỗi kind có 5 file `.png` và 5 `.json`. Nếu một effect báo lỗi (vd. thiếu tuỳ chọn `--no-actor` cho effect không có nhân vật), đọc thông báo lỗi của `render.mjs`: bỏ `--no-actor` cho riêng effect đó (thêm trường tuỳ chọn `"actor": true` vào config và xử lý trong script) thay vì bỏ effect.

- [ ] **Step 5: Xem thử vài sheet bằng mắt**

Dùng công cụ Read mở `godot/assets/fx/skill_double_slash_hoa.png`, `skill_heal_pop_moc.png`, `skill_stun_thuy.png`: xác nhận nền trong suốt, nhiều khung xếp lưới, màu đúng hành (hoa đỏ, mộc lục, thủy lam). Ghi lại effect nào trông không hợp (ví dụ phụ thuộc nhân vật) để chỉnh ở Task 11 nếu cần.

- [ ] **Step 6: Cập nhật MANIFEST**

Mở `godot/assets/MANIFEST.md`, thêm cuối file:

```markdown

## fx/skill_* — hiệu ứng bị động (pixelfx, MIT)

Sinh bởi `node tools/export_skill_fx.mjs <repo pixelfx>`; danh sách effect ở `tools/skill_fx_config.json`; mỗi kind xuất 5 màu theo linh căn (`kim`, `moc`, `thuy`, `hoa`, `tho`) thành `skill_<kind>_<hành>.png` + `.json`. Nguồn và giấy phép: `fx/LICENSE-pixelfx.txt`.

| kind | effect pixelfx | dùng cho |
|---|---|---|
| double_slash | melee/double-slash | đánh thêm 2 đòn |
| chain_bolt | lightning/chain-lightning | nảy, lan sét |
| crit_hit | impacts/crit-hit | bạo kích |
| pierce | melee/thrust | đòn xuyên |
| thunder_blast | lightning/thunderclap | sét nổ |
| stun | status/stunned | choáng |
| slow | status/slowed | làm chậm |
| thorns | nature/thorns | phản sát thương |
| shield | impacts/shield-block | giáp |
| guard | holy/divine-shield | giảm sát thương nhận |
| dodge | status/haste | né |
| heal_pop | holy/heal | hồi máu, hồi dần |
| bloom | nature/healing-bloom | hồi khi diệt yêu |
| heal_ring | holy/heal-aoe | hồi nhiều người, hồi bạo kích |
| aura | holy/blessing | aura, buff đầu đợt |
| exec_spark | impacts/hit-spark | kết liễu, thêm sát thương lên yêu yếu |
```

- [ ] **Step 7: Commit**

```bash
git add tools/fx_palettes.mjs tools/skill_fx_config.json tools/export_skill_fx.mjs tools/export_summon_fx.mjs godot/assets/fx godot/assets/MANIFEST.md
git commit -m "feat(passives): công cụ xuất hiệu ứng bị động từ pixelfx (16 effect × 5 hành)" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

(`git add godot/assets/fx` chỉ thêm thư mục đó; các file `.import` do Godot sinh ra trong thư mục này sẽ được Godot tạo khi mở project — nếu có, thêm luôn vào cùng commit.)

---

### Task 11: Lớp phát vfx và test file hình ảnh

**Files:**
- Create: `godot/scripts/skill_vfx.gd`
- Modify: `godot/scripts/battle_view.gd` (preload dòng 11; biến dòng 36; khởi tạo dòng 63–65; `start` dòng 115; `skip` dòng 124; `_process` dòng 156–159)
- Modify: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test (sẽ fail)**

Thêm `test_vfx_assets()` vào `_init` sau `test_fx_heal()` và hàm:

```gdscript
func test_vfx_assets() -> void:
	print("== Hình ảnh: mọi vfx của bị động có sprite sheet")
	var kinds := {}
	for type in VK.FX_VFX:
		kinds[VK.FX_VFX[type]] = true
	check(kinds.size() == 16, "Có 16 kind vfx khác nhau")
	for kind in kinds:
		for el in ["kim", "moc", "thuy", "hoa", "tho"]:
			var base := "res://assets/fx/skill_%s_%s" % [String(kind).trim_prefix("sk_"), el]
			check(FileAccess.file_exists(base + ".png") and FileAccess.file_exists(base + ".json"), "Có sprite sheet %s (%s)" % [kind, el])
	check(FileAccess.file_exists("res://assets/fx/LICENSE-pixelfx.txt"), "Kèm giấy phép MIT của pixelfx")
	# sự kiện vfx phát ra từ trận mang đủ thông tin cho lớp hiển thị
	var a := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	run_attacks(a[0], a[0].units[0], 5)
	var ev = a[0].vfx.filter(func(v): return v.kind == "sk_double_slash")
	check(ev.size() == 1 and ev[0].el == "Thổ" and ev[0].on_enemy == true, "vfx mang el và on_enemy")
	var a2 := arena([["the", {"the.b": 3}, 3.0, 1.0]])
	a2[0].step()
	var ev2 = a2[0].vfx.filter(func(v): return v.kind == "sk_shield")
	check(ev2.size() == 1 and ev2[0].on_enemy == false, "vfx lên chính mình: on_enemy = false")
	var SkillVfx = load("res://scripts/skill_vfx.gd")
	var sh: Dictionary = SkillVfx.sheet("sk_double_slash", "Hỏa")
	check(not sh.is_empty() and sh.frames > 1 and sh.fw > 0 and sh.tex != null, "SkillVfx.sheet đọc được sprite sheet")
	check(SkillVfx.sheet("sk_khong_ton_tai", "Hỏa").is_empty(), "Kind không có sheet → rỗng (hiển thị bỏ qua lặng lẽ)")
```

- [ ] **Step 2: Chạy test, xác nhận fail**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: FAIL/lỗi ở `SkillVfx` (chưa có `skill_vfx.gd`). Các test file sprite sheet PASS nếu Task 10 đã chạy.

- [ ] **Step 3: Tạo `godot/scripts/skill_vfx.gd`**

```gdscript
extends Control
## Lớp phát hiệu ứng bị động (pixelfx) trên sân. Chỉ là hình ảnh: nhận sự kiện vfx `sk_*` từ battle.gd,
## không đụng sim nên tất định giữ nguyên. Thiếu sprite sheet thì bỏ qua lặng lẽ.
## Sprite sheet: assets/fx/skill_<kind bỏ sk_>_<hành>.png/.json do tools/export_skill_fx.mjs sinh ra.

const MAX_ITEMS := 12 # số hiệu ứng hiện cùng lúc; vượt thì bỏ cái cũ nhất
const SPEED := 1.6 # phát nhanh hơn gốc (1 s gốc → ~0,6 s) cho kịp nhịp trận
const SCALE := 0.8 # hiệu ứng gốc 100–300 px so với đệ tử chibi trên sân
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng ux/ex/gy/sc
var items: Array = [] # {sh, t, pos, row, enemy}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của (kind, linh căn): {tex, fw, fh, cols, frames, fps, pivot}; rỗng nếu chưa xuất.
static func sheet(kind: String, el: String) -> Dictionary:
	var key := "%s_%s" % [kind.trim_prefix("sk_"), EL_KEY.get(el, "kim")]
	if _sheets.has(key):
		return _sheets[key]
	var base := "res://assets/fx/skill_%s" % key
	var info := {}
	if ResourceLoader.exists(base + ".png") and FileAccess.file_exists(base + ".json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		if typeof(j) == TYPE_DICTIONARY and j.has("meta") and j.meta.has("pixelfx"):
			var px: Dictionary = j.meta.pixelfx
			info = {
				"tex": load(base + ".png"),
				"fw": int(px.frameSize[0]), "fh": int(px.frameSize[1]),
				"cols": int(px.columns), "frames": int(px.frames), "fps": float(px.fps),
				"pivot": Vector2(float(px.pivot[0]), float(px.pivot[1])),
			}
	_sheets[key] = info
	return info


## Phát một sự kiện vfx của battle.gd (v.kind, v.el, v.to, v.tr, v.on_enemy).
func play(v: Dictionary) -> void:
	var sh := sheet(String(v.kind), String(v.get("el", "Kim")))
	if sh.is_empty():
		return
	while items.size() >= MAX_ITEMS:
		items.pop_front()
	items.append({"sh": sh, "t": 0.0, "pos": float(v.to), "row": float(v.get("tr", 1.0)), "enemy": bool(v.get("on_enemy", false))})


func clear_all() -> void:
	items.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if items.is_empty():
		return
	for it in items:
		it.t += minf(delta, 0.1)
	items = items.filter(func(it): return int(it.t * float(it.sh.fps) * SPEED) < int(it.sh.frames))
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	for it in items:
		var sh: Dictionary = it.sh
		var f: int = mini(int(it.t * float(sh.fps) * SPEED), int(sh.frames) - 1)
		@warning_ignore("integer_division")
		var src := Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
		var x: float = view.ex(it.pos) if it.enemy else view.ux(it.pos)
		var foot := Vector2(x, view.gy(it.row))
		var s: float = view.sc(it.row) * SCALE
		draw_texture_rect_region(sh.tex, Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s), src)
```

- [ ] **Step 4: Gắn vào `battle_view.gd`**

(a) Dưới `const SummonFx = preload("res://scripts/summon_fx.gd")` (dòng 11) thêm:
```gdscript
const SkillVfx = preload("res://scripts/skill_vfx.gd")
```

(b) Dưới `var summon_fx = null ...` (dòng 36) thêm:
```gdscript
var skill_vfx = null # hiệu ứng bị động (skill_vfx.gd), vẽ đè lên sân
```

(c) Dưới khối khởi tạo `summon_fx` (dòng 63–65: `summon_fx = SummonFx.new()` … `add_child(summon_fx)`) thêm:
```gdscript
	skill_vfx = SkillVfx.new()
	skill_vfx.view = self
	add_child(skill_vfx)
```

(d) Trong `start(b)` (dòng 115), sau `summon_fx.clear_all()` thêm `skill_vfx.clear_all()`. Trong `skip()` (dòng 124), sau `battle.vfx.clear()` thêm `skill_vfx.clear_all()`.

(e) Trong `_process`, ở vòng
```gdscript
		for v in battle.vfx:
			if v.new:
				v.new = false
				_vfx_sound(v)
			v.life -= vt
```
thêm vào trong nhánh `if v.new:` dòng `if String(v.kind).begins_with("sk_"): skill_vfx.play(v)` ngay sau `_vfx_sound(v)`.

- [ ] **Step 5: Chạy test, xác nhận pass**

Run: `"$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: mọi dòng `PASS`.

- [ ] **Step 6: Kiểm tra bằng mắt**

Chạy game (`"$GODOT" --path godot`), chơi một đợt với đệ tử có bị động Lv3 (tạm sửa skill đệ tử trong `tests/shot.gd` hoặc đặt cấp bằng debug), xem các hiệu ứng pixelfx phát trên sân: kích thước hợp lý so với đệ tử, đúng vị trí (trên yêu hoặc trên đệ tử), không che kín sân khi nhiều hiệu ứng, màu theo linh căn. Nếu lệch, chỉnh `SCALE` và `foot` (vd. cộng/trừ độ lệch theo `pivot`) trong `skill_vfx.gd`. Có thể chụp ảnh bằng `godot --path godot -s res://tests/shot.gd` rồi mở ảnh trong `%APPDATA%\Godot\app_userdata\Cultivation Slots\`.

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/skill_vfx.gd godot/scripts/battle_view.gd godot/tests/passive_test.gd
git commit -m "feat(passives): lớp phát hiệu ứng pixelfx cho bị động (skill_vfx.gd) và test sprite sheet" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 12: Bot cân bằng và báo cáo từng skill

**Files:**
- Modify: `godot/tests/balance.gd`

- [ ] **Step 1: Cho bot chọn skill Trúc Cơ và thu thống kê skill**

Trong `play()` (dòng 60–89 của `balance.gd`), ngay trước `var bt = G.begin_battle()` thêm:

```gdscript
		G.auto_choose_all() # bot chọn bị động Trúc Cơ theo môn đầu tiên trong bảng
```

Thêm biến cấp file dưới `const N := 300`:

```gdscript
var skill_stats := {} # id → [số ván có skill, số ván thắng] (chỉ phương án hợp thành, cây trống)
```

Trong `_init`, trong vòng `for s in range(1, N + 1):`, ngay sau dòng `var G = play(...)` thêm:

```gdscript
				if v[6] and not v[8]:
					var seen := {}
					for u in G.units:
						for id in u.skills:
							seen[id] = true
					for id in seen:
						var rec: Array = skill_stats.get(id, [0, 0])
						rec[0] += 1
						if G.result == "win":
							rec[1] += 1
						skill_stats[id] = rec
```

Trước `quit()` ở cuối `_init` thêm bản báo cáo:

```gdscript
		print("\n%-26s %8s %8s" % ["Skill (cây trống, có hợp)", "Số ván", "Thắng"])
		var rows := skill_stats.keys()
		rows.sort_custom(func(x, y): return float(skill_stats[x][1]) / skill_stats[x][0] > float(skill_stats[y][1]) / skill_stats[y][0])
		for id in rows:
			print("%-26s %8d %7.1f%%" % [id, skill_stats[id][0], 100.0 * skill_stats[id][1] / skill_stats[id][0]])
```

(Lưu ý: `skill_stats` cộng dồn qua **mọi** phương án hợp thành không phải cây đầy, tức 4 phương án trong `VARIANTS`; đây là mẫu đủ lớn cho cảnh báo skill lệch, không phải số liệu tuyệt đối.)

- [ ] **Step 2: Đo trước khi chỉnh**

Chạy lần đầu **trên bản mới**:
Run: `"$GODOT" --headless --path godot -s res://tests/balance.gd`
Expected: bảng tỉ lệ thắng 7 phương án + bảng từng skill. Ghi lại cả hai.

Để có mốc so sánh trước thay đổi, lấy tỉ lệ thắng của bản cũ: `git stash` không dùng được vì cây làm việc có nhiều thay đổi khác. Thay vào đó dùng worktree sạch ở commit trước khi bắt đầu kế hoạch này:

```bash
git worktree add ../VanKiep-baseline f6d1f6f
"$GODOT" --headless --path ../VanKiep-baseline/godot -s res://tests/balance.gd
git worktree remove ../VanKiep-baseline
```
(`f6d1f6f` là commit của spec, gần như trùng với mã nguồn trước kế hoạch này.) Ghi lại bảng baseline.

- [ ] **Step 3: Đánh giá và chỉnh số**

Mục tiêu theo `cay-ky-nang-dac-ta.md`: cây trống ~25–35% thắng, cây đầy ≤ ~70%. So bảng mới với baseline:
- Nếu tỉ lệ thắng cây trống (phương án có hợp, không "CÂY ĐẦY") lệch quá ±5 điểm phần trăm so với baseline, hoặc cây đầy vượt 70%, chỉnh **số** trong `VK.PASSIVES` (chỉ số mỗi cấp, `rate`, `dmg_pct`, `pct`…), không đổi cấu trúc. Mỗi lần chỉnh: sửa `data.gd`, chạy lại `passive_test.gd` (các test hiệu ứng dùng số cụ thể của skill nên **phải cập nhật con số kỳ vọng tương ứng**), rồi chạy lại `balance.gd`.
- Skill nào có tỉ lệ thắng lệch hẳn khỏi nhóm (cao hoặc thấp hơn trung bình trên ~10 điểm với đủ số ván) thì chỉnh riêng skill đó.
- Dừng khi hai điều kiện đầu đạt. Ghi lại bảng cuối cùng trong thông điệp commit.

- [ ] **Step 4: Chạy toàn bộ test**

Run:
```bash
"$GODOT" --headless --path godot -s res://tests/passive_test.gd
"$GODOT" --headless --path godot -s res://tests/sim_test.gd
"$GODOT" --headless --path godot -s res://tests/ui_test.gd
"$GODOT" --headless --path godot -s res://tests/audio_test.gd
```
Expected: không `FAIL`.

- [ ] **Step 5: Commit**

```bash
git add godot/tests/balance.gd godot/scripts/data.gd godot/tests/passive_test.gd
git commit -m "test(balance): bot chọn skill Trúc Cơ, báo cáo từng skill; chỉnh số theo kết quả đo" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

(Nếu không phải chỉnh số, `data.gd` và `passive_test.gd` không đổi: chỉ `git add godot/tests/balance.gd`.)

---

### Task 13: Đồng bộ tài liệu

**Files:**
- Modify: `van-kiep-dac-ta.md`
- Modify: `CLAUDE.md`
- Modify: `docs/superpowers/specs/2026-12-02-passive-skills-design.md`
- Modify (nếu cần): `cay-ky-nang-dac-ta.md`

- [ ] **Step 1: Viết lại mục bị động và Trúc Cơ trong `van-kiep-dac-ta.md`**

Thay khối từ dòng `Lên **Trúc Cơ** mở thêm hai loại kĩ năng:` (dòng 81) đến hết đoạn `Tab **Kĩ năng** của thanh đệ tử…` (dòng 113) bằng:

```markdown
Lên **Trúc Cơ** mở thêm hai loại kĩ năng:

- **Kĩ năng chủ động** (mỗi môn một chiêu, tự thi triển theo hồi chiêu, mạnh lên theo tu vi, chịu hệ số ngũ hành):

| Môn | Chủ động | Hồi chiêu (lần đầu) | Hiệu ứng |
|---|---|---|---|
| Thể tu | Kim Cương Chấn | 7s (giây 3) | 10 sát thương mọi yêu trong bán kính 1,5, choáng 0,8s (boss 0,4s) |
| Kiếm tu | Ngự Kiếm Phi Hành | 6s (giây 2) | Phi kiếm đánh yêu gần tông môn nhất trên toàn sân, 3× sát thương |
| Lôi phù sư | Lôi Võng | 7s (giây 3) | Tối đa 3 yêu trong tầm chịu 12 sát thương, chậm 50% trong 2s |
| Đan sư | Linh Đan Phổ Tế | 8s (giây 4) | Hồi 18 HP cho cả đội |

- **Một bị động mới, chọn 1 trong 3**: khi đột phá, hiện bảng gồm 2 bị động **Trúc Cơ theo môn** (rút ngẫu nhiên từ 3 skill của môn, bỏ skill đã có) và 1 bị động **Trúc Cơ theo ngũ hành** đúng linh căn của đệ tử. Skill được chọn nhận ở cấp 1. Phải chọn xong mới bắt đầu đợt kế tiếp.

**Luyện Khí chỉ có bị động**: mỗi đệ tử khi được chiêu mộ có sẵn **1 trong 3 bị động Luyện Khí** của môn ở **cấp 1** (rút ngẫu nhiên trên luồng của bàn, ngay sau linh căn; Đan sư cũng rút như các môn khác). Hợp thành nâng cấp và thừa kế bị động, nên Luyện Khí cũng có thể có nhiều bị động (và cả bị động môn khác) nếu hợp đúng người.

### Kĩ năng bị động (5 cấp)

Có **29 bị động**: 12 Luyện Khí (3 mỗi môn), 12 Trúc Cơ theo môn (3 mỗi môn), 5 Trúc Cơ theo ngũ hành. **Danh mục đầy đủ, chỉ số và hiệu ứng từng cấp:** `docs/superpowers/specs/2026-12-02-passive-skills-design.md` mục 4.

- Mỗi bị động có **cấp 1–5** (hợp thành vượt cấp 5 thì giữ 5). Mỗi cấp cộng chỉ số cho **bất kỳ ai sở hữu**, kể cả đệ tử khác môn. Có 4 loại chỉ số: **công**, **máu**, **hồi máu**, **tốc đánh %** (game không có chỉ số thủ).
- **Hiệu ứng đặc biệt mở ở Lv3 và mạnh lên ở Lv5** (Lv1, 2, 4 chỉ cộng chỉ số). Bị động theo môn chỉ có hiệu ứng khi người sở hữu **cùng môn**; bị động **ngũ hành** có hiệu ứng với mọi người sở hữu.
- **Hiệu ứng theo xác suất chạy theo bộ tích lũy tất định**, không random: mỗi cơ hội cộng tỉ lệ vào bộ tích lũy, đủ 1,0 thì kích hoạt (20% = đúng mỗi 5 lần). Cùng đội hình luôn cho cùng kết quả.
- **Trần cộng dồn** để sức mạnh không phình: tổng tốc đánh +100%, bạo kích 75%, đánh thêm 60%, choáng 50%, né 50%, giảm sát thương nhận 50%, làm chậm 90%.
- Máu tối đa = (máu môn + Σ máu bị động) × hệ số tu vi (× 1,25 ở Kết Đan). Công = (công môn + Σ công bị động) × hệ số tu vi. Tốc đánh = gốc × (1 + Σ % tốc đánh, tối đa +100%). Hồi máu của Đan sư = (6 + Σ hồi máu bị động) × hệ số tu vi.
- **Hồi máu** luôn chọn người có **tỉ lệ máu thấp nhất** trước; hồi cho nhiều người thì lấy lần lượt từ thấp lên cao.

Tab **Kĩ năng** của thanh đệ tử chỉ liệt kê kĩ năng đã có: chủ động (từ Trúc Cơ), thần thông (Kết Đan) và từng bị động kèm `Lv x/5`, chỉ số cộng, trạng thái hai mốc Lv3/Lv5; bị động môn khác ghi "(bản chung, chỉ cộng chỉ số)".
```

Cũng sửa phần hợp thành cùng/khác môn (dòng 75–76) cho khớp:

- Dòng "**Cùng môn**": giữ ý, thêm "(tối đa cấp 5)".
- Dòng "**Khác môn**": thay "bị động môn người bị hợp có cấp cao nhất (bằng cấp thì lấy bị động thứ nhất), cấp 1 nếu mới, đã có thì +1 cấp. Đây là **bản chung**: chỉ cộng công/thủ/máu, không có hiệu ứng riêng của môn kia." bằng "bị động của người bị hợp có **cấp cao nhất ở mọi tầng** (bằng cấp thì lấy skill đứng trước trong kho), cấp 1 nếu mới, đã có thì +1 cấp (tối đa 5). Bị động theo môn học qua cách này là **bản chung**: chỉ cộng chỉ số, không có hiệu ứng riêng; bị động ngũ hành thì hoạt động đầy đủ."

Rồi dọn chỗ ghi "thủ" còn sót:

Run: `grep -n "thủ" van-kiep-dac-ta.md`
Với mỗi dòng: nếu "thủ" nghĩa là chỉ số thủ (vd "Thủ = Σ thủ bị động", "+2 thủ", công thức ở mục chỉ số), xoá hoặc viết lại theo chỉ số mới; bỏ qua những chỗ "thủ" thuộc "thủ thành"/"thủ hộ" trong nghĩa thông thường.

- [ ] **Step 2: Cập nhật `CLAUDE.md`**

Trong mục **Lệnh**, thêm dòng test mới ngay dưới dòng `sim_test.gd`:

```
godot --headless --path godot -s res://tests/passive_test.gd  # bộ bị động 5 cấp: dữ liệu, bộ tích lũy, hiệu ứng trong trận, bảng chọn Trúc Cơ, sprite sheet
```

Trong mục **Công cụ asset**, thêm:

```
- `node tools/export_skill_fx.mjs <repo pixelfx>` — xuất sprite sheet hiệu ứng bị động `godot/assets/fx/skill_<kind>_<hành>.png/.json` (danh sách effect ở `tools/skill_fx_config.json`).
```

Trong mục **Kiến trúc**, sau dòng `scripts/data.gd`, thêm:

```
- `scripts/passives.gd` (truy vấn bảng `VK.PASSIVES`: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả — hàm thuần) và `scripts/passive_fx.gd` (mọi điểm móc hiệu ứng bị động trong trận; xác suất dùng bộ tích lũy tất định, `battle.gd` chỉ gọi). `scripts/skill_vfx.gd` chỉ phát hình ảnh pixelfx cho sự kiện `vfx` bắt đầu `sk_`.
```

Và sửa câu mô tả `battle.gd` để thêm hook: trong dòng bắt đầu `- scripts/battle.gd —`, thay `đánh & thần thông → hồi máu` bằng `đầu đợt/tick bị động → đánh & thần thông → hồi máu`.

- [ ] **Step 3: Đồng bộ spec với cách làm thực tế**

Trong `docs/superpowers/specs/2026-12-02-passive-skills-design.md`:

- Mục 6, ví dụ `kiem.doc_co`: xoá dòng `"vfx": "double_slash",` và thêm câu ngay dưới khối code: `Kiểu hiệu ứng → kind vfx nằm ở hằng \`FX_VFX\` (theo bảng mục 7.1), không lưu trong từng skill.`
- Mục 10, câu mở đầu "Mỗi test là khối trong `tests/sim_test.gd`…" → "Test mới nằm trong `tests/passive_test.gd`; `tests/sim_test.gd` được cập nhật ở những chỗ luật cũ đổi (Đan sư không còn cố định Hồi Xuân Đan, Trúc Cơ không tự nhận bị động, Hộ Tâm Đan mở ở Lv3)."
- Mục 7.2: tên công cụ giữ `export_skill_fx.mjs`; thêm câu "Bảng màu linh căn dùng chung ở `tools/fx_palettes.mjs`."

- [ ] **Step 4: Kiểm tra `cay-ky-nang-dac-ta.md`**

Run: `grep -n "sect.stat\|loi_slow\|slow" cay-ky-nang-dac-ta.md godot/data/skill_tree.json | head -30`
Kiểm tra: tổng làm chậm = `min(0,9, slow_amount + loi_slow)` (Lv5 Định Thân Phù 60% + Lôi Động +10% = 70% ≤ 90%: không va trần). Tổng tốc đánh: nút cây không có tốc đánh nên không đụng trần +100%. Nếu mọi thứ ổn, **không sửa** file này. Nếu phát hiện va chạm, ghi lại chỗ va chạm trong thông điệp commit và chỉnh trần hoặc nút tương ứng.

- [ ] **Step 5: Chạy toàn bộ test lần cuối**

Run:
```bash
"$GODOT" --headless --path godot -s res://tests/passive_test.gd
"$GODOT" --headless --path godot -s res://tests/sim_test.gd
"$GODOT" --headless --path godot -s res://tests/ui_test.gd
"$GODOT" --headless --path godot -s res://tests/audio_test.gd
```
Expected: không `FAIL`.

- [ ] **Step 6: Commit**

```bash
git add van-kiep-dac-ta.md CLAUDE.md docs/superpowers/specs/2026-12-02-passive-skills-design.md
git commit -m "docs: đồng bộ đặc tả, CLAUDE.md và spec với bộ bị động 5 cấp" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

## Tự rà soát (đối chiếu spec)

| Mục spec | Task |
|---|---|
| 2.1 Chỉ số (4 loại, không thủ) | 1 (dữ liệu), 3 (`skill_bonus`, `u_aspd`, `u_heal`) |
| 2.2 Cấp 5, mốc Lv3/Lv5, cùng môn / ngũ hành | 1, 2 (`effects`), 3 (cấp 5), test ở 2–3 |
| 2.3 Bộ tích lũy tất định | 5 (`proc`, `count`) |
| 2.4 Trần cộng dồn | 1 (`FX_CAPS`), 3 (tốc đánh), 5 (`eff_rate`), 6 (`dr`) |
| 2.5 Sát thương hiệu ứng qua `hit()` | 5 (đòn phụ vào `ev`) |
| 3 Ba tầng kho | 1, 3 (`make_unit`), 4 (bảng chọn) |
| 3.1 Chiêu mộ, bỏ luật Đan sư | 3 |
| 3.2 Bảng chọn Trúc Cơ, `skill_rng` | 3 (`merge`), 4 |
| 3.3 Hợp thành, xem trước | 3 |
| 3.4 Id cũ, xoá `has_skill` | 1, 3 |
| 4 Danh mục 29 skill | 1 |
| 4.4 Hồi máu theo tỉ lệ thấp nhất | 7 |
| 5 27 kiểu hiệu ứng | 5 (đánh), 6 (phòng thủ, đầu đợt, aura, diệt yêu), 7 (hồi máu) |
| 6 Dữ liệu `PASSIVES` | 1 |
| 7 pixelfx: ánh xạ, xuất, hiển thị | 10, 11 |
| 8 Giao diện | 8, 9 |
| 9 Đồng bộ tài liệu | 13 |
| 10 Kiểm thử, cân bằng | 1–7, 11 (test), 12 (cân bằng) |

Kiểu hiệu ứng ↔ task: `extra_strike, bounce, chain, crit, pierce, blast, stun_on_hit, slow_override, bonus_vs_status, execute, on_hit_heal` (Task 5); `thorns, shield_start, dodge, regen, low_hp_dr, hit_slow_attacker, wave_buff, aura_aspd, aura_power, team_shield_pulse, on_kill_heal` (Task 6); `heal_speed, heal_targets, heal_crit, heal_hot, heal_dr` (Task 7). Đủ 27.

Nhất quán tên: `PassiveFx.proc/count/eff_rate/power/emit/strike/after_attack/incoming/on_hit_taken/wave_start/tick/on_kill/heal_speed/heal_round/slow_amount/setup/fx`; `Passives.effects/effect_active/offer/stat_text/fx_text/tooltip/num`; `Game.pending_choice_ids/choose_passive/auto_choose_all/skill_bonus/skill_name/skill_level/passive_stat_text/merged_skills(t, d)`; vfx dict thêm khoá `el`, `on_enemy`.

**Rủi ro cần để mắt khi thực hiện:**
- Số kỳ vọng trong các test ở Task 5–7 được tính tay từ bảng skill; nếu sai số lệch, kiểm lại phép tính trước khi sửa code.
- `PassiveFx.tick` đặt sau vòng giảm `slow_t`/`stun_t` và trước di chuyển trong `step()`; các test về thời gian (buff 6s, giáp mỗi 5s) phụ thuộc thứ tự này.
- Tuỳ chọn `--no-actor` của `render.mjs` có thể làm vài effect "gắn lên nhân vật" (stunned, haste, slowed) trông trống; xem Task 10 Step 5 và 11 Step 6.
