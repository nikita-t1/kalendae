<script setup lang="ts">
import { Download } from 'lucide-vue-next';
const { t } = usePreferences();
const { calendarList } = useCalendars();

</script>

<template>
  <section>
    <h2>
      <Download />{{ t('Export calendars', 'Kalender exportieren') }}
    </h2>
    <p>
      {{
        t(
          'Download the last synced version as an iCalendar file.',
          'Letzten synchronisierten Stand als iCalendar-Datei herunterladen.',
        )
      }}
    </p>
    <div class="row data-row" v-for="c in calendarList" :key="c.id">
      <span>{{ c.name }}</span>
      <a :href="'/api/v1/export?id=' + c.id" :download="c.name + '.ics'"
        ><Download /> .ics</a
      >
    </div>
  </section>
</template>
