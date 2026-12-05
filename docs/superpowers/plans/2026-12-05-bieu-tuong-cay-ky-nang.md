# Kế hoạch thay biểu tượng cây kỹ năng

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thay tranh thu nhỏ bằng bộ biểu tượng tu tiên rõ ở kích thước thực tế.

**Architecture:** Giữ tên tài sản và dữ liệu ánh xạ; thay ảnh thường/khóa, thống nhất nền/viền trong giao diện. Giữ tranh trung tâm.

**Tech Stack:** Godot/GDScript, PNG RGBA, công cụ sinh ảnh, HTML mockup.

**Spec:** `docs/superpowers/specs/2026-12-05-bieu-tuong-cay-ky-nang-design.md`

## Global Constraints

- Luật, giá, hiệu ứng và vị trí cây giữ nguyên.
- Giữ tranh Nhập Môn ở trung tâm.
- Toàn bộ tài liệu, comment và chuỗi UI bằng tiếng Việt.

## Review Focus

- Ảnh khóa vẫn đọc được ở nền tối.
- Các kỹ năng cùng họ có dấu hiệu khác nhau.
- Ảnh trong suốt không thêm viền thứ hai.
- Tên dài không che nút kế bên ở zoom thông thường.
- Bảng chi tiết dùng cùng biểu tượng và còn đầy đủ giá/yêu cầu/mô tả.

### Task 1: Bộ ảnh

**Files:** `godot/assets/skills/*.png`, `output/2026-12-05_skill_icons/`, `godot/assets/MANIFEST.md`.

- [x] Lập bảng 88 nút từ `godot/data/skill_tree.json`, ghi chủ thể chính và dấu phụ theo tác dụng.
- [x] Sinh bộ hình đồng nhất với nền trong suốt, xuất tên file hiện tại cùng bản khóa; giữ ảnh gốc trung tâm.
- [x] Kiểm tra đủ ảnh và alpha, làm bảng xem ở kích thước 60 px; sửa hình khó phân biệt.
- [x] Ghi prompt, nguồn, cách xuất và ánh xạ tài sản vào manifest.

### Task 2: Hiển thị và kiểm chứng

**Files:** `godot/scripts/tree_view.gd`, `godot/scripts/ui/ui_tree.gd`, `design/SkillTree.html`.

- [x] Vẽ nền tối dưới ảnh trong suốt, giữ vòng trạng thái và vòng chọn; bỏ dòng mô tả dưới nút.
- [x] Đồng bộ nền biểu tượng ở bảng chi tiết và mockup HTML.
- [x] Import bằng Godot headless, kiểm tra lỗi nạp tài nguyên và script.
- [x] Chụp cây và bảng chi tiết, xem nhiều mức zoom, kiểm tra năm mục Review Focus.
- [x] Kiểm tra diff trong phạm vi tác vụ; báo kết quả và ảnh xem trước. Các thay đổi gameplay/âm thanh/dữ liệu đồng thời của tác vụ khác được giữ nguyên.
