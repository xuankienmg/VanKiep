Task: vẽ nền sơn môn Vận Kiếp thành 6 lớp parallax.

Đọc và làm đúng mục 11 ("Đợt 5 — nền sơn môn nhiều lớp") trong design/codex-asset-brief.md, cùng phong cách ở mục 1, các số đo ở mục 9, và quy tắc giao nộp ở mục 7. Ảnh đính kèm là design/bg_lane_layout_guide.png (khung bố cục 1920×800); bg_lane.png hiện tại là bản bạn đã vẽ ở đợt trước, giữ thiết kế sân và cổng của nó cho lớp 6.

Cần giao trong godot/assets/backgrounds/ (mỗi file đúng 1920×800, PNG sRGB):
1. bg_lane_sky.png (đục)
2. bg_lane_mountains_far.png (alpha)
3. bg_lane_mountains_mid.png (alpha)
4. bg_lane_clouds.png (alpha mềm, lặp ngang liền mạch: mép trái nối khớp mép phải)
5. bg_lane_trees.png (alpha)
6. bg_lane_ground.png (alpha phía trên y≈350, trừ cổng)
7. bg_lane.png = 6 lớp chồng sẵn, đục (ghi đè bản cũ; đã có bản sao lưu).

Yêu cầu bắt buộc:
- Mỗi lớp vẽ trọn cả phần bị lớp trước che (chân núi sau mây, trời sau cổng và sau núi).
- Lớp 6: ba hàng chân y = 476 / 585 / 699 nằm trên mặt đá phẳng; cổng và bậc thềm trong x < 260; sân trống x 272–1895; dải đáy y 750–800 trơn tối.
- Vùng x 1263–1869, y 93–505 giữ ít chi tiết, tương phản thấp ở mọi lớp.
- Không chữ, không nhân vật, không khung, không quầng viền quanh vật thể trong suốt.

Tự kiểm tra trước khi xong (dùng script tạm ngoài thư mục godot/, xoá sau khi dùng):
- Chồng 6 lớp theo thứ tự 1→6: phải ra bức tranh liền, không lỗ.
- Dịch thử từng lớp 2–5 sang trái và phải 40px: không lộ chỗ trống hay vết cắt.
- Chồng ảnh khung lên lớp 6 với độ mờ 50%: vạch hàng nằm trên mặt đá, cổng trong khối đỏ bên trái.

Ghi mỗi file vào godot/assets/MANIFEST.md (file | kích thước | prompt đã dùng | ghi chú).

KHÔNG sửa godot/scripts/, godot/tools/, godot/tests/, godot/main.tscn, project.godot, và không chạy godot/tools/split_bg_lane.gd. Không xoá file nào khác.

Khi xong, trả lời ngắn: danh sách file đã tạo kèm kích thước, kết quả 3 bước tự kiểm tra, và điểm nào chưa đạt.
