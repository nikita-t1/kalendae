<script setup lang="ts">
import { client } from '~/repository'
import { Download } from 'lucide-vue-next'
const { t } = usePreferences()
const { calendarList } = useCalendars()
</script>

<template>
  <SettingsPanel>
    <h2><Download />{{ t('msgExportCalendars') }}</h2>
    <p>
      {{ t('msgDownloadTheLastSyncedVersionAsAnICalendar') }}
    </p>
    <SettingsRow v-for="c in calendarList" :key="c.id">
      <span>{{ c.name }}</span>
      <a :href="client.exportCalendarUrl(c.id)" :download="c.name + '.ics'"
        ><Download /> .ics</a
      >
    </SettingsRow>
  </SettingsPanel>
</template>
