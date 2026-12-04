# Đan sư nữ: thiết kế lại bộ kĩ năng

Ngày: 2026-12-04. Trạng thái: **đã duyệt, đã làm** (2026-12-04).

Đan sư được vẽ lại thành nữ đan sư (`output/2026-12-04_dan_su_nu/codex_task.md`). Bộ kĩ năng cũ gần như chỉ có hồi máu: chủ động hồi cả đội tức thì, và 6 bị động đều xoay quanh hồi máu hoặc giảm sát thương. Bộ mới giữ vai trò hồi máu, nhưng thêm hai hướng chơi:

- **Vị trí quan trọng:** chiêu chủ động hồi theo vùng quanh Đan sư, thay cho hồi cả sân.
- **Đan dược hai mặt:** viên đan vừa chữa người mình, vừa hạ độc yêu và làm yêu yếu đi.

## Không đổi

- Chỉ số gốc: 30 máu, 3 công, tốc đánh 1,0, tầm 3.
- Hồi máu cơ bản: mỗi nhịp hồi người thiếu máu nhất trong tầm 3.
- Đòn đánh thường: ném viên đan (đạn `missile`).

## Chủ động (từ Trúc Cơ): Thanh Mộc Đan Lô (thay Linh Đan Phổ Tế)

| | Cũ: Linh Đan Phổ Tế | Mới: Thanh Mộc Đan Lô |
|---|---|---|
| Nhịp | mỗi 8s, lần đầu ở giây 4 | giữ nguyên |
| Hiệu ứng | hồi ngay 12,6 HP cho **cả đội**, mọi nơi trên sân | lập lò đan tại chỗ: trong **4s**, đồng môn (kể cả bản thân) trong **bán kính 2,5** hồi **3,5 HP/giây** |
| Tổng hồi | 12,6 mỗi người | tối đa 14 mỗi người, chỉ khi đứng gần |

Cách làm: dùng cơ chế hồi dần `hot` / `hot_t` sẵn có (cùng cơ chế với Cam Lộ). Lấy giá trị lớn hơn, không cộng dồn. Có nhân `pm` (tu vi) như các chiêu khác.

## Thần thông (Kết Đan): Cửu Chuyển Hoàn Hồn Đan

Giữ nguyên cơ chế cũ: mỗi đợt một lần, hồi sinh đồng môn đầu tiên bị hạ với 50% HP. Thêm một điểm: người được hồi sinh **miễn mọi sát thương trong 1,5s**, để không bị hạ lại ngay khi đứng dậy giữa bầy yêu.

## Bị động (6 ô, mỗi ô 5 cấp, hiệu ứng mở ở Lv3, mạnh hơn ở Lv5)

| Ô | Tầng | Tên | Chỉ số / cấp | Lv3 | Lv5 | So với cũ |
|---|---|---|---|---|---|---|
| `dan.a` | Luyện Khí | Hồi Xuân Đan | +12 máu, +4 hồi | +15% tốc hồi | +30% tốc hồi | giữ nguyên |
| `dan.bo_de` | Luyện Khí | **Cam Lộ Ngọc Dịch** | +10 máu, +2 hồi | người được hồi nhận thêm 1,4 HP/s trong 3s | 2,8 HP/s | đổi tên từ Bồ Đề Cam Lộ, giữ cơ chế |
| `dan.doc_dan` | Luyện Khí | **Mộc Linh Độc Đan** (mới) | +1 công, +10 máu | đòn ném đan gây độc: 2 sát thương/giây trong 3s | 4/giây | **thay Thanh Tâm Chú** (giảm sát thương cho người được hồi) |
| `dan.b` | Trúc Cơ | Hộ Tâm Đan | +20 máu, +1 hồi | hồi 2 người mỗi nhịp | 3 người | giữ nguyên |
| `dan.bach_thao` | Trúc Cơ | Bách Thảo Quyết | +3 hồi, +12 máu | mỗi 5s cả đội nhận khiên 10 | khiên 20 | giữ nguyên |
| `dan.hoa_huong` | Trúc Cơ | **Bách Hoa Mê Hương** (mới) | +14 máu, +2 hồi | yêu trong bán kính 2 quanh Đan sư gây ít hơn 10% sát thương | ít hơn 20% | **thay Diệu Thủ Hồi Xuân** (hồi máu chí mạng) |

Quy tắc chung giữ nguyên: bị động chỉ có hiệu ứng khi người sở hữu là Đan sư; người môn khác chỉ nhận phần chỉ số cộng.

### Hai kiểu hiệu ứng mới (thêm vào `VK.FX_TYPES`)

- **`poison_on_hit`** `{per_sec, dur}`: đòn đánh thường của người sở hữu đặt độc lên yêu trúng đòn. Yêu bị độc mất `per_sec × pm` HP mỗi giây trong `dur` giây. Trúng lại thì làm mới thời gian, lấy mức độc lớn hơn, không cộng dồn. Sát thương độc không tính khắc chế ngũ hành và không gây hiệu ứng "khi đánh trúng". Hiện số xanh lá nhỏ mỗi giây. Vfx `sk_slow` tông xanh, chỉ đổi màu, không cần sprite mới.
- **`weaken_aura`** `{pct, radius}`: yêu trong `radius` quanh người sở hữu gây sát thương × (1 − pct). Nhiều Đan sư cùng có thì lấy mức lớn nhất, không cộng dồn, trần 30%. Vfx `sk_aura` nhạt.

Hai kiểu cũ `heal_dr` và `heal_crit` không còn ô nào dùng. Giữ code và test của chúng để sau này dùng lại.

## Ảnh hưởng

- **Icon:** `passive_icons.png` hàng thứ 4 (Đan sư) sẽ lệch nghĩa với `dan.doc_dan` và `dan.hoa_huong`. Tạm dùng icon cũ ở cùng vị trí; brief vẽ icon mới thêm vào task Codex của nữ đan sư.
- **Test:** cập nhật `passive_test.gd` (thay test `heal_dr` và `heal_crit` bằng test độc và mê hương, giữ test hàm thuần của hai kiểu cũ) và `sim_test.gd` (danh sách bị động Luyện Khí rút ngẫu nhiên).
- **Cân bằng:** chiêu chủ động mới hồi ít hơn khi đội đứng rải rác, đổi lại có độc và giảm sát thương nhận. Chạy lại `balance.gd` (cây trống / cây đầy) và so với mức hiện tại (87,3% / 99,0%). Nếu lệch quá 3 điểm thì chỉnh `per_sec` của độc hoặc `pct` của mê hương trước.
