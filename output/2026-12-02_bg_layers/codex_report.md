Đã xuất 7 tệp PNG sRGB, mỗi tệp **1920×800**, trong [godot/assets/backgrounds](/D:/projects/VanKiep/godot/assets/backgrounds):

- `bg_lane_sky.png`
- `bg_lane_mountains_far.png`
- `bg_lane_mountains_mid.png`
- `bg_lane_clouds.png`
- `bg_lane_trees.png`
- `bg_lane_ground.png`
- `bg_lane.png` — ảnh ghép đục, thay bản cũ

Prompt ImageGen và ghi chú xuất ảnh đã được ghi vào [MANIFEST.md](/D:/projects/VanKiep/godot/assets/MANIFEST.md).

**Tự kiểm tra**

1. Chồng sáu lớp cho kết quả khớp từng pixel với `bg_lane.png`, kín và liền mạch.
2. Dịch riêng từng lớp 2–5 sang trái và phải 40 px. Cả tám ảnh thử đều kín, không thấy vết cắt. Hai mép ngang của lớp mây khớp từng pixel.
3. Chồng khung 50% lên lớp sân. Cả ba vạch chân ở y=476, 585 và 699 đều nằm trên mặt đá phẳng. Cổng và bậc thềm nằm gọn trong khối đỏ bên trái.

Không phát hiện điểm chưa đạt trong các kiểm tra trên. Đã xóa script và ảnh kiểm tra tạm.