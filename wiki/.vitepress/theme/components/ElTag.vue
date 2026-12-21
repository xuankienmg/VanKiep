<script setup lang="ts">
const COLORS: Record<string, string> = { Kim: 'var(--vk-kim)', 'Mộc': 'var(--vk-moc)', 'Thủy': 'var(--vk-thuy)', 'Hỏa': 'var(--vk-hoa)', 'Thổ': 'var(--vk-tho)' }
defineProps<{ el: string }>()
</script>

<template>
  <span class="el-tag" :style="{ '--c': COLORS[el] ?? 'var(--vp-c-text-2)' }">{{ el }}</span>
</template>

<style scoped>
.el-tag { display: inline-block; padding: 0 8px; border-radius: 10px; font-size: 12px; font-weight: 600;
  color: var(--c); border: 1px solid var(--c); white-space: nowrap; }
</style>
