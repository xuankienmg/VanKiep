# Tham khảo: cơ chế "Absorb" của Slotbound so với hợp thành của Cultivation Slots

> Tài liệu nghiên cứu, chưa sửa code. Ngày 2026-12-02.
> Nguồn về Slotbound phần lớn là **wiki do người chơi viết** (wikily.gg) và trang Steam. Chưa có patch note chính thức nào nói về absorb. Chỗ nào nguồn không nói rõ thì ghi **[chưa rõ]**.

## 1. Slotbound là gì

Roguelite thủ thành kiểu autobattler. Người chơi quay bàn slot 3×3 để chiêu mộ đơn vị, một nhà phát triển làm (Optima Arch), ra Steam ngày 12/11/2026, bản demo từ 10/7/2026. Ba biểu tượng giống nhau trên một trong 8 đường của bàn 3×3 thì chiêu mộ một đơn vị. Mỗi đơn vị khi xuất hiện rút ngẫu nhiên một bộ "Random Stats". [S1][S2]

Thể loại rất gần Cultivation Slots, nên đáng tham khảo trực tiếp.

## 2. Cơ chế Absorb của Slotbound

Slotbound không dùng chữ "merge". Họ gọi là **Absorb**: hiến đơn vị yếu để nuôi đơn vị mạnh. Trang Steam viết: *"Weaker units are sacrificed to feed the strong"* [S2].

### 2.1 Điều kiện

- Wiki chỉ ghi "kéo một đơn vị của bạn thả lên đơn vị khác". **Không thấy nhắc yêu cầu cùng lớp hay cùng bậc**, nên có vẻ hợp được bất kỳ hai đơn vị nào. **[chưa rõ: không nguồn nào khẳng định "hợp khác lớp" một cách tường minh]** [S3]
- Chỉ làm được **giữa hai trận**. [S3]
- Đơn vị đã **khoá** (Lock) thì bị bỏ qua. Lính Shadow và golem không bao giờ bị hấp thụ. [S3]
- Không tốn tài nguyên. Wiki và hướng dẫn đều không nhắc phí. [S3][S5]

### 2.2 Kết quả

**Absorb LV.** Người bị hấp thụ biến mất. Mỗi lần hấp thụ, người nhận được cộng Absorb LV như sau [S3]:

- +1 cơ bản;
- với mỗi Imprint của người bị hấp thụ: cộng (giá trị bậc + cấp Imprint − 1), trong đó Normal 1, Advanced 2, Rare 3, Legendary 4, Prism 5;
- cứ mỗi 3 Absorb LV của người bị hấp thụ thì +1 (làm tròn xuống);
- trait Lunchbox: +1 đến +5;
- nếu người nhận đã đầy ô Imprint, Imprint mới được **đổi thành Absorb LV**: Normal +1, Advanced +2, Rare +3, Legendary +5, Prism +8.

→ Đơn vị bị hấp thụ **càng xịn thì cho càng nhiều**, nhưng không cộng nguyên cấp như Cultivation Slots.

**Chỉ số.** Mỗi Absorb LV cộng rất ít. Dưới LV 30, mỗi cấp cho +1,5% HP, +1% tấn công, +0,5% tốc đánh; trên mốc đó tăng chậm lại. Ví dụ LV 10 chỉ được +13,5% HP và +9% tấn công. [S3]

**Sao và lớp phụ (subclass).** Mọi đơn vị bắt đầu ở 1 sao. Tới ngưỡng Absorb LV thì lên sao **và người chơi chọn một lớp phụ** (rẽ nhánh). [S3][S4]

| Bậc | 2 sao | 3 sao |
|---|---|---|
| Normal | LV 5 | LV 12 |
| Advanced | LV 6 | LV 14 |
| Rare | LV 8 | LV 18 |
| Legendary | LV 10 | LV 20 |
| Prism | LV 16 | LV 28 |

Khi chọn lớp phụ, chỉ số gốc được nhân theo mức tăng của Absorb LV hiện tại [S3]. Lời khuyên của hướng dẫn: đừng chọn lớp phụ chỉ vì nó trông công hay thủ hơn, và đừng chọn sớm trước khi biết vòng quay và nâng cấp sẽ cho gì [S5].

**Imprint (dấu ấn kỹ năng).** Người nhận lấy Imprint của người bị hấp thụ ở Lv.1. Nếu đã có Imprint đó thì nó lên một cấp, tối đa Lv.5. Imprint nào rơi ra tùy lớp và bậc của người bị hấp thụ, ví dụ Pierce đến từ Spearman, Guard, Outlaw. Số ô Imprint theo bậc: Normal 1, Advanced 2, Rare 3, Legendary 4, Prism 5. [S3][S6]

Ví dụ Imprint: *Pierce* xuyên thêm 1 mục tiêu với 25% ATK ở Lv.1, lên tới 3 mục tiêu với 35% ở Lv.5. *Lifesteal* hút 4% lên 12%. *Execute* kết liễu yêu dưới 10% HP, lên tới 18% [S6]. Khi đầy ô, Imprint mới hoặc thay một Imprint bạn chọn, hoặc đổi thành Absorb LV. **[chưa rõ: lúc nào ra trường hợp nào]** [S6]

**Trait và quirk.** Một bài hướng dẫn ghi rằng người bị hấp thụ truyền cả trait và quirk [S7]. Wiki thì không xác nhận [S3]. **[chưa rõ]**

### 2.3 Cách thao tác

- Bật **Absorb Mode** (nút Absorb, phím A, hoặc LB/L1 trên tay cầm), rồi **kéo thả** đơn vị này lên đơn vị kia. [S3]
- **Vượt giới hạn quân thì Absorb Mode tự bật.** [S3]
- **Absorb All**: khi một đơn vị đã đầy ô Imprint và còn đơn vị khác hấp thụ được, panel Imprint hiện nút này. Giữ nút để hấp thụ lần lượt: người vừa thả trước, rồi tới bậc thấp nhất, ít sao nhất, đứng gần nhất. Imprint thừa được đổi thành Absorb LV. [S3]
- **Lock**: bấm ổ khoá trên panel thông tin để bảo vệ một đơn vị khỏi mọi kiểu hấp thụ, kể cả Absorb All. [S3]

### 2.4 Giới hạn

- Quân tối đa **5 chỗ**. Nâng cấp Command Limit I–III đưa lên 8. Đơn vị Heavyweight chiếm 2 chỗ. [S3][S4]
- **Vượt giới hạn thì bàn slot không quay được** (trừ khi dùng Fate Stone). [S4]
- Vì vậy absorb vừa là cách mạnh lên, vừa là **cách dọn chỗ để quay tiếp**: quay, đánh giá, hấp thụ đơn vị thừa, rồi lặp lại. [S5][S7]

### 2.5 Xem trước kết quả

**[chưa rõ]** Không nguồn nào mô tả màn xem trước kết quả hấp thụ (chẳng hạn LV trước và sau, sao, Imprint nhận được) [S3][S5][S6]. Hướng dẫn chỉ khuyên xem random stats, Imprint và vai trò của cả hai đơn vị trước khi hấp thụ [S5]. Muốn chắc thì phải chơi demo xem tận mắt.

## 3. Hợp thành hiện tại của Cultivation Slots (theo code)

- **Điều kiện**: `Game.can_merge()` ([game.gd:358](../godot/scripts/game.gd)) chỉ kiểm tra hai người **cùng môn**. Hợp được trên sân hoặc trong Tàng Kinh Các, không tốn gì.
- **Kết quả**: `Game.merge()` ([game.gd:365](../godot/scripts/game.gd)):
  - người nhận cộng **toàn bộ tu vi** của người bị hợp;
  - thừa kế bị động mà người nhận chưa có;
  - nếu người nhận đang ở Tàng Kinh Các còn người bị hợp ở trên sân, người nhận đứng vào chỗ đó;
  - mỗi tu vi thêm cho **+25%** HP, sát thương và hồi máu (`PTS_BONUS`);
  - Trúc Cơ ở tu vi 6 thì nhận chủ động và **tự động** đủ hai bị động; Kết Đan ở tu vi 11 thì HP ×1,25 và nhận thần thông **cố định** của môn;
  - cây kỹ năng có `merge_bonus_first` cộng thêm tu vi cho lần hợp đầu.
- **Thao tác**: kéo thả, không cần bật chế độ nào.
  - Trên sân: `_can_drop_data` ([battle_view.gd:234](../godot/scripts/battle_view.gd)) **ưu tiên hợp thành hơn đổi chỗ** khi thả lên người cùng môn.
  - Trong Tàng Kinh Các: `_card_can_drop` ([main.gd:1289](../godot/scripts/main.gd)).
  - Panel chi tiết có danh sách nút "+ Kiếm tu Kim (tu vi 1)" ([main.gd:886](../godot/scripts/main.gd)).
- **Xem trước**: khi kéo, người nhận sáng lên và hiện chữ "Hợp thành" ([battle_view.gd:404-409](../godot/scripts/battle_view.gd)). Panel có thanh tiến độ "còn N lần hợp thành → Trúc Cơ". **Không có** xem trước tu vi hay chỉ số sau khi hợp, không có xác nhận, không có hoàn tác.
- **Giới hạn**: trên sân không giới hạn số người, Tàng Kinh Các tối đa 6. Đệ tử vượt sức chứa tự tán công thành +1 linh thạch. Tán công lúc nào cũng được 1 linh thạch, bất kể tu vi.
- **Bot**: [balance.gd](../godot/tests/balance.gd) hợp tham lam (`u.pts >= o.pts`) cho tới khi hết cặp, rồi xếp tất cả lên sân.
  - Ghi chú cân bằng trong đặc tả: bot chỉ lên Trúc Cơ ở **khoảng 2,5% số ván**, vì mỗi ván chỉ chiêu mộ khoảng 6 đệ tử chia cho 4 môn.
  - Các phương án trong `VARIANTS` đang thử ngưỡng 2/4, tức là đã có hướng hạ ngưỡng.
  - Cột "giá" (`v[4]`) khai báo nhưng hàm `play()` không dùng.
- **Lệch giữa đặc tả và code**:
  - Đặc tả nhắc **truyền công** ở mục 10 và mục kiểm tra cảnh giới ("truyền công khác môn bị chặn", "chọn linh căn khi truyền công"), nhưng code không có hàm nào như vậy.
  - Cờ `pending` cùng `learn_skill()` và UI "Đột phá! Chọn một kĩ năng bị động" ([main.gd:864](../godot/scripts/main.gd)) vẫn còn, nhưng không chỗ nào đặt `pending = true`, nên đó là code chết.

## 4. Bảng so sánh

| Khía cạnh | Slotbound (Absorb) | Cultivation Slots (Hợp thành) |
|---|---|---|
| Điều kiện | Có vẻ mọi đơn vị, trừ đơn vị đã khoá, Shadow và golem [chưa rõ chuyện khác lớp] | Chỉ cùng môn phái |
| Lúc nào | Giữa hai trận | Pha chuẩn bị |
| Chi phí | Không | Không |
| Người nhận được gì | +1 LV cộng thưởng theo Imprint và LV của người bị hấp thụ | Cộng nguyên tu vi của người bị hợp |
| Chỉ số mỗi cấp | Rất nhỏ (+1,5% HP, +1% ATK) | Rất lớn (+25% HP, sát thương, hồi máu) |
| Mốc tiến hoá | 2 sao và 3 sao, ngưỡng theo bậc (Normal 5/12) | Trúc Cơ 6, Kết Đan 11 |
| Lựa chọn khi lên mốc | **Chọn lớp phụ** (rẽ nhánh) | Tự động: đủ hai bị động, chủ động và thần thông cố định |
| Kỹ năng truyền qua | Imprint nhận ở Lv.1 hoặc +1 cấp, tối đa Lv.5; số ô giới hạn theo bậc; Imprint thừa đổi thành LV | Bị động a/b mà người nhận chưa có; bị động trùng thì **mất trắng** |
| Thao tác | Bật Absorb Mode rồi kéo thả; Absorb All; Lock | Kéo thả trực tiếp (hợp được ưu tiên hơn đổi chỗ) hoặc bấm nút trong panel |
| Chống hợp nhầm | Phải bật mode riêng, có Lock | Không có. Thả lên người cùng môn là hợp luôn, không hoàn tác được |
| Giới hạn quân | 5 (tối đa 8); vượt thì không quay được và mode tự bật | Sân không giới hạn, Tàng Kinh Các 6; vượt thì tự tán công +1 |
| Áp lực phải hợp | Cao: hấp thụ là cách dọn chỗ để quay tiếp | Thấp: còn tán công, mà sân thì không giới hạn |
| Xem trước | [chưa rõ] | Chỉ có chữ "Hợp thành" và thanh tiến độ |
| Tần suất lên mốc | Thường gặp (cốt lõi của vòng chơi) [S1][S5] | Hiếm, khoảng 2,5% số ván lên Trúc Cơ |

## 5. Đề xuất

### Đề xuất 1. Xem trước kết quả khi kéo và trong nút hợp (nên học, rủi ro thấp)

Khi kéo một đệ tử lên người cùng môn, nhãn nổi trên người nhận hiện đủ thông tin thay cho chữ "Hợp thành", ví dụ:

> Tu vi 3→5 · +50%→+100% · thừa kế Phân Quang Kiếm · còn 1 lần → Trúc Cơ

Nếu lần hợp này đủ đột phá thì tô vàng và ghi "Đột phá Trúc Cơ: mở Ngự Kiếm Phi Hành". Nút "+ Kiếm tu Kim (tu vi 1)" trong panel cũng ghi kết quả sau khi hợp. Slotbound không có tài liệu nào về phần này, nên đây là chỗ Cultivation Slots có thể làm tốt hơn họ.

- **Cân bằng**: không ảnh hưởng.
- **Code phải sửa**:
  - thêm hàm thuần `Game.merge_preview(target_id, donor_id) -> Dictionary` trong [game.gd](../godot/scripts/game.gd), dùng chung công thức với `merge()`, kể cả `merge_bonus_first`;
  - vẽ nhãn trong `_draw` của [battle_view.gd](../godot/scripts/battle_view.gd) (dòng 404-409);
  - sửa chữ của nút ở [main.gd:886](../godot/scripts/main.gd), và hiện tooltip khi thả trong Tàng Kinh Các;
  - thêm một test trong `sim_test.gd` kiểm tra preview khớp với kết quả `merge()` thật.

### Đề xuất 2. Tách hợp thành khỏi đổi chỗ để chống hợp nhầm (nên học, rủi ro thấp)

Hiện nay thả một Kiếm tu lên Kiếm tu khác trên sân là **hợp luôn**, nên không thể đổi chỗ hai người cùng môn bằng cách thả lên nhau, và cũng không hoàn tác được. Slotbound tránh chuyện này bằng Absorb Mode riêng và nút Lock. Với Cultivation Slots, cách gọn nhất là:

- (a) Thả trên sân mặc định là **đổi chỗ**. Muốn hợp thì giữ Shift khi thả, hoặc thả lên ô "Hợp" nhỏ hiện ra trên đầu người nhận khi đang kéo.
- hoặc (b) giữ hành vi hiện tại nhưng thêm **"Hoàn tác hợp thành"** một bước, chỉ trong pha chuẩn bị và trước khi khai quẻ tiếp, để luồng ngẫu nhiên vẫn tái lập được.

- **Cân bằng**: không ảnh hưởng.
- **Code phải sửa**:
  - `_can_drop_data` và `_drop_data` trong [battle_view.gd](../godot/scripts/battle_view.gd);
  - `_card_can_drop` trong [main.gd](../godot/scripts/main.gd);
  - nếu chọn (b): lưu ảnh chụp `units` và `first_merge_used` trong `Game.merge()`, thêm hàm `undo_merge()` và nút trong panel;
  - sửa dòng hướng dẫn ở [main.gd:789](../godot/scripts/main.gd) và mục "Sơn môn" trong đặc tả.

### Đề xuất 3. Hợp khác môn với lượng tu vi giảm (học có chọn lọc, cân bằng lớn nhất)

Đây là nút thắt chính. Mỗi ván chỉ chiêu mộ khoảng 6 đệ tử chia cho 4 môn, nên cùng-môn-mới-hợp gần như không bao giờ chạm Trúc Cơ. Slotbound cho hấp thụ rộng rãi (có vẻ khác lớp cũng được). Đề xuất cho Cultivation Slots: **cho phép hợp khác môn**, nhưng người bị hợp khác môn chỉ cho `max(1, pts / 2)` tu vi, không truyền công pháp, và tên gọi đổi thành "Thôn phệ" hay "Luyện hoá" cho hợp chủ đề. Hợp cùng môn vẫn cộng đủ và truyền công pháp, nên vẫn có lý do theo đuổi một môn.

- **Cân bằng**: tác động lớn.
  - Mỗi ván sẽ hợp nhiều hơn hẳn, tỷ lệ lên Trúc Cơ có thể tăng từ khoảng 2,5% lên vài chục phần trăm.
  - Phải chỉnh lại cùng lúc `PTS_BONUS`, ngưỡng Trúc Cơ/Kết Đan và sức mạnh yêu (`ENEMY_HP_MULT`, `ENEMY_DMG_MULT`).
  - Đổi lại, bố cục đa môn (Thể tu đỡ đòn, Đan sư hồi máu) bị cám dỗ dồn hết vào một "carry". Slotbound cũng có rủi ro này, nên hướng dẫn của họ khuyên đừng hấp thụ healer hay DPS chỉ để nuôi một đơn vị [S5].
  - Tán công vẫn cho +1 linh thạch, nên người chơi phải chọn giữa linh thạch và tu vi.
  - Phương án thay thế nhẹ hơn: giữ cùng môn, chỉ hạ ngưỡng xuống 3/6 hoặc 4/8. `VARIANTS` đã có biến thể 2/4.
- **Code phải sửa**:
  - `can_merge()` và `merge()` trong [game.gd](../godot/scripts/game.gd): tham số "khác môn" và hệ số chia đôi (để `static var` cho bot chỉnh);
  - danh sách `mates` trong [main.gd:874](../godot/scripts/main.gd) và `_card_can_drop`;
  - [balance.gd](../godot/tests/balance.gd): bot cần chiến lược hợp khác môn (ví dụ chỉ dồn vào môn đang có tu vi cao nhất), thêm cột "% Trúc Cơ", và bỏ hoặc dùng cột `v[4]`;
  - mục "Cảnh giới & hợp thành" trong đặc tả.

### Đề xuất 4. Công pháp trùng đổi thành tu vi, thay vì mất trắng (nên học, rủi ro thấp)

Slotbound không để Imprint bị phí: Imprint trùng lên cấp, đầy ô thì đổi thành Absorb LV. Ở Cultivation Slots, nếu người bị hợp mang bị động mà người nhận đã có thì phần đó mất trắng. Đề xuất: **mỗi bị động trùng cho thêm +1 tu vi**, hoặc +0,5 tu vi nếu muốn nhẹ hơn. Nhờ vậy người chơi có lý do chọn ai làm người nhận và ai làm người bị hợp, dù chỉ được rút 1 trong 2 bị động.

- **Cân bằng**: nhỏ đến vừa. Một lần hợp có thể cho 2 tu vi thay vì 1, nên tới Trúc Cơ nhanh hơn khoảng 30-50% trong những trường hợp trùng. Cần chạy lại `balance.gd`, có thể phải tăng ngưỡng thêm 1.
- **Code phải sửa**:
  - vòng `for sk in d.skills` trong `Game.merge()` ([game.gd:376](../godot/scripts/game.gd)) và dòng log;
  - `merge_preview` (đề xuất 1);
  - chữ trong panel ở [main.gd:863](../godot/scripts/main.gd);
  - đặc tả, mục bị động "thừa kế khi hợp thành".

### Đề xuất 5. Đột phá có lựa chọn rẽ nhánh (học có chọn lọc). Tránh copy kiểu chỉ số nhỏ giọt và giới hạn quân cứng

Cái hay nhất của Slotbound là **chọn lớp phụ khi lên sao**. Cultivation Slots hiện cho mọi thứ tự động khi đột phá. Đề xuất cho Kết Đan **chọn 1 trong 2 thần thông** của môn, hoặc cho Trúc Cơ chọn 1 trong 2 biến thể chủ động. UI chọn và cờ `pending` đã có sẵn trong code nhưng chưa dùng, nên chi phí làm thấp.

Những điểm **không nên học**:

- **Chỉ số tăng nhỏ giọt mỗi cấp** (+1% ATK): hợp được nhiều lần thì hợp lý, nhưng Cultivation Slots chỉ hợp vài lần mỗi ván. Nên giữ mức thưởng lớn mỗi tu vi.
- **Giới hạn quân cứng chặn luôn việc quay** cùng Absorb All: Cultivation Slots đã chọn sân không giới hạn và cho tự tán công khi tràn. Ép hợp kiểu Slotbound sẽ đổi hẳn nhịp chơi, không đáng nếu chỉ để tăng số lần hợp.

- **Cân bằng**: vừa. Cần thêm 4 thần thông mới (một mỗi môn), và bot phải chọn ngẫu nhiên hoặc theo luật để đo tỷ lệ từng lựa chọn. Đặc tả vốn đã muốn đo "thần thông nào được chọn".
- **Code phải sửa**:
  - `SECT[*].ult` trong `data.gd`, chuyển thành mảng hai phần tử;
  - `Game.merge()`: đặt `pending` khi lên Kết Đan thay vì gán cố định;
  - `learn_skill()`, `battle.gd` (logic thần thông mới), UI ở [main.gd:864](../godot/scripts/main.gd);
  - phần chọn trong `balance.gd`, và `stats.ket_dan` ghi lựa chọn.

## 6. Thứ tự gợi ý

> **Cập nhật 2026-12-02:** đã làm đề xuất 1 và 2, theo phương án (a): ô "Hợp" trên đầu, hoặc giữ Shift; thả lên thân là đổi chỗ. Chưa làm hoàn tác (phương án b).

1 và 2 trước: chỉ sửa UI, không đụng cân bằng. Sau đó tới 4, rồi thử 3 hoặc hạ ngưỡng bằng `balance.gd`, vì 3 và 4 cộng dồn với nhau nên chỉnh từng cái một. Đề xuất 5 làm khi có thời gian thiết kế thêm nội dung. Tiện thể nên quyết định có giữ "truyền công" trong đặc tả hay không, vì code chưa có.

## Nguồn

- [S1] Steam, Slotbound (trang game): https://store.steampowered.com/app/4906570
- [S2] Steam, Slotbound Demo: https://store.steampowered.com/app/4906570/Slotbound_Demo/
- [S3] Wikily, "Absorb and Stars" (wiki do người chơi viết): https://wikily.gg/slotbound/absorb-and-stars
- [S4] Wikily, trang chính và FAQ Slotbound: https://wikily.gg/slotbound
- [S5] GamerBlurb, "Slotbound Tips and Tricks": https://gamerblurb.com/articles/slotbound-tips-and-tricks
- [S6] Wikily, "Imprints": https://wikily.gg/slotbound/imprints
- [S7] Rosenberry Rooms, "Slotbound Advanced Guide" (trang chặn truy cập trực tiếp; chỉ đọc được qua đoạn trích của kết quả tìm kiếm): https://www.rosenberryrooms.com/?p=373252
