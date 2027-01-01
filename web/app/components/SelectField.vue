<script setup lang="ts" generic="T extends string | number">
defineOptions({ inheritAttrs: false })
defineProps<{ label: string }>()
const value = defineModel<T>({ required: true })
</script>
<template>
  <label
    >{{ label
    }}<select v-bind="$attrs" v-model="value">
      <slot /></select
  ></label>
</template>
