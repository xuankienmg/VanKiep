# Biểu tượng cô đọng cho cây kỹ năng

Ngày: 2026-12-05. Hướng được người dùng chọn: chuyển sang biểu tượng cô đọng.

## Mục tiêu

Nhận ra hình chính ở kích thước nút 60–72 px và khi khóa; giữ chất tu tiên, giảm nhiễu do tranh nền và viền lặp.

## Các hướng đã cân nhắc

- Giản lược tranh cũ: giữ phong cách nhưng vẫn nhiều chi tiết khi thu nhỏ.
- Biểu tượng cô đọng: người dùng đã chọn; mỗi nút có một hình chính, hình dáng rõ, khoảng trống rộng.

## Thiết kế đề xuất để duyệt

- Thay hình của 88 nút ngoài gốc; giữ tranh Nhập Môn ở trung tâm.
- Mỗi biểu tượng chỉ một chủ thể chính, tối đa một dấu phụ để phân biệt các kỹ năng cùng họ. Không phong cảnh, mây nền, chữ hoặc khung trang trí trong ảnh.
- Hình chiếm khoảng 65–75% khung, nền trong suốt, nét lớn và ánh sáng nhẹ. Màu theo nhánh hiện tại; giao diện vẽ nền tròn tối và một vòng viền trạng thái.
- Thiên Cơ: bát quái tối giản; Thương Lộ: xe hàng; Ngộ Tính: hoa sen; Luyện Thể: nắm đấm; Tụ Bảo: tinh thạch. Các nút khác chọn hình theo tác dụng trong dữ liệu, tránh tái dùng cùng hình cho những tác dụng khác nhau.
- Bản khóa giữ hình dáng, giảm màu và độ sáng nhưng vẫn dễ nhận biết; bản có thể mở và đã học dùng màu nhánh. Nút đang chọn giữ vòng chọn sáng.
- Dưới nút chỉ hiển thị tên theo ngưỡng zoom hiện tại; mô tả, giá và yêu cầu xem ở bảng chi tiết đang có. Nút tương lai vẫn có trạng thái Sắp có ở bảng chi tiết.
- Quyết định khi triển khai: tên ưu tiên phía dưới, thử phía trên/hai bên nếu bị che; khi không còn khoảng trống thì ẩn nhãn đó, đọc tên đầy đủ bằng tooltip hoặc bảng chi tiết. Bố trí được cache theo vị trí/zoom; kiểm tra không đè các hình hoặc nhãn khác.
- Giữ tên file và cách ánh xạ icon để bản Godot và mockup HTML dùng cùng bộ ảnh. Cập nhật mockup cho nền và chữ tương ứng.

## Phạm vi và kiểm tra

Tài sản: `godot/assets/skills/`, nguồn ảnh và bảng ánh xạ trong `output/`, ghi nguồn ở `godot/assets/MANIFEST.md`. Hiển thị: `godot/scripts/tree_view.gd`, `godot/scripts/ui/ui_tree.gd`, `design/SkillTree.html`.

Luật, giá, hiệu ứng và vị trí cây giữ nguyên. Kiểm tra đủ cặp ảnh thường/khóa cho toàn bộ dữ liệu; import Godot; kiểm tra ảnh chụp cây và bảng chi tiết ở nhiều mức zoom. Xem lại ở kích thước thực tế để bảo đảm hình khóa không hòa vào nền và các họ kiếm/lôi/đan không bị lẫn.

Trạng thái: người dùng đã duyệt thiết kế và triển khai bằng “ok chốt”.
