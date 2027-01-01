<script setup lang="ts">
const checked = defineModel<boolean>({ required: true })
</script>
<template>
  <label class="line"
    ><input type="checkbox" v-model="checked" /><slot
  /></label>
</template>
