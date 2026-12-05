# SDD ledger — plan: docs/superpowers/plans/2026-12-05-bieu-tuong-cay-ky-nang.md

- Người dùng duyệt thiết kế và thực hiện: “ok chốt”.
- Pre-flight: Task 1 giữ tên file PNG; Task 2 tiếp tục nạp đúng tên và hậu tố `_locked`.
- Ruling: làm trong checkout đang mở trên nhánh balance/cay-v3, chỉ sửa tài sản và giao diện cây — nhiều thay đổi gameplay/âm thanh khác đang có, không đưa vào commit hay sửa chúng.
- Ruling: đây là thay đổi ảnh và kiểu hiển thị có thể đảo ngược; kiểm tra bằng import Godot, ảnh chụp và kiểm tra đầy đủ tài sản, không thêm test chỉ lặp lại mã giao diện.
- Tạo ảnh: Gemini không gửi được do DNS; yêu cầu mở mạng bị auto-review từ chối vì chưa duyệt gửi prompt dự án sang Gemini. Chuyển sang công cụ ảnh OpenAI tích hợp, không dùng đường vòng gọi Gemini.
- Doctor: WARN python.path (nhiều python.exe trên PATH); dùng Python 3.14.10 đã xác định. Các route/dependency thiếu không dùng tới: resvg-py, OpenAI API key, xAI, BytePlus, fal, Grok CLI.
- Task 1: đang sinh sheet alpha bằng công cụ image_gen tích hợp; ánh xạ 88 hình ở mapping.json.
- Ruling: công cụ tạo ảnh lệch lưới ở tấm Tông Môn (hàng) và Hộ Sơn (cột). Strict QC chặn ảnh chạm mép; xác định dải alpha trống rồi chỉnh ranh giới tách. Cache xử lý gắn SHA-256 của từng ô để không dùng lại kết quả cắt cũ.
- Task 1: complete — 88 ảnh thường và 88 ảnh khóa, RGBA 256×256; 88 QA pass, không warn/fail trong qa.json. Chủ thể lớn nhất 185/256 px, không ảnh chạm mép. Nguồn host_image, không gọi lại Gemini.
- Task 2: đã import, parse script và chụp 4 trạng thái trong Godot 4.7.2. Tên dùng BeVietnamPro, tối đa 2 dòng trong bề rộng giữa các lane; bỏ tiền tố Truyền ở nhãn ngắn, vẫn giữ tên đầy đủ trong chi tiết.
- Giới hạn môi trường kiểm tra: import thoát 0 nhưng engine không ghi được editor settings ở user directory; runtime không tạo được user:// shader cache. Không có lỗi script hoặc thiếu tài nguyên; parse log sạch, chụp đủ 4 ảnh. Không sửa cấu hình game chỉ để ẩn cảnh báo môi trường.
- Rà soát độc lập: đang chờ reviewer; không commit hoặc thay đổi các file gameplay/âm thanh của công việc khác.
- Review: xác nhận ảnh/alpha đạt; yêu cầu sửa nhãn che nút kế bên, giá của nút đã học bị mất, CSS mockup thêm viền phụ/mất vòng chọn và hai ảnh có thể mở dùng bản khóa.
- Fix pass: cache bố trí tên theo viewport/offset/zoom/lựa chọn; thử dưới/trên/hai bên và loại chỗ đè hình/nhãn khác. Nút không đủ chỗ đọc bằng tooltip hoặc bảng chi tiết. Thêm giá ở bảng chi tiết mọi nút ngoài gốc; sửa phạm vi CSS, vòng chọn và ảnh available trong mockup.
- Kiểm tra sau fix: chụp lại 4 trạng thái; kiểm tra độc lập hình học từ bố trí thực tế, 0 nhãn che nút hoặc nhãn khác. Có 46 nhãn ở trung tâm 1.0, 22 ở chi tiết 1.2, 59 ở 1280/0.85; tổng quan dưới ngưỡng 0.75 chủ động không vẽ tên. Đã sửa khoảng trống cố định ở zoom dưới 1 để tránh tự va chạm với padding.
- Task 2: complete — Godot parse/capture thành công, diff --check sạch trong phạm vi, 88 cặp alpha khớp và 2 ảnh trung tâm byte-identical với HEAD. Reviewer findings đã xử lý; phần ngoài phạm vi là gameplay/âm thanh đồng thời, quyền cache engine và toàn bộ suite gameplay.
- Giữ thay đổi trong checkout hiện tại để người dùng xem; không merge/push/commit các công việc đang xen kẽ.
