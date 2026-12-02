Đã vẽ và lưu **9 sprite chibi bằng ImageGen**, ghi prompt vào [MANIFEST.md](D:/projects/VanKiep/godot/assets/MANIFEST.md) với ghi chú `chibi, đợt 6`, và dọn script tạm.

- [characters_chibi/](D:/projects/VanKiep/godot/assets/characters_chibi) — `the_tu.png`, `kiem_tu.png`, `loi_phu_su.png`, `dan_su.png` đều **256×256**.
- [enemies_chibi/](D:/projects/VanKiep/godot/assets/enemies_chibi) — `yeu_lang.png` **192×192**, `phong_ho.png` **160×160**, `thach_quy.png` **224×224**, `huyet_anh_ma_quan.png` **384×384**, `huyet_anh_phan_than.png` **160×160**.

**Kiểm tra**

1. Cả 9 PNG đúng tên, đúng kích thước và có alpha bằng 0 ở cả bốn góc.
2. Bản ghép trên nền `#B9A07F` ở 64 px phân biệt được cả 9 sprite, không thấy quầng viền. Đệ tử quay phải, yêu quay trái. Bốn đệ tử vẫn phân biệt được ở 40 px.
3. Chân nằm ở **91,25–91,80%** chiều cao khung, trong dung sai yêu cầu.

Không có tiêu chí sprite nào chưa đạt. Ảnh gốc giữ nguyên. Đối chiếu cuối lượt phát hiện hash của `battle_view.gd` và `main.gd` đã đổi trong lúc làm asset. Mình không chỉnh hai file này.