<script setup lang="ts">
import { ArrowLeft } from 'lucide-vue-next'
defineProps<{ title: string }>()
defineEmits<{ back: [] }>()
const { t } = usePreferences()
</script>
<template>
  <section
    class="workspace settings-page overflow-y-auto bg-[var(--canvas)] flex min-h-0 min-w-0 flex-col px-[14px] pb-[14px] tablet:px-[10px] tablet:pb-[12px] narrow:h-full narrow:p-0 narrow:[&>header]:bg-(--brand) narrow:[&>header]:px-[14px]"
  >
    <header
      class="flex shrink-0 items-center h-[clamp(56px,7vh,66px)] gap-[10px] tablet:gap-[7px] narrow:h-[62px] narrow:gap-[4px] narrow:px-[10px] narrow:py-[6px] narrow:text-white mx-auto w-full max-w-[1100px]"
    >
      <ActionButton
        type="button"
        @click="$emit('back')"
        :aria-label="t('msgCalendar')"
      >
        <ArrowLeft />
      </ActionButton>
      <h1>{{ title }}</h1>
      <slot name="actions" />
    </header>
    <slot />
  </section>
</template>
