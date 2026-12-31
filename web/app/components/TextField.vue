<script setup lang="ts">
defineOptions({ inheritAttrs: false })
defineProps<{ label: string }>()
const text = defineModel<string>({ required: true })
</script>
<template>
  <label>{{ label }}<input v-model="text" v-bind="$attrs" /></label>
</template>
