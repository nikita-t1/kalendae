<script setup lang="ts">
import { X } from 'lucide-vue-next'
const { t } = usePreferences()
const dialog = ref<HTMLDialogElement>()
const emit = defineEmits<{ dismiss: [] }>()
function close() {
  dialog.value?.close()
}
function dismiss() {
  close()
  emit('dismiss')
}
defineExpose({ showModal: () => dialog.value?.showModal(), close })
</script>
<template>
  <dialog ref="dialog" @cancel.prevent="dismiss">
    <button
      class="x"
      type="button"
      @click="dismiss"
      :aria-label="t('closeDialog')"
    >
      <X />
    </button>
    <slot />
  </dialog>
</template>
