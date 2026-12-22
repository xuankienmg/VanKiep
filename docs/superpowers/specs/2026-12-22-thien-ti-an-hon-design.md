# Hai tuyệt kĩ mới: Thiên Ti Khiên Hồn (Khôi Lỗi) và Linh Hồ Ấn Hồn (Ngự Thú)

Ngày: 2026-12-22 · Trạng thái: đã duyệt · Dựa trên bản sửa chưa commit của `thu`/`khoi` (Vạn Thú Bôn Tập, Thu Phục, Hồ Ảnh Truy Hồn, Thiết Giáp Vệ, Liên Nỗ Khôi, Cơ Quan Trận).

## 1. Mục tiêu

- Khôi Lỗi sư có chiêu khống chế cụm yêu, không chỉ gọi và tăng lực rối.
- Ngự Thú sư có chiêu đánh boss (Thu Phục không dùng được lên boss).
- Hiệu ứng trong trận ghép từ shader có sẵn.

**Thêm vào kho, không thay chiêu cũ:** kho của `thu` và `khoi` từ 3 lên 4 chiêu, năm môn còn lại giữ 3. Mỗi chiêu của hai môn này có tỉ lệ rút 1/4 thay vì 1/3.

Ngoài phạm vi: bốn ý tưởng còn lại (Thế Mệnh Khôi, Bạo Liệt Khôi, Nhân Thú Hợp Nhất, Phệ Linh); chỉnh cân bằng chung; cây kĩ năng.

## 2. Thiên Ti Khiên Hồn — `khoi.khien_hon`, kind `soul_link`

### 2.1 Số

| Tham số | Giá trị | Ghi chú |
|---|---|---|
| `cd` / `first` | 9,0 / 3,0 | |
| `n` | 3 | số yêu bị nối |
| `mult` | 0,6 | × công × `pw`, đánh mỗi yêu lúc nối (Luyện Khí: 84% công) |
| `dur` | 4,0 | giây |
| `share` | 0,215 | × `pw`; Luyện Khí ≈ 30%, Kết Đan ≈ 39% |
| `share_cap` | 0,5 | trần sau mọi tăng lực |

`pw` là hệ số sức mạnh hiện có (Luyện Khí 1,4 · Trúc Cơ 1,6 · Kết Đan 1,8, nhân tăng lực).

### 2.2 Luật

1. **Chọn mục tiêu:** `n` yêu gần nhất trong tầm đánh (`in_range`), kể cả boss. Không có yêu thì mất lượt như các chiêu khác. Chỉ có một yêu thì vẫn đánh đòn đầu, không có gì để san.
2. **San sát thương:** khi một yêu bị nối trúng đòn qua `Battle.hit`, mỗi yêu còn sống khác cùng nhóm chịu `share` × phần sát thương đó.
   - Lấy sát thương sau ngũ hành, **trước** `enemy_dmg`, không quá máu còn lại của yêu trúng đòn (không san phần dư).
   - Áp `enemy_dmg` của từng yêu nhận: Huyền Giáp và khuếch đại tính theo chính nó, không nhân hai lần. Không tính lại ngũ hành.
   - Boss nhận một nửa mức san.
3. **Đòn đầu không san:** chỉ các đòn sau bước thi triển mới được san, để con số "84% công mỗi yêu" đúng như mô tả.
4. **Không lặp:** sát thương san trừ máu trực tiếp, không gọi lại `hit()`, nên không san tiếp và không kích hoạt hiệu ứng theo đòn.
5. **Nguồn không san:** độc, phản đòn và Phần Thiên vì chúng không đi qua `hit()`.
6. **Ghi công:** sát thương san gọi `credit` cho Khôi Lỗi sư đã nối (trước khi trừ máu) và ghi `last_src` là người đó.
7. **Kết thúc:** hết `dur`, hoặc ngay khi Khôi Lỗi sư bị hạ.
8. **Nhiều người cùng dùng:** mỗi yêu chỉ thuộc một nhóm; lần nối sau thay lần trước.
9. **Yêu bị Thu Phục** không còn `alive` nên không nhận san; đồng hồ nối vẫn chạy.
10. Không gọi `school_cast`, như các chiêu mới khác của Khôi Lỗi.

### 2.3 Hoá: Vạn Ti Đoạn Mệnh

`n` = 5. Khi một yêu đang bị nối chết, các yêu còn sống cùng nhóm choáng 0,5 giây (`death_stun`; boss nửa thời gian theo `_stun`). Chỉ choáng, không gây sát thương, nên không có chuỗi chết dây chuyền.

### 2.4 Tăng lực

- Quảng Vực: `["+n", "dur"]`.
- Bạo Phát: có. Nhân cả đòn đầu và `share` của lần đó, vẫn chịu `share_cap`.

## 3. Linh Hồ Ấn Hồn — `thu.an_hon`, kind `mark`

### 3.1 Số

| Tham số | Giá trị | Ghi chú |
|---|---|---|
| `cd` / `first` | 9,0 / 3,0 | |
| `extra` | 2,0 | tầm = tầm đánh + 2 ô |
| `mult` | 1,3 | × công × `pw` (Luyện Khí: 182% công) |
| `amp` | 0,18 | **không** nhân `pw`, như Nhuyễn Cân Thực Cốt |
| `dur` | 5,0 | giây |

### 3.2 Luật

1. **Chọn mục tiêu:** trong tầm, boss trước; rồi yêu nhiều máu hiện tại nhất; bằng nhau thì `ord` nhỏ. Giới hạn tầm để không phí ấn lên boss vừa ra ở cuối sân.
2. Linh hồ vồ gây sát thương và gắn ấn. Ấn có hiệu lực ngay, nên chính đòn vồ cũng được cộng 18%.
3. **Ấn:** mục tiêu chịu thêm 18% từ mọi nguồn đi qua `enemy_dmg`. Cộng với Nhuyễn Cân và Kiếm Vực, **tổng không quá `VK.AMP_CAP` (35%)**.
4. Ấn không cộng dồn. Đánh dấu lại thì lấy mức cao hơn và thời gian dài hơn.
5. Ấn vẫn còn khi Ngự Thú sư bị hạ.
6. Gọi `school_cast` như Vạn Thú Bôn Tập: có thêm linh hồ trong 5 giây. Câu mô tả này đã tự nối trong `_describe_effect`.

### 3.3 Hoá: Truy Hồn Ấn

Mục tiêu chết khi còn ấn thì ấn nhảy sang một yêu còn sống trong 3 ô quanh nó (`jump_r`), chọn theo §3.2.1, với **thời gian còn lại**. Không gây sát thương. Không có yêu hợp lệ thì ấn mất. Tổng thời gian không vượt lần thi triển gốc nên không cần giới hạn số lần nhảy.

### 3.4 Tăng lực

- Quảng Vực: `["dur"]`.
- Bạo Phát: có, chỉ nhân đòn vồ.

## 4. Thay đổi mô phỏng

| Chỗ | Việc |
|---|---|
| `data.gd` | Hai mục ở **cuối nhóm môn** trong `ACTIVES` (chiêu đầu kho vẫn là mặc định), `TK_HOA`, `TKB_AREA_FIELDS`, `TKB_CRIT_KINDS` |
| `actives.gd` | `_soul_link`, `_mark` và nhánh trong `cast`; thêm `soul_link` vào danh sách không gọi `school_cast` và không nối câu phụ; mô tả (`_effect_text`, `_conditional_effect`, `hoa_text`, `buff_text`) |
| `actives.gd` `tick` | Giảm `kh_t`, `ah_t` cạnh `nc_t` |
| `actives.gd` | `mark_amp(e)`; `share_damage(b, e, d)`; `enemy_dead(b, e)` cho hai bản Hoá |
| `battle.gd` `enemy_dmg` | Cộng `Actives.mark_amp(e)` vào tổng đang bị chặn bởi `AMP_CAP` |
| `battle.gd` `hit` | Nhánh đánh yêu: nhớ sát thương trước `enemy_dmg` và máu trước đòn, sau khi trừ máu thì gọi `share_damage` |
| `battle.gd` `_enemy_dead` | Gọi `Actives.enemy_dead` |
| `battle.gd` `spawn` | Trường mặc định dưới đây |

Trạng thái trên yêu:

- Nối: `kh_id` (số nhóm, tăng dần theo trận), `kh_t`, `kh_share`, `kh_stun` (0 nếu chưa Hoá), `kh_src` (`ord` của chủ), thêm `kh_dur`, `kh_on`, `kh_hit` cho hình và luật đòn đầu.
- Ấn: `ah_t`, `ah_amp`, `ah_jump` (0 nếu chưa Hoá), `ah_src` (`ord` của chủ).

Yêu hết máu vì sát thương san được xử lý trong cùng vòng dọn yêu chết ở cuối `step()`. Yêu đã có `hp <= 0` thì không nhận san nữa. Không dùng ngẫu nhiên, trận vẫn tất định.

## 5. Hình ảnh

### 5.1 Thiên Ti Khiên Hồn

- **Cảnh ra chiêu** (`tk_scene._s_khien_hon`): shader `khoi_loi` mode 0, bốn con thoi siết quanh từng yêu, đúng mục đích ban đầu của mode này. Nhịp: trúng 1,18 giây, hết 1,75 giây.
- **Trong lúc nối** (`battle_view_fx._kh_update`): tơ ngọc mảnh nối các yêu còn sống theo thứ tự `ord`. Khi san sát thương, tơ loé một lần, tối đa mỗi 0,2 giây. Tơ mờ dần trong 0,3 giây cuối.
- **Thiết Giáp Vệ** đang mượn mode 0, chuyển sang bánh răng mode 2. Giữ nguyên cao độ âm thanh hiện tại của nó.

### 5.2 Linh Hồ Ấn Hồn

- **Cảnh ra chiêu** (`tk_scene._s_an_hon`): ấn vuốt của shader `ngu_thu`, thêm **mode 3** cùng hình mode 1 nhưng màu hổ phách để phân biệt với Thu Phục. Không dùng `modulate`: nhân hổ phách lên nền ngọc ra màu xanh lục. Nhịp: trúng 1,28 giây, hết 1,65 giây.
- **Trong lúc có ấn:** dùng lại `nhuyen_can_mark` qua `_ncm_update`, thêm uniform màu với mặc định là tím hiện tại; ấn này màu hổ phách. Một yêu có cả hai dấu thì chỉ vẽ dấu mới nhất. Dấu tắt theo `ah_t`.
- Ấn nhảy (Hoá): phát `an_hon_mark` mới trên yêu nhận, có tia nổ mở đầu; không đóng băng trận.

Khoá vfx mới: `tk_khien_hon`, `tk_an_hon` (cảnh tự vẽ, thêm vào `OWNS`, `TIMING`, `POSE`) và `an_hon_mark` (thường trực).

### 5.3 Tranh thẻ

Mỗi chiêu hiện có hai tranh thẻ (`<id>_cast.png`, `<id>_hoa_cast.png`), nên hai chiêu mới **thiếu 4 tranh**. `_cast_image` đã có đường lùi về sprite của môn, thẻ vẫn dùng được.

Bản này dùng đường lùi. `ui_test` miễn kiểm tra tranh cho đúng hai id này qua một danh sách ghi rõ, và thêm mục vào `docs/TODO.md`. Khi có tranh thì xoá danh sách.

## 6. Giao diện và tài liệu

- `ui_result.gd`: `ENCOUNTER_TYPES` (`soul_link` "Nối tơ", `mark` "Đánh dấu") và nhãn Quảng Vực trong `_buff_title`.
- `tests/tk_demo.gd`: thêm hai cảnh; cảnh Ấn Hồn có một boss.
- `docs/TODO.md`: 4 tranh thẻ còn thiếu.
- Wiki: chạy `export_wiki.gd` sau khi test đạt.

## 7. Kiểm thử

`active_test`:

- Kho `thu`, `khoi` có 4 chiêu, các môn khác 3; 23 tuyệt kĩ, 23 bản Hoá, 19 kiểu chiêu.
- Nối đúng `n` yêu gần nhất; không có yêu thì trả `false`.
- San đúng phần; boss nửa mức; không san phần dư; không san tiếp vòng hai.
- Huyền Giáp và khuếch đại của yêu nhận chỉ áp một lần.
- Hết giờ hoặc chủ gục thì thôi san; nối lại thì đổi nhóm.
- `credit` ghi cho Khôi Lỗi sư; `share` không vượt 0,5.
- Hoá: yêu chết thì cả nhóm choáng 0,5 giây, boss 0,25 giây.
- Ấn: boss trước, rồi yêu nhiều máu; yêu ngoài tầm bị bỏ qua.
- Khuếch đại 18%; cùng Kiếm Vực và Nhuyễn Cân vẫn không quá 35%.
- Hoá: ấn nhảy với thời gian còn lại; ngoài 3 ô thì mất.

Các bộ khác: `fx_test` (khoá vfx, shader), `ui_test` (thẻ, tranh lùi), `wiki_test` (hiện đòi đúng 3 tuyệt kĩ mỗi môn, đổi thành bằng cỡ kho của môn), `sim_test`. Chụp hai chiêu bằng `tk_demo` để xem hình.

Không tự chạy bot cân bằng. Các số ở §2.1 và §3.1 là mức khởi điểm; nên đo khi người dùng đồng ý.

## 8. Rủi ro

- **San sát thương mạnh theo số yêu và chiêu diện rộng:** một chiêu trúng cả 3 yêu được san chéo, tổng tăng khoảng 60% ở Luyện Khí; bản Hoá 5 yêu tăng khoảng 120%. Núm chỉnh đầu tiên là `share`, rồi `n` của bản Hoá.
- **Ấn Hồn kém giá trị** khi đội đã có Kiếm Vực (20%) và Nhuyễn Cân Thực Cốt vì trần 35%. Chấp nhận, để không cộng dồn quá mạnh.
- **Sửa chồng lên phần chưa commit** của `thu`/`khoi`: nên commit phần đó trước khi bắt đầu làm.
