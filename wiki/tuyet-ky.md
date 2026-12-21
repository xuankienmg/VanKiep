<script setup>
import actives from './data/actives.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const fmt = n => String(n).replace('.', ',') + ' giây'
const rows = actives.map(a => ({ ...a, mon: name[a.sect], hoi: fmt(a.cd), dau: fmt(a.first), text: a.text.replace(/^CD [^·]*·\s*/, ''), hoa: a.hoa_name + ': ' + a.hoa_text }))
</script>

# Tuyệt kĩ

Tuyệt kĩ tự thi triển trong trận: lần đầu sau vài giây, sau đó theo hồi chiêu. Thẻ đột phá có thể **Tăng lực**, **Hoá** (đổi cơ chế) hoặc **Đổi chiêu**.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' }, { key: 'hoi', label: 'Hồi chiêu' }, { key: 'dau', label: 'Lần đầu' },
  { key: 'text', label: 'Tác dụng' }, { key: 'hoa', label: 'Hoá' } ]" />
