# Bộ kĩ năng bị động 5 cấp — thiết kế

Ngày: 2026-12-02. Phạm vi: `godot/scripts/data.gd`, `game.gd`, `battle.gd`, `battle_view.gd`, `main.gd`, `tests/`, `tools/`, `van-kiep-dac-ta.md`.

## 1. Mục tiêu

Mở rộng hệ bị động của đệ tử từ 8 skill (2 mỗi môn, cấp không giới hạn, gần như chỉ cộng công/máu) thành **29 skill, mỗi skill tối đa 5 cấp**, tên lấy từ tiểu thuyết tu tiên và kiếm hiệp. Mỗi skill cộng chỉ số theo cấp và mở **hiệu ứng đặc biệt** ở Lv3 và Lv5 (đánh 2 đòn, nảy ×1, bạo kích…). Hiệu ứng hình ảnh dùng effect của `D:\pixelfx`. Các skill hiện có được đồng bộ vào cùng khung.

Không thuộc phạm vi: skill chủ động và thần thông Kết Đan (giữ nguyên), nút của cây kĩ năng tông môn (chỉ kiểm tra va chạm trần, xem mục 9), icon riêng cho từng skill.

## 2. Khung chung

### 2.1 Chỉ số theo cấp

Mỗi cấp cộng một gói chỉ số cho **bất kỳ ai sở hữu**, kể cả đệ tử khác môn. Có 4 loại, **không có chỉ số thủ** (game không còn thủ):

| Chỉ số | Khoá | Ý nghĩa |
|---|---|---|
| Công | `atk` | Cộng vào công gốc của môn, rồi nhân hệ số tu vi như hiện tại |
| Máu | `hp` | Cộng vào máu gốc của môn, rồi nhân hệ số tu vi (×1,25 ở Kết Đan) |
| Hồi máu | `heal` | Cộng vào lượng hồi mỗi nhịp của Đan sư (và người khác nếu có chỉ số này) |
| Tốc đánh | `aspd_pct` | Tổng % cộng vào tốc đánh; tốc đánh = gốc × (1 + Σ) |

### 2.2 Cấp tối đa và mốc hiệu ứng

- Cấp từ 1 đến **5**. Hợp thành vượt cấp 5 thì giữ 5; người nhận vẫn được cộng tu vi.
- Mọi cấp cộng chỉ số. Hiệu ứng đặc biệt mở ở **Lv3** và mạnh lên ở **Lv5** (tham số Lv5 **thay** tham số Lv3, không cộng chồng). Lv1, 2, 4 chỉ cộng chỉ số.
- Skill **theo môn** (Luyện Khí và Trúc Cơ theo môn): hiệu ứng chỉ hoạt động khi người sở hữu **cùng môn**; khác môn chỉ được chỉ số ("bản chung").
- Skill **ngũ hành** (`hanh.*`): hiệu ứng hoạt động với **mọi chủ sở hữu**, kể cả Đan sư và người học qua hợp thành.

### 2.3 Hiệu ứng xác suất: bộ tích lũy tất định

`battle.gd` tất định, không dùng random. Hiệu ứng theo xác suất dùng **bộ tích lũy** cho từng cặp (đệ tử, hiệu ứng):

- Mỗi lần có cơ hội (mỗi đòn đánh, mỗi lần bị đánh, mỗi nhịp hồi tuỳ hiệu ứng) cộng `rate` vào bộ tích lũy.
- Khi bộ tích lũy ≥ 1,0 thì hiệu ứng **kích hoạt** và trừ 1,0.
- Bộ tích lũy bắt đầu ở 0 vào mỗi đợt.
- Ví dụ: 20% kích hoạt đúng mỗi 5 cơ hội; 35% theo nhịp 3,3,2,3,…
- Giao diện mô tả theo nhịp ("khoảng mỗi 5 đòn"), không ghi phần trăm cho hiệu ứng này.

### 2.4 Trần cộng dồn (`FX_CAPS`)

Nhiều nguồn cùng kiểu cộng lại rồi bị chặn bởi trần:

| Kiểu | Trần |
|---|---|
| Tổng `aspd_pct` | +100% |
| Tổng tỉ lệ bạo kích | 75% |
| Tổng tỉ lệ đánh thêm (`extra_strike`) | 60% |
| Tổng tỉ lệ choáng khi đánh | 50% |
| Tổng tỉ lệ né | 50% |
| Tổng tỉ lệ hồi bạo kích (`heal_crit`) | 75% |
| Tổng giảm sát thương nhận (`low_hp_dr`, `heal_dr`) | 50% |
| Làm chậm | 90% (giữ `minf(0.9, …)` hiện có, gồm cả nút cây Lôi Động) |

Hiệu ứng aura (`aura_aspd`, `aura_power`) mỗi đồng đội chỉ nhận **một** nguồn cùng kiểu, lấy nguồn mạnh nhất.

### 2.5 Sát thương của hiệu ứng

Sát thương từ hiệu ứng được tính theo `dmg` hiện hành của đệ tử (đã gồm công skill và hệ số tu vi), nhân `dmg_pct` của hiệu ứng, và đi qua `hit()` nên chịu hệ số ngũ hành như đòn thường.

## 3. Cấu trúc kho: ba tầng

| Tầng | Khoá `tier` | Số lượng | Cách nhận |
|---|---|---|---|
| Luyện Khí | `luyen_khi` | 3 mỗi môn = 12 | Chiêu mộ rút 1 cái ở Lv1 |
| Trúc Cơ theo môn | `truc_co_mon` | 3 mỗi môn = 12 | Rút 2 trong 3 để đưa vào bảng chọn khi Trúc Cơ |
| Trúc Cơ theo ngũ hành | `truc_co_hanh` | 5 | Luôn xuất hiện trong bảng chọn, theo linh căn của đệ tử |

Tổng **29 skill**. Skill Trúc Cơ có chỉ số mỗi cấp cao hơn khoảng ×1,5 so với Luyện Khí.

### 3.1 Chiêu mộ

`Game.make_unit` vẫn rút **đúng một lần** từ `rng` của bàn ngay sau linh căn (đổi khoảng rút từ 2 lên 3 để rút trong 3 skill Luyện Khí của môn, nên số lần dùng RNG của bàn không đổi). **Bỏ luật "Đan sư luôn khởi đầu bằng Hồi Xuân Đan"**: Đan sư rút 1 trong 3 như các môn khác.

### 3.2 Trúc Cơ: bảng chọn

- Khi đệ tử đột phá lên Trúc Cơ, thay luật cũ "nhận nốt bị động còn thiếu", tạo **lựa chọn đang chờ** `u.choice` gồm: 2 skill Trúc Cơ theo môn chưa sở hữu (rút từ 3) và skill ngũ hành đúng với linh căn của đệ tử (nếu chưa sở hữu).
- Việc rút dùng **`skill_rng` riêng** gieo từ seed của ván (`seed ^ hằng số`), không dùng `rng` của bàn, để luồng ngẫu nhiên của bàn không bị lệch.
- Nếu ít hơn 3 skill khả dụng (đã sở hữu một số), hiện những skill còn lại. Nếu không còn skill nào thì bỏ qua lựa chọn.
- Skill được chọn nhận ở **Lv1**. Người chơi chọn qua giao diện (mục 8). Bot chọn skill Trúc Cơ theo môn đầu tiên trong danh sách.
- Đột phá không đòi hỏi chọn ngay: lựa chọn đang chờ có thể hoãn, nhưng phải xong trước khi vào đợt đánh kế tiếp (khoá nút bắt đầu đợt, hoặc tự chọn cho bot).

### 3.3 Hợp thành

- **Cùng môn:** mọi bị động người nhận đang có +1 cấp (tối đa 5). Bị động người bị hợp có mà người nhận chưa có thì học ở đúng cấp của người bị hợp.
- **Khác môn:** người nhận học 1 bị động của người bị hợp: lấy cái có **cấp cao nhất** trong mọi tầng (hoà thì theo thứ tự trong kho: `a`, `b`, rồi các skill còn lại theo thứ tự khai báo), cấp 1 nếu mới, đã có thì +1 cấp (tối đa 5). Skill theo môn chỉ được chỉ số; skill `hanh.*` hoạt động đầy đủ.
- Bản xem trước hợp thành báo thêm: mốc Lv3/Lv5 sẽ mở, và trường hợp đã chạm cấp tối đa.
- **Tối đa 5 bị động** mỗi đệ tử (`Game.MAX_PASSIVES`). Bị động đang có vẫn lên cấp bình thường. Đã đủ 5 mà hợp thành hoặc chọn Trúc Cơ đem tới bị động mới thì hiện bảng: **giữ bị động hiện có** (bỏ bị động mới) hoặc **thay 1 bị động đang có** bằng bị động mới (ở cấp nó mang tới). Còn chỗ thì học lần lượt cho tới đủ 5, phần dư vào bảng. Phải chọn xong mới vào trận. Bản xem trước hợp thành báo "Đủ 5 bị động: chọn giữ nguyên hoặc thay bằng …". Hàm: `Game.cap_skills`, `queue_swap`, `resolve_swap`; hàng chờ là `u.swap` ([id, cấp]). Bot: thay bị động cấp thấp nhất nếu bị động mới cấp cao hơn, không thì giữ (2026-12-04).

### 3.4 Id và tương thích

Giữ nguyên id cũ: `the.a`, `the.b`, `kiem.a`, `kiem.b`, `loi.a`, `loi.b`, `dan.a`, `dan.b`. Skill mới có id dạng `<môn>.<slug>` hoặc `hanh.<kim|moc|thuy|hoa|tho>`. `dan.b` (Hộ Tâm Đan) chuyển sang tầng Trúc Cơ theo môn. Hàm `has_skill(u, "a"/"b")` bị thay bằng truy vấn hiệu ứng (mục 6).

## 4. Danh mục 29 skill

Cột "Mỗi cấp" là chỉ số cộng. Lv3/Lv5 là hiệu ứng (xem định nghĩa kiểu hiệu ứng ở mục 5). "Tỉ lệ x%" luôn hiểu theo bộ tích lũy (mục 2.3).

### 4.1 Thể tu (máu 48, công 4, đánh gần)

**Luyện Khí**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Bất Hoại Thể | `the.a` | +24 máu | Hồi 1% máu tối đa mỗi giây | 2% |
| Kim Chung Tráo | `the.b` | +16 máu | Giáp đầu đợt = 20% máu tối đa | 35% |
| Thiết Bố Sam | `the.thiet_bo` | +8 máu, +2 công | Phản 20% sát thương nhận | 40% |

**Trúc Cơ theo môn**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Long Tượng Bát Nhã Công | `the.long_tuong` | +20 máu, +2 công | Tỉ lệ 20% đánh 2 đòn, đòn thêm 60% | 35%, đòn thêm 100% |
| Dịch Cân Kinh | `the.dich_can` | +30 máu | Mỗi đòn đánh hồi 3 máu | 6 máu |
| Kim Cang Phục Ma Công | `the.phuc_ma` | +2 công, +10 máu | +30% sát thương lên yêu đang choáng hoặc chậm | +60% |

### 4.2 Kiếm tu (máu 24, công 8, tầm 4)

**Luyện Khí**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Nhất Kiếm Phá | `kiem.a` | +4 công | Bạo kích 10% (×2 sát thương) | 20% |
| Phân Quang Kiếm | `kiem.b` | +1 công, +6 máu | Đòn nảy ×1 sang yêu khác, 60% sát thương | Nảy ×2, 55% |
| Độc Cô Cửu Kiếm | `kiem.doc_co` | +1 công, +5% tốc đánh | Tỉ lệ 20% đánh 2 đòn, đòn thêm 60% | 30%, đòn thêm 80% |

**Trúc Cơ theo môn**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Thanh Liên Kiếm Ca | `kiem.thanh_lien` | +2 công, +10 máu | Mỗi 6 đòn, 1 đòn xuyên mọi yêu cùng hàng (80% sát thương) | Mỗi 5 đòn, 100% |
| Lăng Ba Vi Bộ | `kiem.lang_ba` | +10% tốc đánh, +12 máu | Né 20% đòn của yêu | 40% |
| Tru Tiên Kiếm Ý | `kiem.tru_tien` | +5 công | +50% sát thương lên yêu dưới 30% máu | +100%, ngưỡng 40% |

Ghi chú: hiệu ứng cũ "Phân Quang Kiếm: +4 sát thương lên một yêu khác" được thay bằng hiệu ứng nảy theo cấp.

### 4.3 Lôi phù sư (máu 26, công 5, tầm 3, làm chậm mặc định 25%)

**Luyện Khí**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Định Thân Phù | `loi.a` | +1 công, +8 máu | Làm chậm 45% (thay 25%) | 60% |
| Ngũ Lôi Chính Pháp | `loi.b` | +2 công | Sét lan ×1 sang yêu cách mục tiêu ≤ 1 ô, 30% sát thương | Lan ×1, 50% |
| Tử Tiêu Thần Lôi | `loi.tu_tieu` | +1 công, +5% tốc đánh, +4 máu | Tỉ lệ 15% choáng 0,5s | 20%, 0,6s (boss giảm một nửa) |

**Trúc Cơ theo môn**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Ngũ Lôi Oanh Đỉnh | `loi.oanh_dinh` | +2 công | Mỗi 5 đòn, 1 đòn giáng sét nổ bán kính 1, 60% sát thương | Mỗi 5 đòn, 90% |
| Dẫn Lôi Quyết | `loi.dan_loi` | +6% tốc đánh, +8 máu | Đồng môn trong 2,5 ô được +15% tốc đánh | +30% |
| Lôi Điện Hộ Thể | `loi.ho_the` | +28 máu | Bị đánh: tỉ lệ 25% giật kẻ đánh 5 sát thương và làm chậm | 40%, 8 sát thương |

### 4.4 Đan sư (máu 30, không đánh, hồi 6 mỗi nhịp, tầm 3)

**Luyện Khí**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Hồi Xuân Đan | `dan.a` | +12 máu, +4 hồi máu | Nhịp hồi nhanh hơn 15% | 30% |
| Thanh Tâm Chú | `dan.thanh_tam` | +18 máu | Người được hồi giảm 15% sát thương nhận trong 3s | 25% |
| Bồ Đề Cam Lộ | `dan.bo_de` | +10 máu, +2 hồi máu | Người được hồi nhận thêm +2 máu/giây trong 3s | +4 |

**Trúc Cơ theo môn**

| Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|
| Hộ Tâm Đan | `dan.b` | +24 máu, +2 hồi máu | Mỗi nhịp hồi cho 2 người | 3 người |
| Diệu Thủ Hồi Xuân | `dan.dieu_thu` | +4 hồi máu, +10 máu | Tỉ lệ 20% nhịp hồi bạo kích (×2) | 35% |
| Bách Thảo Quyết | `dan.bach_thao` | +3 hồi máu, +12 máu | Mỗi 5s, cả đội trong tầm được 10 giáp | 20 giáp |

**Quy tắc chọn người hồi:** mọi nhịp hồi chọn người có **tỉ lệ máu hiện tại / máu tối đa thấp nhất** trước (hoà thì theo `ord`), và chỉ xét người chưa đầy máu. Hồi cho nhiều người thì lấy lần lượt từ thấp lên cao. Quy tắc này thay cho cách xếp theo số máu thiếu tuyệt đối hiện nay.

### 4.5 Ngũ hành (Trúc Cơ theo linh căn, hiệu ứng áp dụng mọi môn)

| Hành | Skill | Id | Mỗi cấp | Lv3 | Lv5 |
|---|---|---|---|---|---|
| Kim | Canh Kim Thần Quang | `hanh.kim` | +2 công, +10 máu | Đầu đợt: +25% công và hồi máu trong 6s | +50% trong 8s |
| Mộc | Ất Mộc Trường Sinh | `hanh.moc` | +24 máu, +2 hồi máu | Khi toàn đội diệt 1 yêu, bản thân hồi 5% máu tối đa | 10% |
| Thủy | Quý Thủy Huyền Băng | `hanh.thuy` | +30 máu | Kẻ đánh mình bị chậm 25% trong 2s | 45% trong 3s |
| Hỏa | Ly Hỏa Thần Công | `hanh.hoa` | +3 công, +2 hồi máu | Đồng đội trong 1,5 ô được +10% công và hồi máu | +20% |
| Thổ | Hậu Thổ Bàn Thạch | `hanh.tho` | +32 máu | Khi máu dưới 50%, giảm 15% sát thương nhận | 25% |

Các hiệu ứng ngũ hành gắn vào thời điểm chung (đầu đợt, bị đánh, diệt yêu, aura) để Đan sư dùng được.

## 5. Kiểu hiệu ứng

`battle.gd` hiểu một bộ kiểu cố định. Skill ghép các kiểu này, thêm skill mới không cần sửa `battle.gd` trừ khi cần kiểu mới.

| Kiểu | Điểm móc | Tham số | Dùng bởi |
|---|---|---|---|
| `extra_strike` | sau đòn đánh | `rate`, `dmg_pct` | `the.long_tuong`, `kiem.doc_co` |
| `bounce` | sau đòn đánh | `n`, `dmg_pct` (đòn nảy sang yêu khác trong tầm, không lặp) | `kiem.b` |
| `chain` | sau đòn đánh | `n`, `dmg_pct`, `radius` | `loi.b` |
| `crit` | khi tính sát thương | `rate`, `mult` | `kiem.a` |
| `pierce` | mỗi N đòn | `every`, `dmg_pct` | `kiem.thanh_lien` |
| `blast` | mỗi N đòn | `every`, `dmg_pct`, `radius` | `loi.oanh_dinh` |
| `stun_on_hit` | sau đòn đánh | `rate`, `dur`, `boss_dur` | `loi.tu_tieu` |
| `slow_override` | khi gây chậm | `amt` | `loi.a` |
| `thorns` | khi bị đánh | `pct` hoặc `flat`, `rate`, `slow` | `the.thiet_bo`, `loi.ho_the` |
| `shield_start` | đầu đợt | `pct` máu tối đa | `the.b` |
| `dodge` | khi bị đánh | `rate` | `kiem.lang_ba` |
| `regen` | mỗi giây | `pct` máu tối đa | `the.a` |
| `on_hit_heal` | sau đòn đánh | `flat` | `the.dich_can` |
| `bonus_vs_status` | khi tính sát thương | `pct` (mục tiêu đang choáng/chậm) | `the.phuc_ma` |
| `execute` | khi tính sát thương | `pct`, `threshold` | `kiem.tru_tien` |
| `aura_aspd` | mỗi bước | `pct`, `radius` | `loi.dan_loi` |
| `heal_speed` | khi hồi | `pct` | `dan.a` |
| `heal_targets` | khi hồi | `n` | `dan.b` |
| `heal_crit` | khi hồi | `rate`, `mult` | `dan.dieu_thu` |
| `heal_hot` | sau khi hồi | `per_sec`, `dur` | `dan.bo_de` |
| `heal_dr` | sau khi hồi | `pct`, `dur` | `dan.thanh_tam` |
| `team_shield_pulse` | mỗi 5s | `amt` | `dan.bach_thao` |
| `wave_buff` | đầu đợt | `pct`, `dur` (công và hồi máu) | `hanh.kim` |
| `on_kill_heal` | khi toàn đội diệt yêu | `pct` | `hanh.moc` |
| `hit_slow_attacker` | khi bị đánh | `amt`, `dur` | `hanh.thuy` |
| `aura_power` | mỗi bước | `pct`, `radius` (công và hồi máu) | `hanh.hoa` |
| `low_hp_dr` | khi bị đánh | `threshold`, `pct` | `hanh.tho` |

Đầu mỗi đợt, `battle.gd` dựng danh sách hiệu ứng đang hiệu lực cho từng đệ tử (theo cấp, và theo cùng môn với skill theo môn) và các bộ tích lũy. Trong `step()`, các điểm móc gọi hàm xử lý theo kiểu. Thứ tự gọi giữ trong khung `step()` hiện có (di chuyển → đánh → hồi máu → hồi sinh → kết thúc), thêm bước đầu đợt và aura trước bước đánh.

## 6. Dữ liệu (`data.gd`)

Thêm hằng `PASSIVES` thay `PASSIVE_STATS` và `PASSIVE_SPECIAL`, và hằng `FX_CAPS` (mục 2.4):

```gdscript
const PASSIVES := {
	"kiem.doc_co": {
		"name": "Độc Cô Cửu Kiếm", "tier": "luyen_khi", "sect": "kiem",
		"stats": {"atk": 1, "hp": 0, "heal": 0, "aspd_pct": 5},
		"fx": {
			3: [{"type": "extra_strike", "rate": 0.20, "dmg_pct": 0.60}],
			5: [{"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.00}],
		},
	},
	# ... hanh.*: "element": "Kim" thay cho "sect", "tier": "truc_co_hanh"
}
```

Kiểu hiệu ứng → kind vfx nằm ở hằng `FX_VFX` (theo bảng mục 7.1), không lưu trong từng skill.

- `SECT[...].skills` (mảng `a`/`b` hiện có) được thay bằng danh sách id theo tầng của môn; tên skill lấy từ `PASSIVES`.
- `Game.skill_bonus` cộng đủ 4 loại chỉ số; `passive_stat_text` in đủ 4 loại.
- `Game.skill_name`, `passive_stat_text`, `merged_skills`, `merge_preview` và chỗ rút skill trong `make_unit` đều đi qua `PASSIVES`.
- Save game không lưu skill đệ tử giữa ván nên không cần di trú dữ liệu; id cũ vẫn hợp lệ.

## 7. Hiệu ứng hình ảnh (pixelfx)

Hiệu ứng pixelfx chỉ là **lớp hiển thị**. `battle.gd` phát sự kiện vào hàng đợi `vfx` sẵn có (`add_vfx(kind, từ, đến, màu, thời lượng, hàng…)`), `battle_view.gd` phát sprite sheet tương ứng, giống `summon_fx.gd`. Mô phỏng không đọc kết quả hình ảnh nên vẫn tất định.

### 7.1 Ánh xạ

| Kiểu hiệu ứng | Effect pixelfx | Kind vfx |
|---|---|---|
| `extra_strike` | `melee/double-slash` | `double_slash` |
| `bounce`, `chain` | `lightning/chain-lightning` | `chain_bolt` |
| `crit` | `impacts/crit-hit` | `crit_hit` |
| `pierce` | `melee/thrust` | `pierce` |
| `blast` | `lightning/thunderclap` | `thunder_blast` |
| `stun_on_hit` | `status/stunned` | `stun` |
| `slow_override`, `hit_slow_attacker` | `status/slowed` | `slow` |
| `thorns` | `nature/thorns` | `thorns` |
| `shield_start`, `team_shield_pulse` | `impacts/shield-block` | `shield` |
| `heal_dr`, `low_hp_dr` | `holy/divine-shield` | `guard` |
| `dodge` | `status/haste` | `dodge` |
| `on_hit_heal`, `heal_hot`, `regen` | `holy/heal` | `heal_pop` |
| `on_kill_heal` | `nature/healing-bloom` | `bloom` |
| `heal_crit`, `heal_targets` | `holy/heal-aoe` | `heal_ring` |
| `aura_aspd`, `aura_power`, `wave_buff` | `holy/blessing` | `aura` |
| `execute`, `bonus_vs_status` | `impacts/hit-spark` | `exec_spark` |

Effect cho `on_hit_heal`/`regen` chỉ hiện ở lần kích hoạt đầu mỗi vài giây để không kín sân (mục 7.3).

### 7.2 Xuất sprite sheet

Mở rộng `tools/export_summon_fx.mjs` thành công cụ xuất tổng quát `tools/export_skill_fx.mjs <thư mục repo pixelfx>`, đọc danh sách effect từ một bảng cấu hình. Mỗi effect được xuất 5 màu theo linh căn bằng cách truyền `palette` 8 màu (cùng bảng `PAL` hiện có). Bảng màu linh căn dùng chung ở `tools/fx_palettes.mjs`. Kết quả: `godot/assets/fx/skill_<kind>_<hành>.png` và `.json`. Khoảng 16 kind × 5 hành = 80 sprite sheet nhỏ. `LICENSE-pixelfx.txt` được cập nhật liệt kê các effect dùng; `godot/assets/MANIFEST.md` ghi nguồn từng asset theo quy ước dự án.

### 7.3 Hiển thị

- Lớp phát mới trong `battle_view.gd` (hoặc script riêng cạnh `summon_fx.gd`), lọc *nearest*, scale về cỡ phù hợp với đệ tử chibi (sân 900×380).
- Giới hạn số effect hiện cùng lúc (mặc định 12); khi vượt, bỏ effect cũ nhất cùng kind. Effect cùng kind trong cùng một bước trên cùng một mục tiêu gộp thành một.
- Thiếu sprite sheet thì bỏ qua lặng lẽ, không lỗi.

## 8. Giao diện (`main.gd`, `battle_view.gd`)

- **Bảng chọn Trúc Cơ:** hộp thoại 3 thẻ gồm tên, chỉ số mỗi cấp, mô tả Lv3/Lv5 (theo nhịp, không theo phần trăm). Bấm thẻ để chọn.
- **Tab Kĩ năng:** mỗi bị động hiện `Lv x/5`, chỉ số hiện có, trạng thái từng mốc (Lv3, Lv5 đã mở hay chưa). Bị động khác môn ghi "(bản chung, chỉ cộng chỉ số)"; bị động ngũ hành không ghi vậy vì có hiệu ứng đầy đủ.
- **Xem trước hợp thành:** báo mốc sắp mở và cấp tối đa (mục 3.3).
- Icon riêng cho 29 skill chưa làm; hiển thị dùng chữ. Có thể soạn brief gửi Codex sau.

## 9. Đồng bộ tài liệu và cây kĩ năng

- `van-kiep-dac-ta.md`: viết lại mục "Kĩ năng bị động" và "Trúc Cơ"; sửa luật Đan sư; thay công thức công/máu (xoá mọi chỗ ghi "thủ", ví dụ bảng bị động và dòng "Thủ = Σ thủ bị động"); thêm mục hiệu ứng, bộ tích lũy, trần cộng dồn, quy tắc chọn người hồi.
- `cay-ky-nang-dac-ta.md`: kiểm tra các nút `sect.stat` (Bàn Thạch +8 máu Thể tu, Phong Nhận +1 công Kiếm tu, Lôi Động +10% chậm…) không đụng trần mới; không đổi nút nào nếu không va chạm.
- Chú thích trong `data.gd` và `CLAUDE.md` (mục kiến trúc nhắc bảng `PASSIVES` và công cụ `export_skill_fx.mjs`).

## 10. Kiểm thử

Test mới nằm trong `tests/passive_test.gd` (dùng `check(cond, name)`); `tests/sim_test.gd` được cập nhật ở những chỗ luật cũ đổi (Đan sư không còn cố định Hồi Xuân Đan, Trúc Cơ không tự nhận bị động, Hộ Tâm Đan mở ở Lv3).

**Đơn vị theo kiểu hiệu ứng** (mỗi kiểu ở Lv1/Lv3/Lv5, có và không cùng môn, lặp 2 lần cùng seed cho kết quả giống nhau):
`extra_strike`, `bounce`, `chain`, `crit`, `pierce`, `blast`, `stun_on_hit`, `slow_override`, `thorns`, `shield_start`, `dodge`, `regen`, `on_hit_heal`, `bonus_vs_status`, `execute`, `aura_aspd`, `heal_speed`, `heal_targets`, `heal_crit`, `heal_hot`, `heal_dr`, `team_shield_pulse`, `wave_buff`, `on_kill_heal`, `hit_slow_attacker`, `aura_power`, `low_hp_dr`.

**Luật:**
- Bộ tích lũy: 20% kích hoạt đúng ở đòn thứ 5, 10, …; reset đầu đợt.
- Trần cấp 5 khi hợp thành; trần cộng dồn từng kiểu trong `FX_CAPS`.
- `skill_bonus` và `passive_stat_text` đúng với 4 loại chỉ số.
- Trúc Cơ: bảng chọn có đúng 2 skill theo môn + 1 skill theo linh căn; không chứa skill đã sở hữu; skill chọn nhận Lv1; bot chọn skill môn đầu tiên; `skill_rng` không làm lệch kết quả khai quẻ (cùng seed, cùng chuỗi hành động khai quẻ trước và sau khi một đệ tử Trúc Cơ).
- Hợp thành khác môn: học bị động cấp cao nhất (mọi tầng), skill theo môn chỉ chỉ số, `hanh.*` có hiệu ứng.
- Chiêu mộ: `make_unit` rút trong 3 skill Luyện Khí của môn, kể cả Đan sư.
- Hồi máu: chọn người theo tỉ lệ máu thấp nhất, hoà theo `ord`; Hộ Tâm Đan hồi 2 người ở Lv3 và 3 người ở Lv5, theo thứ tự từ thấp lên cao.
- Tương thích: id cũ vẫn hợp lệ trong `PASSIVES`.

**Hình ảnh:** test kiểm tra mọi `vfx kind` mà `PASSIVES` dùng đều có file `skill_<kind>_<hành>.png/.json` (giống `audio_test.gd` cho âm thanh). Việc nhìn hiệu ứng bằng mắt thực hiện bằng `shot.gd`/`ui_shot.gd`, không tự động.

**Cân bằng (`tests/balance.gd`):** chạy bot nhiều seed trước và sau thay đổi, so tỉ lệ thắng. Mục tiêu theo `cay-ky-nang-dac-ta.md`: cây trống khoảng 25–35%, cây đầy không quá 70%. Thêm báo cáo từng skill: số lần được chọn, tỉ lệ thắng khi sở hữu, để phát hiện skill quá mạnh hoặc quá yếu. Số liệu trong mục 4 là giá trị khởi điểm; kết quả đo thực tế ở mục 13.

## 11. Giai đoạn triển khai

Một spec, bốn giai đoạn trong kế hoạch:

1. **Dữ liệu và chỉ số:** `PASSIVES`, 4 loại chỉ số, cấp 5, kho ba tầng, chiêu mộ, hợp thành, test luật.
2. **Hiệu ứng chiến đấu:** các điểm móc trong `battle.gd`, bộ tích lũy, trần cộng dồn, quy tắc hồi máu, test từng kiểu.
3. **Trúc Cơ và giao diện:** `u.choice`, `skill_rng`, bảng chọn, tab Kĩ năng, xem trước hợp thành.
4. **Hình ảnh, cân bằng, tài liệu:** công cụ xuất pixelfx, lớp phát vfx, chạy cân bằng và chỉnh số, đồng bộ tài liệu.

## 12. Rủi ro

- **Cân bằng:** nhiều hiệu ứng cộng dồn có thể làm build vượt trội. Giảm thiểu bằng trần cộng dồn và báo cáo từng skill; số liệu chỉnh sau khi đo.
- **Độ rối hình ảnh:** nhiều effect cùng lúc. Giảm thiểu bằng giới hạn và gộp effect (mục 7.3).
- **Kích thước asset:** khoảng 80 sprite sheet nhỏ thêm vào `godot/assets/fx/`; chấp nhận được, nhưng nếu quá lớn thì chỉ tô màu theo hành cho effect nổi bật.
- **Thay đổi hành vi cũ:** Phân Quang Kiếm, Định Thân Phù, Hộ Tâm Đan mở hiệu ứng ở Lv3 thay vì Lv1; luật Đan sư khởi đầu bị bỏ. Đã được xác nhận trong thiết kế.

## 13. Ghi chú triển khai

Các quyết định và khác biệt phát sinh khi triển khai, để tài liệu khớp code:

1. **Đường lên Trúc Cơ.** `set_pts` (lên Trúc Cơ qua jackpot, đan dược, cửa hàng) cũng tạo bảng chọn Trúc Cơ, không chỉ `merge`. Hàm dùng chung `Game.offer_truc_co(u)` cho cả hai.
2. **Phản sát thương.** `thorns` và `hit_slow_attacker` tính trên sát thương SAU giảm nhưng TRƯỚC khi giáp hấp thụ; giáp nuốt hết đòn vẫn kích hoạt; chỉ NÉ mới không kích hoạt. `PassiveFx.incoming` trả `[]` khi né, ngược lại trả `[sát thương trừ vào máu, sát thương sau giảm trước giáp]`.
3. **Nổ lan Phần Thiên.** Yêu chết do nổ lan Phần Thiên cũng tính là "bị diệt" cho Ất Mộc (`on_kill`).
4. **Giáp cả đội Bách Thảo.** `pulse_next = maxf(pulse_next + every, b.t + every)` để không phát bù sau hồi sinh.
5. **Bạo kích dùng chung bộ tích lũy cho đòn chính và đòn phụ.** Đòn thêm/nảy/lan/xuyên/nổ đều đi qua `strike`, nên khi một đệ tử có cả bạo kích lẫn đòn phụ, số lần bạo kích tính theo mọi đòn gây sát thương, không chỉ đòn chính. Hồi bạo kích: mỗi người được hồi trong một nhịp tiêu một cơ hội.
6. **Đan sư có đòn đánh thường.** Trong game thật Đan sư CÓ đòn đánh thường (cooldown `acd`, điều kiện `u.dmg > 0.0`) song song với nhịp hồi (cooldown `cd`); `aura_aspd` áp lên cooldown đánh/hồi tương ứng. Mọi hiệu ứng "khi đánh" áp dụng cho Đan sư nếu có.
7. **Thứ tự đệ tử.** `begin_battle` sắp xếp lại đệ tử (theo hàng/vị trí); đừng giả định thứ tự khai báo.
8. **Hệ số cửa hàng.** Tốc đánh và hồi máu vẫn nhân thêm hệ số của hệ thống cửa hàng (`shop.eff`) như trước tính năng.
9. **Hiệu ứng pixelfx.** Một số effect gốc bake thân nhân vật nên đã thay: slow → arcane/time-stop, guard → impacts/parry, dodge → spawn/poof, heal_pop → pickups/heart-pickup, aura → holy/sunburst (xem `godot/assets/MANIFEST.md`). Lớp phát `skill_vfx.gd` tính tốc độ theo từng sheet để mỗi lần phát tối đa 1,2s (`MIN_SPEED` 1,6; `MAX_DUR` 1,2).
10. **Kết quả cân bằng (bot, N=300, đo trước/sau).** Cây trống chênh tối đa 0,6 điểm so với baseline (baseline đã thấp hơn mục tiêu 25–35%: 16–20%); cây đầy cao nhất 68%. Bot hiếm chạm Trúc Cơ/Lv3 nên phép đo chỉ chứng minh chưa phá cân bằng, chưa đánh giá độ mạnh từng skill; số liệu từng skill thiên lệch (chỉ tính ván có hợp thành tới Trúc Cơ). Số liệu mục 4 không phải chỉnh.
11. **Trần tốc đánh.** Trần +100% chỉ áp cho tổng `aspd_pct` từ chỉ số skill; `aura_aspd` (Dẫn Lôi) và `heal_speed` (Hồi Xuân Đan) nhân thêm ngoài trần đó.
12. **Phạm vi buff.** `wave_buff` (Canh Kim) và `aura_power` (Ly Hỏa) chỉ nhân vào đòn đánh thường (`strike`) và hồi máu, không nhân vào sát thương chủ động/thần thông (`_cast_active`).
13. **Xem trước hợp thành.** `capped` trong `merge_preview` chỉ báo khi cùng môn.
14. **Ví dụ mục 6 là minh hoạ.** Code dùng khoá `fx3`/`fx5` và bỏ các chỉ số bằng 0 khỏi `stats`.
15. **Chọn Trúc Cơ và làm chậm.** `choose_passive` cộng +1 cấp nếu đã có skill (do hợp thành giữa chừng), không đặt lại Lv1. `PassiveFx.apply_slow` đặt chậm mới khi chậm cũ đã hết hạn, lấy max khi đang chậm, và áp trần `FX_CAPS.slow`.

## Cân bằng sau hợp thành (2026-12-04)

Hợp cùng môn nâng mọi bị động +1 cấp, nên cuối ván mọi bị động trên đệ tử Kết Đan đều Lv5 (bot: 897/897). Đo bằng `tests/passive_power.gd` (đội 4 môn tu vi 6, đếm số lần thắng trên lưới sức yêu; hai cách đo: tăng máu yêu và tăng công yêu): trước khi chỉnh, Lv5 chênh từ +15% (Lăng Ba Vi Bộ) đến +161% (Phân Quang Kiếm). Nguyên nhân chính là công cộng mỗi cấp nhân 5 ở Lv5 trên môn công gốc thấp (Lôi phù sư công 5) và hiệu ứng diện rộng. Đã giảm công/hiệu ứng của Phân Quang, Độc Cô, Thanh Liên, Ngũ Lôi Chính Pháp, Tử Tiêu, Oanh Đỉnh; tăng Lăng Ba, Dẫn Lôi, Quý Thủy, Hộ Tâm Đan (bảng trên đã cập nhật). Sau chỉnh, Lv5 nằm trong khoảng +20% đến +115%. Bot toàn ván gần như không đổi (cây trống 88,3% → 87,3%, cây đầy 99,0%).
