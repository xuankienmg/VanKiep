# Ngã rẽ lộ trình (bản nhỏ, đợt 1–10)

Ngày: 2026-12-24. Trạng thái: **đã làm** (nhánh `feat/nga-re-lo-trinh`), chưa đo cân bằng.

Làm sau: `2026-12-24-bo-ngu-hanh-design.md`. Đặc tả này dùng dạng nhóm yêu sau khi bỏ hành: `[loài, số, pha]`.

## 1. Mục tiêu

Hiện ván nào cũng gặp cùng một chuỗi 30 đợt (`VK.WAVES`), nên một đội hình tốt dùng được mãi. Bản này cho người chơi chọn đường, biết trước yêu và thưởng, để kiểm tra một điều: **người chơi có đổi đội vì đường đã chọn không**.

Ngoài phạm vi: đợt 11–30, đường Tinh Anh, rút đường ngẫu nhiên, bản đồ nhánh, sửa yêu triều hay thưởng co giãn, loài yêu mới, tranh mới.

## 2. Luật

- Đợt 1, 2 và 10 trở đi giữ theo `VK.WAVES`.
- Thắng đợt 2: chọn đường cho **chặng 1** (đợt 3–5). Thắng đợt 5: chọn đường cho **chặng 2** (đợt 6–9).
- Trong lúc chờ chọn, mọi hành động chuẩn bị (chiêu mộ, mua, hợp thành, dùng đan, xếp chỗ) và vào trận đều bị khoá. Người chơi vẫn xem được sân và hồ sơ đệ tử.
- Chọn rồi không đổi. Thua thì đánh lại đợt đó trên cùng đường.
- Thắng đợt cuối của chặng thì nhận thưởng đường, đúng một lần, cộng thêm vào thưởng đợt bình thường.
- Sau đợt 5 có cả thưởng chặng 1 lẫn ngã rẽ chặng 2: **nhận thưởng trước, chọn đường sau**.

## 3. Các đường

Số trong bảng là số gốc, vẫn qua `VK.group_count` (hệ số đợt và yêu triều). "p1" là pha 1. Lộc = `u_minh_loc`, không nhân số lượng.

### Chặng 1

| Đường | Đợt 3 | Đợt 4 | Đợt 5 | Thưởng |
|---|---|---|---|---|
| `phong_lam` Phong Lâm | ho 5, lang 1 | ho 6, nha 2 p1 | ho 6, anh_bao 2 p1 | 1 Trúc Cơ Đan |
| `thach_coc` Thạch Cốc | quy 2, lang 1 p1 | quy 2, lang 2 p1 | quy 3, lang 1 p1 | Chọn 1 trong 2 cổ vật Phàm khí |

### Chặng 2

| Đường | Đợt 6 | Đợt 7 | Đợt 8 | Đợt 9 | Thưởng |
|---|---|---|---|---|---|
| `hac_nha_linh` Hắc Nha Lĩnh | lang 4, nha 4 p1 | ngoc_quy 1, lang 4, nha 4 p1, anh_bao 2 p1 | quy 1, ho 4, nha 4 p1, anh_bao 2 p1 | quy 1, lang 6, nha 2 p1, anh_bao 1 p1 | Chọn 1 trong 3 cổ vật Linh khí |
| `u_minh_dam` U Minh Đàm | ngoc_quy 2, lang 1 p1 | u_minh_loc 1, quy 3, lang 1 p1 | u_minh_loc 1, quy 3 | u_minh_loc 1, ngoc_quy 3 | 2 Tẩy Tủy Đan |

### Tổng máu gốc và số yêu

Yêu triều 1,0; chưa nhân `wave_scale` và `ENEMY_HP_MULT`. Mỗi ô: máu / số con.

| Đợt | Hiện tại | Đường thứ nhất | Đường thứ hai |
|---|---|---|---|
| 3 | 113 / 8 | Phong Lâm 107 / 8 | Thạch Cốc 112 / 4 |
| 4 | 148 / 10 | 141 / 12 | 144 / 6 |
| 5 | 189 / 10 | 172 / 13 | 192 / 7 |
| 6 | 176 / 13 | Hắc Nha Lĩnh 168 / 14 | U Minh Đàm 172 / 6 |
| 7 | 336 / 11 | 318 / 22 | 324 / 9 |
| 8 | 290 / 18 | 288 / 22 | 292 / 7 |
| 9 | 334 / 22 | 332 / 21 | 345 / 8 |

**Khác bản thiết kế đã duyệt:** đợt 7–9 của Hắc Nha Lĩnh thay bớt lang và nha bằng một rùa mỗi đợt. Bản cũ có 24–26 con mỗi đợt. Thua trận mất 1 linh mạch mỗi yêu còn sống (`Battle._lose`), nên bản mới giữ không quá 22 con, bằng mức cao nhất hiện có trong đợt 1–9 (đợt 9).

**Rủi ro thua không đều là có thật:** đường đông yêu trừ nhiều linh mạch hơn khi thua. Đây là một phần của lựa chọn, nên thẻ đường phải ghi rõ (mục 6), không giấu.

## 4. Thưởng

- **Cổ vật:** đúng bậc ghi trong bảng (0 = Phàm khí, 1 = Linh khí), không trùng món đang có, qua bộ lọc `_relic_ok` và `relic_useful` sẵn có, dùng luồng `relic_rng`. Kho không đủ thì bày số còn lại; hết hẳn thì trả 10 linh thạch.
- **Đan:** thêm vào túi. Viên nào không vừa túi (`bag_max()`) thì đổi thành linh thạch bằng giá gốc của viên đó.
- **Vô Đan Kiếp** (`trial("pills")`): đan không dùng được, nên toàn bộ thưởng đan đổi thành linh thạch theo giá gốc. Thẻ đường hiện thẳng số linh thạch này.
- Linh thạch đổi từ thưởng không chịu hệ số của yêu triều hay Đại Đạo.

## 5. Code

### Dữ liệu và hàm thuần
- `data/routes.json`: danh sách chặng `{from, to, routes: [{id, waves, reward}]}`. `reward` là `{"type": "pill", "item", "n"}` hoặc `{"type": "relic", "tier", "n"}`. Không ghi chữ hiển thị.
- `scripts/routes.gd`: đọc dữ liệu; tìm chặng bắt đầu / kết thúc ở một đợt; trả danh sách đợt sau khi ghép đường; tính máu và số yêu cho thẻ.

### `game.gd`
- `waves`: bản sao `VK.WAVES` của ván. Chọn đường thì thay các đợt của chặng. Hằng `VK.WAVES` không bị sửa.
- `route_offer`: id các đường đang chờ chọn, rỗng = không có. `routes_taken`: chỉ số chặng → id đường. Bảng chọn cổ vật thưởng đường dùng lại `shop.relic_offer`.
- `pick_route(id) -> bool`: sai nếu không ở pha `route_pick` hoặc id không có trong `route_offer`, nên nhấn kép không có tác dụng.
- Thứ tự pha sau khi thắng: `relic_pick` (nếu có) → `route_pick` (nếu có) → `prep`. Một hàm duy nhất quyết định pha kế; `finish_wave`, `choose_relic` và `pick_route` đều gọi nó.
- Pha `route_pick` tự khoá vào trận, chiêu mộ và mua bán vì các hàm đó đòi `phase == "prep"`. Hợp thành và tán công trong `game.gd` không tự kiểm pha, nên giao diện phải khoá chúng khi `route_pick`, kể cả lúc bảng đang thu lại (như `pick_open` đang làm).
- Phát thưởng trước khi quyết định pha kế. Quầy Đan giữ luật chung: còn đệ tử Viên Mãn thì vẫn bày đan đột phá họ cần, kể cả khi túi đã có viên vừa được thưởng.

### `shop.gd`
- Thêm hàm rút cổ vật thưởng đường theo bậc và số lượng, đặt vào `relic_offer` và tăng `offer_ver`. `roll_relic_offer` của boss giữ nguyên. Nhật ký phân biệt thưởng boss và thưởng đường.

### Nơi đọc đợt
Các chỗ sau đổi từ `VK.WAVES` sang danh sách của ván:
- `Battle._build_queue`: `g.waves`.
- `PlayUI.wave_groups`: thêm tham số danh sách đợt (mặc định `VK.WAVES`); có `battle` thì lấy `battle.g.waves`.
- `ui_dock.gd` (khung yêu, dòng "Đợt sau") và `PlayUI` chỗ dựng bảng trước trận.

`VK.boss_waves()`, `wave_road.gd` và `ui_result.gd` chỉ cần đợt boss, nên giữ nguyên. Wiki giữ bảng đợt gốc, thêm ghi chú đợt 3–9 đổi theo đường; bảng các đường trên wiki để sau.

Đợt sau nằm trong chặng chưa chọn thì dòng "Đợt sau" ghi "Ngã rẽ: chọn đường".

### Lưu ván, Admin, bot
- `RunSave.VERSION` tăng một. Lưu ở pha `route_pick` rồi mở lại thì hiện đúng bảng chọn cũ.
- Admin nhảy tới đúng đợt 3 hoặc 6 thì mở ngã rẽ; nhảy vào giữa chặng chưa chọn thì dùng `VK.WAVES` và không có thưởng đường. Nhảy đợt cũng xoá bảng chọn đang chờ.
- Bot: `Bot.ROUTE_PICK` nhận chỉ số đường cho từng chặng, mặc định `[0, 0]`, để đo riêng từng đường.

## 6. Giao diện

Bảng chọn là hai thẻ dọc giữa màn hình, cùng kiểu bảng nâng cấp khi đột phá (`mid_box`, `ui_pick._mid_card`; đổi 2026-12-25, trước là hàng thẻ trong cuộn lụa khung phải). Mỗi thẻ có:
- tên đường và một câu mô tả;
- từng đợt một dòng: ảnh yêu và số con thật (đã tính yêu triều hiện tại), tên yêu ở tooltip. Số ở các đợt sau có ghi chú "ước tính" vì yêu triều còn đổi;
- điểm nguy hiểm, ví dụ "Nhắm đệ tử ít máu", "Tuyệt kĩ hồi chậm";
- "Thua có thể mất tới N linh mạch", N là số yêu của đợt đông nhất trong chặng;
- phần thưởng.

Nút "Xem đội" thu bảng lại thành một nút "Chọn đường" để xem sân. Biểu tượng tạm dùng ảnh yêu tiêu biểu của đường. Chữ thêm vào cả `vi.po` và `en.po`.

## 7. Kiểm thử

`sim_test`:
- Chưa tới ngã rẽ thì danh sách đợt bằng `VK.WAVES`; chọn đường chỉ đổi đúng các đợt của chặng; `VK.WAVES` không bị sửa giữa hai ván.
- Chưa chọn thì không vào trận, không chiêu mộ, không mua được; id lạ và nhấn kép bị từ chối.
- Thua giữ đường và không phát thưởng; thắng đợt cuối chặng phát đúng một lần.
- Sau đợt 5: chọn cổ vật rồi mới tới ngã rẽ.
- Túi đầy, Vô Đan Kiếp và hết cổ vật đều đổi ra đúng linh thạch.
- Cùng seed và cùng đường cho cùng trận.
- Mọi đường: loài hợp lệ, có vai trò, không trùng loài + pha trong một đợt, không quá 22 con ở yêu triều 1,0.

Bộ khác: `resume_test` (lưu ở `route_pick`), `ui_test` (`wave_groups` theo ván), `stage_test` (chọn đường bằng chuột thật; thu bảng rồi thì không hợp thành, tán công hay kéo đệ tử được), `dock_test`, `elite_test`, `locale_test`, `wiki_test`. Chụp bảng chọn ở 1920×1080 và 1280×720.

## 8. Đánh giá

- Chơi thử: ghi lại người chơi có đổi vị trí, môn hoặc món mua sau khi chọn đường không, và chọn đường nào.
- Đo bằng bot cho từng đường: tỉ lệ qua đợt 10 và linh mạch còn lại. `balance.gd` chậm, **hỏi người dùng trước khi chạy**. Bot không đổi đội theo đường, nên số này chỉ so độ khó, không chứng minh game sâu hơn.
- Chỉ mở rộng ra 30 đợt khi người chơi có đổi cách chơi và không đường nào luôn được chọn.
