<script setup lang="ts">
defineProps<{ busy?: boolean; primary?: boolean }>()
</script>
<template>
  <button type="submit" :disabled="busy" :aria-busy="busy" :class="{ primary }">
    <slot />
  </button>
</template>
