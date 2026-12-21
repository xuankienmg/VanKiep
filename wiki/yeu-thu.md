<script setup>
import enemies from './data/enemies.json'
const bosses = enemies.filter(e => e.boss)
const rows = enemies.filter(e => !e.boss).map(e => ({ ...e, dot: e.waves.join(', ') }))
</script>

# Yêu thú & Boss

Chỉ số dưới đây là chỉ số gốc ở đợt 1; yêu mạnh dần theo đợt (xem [Các đợt](./cac-dot)).

## Boss

<div class="vk-grid">
  <UnitCard v-for="b in bosses" :key="b.id" :id="b.id" :name="b.name" :img="b.img" :sub="'Đợt ' + b.waves.join(', ')"
    :stats="{ 'Máu': b.hp, 'Công': b.dmg, 'Tầm': b.range }">
    <p style="font-size:13px">{{ b.desc }}</p>
  </UnitCard>
</div>

## Yêu thường

<DataTable :rows="rows" filter-key="role" filter-label="Mọi vai trò" :cols="[
  { key: 'img', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'role', label: 'Vai trò' },
  { key: 'hp', label: 'Máu' }, { key: 'dmg', label: 'Công' }, { key: 'speed', label: 'Tốc chạy' },
  { key: 'range', label: 'Tầm' }, { key: 'desc', label: 'Đặc điểm' }, { key: 'dot', label: 'Xuất hiện ở đợt' } ]" />
