<script setup lang="ts">
import { computed, ref } from 'vue'
import { withBase } from 'vitepress'
import ElTag from './ElTag.vue'

export interface Col { key: string; label: string; type?: 'text' | 'img' | 'el' }
const props = defineProps<{ rows: Record<string, any>[]; cols: Col[]; filterKey?: string; filterLabel?: string }>()

const q = ref('')
const pick = ref('')
const options = computed(() => props.filterKey ? [...new Set(props.rows.map(r => String(r[props.filterKey!])))] : [])
const textKeys = computed(() => props.cols.filter(c => c.type !== 'img').map(c => c.key))
const shown = computed(() => {
  const s = q.value.trim().toLowerCase()
  return props.rows.filter(r =>
    (!pick.value || String(r[props.filterKey!]) === pick.value) &&
    (!s || textKeys.value.some(k => String(r[k] ?? '').toLowerCase().includes(s))))
})
const cell = (v: any, c: Col) => v === null || v === undefined || v === '' ? (c.label ? '—' : '') : v
</script>

<template>
  <div class="dt">
    <div class="dt-bar">
      <input v-model="q" placeholder="Lọc…" />
      <select v-if="filterKey" v-model="pick">
        <option value="">{{ filterLabel ?? 'Tất cả' }}</option>
        <option v-for="o in options" :key="o" :value="o">{{ o }}</option>
      </select>
      <span class="dt-n">{{ shown.length }} / {{ rows.length }}</span>
    </div>
    <table>
      <thead><tr><th v-for="c in cols" :key="c.key">{{ c.label }}</th></tr></thead>
      <tbody>
        <tr v-for="(r, i) in shown" :key="r.id ?? i" :id="r.id ? String(r.id).replace(/\./g, '-') : undefined">
          <td v-for="c in cols" :key="c.key">
            <img v-if="c.type === 'img' && r[c.key]" class="vk-img" :src="withBase('/' + r[c.key])" width="40" height="40" alt="" />
            <ElTag v-else-if="c.type === 'el' && r[c.key]" :el="r[c.key]" />
            <span v-else>{{ cell(r[c.key], c) }}</span>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<style scoped>
.dt-bar { display: flex; gap: 8px; align-items: center; margin: 12px 0; }
.dt-bar input, .dt-bar select { border: 1px solid var(--vp-c-divider); border-radius: 6px; padding: 4px 8px; background: var(--vp-c-bg-soft); }
.dt-n { margin-left: auto; color: var(--vp-c-text-2); font-size: 13px; }
.dt td img.vk-img { max-width: none; width: 48px; height: 48px; display: block; }
</style>
