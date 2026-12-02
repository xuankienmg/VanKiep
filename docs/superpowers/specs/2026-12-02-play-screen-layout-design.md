# Bố cục màn chơi — hướng C "Sân + thanh dưới gọn"

> Spec thiết kế, ngày 2026-12-02. Đã duyệt từng phần trong buổi brainstorm (mockup lưu ở `.superpowers/brainstorm/20166-1796198926/content/`).

## 1. Mục tiêu và phạm vi

Màn chơi (chuẩn bị + giao chiến, `godot/scripts/main.gd` phần `_build_play` và `godot/scripts/battle_view.gd`) đang có 5 vấn đề người chơi chọn cần giải quyết:

| Mã | Vấn đề | Cách giải quyết trong spec này |
|---|---|---|
| A | Sân đấu nhỏ (900×380 cố định, nhân vật hàng xa ~44px) | §3: sân phóng to theo cột giữa, giữ tỉ lệ |
| C | Bảng dưới 3 cột rối, nhiều chữ; lúc giao chiến 3 khung gần trống | §6: thanh đệ tử gọn có tab; thanh giao chiến gọn |
| D | Hộp dự báo yêu đè lên sân | §4: dải yêu triều nằm ngoài sân, trên đầu sân |
| E | Nhãn trên sân trông như bản debug | §5: bỏ nhãn tĩnh; chỉ dẫn chỉ hiện khi đang kéo |
| F | Khó thấy trạng thái, tài nguyên; nút "Vào trận" ở xa sân | §3.2 nút trên sân; §7 thanh trên cùng |

**Cập nhật sau khi bỏ Tàng Kinh Các** (một phiên khác đã bỏ hẳn Tàng Kinh Các trong logic: đệ tử chiêu mộ ra sân ngay ở chỗ trống, không còn `roster()` / `to_roster()` / `roster_cap`): cột trái chỉ còn Tông Môn Chiêu Mộ; thanh đệ tử không còn nút "Về Tàng Kinh" / "Ra sân"; câu tóm tắt đội hình bỏ phần Tàng Kinh Các; mọi giao diện Tàng Kinh Các còn sót trong `main.gd` / `battle_view.gd` phải gỡ (xem §8).

**Ngoài phạm vi:** bàn Tông Môn Chiêu Mộ ở cột trái giữ nguyên nội dung và cách hoạt động; màn chính, cây kĩ năng, màn kết quả không đổi; luật chơi không đổi.

**Màn hình mục tiêu:** toàn màn hình 1920×1080 (16:9), vẫn dùng được ở cửa sổ nhỏ hơn.

## 2. Khung và co giãn

- Đổi kích thước thiết kế gốc trong `project.godot` từ 1280×820 sang **1440×810** (đúng 16:9; 1920×1080 = ×1,333). Giữ `stretch/mode = "canvas_items"`, `aspect = "expand"`.
- Bố cục theo đơn vị gốc 1440×810:

```
┌──────────────────────────── thanh trên (§7, cao ~56) ───────────────────────────┐
├──────────┬──────────────────────────────────────────────────────────────────────┤
│ cột trái │ dải yêu triều (§4, cao ~32)                                          │
│ (giữ     ├──────────────────────────────────────────────────────────────────────┤
│ nguyên,  │ SÂN ĐẤU (§3) — rộng hết cột giữa (~1090), cao = rộng ÷ 2,368 (~460)   │
│ rộng 300)│                                        [nút góc dưới phải, §3.2]     │
│          ├──────────────────────────────────────────────────────────────────────┤
│          │ thanh đệ tử / thanh giao chiến (§6, cao ~110, giãn hết chiều ngang)  │
└──────────┴──────────────────────────────────────────────────────────────────────┘
```

- Khoảng cách giữa các khối 10–14 như hiện tại. Phần dọc còn thừa (nếu cửa sổ cao hơn 16:9) để trống phía dưới thanh đệ tử, không kéo giãn sân quá tỉ lệ.

## 3. Sân đấu

### 3.1 Phóng to

- `battle_view.gd` **giữ nguyên hệ toạ độ logic 900×380** (W, H, ROW_Y, xp(), gy(), kéo thả, lane, parallax không đổi).
- Đặt `bview` trong một `Control` bọc (`field_wrap`) giãn theo cột giữa. Khi `field_wrap` đổi kích thước: `k = min(wrap.w / 900, wrap.h / 380)`, đặt `bview.scale = Vector2(k, k)` và căn giữa ngang. Control.scale tự biến đổi cả hình vẽ lẫn toạ độ chuột, nên `_gui_input`, `_get_drag_data`, `_can_drop_data`, `get_local_mouse_position()` vẫn nhận toạ độ 900×380.
- Kết quả ở 1920×1080: sân hiện ~1450×615 px thật; nhân vật hàng xa ~70px.
- Rủi ro: chữ vẽ bằng `draw_string` trong sân (số sát thương, nhãn khi kéo) bị phóng theo `k` nên có thể hơi mờ. Chấp nhận ở bản đầu; nếu mờ rõ thì vẽ chữ với cỡ × k và đặt transform ngược lại cho riêng chữ.

### 3.2 Nút trên sân (góc dưới phải)

Một `Control` phủ trên sân (con của `field_wrap`, neo góc dưới phải, cách mép ~14) đổi theo pha:

| Pha | Nội dung |
|---|---|
| Chuẩn bị | Nút lớn **"⚔ VÀO TRẬN →"** (gọi `start_battle`), có ánh vàng nhẹ; **ẩn khi đang kéo đệ tử** (`get_viewport().gui_is_dragging()`) |
| Giao chiến | Cụm nhỏ **1× · 2× · 4× · Bỏ qua** (chuyển từ thanh trên xuống) |
| Hết đợt | Nút **"Tiếp tục →"** (gọi `_continue_after_battle`), thay cho nút trong bảng trạng thái hiện nay |

Nửa phải sân không có đệ tử ở pha chuẩn bị (xếp quân chỉ tới giữa sân) nên nút không che ai.

## 4. Dải yêu triều

- Một `HBoxContainer` cao ~32 ngay trên sân, thay cho hộp dự báo đang vẽ trong `battle_view._draw_prep` (xoá phần vẽ hộp `box := Rect2(600, 44, 288, 196)`).
- Nhãn "YÊU TRIỀU" + mỗi nhóm của `VK.WAVES[wave-1]` là một thẻ: ảnh nhỏ (sprite yêu ~24px), "3×", tên, viên màu hành, "khắc chế: Kim". Đợt có boss: thẻ viền đỏ "☠ BOSS · tên".
- Tooltip thẻ: HP, tốc độ, sát thương của loại yêu + câu "Yêu rải khắp sân, nhắm người đứng trước nhất".
- Khi đang chọn một đệ tử: thẻ của nhóm mà linh căn đệ tử đó khắc (`VK.KHAC[u.el] == hành nhóm`) có viền xanh; nhóm khắc đệ tử có viền đỏ. Dòng `_hint_text` "✓ khắc …" trên thẻ Tàng Kinh Các vẫn giữ, vì cột trái không đổi.
- Giao chiến: số trên thẻ = số yêu còn sống của nhóm (đếm từ `battle.enemies` theo loại + hành); hết thì thẻ mờ 40%.

## 5. Nhãn trên sân

| Nhãn | Xử lý |
|---|---|
| "SƠN MÔN" (pill góc trái trên) | Bỏ |
| "TÔNG MÔN" (pill cạnh cổng) | Bỏ |
| "KHU VỰC CHUẨN BỊ · xếp tự do · không giới hạn" | Bỏ |
| "Yêu rải khắp sân…" | Bỏ (đưa vào tooltip dải yêu triều) |
| Vùng xếp quân tô vàng, vạch đứt + chữ "giữa sân" | Chỉ hiện khi đang kéo |
| Trục số 0–10 và vạch trục | Chỉ hiện khi đang kéo |
| Bóng chỗ thả + "vị trí 3.25", ô "Hợp", bảng xem trước hợp | Giữ (vốn chỉ hiện khi kéo) |
| Tên đệ tử dưới chân người đang chọn; thanh máu, số sát thương | Giữ |
| Dòng "Kéo đệ tử từ Tàng Kinh Các vào đây" khi sân trống | Giữ |

Dải đáy tối (`_draw_footer`) vẫn vẽ để sân có mép dưới; không còn chữ số trên đó khi không kéo.

## 6. Thanh dưới sân

Thay `prep_bottom` (sel_box 3 cột) và `battle_bottom` (3 panel). Cao ~110, giãn hết chiều ngang cột giữa.

### 6.1 Chuẩn bị — đã chọn đệ tử

| Khối | Nội dung |
|---|---|
| Trái (~30%, luôn hiện) | Chân dung 72px; tên + viên hành; "Luyện Khí tầng 1 · tu vi 1"; thanh tiến độ tới cảnh giới kế + "còn N lần hợp → Trúc Cơ"; dòng "♥ 72 · ⚔ 4/s · tầm 1" |
| Giữa (tab) | **Kĩ năng** (mặc định): mỗi kĩ năng một dòng tên + mô tả ngắn, tooltip mô tả đủ; nút chọn kĩ năng khi `u.pending`. **Hợp thành (n)**: các nút hợp kèm kết quả (dùng `Game.merge_preview` / `merge_preview_lines` có sẵn) + 1 dòng hướng dẫn; tab sáng vàng nếu có lần hợp dẫn tới đột phá. **Linh căn**: giá + giới hạn lần/đợt + 4 nút hành; nút có viền xanh nếu hành đó khắc một nhóm yêu đợt này |
| Phải (~15%) | "Phế bỏ +1 ◆" |

- Khi `u.pending` (đột phá cần chọn kĩ năng) thanh tự chuyển sang tab Kĩ năng.
- Tab đang mở được nhớ khi chọn đệ tử khác (biến `sel_tab` trong main.gd).

### 6.2 Chuẩn bị — chưa chọn ai

Một dòng tóm tắt: "Đội hình: X đệ tử trên sân · khắc A/B nhóm yêu" + dòng hướng dẫn ngắn "Bấm một đệ tử để xem chi tiết. Kéo để xếp chỗ hoặc hợp thành."

### 6.3 Giao chiến

| Khối | Nội dung |
|---|---|
| Trái (~35%) | "Linh mạch mất: −N", "Yêu lọt qua: N"; khi hết đợt thêm dòng kết quả (thắng/thua) |
| Giữa | 3 dòng diễn biến mới nhất (`b.log_lines`) |
| Phải | Biểu tượng ⓘ, tooltip là chú giải màu (số xanh/đỏ, ánh lam/vàng, vệt màu dưới chân = hành) |

## 7. Thanh trên cùng

| Vùng | Nội dung |
|---|---|
| Trái | Ấn "劫"; "Đợt N/6" + 6 chấm tiến độ; nhãn pha **CHUẨN BỊ** (viền vàng) hoặc **GIAO CHIẾN · 12.4s** (viền đỏ, đồng hồ thay `b_time`) |
| Giữa | "◆ 9/14 linh thạch" (số to; nháy xanh khi tăng, đỏ khi giảm); "♥" + thanh linh mạch như thanh máu + "22/22" (đỏ khi < 30%, rung nhẹ khi mất linh mạch trong trận) |
| Phải | "Bồi linh mạch · 2◆ → +2♥" (mờ khi không đủ linh thạch hoặc đầy); nút ⚙ mở menu nhỏ: Âm thanh bật/tắt, Về màn chính |

Bỏ khỏi thanh trên: nút "Vào trận" (→ §3.2), đồng hồ + 1×/2×/4×/Bỏ qua (→ §3.2 và nhãn pha), nút Âm thanh riêng (→ menu ⚙).

## 8. Thay đổi code dự kiến

| File | Thay đổi |
|---|---|
| `godot/project.godot` | viewport 1440×810 |
| `godot/scripts/main.gd` (trước tiên) | Gỡ giao diện Tàng Kinh Các: panel và biến `roster_*`, `card_prev`, hàm kéo thả thẻ (`_drag_from_roster`, `_roster_can_drop`, `_roster_drop`, `_card_*`, `_hide_card_previews`), hiệu ứng nháy thẻ sau khi chiêu mộ, nút "Về Tàng Kinh"; chữ khoá cột trái thành "Chiêu mộ mở lại khi hết đợt" |
| `godot/scripts/main.gd` | `_build_play`: thanh trên mới; cột giữa = dải yêu triều + `field_wrap` (bview + lớp nút) + thanh dưới; tách hàm `_render_bar_unit`, `_render_bar_none`, `_render_bar_battle`, `_render_wave_strip`, `_render_topbar`; xử lý `field_wrap.resized` để đặt `bview.scale`; bỏ `prep_ctrls`/`battle_ctrls` trên header |
| `godot/scripts/battle_view.gd` | chữ sân trống thành "Khai quẻ để chiêu mộ đệ tử"; chữ khi thả lên thân người khác chỉ còn "Đổi chỗ"; bỏ vẽ hộp dự báo và các pill nhãn; vùng xếp quân, vạch giữa sân, trục số chỉ vẽ khi `gui_is_dragging()`; thêm tín hiệu/biến để main biết số yêu còn theo nhóm (hoặc main tự đếm từ `bview.battle.enemies`) |
| `godot/tests/shot.gd` | cập nhật toạ độ chụp nếu cần; thêm ảnh chụp 1920×1080 |
| `van-kiep-dac-ta.md` | mục "Chiến đấu": mô tả màn chuẩn bị / giao chiến theo bố cục mới |

`main.gd` hiện ~1350 dòng; phần thanh dưới và dải yêu triều nên tách thành hàm riêng như trên để file không phình thêm khó đọc. Không tách file mới ở đợt này (YAGNI).

## 9. Kiểm tra

- `tests/sim_test.gd` vẫn qua (logic không đổi).
- Chụp màn hình bằng script tạm ở cửa sổ 1920×1080 và 1280×720: chuẩn bị (chưa chọn / đã chọn, từng tab), đang kéo (thấy vùng xếp quân, trục, ô Hợp; nút Vào trận ẩn), giao chiến (cụm tốc độ, dải yêu triều đếm ngược, thanh giao chiến), hết đợt (nút Tiếp tục trên sân).
- Kiểm tra thủ công: kéo thả, hợp thành, đổi chỗ vẫn đúng vị trí sau khi sân phóng to (toạ độ chuột qua `Control.scale`).
