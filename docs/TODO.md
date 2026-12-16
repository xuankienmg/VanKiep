# Việc làm sau

Danh sách ý tưởng và việc đã bàn nhưng chưa làm. Lỗi và chỗ lệch giữa đặc tả với code nằm ở `docs/viec-ton-dong.md`. Khi bắt tay vào một mục: viết đặc tả trong `docs/superpowers/specs/`, rồi xoá mục đó ở đây (hoặc ghi link sang đặc tả).

## Đổi "Khai quẻ" → "Chiêu mộ" ở phần cây kĩ năng (cho ticket cây)

Ngày 2026-12-04 đã đổi tên "Khai quẻ" thành "Chiêu mộ" trong game và tài liệu hiện hành. Riêng phần cây kĩ năng do ticket khác phụ trách nên chưa đổi, còn 3 chỗ:

- `godot/data/skill_tree.json` (nút Đại Diễn): "Lần khai quẻ đầu mỗi đợt −20% giá".
- `godot/scripts/meta.gd` dòng ~165–166: "Khai quẻ đầu miễn phí", "Lần khai quẻ đầu mỗi đợt".
- `cay-ky-nang-dac-ta.md`: 3 chỗ.

## Nút Song Truyền vô dụng sau khi chỉ cho hợp cùng môn (cho ticket cây)

Từ 2026-12-11 chỉ hợp được đệ tử cùng môn (`Game.can_merge`), nên nút `cp.hop_hai` Song Truyền (cờ `cross_merge_two`: hợp khác môn học 2 bị động) không còn tác dụng. Nhánh khác môn của `Game.merged_skills` vẫn giữ (có test hàm thuần) để ticket cây quyết: đổi hiệu ứng nút hoặc đánh dấu `coming_soon`, rồi xoá nhánh đó cùng màu viền "khác môn" trong `battle_view.gd`.

## Phần còn lại của việc định hình vai 4 môn (2026-12-07)

Spec: `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md`.

- Icon mới cho bị động **Chưởng Tâm Lôi** (`loi.ho_the`, đang mượn icon Ngũ Lôi Oanh Đỉnh) và **Bạo Khí Đan Hương** (`dan.kim_dan`, đang mượn icon Bách Thảo Quyết). Icon cũ `dan.kim_dan_cu.png` và ô atlas cũ của `loi.ho_the` không còn dùng.
- Hiện đặc tính bẩm sinh của môn trên UI (Lôi: đòn đánh nổ lan; Đan: đòn đánh gây độc). UI hiện chỉ hiện tên thần thông.

## Thêm môn phái mới (đề xuất 2026-12-04, chưa chọn)

Bốn môn hiện có, mỗi môn một vai: Thể tu chặn tuyến đầu, Kiếm tu gây sát thương tầm xa, Lôi phù sư đánh diện rộng và khống chế, Đan sư hồi máu. Còn trống ba hướng: **điều khiển theo vùng trên sân**, **triệu hồi**, và **đánh đổi rủi ro**.

### 1. Trận pháp sư — đề xuất chọn

Bày trận đồ, điều khiển chiến trường theo vị trí.

- **Cách chơi:** đánh yếu (tầm 3, công thấp, máu trung bình). Sức mạnh nằm ở **trận nhãn**: một vùng tròn cố định đặt ngay chỗ Trận sư đứng lúc vào trận. Đồng môn đứng trong vùng được cộng sức, yêu đi qua thì bị chậm. Cách xếp đội trước trận trở thành quyết định chiến thuật thật sự.
- **Chủ động (Trúc Cơ), Bát Quái Mê Trận:** mỗi 8 giây, yêu trong vùng bị chậm 40% và gây ít hơn 15% sát thương trong 3 giây.
- **Thần thông (Kết Đan), Chu Thiên Tinh Đấu Đại Trận:** mỗi đợt một lần, khi yêu đầu tiên tới giữa sân thì cả sân thành trận: đồng môn +30% công trong 6 giây.
- **Hướng bị động:** to hơn hoặc thêm trận nhãn, trận gây sát thương, trận hồi máu nhẹ, yêu chết trong trận nổ lan, trận khắc theo ngũ hành của yêu.
- **Vì sao hợp:**
  - Ăn khớp với chủ đề Cửu Cung Bàn và bát quái.
  - Tận dụng sân 3 hàng và phần kéo thả đệ tử.
  - Dùng lại cơ chế có sẵn: làm chậm, giảm sát thương (`weaken_aura` của Bách Hoa Mê Hương), hào quang (`aura_aspd` của Dẫn Lôi). Không cần thêm loại thực thể mới.
  - Chi phí code thấp nhất.

### 2. Ngự thú sư

Triệu hồi linh thú làm vật chặn.

- **Cách chơi:** bản thân đứng xa và yếu. Mỗi đợt thả 1–2 linh thú (hồ ly, linh hạc) chạy lên chặn đường; linh thú chết thì hồi lại sau vài giây. Tạo thêm thân chặn mà không tốn chỗ trong đội hình.
- **Chủ động:** gọi thêm 1 linh thú.
- **Thần thông:** linh thú hoá thành thần thú trong 8 giây.
- **Hướng bị động:** thêm linh thú, linh thú hút máu, linh thú chết thì nổ, linh thú thừa hưởng ngũ hành của chủ.
- **Chi phí:** cao.
  - Trận đấu phải hỗ trợ đơn vị phe ta được sinh ra giữa trận. Hiện mới có chiêu gọi hồ ly của boss Hồ Vương, và chiêu đó ở phía yêu.
  - Cần sprite riêng cho linh thú.

### 3. Huyết tu (ma tu)

Đổi máu lấy sức mạnh, rủi ro cao.

- **Cách chơi:** cận chiến, càng mất máu càng mạnh. Mỗi đòn đánh tự trừ 2% máu, đổi lại hút máu. Dưới 30% máu thì công tăng gấp đôi. Rất hợp đi chung Đan sư.
- **Chủ động, Huyết Tế:** đốt 20% máu để đòn kế gây ×3 sát thương lan.
- **Thần thông:** chết thì hoá huyết ảnh, đánh tiếp 3 giây.
- **Hướng bị động:** hút máu, cộng công theo máu đã mất, không chết lần đầu, bắt đầu mỗi đợt ở 70% máu nhưng công tăng.
- **Rủi ro:** dễ lệch cân bằng vì cộng hưởng mạnh với hồi máu; cần đo bằng `tests/passive_power.gd`.

### 4. Cầm sư (âm tu)

Hỗ trợ bằng tiếng đàn.

- **Cách chơi:** không gây sát thương chính. Tấu khúc luân phiên: khúc chiến (đồng môn +tốc đánh) và khúc an (hồi máu nhẹ). Bị động thêm chiêu ru ngủ yêu.
- **Rủi ro:** trùng vai với Dẫn Lôi Quyết và Đan sư, nên khó tạo khác biệt.

### So sánh

| | Vai trò mới | Chi phí code | Rủi ro cân bằng | Hợp chủ đề |
|---|---|---|---|---|
| **Trận pháp sư** | Điều khiển vùng | Thấp | Trung bình | Rất hợp (bát quái) |
| Ngự thú sư | Triệu hồi | Cao | Trung bình | Hợp |
| Huyết tu | Đánh đổi rủi ro | Trung bình | Cao | Hợp |
| Cầm sư | Hỗ trợ | Thấp | Thấp | Trùng vai |

### Phần việc chung cho môn nào cũng phải làm

- **Dữ liệu:** thêm mục `VK.SECT` (chỉ số, chủ động, thần thông, sprite). `VK.SECT_KEYS` hiện có 4 môn; một số chỗ trong code ghi cứng 4 môn (vd `rng.randi_range(0, 3)` trong `game.gd`), cần rà lại.
- **Bàn quay Cửu Cung:** thêm 1 biểu tượng (`VK.SYM`, `SYM_TEX`, `sym_weights`). Đổi tỉ lệ ra các biểu tượng ảnh hưởng kinh tế chiêu mộ.
- **Bị động:** 6 bị động (3 Luyện Khí, 3 Trúc Cơ theo môn), mỗi cái 5 cấp. Thêm một hàng icon vào `passive_icons.png` (hoặc ảnh gộp mới) và `Passives.ICON_ROWS`.
- **Ảnh (giao cho Codex):** chibi Luyện Khí, Trúc Cơ, Kết Đan; chân dung; sprite thường; biểu tượng trên bàn quay; icon trên thẻ Phường Thị.
- **Hiệu ứng và âm thanh:** đòn đánh trong `ATTACK_FX` (pixelfx đủ 5 hành, `tests/fx_test.gd`), âm thanh (`tests/audio_test.gd`).
- **Phường Thị:** bùa theo môn trong `data/items.json`.
- **Bot và test:** `tests/bot.gd`, `sim_test.gd`, `passive_test.gd`.
- **Cân bằng:** `balance.gd` và `passive_power.gd`, theo skill `balancing-van-kiep`. Không sửa cây kĩ năng (ticket khác phụ trách); nếu môn mới cần nút cây thì báo ticket đó.
- **Tài liệu:** `van-kiep-dac-ta.md`, `docs/balance.md`, `godot/assets/MANIFEST.md`.

**Bước tiếp theo:** chọn môn, rồi viết đặc tả chi tiết (chỉ số, 6 bị động với số liệu, chủ động, thần thông, biểu tượng bàn quay), duyệt xong mới làm.

## Hoá cho bị động Luyện Khí (để sau)

Bản 1 của spec ba cảnh giới (`docs/superpowers/specs/2026-12-15-bi-dong-ba-canh-gioi-design.md` §4.1) có bảng 16 bản Hoá cho bị động Luyện Khí (ví dụ Kim Chung Tráo → Chung Minh: khiên vỡ thì choáng). Bản 2 chỉ Hoá tuyệt kĩ, nên phần này để sau. Nếu làm, có thể dùng làm phần thưởng của Đại Thành (bị động Lv5 khi Kết Đan).
