<script setup>
import ults from './data/ults.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const rows = ults.map(u => ({ ...u, mon: name[u.sect], md: u.default ? 'Mặc định' : '' }))
</script>

# Thần thông

Khi đệ tử đột phá **Kết Đan**, chọn 1 trong 3 thần thông của môn.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' }, { key: 'desc', label: 'Hiệu ứng' }, { key: 'md', label: '' } ]" />
