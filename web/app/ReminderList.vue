<script setup lang="ts">
const props = defineProps<{ lang: string }>()
const selected = defineModel<number[]>({ required: true })
const t = (en: string, de: string) => (props.lang === 'de' ? de : en)
const choices = computed(() =>
  [...new Set([0, 5, 10, 15, 30, 60, 120, 1440, ...selected.value])].sort(
    (a, b) => a - b,
  ),
)
function label(m: number) {
  if (!m) return t('At start', 'Bei Beginn')
  if (m === 1440) return t('1 day before', '1 Tag vorher')
  if (m === 60) return t('1 hour before', '1 Stunde vorher')
  if (m === 120) return t('2 hours before', '2 Stunden vorher')
  return m + t(' min before', ' Min. vorher')
}
</script>
<template>
  <fieldset class="reminders">
    <legend class="mb-[7px] text-[14px] font-semibold">
      {{ t('Reminders', 'Erinnerungen') }}
    </legend>
    <div class="check-grid grid grid-cols-2 gap-x-[6px] gap-y-[2px]">
      <label v-for="m in choices" :key="m" class="line">
        <input
          type="checkbox"
          v-model="selected"
          :value="m"
          :disabled="selected.length >= 8 && !selected.includes(m)"
        />{{ label(m) }}
      </label>
    </div>
  </fieldset>
</template>
