# Cultivation Slots — Tông Môn Truyền Thừa (cây kĩ năng)

> 2026-12-24: đã bỏ hệ ngũ hành; các nút liên quan (Căn Cốt, Ngũ Hành Tinh Thông, `element.mult`…) đã đổi hiệu ứng, xem `docs/superpowers/specs/2026-12-24-bo-ngu-hanh-design.md`.

Bổ sung cho `van-kiep-dac-ta.md`. Cây kĩ năng nằm ở **màn hình chính**, giữ lại giữa các ván, và **áp dụng cho mọi ván mới**. Mọi con số là giá trị đề xuất để thử nghiệm.

## Tiền tệ: Đạo Vận

- Nhận khi kết thúc ván (thắng hoặc thua):
  - +1 cho mỗi đợt đã vượt (tối đa 6);
  - +4 nếu thắng;
  - +1 cho mỗi đệ tử đạt Kết Đan trong ván.
- Ván thua sớm ≈ 2–4 Đạo Vận, ván thắng ≈ 10–11. Mở hết cây (44 Đạo Vận) cần khoảng 6–10 ván.
- Đạo Vận không có giới hạn và lưu cùng dữ liệu người chơi.

## Cấu trúc cây

Gốc **Nhập Môn** (mở sẵn) → ba nhánh. Mỗi nhánh có 4 nút:

```
            [Đại thành]            ← cần CẢ HAI nút tầng 2
           /           \
     [Tầng 2a]       [Tầng 2b]     ← cần nút tầng 1
           \           /
            [Tầng 1]               ← cần Nhập Môn
               |
          ( Nhập Môn )
```

### Nhánh Khí Vận — Tông Môn Chiêu Mộ & kinh tế (vàng kim)

| Nút | Giá | Hiệu ứng |
|---|---|---|
| **Tụ Bảo** (tầng 1) | 2 | Khởi đầu với 9 linh thạch thay vì 8. |
| **Linh Khố** (2a) | 3 | Giới hạn linh thạch 12 → 14. |
| **Thiên Cơ** (2b) | 4 | Trọng số Tạp khí 24 → 21 (mỗi môn phái vẫn 22). |
| **Đại Diễn** (đại thành) | 6 | Lần khai quẻ đầu tiên của mỗi ván miễn phí. |

### Nhánh Tu Luyện — đệ tử & cảnh giới (lục ngọc)

| Nút | Giá | Hiệu ứng |
|---|---|---|
| **Căn Cốt** (tầng 1) | 2 | Thể tu khởi đầu mang linh căn khắc nhóm yêu đầu tiên của đợt 1. |
| **Ngộ Tính** (2a) | 3 | Lần hợp thành đầu tiên mỗi ván được thêm 1 tu vi. |
| **Thanh Mộc Hộ Mạch** (2b) | 3 | Linh mạch đầu ván và tối đa +3 (thay nút Tàng Kinh Mở Rộng cũ; không còn Tàng Kinh Các). |
| **Song Tu** (đại thành) | 6 | Khởi đầu thêm 1 đệ tử Luyện Khí, môn phái và linh căn rút trên luồng ngẫu nhiên của Tông Môn Chiêu Mộ. |

### Nhánh Hộ Sơn — phòng thủ & ngũ hành (đỏ son)

| Nút | Giá | Hiệu ứng |
|---|---|---|
| **Địa Mạch** (tầng 1) | 2 | Linh mạch khởi đầu và tối đa 20 → 22. |
| **Hộ Sơn Trận** (2a) | 3 | Mỗi ván một lần: con yêu thường đầu tiên lọt qua không làm mất linh mạch. Không áp dụng cho Ma Quân. |
| **Ngũ Hành Tinh Thông** (2b) | 4 | Hệ số khắc của đệ tử ×1,3 → ×1,35. Hệ số yêu không đổi. |
| **Trấn Sơn Chi Bảo** (đại thành) | 6 | Khởi đầu ván với 1 trận pháp/pháp bảo ngẫu nhiên (rút trên luồng ngẫu nhiên của Tông Môn Chiêu Mộ). Món đó bị loại khỏi lựa chọn sau đợt 2 và 4. |

## Quy tắc

- Mở nút: đủ Đạo Vận và đã có nút yêu cầu. Mở là có hiệu lực từ **ván kế tiếp**, không áp dụng giữa ván.
- **Tẩy Tủy**: đặt lại cả cây, hoàn trả toàn bộ Đạo Vận, miễn phí, chỉ làm ở màn hình chính.
- Màn hình chính hiển thị Đạo Vận hiện có và danh sách hiệu ứng sẽ áp dụng cho ván kế.
- Màn kết thúc ván hiển thị số Đạo Vận nhận được, tách theo nguồn.

## Ảnh hưởng tới kiểm tra & cân bằng

- **Tái lập:** kết quả một ván phụ thuộc seed + chuỗi lựa chọn + **tập nút đã mở**. Ghi tập nút vào log/thống kê của ván.
- **Chơi thử nhiều seed:** đo tỷ lệ thắng tách theo (a) cây trống, (b) mỗi nhánh đại thành, (c) cây đầy. Mục tiêu đề xuất: cây trống ~25–35%, cây đầy không quá ~70%.
- Theo dõi nút được mở đầu tiên nhiều nhất để phát hiện nút quá mạnh/quá yếu.

---

## Mở rộng lên vài trăm nút

13 nút ở trên là **bản khởi đầu**. Cây sẽ lớn lên tới vài trăm nút, nên mọi quyết định dưới đây ưu tiên: thêm nút **không cần viết code**, người chơi **không bị lạc**, và sức mạnh **không phình vô hạn**.

### Cấu trúc: vùng → cụm → nút

- **Vùng** (region): khu lớn trên bản đồ cây. Ba nhánh hiện tại thành ba vùng gần gốc. Vùng mới mở dần theo nội dung, ví dụ: một vùng cho mỗi môn phái (Kim Cang, Kiếm, Lôi Phù, Đan), vùng Ngũ Hành, vùng Trận Pháp/Pháp Bảo, vùng Yêu Tộc (khi có thêm quái).
- **Cụm** (cluster): 5–15 nút quanh một chủ đề, nối với nhau và với cụm bên cạnh. Cây là **đồ thị**, không phải cây thuần: một nút có thể có nhiều đường vào.
- **Ba hạng nút**:

| Hạng | Tỉ lệ | Giá | Vai trò |
|---|---|---|---|
| **Tiểu** (minor) | ~75% | 1 | Chỉ số nhỏ: +2% sát thương Kiếm tu, +1 HP Thể tu… Dùng làm "đường đi". |
| **Trung** (notable) | ~20% | 2–3 | Hiệu ứng đáng nhớ, có tên riêng, là đích của một cụm. |
| **Đại** (keystone) | ~5% | 4–6 | **Đổi luật chơi, có đánh đổi**. Ví dụ: "Kiếm Tâm Thông Minh: Kiếm tu ×1,5 sát thương, không thể Trúc Cơ Thể tu". Một số Đại loại trừ nhau. |

### Tiền tệ khi cây lớn

Đạo Vận theo ván không đủ để mở hàng trăm nút. Đề xuất đổi sang:

- **Tu vi tông môn** (XP): cộng dồn sau mỗi ván, dựa trên số đợt vượt, thắng/thua, Kết Đan.
- **Cảnh giới tông môn** (level): đủ tu vi thì lên cấp, **mỗi cấp +1 điểm truyền thừa**. Tu vi cần cho cấp sau tăng dần, nên càng về sau càng chậm.
- Giá nút tính bằng **điểm truyền thừa** (bảng trên). Đạo Vận có thể giữ làm tiền để Tẩy Tủy từng phần khi cây đã lớn.
- **Giới hạn mềm**: người chơi không bao giờ mở hết cây trong một bộ. Cây lớn để **chọn hướng build**, không phải để lấp đầy.

### Giữ cân bằng khi có hàng trăm nút

- Mọi hiệu ứng là **modifier có kiểu** (xem phần dữ liệu). Các modifier cùng loại **cộng với nhau trước rồi mới nhân**, và mỗi loại có **trần**. Ví dụ: tổng giảm giá khai quẻ tối đa −50%, hệ số khắc tối đa ×1,6.
- Nút Đại có đánh đổi rõ ràng, không chỉ là chỉ số to hơn.
- **Bộ giả lập**: chạy hàng nghìn ván với các build ngẫu nhiên và các build "tham" (dồn một vùng) để tìm nút hoặc tổ hợp vượt trội trước khi phát hành.
- **Bộ trang bị tâm pháp** (loadout): lưu 3 cấu hình cây, đổi miễn phí ở màn hình chính. Cây lớn thì người chơi sẽ muốn thử nhiều hướng.

### Dữ liệu: thêm nút không cần code

Mỗi nút là một bản ghi JSON. Mẫu đầy đủ với 13 nút hiện tại: `design/skill-tree.sample.json`.

```json
{
  "id": "khi_van.thien_co",
  "name": "Thiên Cơ",
  "region": "khi_van",
  "tier": "trung",
  "pos": [238, 320],
  "cost": 3,
  "requires": { "any": ["khi_van.tu_bao"] },
  "excludes": [],
  "icon": "thien_co",
  "tags": ["chieu_mo", "kinh_te"],
  "effects": [ { "type": "board.weight", "symbol": "tap", "add": -3 } ],
  "desc": "Trọng số Tạp khí giảm 3."
}
```

- `id` **không bao giờ đổi** sau khi phát hành. Save game chỉ lưu danh sách `id` đã mở.
- `requires.any` / `requires.all`: điều kiện kề cận. Thông thường chỉ cần **một nút kề đã mở** (`any`).
- `effects`: danh sách modifier thuộc một **bộ kiểu cố định** do code hỗ trợ. Thêm nút mới chỉ cần ghép các kiểu có sẵn. Chỉ khi cần cơ chế mới hẳn mới phải thêm kiểu mới trong code. Bộ kiểu khởi đầu đề xuất:

| `type` | Tham số | Ví dụ |
|---|---|---|
| `start.resource` | `resource`, `add` | +1 linh thạch khởi đầu |
| `cap.resource` | `resource`, `add` | giới hạn linh thạch +2 |
| `board.weight` | `symbol`, `add` | Tạp khí −3 |
| `board.cost` | `add` / `first_free` | khai quẻ đầu miễn phí |
| `sect.stat` | `sect`, `stat`, `mul`/`add` | Kiếm tu sát thương ×1,02 |
| `element.mult` | `side` (ally/enemy), `case` (khac/bi_khac), `add` | hệ số khắc +0,05 |
| `realm.cost` | `realm`, `add`, `once_per_run` | Trúc Cơ đầu −1 |
| `start.unit` | `sect` (hoặc `random`), `element` | thêm 1 đệ tử khởi đầu |
| `start.relic` | `pool` | pháp bảo khởi đầu |
| `rule.flag` | `flag`, tham số riêng | luật đặc biệt của nút Đại |

- **Đổi phiên bản cây**: khi một bản cập nhật xoá hoặc đổi giá nút, game tự hoàn điểm cho nút không còn hợp lệ và báo cho người chơi.

### Giao diện cho cây lớn

- **Bản đồ kéo-thả + phóng to/thu nhỏ**. Có 3 mức zoom:
  - xa: chỉ thấy các vùng (tên + % đã mở);
  - vừa: thấy các cụm và nút Trung/Đại;
  - gần: thấy mọi nút kèm tên.
- **Bản đồ thu nhỏ** (minimap) ở góc màn hình, bấm vào để nhảy tới vùng.
- **Tìm kiếm** theo tên hoặc hiệu ứng ("Kiếm tu", "linh thạch"). Nút khớp sáng lên, nút không khớp mờ đi.
- **Lọc theo thẻ** (môn phái, hành, kinh tế, phòng thủ).
- **Mở theo đường**: bấm một nút ở xa thì đánh dấu đường ngắn nhất từ các nút đã mở, kèm tổng giá. Xác nhận một lần là mở cả đường.
- **Ván kế áp dụng**: tổng hợp **theo modifier**, không liệt kê từng nút. Ví dụ "Linh thạch khởi đầu +3 (từ 3 nút)".
- **Godot**: vẽ nút bằng một Control `_draw()` (hoặc MultiMesh), chỉ vẽ phần đang nằm trong khung nhìn. Không tạo hàng trăm node Button.
