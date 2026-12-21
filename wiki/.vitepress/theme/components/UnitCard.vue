<script setup lang="ts">
import { withBase } from 'vitepress'
defineProps<{ name: string; img?: string | null; sub?: string; stats?: Record<string, string | number> }>()
</script>

<template>
  <div class="uc">
    <img v-if="img" class="vk-img" :src="withBase('/' + img)" :alt="name" />
    <div class="uc-body">
      <div class="uc-name">{{ name }}</div>
      <div v-if="sub" class="uc-sub">{{ sub }}</div>
      <dl v-if="stats"><template v-for="(v, k) in stats" :key="k"><dt>{{ k }}</dt><dd>{{ v }}</dd></template></dl>
      <slot />
    </div>
  </div>
</template>

<style scoped>
.uc { display: flex; gap: 12px; padding: 12px; border: 1px solid var(--vp-c-divider); border-radius: 10px; background: var(--vp-c-bg-soft); }
.uc img { width: 72px; height: 72px; flex: none; }
.uc-name { font-family: 'Noto Serif VK', serif; font-weight: 700; font-size: 17px; }
.uc-sub { color: var(--vp-c-text-2); font-size: 13px; }
dl { display: grid; grid-template-columns: auto 1fr; gap: 0 10px; margin: 6px 0 0; font-size: 13px; }
dt { color: var(--vp-c-text-2); } dd { margin: 0; }
</style>
