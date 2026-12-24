<script setup>
import sects from './data/sects.json'
import actives from './data/actives.json'
import passives from './data/passives.json'
const byId = (arr) => Object.fromEntries(arr.map(x => [x.id, x]))
const A = byId(actives), P = byId(passives)
</script>

# Môn phái

Bốn môn gốc có sẵn từ đầu; các môn còn lại mở qua cây Truyền Thừa. Mỗi đệ tử rút 1 trong 3 tuyệt kĩ của môn khi chiêu mộ; mỗi lần đột phá lại chọn thẻ cường hoá tuyệt kĩ đó.

<div v-for="s in sects" :key="s.id">
  <h2 :id="s.id">{{ s.name }} <Badge v-if="!s.base" type="tip" text="Mở bằng cây" /></h2>
  <UnitCard :name="s.name" :img="s.img" :stats="{ 'Máu': s.hp, 'Công': s.dmg, 'Tốc đánh': s.aspd, 'Tầm': s.range }" />
  <h3>Tuyệt kĩ</h3>
  <ul><li v-for="id in s.actives" :key="id"><b>{{ A[id].name }}</b> — {{ A[id].text.replace(/^CD [^·]*·\s*/, '') }}</li></ul>
  <h3>Bị động</h3>
  <p><b>Luyện Khí:</b> {{ s.passives_lk.map(id => P[id].name).join(' · ') || '—' }}<br />
  <b>Trúc Cơ:</b> {{ s.passives_tc.map(id => P[id].name).join(' · ') || '—' }}</p>
</div>
