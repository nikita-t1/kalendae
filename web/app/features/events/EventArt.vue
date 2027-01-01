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
  <img
    v-if="src"
    :src="src"
    alt=""
    class="block rounded-(--radius-control) object-cover"
    :class="
      banner
        ? 'banner w-full aspect-[10/3]'
        : 'thumbnail ml-auto h-[40px] w-[52px] flex-none [.card_&]:order-1 wide:[.card_&]:float-right wide:[.card_&]:mb-[6px] wide:[.card_&]:ml-[8px] wide:[.card_&]:w-[68px] wide:[.card_&]:h-[54px]'
    "
  />
</template>
