# Báo cáo UI thuỷ mặc 2026-12-04

Đã tạo 16 PNG bằng ImageGen và hậu kỳ bằng script tạm.

## File đã tạo

- `godot/assets/backgrounds/forest/ink.png` — 2244×926 px
- `godot/assets/ui/panel_frame.png` — 192×192 px
- `godot/assets/ui/card_frame.png` — 128×128 px
- `godot/assets/ui/card_frame_red.png` — 128×128 px
- `godot/assets/ui/btn_red.png` — 256×96 px
- `godot/assets/ui/btn_gold.png` — 256×96 px
- `godot/assets/ui/ribbon_gold.png` — 360×80 px
- `godot/assets/ui/seal_sword.png` — 128×128 px
- `godot/assets/ui/icon_swords.png` — 96×96 px
- `godot/assets/ui/icon_taiji.png` — 48×48 px
- `godot/assets/ui/deco_bamboo.png` — 512×512 px
- `godot/assets/ui/deco_mountains.png` — 1024×128 px
- `godot/assets/ui/cloud_l.png` — 160×48 px
- `godot/assets/ui/flourish.png` — 256×48 px
- `godot/assets/ui/brush_stroke.png` — 512×48 px
- `godot/assets/ui/cloud_r.png` — 160×48 px

## Kết quả kiểm tra

1. Đạt. Đọc lại 16 PNG và xác nhận đúng đường dẫn, kích thước, chế độ màu. Nền sân là RGB. 15 ảnh UI là RGBA, cả bốn góc của từng ảnh có alpha 0. Hai ảnh mây khớp từng pixel khi lật ngang.
2. Đạt. [ninepatch_check.png](ninepatch_check.png) có 12 mẫu trên nền `#110E0C`, rộng 2× và 5× cho mỗi khung. Các mảng cố định giữ nguyên từng pixel và các dải cạnh giữ cùng biên dạng theo chiều kéo. Quan sát ảnh ghép cho thấy góc không méo, viền liền nét. Ribbon giữ chiều cao 80 px ở cả hai mẫu.
3. Đạt. [sheet.png](sheet.png) có đủ 9 biểu tượng và trang trí trên nền tối, kèm ô màu cát để xem nét cọ mực. Hai nền cùng chiều cao 290 px. Mép bãi đất ở giữa sân đã căn theo mốc nhìn thấy của ảnh gốc, khoảng 210/463 px ở `bamboo.png` và 420/926 px ở `ink.png`. Khoảng giữa bãi cát trống.

Không phát hiện điểm chưa đạt qua ba kiểm tra. Ảnh ghép mô phỏng NinePatch bằng script. Việc gắn asset vào màn chơi Godot nằm ngoài phạm vi lần này.
