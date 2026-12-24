<script setup>
import items from './data/items.json'
const rows = items.map(i => ({ ...i, gia: i.rarity === 'Hỗn Độn' ? 'Thưởng boss đợt 20' : i.price + ' linh thạch' }))
</script>

# Phường Thị

Giữa các đợt, Phường Thị bày hàng: cổ vật (hiệu lực cả ván), bùa, đan dược và đệ tử. Đan đột phá (Trúc Cơ Đan, Kết Đan Đan, Nguyên Anh Đan) luôn được bày khi có đệ tử đang Viên Mãn cần dùng.

<DataTable :rows="rows" filter-key="kind" filter-label="Mọi loại" :cols="[
  { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'kind', label: 'Loại' },
  { key: 'rarity', label: 'Độ hiếm' }, { key: 'gia', label: 'Giá' }, { key: 'desc', label: 'Hiệu ứng' } ]" />
