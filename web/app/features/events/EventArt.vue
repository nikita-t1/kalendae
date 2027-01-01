<script setup lang="ts">
import { eventArt } from '~/eventArt'

const props = defineProps<{ title: string; banner?: boolean }>()
// Bundle in the offline shell. No network request reveals the selected category.
const images = import.meta.glob<string>('../../assets/event-art/*.webp', {
  eager: true,
  query: '?inline',
  import: 'default',
})
const src = computed(() => {
  const name = eventArt(props.title)
  return name && images['../../assets/event-art/' + name + '.webp']
})
</script>

<template>
  <img v-if="src" :src="src" alt="" :class="banner ? 'banner' : 'thumbnail'" />
</template>

<style scoped>
img {
  display: block;
  object-fit: cover;
  border-radius: var(--radius-control);
}
.banner {
  width: 100%;
  aspect-ratio: 10 / 3;
}
.thumbnail {
  flex: none;
  width: 52px;
  height: 40px;
  margin-left: auto;
}
@media (max-width: 860px) {
  .card .thumbnail {
    order: 1;
  }
}
@media (min-width: 861px) {
  .card .thumbnail {
    float: right;
    margin: 0 0 6px 8px;
    width: 68px;
    height: 54px;
  }
}
</style>
