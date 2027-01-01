<script setup lang="ts">
const checked = defineModel<boolean>({ required: true })
</script>
<template>
  <label class="line flex cursor-pointer items-center gap-[10px] min-h-[32px]"
    ><input type="checkbox" v-model="checked" /><slot
  /></label>
</template>
