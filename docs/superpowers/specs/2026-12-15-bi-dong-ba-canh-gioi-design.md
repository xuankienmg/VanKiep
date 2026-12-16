# Ba cảnh giới và chọn thẻ đột phá (Boon) — Luyện Khí · Trúc Cơ · Kết Đan

Ngày: 2026-12-15 (sửa 2026-12-16: thêm hệ chọn thẻ đột phá) · Trạng thái: **đề xuất, chờ duyệt** · Liên quan: `2026-12-02-passive-skills-design.md`, `2026-12-11-hop-thanh-binh-canh-design.md`, `2026-12-14-tuyet-ky-chu-dong-design.md`

## 1. Vấn đề

- Bị động Luyện Khí và Trúc Cơ dùng chung kho kiểu hiệu ứng (`VK.FX_TYPES`), chung đường cấp 1–5 (`Passives.fx_at`) và gần như chỉ tác động lên chính người sở hữu. Vì vậy hai tầng chỉ khác ở nhãn.
- Nhiều kiểu hiệu ứng bị lặp giữa hai tầng: `extra_strike` (Độc Cô LK và Long Tượng TC), `stun_on_hit` (Tử Tiêu, Thiết Sơn LK và Lôi Ngục TC), `bonus_vs_status` (Phá Giáp, Lôi Hỏa LK và Phục Ma TC), `low_hp_dr` (Hộ Pháp TC và Hậu Thổ).
- Kết Đan không có lựa chọn nào: chỉ được thần thông cố định theo môn (`VK.SECT.ult`), máu ×1,25, còn tu vi sau đó bị hãm (`PTS_SOFT_RATE`).
- Tuyệt kĩ chủ động chỉ lên cấp khi hợp thành với người cùng chiêu; đột phá không làm gì cho tuyệt kĩ.
- Cấp bị động không phụ thuộc cảnh giới, nên đột phá không mở thêm gì cho bộ bị động.

## 2. Mục tiêu

- **Mỗi lần đột phá là một khoảnh khắc chọn thẻ** (Boon): đột phá Trúc Cơ và đột phá Kết Đan, mỗi lần được **2 lượt chọn**:
  1. **Lượt tuyệt kĩ**: chọn 1 trong 3 thẻ gồm Tăng lực, Hoá, Đổi chiêu.
  2. **Lượt bị động**: chọn 1 trong 3 thẻ bị động mới.
- Mỗi cảnh giới có một vai trò riêng:

| Cảnh giới | Vai trò | Có được gì | Phạm vi bị động |
|---|---|---|---|
| Luyện Khí | **Căn cơ**: định hình lối đánh | 1 bị động LK và 1 tuyệt kĩ, rút ngẫu nhiên khi chiêu mộ (như hiện tại) | Chỉ bản thân |
| Trúc Cơ | **Biến chất**: đổi cơ chế, liên kết | Lượt tuyệt kĩ + lượt bị động (công pháp Trúc Cơ, ngũ hành) | Bản thân + đồng đội/vị trí + tuyệt kĩ |
| Kết Đan | **Đạo quả**: định hướng cả bộ kĩ năng | Lượt tuyệt kĩ + lượt bị động (chọn 1 trong 3 thần thông); bị động Lv5 thành Viên Mãn | Toàn trận |

**Ngoài phạm vi spec này:**
- Cây kĩ năng (ticket khác).
- Con số cân bằng cuối cùng (đo sau mỗi giai đoạn).
- Tuyệt kĩ bậc mới có hình vẽ mới. Thẻ Đổi chiêu chỉ đổi giữa 3 chiêu sẵn có của môn (mục 9).
- Hoá cho bị động Luyện Khí (bản trước của spec). Đã chuyển sang `docs/TODO.md`; hệ này chỉ Hoá tuyệt kĩ.

## 3. Hệ chọn thẻ đột phá (Boon)

### 3.1 Luồng

- Khi đệ tử lên cảnh giới mới (`realm` từ 0 lên 1, hoặc từ 1 lên 2; do hợp thành hay `add_pts`), `Game` đưa vào hàng đợi của đệ tử đó **2 lượt**: `{"kind": "tk", "cards": [...]}` rồi `{"kind": "pas", "cards": [...]}`. Hàng đợi lưu ở `u.boons: Array`, thay cho `u.choice`.
- Nếu Luyện Khí lên thẳng Kết Đan trong một lần hợp thành thì có 4 lượt: 2 lượt Trúc Cơ trước, 2 lượt Kết Đan sau. Thẻ của lượt sau chỉ được rút khi lượt trước đã chọn xong, vì thẻ phụ thuộc lựa chọn trước (ví dụ đã Hoá thì không còn thẻ Hoá).
- Còn lượt chưa chọn thì không bắt đầu trận được (`can_begin_battle()` sai, như `pending` hiện nay). Lớp phủ hiện lần lượt từng đệ tử, từng lượt (dùng chung khung với bảng chọn Trúc Cơ ở `ui_result`).
- Đổi lại thẻ (`reroll_offer`, có giới hạn theo cây) áp dụng cho lượt đang hiện.
- Lượt bị động đẩy số bị động vượt `MAX_PASSIVES` thì mở bảng giữ/thay (`u.swap`) như hiện nay.
- Luồng ngẫu nhiên: thẻ tuyệt kĩ rút bằng `tk_rng`, thẻ bị động rút bằng `skill_rng`, để bàn chiêu mộ và tiệm giữ nguyên chuỗi số khi có seed.

### 3.2 Lượt tuyệt kĩ: 3 thẻ

Thẻ luôn theo thứ tự: **Tăng lực · Hoá · Đổi chiêu**.

| Thẻ | Id | Tác dụng |
|---|---|---|
| **Tăng lực** | `tkb:<buff>` | Rút ngẫu nhiên 1 trong các buff đệ tử chưa có (bảng dưới). Buff gắn vào đệ tử (`u.tk_buffs`), áp cho mọi chiêu đệ tử dùng, kể cả sau khi đổi chiêu. |
| **Hoá** | `tkh` | Tuyệt kĩ hiện tại đổi cơ chế (mục 3.3). Lưu `u.tk_hoa = true`. Đã Hoá rồi thì thẻ này thay bằng một thẻ Tăng lực thứ hai (buff khác). |
| **Đổi chiêu** | `tks:<id tk>` | Rút 1 trong 2 chiêu còn lại của môn. Đổi sang chiêu đó với cấp mới = `min(tk_lv + 1, TK_MAX_LV)`. Buff giữ nguyên; Hoá mất (`tk_hoa = false`) vì Hoá gắn với chiêu cũ. |

Buff tuyệt kĩ (`VK.TK_BUFFS`; mỗi buff chỉ có một lần trên một đệ tử, nên cả ván một đệ tử có nhiều nhất 2 buff):

| Buff | Id | Tác dụng (số khởi điểm) |
|---|---|---|
| Thăng Cấp | `lv` | +1 cấp tuyệt kĩ. Chỉ rút được khi chưa tới `TK_MAX_LV`. |
| Tốc Thành | `cd` | Hồi chiêu −20%; lần ra chiêu đầu đợt sớm hơn 1 s (`first`). |
| Uy Lực | `pow` | +30% sát thương / lượng hồi / khiên / độ suy yếu của tuyệt kĩ. |
| Quảng Vực | `area` | +25% bán kính, thời gian tồn tại, và +1 số mục tiêu với chiêu có `n`. |

Hợp thành:
- Kết quả giữ tuyệt kĩ của đích như hiện nay.
- Buff là hợp của hai bên (không trùng), nhiều nhất 2 buff. Dư thì giữ buff của đích.
- `tk_hoa` là OR nếu hai bên cùng chiêu; khác chiêu thì giữ Hoá của đích.

### 3.3 Hoá tuyệt kĩ

Mỗi tuyệt kĩ có trường `hoa` trong `VK.ACTIVES`: tên mới và tham số mới. Hoá **đổi cơ chế** chiêu, không chỉ tăng số. Hình vẽ ưu tiên dùng lại cảnh có sẵn (`tk_scene.gd`): phát lại cảnh, bám theo mục tiêu, hoặc thêm một nhịp phụ. Nhịp phụ **không đóng băng trận** lần nữa.

| Tuyệt kĩ | Hoá | Cơ chế mới (số khởi điểm) | Hình |
|---|---|---|---|
| Sư Tử Hống | Hống Chấn Tam Giới | Gầm lần hai sau 0,6 s, gây 50% sát thương, choáng 0,4 s | Phát lại sóng gầm, không đóng băng |
| Bất Động Minh Vương | Minh Vương Phản Chấn | Khi giáp vỡ hoặc hết hạn: nổ trong r 1,2, gây sát thương bằng 50% tổng lượng giáp đã đỡ | Chuông vỡ, dùng lại hình tan chuông |
| Long Trảo | Long Hành | Lao xuyên qua, đánh mọi yêu trên đường lao (đủ sát thương) thay vì chỉ một mục tiêu | Giữ cảnh lao, thêm vệt trúng dọc đường |
| Lưu Tinh Nhất Kiếm | Lưu Tinh Vũ | Chia thành 3 kiếm vào 3 yêu nhiều máu nhất, mỗi kiếm 55% | Cảnh phi kiếm phát 3 lần lệch nhịp |
| Đại Canh Kiếm Trận | Kiếm Trận Di Hình | Trận bám theo yêu bị nhắm (di chuyển theo nó) thay vì đứng yên | Trận ấn đi theo toạ độ yêu |
| Lục Mạch Thần Kiếm | Lục Mạch Quy Nhất | 6 đạo dồn vào một mục tiêu; đạo cuối ×2 nếu cả 6 đều trúng | Giữ cảnh, đổi đích các tia |
| Tịch Tà Thần Lôi | Lôi Võng Lan | Yêu dính lưới chết thì lưới bắn sang 1 yêu gần (r 1,5), còn nửa thời gian | Sét nối, dùng lại `_lt_bolt` |
| Lôi Trận | Lôi Trận Hấp Dẫn | Mỗi nhịp kéo yêu trong trận về tâm 0,3 (boss 0,1) | Giữ cảnh trận |
| Ngự Lôi Chân Quyết | Song Lôi | Giáng thêm tia thứ hai vào yêu nhiều máu nhất khác, 60% sát thương | Phát thêm cột sét, không đóng băng |
| Đại Hoàn Đan | Đại Hoàn Lưu Chuyển | Người được buff hồi thêm 2% máu/s; khi hết hạn, buff lan sang 1 đồng đội kề bên với một nửa thời gian | Khí bao người tái hiện ở người mới |
| Tụ Linh Trận | Tụ Linh Phản Sát | Yêu trong trận mất máu bằng 50% lượng hồi mỗi nhịp | Giữ cảnh trận, thêm số sát thương |
| Thập Hương Nhuyễn Cân Tán | Nhuyễn Cân Thực Cốt | Yêu bị suy yếu còn nhận thêm 15% sát thương từ mọi nguồn | Giữ khói hương, đổi màu yêu |

### 3.4 Lượt bị động: chọn 1 trong 3 thẻ bị động mới

| Đột phá | 3 thẻ |
|---|---|
| Trúc Cơ | 2 công pháp Trúc Cơ môn chưa sở hữu (`VK.pool(sect, "truc_co_mon")`, rút ngẫu nhiên) + công pháp ngũ hành đúng linh căn (nếu chưa có thì thêm thẻ công pháp môn). `offer_add` của cây thêm thẻ công pháp môn. Luật giống bảng chọn Trúc Cơ hiện nay. |
| Kết Đan | 3 thần thông của môn (mục 5.1). Thần thông là bị động tự kích hoạt, không chiếm ô bị động. |

Hết thẻ (đã sở hữu đủ) thì lượt bị động bị bỏ qua.

## 4. Bị động theo cảnh giới

### 4.1 Luyện Khí: căn cơ

Giữ 4 bị động mỗi môn (3 bị động gốc + 1 bị động mở bằng cây `cp.*_lk`), cách rút giữ nguyên.

**Luật mới:**
- Kiểu hiệu ứng của Luyện Khí chỉ được tác động lên bản thân người sở hữu. Danh sách trắng `VK.LK_TYPES` = `regen, shield_start, thorns, stun_on_hit, first_strike, bounce, extra_strike, bonus_vs_status, slow_override, chain, poison_on_hit, heal_speed, heal_hot, heal_crit`.
- Kiểu dùng ở Luyện Khí **không được dùng lại** ở công pháp Trúc Cơ môn. Có test kiểm tra hai tập này rời nhau.

### 4.2 Trúc Cơ: công pháp môn biến chất

Công pháp Trúc Cơ môn **không được** chỉ là thêm một xác suất kích hoạt cho bản thân. Mỗi công pháp phải thuộc một trong ba nhóm:

- **Đổi hình đòn:** đổi hình dạng hoặc phạm vi đòn đánh/lần hồi (xuyên, nổ, nhiều mục tiêu).
- **Trận vị:** tính theo vị trí, đồng đội đứng gần hoặc đồng môn (`kin_bond`: mỗi đồng môn trong bán kính r cộng chỉ số, có trần).
- **Tuyệt kĩ:** thay đổi tuyệt kĩ của chính người đó (hồi chiêu, nạp năng lượng, hiệu ứng khi ra chiêu). Nhóm này cộng dồn với buff/Hoá của lượt tuyệt kĩ.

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

- Công pháp ngũ hành (`truc_co_hanh`) giữ nguyên. Riêng `low_hp_dr` của Hậu Thổ không còn bị trùng sau khi làm lại Hộ Pháp.
- Chỉ số cộng thêm (`stats`: `heal` / `aspd_pct`) của công pháp giữ nguyên. Công pháp làm lại cũng giữ trường `stats` cũ để không làm lệch số đo.

## 5. Kết Đan: đạo quả

### 5.1 Thần thông (thẻ của lượt bị động Kết Đan)

`VK.SECT[*].ult` được thay bằng bảng `VK.ULTS` (mỗi môn 3 thần thông). Đệ tử lưu thần thông đã chọn ở `u.ult: String` (rỗng nếu chưa chọn). Trong `battle.gd`, cờ `u.ult` (bool) được thay bằng id thần thông.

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

- Máu ×1,25 khi Kết Đan giữ nguyên.
- Thống kê `stats.ket_dan` ghi tên thần thông đã chọn (ghi lúc chọn, không ghi lúc đột phá).
- Hợp thành: nếu đích đã có `ult` thì giữ của đích; nếu đích chưa có mà nguồn có thì lấy của nguồn; nếu cả hai đều chưa có mà kết quả lên Kết Đan thì có lượt chọn.

### 5.2 Viên Mãn

Khi người sở hữu đã Kết Đan, mọi bị động **Lv5** của họ thành **Viên Mãn**: trường sức mạnh chính (`PRIMARY`) ×`VK.VIEN_MAN_K` (mặc định 1,25), vẫn chịu trần `FX_CAPS`. Khung bị động trên UI có viền vàng và ghi chữ "Viên Mãn".

### 5.3 Bình cảnh cấp bị động (núm, mặc định bật)

`Game.PASSIVE_LV_CAP := [3, 5, 5]` theo cảnh giới. Cấp lưu trong `u.skills` vẫn tăng khi hợp thành như cũ, nhưng cấp **có hiệu lực** là `min(cấp, PASSIVE_LV_CAP[realm])`. UI hiện "Lv5 (hiệu lực Lv3)". Đặt `[5, 5, 5]` là tắt núm.

Mục đích: lên Trúc Cơ mở khoá cấp 4–5. Núm này làm yếu đầu ván nên phải đo lại cân bằng.

## 6. Thay đổi dữ liệu và code

| File | Thay đổi |
|---|---|
| `scripts/data.gd` | `TK_BUFFS`; `ACTIVES[*].hoa`; làm lại 8 công pháp Trúc Cơ môn; `LK_TYPES`; kiểu mới trong `FX_TYPES` / `FX_VFX` / `FX_CAPS`; bảng `ULTS` (bỏ `SECT.ult` hoặc trỏ tới thần thông mặc định); `VIEN_MAN_K` |
| `scripts/game.gd` | `u.boons` (thay `u.choice`), `u.tk_buffs`, `u.tk_hoa`, `u.ult`; `queue_boons(u, realm)` gọi khi đột phá (thay `offer_truc_co`); `pick_boon(unit_id, card)`; `reroll_offer` theo lượt; `pending_choice_ids` đọc `u.boons`; quy tắc hợp thành cho buff/Hoá/thần thông; `PASSIVE_LV_CAP`; `stats.ket_dan` |
| `scripts/passives.gd` | `offer` thành `offer_pas(u, realm, ...)` (Trúc Cơ: công pháp + ngũ hành; Kết Đan: thần thông); Viên Mãn và cấp hiệu lực trong `effects`; chữ mô tả thần thông |
| `scripts/actives.gd` | `offer_tk(u, rng)` (Tăng lực/Hoá/Đổi chiêu); áp buff (`cd`, `pow`, `area`) và nhánh Hoá trong `try_cast`/`tick`; gọi móc bị động khi ra chiêu hoặc hạ yêu bằng tuyệt kĩ; chữ mô tả thẻ |
| `scripts/passive_fx.gd` | Móc cho kiểu mới của công pháp Trúc Cơ và móc tuyệt kĩ |
| `scripts/battle.gd` | `u.ult` đổi thành id; nhánh cho 8 thần thông mới; `kin_link` / `guard_behind` cần truy vấn vị trí đồng đội |
| `scripts/ui/ui_result.gd` | Lớp phủ chọn thẻ: tiêu đề lượt ("Đột phá Trúc Cơ — Tuyệt kĩ 1/2"), 3 thẻ với biểu tượng theo loại (buff / Hoá / đổi chiêu / công pháp / thần thông) |
| `scripts/ui/ui_play.gd` | Panel Nhân vật hiện buff, dấu Hoá trên tên chiêu, thần thông, viền Viên Mãn, "hiệu lực LvN" |
| `scripts/tk_scene.gd`, `battle_view.gd` | Biến thể cảnh Hoá (phát lại, bám mục tiêu, nhịp phụ không đóng băng); hình cho 8 thần thông mới (dùng lại sheet có sẵn trước) |
| `scripts/ui/ui_admin.gd` | Cho phép thêm/xoá buff, bật Hoá, chọn thần thông, để thử nhanh |
| `tests/bot.gd` | Lượt tuyệt kĩ: chọn Tăng lực; lượt bị động: thẻ đầu tiên (thần thông đầu = bản cũ, để số đo cũ còn so được). Có cờ chọn ngẫu nhiên khi đo. |
| `docs/balance.md`, `CLAUDE.md`, `docs/TODO.md` | Cập nhật sau mỗi giai đoạn; ghi Hoá bị động LK vào TODO |

Lưu (`user://profile.json`) không bị ảnh hưởng vì đây là trạng thái trong một ván.

## 7. Test

- `sim_test`:
  - Đột phá Trúc Cơ và Kết Đan, mỗi lần xếp đúng 2 lượt, theo thứ tự tuyệt kĩ rồi bị động.
  - Luyện Khí lên thẳng Kết Đan thì có 4 lượt, và thẻ lượt sau phụ thuộc lựa chọn trước.
  - Còn lượt chưa chọn thì không bắt đầu trận được.
  - Hợp thành giữ buff/Hoá/thần thông đúng quy tắc.
  - Mỗi thần thông mới có một ca. Battle vẫn tất định với cùng seed và cùng lựa chọn.
- `active_test`:
  - Thẻ tuyệt kĩ luôn đủ 3 loại theo thứ tự.
  - Đã Hoá thì thẻ Hoá thay bằng Tăng lực; tuyệt kĩ đã max thì không rút Thăng Cấp.
  - Đổi chiêu: cấp +1, giữ buff, mất Hoá.
  - Mỗi buff và mỗi Hoá (12) có một ca tác dụng.
  - Các móc công pháp nhóm Tuyệt kĩ hoạt động.
- `passive_test`:
  - Kiểu LK nằm trong `LK_TYPES` và rời với tập kiểu của Trúc Cơ môn.
  - Thẻ bị động Trúc Cơ và Kết Đan rút đúng kho.
  - Viên Mãn ×1,25; cấp hiệu lực theo `PASSIVE_LV_CAP`.
  - Mỗi kiểu công pháp mới có một ca trong trận.
- `fx_test` / `audio_test`: mọi thần thông, Hoá và kiểu mới đều có vfx/sfx (hoặc khai báo cố ý không có).

## 8. Triển khai theo giai đoạn

Mỗi giai đoạn chơi được và test được riêng. Sau mỗi giai đoạn nên đo lại `balance.gd` (chỉ chạy khi người dùng đồng ý).

1. **Khung chọn thẻ và Kết Đan:**
   - hàng đợi `u.boons`, lớp phủ 2 lượt, reroll, bot;
   - thẻ tuyệt kĩ Tăng lực và Đổi chiêu (thẻ Hoá chưa có thì tạm là Tăng lực thứ hai);
   - thẻ bị động Trúc Cơ dùng công pháp hiện có;
   - Kết Đan chọn 1 trong 3 thần thông (8 thần thông mới).
2. **Hoá tuyệt kĩ và công pháp Trúc Cơ:**
   - 12 Hoá kèm biến thể cảnh;
   - làm lại 8 công pháp Trúc Cơ môn;
   - luật Luyện Khí và Trúc Cơ không trùng kiểu.
3. **Viên Mãn và bình cảnh cấp:** hệ số Viên Mãn, `PASSIVE_LV_CAP`, UI.

## 9. Câu hỏi mở

- **Đổi chiêu "mạnh hơn":** spec hiện chỉ đổi sang chiêu khác cùng môn và cộng 1 cấp. Có muốn thêm bậc chiêu mới (ví dụ 1 chiêu Kết Đan riêng mỗi môn) không? Mỗi chiêu mới cần cảnh vẽ mới như 12 chiêu hiện có.
- **Thứ tự 2 lượt:** tuyệt kĩ trước rồi bị động (như spec), hay ngược lại?
- `kin_link` (sét nối hai Lôi phù sư) cần vfx đường sét liên tục. Nếu tốn công quá thì đổi sang `kin_bond`.
- Có bật `PASSIVE_LV_CAP` ngay ở giai đoạn 3 không, hay để núm tắt cho tới khi đo xong?
