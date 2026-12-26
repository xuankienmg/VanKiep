# Giao diện màn chơi mới: Trận đồ sơn thủy

Ngày: 2026-12-23 · Trạng thái: đã duyệt · Mockup: `design/demo-tran-do.html` (nguồn `design/tran-do/nguon.html`, dựng bằng `design/tran-do/build.py`)

## 1. Mục tiêu

1. Sân đấu phủ hết bề ngang màn hình. Bàn chiêu mộ, Phường Thị và túi không còn chiếm cột cố định bên trái sân.
2. Đội 10 đệ tử hiện đủ cùng lúc, không phải cuộn.
3. Dùng đan theo thứ tự tự nhiên: chọn đan, rồi chọn đệ tử. Không mất đan khi chọn nhầm.
4. Một bộ hình thống nhất: núi thanh lục, lụa, nét đồng, son chỉ dành cho nút chính.

**Không đổi luật.** `game.gd`, `battle.gd`, `shop.gd`, `actives.gd`, `passives.gd` giữ nguyên hành vi; bản lưu ván giữ nguyên `VERSION`.

Ngoài phạm vi: màn chính, cây kĩ năng, màn kết quả, bảng Admin (chỉ sửa chỗ gọi tới control đã đổi), hình hiệu ứng trong trận, cân bằng.

## 2. Bố cục (1440×810)

Đệ tử chỉ đứng ở `pos` 0,5–5, tức x ≤ 728 khi sân phóng 1,6. Nửa phải trống lúc chuẩn bị nên dùng làm **khung phải**; vào trận thì khung trượt ra và yêu chạy vào.

| Vùng | Vị trí (x, y, rộng, cao) | Nội dung |
|---|---|---|
| Sân | 0, 0, 1440, 608 | `battle_view` phóng 1,6; phía dưới bị dải núi che một phần |
| Trên trái | 24, 13 | ấn kiếm, logo, linh mạch, linh thạch |
| Cổ vật | 24, 64 | tối đa 6 ô 44×46, thêm nút "+N" |
| Lộ trình | 480, 13, 520, 66 | "Đợt 7", 30 mốc, huy chương boss 10/20/30, "Còn 3 đợt tới Lang Vương" |
| Trên phải | cách mép 22, 13 | nút Thống kê, nút cài đặt (42×42) |
| Khung phải | 740, 92, 684, 524 | nội dung 596 bên trái, 3 phướn 80 bên phải |
| Dock | 0, 614, 1440, 196 | người đang chọn (496), đội (690), yêu và Vào trận (200) |
| Dải núi | 0, 564, 1440, 246 | nền của dock, viền núi nét vàng, không nhận chuột |

Không có dải viền trang trí ở mép trên và mép dưới màn hình.

**Tỉ lệ màn khác 16:9** (`stretch/aspect = expand`):
- Hệ số phóng sân là `bề rộng / 900`, không chặn theo chiều cao.
- Đáy sân neo ở `chiều cao − 202`. Màn rộng hơn 16:9 thì cắt phần trời phía trên; màn cao hơn thì phần dư phía trên tô `INK` nối liền dải tối của trời.
- Lộ trình neo giữa. Khung phải neo mép phải và neo theo đáy (đáy khung ở `chiều cao − 194`). Cụm trên phải và khung yêu neo mép phải. Cụm trên trái và người đang chọn neo mép trái. Thẻ đội giãn theo phần giữa.

Hàm thuần `PlayUI.field_fit(size) -> {k, pos}` thay phép tính trong `_fit_field`, có bài kiểm thử cho 1440×810, 1890×810 và 1440×1080: khung phải không đè vùng xếp quân, chân hàng gần nhất nằm trên dock.

## 3. Hình ảnh

### 3.1 Màu và chữ

| Tên | Mã | Dùng cho |
|---|---|---|
| `INK` | `#0f2322` | nền tối, chữ trên lụa |
| `JADE` | `#1b3d39` | mặt thẻ, nút phụ |
| `MALACHITE` | `#4fa287` | núi, trạng thái dùng được |
| `SILK` / `SILK2` | `#e3e8d5` / `#c9d4bf` | cuộn lụa, chữ sáng / chữ phụ |
| `SON` | `#bf3a2b` | chỉ nút chính (Chiêu mộ, Vào trận) và chấm báo |
| `DONG` | `#dfb863` | điểm nhấn, đang chọn; nét khung `#a9843f`–`#c79d50` |

- Chữ: Alegreya cho tiêu đề và số lớn, Alegreya Sans cho phần còn lại, Charm cho logo. Cỡ nhỏ nhất 14.
- Màu hành lấy từ `VK.EL_COLOR`, màu phẩm từ `VK.QUALITY` và `VK.RELIC_TIER` (đủ 5 phẩm, gồm Hỗn Độn). Trên nền lụa, màu phẩm được làm đậm bằng một hàm chung để đủ tương phản.

### 3.2 Asset

Dùng lại: ảnh nền `ink.png`, `cloud_l/r`, `deco_bamboo`, `deco_mountains`, `header_line`, `seal_sword`, các icon, tranh đan, cổ vật, tuyệt kĩ, bị động và hoa văn vòng Bát Quái.

Vẽ mới, xuất từ khối `VE` của mockup bằng `tools/export_ui_skin.mjs` ra `godot/assets/ui/tran_do/*.svg`:

`khung` (khung đồng 9 mảnh), `vien_gam` (viền gấm 9 mảnh), `may_chim` (mây lặp), `vach_ngan`, `o_tui`, `phuon`, `phuon_sang`, `tua`, `truc_cuon`, `vong_khac`, `tran_do`, `nui_dock`.

Nếu Godot nhập một SVG sai hình so với mockup thì xuất tấm đó ra PNG gấp đôi cỡ. Mọi tấm ghi vào `godot/assets/MANIFEST.md`. Thiếu file thì dùng `StyleBoxFlat` cùng màu, theo cách `skin()` đang làm.

Trận đồ bát quái in mờ dưới chân đội do `battle_view` vẽ ngay sau nền, độ đục 0,5 lúc chuẩn bị và 0,2 lúc giao chiến. Nó chỉ là một ảnh, không shader.

## 4. Chuẩn bị

### 4.1 Khung phải và ba phướn

Ba phướn: **Chiêu mộ**, **Phường Thị**, **Túi trữ vật (N)**. N là số đan trong túi. Phướn có chấm đỏ khi:
- Phường Thị: có đan đột phá đang cần, hoặc Thương Nhân đang ghé mà chưa xem.
- Túi trữ vật: có đan đột phá dùng được ngay.

Người đứng ở `pos` 5 chạm mép trái cuộn lụa khoảng 35 px: trục cuộn không nhận chuột để vẫn bấm và kéo được người đó.

Khung phải có hai chế độ:
- **Tự do**: ba mục trên, thêm Thống kê và Hồ sơ đệ tử, mở và đóng tuỳ ý.
- **Bắt buộc**: người chơi phải chọn xong mới đi tiếp (§6). Ba phướn ẩn, nút Vào trận khoá và ghi lý do. Trên sân vẫn xem và đổi chỗ đệ tử được.

### 4.2 Chiêu mộ

Vòng Bát Quái giữ nguyên `bat_quai_dial.gd` và hoạt cảnh, phóng lên cỡ 490 và thêm vòng khắc, mây. Hàng dưới có nút đỏ "Chiêu mộ 15" và nút Cải vận; Cải Mệnh hiện cạnh đó khi có Thiên Cơ.

Các nút phụ nằm ở bốn góc ngoài vòng, chỉ hiện khi đã mở nút cây tương ứng:

| Góc | Nội dung |
|---|---|
| Trên trái | nút "!" (tỉ lệ chiêu mộ) và Tiên Tri |
| Trên phải | tốc độ quay ×1/×3 |
| Dưới trái | Hoán Cung |
| Dưới phải | Chủ Môn |

Thanh linh khí nằm ở mép dưới nút Chiêu mộ như hiện nay. Đang quay thì khoá phướn, nút trong khung và Vào trận.

### 4.3 Phường Thị

Cuộn lụa, mỗi món một hàng 97 px: tranh, tên, mô tả, nút giá. Nút làm mới ở góc trên phải. Quá 4 món thì cuộn.

- Nút giá bị khoá luôn có lý do: "Thiếu 3 linh thạch", "Túi đầy đan", "Đã mua".
- **Thương Nhân Thần Bí**: đợt có thương nhân thì đầu cuộn lụa có hai mục "Quầy Đan" và "Thương Nhân". Lần đầu tới đợt đó, khung tự mở mục Thương Nhân. "Bỏ qua" chuyển sang mục Chiêu mộ; mở lại lúc nào cũng được trong đợt. Nút ghim của Ký Gửi nằm cạnh giá. Đợt không có thương nhân thì ghi đợt sẽ ghé.
- Mua cổ vật giữ hoạt cảnh bay về thanh cổ vật.

### 4.4 Túi trữ vật

Lưới 7 cột, 3 hàng nhìn thấy, nhiều hơn thì cuộn. Lọc: Tất cả, Đan, Bùa, Cổ vật, kèm số lượng. Chi tiết món đang chọn nằm dưới lưới.

- **Đan**: gộp ô theo loại, ghi số lượng. Mục lọc ghi số chỗ thật, ví dụ "Đan 2/3". Giới hạn này đã có trong luật (`Shop.bag_max()`: 3, cây cộng thêm). Mockup chưa thể hiện, bản Godot phải ghi.
- **Bùa và đan đang có tác dụng**: đọc từ `shop.active`, ghi thời hạn còn lại, không có nút Dùng.
- **Cổ vật**: viền màu phẩm, chi tiết dùng `PlayUI.relic_tip` (gồm cộng hưởng). Không giới hạn số lượng.
- Có Đan Thương thì thêm nút Bán.
- Túi trống ghi: "Túi chưa có gì. Mua đan ở Phường Thị." kèm nút mở Phường Thị.

### 4.5 Dock

**Người đang chọn**: chân dung trong cửa tròn, tên, hành, phẩm chất, cảnh giới, các viên ngọc tu vi của cảnh giới đó (5 viên; 6 khi `Game.unit_threshold` được cộng 1), Máu / Công / Tầm, tuyệt kĩ (biểu tượng, tên, hồi chiêu, mô tả) và hàng kĩ năng khác (xem dưới). Nút "Hồ sơ" mở phần đầy đủ (§4.6). Chưa chọn ai thì hiện lời hướng dẫn theo tình huống như `ui.guide.*` hiện nay.

**Hàng bị động và thần thông** (rộng 282, đủ cho mức tối đa trong luật: 1 thần thông + `Game.MAX_PASSIVES` = 5 bị động):
- Chỉ có 1 bị động và chưa có thần thông: biểu tượng kèm tên và mô tả một dòng.
- Từ 2 kĩ năng trở lên: một hàng biểu tượng tròn 42 px. Thần thông đứng đầu, viền vàng sáng; rồi bị động cùng môn và ngũ hành, viền đồng; rồi bị động kế thừa từ môn khác, viền xám (`Passives.stat_active` sai). Chỗ còn trống vẽ vòng nét đứt để thấy còn học được mấy cái.
- Rê chuột vào biểu tượng: tên, loại hoặc môn kế thừa, mô tả ở bậc hiện tại (`Passives.tooltip`). Bấm vào: mở Hồ sơ tại đúng kĩ năng đó.
- `MAX_PASSIVES` bị tăng quá 5 thì biểu tượng thu nhỏ cho vừa một hàng, không nhỏ hơn 30 px.
- Thẻ đội không in biểu tượng bị động (thẻ của đội 10 người quá hẹp); tooltip của thẻ liệt kê đủ.

**Thẻ đội**: 1–7 người một hàng; từ 8 người hai hàng × 5; quá 10 người (chưa xử lý vượt giới hạn) thì cuộn ngang. Bấm thẻ là chọn người đó. Thẻ có nhãn "Đột phá" khi đủ điều kiện, nhãn "Dư" khi vượt giới hạn, viền sáng khi hợp thành được với người đang chọn.

**Yêu đợt này**: tối đa 3 nhóm (đúng số nhóm lớn nhất trong `VK.WAVES`), mỗi hàng có hình, số lượng, tên, hành. Đang chọn đệ tử thì nhóm bị khắc có vạch xanh, nhóm khắc lại có vạch đỏ. Yêu triều khác ×1 thì ghi cạnh tiêu đề. Đợt sau xem trong tooltip của lộ trình.

**Nút Vào trận** đổi chữ theo việc còn thiếu, xét theo thứ tự:

| Tình huống | Chữ | Bấm được |
|---|---|---|
| Còn thẻ hoặc cổ vật phải chọn | Chọn thẻ trước | không |
| Vượt giới hạn | Dư 2 đệ tử | không; hiện nút phụ "Tự sắp xếp", tooltip ghi rõ ai hợp, ai bị tán |
| Đang quay | Đang chiêu mộ | không |
| Còn lại | Vào trận | có |

Nút Tự sắp xếp là nút riêng, không thay chỗ Vào trận, để không ai bấm nhầm mà mất đệ tử.

### 4.6 Hồ sơ đệ tử và Thống kê

**Hồ sơ đệ tử**: cuộn lụa trong khung phải, thay phần chi tiết của panel Nhân vật cũ. Gồm chỉ số và bậc bẩm sinh, tuyệt kĩ, buff thẻ, thần thông, toàn bộ bị động (mỗi cái một hàng có tên, nguồn và mô tả đủ, không cắt chữ, dài thì cuộn; tiêu đề ghi "Bị động 4/5"), và các hành động: Phế bỏ (ghi số linh thạch nhận lại), Truyền Công, Tẩy Linh Căn, Tiến hoá, Truyền nhân. Ô chọn trận hình của cây cũng đặt ở đầu cuộn này.

**Thống kê**: cuộn lụa, Đợt này / Cả ván, giữ cách tính hiện có. Trong trận, mở Thống kê hoặc Hồ sơ (bấm thẻ) thì cuộn lụa hiện đè nửa phải sân, chỉ đọc, bấm lại hoặc Esc để đóng.

## 5. Dùng đan

### 5.1 Luồng

1. Chọn đan trong túi, bấm **Chọn người**.
2. Đệ tử dùng được sáng lên cả trên sân lẫn thẻ đội. Người khác mờ đi, kèm lý do.
3. Rê chuột (hoặc focus) để xem trước thay đổi.
4. Bấm vào người dùng được là dùng ngay, không hộp xác nhận.

Đan cho cả đội hoặc tông môn không cần chọn người: nút ghi **Dùng** và có tác dụng ngay.

- Bấm người không dùng được: không mất đan, vẫn ở bước chọn.
- Esc hoặc Hủy: giữ đan, về túi. Đổi mục cũng hủy.
- Sau khi dùng, còn viên cùng loại và còn người dùng được thì ở lại bước chọn; hết thì về túi.
- Không ai dùng được: khoá nút, ghi lý do.
- Mua đan đột phá mà có người dùng được: vào thẳng bước chọn người.
- Bấm nhãn "Đột phá" trên thẻ hoặc trên sân: đã có đan thì vào bước chọn người và xem trước người đó; chưa có đan thì mở Phường Thị, đánh dấu đan cần mua.
- Trong bước chọn người, tắt kéo-thả đệ tử.

### 5.2 Lý do không dùng được

| Đan | Tình huống | Chữ |
|---|---|---|
| Đột phá | chưa đủ tu vi | Còn 2 tu vi |
| Đột phá | đã qua cảnh giới đó | Đã Trúc Cơ |
| Đột phá | cảnh giới còn thấp hơn | Chưa Trúc Cơ |
| Tu vi | đang Viên Mãn | Đang Viên Mãn |
| Hồi linh mạch | linh mạch đầy, hoặc bị đường tu chặn | dùng câu `ui.bag.block_*` hiện có |

Quyền dùng đan luôn do `Shop.pill_fits` và `pill_blocked` quyết định; giao diện chỉ dịch kết quả thành chữ. Thử thách cấm đan giữ nút đột phá miễn phí ở phần Người đang chọn.

### 5.3 Trạng thái

`aim_pill` (id đan, rỗng = không chọn) là biến giao diện, không lưu vào ván. Giữ id thay vì chỉ số vì túi đổi thứ tự sau mỗi lần dùng. Hàm thuần `PlayUI.pill_targets(G, bag_idx) -> [{uid, ok, reason}]` là nguồn chung cho sân, thẻ và cuộn lụa.

`_use_pill(bi)` hiện dùng cho `G.sel`; đổi thành `_use_pill(bi, uid)`, gọi `G.shop.use_pill(G, bi, uid)` như cũ.

## 6. Các lựa chọn bắt buộc

**Đổi theo yêu cầu 2026-12-23:** bảng nâng cấp khi đột phá (tuyệt kĩ, thay buff, công pháp, thần thông) giữ 3 thẻ dọc ở giữa màn. Cổ vật, Cơ Duyên và giữ/thay bị động nằm trong cuộn lụa bên phải, để vẫn nhìn thấy đội khi chọn. Thứ tự ưu tiên của `_render_overlay` giữ nguyên.

| Bảng | Trình bày |
|---|---|
| Cổ vật sau boss | 3–4 hàng, tranh + phẩm + mô tả |
| Kỳ ngộ | 2 thẻ có tranh tuyệt kĩ |
| Đột phá, lượt tuyệt kĩ | "Lượt 1/2", 3 thẻ có tranh; ghi buff đang dùng |
| Thay buff khi đủ 2 | hai buff cũ để chọn, nút Quay lại |
| Đột phá, lượt công pháp | "Lượt 2/2", 3 thẻ; nút Tái Ngộ khi còn lượt |
| Thần thông Kết Đan | 3 thẻ có tranh |
| Giữ hoặc thay bị động | tối đa 5 hàng gọn, nút "Giữ như cũ" ở dưới |

- Thẻ trong cuộn lụa là hàng ngang 120 px (tranh trái, chữ phải); có 4 thẻ trở lên thì 100 px, dài hơn thì cuộn. Mô tả không được cắt mất chữ: bài kiểm thử dựng thẻ có mô tả dài nhất và so chiều cao.
- Giữ `Game.choice_ver` và khoá nhấn kép.
- Lớp phủ giữa màn dùng cho bảng nâng cấp, chặn thao tác khi diễn cảnh đột phá, và hộp thoại bỏ ván.

## 7. Giao chiến

- Khung phải trượt sang phải và mờ đi trong 0,55 s.
- Thẻ đội giãn từ x = 24, rộng 1178, một hàng kể cả 10 người. Mỗi thẻ: chân dung, tên, thanh máu, thanh hồi tuyệt kĩ, sát thương đợt này. Người gục thì thẻ xám.
- Cập nhật tại chỗ theo nhịp `_tick_roster`, không dựng lại thẻ (dựng lại sẽ mất tooltip).
- Khung yêu thành "Yêu còn lại" với số còn / tổng, nút 1× 2× 4× và "Bỏ qua trận".
- Hết đợt: kết quả và linh thạch nhận được hiện ở khung yêu trong 2 giây như hiện nay, rồi khung phải trượt vào, mở lại mục trước trận.

## 8. Mã nguồn

`ui_play.gd` đã 2544 dòng. Tách theo vùng, giữ cách kế thừa đang có:

`… ui_board → ui_stage → ui_pick → ui_dock → ui_play → ui_admin → main`

| File | Việc |
|---|---|
| `scripts/ui/skin.gd` (mới) | màu, StyleBox, nạp asset `tran_do`; chỉ hàm static |
| `scripts/ui/ui_stage.gd` (mới) | khung phải: phướn, chiêu mộ, Phường Thị, túi, bước chọn người, thẻ bắt buộc, hồ sơ, thống kê |
| `scripts/ui/ui_dock.gd` (mới) | người đang chọn, thẻ đội, khung yêu, nút Vào trận |
| `ui_play.gd` | dựng khung chung, phần trên màn, vòng đời ván và trận |
| `ui_result.gd` | cảnh đột phá, tranh và số liệu kĩ năng, thẻ dọc `_preview_card` |
| `scripts/ui/ui_pick.gd` (mới) | bước chọn người dùng đan; bảng nâng cấp giữa màn (`mid_box`); bảng trong cuộn lụa (`modal_box`) |
| `battle_view.gd` | trận đồ dưới chân; `aim` (người sáng, người mờ, lý do); chặn kéo khi đang chọn |
| `play_ui.gd` | `field_fit`, `pill_targets`, `go_state` (chữ và trạng thái nút Vào trận) |

Giữ tên các biến mà test và Admin đang dùng: `p_relics`, `relic_nodes`, `roster_row`, `bview`, `cells`, `strip_t`, `dock_tab`, `_set_dock_tab`. Khoá mục: `recruit`, `shop`, `bag`, `stats`, `char`; `DOCK_TABS` và mục `roster` bị bỏ, các test gọi `_set_dock_tab("roster")` sửa theo.

Bản đang làm dở trong cây làm việc (lưu ván, tooltip không mất, chỉ số bẩm sinh…) là nền để xây lên, không hoàn tác phần nào.

**Chữ**: chữ mới thêm khoá trong `locale/vi.po`; "Túi đan" ở giao diện, cây kĩ năng và wiki đổi thành "Túi trữ vật", trừ câu nói riêng về số chỗ chứa đan. Khoá không còn dùng thì xoá.

## 9. Các giai đoạn

Sau mỗi giai đoạn game vẫn chơi được trọn ván.

1. **Khung và hình**: xuất asset, `skin.gd`, sân phủ hết bề ngang, phần trên màn, dải núi. Nội dung dock cũ tạm đặt vào chỗ mới.
2. **Khung phải**: chiêu mộ, Phường Thị, Thương Nhân, Túi trữ vật.
3. **Dock**: người đang chọn, thẻ đội 1–10+, khung yêu, nút Vào trận, thẻ khi giao chiến.
4. **Dùng đan và lựa chọn bắt buộc**: §5 và §6.
5. **Phần còn lại**: hồ sơ, thống kê, dọn mã cũ, cập nhật `CLAUDE.md`, `MANIFEST.md`, `wiki/cach-choi.md`.

## 10. Kiểm thử

- `ui_test`: `field_fit` ba tỉ lệ màn; `pill_targets` cho từng dòng của bảng §5.2; `go_state` cho từng dòng của bảng §4.5.
- Test mới `aim_test`: dựng `main` headless, đi hết luồng đan: bấm người không hợp lệ không mất đan, Hủy giữ đan, dùng đúng người, mua xong vào bước chọn, còn thẻ thì không vào trận được, chọn đủ hai lượt thì vào được.
- `hover_test`, `resume_test`, `locale_test`, `wiki_test`, `audio_test`, `--check-only` cho mọi file đã sửa. `sim_test`, `passive_test`, `active_test` chạy ở cuối để chắc luật không đổi.
- `ui_shot.gd` chụp thêm: đội 1, 5, 7, 8, 10 và 12 người; từng mục; bước chọn người; từng bảng ở §6; giao chiến 10 người; ba tỉ lệ màn. So bằng mắt với mockup.
- Không chạy `balance.gd` vì không đổi luật.
