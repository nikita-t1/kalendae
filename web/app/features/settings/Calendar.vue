<script setup lang="ts">
import { CalendarDays } from 'lucide-vue-next'
defineProps<{ labels: Record<string, string> }>()
const { prefs, t } = usePreferences()
</script>

<template>
  <section>
    <h2><CalendarDays />{{ labels.calendar }}</h2>
    <div class="pair">
      <label
        >{{ t('msgOpenOnStartup')
        }}<select v-model="prefs.home">
          <option value="calendar">{{ labels.calendar }}</option>
          <option value="agenda">{{ labels.agenda }}</option>
        </select></label
      >
      <label
        >{{ t('msgEventsPerDayCell')
        }}<select v-model="prefs.chipCount">
          <option :key="n" v-for="n in [1, 2, 3, 4, 5]" :value="n">
            {{ n }}
          </option>
        </select></label
      >
    </div>
    <label class="line"
      ><input type="checkbox" v-model="prefs.weekNumbers" />{{
        t('msgShowISOWeekNumbers')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.weekends" />{{
        t('msgShadeWeekends')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.showLocation" />{{
        t('msgShowLocationsInTheDayView')
      }}</label
    >
  </section>
</template>
