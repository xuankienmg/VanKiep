# Cultivation Slots — Mở rộng roguelite: cấu trúc ván, thăng cấp, độ khó, meta

Ngày: 2026-12-02 · Trạng thái: chờ duyệt · Liên quan: `van-kiep-dac-ta.md`, `cay-ky-nang-dac-ta.md`, `design/codex-asset-brief.md`

## Mục tiêu

Biến ván 6 đợt hiện tại thành một hành trình roguelite **rất khó (hardcore)**: một ván dài 3 chương, mỗi chương 10 đợt (30 đợt, khoảng 45–60 phút); giữa các đợt có ngã rẽ; đệ tử mạnh lên bằng hợp thành và độ kiếp; người chơi tích luỹ sức mạnh và nội dung qua nhiều ván.

**Cách triển khai:** làm trọn chương 1 trước (cách A). Chương 1 có đủ mọi cơ chế mới; chơi thử và cân bằng bằng bot xong mới làm chương 2–3. Chương, đợt, sự kiện, cổ vật, đan dược và công pháp đều nằm trong file dữ liệu JSON, nên thêm chương sau chủ yếu là nhập dữ liệu.

**Ngoài phạm vi:** bản đồ nhánh kiểu Slay the Spire, chế độ vô tận, chơi nhiều người.

**Trong phạm vi vì ván dài:** tự lưu sau mỗi đợt để thoát game rồi chơi tiếp (mục 1).

---

## 1. Cấu trúc ván và đường độ khó

![Cấu trúc ván](img/run_structure.svg)

| Chương | Bối cảnh | Yêu chủ đạo | Đầu lĩnh (đợt 5) | Boss (đợt 10) | Hành thiên về |
|---|---|---|---|---|---|
| 1. Sơn Môn | sân tông môn (nền hiện tại) | Yêu lang, Phong hồ, Thạch quy | Lang Vương (tạm dùng ảnh Yêu lang phóng to, tô màu) | Huyết Ảnh Ma Quân (đã có ảnh) | Mộc, Hỏa, Thổ |
| 2. Hắc Phong Lâm | rừng trúc đêm | 2 loại yêu mới, cộng loại cũ bản nâng cấp | đầu lĩnh mới | boss mới | Thủy, Kim |
| 3. Vạn Kiếp Uyên | vực ma khí | 2 loại yêu mới, trong đó có loại **vòng qua người chặn** | đầu lĩnh mới | boss cuối 2 giai đoạn | cả 5 hành |

**Luật:**
- Một ván gồm 30 đợt, đánh số liên tục `w = 1…30`.
- Đợt 5 của mỗi chương có **đầu lĩnh** (mini-boss: HP khoảng 40% boss, một kĩ năng). Sau đợt 5 không có ngã rẽ mà sang **nghỉ chân**: linh mạch hồi 25% số đã mất, chọn 1 trong 3 cổ vật thường.
- Đợt 10 của mỗi chương là đợt boss. Sau đợt boss không có ngã rẽ mà sang **chuyển chương**: linh mạch hồi 50% số đã mất (làm tròn lên), chọn 1 trong 3 cổ vật, đổi nền. Đệ tử, linh thạch và cổ vật giữ nguyên.
- Thua bất kỳ đợt nào là hết ván.
- **Tự lưu:** sau mỗi đợt (lúc trước màn ngã rẽ), lưu toàn bộ trạng thái ván vào `user://run.json`, gồm cả trạng thái các luồng ngẫu nhiên. Màn hình chính có nút "Tiếp tục" khi còn file lưu. Thua hoặc phá đảo thì xoá file lưu. Không lưu giữa trận.
- **Đạo Vận** = 1 × số đợt đã vượt + 2 × số đầu lĩnh + 5 × số boss đã hạ, nhân với hệ số bậc Kiếp (phần 4). Các nguồn Đạo Vận hiện có (theo ngũ hành, hợp thành, Kết Đan) vẫn giữ.

**Đường độ khó:**

![Đường độ khó](img/difficulty_curve.svg)

| Đại lượng | Công thức | Đợt 10 | Đợt 20 | Đợt 30 |
|---|---|---|---|---|
| HP yêu | ×1,07^(w−1) | ×1,84 | ×3,62 | ×7,11 |
| Sát thương yêu | ×1,035^(w−1) | ×1,36 | ×1,92 | ×2,71 |
| Số yêu mỗi đợt | theo bảng đợt trong `chapters.json` | 6–10 | 10–14 | 15–20 |

- Đầu lĩnh và boss không áp hệ số số lượng; HP của chúng đặt trong dữ liệu chương (vẫn nhân hệ số HP theo đợt).
- Mọi hệ số (cơ số HP, cơ số sát thương, thưởng linh thạch mỗi đợt, linh mạch hồi khi chuyển chương) nằm trong `godot/data/chapters.json`, có giá trị mặc định như bảng trên.

**Mục tiêu độ khó, đo bằng bot (phần 5):**

| Cấu hình | Qua chương 1 | Qua chương 2 | Phá đảo |
|---|---|---|---|
| Cây kĩ năng trống | ~25% | ~8% | **dưới 5%** |
| Cây kĩ năng đầy | ~90% | ~70% | **~50%** |

Bot chơi kém hơn người, nên tỷ lệ của người chơi khá sẽ cao hơn bảng trên một chút. Bảng này là mục tiêu cho bot.

## 2. Thăng cấp và độ kiếp

![Độ kiếp](img/do_kiep.svg)

**Cảnh giới:**

| Cảnh giới | Tu vi | Mở thêm khi độ kiếp thành công |
|---|---|---|
| Luyện Khí tầng 1–5 | 1–5 | (có sẵn 1 bị động khi chiêu mộ) |
| Trúc Cơ | 6 | kĩ năng chủ động của môn + chọn 1 trong 3 công pháp |
| Kết Đan | 11 | thần thông của môn + chọn 1 trong 3 công pháp |
| **Nguyên Anh** (mới) | 18 | **Nguyên Anh xuất khiếu**: mỗi đợt, lần ngã đầu tiên hồi sinh tại chỗ với 50% HP; + chọn 1 trong 3 công pháp |

- Mỗi tu vi vẫn cộng +25% HP tối đa, sát thương và hồi máu (`PTS_BONUS`), kể cả khi chưa độ kiếp.
- **Hợp thành** giữ luật hiện tại: cùng môn thì thừa kế bị động, khác môn thì người nhận giữ môn và chỉ cộng tu vi.

**Trạng thái "Chờ độ kiếp":**
- Khi tu vi chạm hoặc vượt mốc của cảnh giới kế, đệ tử được đánh dấu `kiep_pending = realm kế`. Cảnh giới chưa tăng và chưa mở kĩ năng mới.
- Tu vi tiếp tục cộng nếu hợp thêm. Nếu vượt luôn cả mốc sau, đệ tử vẫn phải độ kiếp **từng cảnh giới một**, mỗi đợt tối đa một lần.

**Độ kiếp:**
- Trong pha chuẩn bị, đệ tử đang chờ độ kiếp và đứng **trên sân** có nút **"Độ kiếp"**. Mỗi đợt chỉ một đệ tử được độ kiếp.
- Trong đợt đó, thiên kiếp giáng các tia sét cách đều nhau trong khoảng thời gian 4–20 giây đầu trận:

| Kiếp | Số tia | Sát thương mỗi tia |
|---|---|---|
| Trúc Cơ | 3 | 25% HP tối đa |
| Kết Đan | 5 | 30% HP tối đa |
| Nguyên Anh | 7 | 35% HP tối đa |

- Mỗi tia còn gây **50% lượng đó** lên đệ tử khác đứng trong bán kính 0,6 (đơn vị vị trí và độ sâu).
- Hồi máu và giảm sát thương tác dụng bình thường (game không có lá chắn). Xuất khiếu của Nguyên Anh **không** cứu được kiếp đang độ.
- **Thành công:** người độ kiếp còn sống khi đợt kết thúc (đợt thắng). Tăng cảnh giới, nhận kĩ năng mới, rồi chọn 1 trong 3 công pháp ở màn hình sau đợt.
- **Thất bại:** người độ kiếp ngã trong đợt. Mất 2 tu vi (không xuống dưới mốc cảnh giới hiện tại), bỏ trạng thái chờ nếu tu vi đã dưới mốc, và bị **kiếp thương** (−20% chỉ số trong đợt kế).
- Nếu cả đợt thua thì hết ván, không xét kiếp.

**Công pháp (chọn 1 trong 3):**
- Mỗi môn có kho khoảng 6 công pháp. Hai bị động hiện có của môn nằm trong kho này. Thêm 3 công pháp chung, dùng được cho mọi môn.
- Khi rút 1 trong 3, bỏ qua công pháp đệ tử đã có. Rút bằng luồng ngẫu nhiên có seed riêng cho công pháp.
- Dữ liệu ở `godot/data/kungfu.json`: `{id, sect|"chung", name, desc, effect}`. Kiểu `effect` dùng lại các loại modifier của cây kĩ năng khi có thể.

**Nguồn đệ tử:** bàn quay giữ nguyên. Ngã rẽ **Chiêu Hiền** (phần 3) cho người chơi chủ động chọn môn.

### 2b. Chiêu mộ thẳng ra sân, bỏ Tàng Kinh Các

![Màn chơi không còn Tàng Kinh Các](img/play_no_roster.svg)

- **Bỏ hẳn Tàng Kinh Các** (kho chứa đệ tử, sức chứa 6) cùng luật "vượt sức chứa thì tự phế bỏ". Mọi đệ tử đều đứng trên sân và đều vào trận.
- **Khai quẻ trúng thì đệ tử ra sân ngay:** đệ tử mới bay từ ô trúng trên bàn quay xuống sân (hoạt ảnh khoảng 0,4 giây) và đứng ở **chỗ trống đầu tiên** theo thứ tự tìm sau:
  - vị trí ngang từ 2,0 lùi dần về 0,5 rồi tiến dần tới 5,0, bước 0,5;
  - ở mỗi vị trí ngang, thử độ sâu 1,0 → 0,4 → 1,6 → 0 → 2,0;
  - "trống" nghĩa là không ai đứng trong khoảng ±0,4 theo cả hai chiều (giống luật đổi chỗ hiện tại);
  - nếu sân kín hết thì đứng ở 0,5 và độ sâu 1,0, chồng lên người khác; người chơi kéo ra sau.
  
  Tìm theo thứ tự cố định này nên kết quả là tất định.
- Đệ tử Chiêu Hiền và đệ tử từ sự kiện Kỳ Ngộ cũng ra sân theo cùng luật.
- **Hiệu ứng triệu hồi** lấy từ thư viện [pixelfx](https://github.com/patch-gg/pixelfx) (giấy phép MIT):
  - Hiệu ứng chính: `arcane/magic-circle-cast`. Trận pháp tự vẽ trên mặt đất, phù văn sáng dần, cột sáng bắn lên rồi tan thành tinh quang, rất hợp chất tiên hiệp. **Tô màu theo linh căn** bằng tuỳ chọn `palette`: Kim vàng, Mộc lục, Thủy lam, Hỏa đỏ, Thổ nâu.

    ![Trận pháp triệu hồi, linh căn Kim](img/fx/magic-circle-kim.png)
    ![Trận pháp triệu hồi, linh căn Mộc](img/fx/magic-circle-moc.png)
  - Phương án dự phòng: `spawn/respawn-beam` (cột sáng giáng xuống, quét dòng vẽ lại nhân vật).

    ![respawn-beam](img/fx/respawn-beam.png)
  - **Trình tự:**
    1. Một đốm sáng màu linh căn bay theo đường cong từ ô trúng trên bàn quay xuống chỗ đứng (0,4 giây).
    2. Trận pháp hiện ở chân chỗ đứng.
    3. Khi cột sáng đạt đỉnh, nhân vật hiện dần (fade in + phóng từ 0,8 lên 1), kèm âm `recruit`.
    4. Tinh quang tan dần.
    
    Hiệu ứng gốc dài 3,9 giây; game phát ở **tốc độ ×2** (khoảng 2 giây) để không làm chậm nhịp khai quẻ. Người chơi vẫn kéo thả được ngay khi nhân vật đã hiện.
  - **Cách đưa vào Godot:** xuất sprite sheet bằng công cụ của thư viện:

    ```
    node tools/render.mjs arcane/magic-circle-cast --sheet --opts {"palette": [...]}
    ```

    Mỗi linh căn ra một file PNG kèm JSON khung hình, lưu ở `godot/assets/fx/summon_<hành>.png/.json`. Godot đọc JSON để cắt khung, vẽ với lọc *nearest* để giữ nét pixel, và đặt điểm gốc của hiệu ứng (theo `meta.pixelfx`) trùng chân nhân vật.
  - Kèm theo file `godot/assets/fx/LICENSE-pixelfx.txt`: giấy phép MIT và ghi công (pixelfx của Patch, cùng phần code chuyển thể từ Sprite Fusion của Hugo Duprez, theo `NOTICE.md` của thư viện).
  - Sau này có thể dùng tiếp thư viện cho các hiệu ứng khác cùng cách làm: tia sét độ kiếp (`lightning/lightning-strike`), đột phá cảnh giới (`holy/holy-pillar`), phế bỏ (`spawn/poof`).
- **Sắp xếp và hợp thành chỉ diễn ra trên sân:** kéo để đổi chỗ; thả vào ô "Hợp" trên đầu (hoặc giữ Shift khi thả lên thân) để hợp. Bỏ thao tác kéo thả lên thẻ.
- **Phế bỏ** vẫn có ở bảng chi tiết của đệ tử đang chọn (+1 linh thạch), là cách duy nhất để bớt người.
- **Giao diện:** cột trái chỉ còn bảng Tông Môn Chiêu Mộ (ô to hơn, dễ nhìn hơn); bảng chi tiết phía dưới giữ nguyên. Thêm một dòng đếm "Trên sân: N đệ tử".
- **Hệ quả cân bằng:** không còn giữ đệ tử dự bị, nên mỗi lần khai quẻ trúng là thêm một người vào trận ngay. Người chơi phải chọn: hợp thành sớm để dồn sức, hay giữ đông người để chặn yêu. Bot cân bằng (phần 5) thêm luật: hợp ngay nếu có người cùng môn, giữ tối thiểu 4 người.

## 3. Ngã rẽ giữa các đợt

![Mockup chọn ngã rẽ](img/route_mockup.svg)

Sau mỗi đợt thường (không phải đầu lĩnh hay boss), hiện **2–3 thẻ ngã rẽ** (mặc định 2, cây kĩ năng có nút mở thêm 1). Người chơi bấm một thẻ để chọn. Mỗi thẻ ghi **dự báo đợt kế** (loại yêu, hành, số lượng), vì mỗi ngã rẽ dẫn tới một đợt khác nhau trong bảng đợt của chương.

![Icon ngã rẽ](img/route_icons.svg)

Icon ở `godot/assets/icons/route/*.svg` là bản đơn giản do Claude vẽ, chủ dự án sẽ chỉnh sau.

| Ngã rẽ | Tác dụng | Trọng số rút |
|---|---|---|
| **Kỳ Ngộ** | Sự kiện chữ có 2–3 lựa chọn đánh đổi | 3 |
| **Phường Thị** | 3 món hàng (cổ vật, đan dược) + dịch vụ "tẩy bị động" (2 linh thạch: rút lại bị động của 1 đệ tử Luyện Khí) | 3 |
| **Chiêu Hiền** | Chọn 1 trong 3 đệ tử, thấy trước môn và linh căn. Nhận miễn phí, ra sân ngay (luật 2b) | 2 |
| **Linh Mạch** | Chọn: hồi 6 linh mạch, hoặc +2 linh mạch tối đa | 1 |
| **Tinh Anh** | Đợt kế thêm 1 yêu tinh anh (HP ×3, một kĩ năng riêng). Thắng thì chọn 1 trong 2 cổ vật hiếm | đúng 2 lần mỗi chương: 1 lần sau đợt 1–3, 1 lần sau đợt 6–8 |

- Rút bằng luồng ngẫu nhiên có seed riêng cho ngã rẽ, nên cùng seed thì ra cùng các ngã rẽ.
- Hai thẻ trong một lần rút không trùng loại.
- **Dữ liệu bản đầu:** khoảng 20 sự kiện Kỳ Ngộ (`events.json`, ván 30 đợt nên cần đủ để ít lặp), 24 cổ vật (`relics.json`: 3 cổ vật hiện có + 21 mới, chia thường/hiếm), 6 đan dược (`pills.json`: hồi máu, +1 tu vi, giảm 1 tia kiếp, +20% HP tối đa trong đợt kế, giảm 25% sát thương trong đợt kế, +2 linh thạch).
- Đan dược nằm trong **túi đan** (tối đa 3 viên) và dùng trong pha chuẩn bị.
- Ngã rẽ là một màn hình phủ riêng, hiện sau màn kết đợt và trước pha chuẩn bị. Màn hình chính của trận (bàn quay, sân) giữ nguyên.

## 4. Meta: cây kĩ năng, mở khoá, bậc Kiếp

**4.1 Cây kĩ năng (Đạo Vận)**

![Cây kĩ năng](img/skill_tree_rings.svg)

- Giữ bố cục nút gốc ở giữa và 5 hướng ngũ hành. Mở rộng từ 21 lên **khoảng 80 nút**, chia 3 vòng giá: vòng 1 giá 1–2, vòng 2 giá 3–5, vòng 3 giá 6–10 Đạo Vận.
- **Giảm sức các nút hiện có**, ví dụ linh thạch đầu ván từ +2 xuống +1, % HP và sát thương mỗi nút giảm khoảng một nửa. Con số cụ thể chốt ở bước cân bằng.
- **Nút mở khe** (vòng 3, hình thoi): mỗi nhóm chỉ chọn được 1 nút. Ví dụ: +1 thẻ ngã rẽ, +1 lựa chọn công pháp, độ kiếp ít hơn 1 tia, túi đan +1.
- Schema JSON giữ như `cay-ky-nang-dac-ta.md`, thêm trường `"exclusive_group"` cho nút mở khe.
- Mục tiêu: một ván thua ở chương 1 vẫn kiếm đủ Đạo Vận để mở 1–2 nút vòng 1.

**4.2 Mở khoá nội dung (Tàng Thư)**

![Mockup Tàng Thư](img/tang_thu_mockup.svg)

| Mốc | Mở ra |
|---|---|
| Hạ boss chương 1 lần đầu | Môn phái thứ 5: **Trận pháp sư** (đặt trận gây sát thương theo vùng) |
| Lần đầu độ kiếp Kết Đan thành công | +2 công pháp vào kho mỗi môn |
| Vượt chương 2 | Sự kiện Kỳ Ngộ cấp cao, cổ vật hiếm vào Phường Thị |
| Lần đầu độ kiếp Nguyên Anh thành công | Môn phái thứ 6 (thiết kế sau) |
| Phá đảo | Bậc Kiếp 1 |

- Màn hình chính có thêm nút **Tàng Thư**. Mốc đã đạt hiện phần thưởng, mốc chưa đạt chỉ hiện gợi ý.
- Lưu trong `user://profile.json` các trường `unlocks: [id]` và `kiep_max: int`.
- Nội dung chưa mở khoá không bao giờ xuất hiện trong ván: không có trên bàn quay, không trong kho công pháp, không trong bảng rút sự kiện.
- Môn phái thứ 5 cần thêm ô biểu tượng trên bàn quay. Đây là việc của chương 2 trở đi; bản chương 1 chỉ cần cơ chế mở khoá.

**4.3 Bậc Kiếp 1–10** (mở sau khi phá đảo; chọn bậc ở màn hình chính trước khi vào ván)

Mỗi bậc cộng dồn điều kiện của các bậc trước và thưởng thêm 10% Đạo Vận mỗi bậc.

| Bậc | Điều kiện thêm |
|---|---|
| 1 | Yêu +10% HP |
| 2 | Bắt đầu ít hơn 2 linh thạch |
| 3 | Boss có thêm một giai đoạn (hồi 30% HP và gọi thêm yêu) |
| 4 | Độ kiếp thêm 1 tia |
| 5 | Không còn ngã rẽ Linh Mạch |
| 6 | Yêu +10% tốc độ |
| 7 | Phường Thị đắt hơn 1 linh thạch |
| 8 | Tinh Anh xuất hiện 3 lần mỗi chương |
| 9 | Linh mạch tối đa −5 |
| 10 | Yêu +15% sát thương |

## 5. Kiểm thử và cân bằng bằng bot

**Kiểm thử tự động** (thêm vào `godot/tests/sim_test.gd`):
- **Cấu trúc:** đủ 30 đợt chia 3 chương; đợt 5 có đầu lĩnh, đợt 10 có boss; nghỉ chân hồi 25% và chuyển chương hồi 50% linh mạch đã mất.
- **Tự lưu:** lưu sau đợt rồi tải lại thì trạng thái giống hệt, chơi tiếp ra cùng kết quả như không thoát.
- **Độ khó:** HP và sát thương yêu đúng công thức ở đợt 1, 10, 20, 30.
- **Độ kiếp:**
  - chạm mốc thì vào trạng thái chờ, chưa mở kĩ năng;
  - số tia và sát thương đúng bảng, kể cả 50% lan sang người đứng sát;
  - thành công thì lên cảnh giới và được chọn công pháp;
  - thất bại thì mất 2 tu vi (không dưới mốc) và bị kiếp thương;
  - xuất khiếu hồi sinh đúng một lần mỗi đợt và không có tác dụng khi đang độ kiếp.
- **Ngã rẽ:** cùng seed ra cùng thẻ; Tinh Anh đúng hai lần mỗi chương (mỗi nửa chương một lần); hai thẻ không trùng loại; mua ở Phường Thị trừ đúng linh thạch; túi đan tối đa 3 viên.
- **Meta:** đạt mốc thì mở đúng nội dung; nội dung chưa mở không xuất hiện; bậc Kiếp cộng dồn; Đạo Vận tính đúng.
- **Hiệu ứng triệu hồi:** có đủ 5 sprite sheet theo linh căn; hiệu ứng kết thúc thì tự gỡ khỏi danh sách vẽ; sim không phụ thuộc hiệu ứng (tất định giữ nguyên).
- **Chiêu mộ ra sân:** khai quẻ trúng thì đệ tử đứng ngay trên sân ở đúng chỗ trống theo thứ tự tìm; sân kín thì đứng ở 0,5/1,0; không còn danh sách dự bị.
- **Tất định:** cùng seed và cùng chuỗi thao tác thì cùng kết quả (giữ như test hiện có).

**Bot cân bằng** (nâng cấp `godot/tests/balance.gd`). Bot chơi "khá" theo luật cố định:
- hợp thành ưu tiên cùng môn, luôn giữ tối thiểu 4 người trên sân;
- chỉ độ kiếp khi đợt kế có ít yêu hơn trung bình chương **và** có Đan sư đứng gần;
- chọn ngã rẽ theo ưu tiên: Chiêu Hiền khi thiếu người, Linh Mạch khi linh mạch dưới 50%, còn lại Phường Thị rồi Kỳ Ngộ; chọn Tinh Anh khi đệ tử mạnh nhất đã Kết Đan;
- đưa đệ tử khắc yêu lên đứng trước (linh căn cố định, không còn Chuyển linh căn).

Chạy 400 ván (30 đợt) cho mỗi cấu hình: cây trống, cây nửa, cây đầy, bậc Kiếp 1, bậc Kiếp 5. Báo cáo gồm:
- tỷ lệ qua chương 1, qua chương 2, phá đảo;
- đợt thua nhiều nhất;
- tỷ lệ đạt từng cảnh giới;
- tỷ lệ độ kiếp thành công;
- Đạo Vận trung bình mỗi ván.

Nếu lệch bảng mục tiêu ở phần 1 thì chỉnh hệ số trong `chapters.json` rồi chạy lại.

## 6. Kiến trúc và dữ liệu

| Đơn vị | Vai trò | Ghi chú |
|---|---|---|
| `data/chapters.json` | chương, bảng đợt (theo ngã rẽ), hệ số độ khó, boss | thay `WAVES` cứng trong `data.gd` |
| `data/events.json`, `relics.json`, `pills.json`, `kungfu.json` | nội dung ngã rẽ và công pháp | có trường `unlock` (id mốc) nếu cần mở khoá |
| `scripts/run.gd` (mới) | trạng thái ván nhiều chương: chương, đợt, ngã rẽ, túi đan, cổ vật; lưu và tải `run.json` | `game.gd` hiện ~550 dòng, tách phần ván ra cho gọn |
| `scripts/kiep.gd` (mới) | luật độ kiếp: trạng thái chờ, lịch tia sét, xét kết quả | `battle.gd` gọi qua giao diện nhỏ |
| `scripts/route.gd` (mới) | rút ngã rẽ, áp kết quả sự kiện và Phường Thị | thuần logic, test riêng được |
| `scripts/meta.gd` | thêm unlocks, kiep_max, hệ số Đạo Vận theo bậc | giữ API hiện tại |
| `scripts/main.gd` | thêm màn phủ ngã rẽ, chọn công pháp, Tàng Thư, chọn bậc Kiếp | ~1300 dòng: tách màn mới ra file riêng (`ui_route.gd`, `ui_tang_thu.gd`) |

**Luồng ngẫu nhiên tách riêng** để thao tác ở chỗ này không làm lệch chỗ khác: bàn quay, ngã rẽ, công pháp, sự kiện.

## 7. Asset

- **pixelfx (MIT):** hiệu ứng triệu hồi `arcane/magic-circle-cast` tô 5 màu linh căn; về sau thêm tia sét độ kiếp, đột phá, phế bỏ.
- **Claude tự vẽ (SVG đơn giản, chủ dự án chỉnh sau):** icon ngã rẽ (đã có), icon đan dược, icon cổ vật mới, icon Tàng Thư và bậc Kiếp, hiệu ứng tia sét thiên kiếp (vẽ bằng code).
- **Giao Codex** (ghi thêm vào `design/codex-asset-brief.md` khi bắt đầu chương 2): 4 loại yêu mới, 2 boss, 3 đầu lĩnh (Lang Vương của chương 1 thay ảnh tạm), nền Hắc Phong Lâm và Vạn Kiếp Uyên, nhân vật Trận pháp sư.

## 8. Thứ tự làm (chương 1 trước)

1. Bỏ Tàng Kinh Các, chiêu mộ thẳng ra sân (2b). Sau đó: `chapters.json` và đường độ khó, chương 1 đủ 10 đợt (đầu lĩnh đợt 5, boss đợt 10), nghỉ chân, chuyển chương, tự lưu.
2. Độ kiếp, Nguyên Anh, chọn công pháp (`kungfu.json`).
3. Ngã rẽ, sự kiện, Phường Thị, đan dược, cổ vật mới.
4. Meta: cây khoảng 80 nút (giảm sức nút cũ), Tàng Thư, bậc Kiếp.
5. Bot cân bằng chương 1, chỉnh hệ số.
6. Brief Codex và nội dung chương 2–3, rồi cân bằng toàn ván.
