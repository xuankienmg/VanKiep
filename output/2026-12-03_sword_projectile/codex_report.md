# Báo cáo phi kiếm Kiếm tu

- `godot/assets/fx/proj_sword.png` — PNG RGBA 128×32 px, tạo bằng ImageGen và hoàn thiện bằng script tạm ngoài `godot/`. Kiếm dùng lưỡi bạc, chắn vàng và chuôi nâu. Bỏ tua và quầng sáng để giữ dáng rõ ở kích thước nhỏ.
- `output/2026-12-03_sword_projectile/contact_sheet.png` — PNG 256×90 px.
- Đã bổ sung đường dẫn, kích thước, prompt và ghi chú vào `godot/assets/MANIFEST.md`.

## Kiểm tra

1. **Đạt.** Tên file và kích thước đúng. Cả bốn góc có alpha 0. Dáng kiếm chiếm 120 px theo chiều ngang (x=4–123), được căn dọc trong phạm vi y=8–22. Mũi kiếm là điểm ngoài cùng bên phải.
2. **Đạt.** Trên nền #B9A07F, bản 128×32 cho thấy rõ chắn kiếm, chuôi và sống bạc. Bản 48×12 vẫn đọc được dáng kiếm và mũi bên phải, không có quầng viền trắng.
3. **Đạt.** Contact sheet đã lưu đúng đường dẫn và hiển thị cả hai mẫu ở kích thước kiểm tra.

Không có mục nào chưa đạt.
