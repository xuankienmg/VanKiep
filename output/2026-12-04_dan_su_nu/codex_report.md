# Nữ Đan sư Vận Kiếp

Dùng ImageGen để vẽ lại nhân vật và hai icon. Dùng script tạm ngoài Godot để làm sạch alpha, căn khung, ghép ảnh kiểm tra và đối chiếu từng pixel của atlas. Ba dòng trong `godot/assets/MANIFEST.md` đã cập nhật prompt và ghi chú “v2 nữ đan sư”.

## Tệp đã cập nhật

- `godot/assets/characters_chibi/dan_su.png` — 256 × 256, chibi toàn thân.
- `godot/assets/characters/portrait_dan_su.png` — 512 × 512, chân dung nửa người.
- `godot/assets/characters/dan_su.png` — 256 × 256, sprite toàn thân tỉ lệ thường.
- `godot/assets/skills/passive_icons.png` — 1254 × 1254 RGB. Đã thay Mộc Linh Độc Đan và Bách Hoa Mê Hương ở hàng 4, cột 2 và 5.

## Kiểm tra

1. Ba tệp nhân vật đúng tên và kích thước, alpha bằng 0 ở cả bốn góc mỗi ảnh. Quan sát cả ba bản thấy đầu và mặt quay sang phải ở góc 3/4.
2. [contact_sheet.png](contact_sheet.png) (696 × 392) ghép bốn đệ tử trên nền #B9A07F với đường chân chung ở hàng 100 px và 48 px, hai chân dung đặt cạnh nhau ở 160 px. Dải lụa và dáng áo phân biệt Đan sư ở cả hai cỡ. Đỉnh, khói và viên đan rõ ở 100 px. [icons_check.png](icons_check.png) (1242 × 222) ghép sáu ô 202 × 202 theo đúng thứ tự hàng 4. So sánh atlas trước và sau cho thấy 40.800 và 40.792 pixel đổi trong hai vùng tương ứng, 0 pixel đổi ngoài hai vùng.
3. Với ngưỡng alpha ≥ 24, chibi có biên ngang x = 23–232 và biên dọc y = 18–235. Chân kết thúc tại mốc 236/256 (92,2%), hình cao 218/256 (85,2%). Đầu tính từ đỉnh búi đến cằm khoảng 36% chiều cao toàn thân. Đã nén nhẹ phần dưới đầu để tăng tỷ lệ chibi.

Ở 48 px, viên đan đọc như một điểm sáng xanh và chi tiết ba chân đỉnh khó phân biệt. Chưa kiểm tra ảnh trong giao diện Godot, phần đánh giá thị giác dựa trên ảnh ghép.
