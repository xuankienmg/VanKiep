<script setup>
import tree from './data/skill_tree.json'
const cols = [
  { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'gia', label: 'Giá' },
  { key: 'desc', label: 'Hiệu ứng' }, { key: 'ghi', label: '' },
]
const regions = tree.regions
  .map(r => ({
    ...r,
    rows: tree.nodes.filter(n => n.region === r.id).map(n => ({
      ...n,
      gia: n.cost + ' Đạo Vận',
      ghi: [n.choice ? '◇ Lựa chọn' : '', n.soon ? 'Sắp có' : ''].filter(Boolean).join(' '),
    })),
  }))
  .filter(r => r.rows.length)
</script>

# Cây Truyền Thừa

Sau mỗi ván bạn nhận **Đạo Vận** để mở nút trên cây. Hiệu ứng nút áp cho mọi ván sau. Nút ◇ là nút lựa chọn.

<div v-for="r in regions" :key="r.id">
  <h2 :id="r.id" :style="{ color: r.color }">{{ r.name }}</h2>
  <p v-if="r.desc">{{ r.desc }}</p>
  <DataTable :rows="r.rows" :cols="cols" />
</div>
