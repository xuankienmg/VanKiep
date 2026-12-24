# Nguyên Anh, tu vi và hướng build đệ tử

Ngày 2026-12-24 · **Đề xuất, chờ duyệt** · Thay phần Kết Đan / thần thông của `2026-12-16-bi-dong-ba-canh-gioi-v2-design.md` (§3.4 dòng Kết Đan, §5.1). Các trị số là giả thuyết, chưa đo cân bằng.

## 1. Mục tiêu

Mỗi nguồn sức mạnh có một vai trò:

| Nguồn | Cho cái gì |
|---|---|
| **Tu vi** (hợp thành, đan) | Máu, công, hồi máu: +25% chỉ số gốc mỗi điểm, không hãm |
| **Đột phá** (đan đột phá) | Cường hóa tuyệt kĩ chủ động: +1 bậc và chọn 1 trong 3 thẻ tuyệt kĩ |
| **Bị động** | Giữ như hiện nay: 1 bị động Luyện Khí khi chiêu mộ, chọn công pháp ở Trúc Cơ |

Thêm cảnh giới thứ tư là **Nguyên Anh**. Bỏ toàn bộ **thần thông**.

Vấn đề đang sửa: từ tu vi 11 mỗi điểm chỉ còn cộng 2,5% (`PTS_SOFT`), nên từ 11 lên 15 gần như không mạnh thêm (×3,5 → ×3,6). Sức mạnh Kết Đan lại nằm ở thần thông tự kích hoạt, tách khỏi tuyệt kĩ.

## 2. Tu vi

| Cảnh giới | Khoảng tu vi | Số điểm cần | Hệ số khi Viên Mãn |
|---|---|---|---|
| Luyện Khí | 1 → 5 | 4 | ×2,00 |
| Trúc Cơ | 5 → 10 | 5 | ×3,25 |
| Kết Đan | 10 → 18 | 8 | ×5,25 |
| Nguyên Anh | 18 → 28 (trần) | 10 | ×7,75 |

- `Game.pts_mult(u) = 1 + PTS_BONUS × (tu vi − 1)`, `PTS_BONUS` giữ 0,25. Xoá `PTS_SOFT` và `PTS_SOFT_RATE`.
- Mốc: `TRUC_CO_PTS` 5, `KET_DAN_PTS` 10, **`NGUYEN_ANH_PTS` 18 (mới)**, `VIEN_MAN_PTS` 15 → **28** (trần).
- Máu ×1,25 từ Kết Đan trở lên giữ nguyên. Nguyên Anh không có thêm hệ số chỉ số riêng.
- Luật Viên Mãn giữ nguyên: đủ mốc thì không nhận hợp thành tới khi đột phá; phần tu vi vượt mốc được giữ và vẫn tính +25% mỗi điểm.
- Con đường `arts` (mốc +1) áp cho mọi cảnh giới trừ cảnh giới cuối: điều kiện `realm < 2` đổi thành `realm < 3` ở `unit_threshold`, kế hoạch tự hợp thành và `PlayUI.next_realm_text`.

## 3. Đột phá

| Đột phá | Đan | Giá | Lượt chọn | Bậc tuyệt kĩ | Sức mạnh chiêu |
|---|---|---|---|---|---|
| → Trúc Cơ | Trúc Cơ Đan | 6 | Thẻ tuyệt kĩ, rồi công pháp | 4 | ×1,6 |
| → Kết Đan | Kết Đan Đan | 10 | Thẻ tuyệt kĩ | 5 | ×1,8 |
| → **Nguyên Anh** | **Nguyên Anh Đan** (mới) | **16** | Thẻ tuyệt kĩ | 6 | ×2,0 |

- Ba lần đột phá dùng chung luật thẻ hiện có (`Actives.offer_tk`): Tăng lực, Hoá (đã Hoá thì Tăng lực khác), Đổi chiêu.
- `VK.TK_BUFF_SLOTS` 2 → **3**, để cả ba lần đều có thể nhận thêm buff mà không phải thay buff cũ.
- `VK.TK_MAX_LV` 6 → **7**, để Thăng Cấp vẫn có tác dụng ở Nguyên Anh (bậc 7 = ×2,2, hồi chiêu −30%).
- `Game.queue_boons`: lượt `pas` chỉ xếp khi `realm == 1`.
- `Game.BREAK_PILL` thêm `nguyen_anh_dan`. Món mới trong `items.json`: `kind dan`, `realm 2`, `price 16`, hiệu ứng `breakthrough 3`. Phường Thị luôn bày khi có người Kết Đan Viên Mãn, theo luật `need_pills` sẵn có.
- Bị động dừng ở bậc 5 (`VK.MAX_LV`): Nguyên Anh dùng cùng bậc với Kết Đan. Tooltip bị động không in dòng Nguyên Anh trùng nội dung; người ở Nguyên Anh được đánh dấu ở dòng Kết Đan.
- Luật hợp thành với buff và Hoá giữ nguyên: bỏ phần nguồn nhận ở mốc cao hơn cảnh giới của đích.

## 4. Bỏ thần thông

Gỡ cả 21 thần thông của 7 môn.

- **Dữ liệu và luật:** `VK.ULTS`, `VK.SECT_ULTS`, `ult_name`, `ult_desc`; `Game.unit_ult`, `merged_ult`, trường `u.ult`, thẻ `ult:<id>`; `Passives.offer_ult`; trong `battle.gd` là `_ult_tick`, `_school_ult`, `_guardian`, Kim Thân, Cửu Chuyển, Kiếm Vực; `PassiveFx.apply_dk` và giảm sát thương Hộ Giáo.
- **Giữ lại** vì không thuộc thần thông: Lôi bạo thường (`_loi_splash`, chỉ bỏ nhánh nhân đôi bán kính), độc của Đan sư, trần `AMP_CAP` (Nhuyễn Cân còn dùng), cộng hưởng cổ vật `kim_than`, nút cây `tho.ban_thach`, cổ vật `thien_loi_chung`, món `cuu_chuyen_dan`. Các tên này chỉ trùng chữ.
- **Hình và âm:** gỡ hàm `_xx_update` cùng biến pool chỉ phục vụ thần thông trong `battle_view_fx.gd` / `battle_view.gd`. Shader, ảnh hoặc âm chỉ xoá khi tìm toàn repo không còn chỗ dùng. Ví dụ `loi_bao.gdshader` vẫn được cảnh tuyệt kĩ Lôi tu dùng nên phải giữ.
- **Giao diện:** bảng chọn thần thông (`ui_pick`), ô thần thông trong dock và Hồ sơ, `PlayUI.ult_waiting`, nút Admin `ult_next`, các trang tranh thần thông ở `ui_result`.
- **Chữ:** xoá khoá không còn dùng ở cả `vi.po` và `en.po`.
- **Wiki:** xoá trang `than-thong.md` và liên kết tới nó, bỏ `ults` khỏi `wiki_data.gd`, xuất lại dữ liệu.

## 5. Giao diện Nguyên Anh

- Tên `name.realm.3` và `name.realm_short.3`: "Nguyên Anh" / "Nascent Soul". `VK.REALM_COUNT` 3 → 4.
- Mọi chỗ kẹp cảnh giới `0..2` khi vẽ (`REALM_SCALE`, `REALM_RIM`, `REALM_RIM_W`, hoa sen) mở thành `0..3`.
- Hoa sen trên đầu hiện có 5 nấc, nấc 5 là Kết Đan. Thêm nấc 6 (Kết Đan Viên Mãn: ánh vàng đậm hơn) và nấc 7 (Nguyên Anh: cánh tím ngọn vàng, có quầng sáng) trong `hoa_sen.gdshader`.
- Cảnh đột phá dùng lại bản ánh vàng của Kết Đan với tên Nguyên Anh, cùng âm `summon_ket_dan`.
- Tranh Nguyên Anh Đan: tạm dùng tranh Kết Đan Đan tô tím, ghi vào `docs/TODO.md` để vẽ riêng sau.
- Bảng Admin có thêm mục lên Nguyên Anh.

## 6. Lưu ván

Tăng `RunSave.VERSION` 1 → 2. Ván đang lưu dở theo cấu trúc cũ sẽ bị bỏ. Đạo Vận và cây kĩ năng không bị ảnh hưởng.

## 7. Kiểm thử

- `sim_test`: hệ số ở tu vi 1 / 5 / 10 / 18 / 28; bốn mốc; đi trọn Luyện Khí → Nguyên Anh bằng ba viên đan; trần 28; `arts` ở Kết Đan có mốc 19; Phường Thị bày Nguyên Anh Đan khi cần.
- `active_test`: đột phá Kết Đan và Nguyên Anh chỉ có một lượt `tk`; đủ 3 buff mới phải thay; bậc 6 ở Nguyên Anh, bậc 7 khi có Thăng Cấp. Bỏ các bài thần thông.
- `passive_test`: lượt công pháp chỉ ở Trúc Cơ; Nguyên Anh dùng bị động bậc 5.
- Chạy thêm `ui_test`, `locale_test`, `wiki_test`, `fx_test`, `audio_test`, `resume_test`, `aim_test`, `dock_test`, `stage_test`; chụp màn đủ bốn cảnh giới.
- Bot: bỏ `ULT_PICK`, mua Nguyên Anh Đan qua `break_pill`.

## 8. Cân bằng

Hai thay đổi kéo ngược nhau: bỏ thần thông làm đội yếu đi (nặng nhất là Thể tu mất Kim Thân và Đan sư mất Cửu Chuyển), bỏ hãm tu vi làm cuối ván mạnh lên. Chưa biết bên nào lớn hơn. Cài xong thì xin phép người dùng để đo `balance.gd`, chưa chỉnh núm nào trước khi có số.

- Ước tính từ số đo 2026-12-21 (N = 60, khoảng 61 lần hợp mỗi ván ở cây trống và 108 ở cây đầy): cây trống nuôi được khoảng 1 người Nguyên Anh nếu dồn sức, cây đầy 2–3 người.
- Rủi ro cần xem khi đo: dồn hết vào một người có thể lợi hơn hẳn chia đều.

## 9. Ngoài phạm vi

Độ kiếp, kiếp thương, xuất khiếu, thẻ tuyệt kĩ riêng cho Nguyên Anh, chỉnh cây kĩ năng, chỉnh sức yêu.

## 10. Tài liệu cần cập nhật

`CLAUDE.md` (mục `game.gd`, `battle.gd`, các núm), `docs/balance.md` (§ hệ số tu vi, lịch sử), `van-kiep-dac-ta.md` nếu có nhắc thần thông, `docs/TODO.md`, và ghi chú ở đầu spec 2026-12-16 rằng phần thần thông đã bỏ.
