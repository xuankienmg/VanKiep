# Bộ biểu tượng cây kỹ năng — 2026-12-05

Đã thay 88 biểu tượng ngoài gốc và 88 bản khóa bằng hình cô đọng, không nền phong cảnh hoặc khung trang trí trong ảnh. Tranh trung tâm giữ nguyên.

- `preview.png`: đối chiếu ảnh thường/khóa ở 60 px.
- `tree-center.png`, `tree-overview.png`, `tree-locked-detail.png`, `tree-1280.png`: hình chụp bằng Godot 4.7.2.
- `mapping.json`: ánh xạ nút/chủ thể/ô nguồn lúc sinh ảnh; `sources.json`, `*-host.txt`, `raw/`: nguồn công cụ và prompt tạo ảnh. Nội dung mô tả gameplay trong mapping là ảnh chụp dữ liệu lúc bắt đầu, không là nguồn luật game.
- `qa.json`: 88 strict QA pass; cặp ảnh 256×256 RGBA, alpha giống nhau; `layout-qa.json`: 0 nhãn đè hình hoặc nhãn khác ở bốn trạng thái chụp.
- `processed/`: đầu ra và metadata xử lý; có giữ các bước thử trước khi chỉnh ranh giới lưới. Tài sản cuối cùng ở `godot/assets/skills/`.

Tái xuất từ tranh nguồn: `python tools/finish_skill_icons.py`. Chụp lại bằng `godot --path godot --resolution 1440x810 -s res://tests/tree_icons_shot.gd`; dùng binary Godot đã cài, đặt log-file vào workspace nếu thư mục user bị chặn. Script chụp sử dụng hồ sơ trong bộ nhớ.

Nguồn ảnh: OpenAI image_gen tích hợp, model do công cụ quản lý; không có số chi phí API. Gemini bị chặn trước khi gửi yêu cầu, không được dùng. Doctor ghi `python.path` cảnh báo nhiều interpreter; đã dùng Python 3.14.10. Các dependency/route thiếu trong doctor không cần cho đường xử lý đã chọn.

Giới hạn môi trường: Godot import thoát 0 nhưng không ghi được editor settings vào thư mục user; khi chụp runtime không tạo được shader cache ở user://. Parse script thành công, không thiếu tài nguyên, bốn ảnh chụp được tạo. Các cảnh báo này không phải kết quả QA ảnh.
