<script setup lang="ts">
import { CalendarDays } from 'lucide-vue-next';
defineProps<{ labels: Record<string, string> }>();
const { prefs, t } = usePreferences();

</script>

<template>
  <section>
    <h2><CalendarDays />{{ labels.calendar }}</h2>
    <div class="pair">
      <label
        >{{ t('Open on startup', 'Startansicht')
        }}<select v-model="prefs.home">
          <option value="calendar">{{ labels.calendar }}</option>
          <option value="agenda">{{ labels.agenda }}</option>
        </select></label
      >
      <label
        >{{ t('Events per day cell', 'Termine pro Tag')
        }}<select v-model="prefs.chipCount">
          <option v-for="n in [1, 2, 3, 4, 5]" :value="n">{{ n }}</option>
        </select></label
      >
    </div>
    <label class="line"
      ><input type="checkbox" v-model="prefs.weekNumbers" />{{
        t('Show ISO week numbers', 'Kalenderwochen anzeigen (ISO)')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.weekends" />{{
        t('Shade weekends', 'Wochenenden hervorheben')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.showLocation" />{{
        t(
          'Show locations in the day view',
          'Orte in der Tagesansicht anzeigen',
        )
      }}</label
    >
  </section>
</template>
