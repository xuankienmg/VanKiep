<script setup>
import waves from './data/waves.json'
import quality from './data/quality.json'
import realms from './data/realms.json'
const bossWaves = waves.list.filter(w => w.boss).map(w => w.wave).join(', ')
</script>

# Cách chơi

Bạn là chưởng môn giữ sơn môn qua **{{ waves.count }} đợt** yêu thú, boss ở đợt {{ bossWaves }}. Mỗi đợt gồm pha **chuẩn bị** (chiêu mộ, mua sắm, xếp đội hình) rồi pha **giao chiến** tự động.

## Chiêu mộ trên vòng Bát Quái

- Bàn 3×3 gồm 9 cung (8 cung trên vòng + trung cung). Mỗi lần chiêu mộ tốn linh thạch, mỗi cung rút một ký hiệu môn phái (hoặc Tạp khí — ô trống) và một hành viền.
- Ba cung cùng môn nằm trên một **đường** — hàng, cột, chéo, hoặc ba cung liền nhau trên vòng — thì chiêu mộ được một đệ tử môn đó.
- Linh căn (hành) của đệ tử: hành chiếm ít nhất 2/3 cung của đường; ba hành khác nhau thì lấy hành cung giữa.
- **Cải vận**: rút lại riêng một cung, có số lượt miễn phí mỗi đợt.
- Mỗi đệ tử có máu, công, tốc đánh và tầm riêng, dao động quanh chỉ số của môn. Màu con số cho biết bậc: trắng 1/5, lục 2/5, lam 3/5, tím 4/5, vàng 5/5.
- Càng nhiều cung cùng môn, đệ tử càng dễ ra phẩm chất cao:
  <span v-for="q in quality" :key="q.id" :style="{ color: q.color, marginRight: '10px' }">{{ q.name }}</span>

## Đội hình

Kéo đệ tử lên sân: 3 hàng chiều sâu, yêu chạy vào từ phải sang trái về phía đội hình. Thể tu và Kiếm tu đánh cận chiến nên đứng trước; Lôi phù sư và Đan sư đánh xa đứng sau. Số đệ tử trên sân có giới hạn — dư thì phải hợp thành hoặc giải tán mới vào trận được.

## Hợp thành & cảnh giới

- Hợp hai đệ tử **cùng môn** để cộng tu vi. Kết quả giữ phẩm chất và linh căn cao hơn. Máu, công, tốc đánh và tầm bẩm sinh giữ của người nhận.
- Cảnh giới: {{ realms.join(' → ') }}. Đủ tu vi thì đệ tử **Viên Mãn**: không hợp thành thêm được tới khi dùng **đan đột phá** (Trúc Cơ Đan, Kết Đan Đan, Nguyên Anh Đan — mua ở [Phường Thị](./phuong-thi)). Cần 5 / 10 / 18 tu vi để lên Trúc Cơ / Kết Đan / Nguyên Anh; trần là 28.
- Mỗi tu vi thêm 25% máu, công và hồi máu gốc, ở mọi cảnh giới.
- Mỗi lần đột phá, tuyệt kĩ lên một bậc và bạn chọn một **thẻ đột phá**: tăng lực / hoá / đổi [tuyệt kĩ](./tuyet-ky). Riêng Trúc Cơ còn được chọn thêm một [bị động](./bi-dong).

## Dùng đan

- Đan mua ở [Phường Thị](./phuong-thi) nằm trong **Túi trữ vật**. Chọn viên đan, bấm **Chọn người**, rồi bấm đệ tử trên sân hoặc thẻ ở hàng dưới.
- Người dùng được sáng lên, người khác mờ đi kèm lý do. Rê chuột vào một người để xem trước thay đổi. Bấm nhầm người chưa dùng được thì không mất đan.
- Đan cho cả tông môn (như Hồi Linh Đan) chỉ cần bấm **Dùng**.
- Bấm nhãn **Đột phá** trên đệ tử đang Viên Mãn để vào thẳng bước này.

## Ngũ hành

Đòn khắc hành mục tiêu mạnh hơn hẳn — xem [Ngũ hành](./ngu-hanh) và hành của từng đợt ở [Các đợt](./cac-dot) để chuẩn bị linh căn.

## Thắng & thua

Đợt thua khi cả đội gục hoặc hết giờ: mỗi yêu còn sống (kể cả chưa kịp xuất hiện) làm mất linh mạch, boss mất nhiều hơn. Thua đợt thì phải đánh lại đợt đó; hết linh mạch là thua ván, còn vượt hết các đợt là thắng ván. Sau mỗi đợt bạn nhận linh thạch. Sau mỗi ván, **Đạo Vận** dùng để mở [Cây Truyền Thừa](./cay-truyen-thua).

Muốn nghỉ giữa chừng, bấm ⚙ → **Về màn chính (giữ ván)**, sau đó bấm **Tiếp tục** để chơi tiếp. Ván được tự lưu nên tắt game cũng không mất; nếu tắt hẳn game giữa trận thì bạn bắt đầu lại từ pha chuẩn bị của đợt đó.
