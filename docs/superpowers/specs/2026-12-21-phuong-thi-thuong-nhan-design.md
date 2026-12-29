# Phường Thị v2 — Quầy Đan, Thương Nhân Thần Bí, hệ Cổ Vật

Ngày: 2026-12-21 · Trạng thái: chờ duyệt · Thay phần kệ chung của spec `2026-12-02-jackpot-phuong-thi-design.md`.

## 1. Vấn đề

- Giá món cố định 2–14 linh thạch trong khi thưởng đợt là `15 + 4 × đợt` (≈ 19 → 135). Từ giữa ván người chơi mua hết kệ, Phường Thị không còn là lựa chọn.
- Cổ vật vĩnh viễn chỉ có 5 món, mua một lần là xong; không có lý do để dành tiền hay quay lại.
- Cổ vật không có chỗ hiện trên màn chơi, không phân biệt phẩm, không có tương tác giữa các món.

## 2. Mục tiêu

1. Mỗi lần mua luôn là đánh đổi với chiêu mộ, ở mọi đợt.
2. Hàng hiếm thành **sự kiện**: thương nhân đến theo nhịp cố định, người chơi để dành tiền chờ.
3. Cổ vật là trục build: nhiều món, 5 phẩm, cặp cộng hưởng ẩn lộ dần, hiện ở góc trên trái như Slay the Spire.

Ngoài phạm vi: trang bị riêng từng đệ tử; chỉnh cây kĩ năng (chỉ đổi chỗ áp hiệu ứng của nút có sẵn, giữ id).

## 3. Hai kệ

### 3.1 Quầy Đan — mọi pha chuẩn bị

- 3 ô (`Shop.COUNTER_SLOTS`, + `slots_add` của cây). Trước đây kệ chung 5 ô.
- Mỗi ô có xác suất `Shop.COUNTER_RELIC_CHANCE` (0,1) thành cổ vật Phàm/Linh khí (trọng số như thương nhân, chỉ 2 phẩm đầu); còn lại là đan hoặc bùa (2026-12-22, theo yêu cầu người chơi).
- Hàng: 6 đan (`hoi_linh_dan`, `tay_tuy_dan`, `truc_co_dan`, `ket_dan_dan`, `cuong_bao_dan`, `ho_the_dan`) và bùa có thời hạn (`cuong_phong_phu`, `huyet_chien_phu`, `tu_khi_phu`, `nhat_mon_phu`). Không có độ hiếm: rút đều.
- `need_pills` giữ nguyên luật: đan đột phá đang có người Viên Mãn cần luôn được bày (`_ensure_pills`).
- **Đan theo cảnh giới:** mỗi đan có `realm` (0 Luyện Khí · 1 Trúc Cơ · 2 Kết Đan). Quầy chỉ rút đan có `realm ≤ cảnh giới cao nhất trong đội` (`Game.max_realm()`, tính lúc `restock`/`refresh`). Đội chưa có ai Trúc Cơ thì không thấy đan bậc 1 trở lên; người Trúc Cơ đầu tiên đột phá xong thì lần làm mới kế tiếp đã có đan bậc 1. Đan đột phá bày qua `need_pills` không bị chặn bởi luật này.

| id | Tên | realm | Hiệu ứng | Giá gốc |
|---|---|---|---|---|
| `hoi_linh_dan` | Hồi Linh Đan | 0 | +2 linh mạch | 3 |
| `tay_tuy_dan` | Tẩy Tủy Đan | 0 | +1 tu vi đệ tử đang chọn | 5 |
| `truc_co_dan` | Trúc Cơ Đan | 0 | Luyện Khí Viên Mãn → Trúc Cơ | 6 |
| `cuong_bao_dan` | Cuồng Bạo Đan | 0 | +30% công cả đội trận kế | 2 |
| `ho_the_dan` | Hộ Thể Đan | 0 | +30% máu cả đội trận kế | 2 |
| `ket_dan_dan` | Kết Đan Đan | 1 | Trúc Cơ Viên Mãn → Kết Đan | 10 |
| `dich_can_dan` (mới) | Dịch Cân Đan | 1 | +2 tu vi đệ tử đang chọn (không vượt mốc Viên Mãn) | 9 |
| `dai_hoi_linh_dan` (mới) | Đại Hồi Linh Đan | 1 | +4 linh mạch | 6 |
| `cuong_bao_dan_thuong` (mới) | Thượng phẩm Cuồng Bạo Đan | 1 | +50% công cả đội trận kế | 5 |
| `ho_the_dan_thuong` (mới) | Thượng phẩm Hộ Thể Đan | 1 | +50% máu cả đội trận kế | 5 |
| `cuu_chuyen_dan` (mới) | Cửu Chuyển Kim Đan | 2 | +3 tu vi đệ tử đang chọn (không vượt mốc Viên Mãn) | 14 |
| `ngung_than_dan` (mới) | Ngưng Thần Đan | 2 | −25% hồi chiêu tuyệt kĩ cả đội trận kế | 8 |

Đan bậc thấp vẫn bày khi đã có đan bậc cao (Hồi Linh Đan vẫn hữu ích). Icon đan mới thuộc §11.
- Làm mới giá cố định `REFRESH_BASE` (3), không tăng theo số lần (đổi 2026-12-26, trước là +2 mỗi lần).

### 3.2 Thương Nhân Thần Bí — mỗi `MERCHANT_EVERY` đợt

- Đến ở pha chuẩn bị của đợt `w` khi `w % MERCHANT_EVERY == 0`; `static var MERCHANT_EVERY := 3` → đợt 3, 6, …, 30 (10 lần). `merchant_visit(w) = w / MERCHANT_EVERY` (1..10).
- 4 ô, chỉ cổ vật (§5), không trùng cổ vật đang bày ở Quầy Đan. Không bán đệ tử (2026-12-22); món `de_tu_*` còn trong `items.json` cho Admin; Tuyển Tú đổi thành "Cổ vật theo môn" (cờ `shop_relic_sect`): không bày cổ vật của môn không có trong đội; thương nhân chắc có 1 cổ vật của môn trong đội nếu kệ hai bên chưa có.
- **Không làm mới.** Món không mua thì đi theo thương nhân; lần sau rút hàng mới. Hàng rút một lần ở `restock()` của đợt có thương nhân, đánh lại đợt (thua) thì giữ nguyên kệ.
- Cổ vật đã sở hữu không lên kệ lại. Hỗn Độn không bao giờ lên kệ.
- Tab Phường Thị chỉ hiện Quầy Đan. Hàng thương nhân chỉ ở bảng giữa màn (hiện khi thương nhân ghé, có nút Bỏ qua); tiêu đề tab có nút "✦ Thương Nhân Thần Bí · xem hàng" mở lại bảng tới khi vào trận. Đợt không có thương nhân thì tiêu đề ghi "Thương nhân trở lại đợt N".

### 3.3 Tỉ lệ phẩm ở thương nhân

Bảng `Shop.RELIC_TIER_W` theo lần đến (Phàm / Linh / Tiên / Thần):

| Lần đến (đợt) | Phàm | Linh | Tiên | Thần |
|---|---|---|---|---|
| 1–3 (3, 6, 9) | 60 | 35 | 5 | 0 |
| 4–6 (12, 15, 18) | 35 | 40 | 20 | 5 |
| 7–10 (21–30) | 20 | 35 | 30 | 15 |

Rút: chọn phẩm theo trọng số rồi chọn đều một món chưa sở hữu trong phẩm đó; phẩm hết hàng thì bỏ khỏi lần rút. Luồng ngẫu nhiên vẫn là `Shop.rng` (không làm lệch bàn quay).


> **Đổi 2026-12-22 (người chơi yêu cầu):** bỏ hệ số `k` — mọi giá (mua, làm mới, Khách Quen, bán đan) là giá gốc ở mọi đợt; cổ vật vẫn × thuế sưu tầm. Phần dưới về `k` chỉ còn giá trị lịch sử.

## 4. Giá theo đợt

```
k(w)   = (WAVE_REWARD_BASE + WAVE_REWARD_PER × w) / (WAVE_REWARD_BASE + WAVE_REWARD_PER)
giá    = maxi(1, roundi(gốc × k(w)))
```

- `k` không nhân `reward_mult()` (yêu triều) để giá không nhảy theo kết quả trận. Ví dụ gốc 10: đợt 1 → 10, đợt 12 → 33, đợt 30 → 71.
- Cũng nhân `k`: giá làm mới Quầy Đan, Khách Quen (`first_buy_discount` → `roundi(disc × k)`), `miss_discount`, tiền bán đan (Đan Thương = nửa giá hiện tại).
- Thiên Cơ Thương Đạo (`way == "trade"`, ×0,7) giữ nguyên, áp sau `k`.
- **Thuế sưu tầm (chỉ cổ vật):** giá cổ vật còn nhân `(1 + RELIC_TAX × số cổ vật đang sở hữu)`, `static var RELIC_TAX := 0.15`. Mọi cổ vật đang có đều tính, kể cả món nhận từ thưởng boss hay Trấn Sơn Chi Bảo. Giá trên kệ tính lại ngay sau mỗi lần mua, nên món thứ hai mua trong cùng một lần thương nhân đến đã đắt hơn. Ví dụ món gốc 10 ở đợt 12 (`k` ≈ 3,3): đang có 0 món → 33, 4 món → 53, 8 món → 73. Đan, bùa có thời hạn, món đệ tử và cổ vật thưởng boss (miễn phí) không chịu thuế. `RELIC_TAX = 0` là tắt.
- Thứ tự tính giá cổ vật: `gốc × k × thuế`, rồi Thiên Cơ Thương Đạo, rồi trừ Khách Quen, sàn 1.
- Giá gốc mỗi món ghi trong `items.json` / `relics.json`; chỉnh khi đo cân bằng.

## 5. Hệ Cổ Vật

### 5.1 Định nghĩa

- **Cổ vật** = mọi món vĩnh viễn: 5 cổ vật cũ, 4 pháp khí theo môn (Bích Tiêu Kiếm, Kim Cang Xử, Lôi Ấn, Ngọc Liên Đài) và các món mới. Chỉ có ở thương nhân và thưởng boss; mua xong lên thanh cổ vật.
- Chuyển các món này từ `items.json` sang `data/relics.json`, **giữ id**. `items.json` chỉ còn đan, bùa có thời hạn, món đệ tử.

### 5.2 Phẩm

| tier | Tên | Màu | Viền / hiệu ứng | Nguồn |
|---|---|---|---|---|
| 0 | Phàm khí | `VK.QUALITY[0]` xám | viền trơn | thương nhân |
| 1 | Linh khí | `VK.QUALITY[1]` lam | viền + quầng sáng mờ | thương nhân |
| 2 | Tiên khí | `VK.QUALITY[2]` tím | viền nhịp sáng chậm (≈ 2 s) | thương nhân, boss 10 |
| 3 | Thần khí | `VK.QUALITY[3]` vàng | vệt sáng chạy quanh viền + vài hạt sáng | thương nhân, boss 10/20 |
| 4 | Hỗn Độn | `ff5a2a` đỏ cam | lửa khí quanh viền (shader `relic_frame`) | chỉ boss 20 |

Thêm `VK.RELIC_TIER` (tên, màu) cạnh `VK.QUALITY`. Khung phẩm dùng chung ở thanh cổ vật, ô thương nhân, bảng chọn boss: một shader `assets/fx/shader/relic_frame.gdshader` với `uniform int tier` (khai `global uniform float vk_fx_k` như mọi shader hình).

### 5.3 Dữ liệu

`data/relics.json`:

```json
{"id": "ngu_hanh_chau", "name": "Ngũ Hành Châu", "tier": 1, "price": 12,
 "glyph": "珠", "effects": [{"stat": "khac_dmg_pct", "value": 20}],
 "desc": "+20% sát thương khi đánh khắc hành"}
```

`data/relic_pairs.json`:

```json
{"id": "cuong_nhu", "a": "huyen_thiet_lenh", "b": "thanh_moc_tam", "name": "Cương Nhu Tương Tế",
 "effects": [{"stat": "atk_pct", "value": 5}, {"stat": "hp_pct", "value": 5}],
 "desc": "Thêm +5% công và +5% máu cả đội"}
```

- `effects` cùng khuôn với món Phường Thị (`stat`, `value`, `sect` tuỳ chọn) để `eff()` gộp chung.
- Mỗi cổ vật nằm trong 0–2 cặp. Cặp không lồng nhau (cặp không sinh cổ vật).
- `glyph`: chữ Hán hiện thay icon khi chưa có ảnh.

### 5.4 Luật — `scripts/relics.gd` (mới, RefCounted thuần)

```
var owned: Array[String]          # id cổ vật theo thứ tự nhận
func add(id) / has(id)
func active_pairs() -> Array      # cặp có đủ a và b
func eff(stat, sect := "") -> float   # gộp effects của owned + active_pairs, luật sect như Shop.eff
static func relic(id) / pair(id) / pairs_of(id)
static func tier_of(id) -> int
```

- `Shop` giữ một `Relics` (`shop.relics`). `Shop.eff()` = hiệu ứng `active` (đan/bùa có thời hạn) + `relics.eff()`. Mọi chỗ `game.gd` đang gọi `shop.eff(...)` không phải sửa.
- Trấn Sơn Chi Bảo (cây, tặng cổ vật lúc vào ván) chuyển sang `relics.add`.
- Chỉ số mới (`stat`) và chỗ móc — mỗi chỉ số đọc qua `shop.eff`:

| stat | Ý nghĩa | Móc |
|---|---|---|
| `khac_dmg_pct` | +% sát thương khi khắc hành | chỗ nhân `VK.mult` khi đệ tử đánh yêu, `battle.gd` |
| `tk_cd_pct` | −% hồi chiêu tuyệt kĩ | `Actives.cdr` (giữ sàn `VK.TK_CD_FLOOR`) |
| `tk_dmg_pct` | +% sát thương tuyệt kĩ | `Battle._tag_tk` / `_tk_hit_enemy` |
| `vein_loss_minus` | thua đợt mất ít linh mạch hơn, tối thiểu 1 | `battle.gd` chỗ `g.veins -= loss` |
| `interest_per` | lãi cuối đợt: +1 mỗi `value` linh thạch đang giữ (lấy giá trị nhỏ nhất nếu có nhiều nguồn, kể cả nút Sinh Lợi của cây) | `Game.interest_gain` |
| `interest_cap_add` | cộng vào trần lãi | `Game.interest_gain` |
| `realm_stat_pct` | +% công & máu cho đệ tử từ Kết Đan | `u_dmg` / `u_max_hp` |
| `lifesteal_pct` | đòn thường hồi % sát thương gây ra | cạnh `Battle.credit` ở đòn thường |
| `recruit_pts_add` | đệ tử chiêu mộ mới +tu vi (không vượt mốc Viên Mãn) | `Game.recruit` |
| `boss_dmg_pct` | +% sát thương lên boss | `battle.gd` sát thương lên yêu `boss` |
| `five_el_pct` | +% công & máu khi trong trận có đủ 5 hành | `Game.begin_battle` → chỉ số đệ tử |
| `first_hit_mult` | đòn thường đầu mỗi trận của mỗi đệ tử × | `battle.gd` cờ trên đệ tử |
| `wave_pts_low` | thắng đợt: +1 tu vi cho N đệ tử tu vi thấp nhất chưa Viên Mãn | `Game.finish_wave` |
| `revive_once_pct` | mỗi trận mỗi đệ tử hồi sinh 1 lần với % máu | `battle.gd` chỗ đệ tử gục |
| `relic_amp_pct` | +% giá trị mọi chỉ số đuôi `_pct` của cổ vật khác (không tính cặp; chỉ số số nguyên như `qi_need_minus`, `range_add`, `unit_cap_add`, `wave_reward_add`, `vein_loss_minus`… giữ nguyên) | `Relics.eff` |
| `pill_wave_add` | đan buff (`use_waves`) kéo dài thêm trận | `Shop.use_pill` |
| `pill_buff_pct` | đan buff mạnh thêm % | `Shop.use_pill` (lưu vào `active`) |
| `reroll_cost_minus` | Cải vận rẻ hơn | `Game.reroll_cell` |
| `tk_cd_sect_s` | −giây hồi chiêu tuyệt kĩ của môn `sect` | `Actives.cdr` |
| `dr_pct` | giảm % sát thương nhận (theo `sect`) | `battle.gd` `_unit_take` |

Mọi chỉ số mới phải có test `sim_test` chứng minh móc có tác dụng (đặt cổ vật bằng `relics.add`, so chỉ số/kết quả với không có).

### 5.5 Danh sách cổ vật (32)

Số liệu là điểm xuất phát; chỉnh khi đo. `*` = món cũ giữ id.

**Phàm khí (10)** — giá gốc 5–7

| id | Tên | Hiệu ứng | Giá |
|---|---|---|---|
| `kiem_y_phu`* | Bích Tiêu Kiếm | +20% tốc đánh Kiếm tu | 7 |
| `kim_cang_phu`* | Kim Cang Xử | +25% máu Thể tu | 7 |
| `loi_an`* | Lôi Ấn | +1 tầm Lôi tu | 6 |
| `dan_huong_phu`* | Ngọc Liên Đài | +30% hồi máu Đan sư | 6 |
| `linh_thu_phu` | Bạch Ngọc Hồ | +20% công Ngự Thú sư | 7 |
| `tran_ky` | Trận Kỳ | +25% máu Trận sư | 7 |
| `co_quan_phu` | Hỗn Thiên Nghi | +20% tốc đánh Khôi Lỗi sư | 7 |
| `ngu_de_tien` | Ngũ Đế Tiền | +2 linh thạch thưởng mỗi đợt | 5 |
| `thiet_giap_phien` | Thiết Giáp Phiến | +8% máu cả đội | 6 |
| `phong_hanh_ngoc` | Phong Hành Ngọc | +10% tốc đánh cả đội | 6 |

**Linh khí (9)** — giá gốc 9–12

| id | Tên | Hiệu ứng | Giá |
|---|---|---|---|
| `tu_linh_tran`* | Tụ Linh Trận | +3 linh thạch thưởng mỗi đợt | 10 |
| `huyen_thiet_lenh`* | Huyền Thiết Lệnh | +10% công cả đội | 10 |
| `thanh_moc_tam`* | Thanh Mộc Tâm | +15% máu cả đội | 10 |
| `luyen_hu_dinh`* | Luyện Hư Đỉnh | Khí vận chỉ cần 1 lần trượt | 10 |
| `ngu_hanh_chau` | Ngũ Hành Châu | +20% sát thương khắc hành | 12 |
| `tinh_tam_huong` | Tịnh Tâm Hương | −15% hồi chiêu tuyệt kĩ | 12 |
| `ho_son_dai_tran` | Hộ Sơn Đại Trận | Thua đợt mất ít hơn 1 linh mạch (tối thiểu 1) | 10 |
| `tu_bao_bon` | Tụ Bảo Bồn | Lãi cuối đợt +1 mỗi 15 linh thạch đang giữ, tối đa +5 (`interest_per` 15, `interest_cap_add` 5) | 10 |
| `ngoc_tinh_binh` | Ngọc Tịnh Bình | Đan buff (Cuồng Bạo, Hộ Thể) kéo dài thêm 1 trận | 9 |

**Tiên khí (7)** — giá gốc 14–18

| id | Tên | Hiệu ứng | Giá |
|---|---|---|---|
| `bat_quai_la_ban`* | Bát Quái La Bàn | −30% giá chiêu mộ | 14 |
| `chieu_hien_lenh` | Chiêu Hiền Lệnh | +1 giới hạn đệ tử (chung trần `MAX_UNITS_CAP`) | 16 |
| `ket_dan_bao_luc` | Kết Đan Bảo Lục | Đệ tử từ Kết Đan +20% công và máu | 14 |
| `huyet_ngoc_boi` | Huyết Ngọc Bội | Đòn thường hồi 3% sát thương gây ra | 14 |
| `thien_loi_chung` | Thiên Lôi Chung | +15% sát thương tuyệt kĩ | 16 |
| `van_ly_phu_do` | Vạn Lý Sơn Hà Đồ | Đệ tử chiêu mộ mới +1 tu vi | 18 |
| `thiet_ky_lan` | Thiết Kỳ Lân | Thể tu và Trận sư giảm 12% sát thương nhận | 14 |

**Thần khí (4)** — giá gốc 22–26

| id | Tên | Hiệu ứng | Giá |
|---|---|---|---|
| `thai_cuc_do` | Thái Cực Đồ | Trận có đủ 5 hành trong đội: +20% công và máu cả đội | 24 |
| `pha_quan_kiem` | Phá Quân Kiếm | Đòn thường đầu tiên mỗi trận của mỗi đệ tử ×3 | 22 |
| `kim_dan_lo` | Kim Đan Lô | Thắng đợt: +1 tu vi cho 1 đệ tử tu vi thấp nhất chưa Viên Mãn | 26 |
| `cuu_thien_thap` | Cửu Thiên Tháp | +25% sát thương lên boss | 22 |

**Hỗn Độn (2)** — chỉ thưởng boss đợt 20, không có giá

| id | Tên | Hiệu ứng |
|---|---|---|
| `hon_don_chung` | Hỗn Độn Chung | Mỗi trận mỗi đệ tử hồi sinh 1 lần với 30% máu |
| `ban_co_phu` | Bàn Cổ Phủ | Mọi chỉ số % của cổ vật khác +25% (không tính cặp, không tính chỉ số số nguyên) |

### 5.6 Cặp cộng hưởng (12)

| id | Món A | Món B | Tên | Hiệu ứng thêm |
|---|---|---|---|---|
| `tai_nguyen` | Tụ Linh Trận | Tụ Bảo Bồn | Tài Nguyên Quảng Tiến | Trần lãi +3 |
| `cuong_nhu` | Huyền Thiết Lệnh | Thanh Mộc Tâm | Cương Nhu Tương Tế | +5% công, +5% máu cả đội |
| `kiem_phong` | Bích Tiêu Kiếm | Phong Hành Ngọc | Kiếm Phong | +15% công Kiếm tu |
| `kim_than` | Kim Cang Xử | Thiết Giáp Phiến | Kim Thân | Thể tu giảm 10% sát thương nhận |
| `loi_dong` | Lôi Ấn | Thiên Lôi Chung | Lôi Động Cửu Thiên | Tuyệt kĩ Lôi tu −1 s hồi chiêu |
| `dan_dao` | Ngọc Liên Đài | Ngọc Tịnh Bình | Đan Đạo | Đan buff mạnh thêm 15% |
| `thu_tran` | Bạch Ngọc Hồ | Trận Kỳ | Thú Trận | Ngự Thú sư và Trận sư +10% công và máu |
| `thien_co` | Hỗn Thiên Nghi | Bát Quái La Bàn | Thiên Cơ | Cải vận rẻ hơn 1 |
| `dinh_menh` | Luyện Hư Đỉnh | Bát Quái La Bàn | Định Mệnh | Thêm −10% giá chiêu mộ |
| `luan_chuyen` | Ngũ Hành Châu | Thái Cực Đồ | Ngũ Hành Luân Chuyển | Thêm +15% sát thương khắc hành |
| `tam_loi` | Tịnh Tâm Hương | Thiên Lôi Chung | Tâm Lôi | Thêm −5% hồi chiêu tuyệt kĩ |
| `dan_thanh` | Kết Đan Bảo Lục | Kim Đan Lô | Đan Thành | Kim Đan Lô tăng cho 2 đệ tử |

Bát Quái La Bàn và Thiên Lôi Chung nằm trong 2 cặp; mọi món khác tối đa 1.

**Ghi chú triển khai** — Cải vận hiện miễn phí và giới hạn theo lượt. Cặp Thiên Cơ cộng 1 lượt mỗi đợt qua `reroll_add` trong `Game.reroll_max()`. Quy tắc giảm giá ở bảng trên chỉ áp dụng nếu Cải vận có phí.

### 5.7 Lộ dần cặp

- `meta` lưu `relic_pairs_seen: Array[String]` trong `user://profile.json`; ghi lúc cặp **kích hoạt** trong ván (`Relics.add` trả về cặp mới đủ → `Game` báo `meta`). Thiếu khoá trong hồ sơ cũ = rỗng.
- Hover cổ vật: cặp chưa lộ hiện `Cộng hưởng: ??? `; cặp đã lộ hiện `Cộng hưởng với <tên B>: <desc>`; cặp đang kích hoạt thêm `✦` vàng.
- Trên kệ thương nhân và bảng chọn boss: món ghép được với cổ vật đang sở hữu có dấu `✦` ở góc ô **kể cả khi cặp chưa lộ** (biết là có cặp, chưa biết hiệu ứng).
- Wiki liệt kê cổ vật, không liệt kê cặp.

## 6. Thưởng boss

- Thắng boss đợt 10 và 20 (`VK.boss_waves()` trừ `WAVE_COUNT`): pha mới `"relic_pick"` trước pha chuẩn bị, bảng chọn 1 trong 3 cổ vật miễn phí chưa sở hữu.
  - Đợt 10: rút từ Tiên + Thần (trọng số 70 / 30).
  - Đợt 20: Thần + Hỗn Độn (60 / 40), đảm bảo ít nhất 1 Hỗn Độn nếu còn.
- Luật trong `game.gd`: `boss_offer: Array`, `pick_boss_relic(i, ver)` (chống nhấn kép bằng phiên bản như `choice_ver`), rút bằng luồng riêng `relic_rng` (seed riêng, không lệch bàn quay/cửa hàng). Không chọn thì không vào được pha chuẩn bị (`can_begin_battle` sai).
- Vạn Bảo Lâu (`boss_free_rare`): +1 lựa chọn (4 thay 3). Bỏ luật cũ "1 món hiếm miễn phí trên kệ".
- UI: bảng phủ cùng khuôn bảng chọn Trúc Cơ ở `ui_result`, 3 thẻ cổ vật có khung phẩm.
- Bot: chọn phẩm cao nhất, hoà thì ưu tiên món ghép được cặp, rồi thứ tự trong bảng.

## 7. Nút cây (giữ id, đổi chỗ áp)

| Nút | Hiệu ứng | Áp mới |
|---|---|---|
| `pt.o_hang` Đại Thị (`slots_add`) | +1 ô | Quầy Đan |
| `pt.hang_hiem` Bảo Các (`rarity_add.hiem`) | hàng hiếm ×2 | Thương nhân: trọng số Tiên và Thần ×(1 + add) |
| `pt.tui_dan`, `pt.lam_moi_re`, lần làm mới đầu miễn phí, Đan Thương | như cũ | Quầy Đan |
| `pt.khach_quen` (`first_buy_discount`) | món đầu mỗi đợt rẻ hơn | cả hai kệ, × `k` |
| `pt.giu_hang` Ký Gửi (`shop_hold`) | ghim 1 món | Thương nhân: món ghim còn ở lần đến sau, giá tính lại theo `k` của đợt đó (không giữ món ở Quầy Đan) |
| `pt.dai_thuong` Vạn Bảo Lâu (`boss_free_rare`) | quà sau boss | +1 lựa chọn thưởng boss (§6) |
| Tuyển Tú (`shop_unit_khac`) | đệ tử khắc hành đợt | món đệ tử ở thương nhân |

Mô tả (`desc`) các nút trên trong `skill_tree.json` cần sửa cho đúng — báo ticket cây; nếu được phép thì chỉ sửa chữ, không đổi số.

## 8. Thanh cổ vật (góc trên trái)

- Hàng icon 40 px ngay dưới thanh trên của màn chơi, sát mép trái, đè lên sân (`z_index` trên `bview`, không chặn kéo-thả ngoài icon). Quá 12 món xuống hàng hai.
- Icon: ảnh cổ vật (hoặc `glyph` trên nền tối) trong khung phẩm `relic_frame`.
- Nhận cổ vật: icon bay từ ô kệ / thẻ boss lên vị trí cuối thanh (~0,5 s), loé theo màu phẩm; cặp vừa kích hoạt: hai icon loé `✦` và log "Cộng hưởng: <tên>".
- Hover: bảng chi tiết — tên (màu phẩm), dòng phẩm, `desc`, các dòng cộng hưởng (§5.7). Khi hover một món có cặp đang kích hoạt, món kia sáng viền.
- Chữ bảng hover dựng bằng hàm thuần `PlayUI.relic_tip(relics, meta_seen, id) -> Array[String]` để `ui_test` kiểm.
- Code UI: `scripts/ui/ui_play.gd` (dựng thanh, hover), hiệu ứng bay ở `ui_board.gd` cạnh hiệu ứng chiêu mộ.

## 9. Bot

- Quầy Đan: như `shop_turn` hiện tại (đan đột phá, Hồi Linh Đan khi máu thấp).
- Để dành: nếu đợt kế có thương nhân, giữ lại `giá cổ vật Phàm rẻ nhất × k(đợt kế) × thuế hiện tại` khi chiêu mộ (`recruit_turn` dừng sớm).
- Thương nhân: mua cổ vật phẩm cao nhất mua được, ưu tiên món ghép cặp với đồ đang có; rồi món đệ tử nếu đội < giới hạn.
- Thưởng boss: §6.

## 10. Test

- `sim_test`:
  - Thương nhân chỉ có ở đợt chia hết `MERCHANT_EVERY`; không làm mới được; đánh lại đợt giữ kệ.
  - Giá = `roundi(gốc × k)` ở đợt 1 / 12 / 30; Khách Quen và bán đan theo `k`.
  - Thuế sưu tầm: giá cổ vật tăng đúng `RELIC_TAX` mỗi món đang có (tính cả món boss), cập nhật ngay sau mỗi lần mua cùng lần đến; đan/bùa/đệ tử không đổi; `RELIC_TAX = 0` thì giá như không thuế.
  - Quầy Đan luôn bày đan đột phá cần.
  - Đội toàn Luyện Khí không bao giờ thấy đan `realm ≥ 1` (trừ qua `need_pills`); có người Trúc Cơ thì đan bậc 1 vào bể rút; Dịch Cân / Cửu Chuyển không vượt mốc Viên Mãn.
  - Mỗi chỉ số mới ở §5.4 có tác dụng; cặp kích hoạt đủ hai món, không kích hoạt khi thiếu.
  - Bàn Cổ Phủ khuếch đại cổ vật khác, không khuếch đại cặp.
  - Thưởng boss: có ở đợt 10/20, không có ở 30; Vạn Bảo Lâu 4 lựa chọn; chặn nhấn kép; không vào trận khi chưa chọn.
  - Ván bot chạy hết không lỗi; tất định theo seed.
- `ui_test`: `PlayUI.relic_tip` (chưa lộ / đã lộ / đang kích hoạt).
- `wiki_test` + `export_wiki.gd`: cổ vật ra wiki theo phẩm, không có cặp.
- Đo `balance.gd`: bắt buộc sau khi xong, **chỉ chạy khi người dùng đồng ý** (kinh tế đổi lớn).

## 11. Asset

- Icon 23 cổ vật mới (+ vẽ lại 9 món cũ cho đồng bộ khung): giao Codex qua `output/`, ghi prompt vào `godot/assets/MANIFEST.md`. Thiếu ảnh dùng `glyph`.
- Shader khung phẩm `relic_frame.gdshader`: 5 kiểu ở §5.2.

## 12. Giai đoạn

1. **Kệ và giá**: tách Quầy Đan / Thương Nhân, giá × `k`, đan theo cảnh giới (+6 đan mới), nút cây áp mới, bot để dành. Cổ vật cũ chuyển sang `relics.json` (tier cũ: `hiem` → Linh, bùa môn → Phàm, La Bàn → Tiên). `sim_test` xanh.
2. **Hệ cổ vật**: `relics.gd`, 32 món, chỉ số mới, cặp, thưởng boss, meta lộ dần.
3. **UI**: thanh cổ vật, hover, khung phẩm, bảng chọn boss, hai khối trong tab Phường Thị.
4. **Asset + cân bằng**: icon, đo `balance.gd` (khi được duyệt), cập nhật `docs/balance.md`, `CLAUDE.md` (mục `shop.gd`), wiki.
