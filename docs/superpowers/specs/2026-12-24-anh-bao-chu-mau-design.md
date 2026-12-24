# Yêu mới: Ảnh Báo, Chu Mẫu, U Minh Lộc

Ngày 2026-12-24. Trạng thái: đã duyệt. Hình tĩnh: `output/2026-12-24_yeu_moi/`.

## Mục tiêu

Hiện hầu hết yêu dồn vào hàng trước. Ba loài mới buộc người chơi để ý tới phía sau và giữa đội hình:

- **Ảnh Báo** (`anh_bao`): nhảy qua hàng trước, vồ người đứng sau cùng.
- **Chu Mẫu** (`chu_mau`): yêu tinh anh to, trâu, gọi **nhện con** (`nhen_con`) chui lên giữa đội hình.
- **U Minh Lộc** (`u_minh_loc`): hươu yêu tinh anh, lập trận giữa đội hình làm chậm hồi tuyệt kĩ.

## Chỉ số gốc

Máu và công nhân theo đợt như yêu thường (`Battle.enemy_stats`).

| | hp | sp | dmg | aspd | range | size | gap | vai trò | ai |
|---|---|---|---|---|---|---|---|---|---|
| `anh_bao` | 14 | 2,2 | 5 | 1,1 | 0,8 | 64 | mặc định | `nhanh` | `""` |
| `chu_mau` | 130 | 0,6 | 5 | 0,5 | 3,0 | 120 | 1,0 | `ho_tro` | `range` |
| `u_minh_loc` | 100 | 0,7 | 4 | 0,5 | 2,8 | 150 | 1,0 | `ho_tro` | `range` |
| `nhen_con` | 5 | 1,8 | 2 | 1,0 | 0,8 | 36 | mặc định | `chu_luc` | `""` |

Chu Mẫu và U Minh Lộc là tinh anh: đứng xa, máu nhiều, số lượng cố định. Máu 130 và 100 chọn theo đợt ra mắt sớm (xem Xếp vào đợt); về cuối ván máu tự tăng theo `VK.wave_scale`.

## Luật Ảnh Báo

1. Mỗi con nhảy tối đa một lần. Khi cách đệ tử gần nhất ≤ `LEAP_TRIGGER` 2,5 ô thì đứng thu mình `LEAP_WINDUP` 0,5 s.
2. Hết thu mình: chọn đệ tử còn sống có `pos` nhỏ nhất (hoà thì `ord` nhỏ hơn), bay tới điểm sau lưng người đó (`pos` − khoảng giữ, cùng độ sâu, kẹp ≥ 0) trong `LEAP_AIR` 0,4 s.
3. Đang bay: không đánh, không bị `separate`/`keep_gap` đẩy, vẫn nhận sát thương; choáng thì có tác dụng sau khi đáp.
4. Đáp xuống: một đòn `LEAP_MULT` 1,5 × công lên mục tiêu nếu còn trong tầm, đi qua `hit()` nên né và giáp vẫn tính.
5. Sau đó đánh đúng mục tiêu ấy tới khi người đó gục, rồi về luật nhắm người gần nhất.
6. Mất lượt nhảy, đánh như yêu thường, nếu trong lúc chờ nhảy hoặc thu mình mà bị choáng, bị khiêu khích hoặc ở trong vùng giam (`confine`).
7. Khiêu khích sau khi đáp vẫn kéo được Ảnh Báo. Khi bị thuần phục thì không nhảy.

## Luật Chu Mẫu

1. Lần gọi đầu sau khi xuất hiện `BROOD_FIRST` 3 s, sau đó mỗi `BROOD_EVERY` 6 s.
2. Đứng yên `BROOD_WINDUP` 1 s. Lúc bắt đầu, lấy điểm trung bình `pos`/`row` của đệ tử còn sống làm chỗ gọi và hiện vết đất nứt ở đó. Chỗ gọi không đổi trong lúc chờ.
3. Hết 1 s: `BROOD_N` 2 nhện con cùng hành hiện ra tại đó, lệch hàng ± 0,4.
4. Tối đa `BROOD_CAP` 4 nhện con còn sống mỗi mẹ (đếm theo `ord` của mẹ). Chạm trần thì chỉ gọi số còn thiếu; đủ 4 thì chờ.
5. Choáng hoặc chết khi đang gọi thì hủy lượt đó. Choáng thì tính lại đủ `BROOD_EVERY`.
6. **Mẹ chết, nhện con vẫn sống và đánh tiếp.** Phải diệt hết mới thắng đợt.
7. Thua trận: nhện con không trừ thêm linh mạch, vì số con phụ thuộc trận kéo dài bao lâu. (Hồ con của Hồ Vương vẫn tính như cũ.)
8. Số lượng cố định: `"fixed": true` trong `VK.ENEMY`, `VK.group_count` trả đúng số khai báo, không nhân theo đợt hay yêu triều.
9. Không xếp chung đợt với Yêu Vu (hồi theo % máu tối đa).

## Luật U Minh Lộc

1. Lần lập trận đầu sau khi xuất hiện `ARRAY_FIRST` 3 s, sau đó mỗi `ARRAY_EVERY` 8 s.
2. Đứng yên giậm móng `ARRAY_WINDUP` 1 s. Lúc bắt đầu, lấy điểm trung bình `pos`/`row` của đệ tử còn sống làm tâm và hiện vòng trận mờ báo trước.
3. Hết 1 s: trận **U Minh Tỏa Linh** bán kính `ARRAY_R` 1,8 ô mở tại tâm đó. Mỗi con chỉ giữ một trận; trận mới thay trận cũ.
4. Đệ tử đứng trong trận hồi tuyệt kĩ chậm hơn `ARRAY_SLOW` 40%: mỗi bước, nếu tuyệt kĩ đang hồi thì `act_next += DT × ARRAY_SLOW`. Ra khỏi trận là hết. Nhiều trận chồng nhau không cộng dồn.
5. Không đụng tới các nguồn giảm hồi chiêu (`Actives.cdr`), sàn `TK_CD_FLOOR`, và tuyệt kĩ đã hồi xong.
6. Choáng khi đang giậm móng thì hủy lượt đó, tính lại đủ `ARRAY_EVERY`. Choáng khi trận đang mở thì trận tắt tác dụng tới lúc hết choáng.
7. U Minh Lộc chết hoặc bị thuần phục thì trận tan ngay.
8. Cùng quy tắc `"fixed": true` và không xếp chung với Yêu Vu như Chu Mẫu.

## Đòn đánh thường

Mỗi loài có đòn, hình và tên riêng. Sát thương mỗi lượt đánh vẫn bằng công × 1, trừ khi ghi khác. Đòn đi qua `hit()`, nên né hoặc bị giáp chặn hết thì không dính hiệu ứng kèm.

| Loài | Đòn | Luật | Hình |
|---|---|---|---|
| Ảnh Báo | **Song Ảnh Trảo** | Hai nhát, mỗi nhát 50% công, cách nhau 0,1 s | Một vệt vuốt bạc chéo, viền khói mực |
| Chu Mẫu | **Triền Ti** | Bắn búi tơ; trúng thì giảm 15% tốc đánh trong 2 s, không cộng dồn | Búi tơ trắng tím bay rồi bung thành mạng trên người trúng |
| U Minh Lộc | **U Hỏa** | Phóng lửa ma; trúng thì tuyệt kĩ đang hồi lùi thêm 0,3 s, tối đa một lần mỗi giây trên một đệ tử | Đốm lửa lam lục tụ giữa hai sừng, nổ thành vành lửa |
| Nhện con | **Độc Nha** | Cắn; trúng thì gây độc 20% công mỗi giây trong 2 s, tính lại giờ chứ không cộng dồn | Hai vệt nanh tím, bọt độc nhỏ |

- Giảm tốc đánh và độc trên đệ tử là trạng thái mới (hiện chỉ yêu mới bị chậm và trúng độc): `web_t`, `ven_t`, `ven_ps`. Tốc đánh trừ ở chỗ tính `cd` của đệ tử, gồm cả nhịp hồi máu của Đan sư. Độc trừ máu qua `_unit_take`.
- Hiện biểu tượng trạng thái nhỏ trên thanh máu, không hiện số độc từng nhịp.
- Hình thêm mã 9–12 vào các bảng đánh thường của `yeu_fx.gd` (`ATK`, `ATK_COL`, `ATK_W`) và kiểu vẽ tương ứng. Bảng này phải tách khỏi mã chiêu 9–16 (mục đánh thường đã cộng 100 nên không đụng nhau).
- Chu Mẫu và U Minh Lộc bắn từ xa nên khai điểm phát: miệng nhện, khoảng giữa hai sừng.

Mọi luật tất định, không dùng ngẫu nhiên. Các núm trên là `static var`.

## Xếp vào đợt

Người dùng cho ba loài xuất hiện từ đợt 5 và để mình tự chốt lịch (2026-12-24). Mỗi loài ra mắt ở một đợt riêng, không trùng đợt dạy Hắc Nha (6), Bạo Thi (12), Yêu Vu (14), không vào đợt boss và không chung đợt với Yêu Vu. Giữ tối đa 3 nhóm mỗi đợt; đợt 9 vẫn đơn hành Kim.

| Đợt | Hiện tại | Đổi thành |
|---|---|---|
| 5 (dạy Ảnh Báo) | quy Thổ 2 · ho Hỏa 4 (pha 1) | quy Thổ 2 · ho Hỏa 3 (pha 1) · **anh_bao Mộc 1 (pha 1)** |
| 7 (dạy U Minh Lộc) | ngoc_quy Mộc 3 · lang Hỏa 4 (pha 1) | ngoc_quy Mộc 2 · **u_minh_loc Thủy 1** · lang Hỏa 3 (pha 1) |
| 9 ★ Kim | lang Kim 6 · kim_ho Kim 4 (pha 1) | lang Kim 6 · kim_ho Kim 3 (pha 1) · **anh_bao Kim 1 (pha 1)** |
| 11 (dạy Chu Mẫu) | hoa_ho Hỏa 5 · quy Thủy 3 · nha Thổ 2 (pha 1) | hoa_ho Hỏa 5 · quy Thủy 2 · **chu_mau Thổ 1** |
| 13 | quy Kim 4 · hoa_ho Hỏa 4 · thi Hỏa 2 (pha 1) | quy Kim 4 · hoa_ho Hỏa 4 · **u_minh_loc Thổ 1** |
| 16 | ho Mộc 7 · ngoc_quy Thổ 3 (pha 1) | ho Mộc 6 · ngoc_quy Thổ 3 (pha 1) · **anh_bao Mộc 1 (pha 1)** |
| 18 | ho Mộc 6 · nha Kim 4 | ho Mộc 6 · nha Kim 3 · **u_minh_loc Thổ 1** |
| 21 | quy Thủy 4 · tu_lang Kim 5 · thi Thủy 2 (pha 1) | quy Thủy 4 · tu_lang Kim 5 · **chu_mau Thủy 1** |
| 23 | tu_lang Hỏa 7 · nha Kim 4 (pha 1) | tu_lang Hỏa 6 · nha Kim 4 (pha 1) · **anh_bao Kim 1 (pha 1)** |
| 25 | ho Thổ 7 · ngoc_quy Mộc 4 · nha Hỏa 3 (pha 1) | ho Thổ 7 · ngoc_quy Mộc 4 · **u_minh_loc Thủy 1** |
| 26 | tu_lang Kim 7 · thi Thủy 4 (pha 1) | tu_lang Kim 6 · thi Thủy 4 (pha 1) · **anh_bao Thủy 1 (pha 1)** |
| 28 | bang_lang Thủy 7 · nha Thổ 4 (pha 1) · thi Kim 3 (pha 1) | bang_lang Thủy 7 · nha Thổ 4 (pha 1) · **chu_mau Thủy 2** |

Ảnh Báo khai 1 con vì hệ số số lượng biến thành 2 con ở đợt 5 và 9, 3 con ở đợt 16, 4 con ở đợt 23, 5 con ở đợt 26 (chưa tính yêu triều).

Tổng máu gốc sau khi nhân số lượng, để các đợt sớm không phình ra: đợt 5 từ 174 lên 189, đợt 7 từ 338 còn 336, đợt 11 từ 452 còn 446 (chưa tính nhện con, tối đa 4 con sống cùng lúc × 5 máu). Vì vậy máu U Minh Lộc hạ 140 → 100 và Chu Mẫu 160 → 130.

## Hình ảnh

- **Sprite:** `anh_bao` 192×192; `chu_mau` xuất lại 320×320 từ bản lớn, xoá mẩu chân thừa ở giữa thân. `u_minh_loc` 320×320 dựng lại theo dáng nai đứng trong ảnh người dùng đưa: đầu nhỏ, cổ vươn, thân dài, bốn chân đứng, không có vòng sáng trên đầu (script `dung_u_minh_loc.py` cùng thư mục hình). `nhen_con` cần tạo hình mới, 128×128.
- **Hoạt ảnh:** mỗi loài cần `idle`, `walk`, `move`, `strike`; Ảnh Báo và nhện con thêm `scratch`. Ảnh Báo thêm tư thế thu mình và bay.
- **Quay mặt:** yêu đứng bên trái mục tiêu phải lật hình sang phải. Hiện mọi yêu luôn nhìn trái, nên đây là phần vẽ mới trong `battle_view.gd`.
- **Cú nhảy:** thân bay theo đường cong, bóng ở lại mặt đất, vệt khói mực. Có vệt báo dưới chân mục tiêu khi Ảnh Báo thu mình.
- **Triệu hồi:** vết đất nứt và ánh tím trong 1 s, rồi nhện con trồi lên.
- **Trận U Minh Tỏa Linh:** vòng trận lam lục xoay chậm dưới chân đệ tử, người trong trận có xích mờ ở thanh hồi tuyệt kĩ. Trận tan thì vỡ thành đốm lửa.
- Âm dùng lại bộ có sẵn.

## Chỗ phải sửa

- `yeu_skills.gd` (mới): luật riêng của bốn loài; `elite_fx.gd` (mới): hình trên sân.
- `data.gd`: `ENEMY`, `ENEMY_ROLE`, `WAVES`, `group_count`.
- `battle.gd`: trạng thái nhảy, gọi con, lập trận, đòn thường và hiệu ứng kèm, `_enemy_target`, bước di chuyển, `_lose`.
- `battle_view.gd`, `yeu_fx.gd`: phần hình ở trên.
- `locale/vi.po`, `en.po`: tên, mô tả, nhật ký. Wiki xuất lại bằng `export_wiki.gd`.
- `run_save.gd`: không đổi, trạng thái mới chỉ có trong trận.

## Kiểm thử (`elite_test`; bài "không nhảy" ở `sim_test`)

- Ảnh Báo: nhảy đúng người sau cùng, đúng một lần, ở lại phía sau; choáng hoặc khiêu khích khi thu mình thì hủy nhảy.
- Chu Mẫu: nhịp gọi, vị trí giữa đội, trần 4 con mỗi mẹ, hủy khi choáng; mẹ chết thì con còn và trận chưa thắng; thua không trừ linh mạch vì nhện con.
- U Minh Lộc: đứng trong trận hồi chậm đúng 40%, ngoài trận không đổi, hai trận không cộng dồn, choáng thì trận tắt, chết thì trận tan.
- Đòn thường: Song Ảnh Trảo đủ tổng 100% công; Triền Ti, U Hỏa và Độc Nha đúng thời lượng, không cộng dồn, không dính khi né.
- `group_count` của Chu Mẫu và U Minh Lộc không đổi theo đợt và yêu triều.
- Bài "Vị trí yêu không nhảy" bỏ qua đúng các bước Ảnh Báo đang bay, vẫn kiểm mọi bước khác.
- Chạy cùng trận hai lần cho kết quả giống nhau.
- Thêm `active_test` (hồi tuyệt kĩ), `fx_test`, `locale_test`, `wiki_test`, `ui_test`.

## Cân bằng

Các loài này đổi độ khó từ đợt 5. Cần đo lại `balance.gd` sau khi xong, chỉ chạy khi người dùng đồng ý.

## Không làm trong lần này

Huyết Ảnh Ma Quân, Huyết Ảnh Phân Thân, và âm thanh riêng cho các loài mới.
