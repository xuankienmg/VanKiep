# Báo cáo idle — 2026-12-05

**Đã làm xong các lớp và cấu hình; chưa hoàn thành xuất sheet/GIF và test Godot do giới hạn môi trường.** Sheet Kiếm tu có sẵn vẫn là bản cũ hai lớp; chưa có sheet Yêu lang. Không dùng ảnh kiểm tra bên dưới làm bằng chứng sheet đã được xuất.

## Lớp và chuyển động

- Kiếm tu: `body.png`, `ponytail.png`, `sword.png`, `qi_0.png`…`qi_3.png`, tất cả 256×256. Thân giữ pixel gốc ngoài vùng gáy/vai cần vẽ bù; tóc, kiếm, khí dùng ImageGen. Khí đã tách khỏi kiếm. Thứ tự tóc → thân → kiếm → khí. Thân thở 1,4%, pivot [112,235]; tóc lắc 4°, pivot [118,38], lag 0,15; kiếm và khí cùng bob 5 px, phase 0,15, lắc 3°, pivot [213,95], lag 0,2. Khí giữ mỗi bản 3 khung; 24 chia hết cho 4×3.
- Yêu lang: `body.png`, `tail.png`, đều 192×192, quay trái. Thân giữ pixel gốc và chèn phần hông ImageGen; đuôi giữ nét gốc, vẽ bù gốc bằng ImageGen. Đuôi sau thân, pivot [140,124], lắc 9°, lag 0,2. Thân thở 2%, pivot [136,176], neo tại đường chân sau. Cả hai cấu hình: 24 khung, 12 fps, lặp.
- Không tách tay áo: đường áo sau nối chồng với vai và áo trước, khó tách sạch mà giữ nguyên hoa văn. Không tách đầu sói: bờm nối liền ngực và chuỗi hạt, giữ chung tránh đường nối lộ.
- Sáu lần ImageGen, prompt nguyên văn và cách hậu xử lý ở `imagegen_prompts.md`. Script .NET tạm ngoài `godot/` đã được xóa sau dùng. Không sửa script/test/data Godot, tool làm animation, project hoặc ảnh chibi gốc.

## Bốn bước kiểm tra

1. **Ghép tĩnh:** `layers_check.png`, nền #B9A07F, mỗi nhân vật gồm ảnh gốc và ghép lớp ở 256 px và 100 px. Đã xem bằng mắt: không thấy quầng trắng hay lỗ ở gáy/hông trong ảnh ghép. Alpha PNG thật; alpha 1…7 được đưa về 0; cả chín lớp đúng canvas. Kiếm, tóc và khí có khác nhẹ nét/hình dạng so với gốc; mức trùng ảnh chỉ gần đúng, không tuyệt đối.
2. **Biên độ:** `frames_check.png` là **nghiên cứu chuyển động bằng .NET, không lấy từ sheet của tool**, có nhãn rõ ngay trên ảnh. Gồm các mốc 0,4,8,12,16,20; đã xem: không thấy khe hở lớn ở gốc tóc/gốc đuôi. Nội suy .NET khác Pillow nên bước kiểm tra sheet thật **chưa đạt**. Cần kiểm tra lại sau xuất bằng tool.
3. **Đường chân alpha ≥24:** đo trực tiếp ảnh gốc: Kiếm tu y=235, Yêu lang y=176 (tọa độ từ 0). Qua đủ 24 khung mô phỏng .NET: Kiếm tu min=max=235; Yêu lang min=max=176; lệch tối đa **0 px** cả hai. Số đo này chỉ áp dụng bản mô phỏng, **chưa có số đo sheet Pillow**.
4. **Mép sheet:** chưa có output mới từ tool để xác nhận. Theo thuật toán đóng gói 24 khung, lưới 5×5 dự kiến: Kiếm tu 1280×1280; Yêu lang 960×960, đều dưới 4096. Đây là tính toán, không phải kích thước được tool in ra trong lần chạy thành công.

## Lệnh đã thử và điểm chặn

- `python` không được nhận diện; gọi thẳng `C:/Users/Lenovo/AppData/Local/Programs/Python/Python314/python.exe` bị **Access is denied**.
- Python thay thế `C:/Program Files/Blender Foundation/Blender 5.2/5.2/python/bin/python.exe` chạy được. Cả hai lệnh `tools/make_anim.py puppet tools/anim/<tên>_idle.json` đều dừng ở dòng 31: **ModuleNotFoundError: No module named 'PIL'**. Cài Pillow vào thư mục tạm trong output thất bại do mạng bị chặn: **WinError 10013**. Dùng .NET sẵn có để hoàn tất ảnh và kiểm tra sơ bộ, không sửa `make_anim.py`, không xuất sheet vào assets bằng tool khác.
- `godot --headless --path godot --import` và lệnh `fx_test.gd` đều không khởi chạy: **godot is not recognized**. `CLAUDE.md` nói Godot không có PATH nhưng không ghi đường dẫn binary cụ thể. Thư mục WinGet Godot trong PATH bị **Access denied** khi truy cập. Tìm trong D: không thấy binary Godot khả dụng. **Chưa có kết quả FAILS: 0**.
- Kiểm tra JSON bằng Python stdlib thành công: mọi lớp được tham chiếu đều tồn tại, 24 khung/12 fps, chu kỳ `files × hold` chia hết. MANIFEST đã ghi rõ trạng thái sheet cũ/chưa sinh.

## Việc còn lại

Cần môi trường truy cập được Python có Pillow và Godot để chạy lại hai lệnh puppet, import, `fx_test.gd`, sau đó thay ảnh nghiên cứu bằng khung từ sheet thật và đo lại chân. Không tự thay tool hay chỉnh các tệp bị cấm. Chưa thể tuyên bố task đạt đầy đủ bốn bước nghiệm thu.
