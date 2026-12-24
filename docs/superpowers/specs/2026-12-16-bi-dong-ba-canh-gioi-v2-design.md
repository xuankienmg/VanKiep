# Ba cảnh giới và thẻ đột phá (Boon) — bản 2

> **2026-12-24:** phần thần thông Kết Đan, hãm tu vi và trần 15 đã bỏ; có thêm cảnh giới Nguyên Anh. Luật hiện hành: [Nguyên Anh và tu vi](2026-12-24-nguyen-anh-tu-vi-design.md).

Ngày 2026-12-16 (sửa sau review: luật đột phá bằng đan, cách (a) khi hợp thành, ngân sách đóng băng, Đại Thành) · **Đề xuất, chờ duyệt** · Kế thừa [bản 1](2026-12-15-bi-dong-ba-canh-gioi-design.md). Các trị số mới là giả thuyết để đo cân bằng.

Liên quan đến `2026-12-02-passive-skills-design.md`, `2026-12-11-hop-thanh-binh-canh-design.md`, `2026-12-14-tuyet-ky-chu-dong-design.md`

## 1. Vấn đề

- Bị động Luyện Khí và Trúc Cơ dùng chung kho kiểu hiệu ứng (`VK.FX_TYPES`), chung đường cấp 1–5 (`Passives.fx_at`) và gần như chỉ tác động lên chính người sở hữu. Vì vậy hai tầng chỉ khác ở nhãn.
- Nhiều kiểu hiệu ứng bị lặp giữa hai tầng: `extra_strike` (Độc Cô LK và Long Tượng TC), `stun_on_hit` (Tử Tiêu, Thiết Sơn LK và Lôi Ngục TC), `bonus_vs_status` (Phá Giáp, Lôi Hỏa LK và Phục Ma TC), `low_hp_dr` (Hộ Pháp TC và Hậu Thổ).
- Kết Đan không có lựa chọn nào: chỉ được thần thông cố định theo môn (`VK.SECT.ult`), máu ×1,25, còn tu vi sau đó bị hãm (`PTS_SOFT_RATE`).
- Tuyệt kĩ chủ động chỉ lên cấp khi hợp thành với người cùng chiêu; đột phá không làm gì cho tuyệt kĩ.
- Cấp bị động không phụ thuộc cảnh giới, nên đột phá không mở thêm gì cho bộ bị động.

## 2. Mục tiêu

- **Mỗi lần đột phá là một khoảnh khắc chọn thẻ** (Boon): đột phá Trúc Cơ và đột phá Kết Đan, mỗi lần được **2 lượt chọn**:
  1. **Lượt tuyệt kĩ**: chọn 1 trong 3 thẻ gồm Tăng lực, Hoá, Đổi chiêu.
  2. **Lượt bị động**: chọn một bị động mới, mặc định có ba thẻ.
- Mỗi cảnh giới có một vai trò riêng:

| Cảnh giới | Vai trò | Có được gì | Phạm vi bị động |
|---|---|---|---|
| Luyện Khí | **Căn cơ**: định hình lối đánh | 1 bị động LK và 1 tuyệt kĩ, rút ngẫu nhiên khi chiêu mộ (như hiện tại) | Đòn đánh, hồi phục và phòng thủ cá nhân |
| Trúc Cơ | **Biến chất**: đổi cơ chế, liên kết | Lượt tuyệt kĩ + lượt bị động (công pháp Trúc Cơ, ngũ hành) | Bản thân + đồng đội/vị trí + tuyệt kĩ |
| Kết Đan | **Đạo quả**: định hướng cả bộ kĩ năng | Lượt tuyệt kĩ + lượt bị động (chọn 1 trong 3 thần thông); bị động Lv5 thành Đại Thành | Toàn trận |

**Ngoài phạm vi spec này:**
- Cây kĩ năng (ticket khác).
- Con số cân bằng cuối cùng (đo sau mỗi giai đoạn).
- Tuyệt kĩ bậc mới có hình vẽ mới. Thẻ Đổi chiêu chỉ đổi giữa 3 chiêu sẵn có của môn (mục 3.2).
- Hoá cho bị động Luyện Khí (bản trước của spec). Đã chuyển sang `docs/TODO.md`; hệ này chỉ Hoá tuyệt kĩ.

## 3. Hệ chọn thẻ đột phá (Boon)

### 3.1 Quyền nhận lượt và trình tự xử lý

Spec này theo luật đột phá hiện hành (2026-12-16, [game.gd](../../../godot/scripts/game.gd)):
- Mốc tu vi `TRUC_CO_PTS` / `KET_DAN_PTS` / `VIEN_MAN_PTS` = 5 / 10 / 15.
- Đủ mốc thì đệ tử ở trạng thái Viên Mãn (bình cảnh): không nhận hợp thành nữa.
- Chỉ đan đột phá (`breakthrough(u)`, đan mua ở Phường Thị) mới nâng cảnh giới, mỗi lần đúng một cảnh giới.
- Hợp thành **không bao giờ** nâng cảnh giới.

Vì vậy lượt chọn chỉ phát sinh ở **một chỗ**: `_raise_realm(u, r)`. Hàm này thay lời gọi `offer_truc_co` hiện nay bằng:

```gdscript
for realm in range(old_realm + 1, r + 1):
    queue_boons(u, realm)   # mỗi cảnh giới: lượt "tk" rồi lượt "pas"
```

- Luồng thường (dùng đan) luôn chỉ +1 cảnh giới, nên mỗi lần đột phá có đúng 2 lượt.
- Chỉ `set_pts(u, pts, auto_realm = true)` (Admin, test) mới lên nhiều cảnh giới một lúc. Khi đó xếp 4 lượt theo thứ tự Trúc Cơ (tk, pas) rồi Kết Đan (tk, pas).
- `Game.BOON_ON` (núm, mặc định `true`): đặt `false` thì `queue_boons` không xếp lượt nào, chỉ giữ hành vi cũ (bảng chọn Trúc Cơ như hiện nay, thần thông cố định khi lên Kết Đan). Dùng làm đối chứng khi đo (§7).

- Thay u.choice bằng u.boons. Mỗi phần tử có dạng `{"realm": 1, "kind": "tk", "cards": []}`, tiếp theo là kind `pas`. Dùng realm của lượt để chọn kho và tiêu đề, kể cả khi người nhận đã Kết Đan.
- Xử lý đệ tử theo thứ tự phát sinh, hoà thì ID tăng dần. Giải quyết hết u.swap của người đó trước khi rút lượt tiếp theo. Chỉ rút một lần khi lượt lên đầu, lưu danh sách đến khi chọn hoặc đổi. Bỏ qua lượt bị động rỗng ngay.
- Chặn hợp thành thủ công hoặc tự động nếu một trong hai người còn boons hoặc swap. Kế hoạch tự hợp thành tạm dừng, tính lại sau khi chọn xong. Chặn bắt đầu trận đến khi xử lý hết cả hai hàng đợi. Nếu nhận thêm tu vi, nối lượt mới vào cuối.
- pick_boon kiểm tra đúng người, đúng lượt và thẻ trong danh sách. UI khoá thao tác sau lần nhấn đầu, gửi kèm số thứ tự lượt và phiên bản danh sách để loại sự kiện cũ. Thao tác sai không đổi trạng thái hay tiêu RNG.
- Dùng chung một cửa sổ, giữ thông tin đệ tử khi chuyển bước. Hiện mốc, bước 1/2 hoặc 2/2, thay đổi trước/sau, số lượt Tái Ngộ. Xem trước hợp thành phải ghi cả lượt mới, buff mất, Hoá bị mất và thần thông giữ lại.
- Tái Ngộ dùng chung một lần mỗi ván khi cây đã mở. Chỉ bật nếu có thể tạo bộ thẻ khác về nội dung. Chọn ngẫu nhiên trong các bộ hợp lệ khác bộ cũ, giữ thứ tự loại thẻ. Không đổi lượt thần thông cố định. Chỉ trừ lượt sau khi đổi thành công.
- Thẻ tuyệt kĩ dùng luồng mới `boon_rng` (seed `s ^ 0xB00E`, khai báo cạnh `skill_rng` / `tk_rng`). **Không dùng `tk_rng`**, vì luồng đó rút tuyệt kĩ lúc chiêu mộ: nếu dùng chung thì chiêu của những người chiêu mộ sau sẽ đổi theo lựa chọn thẻ. Thẻ bị động dùng `skill_rng` như bảng chọn Trúc Cơ hiện nay. Không rút khi xem trước, vẽ lại UI hoặc kiểm tra khả năng đổi. Giữ độc lập với RNG chiêu mộ trên bàn và tiệm.

### 3.2 Ba thẻ tuyệt kĩ

1. **Tăng lực** (`tkb:<id>`) rút một nâng cấp hợp lệ.
2. **Hoá** (`tkh`) biến đổi chiêu hiện tại. Nếu đã Hoá, thay bằng Tăng lực khác thẻ đầu.
3. **Đổi chiêu** (`tks:<id>`) rút một trong hai chiêu khác cùng môn. Tăng một cấp đến TK_MAX_LV. Nếu đã Hoá, chuyển thẳng sang phiên bản Hoá mới. Nếu trước khi đổi đã tối đa cấp và còn ô, tặng một buff thường trực mới, hiển thị trước khi chọn.

| Nâng cấp | Hiệu ứng khởi điểm | Điều kiện |
|---|---|---|
| Thăng Cấp (lv) | +1 cấp tức thời, không ghi vào tk_buffs | Chưa tối đa |
| Tốc Thành (cd) | Hồi chiêu ×0,8 và lần đầu sớm 1 giây, sớm nhất lúc bắt đầu trận | Mọi chiêu |
| Uy Lực (pow) | ×1,3 sát thương, hồi, khiên, mức suy yếu hoặc mức tăng công và tốc đánh của Đại Hoàn Đan | Mọi chiêu, giữ trần gốc |
| Quảng Vực (area) | Theo bảng dưới | Chỉ chiêu được liệt kê |
| Bạo Phát (crit) | 20% cơ hội sát thương ×1,5, tính một lần cho cả lần thi triển bằng bộ tích luỹ tất định `PassiveFx.proc` (khoá riêng mỗi đệ tử, ví dụ `"tk_crit"`). Trận không dùng random. | Chiêu gây sát thương trực tiếp hoặc theo nhịp, trừ sát thương phản lại và chuyển từ hồi máu |
| Tiên Cơ (first_power) | Lần thi triển thành công đầu mỗi đợt ×1,6 các đại lượng như Uy Lực, gồm mọi nhịp phụ | Mọi chiêu |

**Quảng Vực** dùng danh sách tường minh, không tự tăng mọi trường n.

| Chiêu | Tham số tăng |
|---|---|
| Sư Tử Hống | r ×1,25 |
| Bất Động Minh Vương, Đại Canh Kiếm Trận, Lôi Trận, Tụ Linh Trận, Thập Hương | r và dur ×1,25 |
| Long Trảo | reach và bán kính đánh dọc đường ×1,25 |
| Tịch Tà Thần Lôi | +1 mục tiêu, slow_dur ×1,25 |
| Ngự Lôi Chân Quyết | splash_r ×1,25 |
| Đại Hoàn Đan | +1 mục tiêu, r và dur ×1,25 |

Lưu Tinh và Lục Mạch không rút Quảng Vực. Lục Mạch luôn có sáu tia. Áp biến thể Hoá trước, sau đó nhân các hệ số, cuối cùng áp trần. Sát thương suy ra từ khiên hoặc hồi đã tăng không nhân Uy Lực lần hai.

**Kế thừa và giới hạn**

- Tối đa hai buff thường trực khác nhau. Thăng Cấp chỉ thay đổi tk_lv, có thể chọn lại ở mốc sau. Dùng Actives.merged cho cấp khi hợp thành, không cộng lại Thăng Cấp.
- **Nguồn có cảnh giới cao hơn đích** (luật hiện hành cho phép, ví dụ Kết Đan hợp vào Luyện Khí; kết quả mang cảnh giới của đích): bỏ toàn bộ trạng thái thẻ của nguồn mà đích chưa đủ cảnh giới để có. Nghĩa là bỏ buff, Hoá và thần thông nhận ở các mốc cao hơn `target.realm`. Chỉ kế thừa phần nhận ở mốc ≤ `target.realm`. Để làm được điều này, mỗi buff và cờ Hoá lưu kèm mốc đã nhận (`u.tk_buffs = [{"id": "cd", "realm": 1}]`, `u.tk_hoa_realm`). Xem trước hợp thành ghi rõ "Mất: …" bằng màu cảnh báo.
- Khi hợp thành giữ chiêu đích. Cùng chiêu lấy OR của tk_hoa, khác chiêu chỉ giữ Hoá của đích. Quy tắc chuyển Hoá sang chiêu khác chỉ áp dụng khi chủ động chọn Đổi chiêu.
- Giữ buff đích trước, thêm buff nguồn chưa trùng theo thứ tự nhận đến đủ hai. Khi đổi chiêu hoặc kế thừa, thay buff không tương thích bằng buff hợp lệ chưa có đầu tiên theo thứ tự cd, pow, first_power, area, crit. Giữ các buff tương thích trước khi thay. Xem trước phải cho cùng kết quả với thao tác thật.
- Trong luồng thường, trước lượt Trúc Cơ chưa có buff, trước lượt Kết Đan có thể đã đủ hai do hợp thành hai Trúc Cơ. Khi hết ô, thẻ buff mới cho chọn một buff cũ để thay. Hiện rõ đánh đổi, cho quay lại trước khi xác nhận. Nếu không đủ hai Tăng lực khác nhau, dùng chiêu còn lại làm thẻ Đổi chiêu thứ hai. Không cho hai thẻ trùng kết quả.

### 3.3 Hoá tuyệt kĩ

Mỗi tuyệt kĩ có trường `hoa` trong `VK.ACTIVES`: tên mới và tham số mới. Hoá **đổi cơ chế** chiêu, không chỉ tăng số. Hình vẽ ưu tiên dùng lại cảnh có sẵn (`tk_scene.gd`): phát lại cảnh, bám theo mục tiêu, hoặc thêm một nhịp phụ. Nhịp phụ **không đóng băng trận** lần nữa.

| Tuyệt kĩ | Hoá | Cơ chế mới (số khởi điểm) | Hình |
|---|---|---|---|
| Sư Tử Hống | Hống Chấn Tam Giới | Gầm lần hai sau 0,6 s, gây 50% sát thương, choáng 0,4 s | Phát lại sóng gầm, không đóng băng |
| Bất Động Minh Vương | Minh Vương Phản Chấn | Khi giáp vỡ hoặc hết hạn: nổ trong r 1,2, gây sát thương bằng 50% tổng lượng giáp đã đỡ | Chuông vỡ, dùng lại hình tan chuông |
| Long Trảo | Long Hành | Giữ đòn lao gốc (đã xuyên dọc đường: `pierce` 0,5, `pierce_r` 1,0). Lao xong, **kéo** mọi yêu thường đã trúng về điểm cuối đường lao (boss không bị kéo), rồi nổ thêm 40% sát thương trong r 1,0 ở điểm cuối | Giữ cảnh lao, thêm vòng nổ ở điểm cuối |
| Lưu Tinh Nhất Kiếm | Lưu Tinh Vũ | Chia thành 3 kiếm vào 3 yêu nhiều máu nhất, mỗi kiếm 55%, mỗi yêu tối đa một kiếm. Ít yêu hơn 3 thì các kiếm dư dồn vào yêu đã có kiếm, mỗi kiếm dư 35% (một boss: 55% + 35% + 35% = 125%) | Cảnh phi kiếm phát 3 lần lệch nhịp |
| Đại Canh Kiếm Trận | Kiếm Trận Di Hình | Trận bám theo yêu bị nhắm (di chuyển theo nó) với bán kính ×0,85, đứng tại vị trí cuối khi yêu chết | Trận ấn đi theo toạ độ yêu |
| Lục Mạch Thần Kiếm | Lục Mạch Quy Nhất | 6 đạo dồn vào một mục tiêu; đạo cuối ×2 nếu cả 6 đều trúng. Mục tiêu chết giữa chừng thì các đạo còn lại chuyển sang yêu gần nhất (hoà lấy ID nhỏ hơn) và mất thưởng ×2 | Giữ cảnh, đổi đích các tia |
| Tịch Tà Thần Lôi | Lôi Võng Lan | Yêu dính lưới chết thì lưới bắn sang 1 yêu gần (r 1,5), còn nửa thời gian còn lại, tối đa một lần lan mỗi lưới | Sét nối, dùng lại `_lt_bolt` |
| Lôi Trận | Lôi Trận Hấp Dẫn | Mỗi nhịp kéo yêu trong trận về tâm 0,3 (boss 0,1), sát thương mỗi nhịp ×0,85 | Giữ cảnh trận |
| Ngự Lôi Chân Quyết | Song Lôi | Giáng thêm tia thứ hai vào yêu nhiều máu nhất khác, 60% sát thương | Phát thêm cột sét, không đóng băng |
| Đại Hoàn Đan | Đại Hoàn Lưu Chuyển | Người được buff hồi thêm 2% máu/s; khi hết hạn, buff lan sang 1 đồng đội kề bên gần nhất trong r 1,5 với nửa thời lượng gốc, không lan tiếp | Khí bao người tái hiện ở người mới |
| Tụ Linh Trận | Tụ Linh Phản Sát | Mỗi nhịp, yêu trong trận mất máu bằng 50% lượng hồi **danh nghĩa** của nhịp đó (`hps` × `every`, sau cấp và buff), không phụ thuộc đồng đội có đang mất máu hay không | Giữ cảnh trận, thêm số sát thương |
| Thập Hương Nhuyễn Cân Tán | Nhuyễn Cân Thực Cốt | Yêu bị suy yếu còn nhận thêm 15% sát thương từ mọi nguồn | Giữ khói hương, đổi màu yêu |

### 3.4 Lượt bị động — chọn một thẻ

| Đột phá | 3 thẻ |
|---|---|
| Trúc Cơ | Tối đa 2 công pháp Trúc Cơ môn đã mở, chưa sở hữu (`VK.pool(sect, "truc_co_mon")`, rút ngẫu nhiên) + công pháp ngũ hành đúng linh căn (nếu đã sở hữu hoặc không có trong kho thì bù bằng một công pháp Trúc Cơ khác **của cùng môn**, nếu còn). `offer_add` của cây thêm thẻ công pháp môn. Luật giống bảng chọn Trúc Cơ hiện nay. |
| Kết Đan | 3 thần thông của môn (mục 5.1). Thần thông là bị động tự kích hoạt, không chiếm ô bị động. |

Không lặp thẻ. Thiếu thẻ thì hiện số thực có, hết thẻ thì bỏ qua. Công pháp vượt MAX_PASSIVES mở u.swap. Thần thông nằm ngoài giới hạn này.

## 4. Bị động theo cảnh giới

### 4.1 Luyện Khí: căn cơ

Giữ 4 bị động mỗi môn (3 bị động gốc + 1 bị động mở bằng cây `cp.*_lk`), cách rút giữ nguyên.

**Luật mới:**
- Kiểu hiệu ứng của Luyện Khí chỉ thay đổi phòng thủ, đòn đánh hoặc lần hồi của người sở hữu. Cho phép hiệu ứng lên mục tiêu của hành động đó, không phát hào quang hay tính theo đội hình. Danh sách trắng `VK.LK_TYPES` = `regen, shield_start, thorns, stun_on_hit, first_strike, bounce, extra_strike, bonus_vs_status, slow_override, chain, poison_on_hit, heal_speed, heal_hot, heal_crit`.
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
| Lôi | Lôi Bạo Thể | Mới | Đòn thường luôn nổ lan Lôi bạo (`VK.LOI_SPLASH_*`) với bán kính ×2 và +40% tốc đánh (cộng vào `aspd_pct`, tính trong trần `FX_CAPS.aspd_pct` 100) |
| Đan | Cửu Chuyển Hoàn Hồn Đan | Giữ | Như hiện tại |
| Đan | Vạn Linh Đan Hải | Mới | Mỗi 10 s (từ giây 5): hồi 20% máu tối đa cho toàn đội (theo máu tối đa của từng người nhận, không nhân `DAN_HEAL_MULT`, không kích hoạt bạo hồi) |
| Đan | Độc Kinh | Mới | Độc của Đan sư cộng dồn tối đa 3 lớp; yêu chết khi đang trúng độc hồi 3% máu tối đa cho đồng đội trong r 1,5 |

- Máu ×1,25 khi Kết Đan giữ nguyên.
- Thống kê `stats.ket_dan` ghi tên thần thông đã chọn (ghi lúc chọn, không ghi lúc đột phá).
- Hợp thành: nếu đích đã có `ult` thì giữ của đích; nếu đích chưa có mà nguồn có thì lấy của nguồn **chỉ khi đích đã Kết Đan**. Đích dưới Kết Đan thì thần thông của nguồn bị bỏ (cách (a), §3.2). Hợp thành không cấp lượt mới (§3.1).

### 5.2 Đại Thành

Khi người sở hữu đã Kết Đan, mọi bị động **Lv5** của họ thành **Đại Thành**: trường sức mạnh chính (`PRIMARY`) ×`VK.DAI_THANH_K` (mặc định 1,25), vẫn chịu trần `FX_CAPS`. Khung bị động trên UI có viền vàng và ghi chữ "Đại Thành".

Không dùng tên "Viên Mãn" cho bị động, vì "Viên Mãn" đã là tên trạng thái bình cảnh tu vi (`realm_name` → "Trúc Cơ Viên Mãn", khoá `vien_man` trong xem trước hợp thành).

### 5.3 Bình cảnh cấp bị động (mặc định tắt)

`Game.PASSIVE_LV_CAP := [5, 5, 5]` theo cảnh giới. Cấp lưu trong `u.skills` vẫn tăng khi hợp thành như cũ, nhưng cấp **có hiệu lực** là `min(cấp, PASSIVE_LV_CAP[realm])`. UI hiện "Lv5 (hiệu lực Lv3)". Chỉ hiện phần hiệu lực khi bị giới hạn. Dùng `[3, 5, 5]` cho nhóm thử nghiệm.

Chỉ bật giới hạn sau khi đo ảnh hưởng đến đầu ván. Cả UI, mô phỏng, xem trước và trận thật dùng cùng hàm tính cấp hiệu lực.

### 5.4 Quy tắc tương tác trong trận

- **Đại Thành.** Cho phép trường `dai_thanh` ghi đè theo hiệu ứng. Chỉ nhân PRIMARY liên tục theo §5.2. Số mục tiêu, số lớp, số lần nảy và ngưỡng kích hoạt giữ nguyên nếu chưa khai báo riêng. Kiểm tra trần sau cùng. UI ghi đúng giá trị thực.
- **Hồi chiêu.** Mỗi lần thi triển có ID riêng. Đặt lịch hồi trước khi xử lý sát thương. Tru Tiên hoàn theo phần trăm hồi chiêu đã tính cấp và buff, tối đa 50% mỗi ID, gồm cả kết liễu, nhịp phụ và vùng tồn tại. Mỗi yêu chỉ ghi công một lần. Không tính thần thông, độc thường hoặc phản sát thương ngoài chiêu. Mọi nguồn giảm hồi đều không thể đưa lần kế tiếp về trước thời điểm thi triển gần nhất + 1,5 giây. Không tích phần dư. Hộ Pháp cộng dồn máu thực mất, mỗi đủ 10% máu tối đa trừ một lần, giữ phần dư.
- **Hộ Giáo.** Chọn một người bảo vệ còn sống khác nạn nhân, gần nhất trong bán kính, hoà lấy ID nhỏ hơn. Tách 75/25 từ sát thương trước giảm trừ. Mỗi người tự áp bất tử, giảm sát thương rồi khiên rồi máu. Phần chuyển không chuyển tiếp và không kích hoạt phản đòn. Mức giảm 30% của Hộ Giáo **cộng thẳng** vào tổng giảm sát thương theo luật hiện hành và chịu trần chung `FX_CAPS.dr` (0,5). Spec này không đổi luật cộng giảm sát thương chung. Bất tử xử lý riêng.
- **Khuếch đại.** Nhiều Kiếm Vực chỉ lấy mức cao nhất, tương tự với Nhuyễn Cân Thực Cốt. Hai loại cộng điểm phần trăm, tối đa +35% chung cho hai hiệu ứng.
- **Sét nối.** Chỉ cần một đầu có kin_link. Mỗi giây lập các cặp còn sống hợp lệ, sắp theo khoảng cách rồi cặp ID tăng dần, nhận lần lượt nếu cả hai đầu còn dưới hai liên kết. Mỗi cặp đánh một lần mỗi nhịp. Nếu cả hai có công pháp, dùng đầu có sát thương tính được cao hơn, hoà lấy ID nhỏ hơn. Yêu cách đoạn nối ≤ 0,2 chịu đòn. VFX dùng chính danh sách cặp của mô phỏng.
- **Độc Kinh.** Mỗi yêu có tối đa ba lớp, mỗi lớp lưu nguồn, sát thương/giây và thời gian còn lại. Độc thường giữ luật cũ trong một lớp riêng tính vào trần ba, không ghi đè lớp Độc Kinh. Khi đủ chỗ, mỗi lần áp Độc Kinh thêm một lớp. Khi đầy, giữ ba lớp mạnh nhất, hoà ưu tiên thời gian còn lại dài hơn rồi ID nguồn nhỏ hơn. Độc thường mới không thay lớp Độc Kinh khi đầy. Khi yêu chết còn ít nhất một lớp Độc Kinh, hồi đúng một lần quanh vị trí chết, mỗi đồng đội nhận 3% máu tối đa của chính mình.
- **Nhịp phụ.** Dùng đồng hồ mô phỏng, không phụ thuộc thời lượng VFX. Không phát sinh lần ra chiêu mới, không kích hoạt lại móc khi thi triển. Nếu bằng khoảng cách hoặc máu khi chọn mục tiêu, ưu tiên ID nhỏ hơn.

### 5.5 Ngân sách đóng băng (chỉ phần hiển thị)

Hiện nay mỗi lần ra tuyệt kĩ, trận đứng hình tới khi trình diễn xong (`battle_view._tk_*`, trần 2,2 s; 1,2 s ở 4×). Sau khi có thêm các nguồn giảm hồi chiêu (Tốc Thành, Tru Tiên, Hộ Pháp, Bạo Khí; sàn 1,5 s ở §5.4), một đội 7 người có thể khiến trận đứng hình gần như liên tục. Vì vậy đóng băng có ngân sách:

- **Quyết định đóng băng** là hàm thuần `PlayUi.tk_freeze_ok(log, unit_id, t) -> bool`, test ở `ui_test`. Một lần ra chiêu chỉ đóng băng khi thoả cả hai điều kiện:
  1. **Theo người:** lần đóng băng trước của cùng đệ tử đã cách ít nhất `TK_FREEZE_GAP` = 6 s (tính bằng giờ trận).
  2. **Toàn sân:** tổng thời gian đóng băng trong `TK_FREEZE_WINDOW` = 10 s giờ trận gần nhất cộng lần này không vượt `TK_FREEZE_BUDGET` = 3 s thời gian thực.
- **Ngoại lệ:** lần ra chiêu đầu tiên của mỗi đệ tử trong mỗi đợt luôn đóng băng nếu còn ngân sách toàn sân. Nhịp phụ của Hoá không bao giờ đóng băng (§3.3).
- **Không đóng băng thì vẫn phát cảnh** (`tk_scene`) nhưng trận chạy tiếp, giống chiêu ra lúc chiêu khác đang trình diễn (đã có, demo `tk_demo` cảnh 15–16). Số, phản ứng trúng đòn và yêu gục hiện theo khung sim như bình thường.
- Ba hằng số là `static var` trong `battle_view.gd` để chỉnh thử. Chỉ ảnh hưởng hiển thị: `battle.gd` và mọi kết quả trận không đổi, `run_to_end()` không bị ảnh hưởng.

## 6. Thay đổi dữ liệu và code

| File | Thay đổi |
|---|---|
| `scripts/data.gd` | `TK_BUFFS`; `ACTIVES[*].hoa`; làm lại 10 công pháp Trúc Cơ môn; `LK_TYPES`; kiểu mới trong `FX_TYPES` / `FX_VFX` / `FX_CAPS`; bảng `ULTS` (bỏ `SECT.ult` hoặc trỏ tới thần thông mặc định); `DAI_THANH_K` |
| `scripts/game.gd` | luồng `boon_rng`; núm `BOON_ON`; `_raise_realm` là chỗ duy nhất gọi `queue_boons`; buff/Hoá lưu kèm mốc nhận để áp cách (a) khi hợp thành; `merge_preview` dùng chung hàm tính kết quả với hợp thành thật, `u.boons` (thay `u.choice`), `u.tk_buffs`, `u.tk_hoa`, `u.ult`; `queue_boons(u, realm)` gọi khi đột phá (thay `offer_truc_co`); `pick_boon(unit_id, card)`; `reroll_offer` theo lượt; `pending_choice_ids` đọc `u.boons`; quy tắc hợp thành cho buff/Hoá/thần thông; `PASSIVE_LV_CAP`; `stats.ket_dan` |
| `scripts/passives.gd` | `offer` thành `offer_pas(u, realm, ...)` (Trúc Cơ: công pháp + ngũ hành; Kết Đan: thần thông); Đại Thành và cấp hiệu lực trong `effects`; chữ mô tả thần thông |
| `scripts/actives.gd` | `offer_tk(u, rng)` (Tăng lực/Hoá/Đổi chiêu); áp buff theo bảng tương thích và nhánh Hoá trong `try_cast`/`tick`; gọi móc bị động khi ra chiêu hoặc hạ yêu bằng tuyệt kĩ; chữ mô tả thẻ |
| `scripts/passive_fx.gd` | Móc cho kiểu mới của công pháp Trúc Cơ và móc tuyệt kĩ |
| `scripts/battle.gd` | `u.ult` đổi thành id; nhánh cho 8 thần thông mới; `kin_link` / `guard_behind` cần truy vấn vị trí đồng đội |
| `scripts/ui/ui_result.gd` | Lớp phủ chọn thẻ: tiêu đề lượt ("Đột phá Trúc Cơ — Tuyệt kĩ 1/2"), thẻ theo số lựa chọn hợp lệ với biểu tượng theo loại (buff / Hoá / đổi chiêu / công pháp / thần thông) |
| `scripts/ui/ui_play.gd` | Panel Nhân vật hiện buff, dấu Hoá trên tên chiêu, thần thông, viền Đại Thành, "hiệu lực LvN" |
| `scripts/play_ui.gd` | `tk_freeze_ok` (ngân sách đóng băng §5.5) |
| `scripts/tk_scene.gd`, `battle_view.gd` | Áp ngân sách đóng băng (`TK_FREEZE_GAP` / `WINDOW` / `BUDGET`);  Biến thể cảnh Hoá (phát lại, bám mục tiêu, nhịp phụ không đóng băng); hình cho 8 thần thông mới (dùng lại sheet có sẵn trước) |
| `scripts/ui/ui_admin.gd` | Cho phép thêm/xoá buff, bật Hoá, chọn thần thông, để thử nhanh |
| `tests/bot.gd` | Bốn chiến lược ở §7, tự xử lý thay buff và swap.
| `docs/balance.md`, `CLAUDE.md`, `docs/TODO.md` | Cập nhật sau mỗi giai đoạn; ghi Hoá bị động LK vào TODO |

Lưu (`user://profile.json`) không bị ảnh hưởng vì đây là trạng thái trong một ván.

## 7. Kiểm thử và đo cân bằng

| Bộ kiểm thử | Điều kiện nghiệm thu |
|---|---|
| sim_test | Dùng đan đột phá (`breakthrough`) xếp đúng 2 lượt tk, pas; hợp thành không bao giờ xếp lượt. `set_pts(auto_realm)` từ Luyện Khí lên Kết Đan xếp đúng tk1, pas1, tk2, pas2. `BOON_ON = false` cho đúng hành vi cũ. Hợp nguồn Kết Đan vào đích Luyện Khí: buff/Hoá/thần thông nhận ở mốc cao hơn đích bị bỏ, xem trước ghi "Mất" trùng với kết quả thật. Chọn thẻ tuyệt kĩ không làm đổi tuyệt kĩ rút ở lần chiêu mộ sau (cùng seed). Chọn Hoá ở tk1 thì tk2 không còn Hoá. Không cấp lại thần thông đã kế thừa. |
| sim_test | Xem trước trùng kết quả thật. Thử swap trước và giữa các lượt, kho rỗng, nhấn kép, thẻ cũ sau đổi, tự hợp thành và vào trận khi còn lượt. Tái Ngộ không tiêu lượt ở bảng cố định. |
| active_test | Duyệt 12 chiêu × hai trạng thái Hoá × cấp 1/5 × 0/1/2 buff hợp lệ. Luôn có ba lựa chọn khác nhau, không rút buff vô hiệu. Kiểm tra đổi chiêu ở cấp tối đa, thay buff và kế thừa Thăng Cấp đúng một lần. |
| active_test | Mỗi Hoá một ca, gồm một boss đơn cho Lưu Tinh, sáu tia Lục Mạch, mục tiêu chết giữa trận ấn và lan đúng một lần. Hạ bốn yêu cùng lần thi triển ở Tru Tiên Lv5 chỉ hoàn 50%. Thử cộng giảm hồi từ Đan sư và kiểm tra sàn 1,5 giây. |
| passive_test | Hai tập kiểu LK và TC môn rời nhau. Kiểm tra từng công pháp làm lại, giới hạn cấp bật/tắt, Đại Thành với số nguyên và trần. Sáu Lôi phù sư tạo tối đa sáu cặp, không cặp trùng. |
| sim_test | Mỗi thần thông mới một ca. Hai Hộ Giáo đứng cạnh nhau, đòn 100 vào đồng đội không giảm trừ, không khiên thì đồng đội mất 75, một người bảo vệ mất 17,5 trước làm tròn. Hai Độc Kinh chỉ hồi một lần mỗi yêu. Kiểm tra giới hạn khuếch đại. |
| ui_test | `tk_freeze_ok`: cùng người trong 6 s chỉ đóng băng một lần; quá 3 s trong cửa sổ 10 s thì không đóng băng; lần đầu mỗi đợt được ưu tiên khi còn ngân sách. |
| sim_test | Bạo Phát dùng bộ tích luỹ: cùng seed và chuỗi thao tác cho cùng số lần bạo. |
| fx_test / audio_test | Mọi biến thể có VFX/SFX hoặc khai báo chủ ý dùng lại hay bỏ qua. Nhịp phụ không đóng băng lần hai. Cùng seed và chuỗi thao tác cho cùng kết quả dù mở xem trước nhiều lần. |

**Đo khi người dùng đồng ý chạy balance.gd.** Dùng cùng tập seed cho từng chiến lược và cấu hình. **Đối chứng là `BOON_ON = false`**: mọi thẻ đều làm đội mạnh hơn, nên không chiến lược chọn thẻ nào giữ được mốc cũ. Bot ưu tiên Tăng lực chọn thẻ đầu. Bot ưu tiên Hoá chọn Hoá nếu có, còn lại dùng thẻ đầu. Bot ngẫu nhiên dùng RNG riêng. Bot cộng hưởng ưu tiên công pháp bổ trợ chiêu hiện có, sau đó đồng môn trong tầm, hoà chọn thẻ đầu. Ghi lại quy tắc và seed theo từng lần chạy.

So sánh tỉ lệ qua từng đợt, đợt thua đầu, số lượt chọn mỗi đợt, sát thương/hồi phục theo môn, số lần thi triển và khoảng cách ngắn nhất giữa hai lần. Ghi tỉ lệ chọn trên số lần thẻ thực sự xuất hiện theo từng chiến lược. Không suy ra sở thích người chơi từ bot. Ở giai đoạn 4 chỉ thay PASSIVE_LV_CAP giữa hai nhóm để tách tác động đầu ván.

## 8. Thứ tự triển khai

Mỗi giai đoạn phải chơi được, có kiểm thử riêng và cập nhật tài liệu tương ứng. Chỉ bật nội dung đã có xử lý trong mô phỏng.

0. **Đo nền.** Luật đột phá bằng đan (2026-12-16) vừa đổi cân bằng. Khi người dùng đồng ý, đo `balance.gd` với `BOON_ON = false` để tách tác động của luật mới khỏi tác động của thẻ.
1. **Khung Boon.** Hàng đợi, `BOON_ON`, `boon_rng`, ngân sách đóng băng, UI, Tái Ngộ, xem trước, kế thừa, Tăng lực, Đổi chiêu và bot. Tạm thay Hoá bằng Tăng lực thứ hai, giữ công pháp cũ và tự gán thần thông cũ ở lượt pas Kết Đan, không mở bảng một thẻ.
   **Đã làm (2026-12-16):** hàng đợi `u.boons`, `BOON_ON`, `boon_rng`, lớp phủ lượt tuyệt kĩ, Tái Ngộ theo lượt, 6 buff (`VK.TK_BUFFS`) áp trong trận, Đổi chiêu (kèm tặng buff khi đã tối đa cấp), hợp thành cách (a) và dòng "Mất" trong xem trước, chặn hợp thành/vào trận khi còn lượt, ngân sách đóng băng, bot. **Đơn giản hoá so với spec:** khi đã đủ 2 buff, thẻ Tăng lực chỉ còn Thăng Cấp (chưa có bảng chọn buff cũ để thay); nút chống nhấn kép khoá ở UI, chưa gửi phiên bản danh sách; sàn hồi chiêu 1,5 s chưa cần (giai đoạn 1 chỉ có Tốc Thành); bảng Admin chưa có nút sửa buff.
2. **Hoá.** Mở đủ 12 biến thể, chuyển Hoá khi Đổi chiêu, kiểm tra VFX và đồng hồ mô phỏng.
   **Đã làm (2026-12-16):** `VK.TK_HOA` (12 bản, tham số theo bảng §3.3), thẻ `tkh` ở chỗ thẻ thứ hai (đã Hoá thì Tăng lực khác), Đổi chiêu giữ Hoá, `u.tk_hoa_realm` cho cách (a), xem trước ghi "Nhận Hoá" / "Mất: Hoá …", Battle.enemy_dmg áp khuếch đại (trần `VK.AMP_CAP` 0,35), nhịp phụ đánh dấu `extra` (lớp hiển thị không ghép vào cảnh, không đóng băng), tên nổi / tên lúc đóng băng là tên Hoá, panel Nhân vật có dấu ◈ + dòng Hoá, Admin có nút bật/tắt Hoá, bot `Bot.BOON_PICK = "hoa"`. **Khác spec:** khi hợp hai chiêu khác nhau, Hoá đi theo chiêu thắng (`Actives.merged`: cấp cao hơn, hoà giữ đích) — spec ghi "chỉ giữ Hoá của đích", nhưng chiêu thắng có thể là của nguồn; giữ Hoá đích trên chiêu nguồn sẽ thành chuyển Hoá ngoài Đổi chiêu. Hình nhịp phụ dùng lại hình cũ phát qua đường pixelfx/vẽ tay (gầm, nổ, kiếm rơi, sét), chưa có cảnh riêng; Lưu Tinh Vũ 3 kiếm rơi cùng lúc (chưa lệch nhịp); Kiếm Trận Di Hình: sim dời vfx trận theo yêu, cảnh Đại Canh (`tk_scene._s_dai_canh`) đọc lại tâm trận mỗi khung; ảnh chụp chỉ xác nhận cảnh vẽ đúng, chưa thấy trận dời rõ vì yêu bị nhắm đứng yên khi đã áp sát.
3. **Công pháp và thần thông.** Làm lại 10 công pháp, thêm 8 thần thông, bật lựa chọn Kết Đan và kiểm tra toàn bộ tương tác §5.4.
   **Đã làm (2026-12-16, chưa đo cân bằng):** 10 công pháp theo bảng §4.2 (giữ trường `stats` cũ), `VK.LK_TYPES` + test hai tập kiểu rời nhau, `VK.ULTS` / `VK.SECT_ULTS` (mục đầu = thần thông cũ; `VK.SECT.ult` giữ làm dữ liệu cũ, không còn đọc ở trận/UI), lượt `pas` Kết Đan chọn 1 trong 3 thần thông (`ult:<id>` → `u.ult`, `stats.ket_dan` ghi lúc chọn), `Game.unit_ult` (Kết Đan chưa chọn — `BOON_ON` tắt, Admin, hồ sơ cũ — dùng thần thông cũ), hợp thành `Game.merged_ult` + dòng "Nhận thần thông" / "Mất: thần thông …", Admin "Thần thông kế", panel Nhân vật ghi "chưa chọn" khi còn lượt. Tương tác §5.4: nhãn sát thương tuyệt kĩ theo lần thi triển (`Battle._tag_tk`, gồm vùng và nhịp phụ; không gồm thần thông/độc/phản đòn), Tru Tiên hoàn theo `tk_cdv` (cấp + Tốc Thành), trần 50% mỗi lần, mỗi yêu ghi công một lần; sàn 1,5 s cho mọi nguồn giảm hồi (`Actives.cdr`), không tích phần dư; Hộ Pháp giữ phần dư; Hộ Giáo chọn người gần nhất (hoà ord nhỏ), tách 75/25 trước giảm trừ, phần chuyển không né / không phản đòn, giảm 30% cộng thẳng vào tổng giảm (trần `FX_CAPS.dr`); Kiếm Vực + Nhuyễn Cân chung trần +35%; sét nối đúng luật cặp/bậc ≤ 2/đầu sát thương cao hơn, ngưỡng 0,2; Độc Kinh 3 lớp (độc thường chiếm một chỗ, không chen khi đầy), hồi đúng một lần quanh chỗ chết. Bot: `Bot.ULT_PICK`. **Khác/đơn giản hoá:** hình 8 thần thông mới dùng lại vfx có sẵn (`van_kiem`, `thien_loi`, `sk_guard`, `heal`) + chữ nổi, sét nối dùng `sk_chain_bolt` nối hai người — chưa có cảnh riêng; "đứng sau lưng" của Long Tượng = pos nhỏ hơn (gần cổng); Lôi Bạo Thể chỉ nhân bán kính (Lôi bạo vốn luôn nổ lan), nhân sau trần `splash_r`; Kiếm Vực tính theo tầm sau bước di chuyển; Tốc Thành là hệ số hồi chiêu nên không đi qua sàn 1,5 s; các kiểu cũ (`crit`, `execute`, `dodge`, `on_hit_heal`, `splash_up`, `lo_power`) không còn bị động nào dùng nhưng giữ mã + test gắn tay; bot mới có chỉ số thần thông, chưa đủ 4 chiến lược §7.
4. **Đại Thành và bình cảnh.** Bật Đại Thành, giữ giới hạn [5, 5, 5] cho đến khi có kết quả đối chứng và quyết định đổi mặc định.
   **Đã làm (2026-12-16, chưa đo cân bằng):** `VK.DAI_THANH_K` 1,25 — người sở hữu Kết Đan + cấp hiệu lực Lv5 thì trường chính × hệ số (sau phẩm), trừ trường số nguyên và ngưỡng (`threshold`); khai báo `"dai_thanh": {...}` trong fx5 thì đè giá trị thay vì nhân; xác suất ≤ 100%, làm chậm ≤ 90%, trần cộng dồn vẫn áp lúc dùng (`Passives.fx_dt` / `dt_apply`). Bình cảnh: `Passives.LV_CAP` (spec ghi `Game.PASSIVE_LV_CAP`; đặt ở Passives để trận, chỉ số `Game.skill_bonus`, UI dùng chung `Passives.eff_lv`), mặc định [5, 5, 5]. Panel Nhân vật ghi "Lv5/5 (hiệu lực Lv3)" khi bị giới hạn, "✦ Đại Thành" và mô tả theo giá trị thật; tooltip có dòng Đại Thành.
   **Đồng thời gỡ các chỗ đơn giản hoá của giai đoạn 1–3:** thẻ Tăng lực vẫn rút được khi đã đủ 2 buff — chọn thì mở bảng chọn buff cũ để thay (`Game.needs_replace`, `pick_boon(..., replace)`; bỏ ngang thì quay lại bảng thẻ); chống nhấn kép / thẻ cũ bằng phiên bản bảng `Game.choice_ver` gửi kèm `pick_boon` / `choose_passive`; Tái Ngộ không mở ở bảng thần thông cố định; Admin thêm/xoá buff; bot đủ 4 chiến lược §7 (`Bot.BOON_PICK` = `first` / `hoa` / `random` (RNG riêng `Bot.RAND_SEED`) / `synergy`; đủ ô thì thay buff cũ nhất); hình tạm cho cơ chế chưa có hình (`Battle.show_fx`, danh sách ở `docs/hieu-ung-chua-co.md`). **Còn lại:** hình riêng cho 8 thần thông, 10 công pháp và nhịp phụ Hoá; số lớp Độc Kinh và lôi ấn đang nạp chưa hiển thị; đo cân bằng (đối chứng `BOON_ON = false`, hai nhóm `LV_CAP`) chờ người dùng đồng ý.
