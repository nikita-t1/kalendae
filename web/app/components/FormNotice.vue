<script setup lang="ts">
defineProps<{ error?: string; message?: string }>()
</script>
<template>
  <p v-if="error" role="alert">{{ error }}</p>
  <output v-else-if="message">{{ message }}</output>
</template>
