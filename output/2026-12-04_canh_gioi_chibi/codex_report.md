# Sprite chibi theo cảnh giới

ImageGen tạo tám biến thể từ sprite Luyện Khí và chân dung tương ứng. Script PowerShell tạm giữ alpha của ImageGen, loại nhiễu alpha rất thấp, căn giữa và thu ảnh về 256×256.

## Kết quả kiểm tra

1. Đủ 8 tên file trong `godot/assets/characters_chibi/`. Cả 8 là PNG 256×256, alpha = 0 ở cả bốn góc, góc nhìn 3/4 và quay sang phải. Prompt tạo và prompt chỉnh được ghi trong mục “Sprite sân đấu chibi” của MANIFEST.
2. [Ảnh ghép](contact_sheet.png) gồm 4 môn × 3 cảnh giới, theo thứ tự Luyện Khí, Trúc Cơ, Kết Đan. Nền sân `#B9A07F`, thân mỗi nhân vật cao 100 px và chung đường chân trong từng hàng. Cả bốn hàng giữ được nhận diện qua các cấp. Các nâng cấp đọc được ở 100 px và không thấy quầng trắng hay bóng dưới chân.
3. Chân ở 92,2%–92,6% chiều cao khung, sai lệch dưới 1 điểm phần trăm so với mốc 92%. Thân đo từ đỉnh đầu hoặc tóc xuống hết đế giày theo ngưỡng alpha ≥ 32. Với Thể tu và Lôi phù sư Kết Đan, số đo thân loại phần pháp luân hoặc bùa nhô lên trên đầu.

## Số đo từng file

- `the_tu_truc_co.png` · 256×256 · chân 236/256 px (92,2%) · thân 218 px (85,2%)
- `the_tu_ket_dan.png` · 256×256 · chân 236/256 px (92,2%) · thân 211 px (82,4%) · kể cả hiệu ứng 232 px
- `kiem_tu_truc_co.png` · 256×256 · chân 237/256 px (92,6%) · thân 219 px (85,5%)
- `kiem_tu_ket_dan.png` · 256×256 · chân 237/256 px (92,6%) · thân 219 px (85,5%)
- `loi_phu_su_truc_co.png` · 256×256 · chân 236/256 px (92,2%) · thân 218 px (85,2%)
- `loi_phu_su_ket_dan.png` · 256×256 · chân 237/256 px (92,6%) · thân 217 px (84,8%) · kể cả hiệu ứng 229 px
- `dan_su_truc_co.png` · 256×256 · chân 237/256 px (92,6%) · thân 219 px (85,5%)
- `dan_su_ket_dan.png` · 256×256 · chân 236/256 px (92,2%) · thân 218 px (85,2%)

## Điểm cần lưu ý

- Lôi phù sư Kết Đan có đủ ba lá bùa. Khoảng hở giữa lá ngoài cùng bên phải và đầu ngón tay rất nhỏ ở 100 px, nên lá đó vẫn có thể trông như đang được cầm.
- Các chi tiết như hoa văn chạm trên băng tay và hoa văn mây rõ hơn trong PNG 256×256. Ở 100 px, màu, số lượng pháp khí và dáng trang phục là dấu hiệu phân cấp chính.
