Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: **vẽ các lớp rời để làm hoạt ảnh đứng chờ (idle) cho Kiếm tu và Yêu lang.**

## Cách hoạt ảnh được làm (đọc trước)

Sprite động không vẽ từng khung. ImageGen vẽ lại 24 khung thì mặt, áo, hoạ tiết sẽ lệch nhau mỗi khung và nhân vật bị nhấp nháy. Thay vào đó, nhân vật được cắt thành **các lớp rời** (thân, tóc, kiếm, đuôi…). `tools/make_anim.py puppet` cho mỗi lớp chuyển động tuần hoàn (thở, lắc, nhấp nhô), rồi ghép thành sheet `godot/assets/anim/<tên>_idle.png/.json/.tres`. `battle_view.gd` tự phát sheet nếu có (`VK.idle_anim`).

Bản Kiếm tu hiện tại đã chạy, chỉ có 2 lớp tách tự động từ ảnh tĩnh: `tools/anim/kiem_tu/body.png` (thân thở nhẹ) và `sword.png` (kiếm nhấp nhô). Cấu hình ở `tools/anim/kiem_tu_idle.json`, ảnh xem nhanh ở `output/anim_preview/kiem_tu_idle.gif`. Tóc đuôi ngựa vẫn đứng im vì dính liền với thân, không tách tự động được. Task này cần ImageGen vẽ những phần đó thành lớp riêng.

Đọc docstring đầu `tools/make_anim.py` để biết các tham số của mỗi lớp: `pivot`, `bob`, `sway_deg`, `breath`, `files` + `hold`…

## Quy tắc chung cho mọi lớp

- Mỗi lớp là PNG **cùng kích thước canvas với ảnh chibi gốc**: Kiếm tu 256×256, Yêu lang 192×192. Lớp phải nằm **đúng vị trí** của nó trên ảnh gốc, để ghép tất cả các lớp lại (không chuyển động) thì ra lại gần đúng ảnh gốc.
- Nền trong suốt thật (alpha = 0 ngoài hình), viền sạch, không quầng trắng, không bóng, không chữ.
- Giữ nguyên nét vẽ, bảng màu, nguồn sáng của ảnh gốc. Đây là **cắt và vẽ bù**, không phải vẽ lại nhân vật.
- **Vẽ bù chỗ bị che:** phần thân nằm sau một lớp rời phải được vẽ hoàn chỉnh. Ví dụ phần lưng và gáy sau đuôi tóc. Khi lớp rời lắc vài độ thì không được hở ra lỗ trong suốt.
- Lớp rời có phần gốc dư thêm khoảng 4–6 px chui vào sau thân (gốc tóc, gốc đuôi), để khi xoay quanh `pivot` thì chỗ nối không hở.

## 1. Kiếm tu (`godot/assets/characters_chibi/kiem_tu.png`, 256×256)

Ghi vào `tools/anim/kiem_tu/`:

| File | Nội dung |
|---|---|
| `body.png` | Ghi đè. Thân **không có** đuôi tóc dài và hai dải lụa tóc. Giữ búi tóc, mão nhỏ, tóc mái và mặt. Vẽ bù vai, lưng, áo phía sau chỗ tóc đang che. Không có kiếm và khí xoáy (đã ở `sword.png`). |
| `ponytail.png` | Chỉ đuôi tóc đen dài và các dải lụa bay về bên trái, từ gốc ở búi tóc. Phần gốc dư chui vào sau búi. |
| `sleeve.png` | Tuỳ chọn. Tà áo và ống tay rộng phía sau bên trái, nếu tách được gọn. Không tách được thì bỏ qua và ghi lý do. |
| `qi_0.png` … `qi_3.png` | 4 biến thể của vòng khí vàng xoáy quanh kiếm, cùng vị trí với khí xoáy trên ảnh gốc, mỗi bản xoay lệch một chút để lặp liền thành vòng xoáy lập loè. Phải xoá khí xoáy khỏi `sword.png`, chỉ giữ thanh kiếm và tua. |

Sau đó sửa `tools/anim/kiem_tu_idle.json`. Thứ tự vẽ từ sau ra trước: `ponytail`, (`sleeve`), `body`, `sword`, `qi_*`.

- Đuôi tóc: `pivot` ở gốc búi tóc, `sway_deg` khoảng 3–5, `sway_lag` khoảng 0,15. Tóc chậm hơn thân.
- Tà áo, nếu có: lắc 2–3°, pivot ở vai.
- Khí xoáy: `"files": ["kiem_tu/qi_0.png", …, "kiem_tu/qi_3.png"]`, `"hold": 3`, cùng `bob` và `phase` với kiếm để đi theo kiếm. `frames` phải chia hết cho 4 × 3.

## 2. Yêu lang (`godot/assets/enemies_chibi/yeu_lang.png`, 192×192)

Sói quay mặt sang **trái**. Ghi vào `tools/anim/yeu_lang/`:

| File | Nội dung |
|---|---|
| `body.png` | Thân sói **không có** đuôi. Vẽ bù phần hông sau chỗ đuôi đang che. |
| `tail.png` | Đuôi cong bờm xờm, gốc dư chui vào sau hông. |
| `head.png` | Tuỳ chọn. Đầu và bờm cổ, nếu tách gọn được (để gật nhẹ khi gầm gừ). Nếu tách thì `body.png` phải vẽ bù cổ. |

Tạo `tools/anim/yeu_lang_idle.json` theo mẫu Kiếm tu:
- 24 khung, 12 fps.
- Thân `breath` khoảng 0,02, pivot ở giữa hai chân sau, chạm đất.
- Đuôi `sway_deg` khoảng 8–10, pivot ở gốc đuôi, `sway_lag` khoảng 0,2.
- Đầu, nếu có: `bob` 1–2 px, `sway_deg` 2.

## Chạy và tự kiểm tra

Từ thư mục gốc:

```
python tools/make_anim.py puppet tools/anim/kiem_tu_idle.json
python tools/make_anim.py puppet tools/anim/yeu_lang_idle.json
```

Mỗi lệnh sinh `godot/assets/anim/<tên>_idle.png/.json/.tres` và `output/anim_preview/<tên>_idle.gif`. Sau đó import tài nguyên và chạy test (đường dẫn Godot: xem `CLAUDE.md`):

```
godot --headless --path godot --import
godot --headless --path godot -s res://tests/fx_test.gd    # phải in FAILS: 0
```

Kiểm tra bằng mắt và ghi kết quả vào báo cáo:

1. **Ghép tĩnh bằng gốc:** ghép các lớp không chuyển động, đặt cạnh ảnh gốc trên nền #B9A07F, ở 256 px và 100 px. Lưu `output/2026-12-05_idle_anim/layers_check.png`. Không được có lỗ, viền trắng hay mép lệch ở chỗ nối.
2. **Xoay hết biên độ:** dải 6 khung cách đều của mỗi sheet (khung 0, 4, 8, 12, 16, 20) trên nền #B9A07F. Lưu `output/2026-12-05_idle_anim/frames_check.png`. Ở khung lắc mạnh nhất, gốc tóc và gốc đuôi không hở, không lộ phần trong suốt.
3. **Chân không trượt:** đường chân (biên dưới, alpha ≥ 24) của mọi khung lệch ≤ 1 px so với ảnh gốc. Ghi số đo.
4. Kích thước sheet do tool in ra, mép ≤ 4096.

Thêm vào `godot/assets/MANIFEST.md` một mục "Sprite động idle", mỗi sheet một dòng: nguồn (các lớp trong `tools/anim/<tên>/`, prompt ImageGen dùng để vẽ bù), số khung, fps.

KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `tools/make_anim.py`, `main.tscn`, `project.godot`. KHÔNG sửa ảnh chibi gốc. Chỉ ghi vào `tools/anim/`, `godot/assets/anim/` (qua tool), `output/anim_preview/`, `output/2026-12-05_idle_anim/` và `MANIFEST.md`. Nếu cần tool làm thêm việc khác thì ghi đề xuất vào báo cáo, không tự sửa.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-05_idle_anim/codex_report.md`: các lớp đã tạo, cấu hình chuyển động đã chọn, kết quả 4 bước kiểm tra, điểm chưa đạt.
