<script setup lang="ts">
import { Download } from 'lucide-vue-next'
const { t } = usePreferences()
const { calendarList } = useCalendars()
</script>

<template>
  <section>
    <h2><Download />{{ t('msgExportCalendars') }}</h2>
    <p>
      {{ t('msgDownloadTheLastSyncedVersionAsAnICalendar') }}
    </p>
    <div class="row data-row" v-for="c in calendarList" :key="c.id">
      <span>{{ c.name }}</span>
      <a :href="'/api/v1/export?id=' + c.id" :download="c.name + '.ics'"
        ><Download /> .ics</a
      >
    </div>
  </section>
</template>
