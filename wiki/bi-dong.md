<script setup>
import passives from './data/passives.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const TIER = { luyen_khi: 'Luyện Khí', truc_co_mon: 'Trúc Cơ', truc_co_chung: 'Trúc Cơ (chung)' }
const rows = passives.map(p => ({ ...p, mon: name[p.sect] ?? 'Chung', tang: TIER[p.tier] ?? p.tier, mo: p.unlock ? 'Mở bằng cây' : '' }))
</script>

# Bị động

Bị động tự có hiệu lực trong trận khi đệ tử sở hữu.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' },
  { key: 'tang', label: 'Tầng' }, { key: 'text', label: 'Tác dụng' }, { key: 'mo', label: '' } ]" />
