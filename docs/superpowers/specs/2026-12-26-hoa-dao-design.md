# Hóa Đạo: đệ tử tiến hóa thành dạng khác

Ngày 2026-12-26. Trạng thái: đã duyệt, chưa làm. Kế hoạch: `docs/superpowers/plans/2026-12-26-hoa-dao.md`.

## 1. Mục tiêu

Đệ tử Kết Đan có đủ hai bị động của một công thức thì Hóa Đạo được: đổi hẳn lối đánh, vai trò và ngoại hình đến hết ván. Việc săn mảnh công thức làm cho chọn thẻ Trúc Cơ và hợp thành có mục tiêu rõ ràng.

Đợt đầu chỉ làm **Kiếm tu, 2 dạng**. Môn khác làm sau, mỗi môn một đặc tả riêng.

**Không làm trong đợt này:** tuyệt kĩ riêng cho từng dạng, dạng ẩn, công thức chéo môn, nút cây kĩ năng cho Hóa Đạo.

Tên "Hóa Đạo" dùng để phân biệt với hai hệ đang có, và dùng cùng lúc được với cả hai:

- **Công Pháp Tiến Hóa** (nút cây `cp.evolve`, trường `u.evolved`): làm mạnh một bị động.
- **Hoá** (`u.tk_hoa`): biến đổi tuyệt kĩ.

## 2. Luật chung

### 2.1 Công thức

| Dạng | id | Bị động Luyện Khí | Bị động Trúc Cơ |
|---|---|---|---|
| Ngự Kiếm Tiên | `ngu_kiem` | Phân Quang Kiếm `kiem.b` | Thanh Liên Kiếm Ca `kiem.thanh_lien` |
| Cuồng Kiếm Ma | `cuong_kiem` | Độc Cô Cửu Kiếm `kiem.doc_co` | Tru Tiên Kiếm Ý `kiem.tru_tien` |

### 2.2 Điều kiện

Hóa Đạo được khi thỏa tất cả:

- đang ở pha chuẩn bị;
- cảnh giới từ Kết Đan trở lên (`realm >= 2`);
- đúng môn và đang sở hữu cả hai bị động;
- chưa Hóa Đạo;
- không còn bảng chọn nào đang chờ (`has_pending`).

Người chơi tự bấm nút, hệ thống không tự đổi. Không tốn linh thạch. Không giới hạn số người Hóa Đạo. Đủ cả hai công thức thì chọn một. Có sẵn từ ván đầu, không cần mở trên cây.

### 2.3 Sau khi Hóa Đạo

- `u.dao` giữ đến hết ván, không đổi lại.
- Hai bị động công thức vẫn có tác dụng (trừ chỗ sửa ở mục 3), vẫn chiếm ô trong `MAX_PASSIVES`, và bị khóa: `resolve_swap` từ chối thay chúng, bảng giữ/thay làm mờ chúng kèm lý do.
- Tuyệt kĩ, buff, Hoá, phẩm, tu vi, chỉ số bẩm sinh giữ nguyên.

### 2.4 Hợp thành

| Người nhận | Người bị hợp | Kết quả |
|---|---|---|
| Đã Hóa Đạo | Bất kì | Giữ dạng của người nhận |
| Chưa | Đã Hóa Đạo | Mất dạng. Người nhận học bị động theo luật hiện có, đủ điều kiện thì tự Hóa Đạo được |
| Dạng A | Dạng B | Giữ dạng A |

Khi một dạng bị mất, `merge_preview` trả thêm `dao_lost` và bảng xem trước ghi rõ tên dạng. Nếu người nhận đã đủ `MAX_PASSIVES`, bị động dư vào hàng chờ giữ/thay như hiện nay.

**Tự sắp xếp** (`fit_cap_plan`) coi người đã Hóa Đạo là mạnh nhất khi so sánh. Nút này chỉ hợp hoặc giải tán người đã Hóa Đạo khi không còn lựa chọn khác.

## 3. Lối đánh

Kiếm tu gốc: 31 máu, 10,8 công, 0,8 đòn/giây, tầm 1,6, một mục tiêu. Các số dưới đây là điểm khởi đầu, chưa đo.

| | Ngự Kiếm Tiên | Cuồng Kiếm Ma |
|---|---|---|
| Tầm gốc (thay 1,6) | 3,2 | 1,2 |
| Máu | ×0,8 | ×1 |
| Công | ×0,85 | ×1 |
| Sát thương nhận | ×1 | ×1,15 |

Hệ số máu/công nhân trong `u_max_hp` / `u_dmg`, nên Hồ sơ và bảng xem trước tự hiện đúng. Tầm mới thay chỉ số gốc; mọi phần cộng tầm khác (phẩm, bẩm sinh, cổ vật, cây) vẫn cộng thêm.

### 3.1 Quy tắc chung của đòn

- **Mục tiêu chính** nhận đòn thường đầy đủ như Kiếm tu hiện nay: bạo kích, đòn đầu, hút máu, bị động khi đánh.
- **Mục tiêu phụ** nhận **công nền** × hệ số. Công nền = `u.dmg × (power + lo_pow + might)`, tức công đã tính các buff như Đại Hoàn Đan (tách từ dòng đầu của `PassiveFx.strike`). Đòn phụ không bạo kích, không hút máu, không kích hoạt bị động khi đánh, không dùng mất lượt Nhất Kiếm Phá.
- Mọi nhịp đếm theo số đòn, không dùng ngẫu nhiên.
- Mọi sát thương đi qua `Battle.hit`, để Thống kê (`credit`) ghi đúng người.

### 3.2 Ngự Kiếm Tiên

- **Nhắm** yêu gần nhất trong tầm, như hiện nay.
- **Phi kiếm:** trúng mục tiêu chính và tối đa 2 yêu khác trong tầm, cùng hàng với mục tiêu chính (lệch độ sâu ≤ 0,45), gần trước xa sau. Hệ số 100% / 70% / 50%.
- **Hồi kiếm:** sau mỗi đòn thứ 3, kiếm quay về sau 0,4 giây và gây 50% công nền lên từng yêu vừa trúng, nếu yêu còn sống. Đệ tử gục trước đó thì bỏ lượt hồi kiếm.
- **Thanh Liên Kiếm Ca được nâng:** mỗi `every` đòn (Kết Đan là 5), phi kiếm trúng mọi yêu cùng hàng trong tầm, mục tiêu phụ cũng nhận 100%. Hiệu ứng này **thay** đòn xuyên cũ của bị động, không cộng thêm. Trùng nhịp hồi kiếm thì kiếm hồi chém lại toàn bộ yêu vừa trúng.
- **Phân Quang Kiếm:** kiếm nảy ưu tiên yêu trong tầm chưa bị phi kiếm trúng ở đòn này; hết thì mới nảy vào yêu đã trúng. Số lần nảy và sát thương giữ nguyên.

### 3.3 Cuồng Kiếm Ma

- **Nhắm** yêu còn ít máu nhất (số máu tuyệt đối) trong tầm; bằng nhau thì lấy yêu gần hơn, rồi tới thứ tự tạo. Khi chưa có yêu trong tầm, vẫn tiến tới yêu gần nhất.
- **Chém xoáy:** cứ 3 đòn thì đòn thứ 3 gây 80% công nền lên mọi yêu khác trong bán kính 1,2 quanh đệ tử. Mục tiêu chính vẫn nhận 100%.
- **Cuồng:** cộng tốc đánh theo máu đã mất: `0,6 × min(1, (1 − máu/máu tối đa) / 0,7)`, tức +60% khi còn từ 30% máu trở xuống. Cộng chung nhóm với `Actives.haste`, không nhân riêng.
- **Khát máu:** yêu gục mà người gây sát thương cuối (`e.last_src`) là Cuồng Kiếm Ma còn sống thì hồi 6% máu tối đa. Tính cả khi hạ bằng tuyệt kĩ hoặc hạ nhện con, và cộng dồn với hồi máu từ nút cây `sword_leech`.
- **Sát thương nhận** ×1,15 nhân trong `_unit_take`, trước né, giảm sát thương và giáp.

## 4. Giao diện

- **Hồ sơ đệ tử:** mục Hóa Đạo cho Kiếm tu, hiện hai công thức, đánh dấu mảnh đã có và mảnh thiếu, kèm điều kiện Kết Đan. Chỉ hiện nút khi đủ điều kiện. Đã Hóa Đạo thì mục này đổi thành tên và mô tả dạng.
- **Bảng xác nhận:** mỗi dạng đủ điều kiện một thẻ gồm mô tả lối đánh và máu, công, tầm trước/sau. Hủy được.
- **Bảng thẻ Trúc Cơ và xem trước hợp thành:** bị động thuộc công thức của môn đó ghi thêm "Mảnh <tên dạng>" (font của game không có chữ 道).
- **Thẻ đệ tử ở dock:** đủ điều kiện thì có chấm sáng. Đã Hóa Đạo thì hiện tên dạng thay tên môn. Tooltip trên sân cũng vậy.
- Mọi chữ nằm trong `locale/vi.po` và `en.po`.

## 5. Hình ảnh

- **Ngự Kiếm Tiên:** áo trắng xanh, tay kết ấn, 3 phi kiếm lơ lửng sau lưng. Khi đánh, một kiếm rời lưng, xuyên hàng rồi vòng về.
- **Cuồng Kiếm Ma:** áo đen đỏ, tóc xõa, trọng kiếm. Hai nhát chém đỏ rồi một vòng xoáy. Sát khí đỏ quanh người đậm dần theo mức Cuồng.
- Mỗi dạng cần: ảnh trên sân, chân dung, ảnh tư thế đánh, rối xương. Ghi nguồn vào `godot/assets/MANIFEST.md`.
- Ba tuyệt kĩ dùng tư thế Kiếm tu cũ, nên nhân vật tạm về ngoại hình cũ trong lúc ra chiêu. Đã chấp nhận cho đợt này.
- Cảnh Hóa Đạo dùng lại cảnh đột phá, đổi màu theo dạng.
- Chưa có tranh thì dùng ảnh Kiếm tu tô màu theo dạng, phi kiếm và vòng xoáy vẽ bằng code (giai đoạn 2).

## 6. Cấu trúc code

- **`data.gd`, bảng `VK.DAO`:** id dạng → môn, hai bị động, hệ số máu/công/tầm, tham số lối đánh. Mọi con số ở mục 3 nằm tại đây.
- **`scripts/dao.gd` (mới):** hàm static, không giữ trạng thái.
  - Phần luật ngoài trận: `options(u)` (dạng đủ điều kiện), `missing(u, id)` (mảnh thiếu), `locked(u, passive)`, `stat_k(u, stat)`.
  - Phần trong trận: `pick_target`, `after_attack`, `tick` (hồi kiếm), `aspd_bonus`, `taken_k`, `on_kill`.
- **`game.gd`:** `hoa_dao(uid, id) -> bool`, móc vào chỉ số, `merge` / `merge_preview`, `resolve_swap`, `fit_cap_plan`.
- **`battle.gd`:** chỉ gọi `Dao` tại điểm chọn mục tiêu, sau đòn thường, công thức hồi đòn, `_unit_take` và `_enemy_dead`.
- **`passive_fx.gd`:** với Ngự Kiếm Tiên, bỏ qua nhánh `pierce` của Thanh Liên và đổi thứ tự mục tiêu nảy.
- **Trạng thái:** đệ tử có `u.dao` (`""` = chưa), đọc bằng `u.get("dao", "")`. Bộ đếm và lượt hồi kiếm nằm trên dict trong trận.
- **`run_save.gd`:** `VERSION` 3 → 4, ván đang chơi dở bị bỏ.
- **`tests/bot.gd`:** Hóa Đạo khi đủ điều kiện, đủ cả hai thì lấy dạng đứng trước trong `VK.DAO`. Bot không chủ động săn công thức.

Đệ tử chưa Hóa Đạo phải đánh y hệt hiện nay.

## 7. Kiểm thử

`tests/dao_test.gd` (mới):

- công thức: thiếu từng điều kiện ở mục 2.2 thì bị từ chối và không đổi trạng thái; đủ thì thành công;
- bị động công thức bị khóa khi giữ/thay;
- ba trường hợp hợp thành, `dao_lost`, và Tự sắp xếp không bỏ người đã Hóa Đạo khi còn lựa chọn khác;
- hệ số máu, công, tầm;
- Ngự Kiếm Tiên: hệ số xuyên, giới hạn cùng hàng, hồi kiếm (kể cả yêu hoặc đệ tử gục trước), Thanh Liên thay đòn xuyên cũ, thứ tự nảy;
- Cuồng Kiếm Ma: chọn mục tiêu, nhịp chém xoáy, tốc đánh ở 100% / 65% / 30% máu, hồi máu khi hạ yêu, sát thương nhận;
- hai trận cùng seed cho kết quả giống hệt nhau.

Chạy kèm: `sim_test`, `passive_test`, `active_test`, `resume_test`, `ui_test`, `locale_test`; thêm `dock_test`, `aim_test` ở giai đoạn 2, `fx_test`, `audio_test` ở giai đoạn 3.

## 8. Giai đoạn

1. **Luật và test:** mục 2, 3, 6, 7. Chưa có giao diện.
2. **Giao diện, ảnh tạm:** mục 4, thêm nút Hóa Đạo ngay trong bảng Admin để thử nhanh. **Dừng cho người dùng chơi thử** và chỉnh lối đánh.
3. **Tranh và hiệu ứng thật:** mục 5. Cập nhật wiki, `van-kiep-dac-ta.md` và `CLAUDE.md`.

## 9. Cân bằng

Hóa Đạo có sẵn từ ván đầu nên làm tăng cả tỉ lệ thắng cây trống lẫn cây đầy. Sau giai đoạn 2, đề nghị đo lại bằng `balance.gd`; chỉ chạy khi người dùng đồng ý. Khi lệch mục tiêu, chỉnh số trong `VK.DAO` trước, chưa đụng sức yêu.
