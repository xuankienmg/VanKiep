# Cây Truyền Thừa v3 — mở rộng ~80 nút theo loại kĩ năng

Ngày: 2026-12-04 · Trạng thái: chờ duyệt · Thay thế phần "Cấu trúc cây" của `cay-ky-nang-dac-ta.md` (cây v2: 21 nút, 5 nhánh ngũ hành).

## Mục tiêu

- Cây từ 21 → **79 nút mua được** + **9 nút "Sắp có"**, chia **7 nhánh theo loại kĩ năng**: Gieo Quẻ, Phường Thị, Chỉ số, Bị động, Nhân vật, Tài nguyên & sống còn, Độ khó.
- Khoảng một nửa nút mới là **nút lựa chọn (◇)**: mở thêm cách chơi (thao tác mới, bị động mới) chứ không cộng sức mạnh thẳng. Nút cộng số có trần.
- Tổng giá ≈ 386 Đạo Vận → mở hết sau ~20 ván (một ván nhận ~10–25). Không đổi luật nhận Đạo Vận (trừ 2 nút Đạo Vận trong cây).
- Đây là **đợt 1**. Đợt 2 (spec riêng): môn phái mới. Việc sau: mở món Phường Thị, Kiếp Nạn — xem mục cuối.

Ngoài phạm vi: thay đổi sức yêu, luật Đạo Vận, môn phái mới, cơ chế mở món hàng, chế độ độ khó.

## 1. Dữ liệu `data/skill_tree.json` (version 3)

### Nhánh

Gốc `goc` (Nhập Môn) ở tâm. 7 nhánh chia đều vòng tròn, bắt đầu từ −90° (đỉnh), theo chiều kim đồng hồ, mỗi nhánh 360/7 ≈ 51,43°:

| # | id | Tên | Nội dung | Góc | Tiền tố id mới |
|---|---|---|---|---|---|
| 0 | `thien_co` | Thiên Cơ | Gieo quẻ | −90° | `tc.` |
| 1 | `phuong_thi` | Phường Thị | Hàng hoá, túi đan | −38,6° | `pt.` |
| 2 | `can_cot` | Căn Cốt | Chỉ số theo môn | 12,9° | `cc.` |
| 3 | `cong_phap` | Công Pháp | Bị động, tương khắc | 64,3° | `cp.` |
| 4 | `tong_mon` | Tông Môn | Đệ tử khởi đầu, nhân vật | 115,7° | `tm.` |
| 5 | `ho_son` | Hộ Sơn | Linh thạch, linh mạch, sống còn | 167,1° | `hs.` |
| 6 | `kiep_nan` | Kiếp Nạn | Độ khó (Sắp có) | 218,6° | `kn.` |

Màu nhánh chọn khi làm (giữ bảng màu hiện có cho 5 nhánh có nút cũ nhiều nhất; Kiếp Nạn màu xám tím).

### Nút

Trường mới / đổi so với v2:

- `region`: id nhánh mới (bảng trên). **Id 21 nút cũ giữ nguyên** (vd. `kim.tu_bao` nằm ở nhánh `ho_son`) → `user://profile.json` cũ đọc bình thường, nút đã mua vẫn còn. Không có bước chuyển đổi.
- `ring` (số thực ≥ 1) và `lane` (số thực, 0 = trục giữa nhánh): vị trí tự tính (mục 4). `pos` bỏ khỏi JSON; nếu có thì ghi đè vị trí tự tính.
- `coming_soon: true`: nút hiện trong cây nhưng không mua được (xem mục 2).
- `requires` giữ dạng `{"any": [...]}` / `{"all": [...]}`. Một số nút cũ đổi yêu cầu (vì đổi nhánh); nút đã sở hữu không bị ảnh hưởng.
- `caps` mở rộng (mục 3).

## 2. Meta & nút "Sắp có"

- `meta.gd` chỉ còn: Đạo Vận, mở nút, Tẩy Tủy, lưu/đọc hồ sơ. Phần gộp hiệu ứng và dòng tóm tắt chuyển sang **`scripts/tree_effects.gd`** (hàm static thuần): `mods(tree, owned) -> Dictionary`, `summary(tree, owned) -> Array`. `Meta.mods()` / `Meta.summary()` giữ chữ ký, gọi sang đó.
- Nút `coming_soon`: `can_unlock` = false, `state` = `"soon"`; không vào `mods()`, `spent()`, tổng giá. Id `coming_soon` trong hồ sơ cũ (không thể có, nhưng phòng) bị bỏ khi đọc.

## 3. Kiểu hiệu ứng → khoá `mods`

Kiểu cũ giữ nguyên: `start.resource`, `cap.resource`, `board.weight`, `board.cost`, `start.item`, `merge.bonus`, `start.unit`, `start.relic`, `element.mult`, `rule.flag` (các cờ cũ).

**Đổi:** `sect.stat` thành tổng quát. `{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}` cộng vào `mods.sect_stats[sect][stat]`. Các khoá phẳng cũ `the_hp`, `kiem_dmg`, `dan_heal`, `loi_slow` bị thay; `game.gd` (`u_max_hp`, `u_dmg`, `u_heal`, `u_aspd`, `u_range`) và `battle.gd` (làm chậm Lôi phù, giảm sát thương nhận) đọc `sect_stats`. Stat hợp lệ: `hp`, `atk`, `aspd_pct`, `range`, `heal`, `slow`, `dr`.

**Mới:**

| Kiểu | Tham số | Khoá `mods` (mặc định) | Nơi đọc |
|---|---|---|---|
| `stat.all` | `stat` (`hp`, `hp_pct`, `atk_pct`), `add` | `all_stats{}` | `game.gd` chỉ số đệ tử |
| `board.tam_tai` | `add` | `tam_tai_add` (0) | `_resolve` |
| `board.miss_refund` | `add` | `miss_refund` (0) | `spin` khi trượt |
| `board.respin` | `add` | `respin_add` (0) | `can_respin` (lượt/đợt = 1 + add) |
| `board.qi_need` | `add` (âm) | `qi_need_add` (0) | `qi_need` (tối thiểu 1) |
| `board.max_combo` | `add` | `max_combo_add` (0) | `_resolve` |
| `shop.refresh_base` | `add` | `refresh_base_add` (0) | `shop.refresh_cost` (tối thiểu 1) |
| `shop.bag` | `add` | `bag_add` (0) | `shop` sức chứa túi đan |
| `shop.slots` | `add` | `slots_add` (0) | `shop._roll` |
| `shop.rarity` | `rarity`, `add` | `rarity_add{}` | `shop._roll` trọng số |
| `shop.first_buy_discount` | `add` | `first_buy_discount` (0) | `shop` giá món đầu mỗi đợt (tối thiểu 1) |
| `econ.wave_reward` | `add` | `wave_reward_add` (0) | `wave_reward` |
| `econ.interest` | `per`, `max` | `interest` ({}) | `finish_wave` |
| `econ.loss_streak` | `add` | `loss_streak_add` (0) | `loss_streak_bonus` (cộng mỗi mức ≥ 1) |
| `econ.boss_veins` | `add` | `boss_veins` (0) | `finish_wave` sau đợt boss thắng |
| `start.unit_pts` | `add` | `start_unit_pts` (0) | `_init` đệ tử khởi đầu |
| `discard.per_pts` | `add` | `discard_add` (0) | `discard_value` |
| `passive.unlock` | `passive` | `passives_unlocked[]` | `VK.pool`, `Passives.offer` |
| `truc_co.offer` | `add` | `offer_add` (0) | `Passives.offer` |
| `meta.dao_van` | `per_run` hoặc `per_ket_dan` | `dao_van_per_run`, `dao_van_per_ket_dan` (0) | `finish_wave` (breakdown Đạo Vận) |

**Cờ mới** (`rule.flag`): `respin_row`, `favored_sect`, `preview_col`, `hold_col`, `first_refresh_free`, `shop_hold`, `sell_pill`, `shop_unit_khac`, `boss_free_rare`, `choose_starter_sect`, `change_element`, `truyen_cong`, `offer_reroll`, `cross_merge_two`, `leak_block_every` (kèm `waves`).

**`caps`** (gộp xong mới áp): `board.weight.tap_min` −6, `board.respin.max` 2, `element.mult.ally.khac` 1,6 (giữ), `board.cost.discount_pct` 50 (giữ).

`Shop.new(seed)` thành `Shop.new(seed, mods)` để đọc khoá `shop.*` (Game truyền vào).

## 4. Vị trí tự tính (tree_view)

Trong toạ độ dữ liệu (tâm `layout.center` = [440, 340]):

- Bán kính: `R(ring) = 115 + (ring − 1) × 90`.
- Góc: `region.angle + lane × 72 / R(ring)` (radian), tức hai lane liền nhau cách ~72 px theo cung.
- Ring 1 chứa 1 nút/nhánh; ring 2 tối đa 2 lane (±0,6, để không chạm nhánh kề); ring ≥ 3 tối đa 4 lane (±1,5); ring ≥ 4 tối đa 5 lane (±2). Nhánh kề nhau dùng lane ±1,5 thì so le nửa vòng (Căn Cốt vòng nguyên, Công Pháp vòng x,5) để không đè nhau.
- Hàm thuần `layout_pos(region_angle, ring, lane) -> Vector2` đặt trong `tree_view.gd` (static) để `ui_test.gd` gọi.
- Phóng nhỏ tối thiểu 0,5 → 0,35; `reset_view()` chọn zoom vừa khung để thấy cả cây.
- Nút `soon`: vẽ mờ 40%, nhãn "Sắp có", cạnh nối nét đứt; bấm vào vẫn mở bảng mô tả (nút mua bị vô hiệu).

## 5. Danh sách nút

Cột: id · tên · tầng · giá · ring/lane · yêu cầu · hiệu ứng. ◇ = nút lựa chọn. *(cũ)* = nút v2, hiệu ứng không đổi.

### Thiên Cơ — Gieo Quẻ (12 nút, 67 Đạo Vận)

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `kim.thien_co` *(cũ)* | Thiên Cơ | tiểu | 4 | 1 / 0 | goc | Tạp khí −3 |
| `tc.tam_tai` | Tam Tài Linh Ứng | tiểu | 3 | 2 / −0,6 | kim.thien_co | Tam Tài +3 linh thạch |
| `tc.tap_hoan` | Hoàn Khí | tiểu | 3 | 2 / 0,6 | kim.thien_co | Khai quẻ trượt hoàn 2 linh thạch |
| `tc.xoay_them` | Tái Chuyển | trung | 5 | 3 / −1 | tc.tam_tai | +1 lượt xoay vòng Bát Quái mỗi đợt |
| `kim.dai_dien` *(cũ)* | Đại Diễn | trung | 6 | 3 / 0 | any: tc.tam_tai, tc.tap_hoan | Khai quẻ trả phí đầu mỗi đợt −20% |
| `tc.khi_van` | Khí Vận Hanh Thông | trung | 5 | 3 / 1 | tc.tap_hoan | Khí vận cần ít hơn 1 lần trượt (tối thiểu 1) |
| `tc.xoay_hang` ◇ | Hoành Chuyển | trung | 5 | 4 / −1 | tc.xoay_them | Xoay vòng được cả hai chiều (thêm chiều ngược kim đồng hồ) |
| `tc.thien_co_2` | Thiên Cơ II | trung | 5 | 4 / 0 | kim.dai_dien | Tạp khí thêm −3 (trần −6) |
| `tc.xem_truoc` ◇ | Tiên Tri | trung | 5 | 4 / 1 | tc.khi_van | Thấy trước trung cung của lần chiêu mộ kế |
| `tc.chu_mon` ◇ | Chủ Môn | trung | 8 | 5 / −1 | any: tc.xoay_hang, tc.thien_co_2 | Mỗi đợt chọn 1 môn ưu tiên: trọng số môn đó +30% |
| `tc.combo` | Liên Hoàn | trung | 8 | 5 / 1 | any: tc.thien_co_2, tc.xem_truoc | Combo tối đa 2 → 3 lần rơi |
| `tc.giu_cot` ◇ | Định Quẻ | đại | 10 | 6 / 0 | all: tc.chu_mon, tc.combo | Giữ nguyên trung cung khi chiêu mộ (giá lần đó +5) |

### Phường Thị (12 nút + 3 Sắp có, 63 Đạo Vận)

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `pt.lam_moi_re` | Thương Lộ | tiểu | 3 | 1 / 0 | goc | Giá làm mới 3 → 2 |
| `pt.tui_dan` | Càn Khôn Đại | tiểu | 3 | 2 / −0,6 | pt.lam_moi_re | Túi đan 3 → 4 |
| `pt.ban_dan` ◇ | Đan Thương | tiểu | 3 | 2 / 0,6 | pt.lam_moi_re | Bán đan trong túi lấy 50% giá (làm tròn xuống) |
| `moc.song_tu` *(cũ)* | Song Tu | trung | 6 | 3 / −1 | pt.tui_dan | Túi đan có sẵn 1 Tẩy Tủy Đan |
| `pt.lam_moi_free` | Tân Hoá | trung | 5 | 3 / 0 | any: pt.tui_dan, pt.ban_dan | Lần làm mới đầu mỗi đợt miễn phí |
| `pt.khach_quen` | Khách Quen | trung | 5 | 3 / 1 | pt.ban_dan | Món mua đầu tiên mỗi đợt −2 linh thạch (tối thiểu 1) |
| `pt.giu_hang` ◇ | Ký Gửi | trung | 5 | 4 / −1 | moc.song_tu | Giữ 1 món chưa mua sang đợt sau |
| `pt.hang_hiem` | Bảo Các | trung | 5 | 4 / 0 | pt.lam_moi_free | Trọng số hàng hiếm 1 → 2 |
| `pt.thuong_hoi` | Thương Hội | trung | 5 | 4 / 1 | pt.khach_quen | Thưởng đợt +2 |
| `pt.o_hang` | Đại Thị | trung | 8 | 5 / −1 | any: pt.giu_hang, pt.hang_hiem | 4 → 5 ô hàng |
| `pt.de_tu_khac` | Tuyển Tú | trung | 5 | 5 / 1 | any: pt.hang_hiem, pt.thuong_hoi | Đệ tử bán ở Phường Thị mang linh căn khắc nhóm yêu đầu tiên của đợt kế |
| `pt.dai_thuong` | Vạn Bảo Lâu | đại | 10 | 6 / 0 | all: pt.o_hang, pt.de_tu_khac | Pha chuẩn bị sau mỗi đợt boss: 1 ô hàng hiếm giá 0 |
| `pt.mo_phap_bao` | Pháp Bảo Các | Sắp có | 8 | 5 / 0 | pt.hang_hiem | Mở nhóm Pháp Bảo mới trong Phường Thị |
| `pt.mo_bua_hiem` | Phù Lục Đường | Sắp có | 6 | 6 / −2 | pt.o_hang | Mở bùa hiếm mới |
| `pt.mo_dan_hiem` | Đan Đỉnh Phòng | Sắp có | 6 | 6 / 2 | pt.de_tu_khac | Mở đan hiếm mới |

### Căn Cốt — Chỉ số (18 nút, 75 Đạo Vận)

Bốn cột theo môn, mỗi cột đi thẳng ra ngoài trên một lane cố định.

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `cc.luyen_the` | Luyện Thể | tiểu | 2 | 1 / 0 | goc | Mọi đệ tử HP +3 |
| `tho.ban_thach` *(cũ)* | Bàn Thạch | tiểu | 3 | 3 / −1,5 | cc.luyen_the | Thể tu HP +8 |
| `cc.the_cong` | Thiết Quyền | tiểu | 3 | 4 / −1,5 | tho.ban_thach | Thể tu công +1 |
| `cc.the_hp2` | Đồng Bì | trung | 5 | 5 / −1,5 | cc.the_cong | Thể tu HP +8 |
| `cc.the_giap` | Kim Cốt | trung | 5 | 6 / −1,5 | cc.the_hp2 | Thể tu nhận sát thương −5% |
| `hoa.phong_nhan` *(cũ)* | Phong Nhận | tiểu | 2 | 3 / −0,5 | cc.luyen_the | Kiếm tu công +1 |
| `cc.kiem_hp` | Kiếm Cốt | tiểu | 3 | 4 / −0,5 | hoa.phong_nhan | Kiếm tu HP +6 |
| `cc.kiem_toc` | Tật Phong | trung | 5 | 5 / −0,5 | cc.kiem_hp | Kiếm tu tốc đánh +8% |
| `cc.kiem_tam` | Kiếm Khí Tung Hoành | trung | 5 | 6 / −0,5 | cc.kiem_toc | Kiếm tu tầm +0,5 |
| `hoa.loi_dong` *(cũ)* | Lôi Động | tiểu | 3 | 3 / 0,5 | cc.luyen_the | Lôi phù làm chậm +10% |
| `cc.loi_cong` | Lôi Ấn Tâm | tiểu | 3 | 4 / 0,5 | hoa.loi_dong | Lôi phù công +1 |
| `cc.loi_hp` | Lôi Thân | tiểu | 3 | 5 / 0,5 | cc.loi_cong | Lôi phù HP +6 |
| `cc.loi_tam` | Lôi Vực | trung | 5 | 6 / 0,5 | cc.loi_hp | Lôi phù tầm +0,5 |
| `thuy.thanh_tam` *(cũ)* | Thanh Tâm | tiểu | 2 | 3 / 1,5 | cc.luyen_the | Đan sư hồi +1 |
| `thuy.ngoc_dich` *(cũ)* | Ngọc Dịch | tiểu | 3 | 4 / 1,5 | thuy.thanh_tam | Đan sư hồi +2 |
| `cc.dan_hp` | Dược Thể | tiểu | 3 | 5 / 1,5 | thuy.ngoc_dich | Đan sư HP +6 |
| `cc.ton_mon_hp` | Tông Môn Hộ Thể | đại | 10 | 7 / −1 | all: cc.the_giap, cc.dan_hp | Mọi đệ tử HP +5% |
| `cc.ton_mon_cong` | Tông Môn Sát Khí | đại | 10 | 7 / 1 | all: cc.kiem_tam, cc.loi_tam | Mọi đệ tử sát thương +5% |

`dr` (giảm sát thương nhận) của Thể tu là chỉ số thường trực mới trong `battle.gd`: cộng với `dr_pct` tạm thời rồi chặn bởi `FX_CAPS.dr`.

### Công Pháp — Bị động (14 nút, 71 Đạo Vận)

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `moc.ngo_tinh` *(cũ)* | Ngộ Tính | tiểu | 3 | 1 / 0 | goc | Hợp thành đầu +1 tu vi |
| `cp.bang_chon` | Bác Lãm | trung | 5 | 2 / −0,6 | moc.ngo_tinh | Bảng chọn Trúc Cơ thêm 1 lựa chọn (2 môn → 3 môn + ngũ hành) |
| `hoa.ngu_hanh_tinh_thong` *(cũ)* | Ngũ Hành Tinh Thông | trung | 4 | 2 / 0,6 | moc.ngo_tinh | Khắc ×1,35 |
| `cp.the_lk` ◇ | Truyền: Thiết Sơn Kháo | trung | 4 | 3,5 / −1,5 | cp.bang_chon | Mở bị động `the.thiet_son` |
| `cp.kiem_lk` ◇ | Truyền: Phá Giáp Kiếm | trung | 4 | 3,5 / −0,5 | cp.bang_chon | Mở bị động `kiem.pha_giap` |
| `cp.loi_lk` ◇ | Truyền: Lôi Hỏa Phù | trung | 4 | 3,5 / 0,5 | hoa.ngu_hanh_tinh_thong | Mở bị động `loi.loi_hoa` |
| `cp.dan_lk` ◇ | Truyền: Diệu Đan Bạo Phát | trung | 4 | 3,5 / 1,5 | hoa.ngu_hanh_tinh_thong | Mở bị động `dan.dieu_dan` |
| `cp.the_tc` ◇ | Truyền: Hộ Pháp Kim Thân | trung | 6 | 4,5 / −1,5 | cp.the_lk | Mở bị động `the.ho_phap` |
| `cp.kiem_tc` ◇ | Truyền: Vạn Hoa Kiếm Trận | trung | 6 | 4,5 / −0,5 | cp.kiem_lk | Mở bị động `kiem.van_hoa` |
| `cp.loi_tc` ◇ | Truyền: Cửu Thiên Lôi Ngục | trung | 6 | 4,5 / 0,5 | cp.loi_lk | Mở bị động `loi.loi_nguc` |
| `cp.dan_tc` ◇ | Truyền: Kim Đan Hộ Thể | trung | 6 | 4,5 / 1,5 | cp.dan_lk | Mở bị động `dan.kim_dan` |
| `cp.chon_lai` ◇ | Tái Ngộ | trung | 5 | 5,5 / −1 | any: cp.the_tc, cp.kiem_tc | Mỗi ván 1 lần: rút lại bảng chọn Trúc Cơ của một đệ tử |
| `hoa.phan_thien` *(cũ)* | Phần Thiên | trung | 6 | 5,5 / 1 | any: cp.loi_tc, cp.dan_tc | Hạ bằng đòn khắc → nổ 6 |
| `cp.hop_hai` | Song Truyền | đại | 8 | 6,5 / 0 | all: cp.chon_lai, hoa.phan_thien | Hợp thành khác môn: học 2 bị động của người bị hợp thay vì 1 |

`hoa.phan_thien` đổi tầng từ đại → trung (giữ giá 6).

### Tông Môn — Nhân vật (9 nút + 3 Sắp có, 48 Đạo Vận)

"Đệ tử khởi đầu" = mọi đệ tử có lúc vào ván (từ `start.unit`, và Thể tu khởi đầu khi `Game.STARTER_UNIT` bật — bản thường tắt).

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `tm.them_de_tu` | Thu Đồ | trung | 5 | 1 / 0 | goc | +1 đệ tử Luyện Khí khởi đầu (môn/linh căn rút trên luồng Chiêu Mộ) |
| `moc.can_cot` *(cũ, đổi phạm vi)* | Căn Cốt | tiểu | 2 | 2 / −0,6 | tm.them_de_tu | Đệ tử khởi đầu mang linh căn khắc nhóm yêu đầu tiên của đợt 1 |
| `tm.chon_mon` ◇ | Chọn Truyền Nhân | trung | 5 | 2 / 0,6 | tm.them_de_tu | Chọn môn của đệ tử khởi đầu đầu tiên trước khi vào ván |
| `tm.tu_vi_khoi_dau` | Tiên Thiên | trung | 5 | 3 / −1 | moc.can_cot | Đệ tử khởi đầu tu vi +1 |
| `tm.phe_bo` | Hoàn Nguyên | tiểu | 3 | 3 / 1 | tm.chon_mon | Phế bỏ được 3 linh thạch/tu vi (trước 2) |
| `tm.ket_dan` | Kết Đan Đạo Quả | trung | 5 | 4 / −1 | tm.tu_vi_khoi_dau | Mỗi Kết Đan thêm +1 Đạo Vận |
| `tm.truyen_cong` ◇ | Truyền Công | trung | 8 | 4 / 0 | tm.phe_bo | Phế bỏ đệ tử tu vi ≥ 3 có thể chọn truyền cho đồng môn (mục 6) |
| `tm.doi_linh_can` ◇ | Tẩy Linh Căn | trung | 5 | 4 / 1 | tm.phe_bo | Mỗi đợt 1 lần: đổi linh căn 1 đệ tử Luyện Khí |
| `tm.khai_son_1` | Khuếch Sơn Môn | trung | 5 | 3 / 0 | moc.can_cot hoặc tm.chon_mon | Giới hạn đệ tử vào trận +1 (`unit.cap`, thêm 2026-12-07) |
| `tm.khai_son_2` | Vạn Đồ Phong | trung | 8 | 5 / 1 | tm.truyen_cong hoặc tm.doi_linh_can | Giới hạn đệ tử vào trận +1 nữa (`unit.cap`, thêm 2026-12-07) |
| `tm.song_khoi` | Song Môn Khai Sơn | đại | 10 | 5 / 0 | all: tm.ket_dan, tm.doi_linh_can | +1 đệ tử Luyện Khí khởi đầu nữa |
| `tm.mon_ngu_thu` | Ngự Thú Tông | Sắp có | 12 | 6 / −1 | tm.song_khoi | Mở môn Ngự Thú sư (đợt 2) |
| `tm.mon_tran` | Trận Đạo Tông | Sắp có | 12 | 6 / 0 | tm.song_khoi | Mở môn Trận sư (đợt 2) |
| `tm.mon_khoi_loi` | Khôi Lỗi Tông | Sắp có | 12 | 6 / 1 | tm.song_khoi | Mở môn Khôi Lỗi sư (đợt 2) |

`moc.can_cot` trước chỉ có tác dụng khi `STARTER_UNIT` bật (bản thường tắt → nút vô dụng); v3 áp cho mọi đệ tử khởi đầu.

### Hộ Sơn — Tài nguyên & sống còn (14 nút, 62 Đạo Vận)

| id | Tên | Tầng | Giá | Ring/lane | Yêu cầu | Hiệu ứng |
|---|---|---|---|---|---|---|
| `kim.tu_bao` *(cũ)* | Tụ Bảo | tiểu | 2 | 1 / 0 | goc | +1 linh thạch khởi đầu |
| `tho.dia_mach` *(cũ)* | Địa Mạch | tiểu | 2 | 2 / −0,6 | kim.tu_bao | Linh mạch đầu ván & tối đa +1 |
| `kim.linh_kho` *(cũ)* | Linh Khố | trung | 3 | 2 / 0,6 | kim.tu_bao | Giới hạn linh thạch +2 |
| `moc.tang_kinh_mo_rong` *(cũ)* | Thanh Mộc Hộ Mạch | trung | 3 | 3 / −1,5 | tho.dia_mach | Linh mạch đầu ván & tối đa +1 |
| `tho.ho_son_tran` *(cũ)* | Hộ Sơn Trận | trung | 3 | 3 / −0,5 | tho.dia_mach | Lần thua đầu chỉ mất nửa máu |
| `hs.tu_bao_2` | Tụ Bảo II | tiểu | 3 | 3 / 0,5 | kim.linh_kho | +5 linh thạch khởi đầu |
| `hs.chuoi_thua` | Bại Trung Cầu Thắng | tiểu | 3 | 3 / 1,5 | kim.linh_kho | Phụ thu chuỗi thua +3 mỗi mức |
| `thuy.hoi_nguyen` *(cũ)* | Hồi Nguyên | trung | 3 | 4 / −1,5 | moc.tang_kinh_mo_rong | Dưới 30% HP hồi ×2 |
| `hs.ho_son_2` | Hộ Sơn Đại Trận | trung | 8 | 4 / −0,5 | tho.ho_son_tran | Hộ Sơn Trận dùng lại được: 1 lần mỗi 10 đợt (đợt 1–10, 11–20, 21–30) |
| `hs.lai` | Sinh Lợi | trung | 5 | 4 / 0,5 | hs.tu_bao_2 | Cuối mỗi đợt (chưa hết ván): +1 linh thạch cho mỗi 20 đang giữ, tối đa +3 |
| `hs.hoi_mach_boss` | Trảm Yêu Hồi Mạch | trung | 5 | 4 / 1,5 | hs.chuoi_thua | Thắng đợt boss: hồi 2 linh mạch (không quá tối đa) |
| `thuy.bat_diet_dan` *(cũ)* | Bất Diệt Đan | trung | 6 | 5 / −1 | all: thuy.hoi_nguyen, hs.ho_son_2 | Hồi sinh 1 lần/đợt |
| `tho.tran_son_chi_bao` *(cũ)* | Trấn Sơn Chi Bảo | trung | 6 | 5 / 1 | all: hs.lai, hs.hoi_mach_boss | Pháp bảo khởi đầu |
| `hs.dao_van` | Đạo Tâm | đại | 10 | 6 / 0 | all: thuy.bat_diet_dan, tho.tran_son_chi_bao | +2 Đạo Vận mỗi ván |

`thuy.bat_diet_dan` và `tho.tran_son_chi_bao` đổi tầng đại → trung (giữ giá).

### Kiếp Nạn — Độ khó (3 Sắp có)

| id | Tên | Ring/lane | Yêu cầu |
|---|---|---|---|
| `kn.kiep_1` | Tiểu Kiếp | 1 / 0 | goc |
| `kn.kiep_2` | Trung Kiếp | 2 / 0 | kn.kiep_1 |
| `kn.kiep_3` | Đại Kiếp | 3 / 0 | kn.kiep_2 |

Mô tả tạm: "Bật độ khó cao hơn, nhận thêm Đạo Vận". Giá hiển thị 5 / 8 / 12.

## 6. Luật các nút lựa chọn (◇) và cờ mới

Luật trong `game.gd` / `shop.gd`; UI chỉ gọi hàm và chỉ hiện điều khiển khi `mods` có cờ tương ứng.

> **Theo vòng Bát Quái (2026-12-04, sau khi gộp main PR #8):** bàn 3×3 thành vòng 8 cung quanh trung cung (ô 4) và "xoay lại 1 cột" được thay bằng `rotate_ring` (xoay vòng ngoài 45°, không rút mới). Bốn nút Thiên Cơ giữ id/giá/vị trí, đổi luật như dưới. Khoá `mods` giữ tên cũ (`respin_add`, `respin_row`, `preview_col`, `hold_col`) để không đổi JSON/hồ sơ.

- **Tái Chuyển** (`respin_add`): số lượt `rotate_ring` mỗi đợt = `rotate_max()` = 1 + `respin_add` (trần tổng 2); đếm ở `rotations_used`, reset mỗi đợt.
- **Hoành Chuyển** (`respin_row`): `rotate_ring(dir)` nhận `dir = -1` (ngược chiều kim đồng hồ) khi có cờ — `can_rotate(dir)`, `ring_rotated(g, dir)`; dùng chung lượt xoay vòng của đợt.
- **Chủ Môn** (`favored_sect`): `set_favored(sect)` trong pha chuẩn bị, đổi được tới lần khai quẻ đầu tiên của đợt; `sym_weights` nhân trọng số môn đó ×1,3 (trước bùa Nhất Môn). Mỗi đợt mới xoá lựa chọn.
- **Tiên Tri** (`preview_col`): `preview_center() -> String` trả ký hiệu trung cung (ô 4) của lần chiêu mộ kế, chạy `_draw_grid()` (9 ô → 9 hành viền → Khí vận) rồi khôi phục `rng.state` (kể cả Khí vận đè hàng giữa và trung cung đang giữ). Không đổi trạng thái thật → kết quả quay thật trùng với bản xem trước.
- **Định Quẻ — đã thay bằng Hoán Cung 2026-12-26, xem `docs/ban-chieu-mo.md`** (`hold_col`): `toggle_hold_center()` bật/tắt `held_center` khi đã có bàn; lần `spin` kế giữ nguyên trung cung từ `grid` hiện tại (không rút ô đó trên `rng`; nếu Khí vận tụ thì hàng giữa theo môn trung cung, cũng không rút), giá +5 (`HOLD_COST`). Sau lần quay, bỏ giữ.
- **Ký Gửi** (`shop_hold`): `shop.toggle_hold(idx)` tối đa 1 ô chưa bán; `restock` giữ món đó ở ô đầu, rút các ô còn lại.
- **Đan Thương** (`sell_pill`): `shop.sell_pill(g, bag_idx)` → `+floor(price / 2)` linh thạch, bỏ đan khỏi túi.
- **Tuyển Tú** (`shop_unit_khac`): ô `de_tu` lấy `el = VK.counter_of(VK.wave_els(wave_kế)[0])` thay vì rút ngẫu nhiên (vẫn tiêu đúng số lần rút `rng` như cũ để không lệch luồng).
- **Vạn Bảo Lâu** (`boss_free_rare`): `restock` sau đợt boss (đợt 10/20 thắng hoặc thua còn máu): nếu có món `hiem` trong hàng thì món hiếm đầu tiên giá 0; không có thì đè ô cuối bằng một món `hiem` rút từ pool, giá 0.
- **Chọn Truyền Nhân** (`choose_starter_sect`): màn Home hiện 4 nút chọn môn khi đã mở; `Meta`/`main.gd` đặt `mods["starter_sect"]`; `_init` dùng môn đó cho đệ tử khởi đầu đầu tiên.
- **Tẩy Linh Căn** (`change_element`): `change_element(id, el)` — 1 lần/đợt, chỉ đệ tử `realm == 0`, `el` khác linh căn hiện tại.
- **Truyền Công** (`truyen_cong`): `tan_cong(id, truyen := false)`. Nếu `truyen` và đệ tử có `pts ≥ 3` và có đồng môn khác trên sân: đồng môn tu vi cao nhất (hoà → id nhỏ nhất) +`floor(pts / 3)` tu vi (qua `set_pts`, có thể mở bảng chọn Trúc Cơ), không nhận linh thạch. Ngược lại xử lý như phế bỏ thường.
- **Tái Ngộ** (`offer_reroll`): `reroll_offer(unit_id)` — 1 lần/ván, đệ tử đang `pending`; rút lại `choice` trên `skill_rng`.
- **Song Truyền** (`cross_merge_two`): `merged_skills(t, d, two := false)`; khác môn và `two` → học 2 bị động đứng đầu theo luật chọn hiện có (cấp cao nhất, hoà → thứ tự kho).
- **Hộ Sơn Đại Trận** (`leak_block_every`, `waves: 10`): `leak_block_used` reset ở đợt 11 và 21.

## 7. Bị động mới (Công Pháp)

Chỉ dùng `FX_TYPES` đã có (`heal_crit`, `heal_dr` đã viết trong `passive_fx.gd` nhưng chưa bị động nào dùng). Thêm vào `VK.PASSIVES`, mỗi mục có `"unlock": "<id nút>"`.

| id | Tên | Tầng | Môn | stats mỗi cấp | fx3 | fx5 | Mở bởi |
|---|---|---|---|---|---|---|---|
| `the.thiet_son` | Thiết Sơn Kháo | luyen_khi | the | hp 14, atk 1 | `stun_on_hit` rate 0,10, dur 0,4, boss_dur 0,2 | rate 0,20, dur 0,6, boss_dur 0,3 | cp.the_lk |
| `the.ho_phap` | Hộ Pháp Kim Thân | truc_co_mon | the | hp 30 | `low_hp_dr` threshold 0,5, pct 0,20 | pct 0,35 | cp.the_tc |
| `kiem.pha_giap` | Phá Giáp Kiếm | luyen_khi | kiem | atk 3 | `bonus_vs_status` pct 0,25 | pct 0,50 | cp.kiem_lk |
| `kiem.van_hoa` | Vạn Hoa Kiếm Trận | truc_co_mon | kiem | atk 3, hp 8 | `aura_aspd` pct 0,10, radius 2 | pct 0,20 | cp.kiem_tc |
| `loi.loi_hoa` | Lôi Hỏa Phù | luyen_khi | loi | atk 3 | `crit` rate 0,10, mult 2 | rate 0,20 | cp.loi_lk |
| `loi.loi_nguc` | Cửu Thiên Lôi Ngục | truc_co_mon | loi | atk 4 | `execute` threshold 0,25, pct 0,5 | threshold 0,35, pct 1,0 | cp.loi_tc |
| `dan.dieu_dan` | Diệu Đan Bạo Phát | luyen_khi | dan | hp 10, heal 2 | `heal_crit` rate 0,15, mult 2 | rate 0,30 | cp.dan_lk |
| `dan.kim_dan` | Kim Đan Hộ Thể | truc_co_mon | dan | hp 16, heal 1 | `heal_dr` pct 0,15, dur 2 | pct 0,25, dur 3 | cp.dan_tc |

- `VK.pool(sect, tier, unlocked := [])`: bỏ mục có `unlock` không nằm trong `unlocked`. Mọi nơi gọi (`make_unit`, `Passives.offer`, phá hoà khi hợp thành) truyền `mods.get("passives_unlocked", [])`. Bị động mới khai báo **sau** bị động cũ cùng môn → thứ tự phá hoà của bộ cũ không đổi.
- `Passives.offer(u, rng, unlocked := [], extra := 0)`: số skill theo môn = 2 + `extra` (`offer_add`).
- Không bật nút nào → kết quả mọi ván giống hệt v2 (cùng seed, cùng luồng `rng`).
- **Icon:** tạm dùng icon cùng môn có sẵn (như `doc_dan`). Việc asset riêng: thêm hàng 6 vào `passive_icons.png` cho 8 bị động, cập nhật `ICON_ROWS` và `godot/assets/MANIFEST.md`.

## 8. Giao diện (tối thiểu)

- `tree_view.gd`: vị trí tự tính, vẽ nút `soon`, zoom tối thiểu 0,35, vừa khung khi reset.
- Màn cây: bảng mô tả hiện nhánh, loại (◇ "Lựa chọn" / "Sắp có"); danh sách "Áp dụng cho ván kế" lấy từ `tree_effects.summary`.
- Home: chọn môn khởi đầu (nếu có `choose_starter_sect`).
- Màn chơi, chỉ hiện khi có cờ:
  - vòng Bát Quái: nút ↺ xoay ngược chiều cạnh nút "Xoay vòng" (nút này ghi số lượt còn khi có Tái Chuyển); chữ "Trung cung kế" cạnh nút "!"; dưới vòng: nút "Giữ trung cung (+5)" và hàng 4 nút Chủ Môn;
  - Phường Thị: nút ghim món; nút bán đan trong túi;
  - đệ tử: nút đổi linh căn; khi phế bỏ, lựa chọn "Truyền Công";
  - bảng chọn Trúc Cơ: nút "Rút lại".

## 9. Kiểm thử

- `sim_test.gd`, khối `== Cây truyền thừa v3`:
  - JSON: id duy nhất; `requires` trỏ tới nút có thật; không có chu trình; mọi nút (trừ gốc) đi tới được từ gốc; nút `coming_soon` không mua được và không vào `mods`/`spent`; đếm 79 nút mua được + 9 Sắp có.
  - Mỗi kiểu hiệu ứng ở mục 3 → đúng khoá `mods`; trần áp đúng (Tạp khí ≥ −6, xoay vòng ≤ 2, khắc ≤ 1,6).
  - Hồ sơ v2 (21 id) đọc đúng, `spent()` khớp.
  - Mỗi nút ◇ có ít nhất 1 test luật (vd. Tiên Tri: `preview_center()` trùng trung cung của `spin()` ngay sau; Định Quẻ giữ đúng trung cung; Ký Gửi giữ món qua `restock`; Truyền Công cộng đúng tu vi).
  - `mods` rỗng → các test cũ giữ nguyên kết quả.
- `passive_test.gd`: bị động bị khoá không bao giờ xuất hiện ở `make_unit`, bảng chọn, hợp thành (chạy nhiều seed); mở nút thì xuất hiện; 8 bị động mới có `fx_text` và `FX_VFX`.
- `ui_test.gd`: `layout_pos` trên toàn bộ `skill_tree.json` — không hai nút bất kỳ (kể cả khác nhánh) cách nhau < 64 px.

## 10. Cân bằng

- Bot (`tests/bot.gd`) bỏ qua mọi nút ◇ (không gọi các hàm ở mục 6), nên `balance.gd` đo phần sức mạnh thật.
- Chạy `balance.gd` (cây trống / cây đầy) và `tree_ablation.gd` sau khi làm xong. Mục tiêu đợt 1: cây trống giữ ~88% (không đổi vì cây trống không bị ảnh hưởng), cây đầy ≤ 99,5%.
- Nút nào trong ablation kéo tỉ lệ thắng quá mạnh: giảm số trong JSON. Không đổi sức yêu (`HP_PER_WAVE`, `DMG_PER_WAVE`…) nếu người dùng chưa duyệt — theo skill `balancing-van-kiep`.
- Cập nhật `cay-ky-nang-dac-ta.md` (trỏ sang spec này) và dòng số liệu cân bằng trong `CLAUDE.md`.

## 11. Việc sau (không làm trong đợt 1)

- **Đợt 2 — Môn phái mới** (spec riêng): Ngự Thú sư, Trận sư, Khôi Lỗi sư (tên tạm). Mỗi môn cần sprite/chibi, chiêu chủ động, tuyệt kĩ, 6 bị động, ký hiệu trên bàn khai quẻ; `VK.SECT_KEYS` thành danh sách môn đã mở; nút `tm.mon_*` bỏ `coming_soon`.
- **Mở món Phường Thị:** món trong `items.json` thêm `"unlock": "<id nút>"`, `_eligible` lọc theo nút đã mở; thiết kế món mới cho `pt.mo_*`.
- **Kiếp Nạn:** chọn mức kiếp trước khi vào ván (Home); mỗi mức tăng `ENEMY_HP_MULT`/`ENEMY_DMG_MULT` và nhân Đạo Vận nhận; nút `kn.*` mở mức.
- **Icon** cho 8 bị động mới và icon cho các nút cây mới (tạm dùng `glyph` chữ Hán như hiện tại).
