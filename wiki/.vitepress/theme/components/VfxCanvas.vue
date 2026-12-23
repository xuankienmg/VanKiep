<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import { withBase } from 'vitepress'
import atlas from '../../../data/vfx.json'

const props = defineProps<{ id:string, title:string }>()
const sheet = computed(()=>atlas[props.id as keyof typeof atlas])
const canvas = ref<HTMLCanvasElement>()
const playing = ref(false)
const speed = ref(1)
const zoom = ref(1)
const frame = ref(0)
const failed = ref(false)
const loaded = ref(false)
let image: HTMLImageElement | undefined
let timer = 0
let last = 0
function draw(){
  if(!image || !loaded.value || !canvas.value) return
  const ctx = canvas.value.getContext('2d')!
  const {w,h,cols} = sheet.value
  const scale = Math.min(900/w,462/h,4)*zoom.value
  const x = frame.value%cols*w
  const y = Math.floor(frame.value/cols)*h
  ctx.clearRect(0,0,960,508)
  ctx.drawImage(image,x,y,w,h,(960-w*scale)/2,(508-h*scale)/2,w*scale,h*scale)
}
function tick(now:number){
  if(!playing.value || !loaded.value) return
  const duration = 1000/(15*speed.value)
  if(now-last>=duration){
    frame.value=(frame.value+1)%sheet.value.n
    last=now-(now-last)%duration
  }
  timer=requestAnimationFrame(tick)
}
function animate(){
  cancelAnimationFrame(timer)
  last=performance.now()
  if(playing.value && loaded.value) timer=requestAnimationFrame(tick)
}
function load(){
  cancelAnimationFrame(timer)
  failed.value=false
  loaded.value=false
  frame.value=0
  zoom.value=1
  const next = new Image()
  image=next
  next.onload=()=>{
    if(image!==next) return
    loaded.value=true
    frame.value=sheet.value.poster
    draw()
    animate()
  }
  next.onerror=()=>{ if(image===next) failed.value=true }
  next.src=withBase('/vfx-atlas/'+props.id+'.webp')
}
function step(delta:number){
  playing.value=false
  frame.value=(frame.value+delta+sheet.value.n)%sheet.value.n
}
onMounted(()=>{
  playing.value=!matchMedia('(prefers-reduced-motion: reduce)').matches
  load()
})
watch(()=>props.id,load)
watch([zoom,frame],draw)
watch(playing,animate)
onUnmounted(()=>{image=undefined;cancelAnimationFrame(timer)})
</script>

<template>
  <div class="viewer">
    <canvas ref="canvas" width="960" height="508" :aria-label="title" :style="{opacity:loaded?1:0}"></canvas>
    <span v-if="!loaded" role="status">{{failed?'Không tải được hiệu ứng':'Đang tải…'}}</span>
    <div class="controls">
      <input v-model.number="frame" aria-label="Khung hình" type="range" min="0" :max="sheet.n-1" @input="playing=false">
      <button aria-label="Khung trước" @click="step(-1)">‹</button>
      <button class="play" @click="playing=!playing">{{playing?'Tạm dừng':'Phát'}}</button>
      <button aria-label="Khung sau" @click="step(1)">›</button>
      <small>{{frame+1}}/{{sheet.n}}</small>
      <select v-model="zoom" aria-label="Thu phóng">
        <option v-for="z in [0.5,1,1.5,2,3]" :key="z" :value="z">{{z*100}}%</option>
      </select>
      <select v-model="speed" aria-label="Tốc độ phát">
        <option v-for="n in [0.25,0.5,1,1.5,2]" :key="n" :value="n">{{n}}×</option>
      </select>
    </div>
  </div>
</template>

<style scoped>
.viewer{background:#000;border-radius:12px;overflow:hidden;position:relative;color:#f6ebd4}
canvas{display:block;width:100%;height:auto}
.viewer span{position:absolute;inset:36% 0 auto;text-align:center}
.controls{display:flex;align-items:center;flex-wrap:wrap;padding:4px 10px 10px;gap:5px;background:#191714;font-size:13px}
input{width:100%;accent-color:#e6b85d;cursor:pointer;height:20px}
button,select{background:#312d26;color:inherit;cursor:pointer;border-radius:6px;height:32px;padding:0 6px;appearance:auto}
button{font-size:22px;min-width:28px}
button:hover{background:#56472e}
.play{font-size:13px;min-width:72px}
small{margin-right:auto;font-variant-numeric:tabular-nums}
@media(max-width:420px){.controls{padding:4px 6px 8px;gap:3px}select{padding:0 2px}.play{min-width:64px}}
</style>
