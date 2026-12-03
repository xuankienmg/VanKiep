Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: vẽ **một thanh phi kiếm** dùng làm "đạn" cho đòn đánh của Kiếm tu trong Vận Kiếp (kiếm bay từ tay Kiếm tu tới yêu, như một mũi tên).

Bối cảnh: các hiệu ứng trong trận là pixel art của pixelfx (xem vài file mẫu: godot/assets/fx/atk_kiem_kim.png, atk_act_kiem_kim.png — sprite sheet, nét pixel, có quầng sáng). Nhân vật chibi ở godot/assets/characters_chibi/kiem_tu.png cầm một thanh kiếm thẳng (jian) — phi kiếm nên cùng kiểu thanh kiếm đó. Phong cách chung theo mục 1 của design/codex-asset-brief.md, nhưng thanh kiếm này phải hợp với hiệu ứng **pixel art** (nét pixel rõ, ít màu, không mịn kiểu tranh vẽ).

Quy cách:
- File: `godot/assets/fx/proj_sword.png`, **128×32 px**, PNG nền trong suốt thật (góc ảnh alpha = 0), không chữ, không bóng đổ.
- Thanh kiếm thẳng (jian) nằm ngang, **mũi kiếm chỉ sang PHẢI**, chuôi bên trái; căn giữa theo chiều dọc; dài ~120 px (chừa 4 px mỗi đầu).
- Pixel art: lưỡi bạc sáng (2–3 sắc độ), sống kiếm có một đường sáng, chắn kiếm và chuôi màu vàng kim/nâu đậm, tua kiếm ngắn ở chuôi (tuỳ chọn). Viền tối 1 px để đọc rõ trên nền sân đá sáng (#B9A07F).
- **Màu trung tính** (bạc/trắng/vàng kim): game tự tô quầng sáng theo hành (Kim/Mộc/Thủy/Hỏa/Thổ), nên KHÔNG tô màu hành lên kiếm.
- Có thể thêm quầng sáng trắng mờ rất nhẹ quanh lưỡi (alpha ≤ 30%), không vệt đuôi (game tự vẽ vệt).

Tự kiểm tra trước khi xong:
1. Đúng tên file, đúng 128×32, góc alpha = 0, mũi kiếm ở bên phải.
2. Ghép thử lên nền #B9A07F ở cỡ thật (1×) và thu nhỏ còn 48×12: vẫn đọc ra là một thanh kiếm, không quầng viền trắng.
3. Lưu ảnh ghép kiểm tra vào output/2026-12-03_sword_projectile/contact_sheet.png.

Ghi vào godot/assets/MANIFEST.md (file | kích thước | prompt đã dùng | ghi chú: "phi kiếm, đạn Kiếm tu").

KHÔNG sửa hay xoá file nào khác trong godot/ (kể cả godot/scripts/, godot/tests/, các file fx khác). Chỉ tạo godot/assets/fx/proj_sword.png và sửa MANIFEST.md.

Khi xong, ghi báo cáo ngắn vào output/2026-12-03_sword_projectile/codex_report.md: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
