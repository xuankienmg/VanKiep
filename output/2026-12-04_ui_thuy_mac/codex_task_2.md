Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng ImageGen như đợt trước, script tạm để ngoài godot/ (xoá sau khi dùng). Nếu bước nào không làm được, nêu rõ lý do.

Task: **đợt 2 asset UI thuỷ mặc**. Đợt 1 (`output/2026-12-04_ui_thuy_mac/codex_report.md`) đã gắn vào game, nhưng còn xa hình mẫu `output/2026-12-04_ui_thuy_mac/mau_man_choi.webp`. Ảnh chụp game hiện tại: `output/2026-12-04_ui_thuy_mac/sau_khi_lam.png`. Các ảnh so từng vùng (trên: mẫu, dưới: game): `cmp_hdr.png`, `cmp_board.png`, `cmp_dock.png` trong cùng thư mục.

Chỗ lệch lớn nhất là **nền**: trong mẫu, nền trang, nền panel và nền ô đều là **giấy nâu ấm cũ có vân sợi và vệt mực loang nhẹ** (khoảng `#2A2119` → `#1C1611`). Game hiện tại là màu đen phẳng (`#15110E`). Hãy nhìn kỹ mẫu để bắt đúng tông nâu và độ vân.

Không chữ, không watermark. Phong cách chung: mục 1 `design/codex-asset-brief.md`.

## File cần tạo hoặc ghi đè

| File | Kích thước | Alpha | Nội dung | Cách game dùng |
|---|---|---|---|---|
| `godot/assets/ui/bg_page.png` | 1920×1080 | không | Nền cả màn chơi: giấy nâu tối ấm có vân sợi, vệt mực loang rất nhẹ. Thêm núi mực mờ ở dải trên cùng (cao ~110 px, đặc biệt hai bên vùng giữa, như sau chữ "CHƯƠNG I" trong mẫu) và một khóm tre mực mờ ở góc dưới trái. Phần giữa trống và đều để panel đặt lên không rối. | TextureRect phủ cả màn, sau mọi panel. |
| `godot/assets/ui/panel_frame.png` (ghi đè) | 192×192 | có | Giữ đúng kiểu viền và hoa văn góc của bản hiện tại, nhưng **phần giữa đổi thành giấy nâu ấm có vân** (`#261E17` có sợi giấy, vệt mực nhạt), giống nền panel trong mẫu. Viền vàng có thể mảnh hơn một chút. | NinePatch lề 48 px. |
| `godot/assets/ui/card_frame.png` (ghi đè) | 128×128 | có | Ô nhỏ như các ô 3×3 trong mẫu: nền giấy nâu hơi sáng hơn panel (`#2E251C`), **có vân và tối dần ở mép trong** (bóng trong nhẹ), viền vàng rất mảnh, bo góc ~12 px. | NinePatch lề 24 px: ô bàn quay, thẻ yêu, nút cột, chip. |
| `godot/assets/ui/card_frame_red.png` (ghi đè) | 128×128 | có | Như `card_frame.png` mới, viền đỏ son, nền ngả đỏ nâu. | NinePatch lề 24 px. |
| `godot/assets/ui/card_paper.png` | 192×240 | có | Thẻ hàng Phường Thị: **giấy ngà cũ** (`#EFE3CB` → `#D9C7A4` ở mép) có vân sợi, mép hơi ố, có vệt mực núi rất nhạt ở nửa dưới, bo góc ~10 px, viền nâu vàng mảnh. Xem 4 thẻ trong mẫu. | NinePatch lề 28 px. |
| `godot/assets/ui/header_line.png` | 1024×24 | có | Đường viền đáy header: hai đường vàng mảnh song song, **hai đầu có hoa văn góc kiểu khung chữ nhật** như mẫu (góc dưới trái và phải của header). Giữa đường đồng nhất. | NinePatch ngang: lề trái/phải 64 px, trải hết bề ngang màn. |
| `godot/assets/ui/icon_gear.png` | 64×64 | có | Bánh răng cài đặt màu ngà sáng (`#E8DCC4`), viền tối mảnh, kiểu phẳng, như góc phải trên mẫu. | Vẽ 32×32. |

## Quy cách NinePatch

Như đợt 1: hoa văn góc nằm trọn trong ô góc; cạnh đồng nhất theo chiều kéo; phần giữa là vân **mịn, không có chi tiết lớn** (kéo giãn 3–6 lần không lộ). Viền sát mép, góc ngoài trong suốt nếu bo.

## Tự kiểm tra

1. Đúng tên, kích thước, alpha; góc ảnh alpha = 0 (trừ `bg_page.png`).
2. `output/2026-12-04_ui_thuy_mac/ninepatch_check_2.png`: mỗi NinePatch mới kéo 2 cỡ (2× và 5× bề ngang) trên nền `bg_page.png`.
3. `output/2026-12-04_ui_thuy_mac/mock_2.png`: ghép thử bố cục thô (dùng ảnh mới: nền trang + 1 panel + 3 ô + 1 thẻ giấy) cạnh vùng tương ứng cắt từ mẫu, để so tông màu. Tông nâu phải gần mẫu.

Thêm/sửa các dòng tương ứng trong `godot/assets/MANIFEST.md` (ghi chú "UI thuỷ mặc đợt 2").

KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `godot/main.tscn`, `project.godot`. Chỉ ghi các file trong bảng, `MANIFEST.md` và thư mục `output/2026-12-04_ui_thuy_mac/`.

Khi xong, ghi `output/2026-12-04_ui_thuy_mac/codex_report_2.md`: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm chưa đạt.
