# Bị động ba cảnh giới — Luyện Khí · Trúc Cơ · Kết Đan

Ngày: 2026-12-15 · Trạng thái: **đề xuất, chờ duyệt** · Liên quan: `2026-12-02-passive-skills-design.md`, `2026-12-11-hop-thanh-binh-canh-design.md`, `2026-12-14-tuyet-ky-chu-dong-design.md`

## 1. Vấn đề

- Bị động Luyện Khí và Trúc Cơ dùng chung kho kiểu hiệu ứng (`VK.FX_TYPES`), chung đường cấp 1–5 (`Passives.fx_at`) và gần như chỉ tác động lên chính người sở hữu. Vì vậy hai tầng chỉ khác ở nhãn.
- Nhiều kiểu hiệu ứng bị lặp giữa hai tầng: `extra_strike` (Độc Cô LK và Long Tượng TC), `stun_on_hit` (Tử Tiêu, Thiết Sơn LK và Lôi Ngục TC), `bonus_vs_status` (Phá Giáp, Lôi Hỏa LK và Phục Ma TC), `low_hp_dr` (Hộ Pháp TC và Hậu Thổ).
- Kết Đan không có lựa chọn nào: chỉ được thần thông cố định theo môn (`VK.SECT.ult`), máu ×1,25, còn tu vi sau đó bị hãm (`PTS_SOFT_RATE`).
- Cấp bị động không phụ thuộc cảnh giới, nên đột phá không mở thêm gì cho bộ bị động.

## 2. Mục tiêu

Mỗi cảnh giới có một vai trò riêng, khác nhau cả về **câu hỏi người chơi phải trả lời** lẫn **phạm vi tác động**:

| Cảnh giới | Vai trò | Người chơi chọn gì | Phạm vi |
|---|---|---|---|
| Luyện Khí | **Căn cơ**: định hình lối đánh | Rút ngẫu nhiên khi chiêu mộ (như hiện tại) | Chỉ bản thân |
| Trúc Cơ | **Biến chất**: đổi cơ chế, liên kết | Chọn: *Hoá* một căn cơ đang có, hay học một công pháp Trúc Cơ, hay công pháp ngũ hành | Bản thân + đồng đội/vị trí + tuyệt kĩ |
| Kết Đan | **Đạo quả**: định hướng cả bộ kĩ năng | Chọn 1 trong 3 thần thông của môn; bị động Lv5 thành Viên Mãn | Toàn trận |

Ngoài phạm vi spec này: cây kĩ năng (ticket khác), con số cân bằng cuối cùng (đo sau mỗi giai đoạn), tuyệt kĩ chủ động mới.

## 3. Luyện Khí — căn cơ

Giữ 4 bị động mỗi môn (3 bị động gốc + 1 bị động mở bằng cây `cp.*_lk`), cách rút giữ nguyên (`Game` chiêu mộ → `VK.pool(sect, "luyen_khi")`).

**Luật mới:**
- Kiểu hiệu ứng của Luyện Khí chỉ được tác động lên bản thân người sở hữu (đòn của họ, máu/khiên của họ). Danh sách trắng: `VK.LK_TYPES` = `regen, shield_start, thorns, stun_on_hit, first_strike, bounce, extra_strike, bonus_vs_status, slow_override, chain, poison_on_hit, heal_speed, heal_hot, heal_crit`.
- Kiểu dùng ở Luyện Khí **không được dùng lại** ở bị động Trúc Cơ môn. Có test kiểm tra hai tập này rời nhau.
- Mỗi bị động Luyện Khí khai báo thêm một bản **Hoá** (mục 4.1). Nội dung bị động Luyện Khí giữ nguyên.

## 4. Trúc Cơ — biến chất

### 4.1 Hoá (cường hoá căn cơ)

Mỗi bị động Luyện Khí có trường `hoa`: một hiệu ứng thêm, **đổi cơ chế** của chính bị động đó chứ không chỉ tăng số.

- Hoá **không chiếm ô bị động** (không tính vào `MAX_PASSIVES`). Hoá được lưu ở `u.hoa: Array[id bị động LK]`.
- Hoá theo cấp của bị động gốc: dữ liệu `hoa.fx3` / `hoa.fx5`, cùng đường nội suy `fx_at`.
- Khi hợp thành, kết quả có Hoá nếu một trong hai người có (phép OR), với điều kiện kết quả còn giữ bị động gốc.
- Bị động kế thừa từ môn khác vẫn có Hoá nếu đã Hoá (theo `effect_active`).

| Môn | Bị động LK | Hoá | Kiểu mới | Hiệu ứng (số khởi điểm Lv3 → Lv5) |
|---|---|---|---|---|
| Thể | Bất Hoại Thể | Bất Hoại Kim Thân | `regen_low` | Dưới 30% máu: hồi máu tự nhiên ×2 → ×3 |
| Thể | Kim Chung Tráo | Chung Minh | `shield_break_stun` | Khiên vỡ thì choáng các yêu trong r 1,0 trong 0,6 → 1,0 s (boss: một nửa) |
| Thể | Thiết Bố Sam | Phản Chấn | `thorns_splash` | Phản đòn lan sang yêu trong r 0,8 với 50% → 80% lượng phản |
| Thể | Thiết Sơn Kháo | Sơn Băng | `stun_vuln` | Yêu bị người này làm choáng nhận thêm 15% → 25% sát thương từ mọi nguồn trong lúc choáng |
| Kiếm | Nhất Kiếm Phá | Kiếm Tâm | `first_strike_reset` | Hạ yêu thì nạp lại đòn mở màn (tối đa 1 → 2 lần mỗi đợt) |
| Kiếm | Phân Quang Kiếm | Quang Ảnh | `bounce_smart` | Nảy thêm 1 lần, ưu tiên yêu ít máu nhất; nảy trúng yêu dưới 30% máu thì ×1,5 → ×2 |
| Kiếm | Độc Cô Cửu Kiếm | Phá Kiếm Thức | `strike_stack` | Mỗi lần đòn phụ trúng cùng một mục tiêu liên tiếp: +10% → +15% sát thương, tối đa 5 lớp, đổi mục tiêu thì mất |
| Kiếm | Phá Giáp Kiếm | Phá Giáp Ấn | `mark_vuln` | Đòn thường gắn ấn phá giáp 3 s: yêu nhận thêm 8% → 15% sát thương từ mọi nguồn; ấn tính là một trạng thái |
| Lôi | Định Thân Phù | Định Thân Ấn | `slow_aspd` | Làm chậm của người này kéo dài thêm 1 s và giảm thêm 20% → 35% tốc đánh của yêu |
| Lôi | Ngũ Lôi Chính Pháp | Liên Hoàn Lôi | `chain_plus` | Lan thêm 1 bước; mỗi bước lan làm chậm 0,5 s |
| Lôi | Tử Tiêu Thần Lôi | Tử Tiêu Lan Điện | `stun_chain` | Khi gây choáng: sét lan sang 1 → 2 yêu gần nhất, choáng một nửa thời gian |
| Lôi | Lôi Hỏa Phù | Lôi Hỏa Tương Sinh | `status_stack` | Thưởng sát thương lên yêu đang bị hiệu ứng được cộng thêm theo từng trạng thái (chậm, choáng, độc, ấn): +8% → +12% mỗi trạng thái |
| Đan | Hồi Xuân Đan | Diệu Thủ | `heal_low_bonus` | Hồi cho người dưới 35% máu được ×1,5 → ×2 |
| Đan | Mộc Linh Độc Đan | Độc Bạo | `poison_spread` | Yêu đang trúng độc của người này chết thì độc lan sang các yêu trong r 0,8 (độc mới, thời gian đầy) |
| Đan | Cam Lộ Ngọc Dịch | Cam Lộ Trùng Dịch | `hot_stack` | Hồi theo thời gian cộng dồn 2 → 3 lớp trên cùng một người |
| Đan | Diệu Đan Bạo Phát | Đan Hộ Thân | `overheal_shield` | Phần dư của lần hồi bạo kích biến thành khiên 50% → 100% (trần 20% máu tối đa của người nhận) |

### 4.2 Công pháp Trúc Cơ môn

Công pháp Trúc Cơ môn **không được** chỉ là thêm một xác suất kích hoạt cho bản thân. Mỗi công pháp phải thuộc một trong ba nhóm:

- **Đổi hình đòn:** đổi hình dạng hoặc phạm vi đòn đánh/lần hồi (xuyên, nổ, nhiều mục tiêu).
- **Trận vị:** tính theo vị trí, đồng đội đứng gần hoặc đồng môn (`kin_bond`: mỗi đồng môn trong bán kính r cộng chỉ số, có trần).
- **Tuyệt kĩ:** thay đổi tuyệt kĩ chủ động của chính người đó (hồi chiêu, nạp năng lượng, hiệu ứng khi ra chiêu).

Mỗi môn có 4 công pháp (3 gốc + 1 mở bằng cây `cp.*_tc`). Bảng dưới gồm cả những bị động giữ nguyên và những bị động làm lại:

| Môn | Công pháp | Nhóm | Trạng thái | Kiểu | Hiệu ứng (Lv3 → Lv5) |
|---|---|---|---|---|---|
| Thể | Long Tượng Bát Nhã Công | Trận vị | **Làm lại** (trước là `extra_strike`) | `guard_behind` | Đồng đội đứng sau lưng (pos nhỏ hơn, lệch độ sâu ≤ 0,6, trong r 1,5) giảm 15% → 25% sát thương nhận |
| Thể | Dịch Cân Kinh | Tuyệt kĩ | **Làm lại** (trước là `on_hit_heal`) | `tk_cast_heal` | Ra tuyệt kĩ thì hồi 10% → 18% máu tối đa và nhận khiên cùng lượng |
| Thể | Kim Cang Phục Ma Công | Trận vị | **Làm lại** (trước là `bonus_vs_status`) | `kin_bond` | Mỗi Thể tu khác trong r 1,5: +6% → +10% công và giảm sát thương, tối đa 3 người |
| Thể | Hộ Pháp Kim Thân (cây) | Tuyệt kĩ | **Làm lại** (trước là `low_hp_dr`) | `tk_charge_on_hurt` | Mỗi lần mất 10% máu: hồi chiêu tuyệt kĩ giảm 0,4 → 0,7 s |
| Kiếm | Thanh Liên Kiếm Ca | Đổi hình đòn | Giữ | `pierce` | Như hiện tại |
| Kiếm | Lăng Ba Vi Bộ | Trận vị | **Làm lại** (trước là `dodge`) | `alone_bonus` | Không có đồng đội nào trong r 1,0: +20% → +40% né và +15% → +25% tốc đánh |
| Kiếm | Tru Tiên Kiếm Ý | Tuyệt kĩ | **Làm lại** (trước là `execute`) | `tk_execute` | Tuyệt kĩ hạ ngay yêu thường dưới 20% → 30% máu; mỗi yêu bị hạ bằng tuyệt kĩ hoàn 15% → 25% hồi chiêu |
| Kiếm | Vạn Hoa Kiếm Trận (cây) | Trận vị | **Làm lại** (trước là `crit`) | `kin_bond` | Mỗi Kiếm tu khác trong r 2,0: +5% → +8% tỉ lệ bạo kích (bạo ×2,5), tối đa 3 người |
| Lôi | Ngũ Lôi Oanh Đỉnh | Đổi hình đòn | Giữ | `blast` | Như hiện tại |
| Lôi | Dẫn Lôi Quyết | Trận vị | Giữ | `aura_aspd` | Như hiện tại |
| Lôi | Chưởng Tâm Lôi | Tuyệt kĩ | **Làm lại** (trước là `splash_up`) | `tk_charge_stacks` | Mỗi đòn thường nạp 1 lôi ấn (tối đa 10); tuyệt kĩ dùng hết ấn, mỗi ấn +5% → +8% sát thương tuyệt kĩ |
| Lôi | Cửu Thiên Lôi Ngục (cây) | Trận vị | **Làm lại** (trước là `stun_on_hit`) | `kin_link` | Hai Lôi phù sư cách nhau ≤ 2,5: mỗi 1 s, sét nối giữa hai người gây 30% → 50% công cho mọi yêu nằm trên đường nối (mỗi cặp chỉ tính một lần) |
| Đan | Hộ Tâm Đan | Đổi hình đòn | Giữ | `heal_targets` | Như hiện tại |
| Đan | Bách Hoa Mê Hương | Trận vị | Giữ | `weaken_aura` | Như hiện tại |
| Đan | Bách Thảo Quyết | Trận vị | Giữ | `team_shield_pulse` | Như hiện tại |
| Đan | Bạo Khí Đan Hương (cây) | Tuyệt kĩ | **Làm lại** (trước là `lo_power`) | `tk_ally_cdr` | Khi Đan sư ra tuyệt kĩ: đồng đội trong r 2,0 giảm 1,0 → 1,8 s hồi chiêu tuyệt kĩ |

Công pháp ngũ hành (`truc_co_hanh`) giữ nguyên. Riêng `low_hp_dr` của Hậu Thổ không còn bị trùng sau khi làm lại Hộ Pháp.

Chỉ số cộng thêm (`stats`: `heal` / `aspd_pct`) của các công pháp giữ nguyên. Công pháp làm lại cũng giữ trường `stats` cũ để không làm lệch số đo.

### 4.3 Bảng chọn khi đột phá Trúc Cơ

`Passives.offer(u, rng, unlocked, extra)` trả về (theo thứ tự):

1. **Hoá:** id `"hoa:<id LK>"`, rút ngẫu nhiên một bị động Luyện Khí **cùng môn** mà u đang có và chưa Hoá. Nếu không có thì thẻ này được thay bằng một công pháp Trúc Cơ môn.
2. **1 công pháp Trúc Cơ môn** chưa sở hữu, cộng thêm `extra` (từ `offer_add` của cây).
3. **Công pháp ngũ hành** đúng linh căn, nếu chưa sở hữu.

Mặc định vẫn là 3 thẻ như hiện tại. Đổi lại (`reroll_offer`) thì rút lại cả thẻ Hoá lẫn thẻ công pháp. Chọn Hoá thì không gọi bảng giữ/thay (`swap`), vì Hoá không chiếm ô.

## 5. Kết Đan — đạo quả

### 5.1 Chọn thần thông

`VK.SECT[*].ult` được thay bằng bảng `VK.ULTS` (mỗi môn 3 thần thông). Đệ tử lưu thần thông đã chọn ở `u.ult: String` (rỗng nếu chưa chọn). Trong `battle.gd`, cờ `u.ult` (bool) được thay bằng id thần thông.

Khi đột phá lên Kết Đan, `Game.offer_ket_dan(u)` đặt `u.choice = ["ult:<id>", ...]` gồm cả 3 thần thông của môn. Màn chọn dùng chung lớp phủ với bảng chọn Trúc Cơ (`ui_result._render_choice`). Nếu đột phá thẳng từ Luyện Khí lên Kết Đan trong một lần hợp thành thì hiện bảng Trúc Cơ trước, bảng Kết Đan sau.

| Môn | Thần thông | Trạng thái | Hiệu ứng (số khởi điểm) |
|---|---|---|---|
| Thể | Kim Thân Bất Diệt | Giữ | Như hiện tại |
| Thể | Bàn Thạch Trấn Địa | Mới | Mỗi 8 s (từ giây 3): giẫm đất, choáng 1,0 s các yêu trong r 1,2 (boss 0,5 s) và gây sát thương bằng 8% máu tối đa của Thể tu |
| Thể | Hộ Giáo Pháp Tướng | Mới | Đồng đội trong r 1,5 chuyển 25% sát thương nhận sang Thể tu; Thể tu giảm 30% sát thương nhận |
| Kiếm | Vạn Kiếm Quy Tông | Giữ | Như hiện tại |
| Kiếm | Nhất Kiếm Đoạn Hồn | Mới | Mỗi 6 s: chém yêu nhiều máu nhất trong tầm với ×4 công |
| Kiếm | Kiếm Vực | Mới | Yêu trong tầm của Kiếm tu nhận thêm 20% sát thương từ mọi nguồn |
| Lôi | Thiên Lôi Dẫn | Giữ | Như hiện tại |
| Lôi | Lôi Kiếp | Mới | Mỗi 8 s (từ giây 4): sét đánh 3 yêu nhiều máu nhất toàn sân, mỗi tia 15 × hệ số tu vi |
| Lôi | Lôi Bạo Thể | Mới | Đòn thường luôn nổ lan Lôi bạo (`VK.LOI_SPLASH_*`) với bán kính ×2 và +40% tốc đánh |
| Đan | Cửu Chuyển Hoàn Hồn Đan | Giữ | Như hiện tại |
| Đan | Vạn Linh Đan Hải | Mới | Mỗi 10 s (từ giây 5): hồi 20% máu tối đa cho toàn đội |
| Đan | Độc Kinh | Mới | Độc của Đan sư cộng dồn tối đa 3 lớp; yêu chết khi đang trúng độc hồi 3% máu tối đa cho đồng đội trong r 1,5 |

Máu ×1,25 khi Kết Đan giữ nguyên. Thống kê `stats.ket_dan` ghi tên thần thông đã chọn (ghi lúc chọn, không ghi lúc đột phá).

Khi hợp thành: nếu đích đã có `ult` thì giữ của đích; nếu đích chưa có mà nguồn có thì lấy của nguồn; nếu cả hai đều chưa có mà kết quả lên Kết Đan thì mở bảng chọn.

### 5.2 Viên Mãn

Khi người sở hữu đã Kết Đan, mọi bị động **Lv5** của họ thành **Viên Mãn**:

- Trường sức mạnh chính (`PRIMARY`) ×`VK.VIEN_MAN_K` (mặc định 1,25), vẫn chịu trần `FX_CAPS`.
- Bị động Luyện Khí chưa Hoá được Hoá miễn phí (lấy hiệu ứng Hoá ở mức Lv5).

Cách làm này không cần thêm dữ liệu mới, chỉ dùng lại phần Hoá đã có. Khung bị động trên UI có viền vàng và ghi chữ "Viên Mãn".

### 5.3 Bình cảnh cấp bị động (núm, mặc định bật)

`Game.PASSIVE_LV_CAP := [3, 5, 5]` theo cảnh giới. Cấp lưu trong `u.skills` vẫn tăng khi hợp thành như cũ, nhưng cấp **có hiệu lực** là `min(cấp, PASSIVE_LV_CAP[realm])`. UI hiện "Lv5 (hiệu lực Lv3)". Đặt `[5, 5, 5]` là tắt núm.

Mục đích: lên Trúc Cơ mở khoá cấp 4–5, nên đột phá có giá trị rõ ràng. Núm này làm yếu đầu ván nên phải đo lại cân bằng.

## 6. Thay đổi dữ liệu và code

| File | Thay đổi |
|---|---|
| `scripts/data.gd` | `PASSIVES[lk].hoa = {name, fx3, fx5}`; làm lại 8 công pháp Trúc Cơ môn; thêm `LK_TYPES`; thêm các kiểu mới vào `FX_TYPES` / `FX_VFX` / `FX_CAPS`; thêm bảng `ULTS`; bỏ `SECT.ult` (hoặc trỏ tới thần thông mặc định); thêm `VIEN_MAN_K` |
| `scripts/passives.gd` | `effects(u)` cộng thêm Hoá, áp Viên Mãn và cấp hiệu lực; `offer` thêm thẻ Hoá; `offer_ket_dan`; chữ mô tả cho Hoá và thần thông (`summary`, `tooltip`, `PRIMARY` cho kiểu mới) |
| `scripts/passive_fx.gd` | Móc cho các kiểu mới (`after_attack`, `incoming`, `on_kill`, `tick`); các móc tuyệt kĩ (`tk_cast_heal`, `tk_charge_*`, `tk_execute`, `tk_ally_cdr`) gọi từ `actives.gd` |
| `scripts/actives.gd` | Gọi móc bị động khi ra chiêu hoặc hạ yêu bằng tuyệt kĩ; điều chỉnh hồi chiêu từ bên ngoài |
| `scripts/battle.gd` | `u.ult` đổi thành id thần thông; thêm nhánh cho 8 thần thông mới; `kin_link` / `guard_behind` cần truy vấn vị trí đồng đội |
| `scripts/game.gd` | `u.hoa`, `u.ult`; chọn thẻ `hoa:` / `ult:` trong hàm chọn bị động; quy tắc hợp thành cho Hoá và thần thông; `offer_ket_dan`; `PASSIVE_LV_CAP`; `stats.ket_dan` |
| `scripts/ui/ui_result.gd`, `ui_play.gd` | Thẻ Hoá (biểu tượng của bị động gốc + dấu "Hoá"), thẻ thần thông, viền Viên Mãn, chữ "hiệu lực Lv3" |
| `scripts/battle_view.gd` / `skill_vfx.gd` | Hình cho 8 thần thông mới; dùng lại sheet pixelfx có sẵn trước (`sk_*`, `atk_*`), vẽ riêng sau |
| `tests/bot.gd` | Chọn Hoá nếu có, không thì công pháp đầu tiên; thần thông: chọn cái đầu tiên (giữ số đo cũ so được), có cờ để chọn ngẫu nhiên khi đo |
| `docs/balance.md`, `CLAUDE.md` | Cập nhật sau mỗi giai đoạn |

Lưu (`user://profile.json`) không bị ảnh hưởng vì đây là trạng thái trong một ván.

## 7. Test

- `passive_test`:
  - Mỗi bị động LK có `hoa` với `fx3`/`fx5` hợp lệ.
  - Kiểu LK nằm trong `LK_TYPES` và rời với tập kiểu của Trúc Cơ môn.
  - `offer` có thẻ Hoá đứng đầu khi có bị động LK cùng môn chưa Hoá, và không có thẻ Hoá khi không còn.
  - Chọn Hoá không chiếm ô bị động.
  - Hợp thành: Hoá theo phép OR; Viên Mãn ×1,25 và Hoá miễn phí; cấp hiệu lực theo `PASSIVE_LV_CAP`.
  - Mỗi kiểu mới có một ca hiệu ứng trong trận.
- `active_test`: các móc tuyệt kĩ (hồi khi ra chiêu, nạp/giảm hồi chiêu, kết liễu, giảm hồi chiêu cho đồng đội).
- `sim_test`:
  - Mỗi môn có 3 thần thông và đột phá Kết Đan mở bảng chọn.
  - Luyện Khí lên thẳng Kết Đan thì hiện 2 bảng theo đúng thứ tự.
  - Quy tắc hợp thành cho `ult`.
  - Mỗi thần thông mới có một ca.
  - Battle vẫn tất định.
- `fx_test` / `audio_test`: mọi thần thông và kiểu mới đều có vfx/sfx (hoặc khai báo cố ý không có).

## 8. Triển khai theo giai đoạn

Mỗi giai đoạn chơi được và test được riêng. Sau mỗi giai đoạn nên đo lại `balance.gd` (chỉ chạy khi người dùng đồng ý).

1. **Kết Đan đạo quả:** `ULTS`, bảng chọn, 8 thần thông mới, bot. Đây là chỗ đang thiếu nhiều nhất.
2. **Trúc Cơ biến chất:** Hoá cho 16 bị động LK, làm lại 8 công pháp, bảng chọn mới, luật rời nhau giữa LK/TC.
3. **Viên Mãn và bình cảnh cấp:** áp hệ số, Hoá miễn phí, `PASSIVE_LV_CAP`, UI.

## 9. Câu hỏi mở

- Bảng chọn Trúc Cơ nên có 3 thẻ (1 Hoá + 1 công pháp + ngũ hành) hay 4 thẻ (1 Hoá + 2 công pháp + ngũ hành)? Spec đang chọn 3 thẻ để UI không phải đổi.
- `kin_link` (sét nối hai Lôi phù sư) cần thêm vfx đường sét liên tục. Nếu tốn công quá thì đổi sang `kin_bond` (+tốc đánh mỗi đồng môn).
- Có bật `PASSIVE_LV_CAP` ngay ở giai đoạn 3 không, hay để núm tắt cho tới khi đo xong?
- Thần thông có cần lên cấp không (ví dụ khi hai đệ tử Kết Đan cùng thần thông hợp thành)? Spec hiện chưa có.
