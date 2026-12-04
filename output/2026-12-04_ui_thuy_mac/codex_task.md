Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước. Dùng script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, cắt khung, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: **vẽ bộ asset giao diện kiểu thuỷ mặc cho màn chơi Vận Kiếp**, theo hình mẫu `output/2026-12-04_ui_thuy_mac/mau_man_choi.webp`. Màn hiện tại để so sánh: `output/2026-12-04_ui_thuy_mac/hien_tai.png`.

Hình mẫu là bản phác: lấy phong cách (khung vàng mảnh có hoa văn góc, nền mực tối có vân giấy, nút sơn mài đỏ / vàng, tre và núi vẽ mực). Không cần sao y từng chi tiết. Phần chữ trong game do code vẽ bằng font, nên **mọi ảnh dưới đây KHÔNG có chữ**.

Phong cách chung: mục 1 của `design/codex-asset-brief.md` (thuỷ mặc + game 2D sạch; mực tối `#110E0C`, giấy cũ `#F1E8D8`, vàng kim `#D4A64A`, đỏ son `#C9442F`; nguồn sáng trên-trái). Không chữ, không watermark.

## File cần tạo

Thư mục `godot/assets/ui/` là thư mục mới. Mọi file là PNG.

| File | Kích thước | Alpha | Nội dung | Cách game dùng |
|---|---|---|---|---|
| `godot/assets/backgrounds/forest/ink.png` | 2244×926 | không | Nền sân kiểu tranh thuỷ mặc như hình mẫu: núi xa trong sương, một thác nước nhỏ, một ngôi chùa/lầu nhỏ trên đồi, rừng tre hai bên mép trái và phải, đàn hạc nhỏ trên trời. **Nửa dưới là bãi đất cát phẳng, trống**, để nhân vật đứng. | Thay cho `forest/bamboo.png`. Xem mục "Nền sân". |
| `godot/assets/ui/panel_frame.png` | 192×192 | có | Khung panel lớn: nền mực tối `#15110E` có vân giấy rất nhẹ, viền vàng mảnh hai đường, **hoa văn góc** vàng ở 4 góc như hình mẫu (góc panel Đội hình, Phường Thị, Cửu Cung Bàn). | NinePatch, lề 48 px mỗi phía. |
| `godot/assets/ui/card_frame.png` | 128×128 | có | Khung nhỏ: nền mực tối hơi sáng hơn panel (`#1E1915`), viền vàng mảnh một đường, bo góc ~10 px, không hoa văn góc. | NinePatch lề 24 px: ô bàn quay, thẻ yêu, nút cột, chip. |
| `godot/assets/ui/card_frame_red.png` | 128×128 | có | Như `card_frame.png` nhưng viền đỏ son và nền hơi ngả đỏ (thẻ "Boss đợt 10"). | NinePatch lề 24 px. |
| `godot/assets/ui/btn_red.png` | 256×96 | có | Nút sơn mài đỏ son, viền vàng, bo góc, bóng nhẹ (nút "Chiêu mộ"). | NinePatch lề 32 px. |
| `godot/assets/ui/btn_gold.png` | 256×96 | có | Nút vàng kim, viền vàng đậm, bo góc (nút "Vào trận"). | NinePatch lề 32 px. |
| `godot/assets/ui/ribbon_gold.png` | 360×80 | có | Dải lụa / cuộn giấy vàng nằm ngang, hai đầu cuộn hoặc nhọn kiểu cờ (nút "CHUẨN BỊ" góc phải header). | NinePatch ngang: lề trái/phải 64 px, trên/dưới 0. |
| `godot/assets/ui/seal_sword.png` | 128×128 | có | Ấn triện vuông đỏ son, bên trong một thanh kiếm thẳng màu ngà (cạnh logo). | Vẽ 48×48. |
| `godot/assets/ui/icon_swords.png` | 96×96 | có | Hai thanh kiếm bắt chéo, mực đen, viền sáng mảnh (trên nút "Vào trận" màu vàng). | Vẽ 36×36. |
| `godot/assets/ui/icon_taiji.png` | 48×48 | có | Biểu tượng âm dương nhỏ, mực + ngà (nút "Cột 1/2/3"). | Vẽ 16×16. |
| `godot/assets/ui/deco_bamboo.png` | 512×512 | có | Cành tre vẽ mực, mọc từ góc dưới trái lên, nét mờ dần (trang trí góc panel Đội hình và góc dưới bàn quay). | Vẽ mờ ~35% ở góc. |
| `godot/assets/ui/deco_mountains.png` | 1024×128 | có | Dải núi và mây vẽ mực rất nhạt (trang trí giữa header, sau chữ "CHƯƠNG I"). | Vẽ mờ ~40%. |
| `godot/assets/ui/cloud_l.png` | 160×48 | có | Mây cát tường vàng kim cuộn sang trái (hai bên dải số đợt ở header). | Bản `cloud_r` là bản lật ngang. |
| `godot/assets/ui/cloud_r.png` | 160×48 | có | Bản lật ngang của `cloud_l.png`. | |
| `godot/assets/ui/flourish.png` | 256×48 | có | Nét hoa văn xoắn vàng kim nằm ngang, mảnh (gạch dưới tiêu đề "Cửu Cung Bàn", dưới số đợt hiện tại). | |
| `godot/assets/ui/brush_stroke.png` | 512×48 | có | Một nét cọ mực ngang, đầu đậm đuôi tách sợi (gạch dưới dòng "Bấm Chiêu mộ để nhận đệ tử" trên sân). | |

## Quy cách NinePatch (rất quan trọng)

Godot kéo giãn phần giữa của ảnh; 4 góc giữ nguyên, 4 cạnh kéo theo một chiều. Vì vậy:
- Mọi hoa văn góc phải nằm **trọn trong ô góc** (vd panel: trong 48×48 mỗi góc).
- Cạnh giữa hai góc phải **đồng nhất theo chiều dài** (đường viền thẳng, không có hoa văn ở giữa cạnh), để kéo giãn không méo.
- Phần giữa là nền phẳng hoặc vân rất mịn, kéo giãn không lộ.
- Viền nằm sát mép ảnh (chừa tối đa 2 px trong suốt). Góc ngoài viền phải trong suốt nếu bo góc.

## Nền sân `forest/ink.png`

- Mở `godot/assets/backgrounds/forest/bamboo.png` (1122×463, đang dùng) và giữ **đúng bố cục theo chiều dọc**: đường chân trời và mép trên bãi đất ở cùng tỉ lệ chiều cao như ảnh đó. Game cắt và kéo phần đất thành sân 3 hàng (`BG_SCENE := [0.167, 0.617]` trong `godot/scripts/battle_view.gd`: khoảng 16,7%–61,7% chiều cao là phần cảnh giữ gần nguyên, phần dưới là đất bị kéo giãn).
- Kích thước 2244×926, đúng gấp đôi `bamboo.png`, để nét hơn.
- Bãi đất phẳng, sáng màu cát/đất nhạt, có vài vết nứt và cỏ lưa thưa ở mép, **không có đá to hay vật cản ở giữa**.
- 40 px sát mép trái và phải không có vật quan trọng.
- Màu: thuỷ mặc nhạt, xanh ngọc xám, đủ tương phản để chibi (áo nhiều màu) và số sát thương nổi trên nền.

## Tự kiểm tra trước khi xong

1. Đúng tên file, kích thước, alpha như bảng (góc ảnh nền trong suốt đều alpha = 0).
2. Ảnh ghép kiểm tra NinePatch `output/2026-12-04_ui_thuy_mac/ninepatch_check.png`: mỗi khung NinePatch kéo ra 2 cỡ (một cỡ nhỏ ~2× ảnh gốc, một cỡ dài ngang ~5× chiều rộng), xếp trên nền `#110E0C`. Góc không méo, cạnh không lộ vết nối.
3. Ảnh ghép `output/2026-12-04_ui_thuy_mac/sheet.png` gồm mọi icon/trang trí trên nền tối, và nền `ink.png` thu nhỏ đặt cạnh `bamboo.png` cùng chiều cao để so bố cục.

Thêm các dòng tương ứng vào `godot/assets/MANIFEST.md` (prompt dùng, kích thước, ghi chú "UI thuỷ mặc 2026-12-04").

KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `godot/main.tscn`, `project.godot`. KHÔNG sửa hay xoá ảnh có sẵn. Chỉ tạo các file trong bảng, sửa `MANIFEST.md` và ghi vào `output/2026-12-04_ui_thuy_mac/`.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-04_ui_thuy_mac/codex_report.md`: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
