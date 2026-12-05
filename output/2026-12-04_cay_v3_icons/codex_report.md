# Icon Tông Môn Truyền Thừa v3

Đã tạo **158 PNG** gồm 75 ấn màu, 75 bản khóa và 8 icon bị động rời. Đã thêm 158 dòng vào `godot/assets/MANIFEST.md`.

ImageGen tạo năm lô ấn dựa trên ảnh tham chiếu của bộ hiện có và một lô bị động dựa trên atlas. Script PowerShell/C# tách nền magenta từ biên từng ô, căn giữa ấn với đường kính mục tiêu 178 px trên khung 192 px theo `tu_bao.png`, rồi tạo bản xám ở 59% độ sáng với alpha giữ nguyên. Các ô bị động được cắt riêng và chuẩn hóa nền thành `#14111F`.

## Kết quả kiểm tra

1. Danh sách file thiếu `[]`. Đủ 150 PNG RGBA 192×192, cả bốn góc đều có alpha bằng 0. Alpha của từng bản khóa trùng từng pixel với bản màu. Đủ 8 PNG RGB 202×202, cả bốn góc đều đúng màu nền.
2. Đã xem hai lưới ấn theo nhánh ở [64 px](contact_sheet_tree.png) và [40 px](contact_sheet_tree_small.png). Mỗi nhánh có một ấn gốc ở bên trái để đối chiếu.
3. Đã xem [lưới bị động ở 96 px](contact_sheet_passives.png), với hai ô mới bên cạnh sáu ô atlas cho từng môn.

Ở 40 px, `cp_the_lk` và `cp_kiem_lk` cùng có dáng sách nghiêng và sắc độ gần nhau, nên chi tiết đòn vai và kiếm phá giáp khó đọc hơn ở 64 px. `tm_them_de_tu` thiên về cảnh thầy trò, với dáng đệ tử nhỏ hơn các chủ thể cùng hàng.
