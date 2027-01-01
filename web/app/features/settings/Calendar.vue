<script setup lang="ts">
import { CalendarDays } from 'lucide-vue-next'
defineProps<{ labels: Record<string, string> }>()
const { prefs, t } = usePreferences()
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
  >
    <h2><CalendarDays />{{ labels.calendar }}</h2>
    <div class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1">
      <SelectField :label="t('msgOpenOnStartup')" v-model="prefs.home">
        <option value="calendar">{{ labels.calendar }}</option>
        <option value="agenda">{{ labels.agenda }}</option>
      </SelectField>
      <SelectField :label="t('msgEventsPerDayCell')" v-model="prefs.chipCount">
        <option :key="n" v-for="n in [1, 2, 3, 4, 5]" :value="n">
          {{ n }}
        </option>
      </SelectField>
    </div>
    <CheckField v-model="prefs.weekNumbers">{{
      t('msgShowISOWeekNumbers')
    }}</CheckField>
    <CheckField v-model="prefs.weekends">{{
      t('msgShadeWeekends')
    }}</CheckField>
    <CheckField v-model="prefs.showLocation">{{
      t('msgShowLocationsInTheDayView')
    }}</CheckField>
  </section>
</template>
