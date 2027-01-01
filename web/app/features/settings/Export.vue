<script setup lang="ts">
import { client } from '~/repository'
import { Download } from 'lucide-vue-next'
const { t } = usePreferences()
const { calendarList } = useCalendars()
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
  >
    <h2><Download />{{ t('msgExportCalendars') }}</h2>
    <p>
      {{ t('msgDownloadTheLastSyncedVersionAsAnICalendar') }}
    </p>
    <div
      class="row data-row flex flex-wrap items-center justify-between gap-[10px] border-t border-solid border-(--line) pt-[10px] [overflow-wrap:anywhere] max-[1061px]:gap-[6px]"
      v-for="c in calendarList"
      :key="c.id"
    >
      <span>{{ c.name }}</span>
      <a :href="client.exportCalendarUrl(c.id)" :download="c.name + '.ics'"
        ><Download /> .ics</a
      >
    </div>
  </section>
</template>
