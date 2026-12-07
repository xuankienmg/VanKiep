# Định hình vai 4 môn phái — thiết kế

Ngày: 2026-12-07 · Trạng thái: đã duyệt thiết kế, chờ duyệt spec

## Mục tiêu

Mỗi môn có một vai rõ ràng khi nhìn chỉ số và cách đánh:

| Môn | Vai |
|---|---|
| Lôi phù sư | Khống chế, sát thương khu vực, tốc đánh cao |
| Kiếm tu | Sát thương cao, máu yếu, tốc đánh trung bình |
| Thể tu | Máu nhiều, tốc đánh cao, tầm đánh thấp, công trung bình |
| Đan sư | Độc / hồi máu; buff công hoặc hồi máu theo vùng; đòn đánh mang độc |

Phạm vi: chỉ số gốc + đặc tính bẩm sinh (Lôi, Đan) + thay 5 bị động lệch vai. **Không** đổi thần thông (`active`), tuyệt kỹ (`ult`), cấu trúc cây kĩ năng.

## 1. Chỉ số gốc (`VK.SECT` trong `scripts/data.gd`)

| Môn | hp | dmg | aspd | range | DPS đơn mục tiêu (cũ → mới) |
|---|---|---|---|---|---|
| the | 48 | 4 → **3,5** | 1,0 → **1,25** | 1 | 4,0 → 4,4 |
| kiem | 24 → **22** | 8 → **9** | 0,8 | 4 | 6,4 → 7,2 |
| loi | 26 | 5 → **3,5** | 1,0 → **1,5** | 3 | 5,0 → 5,25 (+ nổ lan) |
| dan | 30 | 3 | 1,0 | 3 | 3,0 (+ độc) |

Trận chạy theo bước 0,1 s và nhịp đánh làm tròn lên bội số 0,1 s, nên tốc nên chọn sao cho 1/tốc là bội 0,1 (Thể 1,25 → 0,8 s; 1,4 cũng ra 0,8 s nên chọn 1,25 cho đúng số hiển thị). Lôi 1,5 → 0,7 s, tức thực tế ~1,43 đòn/giây. Các con số là điểm xuất phát; giá trị cuối do đo `balance.gd` quyết định (xem mục 6).

## 2. Đặc tính bẩm sinh

Núm đặt trong `data.gd` (cạnh các hằng `DAN_*`) dạng `static var`, để test tắt được nổ lan khi kiểm từng bị động và bot cân bằng chỉnh thử:

```
static var LOI_SPLASH_PCT := 0.40 # % sát thương đòn thường lan ra
static var LOI_SPLASH_R := 0.8    # bán kính lan quanh mục tiêu
static var DAN_POISON_PS := 1.5   # độc bẩm sinh mỗi giây (nhân pm như poison_on_hit)
static var DAN_POISON_DUR := 3.0
```

### Lôi — Lôi bạo (nổ lan)

- Trong vòng đánh của `battle.gd` (`step()`, chỗ `if u.sect == "loi":` hiện đặt chậm cho mục tiêu): sau đòn thường, mọi yêu **khác** mục tiêu, còn sống, trong `LOI_SPLASH_R (+ splash_up)` quanh mục tiêu nhận `dmg × (LOI_SPLASH_PCT + splash_up)` qua `PassiveFx.strike` (để khắc hành, giảm sát thương… áp dụng như đòn thường) và đưa vào `ev`.
- Yêu bị lan cũng nhận chậm như mục tiêu chính (`slow_t = 1.0`, cùng `slow_amt`).
- Đòn lan **không** gọi lại `after_attack` (không kích hoạt nảy/chuỗi/nổ của bị động lần nữa) — tránh dây chuyền.
- Ghi sát thương: `ev` đi qua `hit()` nên `Battle.credit` đã được gọi như đòn thường; kiểm tra lại trong test.
- Hình ảnh: một vfx `sk_thunder_blast` theo hành của đệ tử tại mục tiêu khi có ít nhất 1 yêu bị lan (không phát khi không lan, để đỡ rối mắt). Phát qua `PassiveFx.emit(b, "blast", u, tg, 0.5)` (cd 0,5 s để tốc 1,5 đòn/giây không chồng vfx).
- Tất định: không dùng ngẫu nhiên.

### Đan — Độc đan

- Mỗi đòn thường của Đan sư gây độc `DAN_POISON_PS × pm` trong `DAN_POISON_DUR` giây.
- Gộp với bị động `poison_on_hit` (`Mộc Linh Độc Đan`): mức độc của đòn = bẩm sinh + `per_sec` của bị động (cộng, không lấy max); thời gian = max của hai. Môn khác kế thừa `Mộc Linh Độc Đan` chỉ có phần bị động như cũ. Luật với các nguồn độc khác giữ nguyên: làm mới thời gian, lấy mức mạnh hơn, không cộng dồn giữa nhiều lần trúng.
- Cài đặt: tách phần ghi độc trong `PassiveFx` (dòng `for e in fx(u, "poison_on_hit")`) thành hàm `apply_poison(b, u, tg, per_sec, dur)`; đòn thường của Đan gọi một lần với tổng mức.
- Hình ảnh: dùng `emit` sẵn có của `poison_on_hit` (chỉ phát khi đòn có độc).

## 3. Thay bị động lệch vai

Giữ nguyên **id** (không vỡ save, cây kĩ năng, thứ tự phá hoà). Đổi `name` / `stats` / `fx3` / `fx5`:

| Id | Cũ | Mới |
|---|---|---|
| `loi.ho_the` (TC môn) | Lôi Điện Hộ Thể — hp 28, phản đòn | **Chưởng Tâm Lôi** — stats `{aspd_pct: 8, atk: 1}`; fx `splash_up`: Lv3 `{r: 0.3, pct: 0.15}`, Lv5 `{r: 0.6, pct: 0.30}` |
| `loi.loi_hoa` (cây, LK) | Lôi Hỏa Phù — chí mạng | **Lôi Hỏa Phù** — stats `{atk: 2, aspd_pct: 5}`; fx `bonus_vs_status` Lv3 `0.25`, Lv5 `0.50` |
| `loi.loi_nguc` (cây, TC) | Cửu Thiên Lôi Ngục — kết liễu | **Cửu Thiên Lôi Ngục** — stats `{atk: 2, hp: 6}`; fx `stun_on_hit` Lv3 `{rate 0.10, dur 1.0, boss_dur 0.5}`, Lv5 `{rate 0.15, dur 1.2, boss_dur 0.6}` |
| `kiem.van_hoa` (cây, TC) | Vạn Hoa Kiếm Trận — hào quang tốc đánh | **Vạn Hoa Kiếm Trận** — stats giữ `{atk: 3, hp: 8}`; fx `crit` Lv3 `{rate 0.10, mult 2.5}`, Lv5 `{rate 0.20, mult 2.5}` |
| `dan.kim_dan` (cây, TC) | Kim Đan Hộ Thể — giảm sát thương sau khi được hồi | **Bạo Khí Đan Hương** — stats `{hp: 12, heal: 1}`; fx `lo_power` Lv3 `{pct: 0.10}`, Lv5 `{pct: 0.20}` |

Bổ sung sau duyệt (2026-12-07): `kiem.a` **Nhất Kiếm Phá** đổi từ bạo kích ×2 (trùng Vạn Hoa) sang **đòn mở màn** `first_strike`: đòn đầu tiên của mỗi Kiếm tu lên mỗi yêu +`pct` sát thương (Lv1 +40%, Lv3 +120%, Lv5 +200%; ghi dấu `fs_by` trên yêu theo `ord` người đánh, tính cả đòn phụ; vfx `sk_crit_hit`). Stats giữ `{atk: 4}`.

Bổ sung sau duyệt (2026-12-07): **Đan sư bỏ hồi máu mặc định** — `VK.DAN_HEAL_BASE` 6 → 0. Nhịp hồi máu chỉ chạy khi `Game.u_heal(u) > 0`, tức là có bị động/cây/item cộng "hồi máu" (Hồi Xuân Đan, Cam Lộ, Hộ Tâm Đan, Bách Hoa, Bách Thảo, Diệu Đan, Bạo Khí Đan Hương, Ất Mộc/Ly Hỏa…). Đan chỉ có Mộc Linh Độc Đan là Đan độc thuần, không hồi theo nhịp. Panel/tooltip ẩn "Hồi" khi bằng 0. Lò đan (thần thông) vẫn hồi theo vùng như cũ.

### Kiểu hiệu ứng mới

- **`splash_up`** (`r`, `pct`): cộng vào bán kính và % nổ lan bẩm sinh của Lôi. Chỉ có tác dụng với Lôi phù sư (môn khác kế thừa thì không có đòn lan → không tác dụng; mô tả ghi rõ). Trần: bán kính lan tối đa 1,5; % lan tối đa 0,9 (thêm `"splash_pct": 0.9`, `"splash_r": 1.5` vào `FX_CAPS`). Thang theo cấp: `Passives` scale cả `r` và `pct`.
- **`lo_power`** (`pct`): khi lò đan (thần thông Thanh Mộc Đan Lô) của người sở hữu đang cháy, đồng môn trong bán kính lò được `+pct` công. Không cộng dồn giữa nhiều lò của cùng người; nhiều Đan sư khác nhau thì cộng, trần riêng `"lo_power": 0.4` trong `FX_CAPS` (độc lập với `aura_power`). Cài trong `PassiveFx` cùng chỗ tính `aura_power` (đọc vùng lò đang có trong `battle.gd`).
- Cả hai thêm vào `FX_TYPES`, `FX_VFX` (`splash_up` → `sk_thunder_blast`, `lo_power` → `sk_aura`), bảng tham số scale và chữ mô tả trong `passives.gd`.

### Phần đi kèm

- `data/skill_tree.json` `cp.dan_tc`: đổi `name` thành "Truyền: Bạo Khí Đan Hương" và `desc` tương ứng. Chỉ đổi chữ — không đổi chi phí, vị trí, yêu cầu.
- Icon: `loi.ho_the` và `dan.kim_dan` đang có icon mang nghĩa cũ (khiên/hộ thể). Đặt `icon_of` sang `loi.oanh_dinh` và `dan.bach_thao`. Ô atlas của `loi.ho_the` trong `Passives.ICON_ROWS` thay bằng `"-"` (giữ đủ 6 cột); file rời `dan.kim_dan.png` đổi tên thành `dan.kim_dan_cu.png`. Vẽ icon mới ghi vào `docs/TODO.md`.
- Chữ thần thông/tuyệt kỹ không đổi. UI hiện không có chỗ hiển thị đặc tính môn (chỉ tên thần thông) nên không thêm chữ; ghi vào `docs/TODO.md`.

## 4. Không đổi

- Thần thông, tuyệt kỹ, cây kĩ năng (ngoài chữ `cp.dan_tc`), bị động ngũ hành, các bị động khác.
- `battle.gd` vẫn tất định.

## 5. Test

`tests/passive_test.gd`:
- Sửa khối đang dùng `loi.ho_the` làm phản đòn (dòng ~542) → test `splash_up` (bán kính và % lan tăng theo cấp).
- Thêm: Lôi đánh 1 yêu trong cụm 3 yêu → 2 yêu phụ mất máu ≈ 40% đòn và bị chậm; yêu ngoài bán kính không mất máu.
- Thêm: Đan đánh thường không bị động → yêu có `psn = 1.5` trong 3 s; có `dan.doc_dan` Lv5 → `psn = 1.5 + 4.0`.
- Thêm: `dan.kim_dan` Lv5 → đồng môn trong lò đan có công +20%, ra khỏi lò/hết lò thì mất.
- Sửa test tên/kho nếu có kiểm theo tên cũ (`NEW` dòng ~920 chỉ kiểm id → giữ).

`tests/sim_test.gd`: chạy như cũ; sửa kỳ vọng nào phụ thuộc chỉ số gốc cũ (nếu có).

Chạy: `sim_test`, `passive_test`, `fx_test` (vfx mới), `--check-only` các script sửa. Không tự chạy `balance.gd`.

## 6. Cân bằng

Thay đổi này động tới tỉ lệ thắng (hiện 17,3% / 61,0%). Sau khi test xanh: báo người dùng, xin phép chạy `balance.gd` (N nhỏ trước), rồi chỉnh theo skill `balancing-van-kiep` — ưu tiên chỉnh các hằng mới (`LOI_SPLASH_PCT`, `DAN_POISON_PS`) và chỉ số gốc ở mục 1, không đụng núm yêu nếu không cần. Cập nhật `docs/balance.md` và dòng cân bằng trong `CLAUDE.md`.

## 7. Việc sau (ghi `docs/TODO.md`)

- Icon mới cho Chưởng Tâm Lôi và Bạo Khí Đan Hương.
