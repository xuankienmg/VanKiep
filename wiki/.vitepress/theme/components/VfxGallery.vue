<script setup lang="ts">
import { computed, ref, onMounted, onUnmounted, watch } from 'vue'
import { withBase } from 'vitepress'
import VfxCanvas from './VfxCanvas.vue'
import { clips, schools, type Clip } from './vfx'

const groups = ['Tất cả', ...new Set(clips.map(c=>c.group))]
const group = ref(groups[0])
const sect = ref('')
const text = ref('')
const key = ref('the.su_tu_hong')
const ready = ref(false)
const norm = (s:string) => s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d')
const school = (c:Clip) => schools.find(s=>s.id===c.sect)?.name
const icon = (c:Clip) => c.image || (c.sect ? '/img/sects/'+c.sect+'.png' : '')
const results = computed(()=>clips.filter(c=>
  (group.value===groups[0] || c.group===group.value) && (!sect.value || sect.value===c.sect) &&
  norm([c.title,c.group,c.key,school(c)].join(' ')).includes(norm(text.value.trim()))))
const current = computed(()=>results.value.find(c=>c.key===key.value) || results.value[0])
const pair = computed(()=>clips.find(c=>c.key===current.value?.pair))
function reset(){
  group.value=groups[0]
  sect.value=''
  text.value=''
}
function openKey(id:string){
  const found=clips.find(c=>c.key===id)
  if (!found) return
  reset()
  key.value=found.key
}
function readHash(){ openKey(location.hash.slice(1)) }
function changePair(){
  if (!pair.value) return
  key.value=pair.value.key
  group.value=clips.find(c=>c.key===key.value)!.group
  text.value=''
}
onMounted(()=>{
  readHash()
  ready.value=true
  window.addEventListener('hashchange',readHash)
})
onUnmounted(()=>window.removeEventListener('hashchange',readHash))
watch(current,c=>{
  if(c && ready.value) history.replaceState(history.state,'','#'+c.key)
})
</script>

<template>
<section class="gallery">
  <p>{{ clips.length }} hiệu ứng · Kéo thanh thời gian để xem từng khung hình.</p>
  <div class="filters">
    <input type="search" v-model="text" placeholder="Tìm tên chiêu, yêu thú…" aria-label="Tìm VFX">
    <select v-model="sect" aria-label="Môn phái">
      <option value="">Tất cả môn phái</option>
      <option v-for="s in schools" :key="s.id" :value="s.id">{{ s.name }}</option>
    </select>
  </div>
  <div class="tabs">
    <button v-for="g in groups" :key="g" :aria-pressed="group===g" @click="group=g">{{g}}</button>
  </div>
  <div v-if="current" class="layout">
    <div class="stage">
      <VfxCanvas :id="current.key" :title="current.title" />
      <div class="bar">
        <span>{{[current.group,school(current)].filter(Boolean).join(' · ')}}</span>

      </div>
      <h2>{{current.title}}</h2>
      <button v-if="pair" class="pair" @click="changePair">Xem bản {{pair.group==='Hoá'?'Hoá':'thường'}} · {{pair.title}} →</button>
      <p v-if="current.note">{{current.note}}</p>
    </div>
    <div class="list">
      <div class="count" aria-live="polite">{{results.length}} hiệu ứng</div>
      <button v-for="c in results" :key="c.key" :aria-pressed="current.key===c.key" @click="key=c.key">
        <img v-if="icon(c)" :src="withBase(icon(c))" alt="" width="34" height="34">
        <span><small>{{c.group}}</small>{{c.title}}</span>
      </button>
    </div>
  </div>
  <p v-else>Không có hiệu ứng phù hợp. <button class="pair" @click="reset">Xoá bộ lọc</button></p>
</section>
</template>

<style scoped>
:global(.VPDoc:not(.has-aside) .content-container:has(.gallery)){max-width:1080px!important}
.gallery{--line:var(--vp-c-divider);--gold:var(--vp-c-brand-1)}
.gallery p{font-size:15px;line-height:1.65;color:var(--vp-c-text-2);margin:10px 0 18px}
.filters,.tabs,.bar{display:flex;gap:8px;align-items:center}
.filters input,select,.tabs button{border:1px solid var(--line);border-radius:8px;padding:7px 12px;background:var(--vp-c-bg);font:inherit;font-size:14px}
select{cursor:pointer;appearance:auto}
.filters input{flex:1;min-width:0}
.tabs{flex-wrap:wrap;margin:14px 0 22px;gap:6px}
.tabs button{padding:4px 10px}
button:hover,button[aria-pressed=true]{background:var(--vp-c-brand-soft);color:var(--gold)}
.tabs button[aria-pressed=true]{border-color:var(--gold)}
.layout{display:grid;grid-template-columns:minmax(0,1.9fr) minmax(225px,1fr);gap:24px}
.bar{justify-content:space-between;margin-top:12px;font-size:14px;color:var(--gold)}
.stage h2{margin:6px 0;padding:0;border:0}
.pair{color:var(--gold);font-weight:600;font-size:14px;text-align:left}
.list{max-height:535px;overflow:auto;border:1px solid var(--line);border-radius:10px}
.count{position:sticky;top:0;padding:6px 14px;background:var(--vp-c-bg-soft);color:var(--vp-c-text-2);font-size:13px}
.list button{display:flex;align-items:center;width:100%;gap:12px;text-align:left;padding:9px 12px;border-bottom:1px solid var(--line);font-size:15px;line-height:1.45;font-weight:550}
.list img{object-fit:contain;height:34px}
.list small{display:block;color:var(--vp-c-text-2);font-weight:400}
.gallery :focus-visible{outline:2px solid var(--gold);outline-offset:-2px}
@media(max-width:700px){.layout{grid-template-columns:1fr;gap:12px}.list{max-height:320px}.filters select{max-width:45%}.tabs button{font-size:13px;padding:3px 7px}}
</style>
