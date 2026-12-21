<script setup>
import el from './data/elements.json'
</script>

# Ngũ hành

Mỗi đệ tử và mỗi yêu mang một hành. Đòn đánh của hành **khắc** mục tiêu gây thêm sát thương; bị khắc thì yếu đi.

Kim khắc Mộc · Mộc khắc Thổ · Thổ khắc Thủy · Thủy khắc Hỏa · Hỏa khắc Kim.

## Bảng hệ số sát thương

Hàng = hành người đánh, cột = hành mục tiêu.

<table>
  <thead><tr><th></th><th v-for="t in el.list" :key="t.id"><ElTag :el="t.id" /></th></tr></thead>
  <tbody>
    <tr v-for="a in el.list" :key="a.id">
      <th><ElTag :el="a.id" /></th>
      <td v-for="t in el.list" :key="t.id" :style="{ fontWeight: el.mult[a.id][t.id] > 1 ? 700 : 400, opacity: el.mult[a.id][t.id] < 1 ? 0.6 : 1 }">×{{ el.mult[a.id][t.id] }}</td>
    </tr>
  </tbody>
</table>
