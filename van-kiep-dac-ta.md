# Cultivation Slots — đặc tả cơ chế game

> 2026-12-24: đã bỏ hệ ngũ hành (hành, linh căn, khắc chế).

Cultivation Slots là roguelite thủ thành chơi đơn theo chủ đề tu tiên. Người chơi chiêu mộ trên bàn Tông Môn Chiêu Mộ 3×3 để nhận đệ tử bảo vệ tông môn trước yêu triều. Mỗi đệ tử mang một linh căn ngũ hành và có thể tu luyện qua ba cảnh giới. Linh thạch là loại tiền duy nhất trong ván. Người chơi phải quyết định tiêu linh thạch để chiêu mộ tìm đệ tử hay bồi linh mạch; giữ đệ tử hay phế bỏ; và hợp thành đệ tử cùng môn để lên cảnh giới.

Mọi con số trong tài liệu là giá trị đề xuất để thử nghiệm.

## Vòng lặp

1. Xem dự báo yêu triều: loại yêu, **hành** và số lượng.
2. Dùng linh thạch chiêu mộ đệ tử và xếp đội. Có thể phế bỏ, đột phá, truyền công hoặc bồi linh mạch.
3. Chốt đội hình. Đệ tử tự động chiến đấu trên **một sơn môn** duy nhất, ngay trên màn chơi.
4. Nếu linh mạch còn, nhận linh thạch và chuẩn bị đợt kế. Sau đợt 2 và 4, chọn một trận pháp hoặc pháp bảo.
5. Hạ Huyết Ảnh Ma Quân và dọn hết yêu ở đợt 6 để thắng. Linh mạch về 0 hoặc ma quân lọt qua thì thua.

## Tông Môn Chiêu Mộ và kinh tế

- Khởi đầu với 8 **linh thạch**, 20 **linh mạch** và một Thể tu Luyện Khí đứng ở đầu sân. Giới hạn linh thạch là 12. Mỗi lần chiêu mộ tốn 2, vượt đợt nhận 4. Linh thạch dư mang sang đợt sau.
- Có bốn biểu tượng môn phái (Kim Cang, Kiếm, Lôi Phù, Đan) và một biểu tượng **Tạp khí**. Mỗi cung rút độc lập với trọng số 22 cho mỗi môn phái và 24 cho Tạp khí (mỗi ô: môn phái ~20%, Tạp khí ~21%; một lần chiêu mộ trúng ít nhất 1 đường ~21%).
- Xét **8 đường**: 3 hàng ngang, 3 cột dọc và 2 đường chéo. Đường nào có ba biểu tượng môn phái giống nhau thì chiêu mộ một đệ tử môn đó; **mỗi đường trúng là một đệ tử**, kể cả khi các đường dùng chung ô (bàn toàn Kiếm = 8 Kiếm tu). Xử lý theo thứ tự hàng (trên → dưới), cột (trái → phải), chéo. Nếu cùng lúc có từ **3 đường** trúng trở lên (**Tam Tài Hội Tụ**), nhận thêm 2 linh thạch.
- **Rơi và combo** (kiểu xếp kẹo): sau khi chiêu mộ, mọi ô thuộc đường trúng biến mất; trong từng cột, các ô còn lại rơi xuống giữ nguyên thứ tự, và ô mới rút trên luồng ngẫu nhiên của bàn (cột trái → phải) rơi vào từ trên. Nếu bàn mới lại có đường trúng thì chiêu mộ tiếp (combo). Tối đa **2 lần combo** mỗi lần chiêu mộ; đường trúng ở lần combo cuối được tính nhưng không rơi nữa. Tam Tài Hội Tụ xét riêng ở từng lần. Lần chiêu mộ chỉ tính là trượt khi lần đầu không có đường nào trúng.
- Lần chiêu mộ không trúng đường nào không cho gì, nhưng tích **Khí vận**: sau hai lần trượt liên tiếp, lần kế tiếp được **Khí vận tích tụ**: cả hàng giữa thành một biểu tượng môn phái rút theo trọng số tương đối. Lần nào có hàng trúng thì đặt lại bộ đếm. Bộ đếm giữ nguyên giữa các đợt. Khí vận chạy ngầm, không hiện trên bàn quay.
- **Xoay lại một cột**: trên đầu mỗi cột có một nút ▼. Sau khi đã chiêu mộ, bấm một nút để quay lại 3 ô của cột đó (miễn phí), rồi xét 8 đường và combo rơi như một lần chiêu mộ. Mỗi đợt quái chỉ dùng được **1 lần**, hồi lại khi sang đợt mới. Lần xoay lại không tính là một lần chiêu mộ và không đổi bộ đếm Khí vận.
- **Linh căn** (**đã bỏ 2026-12-24**): mỗi đệ tử mới nhận ngẫu nhiên một hành trong Kim, Mộc, Thủy, Hỏa, Thổ, xác suất đều nhau. Việc rút hành dùng luồng ngẫu nhiên của Tông Môn Chiêu Mộ, ngay sau khi xử lý hàng trúng tương ứng.
- Pha chuẩn bị hiển thị giá chiêu mộ, bộ đếm khí vận, đệ tử nhận được và linh căn của từng đệ tử.

> Ước tính tham khảo: xác suất một đường trúng là 4 × 0,22³ ≈ 4,26%. Với 8 đường, mô phỏng 3.600 lần chiêu mộ cho trung bình **0,68 đệ tử mỗi lần** (luật cũ chỉ 3 hàng: khoảng 0,37). Bot cân bằng (300 ván, hợp hết vào một người) đo được: luật 3 hàng — 5,2 đệ tử/ván, thắng 39,7%; luật 8 đường — 11,2 đệ tử/ván, thắng 90,3%. Cần chỉnh lại độ khó (trọng số Tạp khí, giá chiêu mộ hoặc sức yêu) nếu giữ luật 8 đường. Có thể so lại bằng `Game.ONLY_ROWS = true`.

## Ngũ hành tương khắc (đã bỏ 2026-12-24)

> **đã bỏ 2026-12-24**: không còn hành, linh căn và hệ số khắc chế; sát thương không đổi theo loài hay môn. Mọi chỗ nhắc hành / linh căn trong tài liệu này chỉ còn giá trị lịch sử. Xem `docs/superpowers/specs/2026-12-24-bo-ngu-hanh-design.md`.

Vòng tương khắc: **Kim khắc Mộc, Mộc khắc Thổ, Thổ khắc Thủy, Thủy khắc Hỏa, Hỏa khắc Kim.**

- Nếu hành của bên tấn công khắc hành của mục tiêu, sát thương nhân **×1,3**.
- Nếu hành của mục tiêu khắc hành của bên tấn công, sát thương nhân **×0,8**.
- Các cặp hành khác giữ nguyên sát thương. Luật áp dụng cho cả đệ tử đánh yêu và yêu đánh đệ tử.
- Hồi máu không chịu ảnh hưởng của ngũ hành. Bị động có thể thêm giáp hấp thụ, né đòn và giảm sát thương nhận theo % (xem mục Kĩ năng bị động); các hiệu ứng này áp dụng **sau khi** đã nhân hệ số ngũ hành.
- Sát thương và HP tính bằng số thực. Giao diện làm tròn HP lên.
- **Linh căn cố định**: linh căn rút ngẫu nhiên khi chiêu mộ và không đổi được (đã bỏ Chuyển linh căn). Muốn khắc yêu thì chiêu mộ thêm, xếp quân hợp lý hoặc hợp thành.

### Hành của yêu theo đợt

Chỉ có một sơn môn. Mỗi đợt gồm một hoặc hai **nhóm yêu**, các nhóm cùng tiến vào sơn môn đó.

| Đợt | Nhóm 1 | Nhóm 2 |
|---|---|---|
| 1 | 3 Yêu lang **Mộc** | — |
| 2 | 3 Yêu lang **Mộc** | 3 Yêu lang **Thủy** |
| 3 | 4 Phong hồ **Hỏa** | 2 Thạch quy **Thổ** |
| 4 | 5 Yêu lang **Kim** | 4 Phong hồ **Thủy** |
| 5 | 3 Thạch quy **Thổ** | 6 Phong hồ **Hỏa** |
| 6 | Huyết Ảnh Ma Quân **Hỏa** (giây 2), phân thân **Hỏa** | 5 Yêu lang **Thủy** |

Hệ khắc tương ứng: Mộc bị Kim khắc, Thủy bị Thổ khắc, Hỏa bị Thủy khắc, Thổ bị Mộc khắc, Kim bị Hỏa khắc. Hành được sắp để mỗi đợt có ít nhất hai hành cần khắc chế khác nhau, và hệ Thủy là đáp án cho boss.

## Đệ tử

**Khu vực chuẩn bị** trải từ cổng tông môn đến giữa sân (vị trí 0,5 → 5) và hết chiều sâu sân (độ sâu 0 xa → 2 gần). **Không có kho chứa**: chiêu mộ trúng thì đệ tử mới bay từ bàn quay xuống và **ra sân ngay** ở chỗ trống đầu tiên (thứ tự tìm: vị trí 2,0 lùi về 0,5 rồi tiến tới 5,0, bước 0,5; mỗi vị trí thử độ sâu 1,0 → 0,4 → 1,6 → 0 → 2,0; "trống" là không che hình ai: cách mọi người ít nhất 0,9 vị trí hoặc 0,8 độ sâu, núm `Game.GAP_POS` / `GAP_ROW`; hết chỗ thoáng thì chỉ cần không ai trong ±0,5 cả hai chiều; sân kín thì đứng tạm ở 0,5/1,0), kèm hiệu ứng triệu hồi pixelfx tô màu theo linh căn. Người chơi kéo đệ tử thả **ở bất kỳ đâu**, không theo hàng hay lối nào, **giới hạn số đệ tử** tăng theo đợt: 7 ở đợt 1, +1 mỗi 6 đợt (7 → 11; núm `Game.MAX_UNITS_BASE` / `MAX_UNITS_EVERY`, cộng thêm `unit_cap_add` từ cây/Phường Thị). Đầy rồi vẫn chiêu mộ được, đệ tử mới vẫn ra sân; nhưng vượt giới hạn thì **không được vào trận** tới khi hợp thành hoặc tán công cho đủ (người vào sau cùng hiện viền đỏ "Dư"). Nút **Tự sắp xếp** ở tab Đội hình làm hộ: hợp người yếu nhất vào người mạnh nhất cùng môn, hết cặp cùng môn thì tán công người yếu nhất (yếu = phẩm thấp, rồi tu vi thấp, rồi vào sau). Thả lên thân người khác là **hợp thành** (xem mục Cảnh giới & hợp thành); thả lên người khác môn thì hai người đổi chỗ. "Thả lên" tính theo chân: lệch chân người kia dưới 0,5 cả ngang lẫn sâu (`Game.OVERLAP`). Thả sát người khác mà không trúng thì tự dịch ra chỗ gần nhất không che hình ai, vòng vàng báo trước chỗ sẽ đứng (`Game.drop_spot`). Chuột trái chỉ để xem chỉ số, không đổi vị trí. Muốn bớt người thì phế bỏ. Người chơi đổi chỗ tùy ý trong pha chuẩn bị.

| Đệ tử | HP | Tác dụng | Tầm |
|---|---|---|---|
| **Thể tu (Kim Cang Môn)** | 48 | 4 sát thương/giây | 1 |
| **Kiếm tu** | 24 | 8 sát thương/giây | 4 |
| **Lôi phù sư** | 26 | 5 sát thương/giây, làm chậm mục tiêu 25% trong 1 giây, đánh lại thì làm mới thời gian | 3 |
| **Đan sư** | 30 | Mỗi giây hồi 6 HP cho đồng môn khác thiếu nhiều HP nhất trong tầm 3, cùng sơn môn; đồng thời có đòn đánh thường (công gốc 3) theo nhịp riêng | 3 |

### Phẩm chất

Đệ tử chiêu mộ trên vòng Bát Quái mang một phẩm, nhân công, máu và hồi máu (không đổi tốc đánh, tầm):

| Phẩm | Hệ số | Màu |
|---|---|---|
| Ngoại môn | ×1,00 | xám |
| Nội môn | ×1,15 | lam |
| Chân truyền | ×1,35 | tím |
| Thiên kiêu | ×1,70 | vàng |

Tỉ lệ ra phẩm theo n = số cung trên bàn cùng môn với đường trúng (Ngoại môn / Nội môn / Chân truyền / Thiên kiêu, %): n = 3 → 70/24/5/1; 4 → 50/35/12/3; 5 → 30/42/22/6; 6–8 → 10/45/33/12; cả 9 cung một môn → chắc chắn Thiên kiêu. Đệ tử khởi đầu, Thu Đồ và đệ tử mua ở Phường Thị luôn Ngoại môn. Hợp thành: người nhận giữ phẩm của mình. Phẩm hiện ở tooltip, panel Nhân vật (chữ màu) và vòng màu dưới chân (Nội môn trở lên); ra Chân truyền/Thiên kiêu có banner riêng.

## Cảnh giới & hợp thành

Mỗi đệ tử có **tu vi** (bắt đầu là 1). Kéo một đệ tử thả lên **bất kỳ đệ tử nào khác** (cùng môn hay khác môn) để **hợp thành**.

- **Thao tác**: kéo một đệ tử **thả trùng chỗ đứng của đồng môn** là hợp thành. Khi đang kéo, người sẽ được hợp **sáng viền**: **vàng** = cùng môn (bị động lên cấp, thừa kế bị động), thả lên người khác môn là đổi chỗ; không còn ô "Hợp" hay phím Shift.
- **Xem trước**: khi con trỏ ở trên thân người sẽ được hợp, một bảng nhỏ hiện tu vi trước → sau, % chỉ số cộng thêm, cảnh giới sau khi hợp hoặc số lần còn thiếu, đột phá (kèm chủ động, thần thông mở ra) và bị động thay đổi (vd "Bất Hoại Thể → Lv2 (+24 máu)", "Học Định Thân Phù Lv1 (+1 công +8 máu)"). Nút hợp thành trong bảng chi tiết cũng ghi kết quả sau khi hợp.

Kết quả hợp thành:

- Người bị hợp biến mất (không hoàn gì). Người nhận cộng toàn bộ tu vi của người bị hợp.
- Mỗi tu vi thêm cho **+25% máu tối đa, công và hồi máu**.
- **Cùng môn**: **mọi bị động người nhận đang có +1 cấp (tối đa cấp 5)**; bị động người bị hợp có mà người nhận chưa có thì **học ở đúng cấp của người bị hợp**.
- **Khác môn**: người nhận **giữ nguyên môn phái** và linh căn, cộng tu vi, và **học 1 bị động** của người bị hợp: bị động của người bị hợp có **cấp cao nhất ở mọi tầng** (bằng cấp thì lấy skill đứng trước trong kho), cấp 1 nếu mới, đã có thì +1 cấp (tối đa 5). Bị động theo môn học qua cách này là **bản chung**: chỉ cộng chỉ số, không có hiệu ứng riêng; bị động ngũ hành thì hoạt động đầy đủ.
- **Tối đa 5 bị động** mỗi đệ tử (`Game.MAX_PASSIVES`). Bị động đang có vẫn lên cấp bình thường. Đã đủ 5 mà hợp thành hoặc chọn Trúc Cơ đem tới bị động mới thì hiện bảng: **giữ bị động hiện có** (bỏ bị động mới) hoặc **thay 1 bị động đang có** bằng bị động mới (ở cấp nó mang tới). Còn chỗ thì học lần lượt cho tới đủ 5, phần dư vào bảng. Phải chọn xong mới vào trận. Bản xem trước hợp thành báo "Đủ 5 bị động: chọn giữ nguyên hoặc thay bằng …".
- Người nhận giữ linh căn và chỗ đứng của mình.

Cảnh giới theo tu vi: **Luyện Khí tầng 1–5** (tu vi 1–5) → **Trúc Cơ** sau **5 lần hợp thành** (tu vi 6) → **Kết Đan** sau thêm 5 lần (tu vi 11). Hợp một đệ tử đã có nhiều tầng thì được cộng hết số tầng đó. Đột phá không tốn tài nguyên.

Lên **Trúc Cơ** mở thêm hai loại kĩ năng:

- **Kĩ năng chủ động** (mỗi môn một chiêu, tự thi triển theo hồi chiêu, mạnh lên theo tu vi, chịu hệ số ngũ hành):

| Môn | Chủ động | Hồi chiêu (lần đầu) | Hiệu ứng |
|---|---|---|---|
| Thể tu | Kim Cương Chấn | 7s (giây 3) | 10 sát thương mọi yêu trong bán kính 1,5, choáng 0,8s (boss 0,4s) |
| Kiếm tu | Ngự Kiếm Phi Hành | 6s (giây 2) | Phi kiếm đánh yêu gần tông môn nhất trên toàn sân, 3× sát thương |
| Lôi phù sư | Lôi Võng | 7s (giây 3) | Tối đa 3 yêu trong tầm chịu 12 sát thương, chậm 50% trong 2s |
| Đan sư | Thanh Mộc Đan Lô | 8s (giây 4) | Lập lò đan tại chỗ: đồng môn trong bán kính 2,5 hồi 3,5 HP/giây trong 4s (xem docs/superpowers/specs/2026-12-04-dan-su-nu-ky-nang-design.md) |

- **Một bị động mới, chọn 1 trong 3**: khi đột phá, hiện bảng gồm 2 bị động **Trúc Cơ theo môn** (rút ngẫu nhiên từ 3 skill của môn, bỏ skill đã có) và 1 bị động **Trúc Cơ theo ngũ hành** đúng linh căn của đệ tử. Skill được chọn nhận ở cấp 1. Phải chọn xong mới bắt đầu đợt kế tiếp.

**Luyện Khí chỉ có bị động**: mỗi đệ tử khi được chiêu mộ có sẵn **1 trong 3 bị động Luyện Khí** của môn ở **cấp 1** (rút ngẫu nhiên trên luồng của bàn, ngay sau linh căn; Đan sư cũng rút như các môn khác). Hợp thành nâng cấp và thừa kế bị động, nên Luyện Khí cũng có thể có nhiều bị động (và cả bị động môn khác) nếu hợp đúng người.

### Kĩ năng bị động (5 cấp)

Có **29 bị động**: 12 Luyện Khí (3 mỗi môn), 12 Trúc Cơ theo môn (3 mỗi môn), 5 Trúc Cơ theo ngũ hành. **Danh mục đầy đủ, chỉ số và hiệu ứng từng cấp:** `docs/superpowers/specs/2026-12-02-passive-skills-design.md` mục 4.

- Mỗi bị động có **cấp 1–5** (hợp thành vượt cấp 5 thì giữ 5). Mỗi cấp cộng chỉ số cho **bất kỳ ai sở hữu**, kể cả đệ tử khác môn. Có 4 loại chỉ số: **công**, **máu**, **hồi máu**, **tốc đánh %** (game không có chỉ số thủ).
- **Hiệu ứng đặc biệt mở ở Lv3 và mạnh lên ở Lv5** (Lv1, 2, 4 chỉ cộng chỉ số). Bị động theo môn chỉ có hiệu ứng khi người sở hữu **cùng môn**; bị động **ngũ hành** có hiệu ứng với mọi người sở hữu.
- **Hiệu ứng theo xác suất chạy theo bộ tích lũy tất định**, không random: mỗi cơ hội cộng tỉ lệ vào bộ tích lũy, đủ 1,0 thì kích hoạt (20% = đúng mỗi 5 lần). Cùng đội hình luôn cho cùng kết quả.
- **Trần cộng dồn** để sức mạnh không phình: tổng tốc đánh +100%, bạo kích 75%, đánh thêm 60%, choáng 50%, né 50%, giảm sát thương nhận 50%, làm chậm 90%.
- Máu tối đa = (máu môn + Σ máu bị động) × hệ số tu vi (× 1,25 ở Kết Đan). Công = (công môn + Σ công bị động) × hệ số tu vi. Tốc đánh = gốc × (1 + Σ % tốc đánh, tối đa +100%). Hồi máu của Đan sư = (6 + Σ hồi máu bị động) × hệ số tu vi. **Hệ số tu vi** = 1 + 0,25 × (tu vi − 1) tới Kết Đan (tu vi 11 → ×3,5); mỗi tu vi sau Kết Đan chỉ cộng 0,025 (`Game.PTS_BONUS`, `PTS_SOFT`, `PTS_SOFT_RATE`; trước 2026-12-04 là +1,0 mỗi tu vi, không trần).
- **Hồi máu** luôn chọn người có **tỉ lệ máu thấp nhất** trước; hồi cho nhiều người thì lấy lần lượt từ thấp lên cao.

Tab **Kĩ năng** của thanh đệ tử chỉ liệt kê kĩ năng đã có: chủ động (từ Trúc Cơ), thần thông (Kết Đan) và từng bị động kèm `Lv x/5`, chỉ số cộng, trạng thái hai mốc Lv3/Lv5; bị động môn khác ghi "(bản chung, chỉ cộng chỉ số)".

### Kết Đan

- Kết Đan tăng HP tối đa hiện tại ×1,25 và mở một **thần thông**:
  - **Thể tu**, *Kim Thân Bất Diệt*: lần đầu mỗi đợt HP về 0, đệ tử còn lại 1 HP và miễn mọi sát thương trong 2 giây.
  - **Kiếm tu**, *Vạn Kiếm Quy Tông*: cứ mỗi 5 giây (lần đầu ở giây 5), gây 12 sát thương cho mọi yêu trong tầm.
  - **Lôi phù sư**, *Thiên Lôi Dẫn*: cứ mỗi 6 giây (lần đầu ở giây 3), choáng yêu gần tông môn nhất trong tầm 1,5 giây. Yêu bị choáng không di chuyển, không tấn công. Boss chỉ bị choáng 0,75 giây.
  - **Đan sư**, *Cửu Chuyển Hoàn Hồn Đan*: mỗi đợt một lần, khi một đồng môn cùng sơn môn bị hạ mà Đan sư còn sống, hồi sinh đồng môn đó tại chỗ với 50% HP tối đa ở cuối bước mô phỏng, kèm 1,5s miễn sát thương.


> Ghi chú cân bằng: Trúc Cơ cần 6 đệ tử cùng môn, Kết Đan cần 11. Với tốc độ chiêu mộ hiện tại (khoảng 6 đệ tử mỗi ván, chia 4 môn), bot chỉ lên Trúc Cơ ở khoảng 2,5% số ván — cần tăng tốc độ chiêu mộ nếu muốn cảnh giới là mục tiêu thường gặp.

## Tài nguyên phụ

- **Phế bỏ**: đưa một đệ tử trên sân về hư vô, nhận 1 linh thạch.
- **Bồi linh mạch**: tốn 2 linh thạch, hồi 2 linh mạch, tối đa 20.
- Đệ tử bị hạ trở lại sau đợt. Toàn bộ đệ tử hồi đầy HP trước trận kế tiếp.

## Chiến đấu

- Sơn môn dùng trục vị trí từ 0 đến 10 và độ sâu 0 → 2. Tông môn ở 0, đệ tử đứng tự do, yêu xuất hiện tại 10.
- **Yêu xuất hiện** rải khắp chiều sâu sân (giữa → xa → gần lần lượt). Huyết Ảnh Ma Quân xuất hiện ở giữa; 2 phân thân ở hai mép.
- **Yêu ưu tiên người đứng trước:** mỗi yêu nhắm **đệ tử đứng trước nhất** (vị trí lớn nhất mà yêu chưa đi qua) ở bất kỳ độ sâu nào, vừa đi vừa chuyển sang độ sâu của người đó rồi dừng lại đánh. Hoà vị trí thì chọn người gần yêu nhất theo độ sâu. Người đó ngã thì yêu chuyển sang người đứng trước kế tiếp. Không còn ai chặn được thì yêu đi thẳng vào tông môn.
- **Tầm theo độ sâu:** Thể tu (cận chiến) đánh yêu lệch độ sâu ≤ 0,5. Kiếm tu, Lôi phù sư đánh và Đan sư hồi máu với lệch ≤ 1,5. Kim Cương Chấn ảnh hưởng yêu lệch ≤ 1; Ngự Kiếm Phi Hành đánh mọi nơi; Thanh Mộc Đan Lô hồi đồng môn trong bán kính 2,5 quanh Đan sư. Tầm đánh tính bằng chênh lệch vị trí tuyệt đối. Đệ tử đứng yên và chọn yêu gần tông môn nhất trong tầm.
- Yêu tiến về tông môn. Khi tới vị trí của đệ tử còn sống đầu tiên, yêu dừng lại để đánh. Đệ tử đó bị hạ thì yêu đi tiếp. Mỗi yêu thường lọt qua làm mất 2 linh mạch rồi rời trận.
- Mô phỏng theo bước 0,1 giây, theo thứ tự: yêu xuất hiện, di chuyển, đánh và thần thông, hồi máu, hồi sinh, rồi kiểm tra kết thúc đợt. Một đơn vị còn sống ở đầu bước vẫn thực hiện hành động đã đến hạn trong bước đó. Nếu nhiều mục tiêu hòa điều kiện, chọn theo thứ tự tạo đơn vị.
- Chỉ số yêu:

| Yêu | HP | Tốc độ | Sát thương/giây |
|---|---|---|---|
| Yêu lang (thường) | 14 | 1,5 | 4 |
| Phong hồ (nhanh) | 10 | 2,5 | 3 |
| Thạch quy (nặng) | 30 | 0,8 | 7 |
| Huyết Ảnh Ma Quân (boss) | 110 | 0,7 | 10 |

- Trong mỗi nhóm, yêu đầu xuất hiện ở giây 0, các yêu sau cách nhau 1 giây; hai nhóm của cùng đợt chạy song song nên có thể ra cùng lúc. Riêng ma quân xuất hiện ở giây 2.
- **Huyết ảnh phân thân**: lần đầu HP của ma quân giảm còn 55 hoặc thấp hơn mà ma quân vẫn sống, sinh thêm 2 phân thân hệ Hỏa (chỉ số Phong hồ) tại cửa vào sơn môn (vị trí 10).

## Trận pháp và pháp bảo

Sau đợt 2 và 4, chọn một mục chưa sở hữu:

- **Tụ Linh Trận**: thưởng vượt đợt tăng từ 4 lên 5 linh thạch, áp dụng từ phần thưởng của đợt kế tiếp.
- **Luyện Hư Đỉnh**: Khí vận tích tụ chỉ cần 1 lần trượt thay vì 2.
- **Bát Quái La Bàn**: lần chiêu mộ trả phí đầu tiên mỗi đợt chỉ tốn 1 linh thạch.

## Ví dụ một lượt chuẩn bị

Trước đợt 3, người chơi có 6 linh thạch. Dự báo cho thấy 4 Phong hồ Hỏa và 2 Thạch quy Thổ. Họ chiêu mộ một lần với giá 2 và trúng hàng Kiếm, được một Kiếm tu linh căn Kim, rồi kéo nó thả lên Kiếm tu đang có để hợp thành: tu vi 2, lên Trúc Cơ và chọn *Nhất Kiếm Phá*. Kim bị Hỏa khắc, nên họ để Kiếm tu đứng sau ở vị trí 2, để Thể tu linh căn Thủy (khắc Hỏa) đứng ở giữa sân đỡ đòn, và giữ Lôi phù sư linh căn Mộc ở vị trí 3,5 vì Mộc khắc Thổ. Họ giữ 4 linh thạch để chiêu mộ tìm thêm đệ tử khắc yêu đợt sau.

## Phạm vi bản thử và tiêu chí kiểm tra

Bản thử gồm một tông môn, một sơn môn, sáu đợt, bốn môn phái, năm hành, ba cảnh giới và ba trận pháp/pháp bảo.

- **Màn chuẩn bị**: thanh trên hiện đợt (6 chấm tiến độ), nhãn pha CHUẨN BỊ, linh thạch, thanh linh mạch, nút Bồi linh mạch và menu ⚙. Cột trái là Tông Môn Chiêu Mộ; đệ tử chiêu mộ ra sân ngay. Cột giữa: dải yêu triều (mỗi nhóm yêu một thẻ: số lượng, hành, hành khắc chế; chọn đệ tử thì nhóm bị khắc viền xanh, nhóm khắc lại viền đỏ), sân đấu phóng theo cửa sổ, nút "Vào trận" lớn ở góc dưới phải sân, và thanh đệ tử gọn (chỉ số, 2 tab Kĩ năng / Hợp thành, Phế bỏ). Vùng xếp quân, vạch giữa sân và trục vị trí chỉ hiện khi đang kéo đệ tử.
- **Giao chiến** diễn ra trên cùng màn chơi: nhãn pha GIAO CHIẾN kèm đồng hồ, cụm tốc độ 1×/2×/4×/Bỏ qua ở góc sân, dải yêu triều đếm số yêu còn lại, thanh dưới hiện linh mạch mất, yêu lọt qua và 3 dòng diễn biến mới nhất (chú giải màu trong ⓘ). Hết đợt hiện nút "Tiếp tục" ở góc sân.
- **Kiểm tra Tông Môn Chiêu Mộ**: ba hàng trúng cùng lúc, đệ tử mới ra sân đúng chỗ trống (kể cả khi sân kín), chiêu mộ thiếu linh thạch, Khí vận tích tụ, và linh căn được rút đúng thứ tự trên luồng ngẫu nhiên của bàn.
- **Kiểm tra ngũ hành**: hệ số ×1,3 và ×0,8 theo cả hai chiều, và giảm sát thương áp sau hệ số.
- **Kiểm tra cảnh giới**: không thể lên Kết Đan khi chưa Trúc Cơ, truyền công từ đội hình đang có đệ tử ở vị trí chiến đấu, truyền công khác môn bị chặn, và chọn linh căn khi truyền công.
- **Kiểm tra thần thông**: Kim Thân Bất Diệt kích hoạt cùng bước với yêu cuối bị hạ. Cửu Chuyển Hoàn Hồn khi Đan sư bị hạ cùng bước với đồng môn thì không hồi sinh. Thiên Lôi Dẫn trên boss. Hồi sinh xử lý trước khi kiểm tra kết thúc đợt.
- **Kiểm tra kết thúc đợt**: đợt kết thúc khi yêu lọt qua nhưng tông môn còn, ma quân lọt qua, và linh mạch về 0 cùng bước với yêu cuối bị hạ. Điều kiện thua được xét trước điều kiện thắng.
- **Kiểm tra tái lập**: cùng seed và cùng chuỗi lựa chọn phải sinh cùng kết quả chiêu mộ, linh căn và trận đấu. Luồng ngẫu nhiên của Tông Môn Chiêu Mộ tách khỏi hiệu ứng hiển thị.
- **Chơi thử nhiều seed** để đo:
  - tỷ lệ thắng;
  - số đệ tử nhận ở hai đợt đầu;
  - cách dùng linh thạch: tỷ lệ chi cho chiêu mộ và bồi linh mạch; số lần hợp thành mỗi ván;
  - tỷ lệ ván đạt Kết Đan và thần thông nào được chọn;
  - tỷ lệ đòn khắc so với bị khắc, để biết người chơi có thật sự xếp đội theo hành hay không.

  Dùng các số liệu này để chỉnh trọng số, giá chiêu mộ, hệ số ngũ hành và sức mạnh từng đợt.
