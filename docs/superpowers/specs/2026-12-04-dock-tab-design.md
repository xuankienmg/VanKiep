# Dock dưới dạng tab + panel nhân vật + thống kê sát thương

Ngày: 2026-12-04 · Trạng thái: đã duyệt thiết kế

## Mục tiêu

Dock dưới màn chơi hiện chia đôi **Đội hình | Phường Thị**; thẻ chi tiết đệ tử (`detail_pop`) nổi đè lên sân, che chiến trường. Đổi thành:

- **Panel trái — Nhân vật**: thông tin đệ tử đang chọn, thay hẳn `detail_pop`.
- **Panel phải — 4 tab**: **Đội hình · Phường Thị · Túi đan · Thống kê**.
- Tab **Thống kê** mới: sát thương gây ra theo từng đệ tử, xem **Đợt này** hoặc **Cả ván**, cập nhật trực tiếp trong trận.

Không đổi luật chơi, kinh tế hay cân bằng. Mô phỏng vẫn tất định.

## 1. Bố cục dock

Dock giữ chiều cao `DOCK_H` (196). `HBoxContainer` `dh` chứa hai panel `_dock_frame()`:

| Panel | Tỉ lệ ngang | Nội dung |
|---|---|---|
| Nhân vật (trái) | ~0,42 | đệ tử đang chọn |
| Tab (phải) | ~0,58 | hàng tab + nội dung tab đang mở |

### 1.1 Panel Nhân vật

Nội dung lấy từ `_render_bar_unit(u)` hiện tại, sắp lại cho vừa ~560 × 170 px:

- Tiêu đề: chân dung nhỏ, tên môn phái, pill hành; góc phải là nút nhỏ **Phế bỏ +N◆** (chỉ lúc chuẩn bị). Bỏ nút **Đóng**: bấm lại thẻ đang chọn ở tab Đội hình (hoặc trên sân) để bỏ chọn như hiện nay.
- Cột trái: cảnh giới · tu vi · vị trí, thanh hợp thành (`_realm_bar`), "còn N lần hợp → …", chỉ số Máu / Công / Tốc đánh / Tầm.
- Cột phải: dòng **Chủ động** và danh sách bị động (`_skill_line`), trong `ScrollContainer` dọc.
- Chưa chọn đệ tử: dòng nhắc mờ "Chọn một đệ tử để xem chi tiết".
- Trong trận: vẫn xem được đệ tử đang chọn (`start_battle` không bỏ chọn nữa); chỉ đọc, ẩn Phế bỏ; chỉ số tĩnh — máu trực tiếp xem ở tab Đội hình.

`detail_pop` và mã định vị nó trong `_fit_field()` bị xoá.

### 1.2 Hàng tab

Tự dựng (không dùng `TabContainer` của Godot) để hợp theme thuỷ mặc: một `HBoxContainer` các nút chữ `heading` cỡ ~22; tab đang mở chữ vàng sáng + gạch chân vàng, tab khác chữ mờ. Bên phải hàng tab là vùng phụ của tab đang mở (vd. chú thích Đội hình, nút "Làm mới · N◆" của Phường Thị, nút gạt Đợt này / Cả ván của Thống kê).

Dưới hàng tab là bốn `Control` con; chỉ con của tab đang mở `visible = true`. Biến trạng thái mới trong `ui_base.gd`: `dock_tab: String` (`"roster" | "shop" | "bag" | "stats"`, mặc định `"roster"`), `dock_tab_prev: String`, `stats_scope: String` (`"wave" | "run"`, mặc định `"wave"`).

### 1.3 Nội dung từng tab

- **Đội hình**: `roster_row` + `roster_hint` hiện tại, không đổi logic `_render_roster`.
- **Phường Thị**: 4 lá phù của `_render_shop`, nút Làm mới chuyển lên vùng phụ của hàng tab. Bỏ hàng "Túi đan:" khỏi đây.
- **Túi đan**: mỗi đan trong `shop.bag` là một thẻ nhỏ (biểu tượng, tên, mô tả, nút **Dùng**); điều kiện khoá nút và tooltip giữ nguyên như nút túi đan hiện tại (`pill_needs_target`, `pill_blocked`, cần chọn đệ tử). Bên dưới là dòng "Đang hiệu lực" liệt kê `shop.active` (tên + số đợt/lần còn lại nếu có). Túi trống: "(trống)". Nhãn tab kèm số đan, vd. "Túi đan (2)".
- **Thống kê**: xem mục 3.

## 2. Hành vi theo pha

| Sự kiện | Tab |
|---|---|
| Vào trận (`start_battle`) | lưu `dock_tab_prev = dock_tab`, chuyển sang `"stats"`, `stats_scope = "wave"` |
| Hết trận, về chuẩn bị (`_continue_after_battle`) | trở lại `dock_tab_prev` |
| Bắt đầu ván mới (`start_run`) | `"roster"` |

Trong trận mọi tab vẫn bấm xem được; nút mua / làm mới / dùng đan bị khoá như hiện nay (`G.phase != "prep"`).

## 3. Thống kê sát thương

### 3.1 Ghi trong mô phỏng (`battle.gd`, `passive_fx.gd`)

- `Battle` thêm `var dmg_by := {}` — khoá là `u.id` của đệ tử, giá trị là sát thương thực (float).
- Hàm `Battle.credit(f, e, d)`: nếu `f` là đệ tử thì cộng `minf(d, max(e.hp, 0))` (tính **trước** khi trừ máu — không tính phần dư sau khi yêu chết) vào `dmg_by[f.u.id]`. Chỉ ghi, không đổi gì trong trận → vẫn tất định.
- Các chỗ đệ tử gây sát thương cho yêu, đều gọi `credit`:
  - đòn đánh/thần thông: `battle.gd` nhánh `else` trừ `tgt.hp` (~dòng 258–259);
  - Phần Thiên nổ lan (~dòng 384–385): ghi cho đệ tử đã hạ yêu `k` — thêm khoá `last_src` (bản ghi đệ tử) vào yêu mỗi lần đệ tử đánh trúng, nổ lan dùng `k.last_src`;
  - phản sát thương Huyền Giáp (`passive_fx.gd` `on_hit_taken`, ~dòng 234–235): nguồn là `tgt` (đệ tử bị đánh);
  - độc (`passive_fx.gd` `tick_poison`, ~dòng 265–266): khi gây độc (~dòng 183–185) lưu `tg["psn_src"] = u` (đệ tử mạnh nhất hiện hành — cùng điều kiện "lấy mức mạnh hơn"); tick độc ghi cho `en.psn_src`.
- Nguồn sát thương mới thêm sau này cũng phải gọi `credit` (ghi chú ở đầu hàm).

### 3.2 Cộng dồn theo ván (`game.gd`)

- `Game` thêm `var dmg_run := {}` và `var dmg_wave := {}`; `begin_battle()` giữ tham chiếu trận vừa tạo (`cur_battle`).
- `finish_wave(res)`: `dmg_wave = cur_battle.dmg_by.duplicate()`, cộng từng khoá vào `dmg_run`, rồi `cur_battle = null`. Không đổi chữ ký `finish_wave`.
- Hợp thành (`merge(target_id, donor_id)`): sát thương của `donor_id` (cả `dmg_run` lẫn `dmg_wave`) cộng vào `target_id`, rồi xoá khoá donor. Phế bỏ (`remove_unit(id)`): xoá khoá khỏi `dmg_run`/`dmg_wave`.
- Bot/test gọi `finish_wave` mà không qua `begin_battle` → `cur_battle == null` thì bỏ qua phần cộng dồn.

### 3.3 Hàm thuần (`play_ui.gd`)

`PlayUI.dmg_rows(units: Array, dmg: Dictionary) -> Array` — trả mảng `{id, dmg, pct}` cho mọi đệ tử trong `units` (kể cả 0), sắp giảm dần theo `dmg`, hoà thì theo thứ tự trong `units`; `pct` = phần của tổng (tổng 0 → mọi `pct` = 0).

### 3.4 Tab Thống kê

- Vùng phụ: nút gạt **Đợt này / Cả ván** (`stats_scope`) và tổng sát thương.
- Nguồn số: "Đợt này" = `bview.battle.dmg_by` nếu đang có trận, không thì `G.dmg_wave`; "Cả ván" = `G.dmg_run` cộng thêm `bview.battle.dmg_by` khi đang trong trận (chưa `finish_wave`).
- Mỗi đệ tử một hàng trong `ScrollContainer` dọc: chân dung nhỏ (24 px) + pill hành, tên môn phái, thanh ngang tô màu hành dài theo `pct` so với hàng cao nhất, số sát thương (`Battle.dmg_text`) và `%`.
- Cập nhật mỗi khung trong trận bằng đường render hiện có của dock (cùng chỗ `_render_roster` làm mới máu); chưa đánh đợt nào: "Chưa có số liệu — vào trận để ghi".

## 4. Thay đổi theo file

- `scripts/ui/ui_base.gd`: biến `dock_tab`, `dock_tab_prev`, `stats_scope`, tham chiếu các panel tab; khai báo trước hàm render tab nếu tầng trước cần gọi.
- `scripts/ui/ui_play.gd`: dựng lại dock (panel Nhân vật + hàng tab + 4 vùng nội dung); chuyển `_render_bar_unit` vào panel Nhân vật; tách `_render_bag`, thêm `_render_stats`, `_set_dock_tab`; xoá `detail_pop`; chuyển tab ở `start_run` / `start_battle` / `_continue_after_battle`.
- `scripts/battle.gd`, `scripts/passive_fx.gd`: `dmg_by`, `credit`, `last_src`, `psn_src`.
- `scripts/game.gd`: `dmg_run`, `dmg_wave`, `cur_battle`, cộng dồn ở `finish_wave`, xử lý hợp thành / phế bỏ.
- `scripts/play_ui.gd`: `dmg_rows`.

## 5. Kiểm thử

- `tests/sim_test.gd`:
  - sau `run_to_end()`, tổng `dmg_by` bằng tổng máu yêu bị trừ (cắt ở 0) với một trận không có nguồn sát thương ngoài đệ tử; mọi khoá là id đệ tử trên sân;
  - chạy cùng seed hai lần cho `dmg_by` giống hệt (tất định);
  - `finish_wave` cộng `dmg_wave` vào `dmg_run`; hợp thành gộp khoá; phế bỏ xoá khoá.
- `tests/ui_test.gd`: `dmg_rows` — sắp xếp, hoà, tổng 0, đệ tử không có khoá.
- Chạy toàn bộ test hiện có (`sim_test`, `passive_test`, `ui_test`, `audio_test`, `fx_test`).
- Chụp `tests/ui_shot.gd` (1920×1080) ở pha chuẩn bị (có/không chọn đệ tử, từng tab) và trong trận để soát bố cục; cập nhật `ui_shot.gd` nếu cần chụp thêm tab.

## Ngoài phạm vi

- Sát thương chịu vào / hồi máu (chỉ đo sát thương gây ra).
- Lưu thống kê qua màn Kết quả hay giữa các ván.
- Lỗi có sẵn ở `tests/shot.gd` (gán `over` trên `Nil`) — xử lý riêng.
