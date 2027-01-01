<script setup lang="ts">
defineProps<{ lang: string }>()
const selected = defineModel<number[]>({ required: true })
const { t } = usePreferences()
const choices = computed(() =>
  [...new Set([0, 5, 10, 15, 30, 60, 120, 1440, ...selected.value])].sort(
    (a, b) => a - b,
  ),
)
function label(m: number) {
  if (!m) return t('msgAtStart')
  if (m === 1440) return t('msg1DayBefore')
  if (m === 60) return t('msg1HourBefore')
  if (m === 120) return t('msg2HoursBefore')
  return m + t('msgMinBefore')
}
</script>
<template>
  <fieldset class="reminders">
    <legend class="mb-[7px] text-[14px] font-semibold">
      {{ t('msgReminders') }}
    </legend>
    <div class="check-grid grid grid-cols-2 gap-x-[6px] gap-y-[2px]">
      <label
        v-for="m in choices"
        :key="m"
        class="line flex cursor-pointer items-center gap-[10px] min-h-[32px]"
      >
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
