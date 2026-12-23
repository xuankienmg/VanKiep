# Giao diện Trận đồ sơn thủy: kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Đổi màn chơi sang giao diện mới theo `docs/superpowers/specs/2026-12-23-giao-dien-tran-do-son-thuy-design.md`, không đổi luật.

**Architecture:** Đi 5 giai đoạn, sau mỗi giai đoạn vẫn chơi được trọn ván. Hình xuất từ mockup ra SVG, khung vẽ bằng StyleBox riêng. Phép tính bố cục và trạng thái nút là hàm thuần trong `play_ui.gd`; phần dựng control tách dần khỏi `ui_play.gd` sang `ui_stage.gd` và `ui_dock.gd`.

**Tech Stack:** Godot 4.7.2 / GDScript, renderer `gl_compatibility`; Node 24 cho script xuất hình.

---

## Cách dùng tài liệu này

- **Phần A** là lộ trình cả 5 giai đoạn: file, hàm giao tiếp giữa các giai đoạn, điều kiện xong.
- **Phần B** là các bước chi tiết của **giai đoạn 1**.
- Bước chi tiết của giai đoạn 2–5 viết thành kế hoạch riêng ngay trước khi làm, vì mỗi giai đoạn dời mã mà giai đoạn sau sẽ sửa; viết sẵn bây giờ thì số dòng và mã trích đều sai.

## Quy ước chung

Trong Git Bash, đặt trước:

```bash
export GODOT="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
cd /d/projects/VanKiep
```

- Mỗi lệnh test đặt `timeout 180`. Quá giờ thì dừng đúng tiến trình đó và báo lại.
- Không chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd`, `VK_FULL=1`.
- Cây làm việc đang có thay đổi chưa commit của người dùng (lưu ván, tooltip…) trong chính các file sẽ sửa: xây lên trên, không `git checkout`/`git stash`/`git restore`.
- **Chỉ commit khi người dùng yêu cầu.** Cuối mỗi task là điểm dừng: chạy test, xem `git diff --stat` chỉ có file của task.
- Mọi chữ mới vào `godot/locale/vi.po`; khoá hết chỗ dùng thì xoá (`locale_test` bắt câu thừa).
- Số dòng ghi theo mã ngày 2026-12-23. Tìm theo tên hàm hoặc đoạn mã trích nếu đã lệch.

---

# Phần A. Lộ trình

| Giai đoạn | File chính | Kết quả |
|---|---|---|
| 1. Khung và hình | `tools/export_ui_skin.mjs`, `scripts/ui/skin.gd`, `khung9.gd`, `wave_road.gd`, `ui_play.gd`, `battle_view.gd` | Sân phủ hết bề ngang, phần trên màn mới, dải núi; bàn chiêu mộ và dock cũ nằm tạm ở vị trí mới |
| 2. Khung phải | `scripts/ui/ui_stage.gd` (mới), cắt bớt `ui_play.gd` | Phướn, chiêu mộ, Phường Thị, Thương Nhân, Túi trữ vật |
| 3. Dock | `scripts/ui/ui_dock.gd` (mới), cắt bớt `ui_play.gd` | Người đang chọn, thẻ đội, khung yêu, nút Vào trận, bản giao chiến |
| 4. Dùng đan và lựa chọn bắt buộc | `play_ui.gd`, `ui_stage.gd`, `ui_result.gd`, `battle_view.gd`, `tests/aim_test.gd` (mới) | Luồng §5 và các bảng §6 của đặc tả |
| 5. Phần còn lại | `ui_stage.gd`, dọn `ui_play.gd`, tài liệu | Hồ sơ, Thống kê, tài liệu, chụp đủ trạng thái |

Chuỗi kế thừa sau giai đoạn 3: `… ui_board → ui_stage → ui_dock → ui_play → ui_admin → main`.

## Giai đoạn 2: khung phải

> **Đã làm 2026-12-23.** Khác bản dưới: `stage_panes` mới có `recruit`/`shop`/`bag`; Thống kê, Đội hình và Nhân vật còn ở dock cũ (`dock_tab`, `tab_panes`) tới giai đoạn 3 và 5. Mục khung phải lưu ở `stage_tab`, kệ đang mở ở `shop_view`. Nút Vào trận và tốc độ đã chuyển vào cột phải của dock. Dock cũ cao hơn bản mới nên ở 1440×810 khung phải đang thu còn khoảng 0,9; giai đoạn 3 hạ dock là về cỡ gốc. Thêm `tests/stage_test.gd` (bấm chuột thật).

Hàm và biến giai đoạn sau dùng lại:

```gdscript
# ui_stage.gd
var stage: Control                 # khung phải, 684×524
var stage_btns := {}               # "recruit"|"shop"|"bag" → Button phướn
var stage_panes := {}              # "recruit"|"shop"|"bag"|"stats"|"char" → Control
func _build_stage() -> void
func _set_dock_tab(k: String) -> void   # giữ tên cũ; khoá mới như stage_panes
func _sync_stage() -> void              # phướn, chấm đỏ, mục đang mở
func _slide_stage(shown: bool, instant := false) -> void   # 0,55 s
func _sheet(parent: Control, title: String) -> VBoxContainer   # cuộn lụa: viền gấm + hai trục

# play_ui.gd
static func bag_items(g, filter := "all") -> Array   # [{id, kind: "dan"|"bua"|"co_vat", n, left, bag_idx}]
static func buy_block(g, idx: int, shelf: String) -> String   # "" = mua được; ngược lại là câu lý do
```

Việc: dời bàn chiêu mộ (cỡ 490, `dial.scale`), nút phụ ở bốn góc; Phường Thị hàng ngang; mục Thương Nhân thay lớp phủ (`merch_seen` giữ nguyên nghĩa); túi lưới 7 cột, lọc, "Đan 2/3" từ `Shop.bag_max()`; thanh cổ vật còn 6 ô + "+N". Trong giai đoạn này đan vẫn dùng theo `G.sel`.

Xong khi: `ui_test` có bài cho `bag_items` (gộp đan cùng loại, bùa còn hạn, cổ vật) và `buy_block` (thiếu linh thạch, túi đầy, đã mua); `hover_test`, `resume_test`, `locale_test` đạt; ảnh ba mục khớp mockup; quay chiêu mộ chạy hết hoạt cảnh.

## Giai đoạn 3: dock

> **Đã làm 2026-12-23.** Khác bản dưới: Hồ sơ và Thống kê làm luôn ở giai đoạn này (cuộn `side` trong khung phải, mở được trong trận), nên Phế bỏ và các hành động cây nằm ở Hồ sơ, không nằm trong bản gọn. `DOCK_TABS`, `dock_tab` và dải yêu trên sân đã bỏ; yêu đợt sau xem ở tooltip lộ trình. Nút Thống kê nằm cạnh nút cài đặt. Hồ sơ còn dùng nền tối, chưa phải cuộn lụa (giai đoạn 5). Thêm `tests/dock_test.gd`.

```gdscript
# ui_dock.gd
func _build_dock() -> void
func _render_char() -> void        # bản gọn; phần đầy đủ sang Hồ sơ ở giai đoạn 5
func _render_roster() -> void      # giữ roster_row, roster_live, _tick_roster
func _render_foes() -> void        # thay _render_wave_strip; vẫn dùng strip_key
func _sync_go() -> void

# play_ui.gd
static func roster_layout(n: int, in_battle: bool) -> Dictionary   # {cols, rows, scroll}
static func skill_strip(u) -> Array   # [{id, kind: "ult"|"own"|"inherit"|"empty"}], thần thông trước, đủ MAX_PASSIVES ô
static func go_state(g, rolling: bool) -> Dictionary               # {text, tip, enabled, fit}
```

`go_state` xét theo thứ tự: còn lựa chọn bắt buộc, vượt giới hạn, đang quay, vào được. `fit = true` thì hiện nút phụ "Tự sắp xếp". Phế bỏ và các hành động cây tạm nằm trong bản gọn dạng cuộn tới giai đoạn 5.

Xong khi: `ui_test` có bài cho `roster_layout` với 0, 1, 5, 7, 8, 10, 12 người và từng dòng của `go_state`; `skill_strip` với 0, 1, 3, 5 bị động, có và không có thần thông, có bị động kế thừa (đúng thứ tự, đủ ô trống); hàng 6 biểu tượng không tràn khỏi 282 px; tooltip thẻ giữ nguyên trong trận (`hover_test`); ảnh đội 1/5/7/8/10/12 và giao chiến 10 người khớp mockup.

## Giai đoạn 4: dùng đan và lựa chọn bắt buộc

> **Đã làm 2026-12-23.** Khác bản dưới: người dùng yêu cầu bảng nâng cấp giữ 3 thẻ dọc giữa màn; chỉ Cơ Duyên, giữ/thay bị động và cổ vật vào cuộn lụa. Mã nằm ở tầng mới `ui_pick.gd` (giữa `ui_stage` và `ui_dock`). `pill_preview` trả mảng dòng. Khi còn bảng trong khung phải thì cấm hợp thành và Hồ sơ chỉ xem. Thêm `tests/aim_test.gd`.

```gdscript
# play_ui.gd
static func pill_targets(g, bag_idx: int) -> Array   # [{uid, ok, reason}], ok luôn lấy từ Shop.pill_fits
static func pill_preview(g, bag_idx: int, u) -> String

# ui_stage.gd
var aim_pill := ""                       # id đan đang chọn người; rỗng = không
func _aim_start(pid: String, uid := -1) -> void
func _aim_pick(uid: int) -> void
func _aim_cancel() -> void
func _use_pill(bi: int, uid: int) -> void

# battle_view.gd
var aim := {}                            # uid → "" (dùng được) | lý do; khác rỗng thì chặn kéo
signal unit_hovered(unit_id: int)
```

`_render_overlay` giữ thứ tự ưu tiên, trỏ `modal_box` vào cuộn lụa. `_choice_card` thêm dạng hàng ngang 128 px (100 px khi từ 4 thẻ). Lớp phủ chỉ còn cho diễn cảnh đột phá.

Xong khi: `tests/aim_test.gd` đi hết luồng ở §10 đặc tả; `ui_test` có bài cho từng lý do ở §5.2; mô tả dài nhất của mỗi loại thẻ không bị cắt; `passive_test`, `active_test`, `sim_test` đạt.

## Giai đoạn 5: phần còn lại

> **Đã làm 2026-12-23.** Hồ sơ là cuộn lụa, có mục "Bị động n/5" và nguồn từng bị động. Bỏ 8 hằng, 1 biến, 1 hàm không dùng và tấm `may_chim.svg`. `ui_shot.gd` chụp thêm 18 cảnh. Wiki xuất lại, `cach-choi.md` thêm mục Dùng đan.

Chỉnh hình Hồ sơ đệ tử sang cuộn lụa (nội dung và Thống kê đã làm ở giai đoạn 3), xoá mã và khoá chữ cũ, cập nhật `CLAUDE.md`, `MANIFEST.md`, `wiki/cach-choi.md`, mở rộng `ui_shot.gd`.

Xong khi: chạy hết bộ test ở §10 đặc tả, ảnh đủ trạng thái ở ba tỉ lệ màn.

---

# Phần B. Giai đoạn 1: khung và hình

> **Đã làm xong 2026-12-23.** Mã thật khác bản trích dưới đây ở mấy chỗ, lấy mã thật làm chuẩn: alias `Da` (tên `Skin` trùng lớp của Godot); logo cỡ 28 và lộ trình lệch phải cho vừa tên "Cultivation Slots"; bàn chiêu mộ tạm lùi phải 60 px, cao tối đa 480; dải yêu xếp dọc mép trái lúc giao chiến; nền tối đầu màn (`top_shade`) kéo tới mép tranh ở màn cao; cổ vật 11 ô mỗi hàng; băng tên boss tránh phần đầu màn (`HUD_H`).

**File:**
- Tạo: `tools/export_ui_skin.mjs`, `godot/assets/ui/tran_do/*.svg` (13 tấm), `godot/scripts/ui/khung9.gd`, `godot/scripts/ui/skin.gd`, `godot/scripts/ui/wave_road.gd`
- Sửa: `godot/scripts/play_ui.gd`, `godot/scripts/ui/ui_base.gd`, `godot/scripts/ui/ui_play.gd`, `godot/scripts/battle_view.gd`, `godot/locale/vi.po`, `godot/tests/ui_test.gd`, `godot/assets/MANIFEST.md`

### Task 1: Xuất họa tiết từ mockup

**Files:** Create `tools/export_ui_skin.mjs`; Modify `godot/assets/MANIFEST.md`

- [x] **Step 1: Tạo script** (đã chạy thử: ra đủ 13 tấm, Godot nạp không lỗi)

```js
// Xuất họa tiết giao diện "Trận đồ sơn thủy" từ mockup ra SVG cho Godot.
// Chạy từ thư mục gốc: node tools/export_ui_skin.mjs   (sửa hình thì sửa khối VE trong design/tran-do/nguon.html rồi chạy lại)
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const SRC = process.argv[2] ?? 'design/tran-do/nguon.html';
const OUT = process.argv[3] ?? 'godot/assets/ui/tran_do';
const K = 2; // xuất gấp đôi cỡ vẽ để nét khi cửa sổ lớn hơn 1440×810
const NAMES = { khung: 'khung', gam: 'vien_gam', may: 'may_chim', mayo: 'may_nhat', ngan: 'vach_ngan', o: 'o_tui',
  phuon: 'phuon', phuonl: 'phuon_sang', tua: 'tua', vong: 'vong_khac', tran: 'tran_do' };

const html = readFileSync(SRC, 'utf8').replace(/\r\n/g, '\n');
const from = html.indexOf('{const sv='), to = html.indexOf('\nhud();', from);
const hill = html.match(/<svg id="hill"[^>]*>([\s\S]*?)<g id="net"[^>]*><\/g><\/svg>/);
if (from < 0 || to < 0 || !hill) throw new Error('Không tìm thấy khối VE hoặc #hill trong ' + SRC);

// chạy khối VE với document giả: hứng các biến CSS và đường vàng của dải núi
const vars = {}, net = {};
const doc = { documentElement: { style: { setProperty: (k, v) => { vars[k.slice(2)] = v; } } } };
new Function('document', '$', html.slice(from, to))(doc, () => net);

const save = (name, svg) => {
  const out = svg.replace(/viewBox="0 0 (\d+) (\d+)"( width="\d+" height="\d+")?/, (_, w, h) => `viewBox="0 0 ${w} ${h}" width="${w * K}" height="${h * K}"`);
  writeFileSync(`${OUT}/${name}.svg`, out + '\n');
  console.log(name, out.match(/width="(\d+)" height="(\d+)"/).slice(1).join('×'));
};
mkdirSync(OUT, { recursive: true });
for (const [key, name] of Object.entries(NAMES)) {
  if (!vars[key]) throw new Error('Thiếu họa tiết ' + key);
  save(name, decodeURIComponent(vars[key].match(/svg\+xml,(.*)"\)$/s)[1]));
}
save('nui_dock', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1440 246" preserveAspectRatio="none">${hill[1]}<g fill="none" stroke="#e8c67a">${net.innerHTML}</g></svg>`);
// trục cuộn lụa: gradient CSS trong mockup, vẽ lại bằng SVG (hai đầu 22 px không kéo giãn)
save('truc_cuon', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 18"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#2a120d"/><stop offset=".3" stop-color="#8c3a2a"/><stop offset=".42" stop-color="#b25a40"/><stop offset=".65" stop-color="#6b261b"/><stop offset="1" stop-color="#2a0f0b"/></linearGradient></defs><rect width="96" height="18" rx="4" fill="url(#g)"/>${[0, 78].map(x => `<rect x="${x}" width="18" height="18" rx="4" fill="#5d1f17"/><circle cx="${x + 9}" cy="9" r="6" fill="#a9843f"/><circle cx="${x + 9}" cy="9" r="2" fill="#ffe7a8"/>`).join('')}<path d="M18 0h4v18h-4zM74 0h4v18h-4z" fill="#d9b060"/></svg>`);
```

- [x] **Step 2: Chạy và nhập vào Godot**

```bash
node tools/export_ui_skin.mjs
timeout 180 "$GODOT" --headless --path godot --import
ls godot/assets/ui/tran_do/*.svg | wc -l
```

Kết quả: 13 dòng tên kèm cỡ (`khung 192×192`, `nui_dock 2880×492`…), rồi `13`. Lệnh nhập không báo lỗi ở `ui/tran_do`.

- [x] **Step 3: Ghi nguồn** vào cuối `godot/assets/MANIFEST.md`

```markdown
## Giao diện Trận đồ sơn thủy (2026-12-23)

`ui/tran_do/*.svg`: 13 tấm tự vẽ bằng mã (khung đồng, viền gấm, mây, vạch ngăn, ô túi, phướn, tua, trục cuộn, vòng khắc, trận đồ, dải núi), không dùng công cụ sinh ảnh. Nguồn: khối `VE` và `#hill` trong `design/tran-do/nguon.html`; xuất lại bằng `node tools/export_ui_skin.mjs`. Cỡ file gấp đôi cỡ vẽ.
```

### Task 2: Khung 9 mảnh và bảng màu

**Files:** Create `godot/scripts/ui/khung9.gd`, `godot/scripts/ui/skin.gd`

- [x] **Step 1: Tạo `khung9.gd`** (đã vẽ thử khung đồng 18 px và viền gấm 12 px)

```gdscript
extends StyleBox
## Khung 9 mảnh vẽ từ ảnh cỡ lớn, thu góc về `edge` px (StyleBoxTexture luôn vẽ lề đúng số px của ảnh nên mờ khi phóng cửa sổ).
var tex: Texture2D
var cut := 32.0 # lề góc trên ảnh (px ảnh)
var edge := 18.0 # lề góc khi vẽ (px màn)
var tile := false # cạnh lặp hoa văn (viền gấm) thay vì kéo giãn
var fill := Color.TRANSPARENT # nền lòng khung
var grow := 0.0 # nới khung ra ngoài control
var tint := Color.WHITE


func _draw(ci: RID, rect: Rect2) -> void:
	var r := rect.grow(grow)
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_rect(ci, r.grow(-edge * 0.5 if tile else -1.0), fill)
	if tex == null:
		return
	var s := tex.get_size()
	var mid := s - Vector2.ONE * cut * 2.0
	var x := [r.position.x, r.position.x + edge, r.end.x - edge]
	var y := [r.position.y, r.position.y + edge, r.end.y - edge]
	var w := [edge, r.size.x - edge * 2.0, edge]
	var h := [edge, r.size.y - edge * 2.0, edge]
	var sx := [0.0, cut, s.x - cut]
	var sy := [0.0, cut, s.y - cut]
	var sw := [cut, mid.x, cut]
	var sh := [cut, mid.y, cut]
	for j in 3:
		for i in 3:
			if (i == 1 and j == 1) or w[i] <= 0.0 or h[j] <= 0.0:
				continue
			var nx := 1
			var ny := 1
			if tile:
				var k := edge / cut
				nx = maxi(1, roundi(w[i] / (mid.x * k))) if i == 1 else 1
				ny = maxi(1, roundi(h[j] / (mid.y * k))) if j == 1 else 1
			var d := Vector2(w[i] / nx, h[j] / ny)
			for a in nx:
				for b in ny:
					tex.draw_rect_region(ci, Rect2(Vector2(x[i] + a * d.x, y[j] + b * d.y), d), Rect2(sx[i], sy[j], sw[i], sh[j]), tint)
```

- [x] **Step 2: Tạo `skin.gd`**

```gdscript
extends RefCounted
## Bảng màu và khung của giao diện Trận đồ sơn thủy (chỉ hàm static).
## Hình ở assets/ui/tran_do/, xuất bằng tools/export_ui_skin.mjs. Thiếu hình thì còn nền phẳng, game vẫn chạy.

const VK = preload("res://scripts/data.gd")
const Khung9 = preload("res://scripts/ui/khung9.gd")
const DIR := "res://assets/ui/tran_do/"

const INK := Color("0f2322") # nền tối, chữ trên lụa
const JADE := Color("1b3d39") # mặt thẻ, nút phụ
const MALACHITE := Color("4fa287") # trạng thái dùng được
const SILK := Color("e3e8d5") # cuộn lụa, chữ sáng
const SILK2 := Color("c9d4bf") # chữ phụ
const SON := Color("bf3a2b") # chỉ nút chính và chấm báo
const DONG := Color("dfb863") # điểm nhấn, đang chọn
const NET := Color("b58d44") # nét khung


static func tex(name: String) -> Texture2D:
	return VK.tex(DIR + name + ".svg")


## Khung đồng góc bậc: thẻ, dock, khung yêu.
static func khung(fill: Color, edge := 18.0, margin := 12.0) -> StyleBox:
	var s := Khung9.new()
	s.tex = tex("khung")
	s.cut = 64.0
	s.edge = edge
	s.fill = fill
	s.set_content_margin_all(margin)
	return s


## Viên nang (linh mạch, linh thạch) và nút tròn (cài đặt).
static func nang(radius: int, pad_x := 13.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("17383a")
	s.border_color = NET
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	return s
```

- [x] **Step 3: Kiểm cú pháp**

```bash
for f in khung9 skin; do timeout 180 "$GODOT" --headless --path godot --check-only -s res://scripts/ui/$f.gd; done
```

Kết quả: không có dòng `SCRIPT ERROR`.

### Task 3: Hàm thuần đặt sân và câu báo boss

**Files:** Modify `godot/scripts/play_ui.gd:33`, `godot/locale/vi.po`; Test `godot/tests/ui_test.gd:107-110`

- [x] **Step 1: Viết bài kiểm.** Thay bốn dòng của khối `print("== Phóng sân")` bằng:

```gdscript
	print("== Phóng sân")
	const FieldView = preload("res://scripts/battle_view.gd")
	for view in [Vector2(1440, 810), Vector2(1890, 810), Vector2(1440, 1080)]:
		var fit := PlayUI.field_fit(view)
		var k: float = fit.k
		var tag := " %d×%d" % [view.x, view.y]
		check(is_equal_approx(PlayUI.FIELD_W * k, view.x), "Sân phủ hết bề ngang" + tag)
		var zone_r := (FieldView.FIELD_X0 + 5.25 * 76.0) * k
		check(zone_r < view.x - PlayUI.STAGE_W, "Khung phải không đè vùng xếp quân" + tag)
		var feet: float = fit.pos.y + FieldView.ROW_Y[2] * k
		check(feet < view.y - PlayUI.DOCK_TOP, "Chân hàng gần nằm trên dock" + tag)
		var head: float = fit.pos.y + (FieldView.ROW_Y[0] - 88.0) * k
		check(head > 110.0, "Đầu hàng xa nằm dưới thanh cổ vật" + tag)
	print("== Câu báo boss")
	check(PlayUI.road_note(7) == "Còn 3 đợt tới Lang Vương", "Đếm tới boss kế: " + PlayUI.road_note(7))
	check(PlayUI.road_note(10) == "Lang Vương xuất hiện đợt này", "Đợt boss: " + PlayUI.road_note(10))
```

- [x] **Step 2: Chạy, phải hỏng**

```bash
timeout 180 "$GODOT" --headless --path godot -s res://tests/ui_test.gd
```

Kết quả: lỗi không có hàm `field_fit`.

- [x] **Step 3: Viết hàm.** Trong `play_ui.gd`, thay cả hàm `field_scale` bằng:

```gdscript
## Màn chơi: sân phủ hết bề ngang, đáy sân neo cách đáy màn DOCK_TOP + 6 (dải núi của dock che mép dưới).
const DOCK_TOP := 196.0
## Bề rộng khung phải (bàn chiêu mộ, Phường Thị, túi) tính từ mép phải màn.
const STAGE_W := 700.0


## Hệ số phóng và vị trí sân trong màn cỡ view. Màn rộng hơn 16:9 thì phần trời phía trên bị cắt.
static func field_fit(view: Vector2) -> Dictionary:
	var k := view.x / FIELD_W
	return {"k": k, "pos": Vector2(0.0, view.y - DOCK_TOP - 6.0 - FIELD_H * k)}


## Câu bên phải lộ trình: còn mấy đợt tới boss kế.
static func road_note(wave: int) -> String:
	var bw := next_boss_wave(wave)
	if bw <= 0:
		return ""
	var boss: Dictionary = wave_groups(bw).filter(func(x): return x.boss)[0]
	return Txt.t("ui.wave.boss_here" if bw == wave else "ui.wave.boss_left", {"enemy": boss.name, "n": bw - wave})
```

Trong `vi.po`, thay hai mục `ui.wave.boss_in` và `ui.wave.boss_at` bằng:

```po
#. Lộ trình
msgid "ui.wave.boss_left"
msgstr "Còn {n} đợt tới {enemy}"

#. Lộ trình
msgid "ui.wave.boss_here"
msgstr "{enemy} xuất hiện đợt này"

#. Lộ trình
msgid "ui.wave.now"
msgstr "Đợt {n}"
```

- [x] **Step 4: Chạy lại `ui_test`.** Kết quả: hai khối mới không có `FAIL`. (`ui_play.gd` còn gọi `field_scale` tới hết Task 5; bộ test này không nạp file đó.)

### Task 4: Lộ trình 30 đợt

**Files:** Create `godot/scripts/ui/wave_road.gd`

- [x] **Step 1: Tạo file**

```gdscript
extends Control
## Lộ trình 30 đợt trên đầu màn: đường mực, mốc đợt, huy chương boss. Rê chuột vào mốc để xem tên đợt.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Game = preload("res://scripts/game.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Da = preload("res://scripts/ui/skin.gd")
const SIZE := Vector2(520, 42)
const BOSS_R := 22.0

var track: Array = [] # PlayUI.wave_track


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = MOUSE_FILTER_STOP


func set_track(t: Array) -> void:
	track = t
	queue_redraw()


func point(w: int) -> Vector2:
	return Vector2(8.0 + (w - 1) * (SIZE.x - 16.0) / (Game.WAVE_COUNT - 1), 21.0 + sin(w * 1.3) * 4.0)


func _draw() -> void:
	if track.is_empty():
		return
	var line := PackedVector2Array()
	for t in track:
		line.append(point(t.w))
	draw_polyline(line, Color(Da.SILK2, 0.55), 1.6, true)
	for t in track: # boss vẽ sau cùng để đè lên mốc hai bên
		if not t.boss:
			_dot(t)
	for t in track:
		if t.boss:
			_medal(t)


func _dot(t: Dictionary) -> void:
	var p := point(t.w)
	match t.state:
		"cur":
			draw_circle(p, 9.5, Color.WHITE)
			draw_circle(p, 7.0, Da.SON)
		"done":
			draw_circle(p, 3.4, Da.DONG)
		_:
			draw_circle(p, 3.4, Color(Da.SILK2, 0.6))


func _medal(t: Dictionary) -> void:
	var p := point(t.w)
	var ring: Color = Color.WHITE if t.state == "cur" else (Da.DONG if t.slain else Da.NET)
	draw_circle(p, BOSS_R, Da.INK)
	draw_arc(p, BOSS_R, 0, TAU, 48, ring, 3.0 if t.state == "cur" else 2.0, true)
	draw_arc(p, BOSS_R - 3.5, 0, TAU, 48, Color(Da.NET, 0.5), 1.0, true)
	for g in PlayUI.wave_groups(t.w):
		if g.boss:
			var faded: bool = t.state == "done" and not t.slain # boss đã qua mà không hạ được
			draw_texture_rect(VK.tex(VK.enemy_tex(g.type)), Rect2(p - Vector2(21, 23), Vector2(42, 42)), false, Color(1, 1, 1, 0.45 if faded else 1.0))


func _get_tooltip(at: Vector2) -> String:
	for t in track:
		if point(t.w).distance_to(at) <= (BOSS_R if t.boss else 9.0):
			var key := "ui.wave.track" if not t.boss else ("ui.wave.track_slain" if t.slain else "ui.wave.track_boss")
			return Txt.t(key, {"n": t.w, "max": Game.WAVE_COUNT})
	return ""
```

`_get_tooltip` chỉ được gọi khi `tooltip_text` khác rỗng hoặc hàm trả chuỗi khác rỗng; ở đây hàm trả chuỗi nên không cần đặt `tooltip_text`.

- [x] **Step 2: Kiểm cú pháp**

```bash
timeout 180 "$GODOT" --headless --path godot --check-only -s res://scripts/ui/wave_road.gd
```

Kết quả: không có `SCRIPT ERROR`.

### Task 5: Dựng lại khung màn chơi

**Files:** Modify `godot/scripts/ui/ui_base.gd`, `godot/scripts/ui/ui_play.gd`, `godot/locale/vi.po`

- [x] **Step 1: Biến ở `ui_base.gd`.** Xoá `FIELD_RESERVED_H`, `p_vein_bar`, `left_lock`. Đổi `p_track` và thêm biến mới:

```gdscript
const Da = preload("res://scripts/ui/skin.gd")
const STAGE_Y := 80.0 # mép trên khung phải

var p_track: Control # lộ trình 30 đợt (wave_road.gd)
var board_wrap: Control # bàn chiêu mộ, bên phải sân; ẩn khi giao chiến
var strip_wrap: ScrollContainer # khung cắt của dải yêu triều
var dock_wrap: MarginContainer
```

- [x] **Step 2: Đầu `_build_play`.** Thay từ `play = full(Control.new())` tới hết khối dựng header (dòng ngay trước chú thích `# ---- thân: bàn quay (trái)`) bằng:

```gdscript
	play = full(Control.new())
	add_child(play)
	var page := full(ColorRect.new()) # màn cao hơn 16:9: phần dư phía trên sân
	page.color = Da.INK
	page.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(page)
	_build_field()
	_build_hill()
	_build_hud()
```

- [x] **Step 3: Ba hàm mới**, đặt ngay sau `_build_play`:

```gdscript
## Sân: bview giữ toạ độ 900×380, phóng bằng Control.scale cho phủ hết bề ngang (xem _fit_field).
func _build_field() -> void:
	field_wrap = full(Control.new())
	field_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.clip_contents = true
	field_wrap.resized.connect(_fit_field)
	play.add_child(field_wrap)
	bview = FieldView.new()
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(func(id): act(func(): G.toggle_select(id)))
	bview.realm_badge_clicked.connect(_open_breakthrough)
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)


## Dải núi thanh lục làm nền dock, che mép dưới sân.
func _build_hill() -> void:
	var shade := TextureRect.new() # tối dần lên trên cho chữ đầu màn dễ đọc
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(Da.INK, 0.95), Color(Da.INK, 0.8), Color(Da.INK, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	shade.offset_bottom = 150
	var hill := TextureRect.new()
	hill.texture = Da.tex("nui_dock")
	hill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hill.stretch_mode = TextureRect.STRETCH_SCALE
	hill.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(hill)
	hill.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	hill.offset_top = -246


## Đầu màn: ấn + logo, linh mạch, linh thạch | lộ trình 30 đợt | cài đặt. Cổ vật ở hàng dưới bên trái.
func _build_hud() -> void:
	var left := HBoxContainer.new()
	left.position = Vector2(24, 13)
	left.add_theme_constant_override("separation", 12)
	left.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(left)
	left.add_child(texrect(UI + "seal_sword.png", 42))
	var lt := heading(Txt.t("ui.play.title"), 34)
	lt.add_theme_font_override("font", logo_font)
	lt.add_theme_color_override("font_color", Da.SILK)
	left.add_child(lt)
	p_veins = _res_pill(left, "res://assets/icons/resources/linh_mach.png")
	p_stones = _res_pill(left, "res://assets/icons/resources/linh_thach.png")
	p_stones.tooltip_text = Txt.t("ui.play.stones_tip")

	var road := Control.new()
	road.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(road)
	road.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	road.offset_left = -240
	road.offset_right = 280
	road.offset_top = 13
	road.offset_bottom = 79
	p_wave = heading("", 21)
	p_wave.add_theme_color_override("font_color", Color.WHITE)
	road.add_child(p_wave)
	p_wave.position = Vector2(0, -6)
	p_phase = label("", 14, Da.SILK2) # chuẩn bị: còn mấy đợt tới boss; giao chiến: đồng hồ trận
	p_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	road.add_child(p_phase)
	p_phase.position = Vector2(140, -3)
	p_phase.size.x = 380
	p_track = preload("res://scripts/ui/wave_road.gd").new()
	road.add_child(p_track)
	p_track.position = Vector2(0, 24)

	gear = MenuButton.new()
	gear.flat = false
	gear.icon = VK.tex(UI + "icon_gear.png")
	gear.add_theme_constant_override("icon_max_width", 25)
	for st in ["normal", "hover", "pressed"]:
		gear.add_theme_stylebox_override(st, Da.nang(21, 7.0))
	play.add_child(gear)
	gear.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	gear.offset_left = -64
	gear.offset_right = -22
	gear.offset_top = 13
	gear.offset_bottom = 55
	var pm := gear.get_popup()
	pm.add_item(_mute_text(), 0)
	pm.add_item(Txt.t("ui.options.title"), 2)
	pm.add_item(Txt.t("ui.play.to_menu"), 3)
	pm.add_item(Txt.t("ui.play.quit_run"), 1)
	pm.about_to_popup.connect(func(): pm.set_item_disabled(pm.get_item_index(3), rolling)) # bàn đang quay: đợi xong
	pm.id_pressed.connect(func(id):
		if id == 0:
			_toggle_mute()
		elif id == 2:
			presentation_options()
		elif id == 3:
			_to_menu()
		elif id == 1:
			_confirm_drop_run("ui.drop.ok", _abandon_run))

	p_relics = GridContainer.new()
	p_relics.columns = 14
	p_relics.position = Vector2(24, 64)
	p_relics.mouse_filter = MOUSE_FILTER_IGNORE
	p_relics.add_theme_constant_override("h_separation", 6)
	p_relics.add_theme_constant_override("v_separation", 4)
	play.add_child(p_relics)


## Viên nang tài nguyên: biểu tượng + số; trả về nhãn số.
func _res_pill(parent: Control, icon_path: String) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Da.nang(19))
	pc.size_flags_vertical = SIZE_SHRINK_CENTER
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(h)
	h.add_child(texrect(icon_path, 26))
	var num := heading("", 24)
	num.add_theme_color_override("font_color", Color.WHITE)
	num.mouse_filter = MOUSE_FILTER_STOP
	num.pivot_offset = Vector2(12, 12)
	h.add_child(num)
	return num
```

- [x] **Step 4: Bàn chiêu mộ sang phải.** Thay từ chú thích `# ---- thân: bàn quay (trái)` tới `body.add_child(left_wrap)` bằng:

```gdscript
	# ---- bàn chiêu mộ: bên phải sân, chỉ hiện lúc chuẩn bị
	board_wrap = Control.new()
	play.add_child(board_wrap)
	var left_wrap := board_wrap
```

Xoá khối `left_lock` (từ `left_lock =full(...)` tới `left_wrap.add_child(left_lock)`).

- [x] **Step 5: Dải yêu, nút nổi, dock.** Thay từ `var center := VBoxContainer.new()` tới hết đoạn thêm `p_relics` vào `field_wrap` bằng:

```gdscript
	# dải yêu triều nằm trong khung cắt: nhiều nhóm yêu thì thẻ cuối bị cắt, không tràn ra ngoài
	strip_wrap = ScrollContainer.new()
	strip_wrap.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip_wrap.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	play.add_child(strip_wrap)
	wave_strip = HBoxContainer.new()
	wave_strip.add_theme_constant_override("separation", 8)
	wave_strip.custom_minimum_size.y = 54
	wave_strip.size_flags_horizontal = SIZE_EXPAND_FILL
	strip_wrap.add_child(wave_strip)
	# nút nổi ở góc dưới phải sân: Vào trận (chuẩn bị) / tốc độ (giao chiến); hết đợt tự chuyển
	field_btns = HBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 6)
	field_btns.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(field_btns)
```

Thay bốn dòng `var dm := MarginContainer.new()` … `root.add_child(dm)` bằng:

```gdscript
	var dm := MarginContainer.new()
	for s in ["left", "right", "bottom"]:
		dm.add_theme_constant_override("margin_" + s, 12)
	play.add_child(dm)
	dm.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	dm.grow_vertical = GROW_DIRECTION_BEGIN
	dm.minimum_size_changed.connect(_fit_field)
	dock_wrap = dm
```

Xoá dòng cuối `play.add_child(edge)`, hai hàm `_res_chip` và `_vline`. Thay thân `_dock_frame`:

```gdscript
func _dock_frame() -> StyleBox:
	var sb := Da.khung(Color(Da.INK, 0.82))
	sb.content_margin_top = 6
	sb.content_margin_left = 20
	return sb
```

- [x] **Step 6: `_fit_field`.** Thay cả hàm:

```gdscript
## Đặt sân phủ hết bề ngang, rồi đặt bàn chiêu mộ, dải yêu và cụm nút theo cỡ màn và chiều cao dock.
func _fit_field() -> void:
	if field_wrap == null or bview == null or dock_wrap == null:
		return
	var view := field_wrap.size
	if view.x <= 0.0:
		return
	var fit := PlayUI.field_fit(view)
	bview.scale = Vector2.ONE * float(fit.k)
	bview.position = fit.pos
	var bottom := view.y - dock_wrap.get_combined_minimum_size().y - 8.0
	field_btns.reset_size()
	field_btns.position = Vector2(view.x - 24.0, bottom) - field_btns.get_combined_minimum_size()
	board_wrap.position = Vector2(view.x - PlayUI.STAGE_W, STAGE_Y)
	board_wrap.size = Vector2(336.0, bottom - STAGE_Y)
	strip_wrap.position = Vector2(24.0, 112.0)
	strip_wrap.size = Vector2(view.x - 48.0 - (PlayUI.STAGE_W if board_wrap.visible else 0.0), 58.0)
```

- [x] **Step 7: Đầu màn và lộ trình.** Thay cả `_render_track`:

```gdscript
## Lộ trình 30 đợt; chỉ vẽ lại khi đổi đợt hoặc hạ thêm boss.
func _render_track() -> void:
	var key := "%d|%s" % [G.wave, str(G.stats.bosses)]
	if key == track_key:
		return
	track_key = key
	p_track.set_track(PlayUI.wave_track(G.wave, G.stats.bosses))
```

Trong `_render_header`, thay từ dòng đầu tới ngay trước `_render_relic_bar()`:

```gdscript
	p_wave.text = Txt.t("ui.wave.now", {"n": int(G.wave)})
	_render_track()
	var b = bview.battle
	if b == null:
		p_phase.text = PlayUI.road_note(G.wave)
	else:
		p_phase.text = Txt.t("ui.play.phase_over" if b.over != "" else "ui.play.phase_battle", {"t": "%.1f" % b.t})
	p_stones.text = "%d" % G.stones
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d/%d" % [v, int(G.vein_max)]
	p_veins.tooltip_text = Txt.t("ui.play.veins_tip", {"n": v, "max": int(G.vein_max)})
	# màu chỉ đặt lại khi đổi trạng thái (hàm này chạy mỗi khung lúc giao chiến)
	var style_key := str(PlayUI.low_veins(v, G.vein_max))
	if style_key != hdr_style_key:
		hdr_style_key = style_key
		p_veins.add_theme_color_override("font_color", Color("ff9d8c") if style_key == "true" else Color.WHITE)
```

- [x] **Step 8: Các chỗ còn lại của `ui_play.gd`**
  - `render_play`: thay `left_lock.visible = in_battle` bằng `board_wrap.visible = not in_battle`, và dời dòng này lên ngay trước `_sync_field_buttons()` (hàm đó gọi `_fit_field`, cần biết bàn đang hiện hay ẩn).
  - `_render_wave_strip`: xoá khối `var bw: int = PlayUI.next_boss_wave(...)` tới hết hàm; lộ trình đã báo boss.

- [x] **Step 9: Chữ.** Trong `vi.po`: xoá `ui.wave.chapter`, `ui.play.phase_prep`, `ui.play.stones`, `ui.play.veins`, `ui.board.locked`; đổi `ui.play.phase_battle` thành `Giao chiến {t} giây`, `ui.play.phase_over` thành `Xong trong {t} giây`.

- [x] **Step 10: Chạy**

```bash
timeout 180 "$GODOT" --headless --path godot --check-only -s res://scripts/main.gd
for t in ui hover resume locale audio; do timeout 180 "$GODOT" --headless --path godot -s res://tests/${t}_test.gd; done
grep -rn "field_scale\|left_lock\|p_vein_bar\|FIELD_RESERVED_H\|_vline\|_res_chip" godot/scripts godot/tests
```

Kết quả: không `SCRIPT ERROR`, năm bộ test 0 FAIL, `grep` không ra dòng nào.

### Task 6: Trận đồ dưới chân đội

**Files:** Modify `godot/scripts/battle_view.gd` (trong `_draw`)

- [x] **Step 1: Thêm hằng** cạnh `FIELD_X0`:

```gdscript
const TRAN_DO := "res://assets/ui/tran_do/tran_do.svg"
const TRAN_DO_RECT := Rect2(31, 212, 438, 176) # ép dẹt theo phối cảnh mặt đất, ôm vùng xếp quân
```

- [x] **Step 2: Vẽ** ngay sau dòng `draw_rect(Rect2(0, 0, W, H), Color(0.067, 0.055, 0.047, 0.2))`:

```gdscript
	var tran := VK.tex(TRAN_DO)
	if tran != null:
		_xf(Vector2.ZERO)
		draw_texture_rect(tran, TRAN_DO_RECT, false, Color(1, 1, 1, 0.5 if battle == null else 0.2))
```

- [x] **Step 3: Kiểm**

```bash
timeout 180 "$GODOT" --headless --path godot --check-only -s res://scripts/battle_view.gd
timeout 180 "$GODOT" --headless --path godot -s res://tests/fx_test.gd
```

Kết quả: 0 FAIL.

### Task 7: Nhìn bằng mắt

- [x] **Step 1: Chụp ba tỉ lệ màn**, chép ảnh ra sau mỗi lần vì tên file trùng nhau:

```bash
U="$APPDATA/Godot/app_userdata/Vận Kiếp Demo"
for r in 1440x810 1890x810 1440x1080; do
  timeout 180 "$GODOT" --path godot --resolution $r -s res://tests/ui_shot.gd
  mkdir -p output/ui-gd1/$r && cp "$U"/ui_*.png output/ui-gd1/$r/
done
```

- [x] **Step 2: Xem từng ảnh theo danh sách**
  - Sân phủ hết bề ngang, không hở nền ở 1440×810 và 1890×810.
  - Lộ trình không đè tài nguyên bên trái; huy chương boss đúng hình.
  - Thanh cổ vật, dải yêu và đầu đệ tử hàng xa không chồng nhau.
  - Bàn chiêu mộ nằm trọn trên dock, nút "Chiêu mộ" không bị che.
  - Chân đệ tử hàng gần không bị dock che. Dock cũ cao hơn dock mới khoảng 45 px; nếu chạm chân thì ghi lại, giai đoạn 3 thay dock là hết, không sửa tạm.
  - Tên boss, "ĐỢT N", tên nét bút và tuyệt kĩ rơi từ trời không bị phần đầu màn che.
  - Kéo-thả và viền hợp thành đúng chỗ (`ui_dragging`, `ui_dragging_merge`).
- [x] **Step 3: Chơi thử một đợt** bằng cửa sổ: quay chiêu mộ, kéo đệ tử, mua và dùng đan, vào trận, bỏ qua trận, về màn chính rồi tiếp tục.
- [x] **Step 4: Gửi ảnh 1440×810 cho người dùng**, rồi viết kế hoạch chi tiết giai đoạn 2.
