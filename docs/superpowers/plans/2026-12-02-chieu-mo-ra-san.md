# Chiêu mộ thẳng ra sân + hiệu ứng triệu hồi — Kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bỏ Tàng Kinh Các. Khai quẻ trúng thì đệ tử ra sân ngay ở chỗ trống đầu tiên, kèm hiệu ứng triệu hồi pixelfx tô màu theo linh căn. Đây là **mục 2b** của `docs/superpowers/specs/2026-12-02-roguelite-mo-rong-design.md`.

**Architecture:**
- Logic nằm ở `game.gd`: thêm `free_spot()`, `recruit()` trả về đệ tử và đặt người đó lên sân, `steps[].recruit_ids`. Xoá `roster()`, `to_roster()`, `roster_cap`.
- Hiệu ứng nằm trong một Control riêng `summon_fx.gd`, gắn làm con của sân (`battle_view.gd`) với lọc *nearest*. Đây chỉ là phần hình ảnh, không đụng vào sim nên tính tất định giữ nguyên.
- `main.gd` bỏ bảng Tàng Kinh Các, và báo cho hiệu ứng biết ai vừa được chiêu mộ, từ ô nào trên bàn quay.

**Tech Stack:**
- Godot 4.7.2, GDScript. UI dựng hoàn toàn bằng code, script nạp bằng `preload` thành const, không dùng `class_name`.
- Node 18+ để chạy công cụ xuất ảnh của pixelfx (giấy phép MIT).

**Quy ước chung:**
- Chạy lệnh bằng Git Bash từ thư mục gốc `D:/projects/VanKiep`. Đặt biến một lần:
  ```bash
  GODOT="$(ls /c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/*console.exe)"
  ```
- Chạy test: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|ERROR|SCRIPT"`. Kết quả mong đợi: dòng cuối `FAILS: 0`, không có `ERROR` hay `SCRIPT ERROR`.
- Dự án **chưa là git repo**, nên bước "Commit" thay bằng **Checkpoint**: chạy đủ bộ test và ghi kết quả. Nếu chủ dự án `git init` trước khi làm, thì commit ở đúng các checkpoint với message ghi trong bước.
- Comment và chuỗi hiển thị viết bằng tiếng Việt, theo phong cách các file hiện có.

---

## Bản đồ file

| File | Việc |
|---|---|
| `godot/scripts/game.gd` | Sửa: `free_spot()`, `recruit()` ra sân, `recruit_ids` trong `steps`, `place()` khi đè người, xoá `roster_cap`/`roster()`/`to_roster()` |
| `godot/scripts/data.gd` | Sửa: xoá `ROSTER_CAP` |
| `godot/scripts/meta.gd` | Sửa: xoá modifier `roster_cap` và hiệu ứng `roster.cap` |
| `godot/data/skill_tree.json` | Sửa: nút `moc.tang_kinh_mo_rong` đổi thành +3 linh mạch đầu ván |
| `godot/scripts/summon_fx.gd` | **Tạo**: Control vẽ hiệu ứng triệu hồi (đốm sáng bay, trận pháp pixelfx, độ hiện của nhân vật) |
| `godot/scripts/battle_view.gd` | Sửa: gắn `summon_fx`, làm mờ hoặc ẩn đệ tử đang được triệu hồi, đổi chữ |
| `godot/scripts/main.gd` | Sửa: bỏ bảng Tàng Kinh Các và kéo thả thẻ, gọi hiệu ứng triệu hồi, thêm "Trên sân: N" |
| `tools/export_summon_fx.mjs` | **Tạo**: xuất 5 sprite sheet pixelfx theo linh căn |
| `godot/assets/fx/summon_{kim,moc,thuy,hoa,tho}.png/.json`, `LICENSE-pixelfx.txt` | **Tạo** (sinh bởi công cụ) |
| `godot/tests/sim_test.gd`, `godot/tests/balance.gd`, `godot/tests/shot.gd` | Sửa: test mới, bot bỏ bước xếp từ Tàng Kinh Các |
| `van-kiep-dac-ta.md`, `cay-ky-nang-dac-ta.md` | Sửa: đặc tả theo luật mới |

---

### Task 1: Chiêu mộ ra sân ở chỗ trống đầu tiên (logic)

**Files:**
- Modify: `godot/scripts/game.gd` (khoảng dòng 14, 60–76, 101–109, 225, 232, 256–267, 291–331)
- Modify: `godot/scripts/data.gd:80`
- Test: `godot/tests/sim_test.gd` (chèn ngay sau dòng `check(g.on_field().size() == 10, "Không giới hạn số đệ tử trên sân")`)

- [ ] **Step 1: Viết test (sẽ đỏ)**

Chèn ngay sau dòng `check(g.on_field().size() == 10, "Không giới hạn số đệ tử trên sân")` trong `godot/tests/sim_test.gd`:

```gdscript

	print("== Chiêu mộ thẳng ra sân")
	var gr = Game.new(31)
	var n0: int = gr.units.size()
	var r1 = gr.recruit("kiem")
	check(gr.units.size() == n0 + 1 and is_equal_approx(r1.pos, 2.0) and is_equal_approx(r1.row, 1.0), "Đệ tử mới ra sân ngay ở chỗ trống đầu tiên (2,0; độ sâu 1,0)")
	var r2 = gr.recruit("loi")
	check(is_equal_approx(r2.pos, 2.0) and is_equal_approx(r2.row, 0.4), "Người kế tiếp đứng cạnh theo độ sâu (2,0; 0,4)")
	for i in 3:
		gr.recruit("dan")
	var r6 = gr.recruit("the")
	check(is_equal_approx(r6.pos, 1.5) and is_equal_approx(r6.row, 1.0), "Hết 5 độ sâu ở 2,0 thì lùi về 1,5")
	check(gr.units.all(func(u): return u.pos >= 0.0), "Không còn ai ngoài sân (bỏ Tàng Kinh Các)")
	var gfull = Game.new(32)
	for i in 60:
		gfull.recruit("kiem")
	var last = gfull.units[gfull.units.size() - 1]
	check(gfull.units.size() == 61 and is_equal_approx(last.pos, 0.5) and is_equal_approx(last.row, 1.0), "Sân kín thì đứng tạm ở (0,5; 1,0), không mất người")
	var gs = Game.new(33)
	gs.stones = 99
	var found := false
	for i in 40:
		gs.spin()
		for st in gs.steps:
			if not st.recruit_ids.is_empty():
				found = true
				check(st.recruit_ids.size() == st.recruits.size(), "Bước rơi ghi id đệ tử mới (cho hiệu ứng triệu hồi)")
				for id in st.recruit_ids:
					check(gs.get_unit(id) != null and gs.get_unit(id).pos >= 0.0, "Đệ tử từ khai quẻ đứng trên sân")
		if found:
			break
	check(found, "Trong 40 lần khai quẻ có ít nhất một lần trúng")
	var gp = Game.new(34)
	var a1 = gp.recruit("kiem")
	var nb = gp.make_unit("loi")
	gp.units.append(nb)
	gp.place(nb.id, a1.pos, a1.row)
	check(nb.pos >= 0.0 and a1.pos >= 0.0 and not (is_equal_approx(a1.pos, nb.pos) and is_equal_approx(a1.row, nb.row)), "Thả người mới đè lên người cũ: người cũ dời sang chỗ trống, không biến mất")
```

- [ ] **Step 2: Chạy test, xác nhận đỏ**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|ERROR"`
Expected: lỗi script hoặc FAIL ở các test "Chiêu mộ thẳng ra sân", vì `recruit()` chưa trả về giá trị và chưa có `recruit_ids`.

- [ ] **Step 3: Thêm `free_spot()` vào `godot/scripts/game.gd`**

Chèn ngay trên dòng `func _occupant(p: float, row: float, except_id: int):`:

```gdscript
## Chỗ trống đầu tiên cho đệ tử mới: vị trí 2,0 lùi về 0,5 rồi tiến tới 5,0 (bước 0,5);
## mỗi vị trí thử độ sâu 1,0 → 0,4 → 1,6 → 0 → 2,0. "Trống" = không ai trong ±0,4 cả hai chiều (như _occupant).
## Sân kín thì trả về (0,5; 1,0). Thứ tự cố định → tất định.
const SPOT_POS := [2.0, 1.5, 1.0, 0.5, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0]
const SPOT_DEPTH := [1.0, 0.4, 1.6, 0.0, 2.0]


func free_spot() -> Vector2:
	for p in SPOT_POS:
		for d in SPOT_DEPTH:
			if _occupant(p, d, -1) == null:
				return Vector2(p, d)
	return Vector2(FIELD_MIN, 1.0)


```

- [ ] **Step 4: Sửa `recruit()` thành ra sân**

Thay toàn bộ hàm `recruit` (từ `func recruit(sect: String) -> void:` đến dòng `add_log("Chiêu mộ %s linh căn %s." % [VK.SECT[sect].name, u.el])`) bằng:

```gdscript
## Chiêu mộ: đệ tử mới ra sân ngay ở chỗ trống đầu tiên (không còn Tàng Kinh Các). Trả về đệ tử đó.
func recruit(sect: String) -> Dictionary:
	var u := make_unit(sect)
	stats.recruited += 1
	if wave <= 2:
		stats.early += 1
	var sp := free_spot()
	u.pos = sp.x
	u.row = sp.y
	units.append(u)
	sel = u.id
	add_log("Chiêu mộ %s linh căn %s → ra sân." % [VK.SECT[sect].name, u.el])
	return u
```

- [ ] **Step 5: Ghi `recruit_ids` vào từng bước rơi trong `spin()`**

Trong `spin()`, thay:

```gdscript
		var recs: Array = []
		for r in 3:
			var a: String = cur[r * 3]
			if a != "tap" and a == cur[r * 3 + 1] and a == cur[r * 3 + 2]:
				h.append(r)
				recs.append(a)
				recruit(a)
```

bằng:

```gdscript
		var recs: Array = []
		var rec_ids: Array = []
		for r in 3:
			var a: String = cur[r * 3]
			if a != "tap" and a == cur[r * 3 + 1] and a == cur[r * 3 + 2]:
				h.append(r)
				recs.append(a)
				rec_ids.append(recruit(a).id)
```

và thay dòng:

```gdscript
		steps.append({"grid": cur.duplicate(), "hits": h.duplicate(), "recruits": recs})
```

bằng:

```gdscript
		steps.append({"grid": cur.duplicate(), "hits": h.duplicate(), "recruits": recs, "recruit_ids": rec_ids})
```

- [ ] **Step 6: Đệ tử khởi đầu và đệ tử Song Tu đứng sẵn trên sân**

Trong `_init`, xoá hai dòng cuối:

```gdscript
	# xếp sẵn Thể tu ở đầu khu vực chuẩn bị
	u.pos = FIELD_MAX
```

và chèn ngay sau `u.starter = true`:

```gdscript
	u.pos = FIELD_MAX # Thể tu khởi đầu đứng ở giữa sân
```

Thay khối Song Tu:

```gdscript
		var extra := make_unit(VK.SECT_KEYS[rng.randi_range(0, 3)])
		units.append(extra)
```

bằng:

```gdscript
		var extra := make_unit(VK.SECT_KEYS[rng.randi_range(0, 3)])
		var sp := free_spot()
		extra.pos = sp.x
		extra.row = sp.y
		units.append(extra)
```

- [ ] **Step 7: Sửa `place()` khi đè lên người khác (không còn "lui về Tàng Kinh Các")**

Thay comment và khối `if occ != null:` trong `place()`:

```gdscript
## Đặt đệ tử tại vị trí p (0,5 → 5), độ sâu row (0 → 2), ở bất kỳ đâu. Không giới hạn số người.
## Đè lên người khác (quá gần cả ngang lẫn sâu): đang trên sân thì đổi chỗ, từ Tàng Kinh Các thì người kia lui về.
```
```gdscript
	if occ != null:
		if was_on:
			occ.pos = from
			occ.row = from_row
		else:
			occ.pos = -1.0
			add_log("%s lui về Tàng Kinh Các." % VK.SECT[occ.sect].name)
	u.pos = p
	u.row = row
```

bằng:

```gdscript
## Đặt đệ tử tại vị trí p (0,5 → 5), độ sâu row (0 → 2), ở bất kỳ đâu. Không giới hạn số người.
## Đè lên người khác (quá gần cả ngang lẫn sâu): hai người đổi chỗ; nếu người được đặt chưa đứng đâu
## (chỉ xảy ra trong test) thì người bị đè dời sang chỗ trống đầu tiên.
```
```gdscript
	u.pos = p
	u.row = row
	if occ != null:
		if was_on:
			occ.pos = from
			occ.row = from_row
		else:
			occ.pos = -1.0 # tạm rời sân để free_spot() không tính người này
			var sp := free_spot()
			occ.pos = sp.x
			occ.row = sp.y
```

- [ ] **Step 8: Xoá Tàng Kinh Các khỏi `game.gd` và `data.gd`**

Trong `godot/scripts/game.gd` xoá:
- dòng `var roster_cap := VK.ROSTER_CAP`
- dòng `	roster_cap += int(mods.get("roster_cap", 0))`
- hàm `roster()`, gồm 3 dòng: `func roster() -> Array:`, `	return units.filter(func(u): return u.pos < 0.0)` và dòng trống sau đó
- hàm `to_roster()` (từ `func to_roster(id: int) -> void:` đến `	u.pos = -1.0`, cùng dòng trống sau đó)

Trong `godot/scripts/data.gd` xoá dòng `const ROSTER_CAP := 6`.

Kiểm tra: `grep -n "roster\|ROSTER" godot/scripts/game.gd godot/scripts/data.gd`. Expected: không còn dòng nào.

- [ ] **Step 9: Chạy test**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|ERROR|SCRIPT"`
Expected: còn lỗi ở hàm bot `play()` (gọi `G.roster()`, sẽ sửa ở Task 3). Các test "Chiêu mộ thẳng ra sân" đã chạy tới thì PASS. Nếu lỗi bot chặn cả file thì làm luôn Step 1 của Task 3 rồi chạy lại.

- [ ] **Step 10: Checkpoint** — ghi lại kết quả test. Commit message (nếu có git): `feat: chiêu mộ ra sân ngay ở chỗ trống đầu tiên, bỏ Tàng Kinh Các trong logic`

---

### Task 2: Cây kĩ năng bỏ nút sức chứa Tàng Kinh Các

**Files:**
- Modify: `godot/scripts/meta.gd:113,130-131,166`
- Modify: `godot/data/skill_tree.json` (nút `moc.tang_kinh_mo_rong`)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test**

Chèn ngay sau khối test Task 1 (sau dòng `check(nb.pos >= 0.0 and ...`):

```gdscript
	var tree_txt := FileAccess.get_file_as_string("res://data/skill_tree.json")
	check(not tree_txt.contains("roster.cap"), "Cây kĩ năng không còn hiệu ứng sức chứa Tàng Kinh Các")
	var mt0 = Meta.new("")
	check(not mt0.mods().has("roster_cap"), "Modifier không còn roster_cap")
```

- [ ] **Step 2: Chạy test, xác nhận 2 test mới FAIL**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "Tàng Kinh Các|roster_cap"`
Expected: `FAIL Cây kĩ năng không còn hiệu ứng sức chứa Tàng Kinh Các` và `FAIL Modifier không còn roster_cap`.

- [ ] **Step 3: Sửa nút trong `godot/data/skill_tree.json`**

Thay:

```json
      "name": "Tàng Kinh Mở Rộng",
```
bằng
```json
      "name": "Thanh Mộc Hộ Mạch",
```

thay `"glyph": "藏",` bằng `"glyph": "脈",`, và thay:

```json
      "effects": [
        {
          "type": "roster.cap",
          "add": 1
        }
      ],
      "desc": "Tàng Kinh Các 7"
```

bằng:

```json
      "effects": [
        {
          "type": "start.resource",
          "resource": "linh_mach",
          "add": 3
        }
      ],
      "desc": "Linh mạch đầu ván +3"
```

Giữ nguyên `id` (`moc.tang_kinh_mo_rong`) để hồ sơ đã mở nút này vẫn hợp lệ, và giữ nguyên `icon`.

- [ ] **Step 4: Sửa `godot/scripts/meta.gd`**

- Trong `mods()`, xoá `"roster_cap": 0, ` khỏi dòng `"merge_bonus_first": 0, "roster_cap": 0, "start_unit": 0, "start_relic": 0,`, để dòng đó còn lại `"merge_bonus_first": 0, "start_unit": 0, "start_relic": 0,`.
- Xoá hai dòng:
  ```gdscript
  				"roster.cap":
  					m.roster_cap += int(e.add)
  ```
- Xoá dòng `	if m.roster_cap: out.append(["Sức chứa Tàng Kinh Các", "+%d" % m.roster_cap])`.

- [ ] **Step 5: Chạy test** — Expected: 2 test của Task 2 PASS (bot vẫn có thể lỗi cho tới Task 3).

- [ ] **Step 6: Checkpoint.** Commit message: `feat: thay nút Tàng Kinh Mở Rộng bằng Thanh Mộc Hộ Mạch (+3 linh mạch)`

---

### Task 3: Bot test và bot cân bằng không còn xếp từ Tàng Kinh Các

**Files:**
- Modify: `godot/tests/sim_test.gd` (hàm `play`)
- Modify: `godot/tests/balance.gd` (hàm `play`)

- [ ] **Step 1: Bỏ bước xếp quân trong cả hai bot**

Trong **cả** `godot/tests/sim_test.gd` **và** `godot/tests/balance.gd`, thay khối:

```gdscript
		# xếp hết lên sân: lần lượt hàng giữa → trên → dưới, từ giữa sân lùi về
		for p in [5.0, 4.0, 3.0, 2.0, 1.0]:
			for row in [1, 0, 2]:
				var r: Array = G.roster()
				if r.is_empty():
					break
				var taken := false
				for f in G.on_field():
					if f.row == row and absf(f.pos - p) < 0.5:
						taken = true
				if not taken:
					G.place(r[0].id, p, row)
```

bằng:

```gdscript
		# đệ tử tự ra sân khi chiêu mộ (không còn Tàng Kinh Các): bot giữ nguyên chỗ đứng
```

Trong `sim_test.gd`, sửa comment trên `func play(` từ `xếp kín sân từ giữa sân lùi về` thành `đệ tử tự ra sân`.

- [ ] **Step 2: Chạy toàn bộ test**

Run: `"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|ERROR|SCRIPT|tỷ lệ thắng"`
Expected: `FAILS: 0`. Ghi lại 2 dòng `tỷ lệ thắng` (cây trống, cây đầy) để báo chủ dự án, vì con số sẽ khác trước do chỗ đứng mặc định thay đổi.

- [ ] **Step 3: Checkpoint.** Commit message: `test: bot không còn xếp quân từ Tàng Kinh Các`

---

### Task 4: Xuất sprite sheet pixelfx cho hiệu ứng triệu hồi

**Files:**
- Create: `tools/export_summon_fx.mjs`
- Create (sinh ra): `godot/assets/fx/summon_{kim,moc,thuy,hoa,tho}.png`, `.json`, `godot/assets/fx/LICENSE-pixelfx.txt`
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test**

Chèn ngay sau khối test Task 2:

```gdscript
	print("== Hiệu ứng triệu hồi")
	for k in ["kim", "moc", "thuy", "hoa", "tho"]:
		check(ResourceLoader.exists("res://assets/fx/summon_%s.png" % k) and FileAccess.file_exists("res://assets/fx/summon_%s.json" % k), "Có sprite sheet triệu hồi linh căn " + k)
	check(FileAccess.file_exists("res://assets/fx/LICENSE-pixelfx.txt"), "Kèm giấy phép MIT của pixelfx")
```

- [ ] **Step 2: Chạy test, xác nhận 6 FAIL** — Expected: `FAIL Có sprite sheet triệu hồi linh căn kim` … và `FAIL Kèm giấy phép MIT của pixelfx`.

- [ ] **Step 3: Lấy pixelfx vào thư mục tạm (ngoài dự án)**

```bash
PFX="$(mktemp -d)/pixelfx"
git clone --depth 1 https://github.com/patch-gg/pixelfx.git "$PFX"
```

Expected: có `"$PFX/tools/render.mjs"`. Thư viện không cần `npm install` để xuất sheet, vì `esbuild` chỉ là devDependency dùng cho gallery.

- [ ] **Step 4: Tạo `tools/export_summon_fx.mjs`**

```js
// Xuất hiệu ứng triệu hồi (pixelfx arcane/magic-circle-cast, MIT) thành 5 sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_summon_fx.mjs <thư mục repo pixelfx>
// Kết quả: godot/assets/fx/summon_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";

const pfx = process.argv[2] ? resolve(process.argv[2]) : "";
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_summon_fx.mjs <pixelfx repo dir>");
  process.exit(1);
}
const out = resolve("godot/assets/fx");
mkdirSync(out, { recursive: true });

// Dải màu tối → sáng (8 màu như PAL.arcane gốc), theo màu linh căn trong data.gd (EL_COLOR).
const PAL = {
  kim: ["#1a1206", "#3a2a0c", "#6a4c12", "#a8781e", "#d9a23c", "#ffd77a", "#fff4c8", "#ffffff"],
  moc: ["#06140a", "#0c2e16", "#175a2a", "#2a8a48", "#3fa772", "#8fe0a8", "#d8ffe4", "#ffffff"],
  thuy: ["#06101e", "#0c2240", "#164a80", "#2a72c0", "#4aa3e8", "#8fd0ff", "#d8f0ff", "#ffffff"],
  hoa: ["#1e0606", "#40100c", "#7a1a10", "#c0381a", "#e8574a", "#ff9a6a", "#ffe0c8", "#ffffff"],
  tho: ["#140c06", "#2e1c0c", "#5a3818", "#8a5a2a", "#c08a52", "#e8c08a", "#fff0d8", "#ffffff"],
};

for (const [key, palette] of Object.entries(PAL)) {
  const tmp = mkdtempSync(join(tmpdir(), "pfx-"));
  execFileSync(process.execPath, [
    join(pfx, "tools", "render.mjs"), "arcane/magic-circle-cast",
    "--sheet", "--no-actor", "--out", tmp, "--opts", JSON.stringify({ palette }),
  ], { cwd: pfx, stdio: "inherit" });
  const dir = join(tmp, "arcane", "magic-circle-cast");
  copyFileSync(join(dir, "magic-circle-cast.png"), join(out, `summon_${key}.png`));
  copyFileSync(join(dir, "magic-circle-cast.json"), join(out, `summon_${key}.json`));
}

// Giấy phép MIT + ghi công (pixelfx của Patch; sim.js chuyển thể từ Sprite Fusion — Hugo Duprez)
const lic = readFileSync(join(pfx, "LICENSE"), "utf8") + "\n\n" + readFileSync(join(pfx, "NOTICE.md"), "utf8");
writeFileSync(join(out, "LICENSE-pixelfx.txt"),
  "Hiệu ứng triệu hồi trong thư mục này xuất từ pixelfx (https://github.com/patch-gg/pixelfx), effect arcane/magic-circle-cast, tô lại màu.\n\n" + lic);
console.log("ok →", out);
```

- [ ] **Step 5: Chạy công cụ và cho Godot import**

```bash
node tools/export_summon_fx.mjs "$PFX"
"$GODOT" --headless --path godot --import 2>&1 | grep -i error
ls godot/assets/fx
```

Expected:
- Không có dòng lỗi.
- `godot/assets/fx` có `LICENSE-pixelfx.txt`, cùng `summon_hoa/kim/moc/tho/thuy` dạng `.json`, `.png` và `.png.import`.
- Mỗi file PNG cỡ 2400×2200 (12 cột × 10 hàng, khung 200×220, 118 khung).

- [ ] **Step 6: Chạy test** — Expected: 6 test "Hiệu ứng triệu hồi" PASS, `FAILS: 0`.

- [ ] **Step 7: Checkpoint.** Commit message: `feat: xuất sprite sheet triệu hồi pixelfx theo 5 linh căn`

---

### Task 5: Control `summon_fx.gd`

**Files:**
- Create: `godot/scripts/summon_fx.gd`
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test**

Chèn ngay sau khối test Task 4:

```gdscript
	var SummonFx = load("res://scripts/summon_fx.gd")
	var shq: Dictionary = SummonFx.sheet("Thủy")
	check(shq.get("frames", 0) == 118 and shq.get("cols", 0) == 12 and shq.get("fw", 0) == 200, "Đọc được khung hình sprite sheet pixelfx")
	var sfx_t = SummonFx.new()
	sfx_t.hide_unit(7)
	check(sfx_t.reveal(7) == 0.0 and sfx_t.reveal(8) == 1.0, "Đệ tử chờ triệu hồi bị ẩn, người khác hiện bình thường")
	sfx_t.spawn(7, "Kim", 2.0, 1.0, Vector2.ZERO)
	sfx_t.items[0].t = 0.2
	check(sfx_t.reveal(7) == 0.0, "Lúc đốm sáng còn bay: chưa hiện")
	sfx_t.items[0].t = 0.4 + 1.0
	check(is_equal_approx(sfx_t.reveal(7), 1.0), "Khi cột sáng lên đỉnh: hiện đủ")
	check(sfx_t.duration("Kim") > 2.0 and sfx_t.duration("Kim") < 2.6, "Hiệu ứng dài khoảng 2 giây (phát ×2)")
	sfx_t.free()
```

- [ ] **Step 2: Chạy test, xác nhận lỗi** — Expected: `SCRIPT ERROR`/lỗi tải vì chưa có `res://scripts/summon_fx.gd`.

- [ ] **Step 3: Tạo `godot/scripts/summon_fx.gd`**

```gdscript
extends Control
## Hiệu ứng triệu hồi đệ tử mới trên sân (đặc tả mục 2b):
## 1) đốm sáng màu linh căn bay từ ô trúng trên bàn quay xuống chỗ đứng (FLY giây),
## 2) trận pháp pixelfx arcane/magic-circle-cast (tô màu theo linh căn) phát ở chân chỗ đứng, nhanh ×SPEED,
## 3) nhân vật hiện dần khi cột sáng lên đỉnh (khung REVEAL_FROM → REVEAL_TO), kèm âm "recruit".
## Chỉ là hình ảnh: không đụng sim (game.gd) nên tất định giữ nguyên.
## Thiếu sprite sheet thì vẫn chạy: chỉ vẽ đốm sáng + vòng sáng đơn giản.

const VK = preload("res://scripts/data.gd")
const FLY := 0.4
const SPEED := 2.0 # hiệu ứng gốc 3,9 s → ~2 s
const SRC_FPS := 30.0
const REVEAL_FROM := 40
const REVEAL_TO := 55
const DEFAULT_FRAMES := 118
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng xp/gy/sc và snd
var hidden := {} # id → true: đã có trong game nhưng chưa tới lượt triệu hồi
var items: Array = [] # {id, el, pos, depth, from, t, sounded}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của một linh căn: {tex, fw, fh, cols, frames, fps, pivot}; rỗng nếu chưa xuất.
static func sheet(el: String) -> Dictionary:
	var key: String = EL_KEY.get(el, "kim")
	if _sheets.has(key):
		return _sheets[key]
	var base := "res://assets/fx/summon_%s" % key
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


## Ẩn đệ tử vừa thêm vào game cho tới khi hiệu ứng của người đó chạy.
func hide_unit(id: int) -> void:
	hidden[id] = true


## Bắt đầu triệu hồi. from: điểm xuất phát theo toạ độ cục bộ của sân (thường là tâm ô trúng trên bàn quay).
func spawn(id: int, el: String, pos: float, depth: float, from: Vector2) -> void:
	hidden[id] = true
	items.append({"id": id, "el": el, "pos": pos, "depth": depth, "from": from, "t": 0.0, "sounded": false})


## Độ hiện của đệ tử: 0 = ẩn, 1 = hiện đủ. Ai không có hiệu ứng thì 1.
func reveal(id: int) -> float:
	for it in items:
		if it.id == id:
			var f: float = (float(it.t) - FLY) * SRC_FPS * SPEED
			return clampf((f - REVEAL_FROM) / float(REVEAL_TO - REVEAL_FROM), 0.0, 1.0)
	return 0.0 if hidden.has(id) else 1.0


## Tổng thời gian một lần triệu hồi (giây).
func duration(el: String) -> float:
	var frames: int = int(sheet(el).get("frames", DEFAULT_FRAMES))
	return FLY + float(frames) / (SRC_FPS * SPEED)


func busy() -> bool:
	return not items.is_empty()


func clear_all() -> void:
	items.clear()
	hidden.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if items.is_empty():
		return
	for it in items:
		it.t += minf(delta, 0.1)
		if not it.sounded and reveal(it.id) > 0.0:
			it.sounded = true
			if view != null:
				view.snd("recruit", randf_range(0.95, 1.05))
	for it in items:
		if it.t >= duration(it.el):
			hidden.erase(it.id)
	items = items.filter(func(it): return it.t < duration(it.el))
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	for it in items:
		var foot := Vector2(view.xp(it.pos), view.gy(it.depth))
		var col: Color = VK.EL_COLOR.get(it.el, Color.WHITE)
		if it.t < FLY:
			var k: float = it.t / FLY
			var mid: Vector2 = (it.from + foot) / 2.0 + Vector2(0, -120)
			var p: Vector2 = it.from.lerp(mid, k).lerp(mid.lerp(foot, k), k)
			draw_circle(p, 14.0, Color(col, 0.25))
			draw_circle(p, 6.0, Color(col.lightened(0.5), 0.95))
			continue
		var sh := sheet(it.el)
		if sh.is_empty():
			var a: float = 1.0 - clampf(it.t - FLY, 0.0, 1.0)
			draw_arc(foot, 30.0, 0, TAU, 32, Color(col, a), 3.0)
			continue
		var f: int = mini(int((it.t - FLY) * float(sh.fps) * SPEED), int(sh.frames) - 1)
		var src := Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
		var s: float = view.sc(it.depth) * 0.9
		var dst := Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s)
		draw_texture_rect_region(sh.tex, dst, src)
```

- [ ] **Step 4: Chạy test** — Expected: 5 test của Task 5 PASS, `FAILS: 0`.

- [ ] **Step 5: Checkpoint.** Commit message: `feat: Control hiệu ứng triệu hồi (pixelfx + đốm sáng + hiện dần)`

---

### Task 6: Gắn hiệu ứng vào sân và bỏ Tàng Kinh Các khỏi giao diện

**Files:**
- Modify: `godot/scripts/battle_view.gd` (const, `_ready`, `start`, `_draw_prep`)
- Modify: `godot/scripts/main.gd` (biến, dựng màn chơi, `_render_header`, `render_play`, `_render_sel`, `do_spin`, `_play_cascade`, các hàm kéo thả thẻ)
- Modify: `godot/tests/shot.gd:39-44`

- [ ] **Step 1: `battle_view.gd` — gắn `summon_fx`**

Dưới dòng `const Game = preload("res://scripts/game.gd")` thêm:

```gdscript
const SummonFx = preload("res://scripts/summon_fx.gd")
```

Dưới dòng `var par := Vector2.ZERO` thêm:

```gdscript
var summon_fx = null # hiệu ứng triệu hồi (summon_fx.gd), vẽ đè lên sân với lọc nearest
```

Trong `_ready()`, thêm vào cuối hàm:

```gdscript
	summon_fx = SummonFx.new()
	summon_fx.view = self
	add_child(summon_fx)
```

Trong `start(b)`, thêm dòng đầu tiên của hàm:

```gdscript
	summon_fx.clear_all() # vào trận thì mọi đệ tử hiện đủ
```

- [ ] **Step 2: `battle_view.gd` — ẩn hoặc làm mờ đệ tử đang được triệu hồi, đổi chữ**

Trong `_draw_prep()`, thay:

```gdscript
		var a := 0.45 if dragging and u.id == drag_id else 1.0
```

bằng:

```gdscript
		var a := (0.45 if dragging and u.id == drag_id else 1.0) * summon_fx.reveal(u.id)
		if a <= 0.0:
			continue # chưa tới lượt triệu hồi
```

Thay `ctext("Kéo đệ tử từ Tàng Kinh Các vào đây", z.get_center(), 13, Color(0.93, 0.88, 0.8))` bằng `ctext("Khai quẻ để chiêu mộ đệ tử", z.get_center(), 13, Color(0.93, 0.88, 0.8))`.

Thay `var swap_txt := "Đổi chỗ" if du != null and du.pos >= 0.0 else "Thay chỗ · người này về Tàng Kinh Các"` bằng `var swap_txt := "Đổi chỗ"`.

- [ ] **Step 3: `main.gd` — xoá bảng Tàng Kinh Các**

- Xoá các dòng khai báo `var roster_panel: Control`, `var roster_title: Label`, `var roster_box: VBoxContainer`, `var card_prev := {} # id đệ tử trong Tàng Kinh Các → Label xem trước hợp thành trên thẻ`.
- Trong phần dựng màn chơi, xoá từ dòng `	var rp := panel(left, "", true)` đến hết dòng `	rs.add_child(roster_box)`, tức 12 dòng tạo panel, `roster_title`, `ScrollContainer` và `roster_box`.
- Thay `"Đang giao chiến\nChiêu mộ và Tàng Kinh Các\nmở lại khi hết đợt."` bằng `"Đang giao chiến\nChiêu mộ mở lại\nkhi hết đợt."`.
- Trong `render_play()`, xoá từ dòng `	# Tàng Kinh Các` đến hết dòng `		roster_box.add_child(pc)`, giữ lại khối `	if not in_battle:` / `		_render_sel()` ngay sau đó.
- Xoá toàn bộ từ dòng `## Thả lên thẻ trong Tàng Kinh Các: từ Tàng Kinh Các thì hợp thành (cùng môn hay khác môn);` đến hết hàm `_roster_drop`, tức ngay trước `func _mute_button() -> Button:`. Phần này gồm `_card_merges`, `_card_can_drop`, `_card_drop`, `_hide_card_previews`, `_notification`, `_drag_from_roster`, `_roster_can_drop`, `_roster_drop`.

- [ ] **Step 4: `main.gd` — bảng chi tiết, thanh trên cùng**

Trong `_render_sel()`:
- Thay câu hướng dẫn trong `label(...)` (bắt đầu bằng `"Kéo đệ tử từ Tàng Kinh Các thả vào khu vực chuẩn bị`) bằng:
  ```gdscript
  "Khai quẻ trúng thì đệ tử ra sân ngay (không giới hạn số người). Kéo trên sân để đổi vị trí (thả lên người khác là đổi chỗ). Yêu nhắm người đứng trước nhất. Thể tu đánh yêu sát bên; Kiếm, Lôi, Đan với xa hơn. Hợp thành: khi kéo, mọi đệ tử khác hiện ô \"Hợp\" trên đầu (khác môn: giữ môn người nhận, không thừa kế bị động) — thả vào đó (hoặc giữ Shift khi thả) để hợp, có xem trước kết quả. Tán công để bớt người. Bấm chuột trái để xem chỉ số."
  ```
- Thay:
  ```gdscript
  	var where: String = "Trong Tàng Kinh Các"
  	if on:
  		where = "Trên sân · vị trí %.2f" % u.pos
  ```
  bằng:
  ```gdscript
  	var where: String = "Trên sân · vị trí %.2f" % u.pos
  ```
- Xoá hai dòng:
  ```gdscript
  	if on:
  		f1.add_child(btn("Về Tàng Kinh", func(): act(func(): G.to_roster(uid))))
  ```
- Nếu biến `on` không còn được dùng ở đâu khác trong hàm (kiểm tra bằng `grep -n "\bon\b" godot/scripts/main.gd` trong phạm vi `_render_sel`), xoá dòng `	var on: bool = u.pos >= 0.0`.

Trong `_render_header()`, thay `	p_res.text = s` bằng:

```gdscript
	s += "    [color=%s]Trên sân[/color] %d đệ tử" % [MUTED, G.on_field().size()]
	p_res.text = s
```

- [ ] **Step 5: `main.gd` — gọi hiệu ứng triệu hồi**

Trong `do_spin()`, ngay sau dòng `roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": locked_idx}` thêm:

```gdscript
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id) # ẩn tới khi hàng trúng sáng lên
```

Trong `_play_cascade()`, ngay sau vòng `for r in hits:` (khối làm sáng hàng trúng, kết thúc bằng dòng `tb.tween_property(tr, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)`) và trước `var names := []`, thêm:

```gdscript
		# triệu hồi: đốm sáng bay từ giữa hàng trúng xuống chỗ đứng của từng đệ tử mới
		var ids: Array = st.get("recruit_ids", [])
		for k in ids.size():
			var nu = G.get_unit(int(ids[k]))
			if nu == null:
				continue
			var hr: int = hits[mini(k, hits.size() - 1)]
			var center: Vector2 = cells[hr * 3 + 1].pc.get_global_rect().get_center()
			var from: Vector2 = bview.get_global_transform().affine_inverse() * center
			bview.summon_fx.spawn(nu.id, nu.el, float(nu.pos), float(nu.row), from)
```

Ở cuối `_play_cascade()`, thay:

```gdscript
	if any:
		sfx.play("recruit")
		for pc in roster_box.get_children():
			pc.modulate = Color(1.6, 1.4, 1.0)
			create_tween().tween_property(pc, "modulate", Color.WHITE, 0.8)
```

bằng:

```gdscript
	# âm "recruit" do summon_fx phát đúng lúc từng đệ tử hiện ra
```

Xoá luôn khai báo `var any := false` và dòng `any = true` nếu biến `any` không còn được dùng.

- [ ] **Step 6: `tests/shot.gd` — chụp màn không còn Tàng Kinh Các**

Thay:

```gdscript
			# xếp đệ tử mới vào vị trí 3.25, chọn Thể tu để xem chỉ số
			if not main.G.roster().is_empty():
				main._on_place(main.G.roster()[0].id, 3.25, 0)
				main.G.sel = main.G.units[0].id
				main.render_play()
```

bằng:

```gdscript
			# đệ tử mới đã tự ra sân; dời người mới nhất sang 3.25 để xem kéo thả, chọn Thể tu để xem chỉ số
			if main.G.units.size() > 1:
				main._on_place(main.G.units[main.G.units.size() - 1].id, 3.25, 0)
				main.G.sel = main.G.units[0].id
				main.render_play()
```

Thêm một ảnh chụp giữa hiệu ứng: trong `match f:` của `_process`, thêm nhánh `100:` với nội dung `snap("summon")`. Nhánh `92` đã chụp `drop`, `160` chụp `recruit`, nên `100` rơi vào lúc cột sáng đang lên.

- [ ] **Step 7: Kiểm tra lỗi script và test**

```bash
grep -n "roster\|to_roster\|card_prev\|Tàng Kinh" godot/scripts/*.gd
"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|ERROR|SCRIPT"
"$GODOT" --path godot -s res://tests/shot.gd --resolution 1280x820 2>&1 | grep -E "ERROR|SCRIPT"
```

Expected:
- Lệnh `grep` đầu chỉ còn comment về hợp thành (nếu có); không còn dòng code nào gọi tới các hàm hay biến đã xoá.
- `FAILS: 0`.
- `shot.gd` không in lỗi.

- [ ] **Step 8: Xem ảnh chụp**

Ảnh nằm ở `%APPDATA%/Godot/app_userdata/Cultivation Slots/shot_*.png`.
- `shot_summon.png`: thấy trận pháp màu linh căn ở chân đệ tử mới, cột sáng đang lên.
- `shot_recruit.png`: cột trái chỉ còn bàn quay, thanh trên có "Trên sân: N đệ tử".
- `shot_prep.png`: đệ tử mới hiện đủ.

- [ ] **Step 9: Checkpoint.** Commit message: `feat: bỏ Tàng Kinh Các khỏi giao diện, hiệu ứng triệu hồi khi khai quẻ trúng`

---

### Task 7: Cập nhật đặc tả

**Files:**
- Modify: `van-kiep-dac-ta.md:17,56,67,69,78,117,157,159`
- Modify: `cay-ky-nang-dac-ta.md:43,136`

- [ ] **Step 1: `van-kiep-dac-ta.md`**

- Dòng 17: thay `một Thể tu Luyện Khí trong Tàng Kinh Các` bằng `một Thể tu Luyện Khí đứng ở giữa sân`.
- Dòng 56: thay cả đoạn bằng:
  > **Khu vực chuẩn bị** trải từ cổng tông môn đến giữa sân (vị trí 0,5 → 5) và hết chiều sâu sân (độ sâu 0 xa → 2 gần). **Không có kho chứa**: khai quẻ trúng thì đệ tử mới bay từ bàn quay xuống và **ra sân ngay** ở chỗ trống đầu tiên. Thứ tự tìm: vị trí 2,0 lùi về 0,5 rồi tiến tới 5,0, bước 0,5; ở mỗi vị trí thử độ sâu 1,0 → 0,4 → 1,6 → 0 → 2,0; "trống" là không ai đứng trong ±0,4 cả hai chiều; sân kín thì đứng tạm ở 0,5/1,0. Đi kèm là hiệu ứng triệu hồi pixelfx tô màu theo linh căn. Người chơi kéo đệ tử thả **ở bất kỳ đâu**, không theo hàng hay lối nào, **không giới hạn số đệ tử**. Thả đè lên người khác (lệch dưới 0,4 cả ngang lẫn sâu) thì hai người đổi chỗ (kể cả khi cùng môn: thả lên thân **không bao giờ hợp thành**). Chuột trái chỉ để xem chỉ số, không đổi vị trí. Muốn bớt người thì tán công. Người chơi đổi chỗ tùy ý trong pha chuẩn bị.
- Dòng 67: thay `(cùng môn hay khác môn, trên sân hoặc trong Tàng Kinh Các)` bằng `(cùng môn hay khác môn)`.
- Dòng 69: xoá câu cuối ` Trong Tàng Kinh Các, kéo thẻ thả lên thẻ khác là hợp; kéo từ sân thả lên thẻ thì mặc định là cất về, giữ Shift mới hợp.`
- Dòng 78: thay bằng `- Người nhận giữ linh căn và chỗ đứng của mình.`
- Dòng 117: thay `đưa một đệ tử từ Tàng Kinh Các hoặc đội hình về hư vô` bằng `đưa một đệ tử trên sân về hư vô`.
- Dòng 157: thay `Tông Môn Chiêu Mộ, Tàng Kinh Các, đội hình` bằng `Tông Môn Chiêu Mộ, đội hình trên sân (kèm số đệ tử)`.
- Dòng 159: thay `ba hàng trúng cùng lúc, Tàng Kinh Các đầy,` bằng `ba hàng trúng cùng lúc, đệ tử mới ra sân đúng chỗ trống (kể cả khi sân kín),`.

- [ ] **Step 2: `cay-ky-nang-dac-ta.md`**

- Dòng 43: thay `| **Tàng Kinh Mở Rộng** (2b) | 3 | Tàng Kinh Các chứa 7 thay vì 6. |` bằng `| **Thanh Mộc Hộ Mạch** (2b) | 3 | Linh mạch đầu ván +3 (thay nút Tàng Kinh Mở Rộng cũ; không còn Tàng Kinh Các). |`.
- Dòng 136: xoá cả dòng `| \`roster.cap\` | \`add\` | Tàng Kinh Các +1 |`.

- [ ] **Step 3: Kiểm tra** — `grep -n "Tàng Kinh" van-kiep-dac-ta.md cay-ky-nang-dac-ta.md`. Expected: chỉ còn dòng ghi chú "thay nút Tàng Kinh Mở Rộng cũ; không còn Tàng Kinh Các".

- [ ] **Step 4: Checkpoint cuối**

```bash
"$GODOT" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAILS|tỷ lệ thắng"
```

Expected: `FAILS: 0`. Mở game (`Godot_v4.7.2-stable_win64.exe --path godot`) và khai quẻ vài lần để xem hiệu ứng bằng mắt. Commit message: `docs: đặc tả chiêu mộ ra sân, bỏ Tàng Kinh Các`

---

## Ngoài phạm vi kế hoạch này

Các phần còn lại của đặc tả, mỗi phần một kế hoạch riêng làm sau:
- kế hoạch 2: chương, đợt và độ khó, tự lưu;
- kế hoạch 3: độ kiếp, Nguyên Anh, công pháp;
- kế hoạch 4: ngã rẽ, sự kiện, Phường Thị, đan dược;
- kế hoạch 5: meta (cây 80 nút, Tàng Thư, bậc Kiếp);
- kế hoạch 6: bot cân bằng chương 1.

Hiệu ứng "phóng từ 0,8 lên 1" khi hiện ra (đặc tả 2b) được giản lược thành chỉ hiện dần (fade in) trong kế hoạch này, vì `_draw_unit_prep` chưa có tham số tỉ lệ. Nếu muốn có phóng to thì thêm sau.
