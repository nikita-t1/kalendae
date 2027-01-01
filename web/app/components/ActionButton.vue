<script setup lang="ts">
defineProps<{
  busy?: boolean
  primary?: boolean
  disabled?: boolean
  type?: 'submit' | 'button' | 'reset'
}>()
</script>
<template>
  <button
    :type="type ?? 'submit'"
    :disabled="busy || disabled"
    :aria-busy="busy"
    :class="{ primary }"
  >
    <slot />
  </button>
</template>
