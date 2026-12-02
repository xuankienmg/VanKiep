Task: vẽ lại lớp cây của nền sơn môn Vận Kiếp (godot/assets/backgrounds/bg_lane_trees.png).

Bối cảnh: đợt trước bạn đã giao 6 lớp theo mục 11 của design/codex-asset-brief.md. Năm lớp kia đạt, chỉ lớp cây còn sơ sài: chỉ có 2 cây tùng tí hon và một khóm trúc lẻ có rễ lộ ra trên mép sân, trông như dán lên. Ảnh đính kèm: bg_lane.png hiện tại (ảnh ghép 6 lớp) và bg_lane_layout_guide.png (khung bố cục 1920×800).

Yêu cầu cho bg_lane_trees.png mới (1920×800, PNG sRGB, alpha thật, viền sạch, cùng phong cách thủy mặc với các lớp khác, nguồn sáng trên-trái):
- Bên phải (x ≈ 1600–1920): một **rừng trúc** dày vừa, nhiều thân cao thấp khác nhau, ngọn khoảng y 120–200, gốc chìm trong sương ở khoảng y 330–355 (không thấy rễ, không có gốc cắt ngang). Càng sang phải càng rõ, mép trái của rừng tan dần vào sương. Vẽ liền ra sát mép phải.
- Dọc mép sau của sân (y khoảng 260–355): một **hàng cây thấp** nhìn từ xa — vài cụm tùng thủy mặc, vài cây lá đỏ/vàng thu, vài bụi thấp — rải không đều từ x ≈ 280 đến x ≈ 1600, có khoảng trống giữa các cụm. Cây phải đủ lớn để đọc được ở cỡ hiển thị (game thu ảnh còn 0,475 lần): cây tùng cao khoảng 60–110px trên ảnh gốc. Gốc cây chìm vào dải sương ở chân trời, không đứng lộ trên mặt sân.
- Có thể thêm 1–2 cành tùng vươn vào từ mép trên trái (x 0–300, y 0–120) nếu hợp bố cục, nhưng không che nhãn UI ở x 29–259, y 25–65.
- Giới hạn: **không có gì dưới y = 358** (không lấn xuống sân). Vùng x 1263–1869, y 93–505 (hộp dự báo UI đè lên): cây ở đây phải nhạt, tương phản thấp. Không chữ, không nhân vật, không quầng trắng quanh cây.
- Lớp này lệch parallax nhiều nhất (khoảng ±13px trên màn hình ≈ ±27px ảnh gốc): vẽ liền mạch ra hai mép, không có vật quan trọng bị cắt đột ngột ở mép.

Sau đó:
1. Ghép lại bg_lane.png từ 6 lớp theo thứ tự sky → mountains_far → mountains_mid → clouds → trees → ground (ghi đè bg_lane.png; KHÔNG sửa 5 lớp còn lại).
2. Tự kiểm tra: (a) ảnh ghép không lỗ, cây hoà vào cảnh, gốc cây chìm trong sương; (b) dịch lớp cây trái/phải 40px trên nền đã ghép: không lộ vết cắt; (c) không có pixel alpha > 0 nào ở y ≥ 358.
3. Cập nhật dòng bg_lane_trees.png và bg_lane.png trong godot/assets/MANIFEST.md.

KHÔNG sửa godot/scripts/, godot/tools/, godot/tests/, godot/main.tscn, project.godot; không chạy godot/tools/split_bg_lane.gd; không xoá file nào khác. Script kiểm tra tạm để ngoài godot/ và xoá sau khi dùng.

Khi xong, trả lời ngắn: file đã tạo, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
