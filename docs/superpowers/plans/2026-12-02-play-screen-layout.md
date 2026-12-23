# Bố cục màn chơi hướng C — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dựng lại màn chơi (chuẩn bị + giao chiến) theo spec `docs/superpowers/specs/2026-12-02-play-screen-layout-design.md`: sân to theo cửa sổ, dải yêu triều trên sân, nút Vào trận / tốc độ / Tiếp tục nằm trên sân, thanh đệ tử gọn có tab, thanh trên cùng mới, bỏ nhãn kiểu debug.

**Architecture:** Logic tính toán thuần (hệ số phóng sân, nhóm yêu còn sống, khắc chế, tóm tắt đội hình, chữ cảnh giới) tách sang file mới `godot/scripts/play_ui.gd` có test riêng. `battle_view.gd` giữ hệ toạ độ 900×380, chỉ bỏ phần vẽ nhãn/hộp dự báo; `main.gd` đặt `bview` trong một `Control` bọc và phóng bằng `Control.scale` (Godot tự đổi toạ độ chuột nên kéo thả không phải sửa). Thanh dưới và thanh trên viết lại trong `main.gd` thành các hàm `_render_*` nhỏ.

**Tech Stack:** Godot 4.7.2 (GDScript), chạy test headless bằng `Godot_v4.7.2-stable_win64_console.exe`.

---

## Ghi chú chung cho người thực thi

- **Thư mục không phải git repo** → không có bước commit. Thay bằng bước "Checkpoint" chạy toàn bộ test.
- **Có phiên khác cũng sửa code** trong thư mục này (đã thấy `game.gd`, `battle_view.gd`, `main.gd` đổi ngoài ý). Trước mỗi task: đọc lại đoạn code sắp sửa; dùng Edit với `old_string` chính xác thay vì ghi đè cả file.
- Lệnh Godot (PowerShell), dùng lại ở mọi bước:

```powershell
$g = (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source
```

- Test hiện có: `& $g --headless --path D:\projects\VanKiep\godot -s res://tests/sim_test.gd` → dòng cuối phải là `FAILS: 0`.
- Lỗi cú pháp GDScript hiện ra dạng `SCRIPT ERROR` / `Parse Error` trong output; luôn lọc bằng `Select-String "FAIL|SCRIPT ERROR|Parse"`.

## Cấu trúc file

| File | Vai trò | Trạng thái |
|---|---|---|
| `godot/scripts/play_ui.gd` | Hàm thuần cho giao diện màn chơi (static) | **Tạo mới** |
| `godot/tests/ui_test.gd` | Test cho `play_ui.gd` | **Tạo mới** |
| `godot/tests/ui_shot.gd` | Chụp màn hình các trạng thái màn chơi | **Tạo mới** |
| `godot/project.godot` | Kích thước gốc 1440×810 | Sửa |
| `godot/scripts/battle_view.gd` | Bỏ nhãn tĩnh + hộp dự báo; vùng xếp quân/trục chỉ khi kéo | Sửa |
| `godot/scripts/main.gd` | Khung sân phóng to + nút trên sân, dải yêu triều, thanh dưới, thanh trên | Sửa |
| `van-kiep-dac-ta.md` | Mô tả giao diện mới trong mục "Chiến đấu" | Sửa |

---

### Task 1: Kích thước gốc 1440×810

**Files:**
- Modify: `godot/project.godot:12-13`

- [ ] **Step 1: Sửa kích thước viewport**

Trong `godot/project.godot`, thay:

```ini
window/size/viewport_width=1280
window/size/viewport_height=820
```

bằng:

```ini
window/size/viewport_width=1440
window/size/viewport_height=810
```

Giữ nguyên `window/stretch/mode="canvas_items"` và `window/stretch/aspect="expand"`.

- [ ] **Step 2: Checkpoint**

```powershell
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/sim_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
```

Expected: chỉ một dòng `FAILS: 0`.

---

### Task 2: `play_ui.gd` — hàm thuần, viết test trước

**Files:**
- Create: `godot/tests/ui_test.gd`
- Create: `godot/scripts/play_ui.gd`

- [ ] **Step 1: Viết test (sẽ fail vì chưa có play_ui.gd)**

Tạo `godot/tests/ui_test.gd`:

```gdscript
extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/ui_test.gd

const PlayUI = preload("res://scripts/play_ui.gd")
const Game = preload("res://scripts/game.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Phóng sân")
	check(is_equal_approx(PlayUI.field_scale(Vector2(1098, 600)), 1098.0 / 900.0), "giới hạn theo chiều rộng")
	check(is_equal_approx(PlayUI.field_scale(Vector2(2000, 380)), 1.0), "giới hạn theo chiều cao")
	check(is_equal_approx(PlayUI.field_scale(Vector2(100, 100)), 0.5), "không nhỏ hơn 0,5")

	print("== Nhóm yêu")
	var g1: Array = PlayUI.wave_groups(1)
	check(g1.size() == 1 and g1[0].type == "lang" and g1[0].el == "Mộc" and g1[0].count == 3 and g1[0].alive == 3 and not g1[0].boss, "đợt 1: 3 yêu lang Mộc, chưa giao chiến thì còn đủ")
	check(PlayUI.wave_groups(6).any(func(x): return x.boss), "đợt 6 có boss")
	var G = Game.new(7)
	var b = G.begin_battle()
	check(PlayUI.wave_groups(G.wave, b)[0].alive == 3, "đầu trận: yêu chưa xuất hiện vẫn tính là còn")
	b.run_to_end()
	var after: Array = PlayUI.wave_groups(G.wave, b)
	check(after[0].alive >= 0 and after[0].alive <= 3, "cuối trận: số còn trong khoảng 0–3")
	check(b.over != "win" or after[0].alive == 0, "thắng thì nhóm còn 0")

	print("== Khắc chế")
	check(PlayUI.khac_mark("Kim", "Mộc") == 1, "Kim khắc Mộc → 1")
	check(PlayUI.khac_mark("Mộc", "Kim") == -1, "Mộc bị Kim khắc → -1")
	check(PlayUI.khac_mark("Kim", "Thủy") == 0, "Kim với Thủy → 0")

	print("== Tóm tắt đội hình")
	var G2 = Game.new(3)
	check(PlayUI.team_summary(G2).begins_with("Đội hình: 1 trên sân · 0 trong Tàng Kinh Các · khắc "), "ván mới: 1 Thể tu trên sân")

	print("== Chữ cảnh giới kế")
	check(PlayUI.next_realm_text({"realm": 0, "pts": 1}) == "còn %d lần hợp → Trúc Cơ" % (Game.TRUC_CO_PTS - 1), "Luyện Khí tu vi 1")
	check(PlayUI.next_realm_text({"realm": 1, "pts": Game.TRUC_CO_PTS}) == "còn %d lần hợp → Kết Đan" % (Game.KET_DAN_PTS - Game.TRUC_CO_PTS), "Trúc Cơ")
	check(PlayUI.next_realm_text({"realm": 2, "pts": Game.KET_DAN_PTS}) == "đã tới Kết Đan", "Kết Đan")

	print("== Linh mạch thấp")
	check(PlayUI.low_veins(6, 22), "6/22 là thấp (< 30%)")
	check(not PlayUI.low_veins(7, 22), "7/22 chưa thấp")

	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
```

- [ ] **Step 2: Chạy để thấy fail**

```powershell
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/ui_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse|Could not"
```

Expected: lỗi không tải được `res://scripts/play_ui.gd`.

- [ ] **Step 3: Viết `play_ui.gd`**

Tạo `godot/scripts/play_ui.gd`:

```gdscript
extends RefCounted
## Hàm thuần cho giao diện màn chơi (không phụ thuộc Node) — kiểm thử ở tests/ui_test.gd.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")

## Hệ toạ độ vẽ của sân (battle_view.gd): giữ nguyên, chỉ phóng cả khung.
const FIELD_W := 900.0
const FIELD_H := 380.0


## Hệ số phóng sân để vừa khung avail, giữ tỉ lệ 900:380, không nhỏ hơn 0,5.
static func field_scale(avail: Vector2) -> float:
	return maxf(0.5, minf(avail.x / FIELD_W, avail.y / FIELD_H))


## Các nhóm yêu của đợt: [{type, el, count, alive, boss}].
## Khi có battle: alive = yêu cùng loại + hành đang sống trên sân + còn chờ xuất hiện (battle.q).
static func wave_groups(wave: int, battle = null) -> Array:
	var out := []
	for g in VK.WAVES[wave - 1]:
		var n: int = int(g[2])
		var alive := n
		if battle != null:
			alive = 0
			for e in battle.enemies:
				if e.alive and e.type == g[0] and e.el == g[1]:
					alive += 1
			for sp in battle.q:
				if sp.type == g[0] and sp.el == g[1]:
					alive += 1
		out.append({"type": g[0], "el": g[1], "count": n, "alive": mini(alive, n), "boss": g[0] == "boss"})
	return out


## 1 nếu hành u_el khắc g_el, -1 nếu bị g_el khắc, 0 nếu không liên quan.
static func khac_mark(u_el: String, g_el: String) -> int:
	if VK.KHAC[u_el] == g_el:
		return 1
	if VK.KHAC[g_el] == u_el:
		return -1
	return 0


## "Đội hình: X trên sân · Y trong Tàng Kinh Các · khắc A/B nhóm yêu".
static func team_summary(game) -> String:
	var groups := wave_groups(game.wave)
	var khac := 0
	for g in groups:
		for u in game.units:
			if khac_mark(u.el, g.el) == 1:
				khac += 1
				break
	return "Đội hình: %d trên sân · %d trong Tàng Kinh Các · khắc %d/%d nhóm yêu" % [game.on_field().size(), game.roster().size(), khac, groups.size()]


## "còn N lần hợp → Trúc Cơ" / "… → Kết Đan" / "đã tới Kết Đan". u chỉ cần realm và pts.
static func next_realm_text(u) -> String:
	if int(u.realm) >= 2:
		return "đã tới Kết Đan"
	var goal: int = Game.TRUC_CO_PTS if int(u.realm) == 0 else Game.KET_DAN_PTS
	return "còn %d lần hợp → %s" % [goal - int(u.pts), VK.REALMS[int(u.realm) + 1]]


## Linh mạch dưới 30% tối đa.
static func low_veins(veins: int, vein_max: int) -> bool:
	return float(veins) < 0.3 * float(vein_max)
```

- [ ] **Step 4: Chạy test, phải qua**

```powershell
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/ui_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
```

Expected: chỉ `FAILS: 0`.

- [ ] **Step 5: Checkpoint** — chạy cả `sim_test.gd` như Task 1 Step 2, phải `FAILS: 0`.

---

### Task 3: `battle_view.gd` — dọn nhãn, bỏ hộp dự báo

**Files:**
- Modify: `godot/scripts/battle_view.gd` (hàm `_draw` khoảng dòng 498–502, hàm `_draw_prep` khoảng dòng 550–630)

- [ ] **Step 1: Trục số chỉ vẽ khi đang kéo; bỏ pill SƠN MÔN / TÔNG MÔN**

Trong `_draw()`, thay:

```gdscript
	draw_line(Vector2(xp(0), AXIS_Y), Vector2(xp(10), AXIS_Y), Color(0.9, 0.85, 0.75, 0.25))
	for p in range(0, 11, 2):
		ctext(str(p), Vector2(xp(p), AXIS_Y + 14), 10, Color(0.9, 0.85, 0.75, 0.7))
	pill(14, 12, "SƠN MÔN", Color(0.067, 0.055, 0.047, 0.8), GOLD, 12)
	pill(24, (HORIZON_Y if bg_full else GROUND_TOP) - 22, "TÔNG MÔN", Color(0.067, 0.055, 0.047, 0.8), Color(0.79, 0.71, 0.56), 10)
```

bằng:

```gdscript
	# trục vị trí 0–10: chỉ hiện khi đang kéo đệ tử (để đặt cho chuẩn); bình thường sân sạch
	if game != null and battle == null and get_viewport().gui_is_dragging():
		draw_line(Vector2(xp(0), AXIS_Y), Vector2(xp(10), AXIS_Y), Color(0.9, 0.85, 0.75, 0.25))
		for p in range(0, 11, 2):
			ctext(str(p), Vector2(xp(p), AXIS_Y + 14), 10, Color(0.9, 0.85, 0.75, 0.7))
```

- [ ] **Step 2: Vùng xếp quân, vạch giữa sân chỉ vẽ khi kéo; bỏ pill "KHU VỰC CHUẨN BỊ"**

Đầu `_draw_prep()`, thay:

```gdscript
	draw_rect(z, Color(GOLD, 0.08 + (0.06 * pulse if dragging else 0.0)))
	draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
	pill(z.position.x + 6, HORIZON_Y - 22, "KHU VỰC CHUẨN BỊ · xếp tự do · không giới hạn", Color(0.067, 0.055, 0.047, 0.8), GOLD, 10)
	ctext("giữa sân", Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
```

bằng:

```gdscript
	if dragging:
		draw_rect(z, Color(GOLD, 0.12 + 0.06 * pulse))
		draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
		ctext("giữa sân", Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
```

- [ ] **Step 3: Xoá hộp dự báo yêu**

Cuối `_draw_prep()`, xoá toàn bộ khối bắt đầu bằng `# dự báo yêu` (từ dòng `var box := Rect2(600, 44, 288, 196)` tới hết hàm, gồm vòng `for grp in VK.WAVES[game.wave - 1]:` và dòng `draw_string(... "Yêu rải khắp sân, nhắm người đứng trước nhất" ...)`). Dải yêu triều ở main.gd (Task 5) thay thế phần này.

- [ ] **Step 4: Checkpoint**

```powershell
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/sim_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/ui_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
```

Expected: mỗi lệnh chỉ `FAILS: 0`.

---

### Task 3b: Gỡ giao diện Tàng Kinh Các (sau khi logic đã bỏ Tàng Kinh Các)

Bối cảnh: một phiên khác đã bỏ Tàng Kinh Các trong `game.gd` (không còn `roster()`, `to_roster()`, `roster_cap`; `recruit()` đặt đệ tử mới ra sân ngay qua `free_spot()`). `main.gd` vẫn còn giao diện Tàng Kinh Các và gọi `G.roster()` nên game lỗi khi vào màn chơi. Task này gỡ phần đó để game chạy lại, trước khi dựng bố cục mới.

**Files:**
- Modify: `godot/scripts/play_ui.gd` (`team_summary`), `godot/tests/ui_test.gd` (test tóm tắt)
- Modify: `godot/scripts/main.gd`
- Modify: `godot/scripts/battle_view.gd` (2 chuỗi chữ + 1 chú thích)

- [ ] **Step 1: Sửa test tóm tắt đội hình (fail trước)**

Trong `ui_test.gd`, thay dòng:

```gdscript
	check(PlayUI.team_summary(G2).begins_with("Đội hình: 1 trên sân · 0 trong Tàng Kinh Các · khắc "), "ván mới: 1 Thể tu trên sân")
```

bằng:

```gdscript
	check(PlayUI.team_summary(G2).begins_with("Đội hình: 1 đệ tử trên sân · khắc "), "ván mới: 1 Thể tu trên sân")
```

Chạy `ui_test.gd` → expected `FAIL ván mới: 1 Thể tu trên sân`, `FAILS: 1`.

- [ ] **Step 2: Sửa `team_summary`**

Trong `play_ui.gd`, thay hai dòng cuối của `team_summary`:

```gdscript
	var on: int = game.on_field().size()
	return "Đội hình: %d trên sân · %d trong Tàng Kinh Các · khắc %d/%d nhóm yêu" % [on, game.units.size() - on, khac, groups.size()]
```

bằng:

```gdscript
	return "Đội hình: %d đệ tử trên sân · khắc %d/%d nhóm yêu" % [game.on_field().size(), khac, groups.size()]
```

và sửa chú thích phía trên hàm thành `## "Đội hình: X đệ tử trên sân · khắc A/B nhóm yêu".` Chạy `ui_test.gd` → `FAILS: 0`.

- [ ] **Step 3: Gỡ Tàng Kinh Các khỏi `main.gd`**

1. Xoá khai báo biến: `var roster_panel: Control`, `var roster_title: Label`, `var roster_box: VBoxContainer`, `var card_prev := {} …`.
2. Trong `_build_play`, xoá toàn bộ khối từ `var rp := panel(left, "", true)` tới hết `rs.add_child(roster_box)` (panel Tàng Kinh Các + ScrollContainer). Đổi chữ khoá cột trái `"Đang giao chiến\nChiêu mộ và Tàng Kinh Các\nmở lại khi hết đợt."` thành `"Đang giao chiến\nChiêu mộ mở lại khi hết đợt."`.
3. Trong `render_play()`, xoá toàn bộ khối từ dòng chú thích `# Tàng Kinh Các` tới hết vòng `for u in r:` (dòng cuối là `roster_box.add_child(pc)`). Giữ nguyên `if not in_battle:` / `_render_sel()` ở cuối hàm.
4. Trong hàm hiệu ứng khai quẻ (khối có `sfx.play("recruit")`), xoá vòng `for pc in roster_box.get_children():` cùng 2 dòng bên trong; giữ `sfx.play("recruit")`.
5. Xoá hẳn các hàm: `_card_merges`, `_card_can_drop`, `_card_drop`, `_hide_card_previews`, `_notification` (chỉ dùng để ẩn xem trước trên thẻ — kiểm tra lại nội dung trước khi xoá; nếu nó làm việc khác thì chỉ bỏ dòng gọi `_hide_card_previews()`), `_drag_from_roster`, `_roster_can_drop`, `_roster_drop`, cùng chú thích `##` ngay trên chúng.
6. Trong `_render_sel()`: thay khối

```gdscript
	var where: String = "Trong Tàng Kinh Các"
	if on:
		where = "Trên sân · vị trí %.2f" % u.pos
```

bằng `var where: String = "Trên sân · vị trí %.2f" % u.pos`; xoá dòng `if on:` + `f1.add_child(btn("Về Tàng Kinh", …))`; xoá `var on: bool = u.pos >= 0.0` nếu không còn dùng. Trong chuỗi hướng dẫn khi chưa chọn ai, thay đoạn đầu `"Kéo đệ tử từ Tàng Kinh Các thả vào khu vực chuẩn bị (…). "` bằng `"Khai quẻ để chiêu mộ đệ tử; đệ tử mới ra sân ngay ở chỗ trống. "` (giữ phần còn lại của câu).

- [ ] **Step 4: Sửa chữ trong `battle_view.gd`**

- `ctext("Kéo đệ tử từ Tàng Kinh Các vào đây", …)` → `ctext("Khai quẻ để chiêu mộ đệ tử", …)` (giữ nguyên các tham số khác).
- Dòng `var swap_txt := "Đổi chỗ" if du != null and du.pos >= 0.0 else "Thay chỗ · người này về Tàng Kinh Các"` và dòng `ctext(swap_txt, …)` ngay dưới → thay bằng `ctext("Đổi chỗ", Vector2(xp(u.pos), gy(d) + 32), 11, GOLD)` (giữ `var du = game.get_unit(drag_id)` vì dòng dưới còn dùng `du`).
- Chú thích `# thả lên thân người khác: đổi chỗ (hoặc đẩy người đó về Tàng Kinh Các) — đặt đúng chỗ người đó` → `# thả lên thân người khác: đổi chỗ — đặt đúng chỗ người đó`.

- [ ] **Step 5: Kiểm tra**

```powershell
Select-String -Path D:\projects\VanKiep\godot\scripts\main.gd, D:\projects\VanKiep\godot\scripts\battle_view.gd -Pattern "roster|Tàng Kinh|card_prev|to_roster"
```

Expected: không còn dòng nào (trừ nếu còn trong chuỗi `"Về Tàng Kinh"` thì cũng phải xoá). Chạy `sim_test.gd` và `ui_test.gd` → đều `FAILS: 0`. Chạy thử màn chơi bằng script chụp (Task 4 Step 7 dùng `ui_shot.gd`; ở task này có thể dùng tạm một script chụp `prep` đơn giản) và xác nhận không có `SCRIPT ERROR`.

---

### Task 4: `main.gd` — sân phóng to + nút trên sân

**Files:**
- Modify: `godot/scripts/main.gd` (biến đầu file; `_build_play` đoạn dựng header khoảng dòng 514–533 và đoạn `bview = FieldView.new()` khoảng dòng 630–636; `_process`; `start_battle`; `_on_battle_finished`; `render_play`)

- [ ] **Step 1: Thêm preload và biến**

Sau dòng `const Sfx = preload("res://scripts/sfx.gd")` thêm:

```gdscript
const PlayUI = preload("res://scripts/play_ui.gd")
## Chiều cao dành cho mọi thứ không phải sân trong cột giữa: thanh trên ~56, lề 28, dải yêu triều 32, khoảng cách 24, thanh dưới 110.
const FIELD_RESERVED_H := 250.0
```

Sau dòng `var bview` thêm:

```gdscript
var field_wrap: Control
var field_btns: HBoxContainer
var btn_go: Button
var speed_box: HBoxContainer
var btn_cont: Button
```

- [ ] **Step 2: Bỏ nút Vào trận và cụm tốc độ khỏi header**

Trong `_build_play`, xoá các dòng:

```gdscript
	var go := primary(btn("Vào trận  →", start_battle))
	go.custom_minimum_size.x = 140
	prep_ctrls.add_child(go)
```

và:

```gdscript
	battle_ctrls.add_child(btn("1×", func(): bview.speed = 1.0))
	battle_ctrls.add_child(btn("2×", func(): bview.speed = 2.0))
	battle_ctrls.add_child(btn("4×", func(): bview.speed = 4.0))
	battle_ctrls.add_child(btn("Bỏ qua", func(): bview.skip()))
```

(`b_time` vẫn còn tạm thời; Task 7 thay header.)

- [ ] **Step 3: Đặt bview trong khung bọc + lớp nút**

Thay:

```gdscript
	bview = FieldView.new()
	bview.size_flags_horizontal = SIZE_SHRINK_CENTER
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(func(id): act(func(): G.toggle_select(id)))
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	center.add_child(bview)
```

bằng:

```gdscript
	# sân: bview giữ toạ độ 900×380, phóng bằng Control.scale cho vừa field_wrap (xem _fit_field)
	field_wrap = Control.new()
	field_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	field_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.resized.connect(_fit_field)
	center.add_child(field_wrap)
	bview = FieldView.new()
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(func(id): act(func(): G.toggle_select(id)))
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)
	# nút nổi ở góc dưới phải sân: Vào trận (chuẩn bị) / tốc độ (giao chiến) / Tiếp tục (hết đợt)
	field_btns = HBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 6)
	field_btns.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.add_child(field_btns)
	btn_go = primary(btn("⚔  VÀO TRẬN  →", start_battle))
	btn_go.custom_minimum_size = Vector2(200, 52)
	btn_go.add_theme_font_size_override("font_size", 18)
	field_btns.add_child(btn_go)
	speed_box = HBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 4)
	field_btns.add_child(speed_box)
	for sp in [1.0, 2.0, 4.0]:
		var spd: float = sp
		speed_box.add_child(btn("%d×" % int(sp), func(): bview.speed = spd))
	speed_box.add_child(btn("Bỏ qua", func(): bview.skip()))
	btn_cont = primary(btn("Tiếp tục  →", _continue_after_battle))
	btn_cont.custom_minimum_size = Vector2(180, 48)
	btn_cont.add_theme_font_size_override("font_size", 16)
	field_btns.add_child(btn_cont)
```

- [ ] **Step 4: Thêm hàm phóng sân và đồng bộ nút**

Thêm ngay sau hàm `_build_play`:

```gdscript
## Phóng sân cho vừa chiều rộng cột giữa (giới hạn chiều cao để thanh dưới luôn lọt màn), căn giữa ngang,
## rồi đặt cụm nút vào góc dưới phải của sân.
func _fit_field() -> void:
	if field_wrap == null or bview == null:
		return
	var max_h := get_viewport_rect().size.y - FIELD_RESERVED_H
	var k := PlayUI.field_scale(Vector2(field_wrap.size.x, max_h))
	bview.scale = Vector2(k, k)
	bview.position = Vector2(floorf((field_wrap.size.x - PlayUI.FIELD_W * k) / 2.0), 0.0)
	var want := ceilf(PlayUI.FIELD_H * k)
	if absf(field_wrap.custom_minimum_size.y - want) > 0.5:
		field_wrap.custom_minimum_size.y = want
	field_btns.reset_size()
	var fs := field_btns.get_combined_minimum_size()
	field_btns.position = bview.position + Vector2(PlayUI.FIELD_W, PlayUI.FIELD_H) * k - fs - Vector2(14, 14)


## Hiện đúng nút theo pha: chuẩn bị → Vào trận; giao chiến → tốc độ; hết đợt → Tiếp tục.
func _sync_field_buttons() -> void:
	var b = bview.battle
	btn_go.visible = b == null
	speed_box.visible = b != null and b.over == ""
	btn_cont.visible = b != null and b.over != ""
	_fit_field()
```

- [ ] **Step 5: Ẩn nút Vào trận khi đang kéo**

Trong `_process`, thêm vào đầu hàm (trước `if rolling`):

```gdscript
	if screen == "play" and btn_go != null and btn_go.visible:
		var dragging := get_viewport().gui_is_dragging()
		btn_go.modulate.a = 0.0 if dragging else 1.0
		btn_go.mouse_filter = MOUSE_FILTER_IGNORE if dragging else MOUSE_FILTER_STOP
```

- [ ] **Step 6: Gọi đồng bộ nút**

Trong `render_play()`, ngay sau dòng `battle_ctrls.visible = in_battle` thêm:

```gdscript
	_sync_field_buttons()
```

Thay toàn bộ hàm `_on_battle_finished` bằng:

```gdscript
func _on_battle_finished() -> void:
	render_play()
```

Trong `_render_status`, xoá 3 dòng tạo nút "Tiếp tục" (`var cont := primary(btn("Tiếp tục  →", ...` … `b_status.add_child(cont)`) — nút đã nằm trên sân.

- [ ] **Step 7: Kiểm tra bằng ảnh chụp**

Tạo `godot/tests/ui_shot.gd` (dùng tiếp ở các task sau):

```gdscript
extends SceneTree
## Chụp các trạng thái màn chơi: godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd
## Ảnh ghi vào user://ui_<tên>.png (%APPDATA%\Godot\app_userdata\Cultivation Slots\).

var main
var f := 0
var k


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func snap(name: String) -> void:
	root.get_texture().get_image().save_png("user://ui_%s.png" % name)


func _process(_d: float) -> bool:
	f += 1
	match f:
		10:
			main.start_run()
			var G = main.G
			k = G.make_unit("kiem")
			G.units.append(k)
			G.place(k.id, 2.0, 0.5)
			G.sel = -1
			main.render_play()
		16:
			snap("prep_none")
			main.G.sel = main.G.units[0].id
			main.render_play()
		22:
			snap("prep_unit")
			main.start_battle()
		90:
			snap("battle")
			main.bview.skip()
		96:
			snap("battle_end")
			return true
	return false
```

Chạy:

```powershell
& (Get-Command Godot_v4.7.2-stable_win64.exe).Source --path D:\projects\VanKiep\godot --resolution 1920x1080 -s res://tests/ui_shot.gd 2>&1 | Select-String "SCRIPT ERROR|Parse"
```

Mở `ui_prep_none.png`, `ui_battle.png`, `ui_battle_end.png` trong `%APPDATA%\Godot\app_userdata\Cultivation Slots\`. Expected: sân rộng gần hết cột giữa; "⚔ VÀO TRẬN →" ở góc dưới phải sân; lúc giao chiến thấy cụm 1×/2×/4×/Bỏ qua ở góc đó; hết đợt thấy "Tiếp tục →". Bấm thử bằng tay trong game: kéo thả đệ tử vẫn rơi đúng chỗ con trỏ.

- [ ] **Step 8: Checkpoint** — chạy `sim_test.gd` và `ui_test.gd`, đều `FAILS: 0`.

---

### Task 5: Dải yêu triều

**Files:**
- Modify: `godot/scripts/main.gd` (biến; `_build_play` trước `field_wrap`; hàm mới; `render_play`; `_process`)

- [ ] **Step 1: Biến**

Sau `var btn_cont: Button` thêm:

```gdscript
var wave_strip: HBoxContainer
var strip_t := 0.0
```

- [ ] **Step 2: Tạo dải trong `_build_play`**

Ngay trước dòng `field_wrap = Control.new()` thêm:

```gdscript
	wave_strip = HBoxContainer.new()
	wave_strip.add_theme_constant_override("separation", 8)
	wave_strip.custom_minimum_size.y = 32
	center.add_child(wave_strip)
```

- [ ] **Step 3: Hàm vẽ dải**

Thêm sau `_sync_field_buttons`:

```gdscript
## Viên màu hành (chữ tối trên nền màu ngũ hành).
func el_pill(el: String) -> Label:
	var l := label(" %s " % el, 11, Color(0.07, 0.06, 0.05))
	l.add_theme_stylebox_override("normal", box(VK.EL_COLOR[el], VK.EL_COLOR[el], 0, 4, 2))
	return l


## Dải yêu triều trên sân: mỗi nhóm yêu một thẻ; khi chọn đệ tử, nhóm bị khắc viền xanh, nhóm khắc lại viền đỏ;
## lúc giao chiến hiện còn/tổng và làm mờ nhóm đã diệt hết.
func _render_wave_strip() -> void:
	clear(wave_strip)
	wave_strip.add_child(label("YÊU TRIỀU", 12, C_GOLD))
	var b = bview.battle
	var su = G.get_unit(G.sel) if G.sel >= 0 and b == null else null
	for grp in PlayUI.wave_groups(G.wave, b):
		var d = VK.ENEMY[grp.type]
		var mark: int = 0 if su == null else PlayUI.khac_mark(su.el, grp.el)
		var border := C_LINE
		if grp.boss:
			border = C_RED
		if mark == 1:
			border = Color(0.5, 0.86, 0.6)
		elif mark == -1:
			border = Color(0.96, 0.56, 0.5)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", box(C_PANEL2, border, 2 if (mark != 0 or grp.boss) else 1, 6, 4))
		pc.tooltip_text = "%s · HP %d · tốc độ %.1f · sát thương %d\nYêu rải khắp sân, nhắm người đứng trước nhất." % [d.n, int(d.hp), float(d.sp), int(d.dmg)]
		if b != null and grp.alive == 0:
			pc.modulate.a = 0.4
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.mouse_filter = MOUSE_FILTER_IGNORE
		pc.add_child(h)
		if grp.boss:
			h.add_child(label("☠ BOSS", 11, Color(0.96, 0.56, 0.5)))
		h.add_child(texrect(d.tex, 22))
		var cnt: String = "%d×" % grp.count if b == null else "%d/%d" % [grp.alive, grp.count]
		h.add_child(label("%s %s" % [cnt, d.n], 12))
		h.add_child(el_pill(grp.el))
		h.add_child(label("khắc chế: %s" % VK.counter_of(grp.el), 11, Color(0.75, 0.69, 0.6)))
		wave_strip.add_child(pc)
```

- [ ] **Step 4: Gọi vẽ**

Trong `render_play()`, sau dòng `_sync_field_buttons()` (Task 4) thêm:

```gdscript
	_render_wave_strip()
```

Trong `_process`, trong khối `if screen == "play" and G != null and bview.battle != null:` thêm cuối khối:

```gdscript
		strip_t -= _d
		if strip_t <= 0.0:
			strip_t = 0.25
			_render_wave_strip()
```

- [ ] **Step 5: Ảnh chụp** — chạy lại `ui_shot.gd` như Task 4 Step 7. Expected: `ui_prep_none.png` có dải "YÊU TRIỀU · [ảnh] 3× Yêu lang [Mộc] khắc chế: Kim" ngay trên sân, không còn hộp dự báo trong sân; `ui_prep_unit.png` (đã chọn Thể tu linh căn ngẫu nhiên) thẻ có viền xanh/đỏ nếu khắc/bị khắc; `ui_battle.png` hiện "x/3".

- [ ] **Step 6: Checkpoint** — `sim_test.gd`, `ui_test.gd` đều `FAILS: 0`.

---

### Task 6: Thanh dưới sân (đệ tử / chưa chọn / giao chiến)

**Files:**
- Modify: `godot/scripts/main.gd` (biến `prep_bottom`, `sel_box`, `battle_bottom`, `b_status`, `b_log`; `_build_play` đoạn dựng `prep_bottom`…`b_log`; `_process`; `render_play`; xoá `_render_sel`, `_render_status`)

- [ ] **Step 1: Thay biến**

Thay 5 dòng:

```gdscript
var prep_bottom: PanelContainer
var sel_box: HBoxContainer
var battle_bottom: HBoxContainer
var b_status: VBoxContainer
var b_log: RichTextLabel
```

bằng:

```gdscript
var bar_box: HBoxContainer # thanh dưới sân: đệ tử đang chọn / tóm tắt đội hình / giao chiến
var bar_log: RichTextLabel # 3 dòng diễn biến mới nhất (chỉ có lúc giao chiến)
var sel_tab := "skill" # tab đang mở của thanh đệ tử: skill | merge | el
```

- [ ] **Step 2: Dựng thanh trong `_build_play`**

Thay toàn bộ đoạn từ `prep_bottom = PanelContainer.new()` tới hết `lp.add_child(b_log)` (cuối `_build_play`) bằng:

```gdscript
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = 110
	bar.add_theme_stylebox_override("panel", box(C_PANEL, C_LINE, 1, 10, 10))
	center.add_child(bar)
	bar_box = HBoxContainer.new()
	bar_box.add_theme_constant_override("separation", 14)
	bar.add_child(bar_box)
```

- [ ] **Step 3: Các hàm vẽ thanh**

Xoá hàm `_render_status(b)` và hàm `_render_sel()`. Thêm thay thế (đặt sau `_render_wave_strip`):

```gdscript
func _render_bar() -> void:
	if bview.battle != null:
		_render_bar_battle(bview.battle)
		return
	var u = G.get_unit(G.sel) if G.sel >= 0 else null
	if u == null:
		_render_bar_none()
	else:
		_render_bar_unit(u)


func _render_bar_none() -> void:
	clear(bar_box)
	bar_log = null
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_box.add_child(v)
	v.add_child(label(PlayUI.team_summary(G), 15))
	v.add_child(label("Bấm một đệ tử để xem chi tiết. Kéo để xếp chỗ hoặc hợp thành.", 12, Color(0.66, 0.6, 0.54)))


func _render_bar_battle(b) -> void:
	clear(bar_box)
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 330
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_box.add_child(l)
	l.add_child(rich("Linh mạch mất: [color=%s][b]−%d[/b][/color]\nYêu lọt qua: %d" % [BAD, b.veins_lost, b.leaked], 14))
	if b.over != "":
		var lose: bool = b.over == "lose"
		var msg: String = ("Ma quân lọt qua tông môn!" if b.boss_leak else "Linh mạch cạn kiệt!") if lose else "Đợt %d đã bị đẩy lùi!" % G.wave
		l.add_child(rich("[color=%s][b]%s[/b][/color]" % [BAD if lose else GOOD, msg], 15))
	bar_box.add_child(VSeparator.new())
	bar_log = rich("\n".join(b.log_lines.slice(0, 3)), 12)
	bar_log.size_flags_vertical = SIZE_SHRINK_CENTER
	bar_box.add_child(bar_log)
	var info := label("ⓘ", 20, C_GOLD)
	info.mouse_filter = MOUSE_FILTER_STOP
	info.tooltip_text = "Số xanh: đòn khắc ×1,3\nSố đỏ: bị khắc ×0,8\nÁnh lam: bị làm chậm · ánh vàng: choáng\nVệt màu dưới chân = hành"
	info.size_flags_vertical = SIZE_SHRINK_CENTER
	bar_box.add_child(info)


## Thanh tiến độ tu vi tới cảnh giới kế.
func _realm_bar(u) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 1 if u.realm == 0 else Game.TRUC_CO_PTS
	pb.max_value = Game.TRUC_CO_PTS if u.realm == 0 else Game.KET_DAN_PTS
	pb.value = u.pts
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(160, 6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = C_GOLD
	fill.set_corner_radius_all(3)
	var bgsb := StyleBoxFlat.new()
	bgsb.bg_color = Color(0.2, 0.16, 0.13)
	bgsb.set_corner_radius_all(3)
	pb.add_theme_stylebox_override("fill", fill)
	pb.add_theme_stylebox_override("background", bgsb)
	return pb


## Người hợp được với u: cùng môn lên trước.
func _merge_mates(u) -> Array:
	var mates: Array = G.units.filter(func(d): return d.id != u.id and G.can_merge(u.id, d.id))
	mates.sort_custom(func(a, b): return int(a.sect == u.sect) > int(b.sect == u.sect))
	return mates


func _render_bar_unit(u) -> void:
	clear(bar_box)
	bar_log = null
	var uid: int = u.id
	var s = VK.SECT[u.sect]
	if u.pending:
		sel_tab = "skill"
	# khối trái: luôn hiện
	var left := HBoxContainer.new()
	left.custom_minimum_size.x = 330
	left.add_theme_constant_override("separation", 10)
	bar_box.add_child(left)
	left.add_child(portrait(u, 72))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	lv.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_child(lv)
	lv.add_child(rich("[b][font_size=15]%s[/font_size][/b] %s" % [s.name, VK.el_tag(u.el)], 13))
	var where := "" if u.pos < 0.0 else " · vị trí %.2f" % u.pos
	lv.add_child(rich("[color=%s]%s · tu vi %d%s[/color]" % [MUTED, Game.realm_name(u), u.pts, where], 12))
	if u.realm < 2:
		lv.add_child(_realm_bar(u))
	lv.add_child(rich("[color=%s]%s[/color]" % [MUTED, PlayUI.next_realm_text(u)], 11))
	var stat: String = ("hồi %.1f/s" % G.u_heal(u)) if u.sect == "dan" else ("⚔ %.1f/s" % G.u_dmg(u))
	lv.add_child(rich("♥ %d · %s · tầm %d" % [ceili(G.u_max_hp(u)), stat, int(s.range)], 12))
	bar_box.add_child(VSeparator.new())
	# khối giữa: 3 tab
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 6)
	bar_box.add_child(mid)
	var mates := _merge_mates(u)
	var breaks: bool = mates.any(func(d):
		var p: Dictionary = G.merge_preview(uid, d.id)
		return p.realm_to > p.realm_from)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	mid.add_child(tabs)
	for t in [["skill", "Kĩ năng"], ["merge", "Hợp thành (%d)" % mates.size()], ["el", "Linh căn"]]:
		var key: String = t[0]
		var tb := btn(t[1], func():
			sel_tab = key
			_render_bar())
		if key == sel_tab:
			primary(tb)
		elif key == "merge" and breaks:
			tb.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
		tabs.add_child(tb)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 58
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 2)
	sc.add_child(body)
	match sel_tab:
		"skill":
			_tab_skill(body, u)
		"merge":
			_tab_merge(body, u, mates)
		"el":
			_tab_el(body, u)
	bar_box.add_child(VSeparator.new())
	# khối phải: hành động
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 170
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 6)
	bar_box.add_child(right)
	var tc := btn("Tán công +1 ◆", func(): act(func(): G.tan_cong(uid)))
	tc.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	right.add_child(tc)


## Một dòng kĩ năng: tên + mô tả ngắn (cắt), rê chuột xem đủ.
func _skill_line(parent: Control, text: String, tip: String) -> void:
	var r := rich(text, 12)
	r.mouse_filter = MOUSE_FILTER_PASS
	r.tooltip_text = tip
	parent.add_child(r)


func _tab_skill(body: Control, u) -> void:
	var uid: int = u.id
	var s = VK.SECT[u.sect]
	var a: Dictionary = s.active
	if u.realm >= 1:
		_skill_line(body, "[color=#f0c96a]◆ Chủ động:[/color] [b]%s[/b]" % a.name, a.desc)
	else:
		_skill_line(body, "[color=%s]◇ Chủ động (mở ở Trúc Cơ): %s[/color]" % [MUTED, a.name], a.desc)
	for sk in u.skills:
		_skill_line(body, "[color=#f0c96a]◆ Bị động:[/color] [b]%s[/b] [color=%s]— %s[/color]" % [s.skills[sk][0], MUTED, s.skills[sk][1]], s.skills[sk][1])
	if u.realm == 2:
		_skill_line(body, "[color=#f0c96a]◆ Thần thông:[/color] [b]%s[/b]" % s.ult[0], s.ult[1])
	if u.realm == 0 and u.skills.size() < 2:
		var other: String = "b" if u.skills.has("a") else "a"
		_skill_line(body, "[color=%s]◇ Bị động mới ở Trúc Cơ: %s[/color]" % [MUTED, s.skills[other][0]], s.skills[other][1])
	if u.pending:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		body.add_child(hb)
		hb.add_child(label("Đột phá! Chọn:", 12, Color(1, 0.85, 0.45)))
		for sk in ["a", "b"]:
			if u.skills.has(sk):
				continue
			var skk: String = sk
			var b := primary(btn(s.skills[sk][0], func():
				sfx.play("unlock")
				act(func(): G.learn_skill(uid, skk))))
			b.tooltip_text = s.skills[sk][1]
			hb.add_child(b)


func _tab_merge(body: Control, u, mates: Array) -> void:
	var uid: int = u.id
	if mates.is_empty():
		body.add_child(label("Chưa có ai hợp được. Khai quẻ thêm đệ tử.", 12, Color(0.66, 0.6, 0.54)))
		return
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 4)
	body.add_child(fl)
	for d in mates:
		var did: int = d.id
		var pre: Dictionary = G.merge_preview(uid, did)
		var outcome := "tu vi %d (+%d%%)" % [pre.pts_to, pre.pct_to]
		if pre.realm_to > pre.realm_from:
			outcome = "Đột phá %s" % pre.name_to
		var tag := "" if d.sect == u.sect else " · khác môn"
		var b := btn("+ %s %s (tu vi %d) → %s%s" % [VK.SECT[d.sect].name, d.el, d.pts, outcome, tag], func(): _on_merge(uid, did))
		b.tooltip_text = "\n".join(Game.merge_preview_lines(pre))
		if pre.realm_to > pre.realm_from:
			b.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
		fl.add_child(b)
	body.add_child(label("Hoặc kéo đệ tử khác thả vào ô \"Hợp\" trên đầu người này.", 11, Color(0.66, 0.6, 0.54)))


func _tab_el(body: Control, u) -> void:
	var uid: int = u.id
	var cost: int = G.chuyen_linh_can_cost(u)
	var used: bool = u.ch_wave == G.wave
	body.add_child(rich("[b]Chuyển linh căn[/b] [color=%s]· %s%s[/color]" % [MUTED, "miễn phí (Căn Cốt)" if cost == 0 else "2 ◆, 1 lần/đợt", " — đã dùng" if used else ""], 12))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	body.add_child(hb)
	var lane: Array = G.lane_els()
	for e in VK.ELS:
		if e == u.el:
			continue
		var el: String = e
		var good := lane.any(func(we): return VK.KHAC[el] == we)
		var b := btn(el + (" ✓" if good else ""), func(): act(func(): G.chuyen_linh_can(uid, el)), G.stones >= cost and not used)
		b.add_theme_color_override("font_color", VK.EL_COLOR[el])
		b.custom_minimum_size.x = 96
		if good:
			b.add_theme_stylebox_override("normal", box(C_PANEL2, Color(0.5, 0.86, 0.6), 2, 6, 8))
		hb.add_child(b)
```

- [ ] **Step 4: Sửa các chỗ gọi cũ**

Trong `render_play()`:
- xoá 4 dòng: `prep_bottom.visible = not in_battle`, `battle_bottom.visible = in_battle`, `if in_battle:` và `_render_status(bview.battle)` ngay dưới;
- ở cuối hàm, thay

```gdscript
	if not in_battle:
		_render_sel()
```

bằng:

```gdscript
	_render_bar()
```

Trong `_process`, thay dòng `b_log.text = "\n".join(b.log_lines.slice(0, 6))` bằng:

```gdscript
		if bar_log != null:
			bar_log.text = "\n".join(b.log_lines.slice(0, 3))
```

Tìm mọi chỗ còn dùng `sel_box`, `prep_bottom`, `battle_bottom`, `b_status`, `b_log`, `_render_sel`, `_render_status`:

```powershell
Select-String -Path D:\projects\VanKiep\godot\scripts\main.gd -Pattern "sel_box|prep_bottom|battle_bottom|b_status|b_log|_render_sel|_render_status"
```

Expected: không còn dòng nào. Nếu còn (ví dụ trong `_on_merge` hay `act`), đổi thành `_render_bar()`.

- [ ] **Step 5: Ảnh chụp**

Mở rộng `ui_shot.gd`: thay khối `22:` bằng các khối sau (đánh lại số khung):

```gdscript
		22:
			snap("prep_unit_skill")
			main.sel_tab = "merge"
			main.render_play()
		28:
			snap("prep_unit_merge")
			main.sel_tab = "el"
			main.render_play()
		34:
			snap("prep_unit_el")
			main.sel_tab = "skill"
			main.start_battle()
```

và đổi `90:` → `100:`, `96:` → `106:`. Chạy như Task 4 Step 7. Expected:
- `ui_prep_none.png`: thanh dưới hiện "Đội hình: 2 đệ tử trên sân · khắc …" + dòng hướng dẫn.
- `ui_prep_unit_skill/merge/el.png`: khối trái (ảnh, tên, cảnh giới, thanh tu vi, ♥/⚔/tầm), 3 tab, khối phải "Tán công +1 ◆"; tab Hợp thành có nút "+ Kiếm tu … → tu vi 2 (+25%) · khác môn".
- `ui_battle.png`: thanh dưới có "Linh mạch mất", 3 dòng diễn biến, ⓘ. Không có bảng 3 khung cũ.
- Mọi thứ nằm gọn trong 1080px, không bị cắt.

- [ ] **Step 6: Checkpoint** — `sim_test.gd`, `ui_test.gd` đều `FAILS: 0`.

---

### Task 7: Thanh trên cùng

**Files:**
- Modify: `godot/scripts/main.gd` (biến `p_wave`, `p_res`, `prep_ctrls`, `battle_ctrls`, `b_time`; `_build_play` đoạn header khoảng dòng 495–533; `_render_header`; `_process`; `render_play`)

- [ ] **Step 1: Thay biến header**

Thay các dòng:

```gdscript
var p_wave: RichTextLabel
var p_res: RichTextLabel
var prep_ctrls: HBoxContainer
var battle_ctrls: HBoxContainer
var btn_boi: Button
var b_time: Label
```

bằng:

```gdscript
var p_wave: Label # "Đợt 1/6 ●○○○○○"
var p_phase: Label # nhãn pha CHUẨN BỊ / GIAO CHIẾN · 12.4s
var p_stones: Label
var vein_bar: ProgressBar
var p_veins: Label
var p_relics: Label
var btn_boi: Button
var gear: MenuButton
var last_stones := -1
var last_veins := -1
```

- [ ] **Step 2: Dựng header mới**

Trong `_build_play`, thay toàn bộ đoạn từ `p_wave = rich("", 16)` tới hết `hdr.add_child(_mute_button())` bằng:

```gdscript
	p_wave = label("", 16, C_GOLD)
	p_wave.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(p_wave)
	p_phase = label("", 12, C_GOLD)
	p_phase.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(p_phase)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp1)
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 10)
	res.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(res)
	p_stones = label("", 18)
	p_stones.tooltip_text = "Linh thạch: tiền duy nhất trong ván"
	p_stones.mouse_filter = MOUSE_FILTER_STOP
	res.add_child(p_stones)
	res.add_child(label("   ♥", 16, Color(0.94, 0.48, 0.42)))
	vein_bar = ProgressBar.new()
	vein_bar.show_percentage = false
	vein_bar.custom_minimum_size = Vector2(140, 12)
	vein_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	vein_bar.pivot_offset = Vector2(70, 6)
	res.add_child(vein_bar)
	p_veins = label("", 18)
	res.add_child(p_veins)
	p_relics = label("", 12, C_GOLD)
	res.add_child(p_relics)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp2)
	btn_boi = btn("Bồi linh mạch · 2◆ → +2♥", func(): act(G.boi_linh_mach))
	hdr.add_child(btn_boi)
	gear = MenuButton.new()
	gear.text = "⚙"
	gear.add_theme_font_size_override("font_size", 18)
	var pm := gear.get_popup()
	pm.add_item(_mute_text(), 0)
	pm.add_item("Về màn chính (bỏ ván)", 1)
	pm.id_pressed.connect(func(id):
		if id == 0:
			_toggle_mute()
			pm.set_item_text(0, _mute_text())
		elif id == 1:
			show_screen("home"))
	hdr.add_child(gear)
```

(Xoá cả `prep_ctrls`, `battle_ctrls`, `b_time` cùng các dòng `add_child` liên quan nếu còn sót.)

- [ ] **Step 3: Viết lại `_render_header`**

Thay toàn bộ hàm `_render_header()` bằng:

```gdscript
func _render_header() -> void:
	var dots := ""
	for i in 6:
		dots += "●" if i < G.wave else "○"
	p_wave.text = "Đợt %d/6  %s" % [G.wave, dots]
	var b = bview.battle
	if b != null:
		p_phase.text = " GIAO CHIẾN · %.1fs " % b.t
		p_phase.add_theme_color_override("font_color", Color(0.91, 0.34, 0.29))
		p_phase.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), C_RED, 1, 4, 3))
	else:
		p_phase.text = " CHUẨN BỊ "
		p_phase.add_theme_color_override("font_color", C_GOLD)
		p_phase.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), C_GOLD, 1, 4, 3))
	p_stones.text = "◆ %d/%d" % [G.stones, G.stone_cap]
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d/%d" % [v, G.vein_max]
	vein_bar.max_value = G.vein_max
	vein_bar.value = v
	var low := PlayUI.low_veins(v, G.vein_max)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.91, 0.34, 0.29) if low else Color(0.44, 0.81, 0.54)
	fill.set_corner_radius_all(3)
	vein_bar.add_theme_stylebox_override("fill", fill)
	p_veins.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5) if low else C_TEXT)
	p_relics.text = " · ".join(G.relics.map(func(r): return VK.RELICS[r][0])) if not G.relics.is_empty() else ""
	# nháy khi tài nguyên đổi; rung thanh linh mạch khi mất linh mạch
	if last_stones >= 0 and G.stones != last_stones:
		p_stones.modulate = Color(0.5, 1.0, 0.6) if G.stones > last_stones else Color(1.0, 0.5, 0.45)
		create_tween().tween_property(p_stones, "modulate", Color.WHITE, 0.5)
	if last_veins >= 0 and v < last_veins:
		var tw := create_tween()
		for a in [-3.0, 3.0, -2.0, 0.0]:
			tw.tween_property(vein_bar, "rotation_degrees", a, 0.05)
	last_stones = G.stones
	last_veins = v
	btn_boi.disabled = G.stones < 2 or G.veins >= G.vein_max or b != null
	btn_boi.visible = true
```

Trong `start_run()` thêm trước `show_screen("play")`:

```gdscript
	last_stones = -1
	last_veins = -1
```

- [ ] **Step 4: Sửa các chỗ gọi**

Trong `render_play()`: xoá `prep_ctrls.visible = not in_battle`, `battle_ctrls.visible = in_battle`, và dòng `btn_boi.disabled = G.stones < 2 or G.veins >= G.vein_max` (đã chuyển vào `_render_header`).

Trong `_process`: xoá dòng `b_time.text = "%.1fs" % b.t` (đồng hồ nằm trong `_render_header`, vốn đã được gọi mỗi khung lúc giao chiến).

Kiểm tra sót:

```powershell
Select-String -Path D:\projects\VanKiep\godot\scripts\main.gd -Pattern "prep_ctrls|battle_ctrls|b_time|p_res"
```

Expected: không còn dòng nào.

`_mute_button()` vẫn dùng ở màn chính (dòng ~337) — giữ nguyên hàm đó và `mute_btns`.

- [ ] **Step 5: Ảnh chụp** — chạy `ui_shot.gd` (Task 4 Step 7). Expected: thanh trên có "Đợt 1/6 ●○○○○○", nhãn "CHUẨN BỊ" viền vàng (giao chiến: "GIAO CHIẾN · x.xs" viền đỏ), "◆ 8/12", thanh linh mạch xanh + "20/20", nút "Bồi linh mạch · 2◆ → +2♥" (mờ vì linh mạch đầy), nút ⚙. Bấm ⚙ trong game thật: thấy "Âm thanh: Bật" và "Về màn chính (bỏ ván)".

- [ ] **Step 6: Checkpoint** — `sim_test.gd`, `ui_test.gd` đều `FAILS: 0`.

---

### Task 8: Kiểm tra tổng và cập nhật đặc tả

**Files:**
- Modify: `godot/tests/ui_shot.gd` (thêm trạng thái đang kéo)
- Modify: `van-kiep-dac-ta.md` (mục "Chiến đấu", gạch đầu dòng "Màn chuẩn bị" và "Giao chiến")

- [ ] **Step 1: Bản cuối của `ui_shot.gd` (thêm trạng thái đang kéo)**

Ghi đè toàn bộ `godot/tests/ui_shot.gd` bằng:

```gdscript
extends SceneTree
## Chụp các trạng thái màn chơi: godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd
## Ảnh ghi vào user://ui_<tên>.png (%APPDATA%\Godot\app_userdata\Cultivation Slots\).

var main
var f := 0
var k


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func snap(name: String) -> void:
	root.get_texture().get_image().save_png("user://ui_%s.png" % name)


func _process(_d: float) -> bool:
	f += 1
	match f:
		10:
			main.start_run()
			var G = main.G
			k = G.make_unit("kiem")
			G.units.append(k)
			G.place(k.id, 2.0, 0.5)
			G.sel = -1
			main.render_play()
		16:
			snap("prep_none")
			main.G.sel = main.G.units[0].id
			main.sel_tab = "skill"
			main.render_play()
		22:
			snap("prep_unit_skill")
			main.sel_tab = "merge"
			main.render_play()
		28:
			snap("prep_unit_merge")
			main.sel_tab = "el"
			main.render_play()
		34:
			snap("prep_unit_el")
			main.sel_tab = "skill"
			main.G.sel = -1
			main.render_play()
			# giả lập đang kéo Thể tu ra chỗ trống
			var bv = main.bview
			var data := {"unit": main.G.units[0].id, "from_field": true}
			bv.force_drag(data, null)
			bv._can_drop_data(Vector2(bv.xp(1.5), bv.gy(1.5) - 20), data)
		40:
			snap("dragging")
			main.bview.get_viewport().gui_cancel_drag()
		44:
			main.start_battle()
		110:
			snap("battle")
			main.bview.skip()
		116:
			snap("battle_end")
			return true
	return false
```

Expected `ui_dragging.png`: vùng xếp quân tô vàng, vạch "giữa sân", trục số 0–10, ô "Hợp" trên đầu Kiếm tu, bóng ở vị trí 1.5; nút "VÀO TRẬN" ẩn.

- [ ] **Step 2: Chạy ở hai độ phân giải**

```powershell
$gw = (Get-Command Godot_v4.7.2-stable_win64.exe).Source
& $gw --path D:\projects\VanKiep\godot --resolution 1920x1080 -s res://tests/ui_shot.gd 2>&1 | Select-String "SCRIPT ERROR|Parse"
New-Item -ItemType Directory -Force D:\projects\VanKiep\output\2026-12-02_ui_layout\1920x1080 | Out-Null
Copy-Item "$env:APPDATA\Godot\app_userdata\Cultivation Slots\ui_*.png" D:\projects\VanKiep\output\2026-12-02_ui_layout\1920x1080
& $gw --path D:\projects\VanKiep\godot --resolution 1280x720 -s res://tests/ui_shot.gd 2>&1 | Select-String "SCRIPT ERROR|Parse"
New-Item -ItemType Directory -Force D:\projects\VanKiep\output\2026-12-02_ui_layout\1280x720 | Out-Null
Copy-Item "$env:APPDATA\Godot\app_userdata\Cultivation Slots\ui_*.png" D:\projects\VanKiep\output\2026-12-02_ui_layout\1280x720
```

Xem từng ảnh ở cả hai thư mục. Expected: không có chữ bị cắt, thanh dưới không tràn khỏi màn, sân không đè lên dải yêu triều hay thanh dưới.

- [ ] **Step 3: Kiểm tra thủ công trong game** (người dùng hoặc người thực thi chạy game thật):

```powershell
& (Get-Command Godot_v4.7.2-stable_win64.exe).Source --path D:\projects\VanKiep\godot
```

Danh sách: khai quẻ → đệ tử mới ra sân, kéo đệ tử trên sân rơi đúng chỗ thả; kéo đổi chỗ hai người; thả vào ô "Hợp" để hợp thành; nút "Vào trận" ẩn khi kéo; vào trận → 1×/2×/4×/Bỏ qua chạy; hết đợt → "Tiếp tục →" trên sân; dải yêu triều đếm ngược; ⚙ → Âm thanh bật/tắt.

- [ ] **Step 4: Cập nhật đặc tả**

Trong `van-kiep-dac-ta.md`, mục `## Chiến đấu`, thay hai gạch đầu dòng đầu (bắt đầu bằng `- **Màn chuẩn bị**` và `- **Giao chiến**`) bằng:

```markdown
- **Màn chuẩn bị**: thanh trên hiện đợt (6 chấm tiến độ), nhãn pha CHUẨN BỊ, linh thạch, thanh linh mạch, nút Bồi linh mạch và menu ⚙. Cột trái là Tông Môn Chiêu Mộ; đệ tử chiêu mộ ra sân ngay. Cột giữa: dải yêu triều (mỗi nhóm yêu một thẻ: số lượng, hành, hành khắc chế; chọn đệ tử thì nhóm bị khắc viền xanh, nhóm khắc lại viền đỏ), sân đấu phóng theo cửa sổ, nút "Vào trận" lớn ở góc dưới phải sân, và thanh đệ tử gọn (chỉ số, 3 tab Kĩ năng / Hợp thành / Linh căn, Tán công). Vùng xếp quân, vạch giữa sân và trục vị trí chỉ hiện khi đang kéo đệ tử.
- **Giao chiến** diễn ra trên cùng màn chơi: nhãn pha GIAO CHIẾN kèm đồng hồ, cụm tốc độ 1×/2×/4×/Bỏ qua ở góc sân, dải yêu triều đếm số yêu còn lại, thanh dưới hiện linh mạch mất, yêu lọt qua và 3 dòng diễn biến mới nhất (chú giải màu trong ⓘ). Hết đợt hiện nút "Tiếp tục" ở góc sân.
```

- [ ] **Step 5: Checkpoint cuối**

```powershell
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/sim_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
& $g --headless --path D:\projects\VanKiep\godot -s res://tests/ui_test.gd 2>&1 | Select-String "FAIL|SCRIPT ERROR|Parse"
```

Expected: mỗi lệnh chỉ `FAILS: 0`.
