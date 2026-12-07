# Sprite động (idle / walk) — `tools/make_anim.py`

`python tools/make_anim.py auto|split|puppet|pack|import …` (chạy từ thư mục gốc).

**Cách chính: `auto tools/anim/auto/<tên>_idle.json`** = biến dạng lưới toàn thân theo preset `IDLE_AMP` (thở, đầu gật trễ, đung đưa quanh chân, tóc/tà áo hai bên lượn nhịp đôi; chân khoá), chớp mắt từ hộp `eyes` (mắt nhắm vẽ bằng code), mảnh bay tách rời (kiếm) nhấp nhô riêng — đủ 12 ảnh đệ tử (gốc + Trúc Cơ + Kết Đan).

`"preset": "walk", "facing": "left"` = bước đi (chân trước/sau so le, nhún 2 nhịp, đuôi/bờm lượn) → `<tên>_walk` cho cả 8 yêu: `battle_view` phát walk khi yêu đang đi theo đồng hồ bước riêng (`_walk_t`, × tốc độ trận × `e.sp / WALK_REF_SP`), dừng thì đứng khung 0; `VK.anim(path, kind)`.

Thêm nhân vật mới = chép một cấu hình, sửa `src`/`eyes`.

Các lệnh khác:
- `split` — tách mảnh rời theo alpha thành lớp.
- `puppet tools/anim/<tên>_idle.json` — cho từng lớp (`tools/anim/<tên>/`) thở/lắc/nhấp nhô thành N khung lặp.
- `pack` — đóng gói khung vẽ sẵn.
- `import <sheet|thư mục> <tên> [--loop N --fade k]` — nhập hoạt ảnh xuất từ công cụ ngoài (Mfarn…): cắt lưới (đoán từ tên `…_9x14_120f`), tìm đoạn nối vòng ít giật, chuẩn hoá chân 92% / cao 85%, khung rộng thêm nếu hiệu ứng lan ngang (`battle_view` vẽ theo tỉ lệ w/h).

Đầu ra: `godot/assets/anim/<tên file chibi>_idle.png/.json/.tres` (cùng canvas với ảnh chibi) + `output/anim_preview/*.gif`; `VK.idle_anim` / `battle_view.sprite()` tự phát nếu có, thiếu thì vẽ ảnh tĩnh. Sau khi thêm sheet chạy `godot --headless --path godot --import`.
