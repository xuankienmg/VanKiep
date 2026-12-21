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
- Càng nhiều cung cùng môn, đệ tử càng dễ ra phẩm chất cao:
  <span v-for="q in quality" :key="q.id" :style="{ color: q.color, marginRight: '10px' }">{{ q.name }}</span>

## Đội hình

Kéo đệ tử lên sân: 3 hàng chiều sâu, yêu chạy vào từ phải sang trái về phía đội hình. Thể tu và Kiếm tu đánh cận chiến nên đứng trước; Lôi phù sư và Đan sư đánh xa đứng sau. Số đệ tử trên sân có giới hạn — dư thì phải hợp thành hoặc giải tán mới vào trận được.

## Hợp thành & cảnh giới

- Hợp hai đệ tử **cùng môn** để cộng tu vi. Kết quả giữ phẩm chất và linh căn cao hơn.
- Cảnh giới: {{ realms.join(' → ') }}. Đủ tu vi thì đệ tử **Viên Mãn**: không hợp thành thêm được tới khi dùng **đan đột phá** (Trúc Cơ Đan, Kết Đan Đan — mua ở [Phường Thị](./phuong-thi)).
- Mỗi lần đột phá, chọn **thẻ đột phá**: tăng lực / hoá / đổi [tuyệt kĩ](./tuyet-ky), chọn [bị động](./bi-dong) Trúc Cơ, hoặc [thần thông](./than-thong) khi lên Kết Đan.

## Ngũ hành

Đòn khắc hành mục tiêu mạnh hơn hẳn — xem [Ngũ hành](./ngu-hanh) và hành của từng đợt ở [Các đợt](./cac-dot) để chuẩn bị linh căn.

## Thắng & thua

Đợt thua khi cả đội gục hoặc hết giờ: mỗi yêu còn sống (kể cả chưa kịp xuất hiện) làm mất linh mạch, boss mất nhiều hơn. Thua đợt thì phải đánh lại đợt đó; hết linh mạch là thua ván, còn vượt hết các đợt là thắng ván. Sau mỗi đợt bạn nhận linh thạch. Sau mỗi ván, **Đạo Vận** dùng để mở [Cây Truyền Thừa](./cay-truyen-thua).
