<script setup lang="ts">
import type { DateTime } from 'luxon'
import type { Entry, occurrences } from '~~/shared/calendar'
import EventArt from './EventArt.vue'
import { CloudUpload } from 'lucide-vue-next'
defineProps<{
  trash: boolean
  deleted: Entry[]
  instances: ReturnType<typeof occurrences>
  time: (date: DateTime) => string
}>()
const query = defineModel<string>('query', { required: true })
const emit = defineEmits<{ restore: [entry: Entry]; edit: [entry: Entry] }>()
const { t } = usePreferences()
const { cal } = useCalendars()
</script>
<template>
  <div
    class="listing overflow-auto rounded-[16px] bg-(--surface) p-[22px] narrow:flex-1 narrow:touch-pan-y narrow:rounded-b-none narrow:px-[17px] narrow:pt-[18px] narrow:pb-[94px] [&>h2]:mb-[16px] [&>button]:w-full [&>button]:justify-start [&>button]:flex-wrap [&>button]:border-b [&>button]:border-solid [&>button]:border-(--line) [&>button]:p-(--space-lg) [&_.row_button]:text-(--focus)"
  >
    <h2>
      {{ trash ? t('msgTrash30Days') : t('msgAgendaNext12Months') }}
    </h2>
    <input
      v-model="query"
      class="phone hidden narrow:flex"
      type="search"
      :placeholder="t('msgSearchEvents')"
    />
    <template v-if="trash"
      ><div
        class="row flex flex-wrap items-center justify-between gap-[10px]"
        v-for="e in deleted"
        :key="e.id"
      >
        <strong>{{ e.title }}</strong> {{ e.start.slice(0, 10)
        }}<button
          v-if="cal(e.calendarId).role !== 'viewer'"
          @click="emit('restore', e)"
        >
          {{ t('msgRestore') }}
        </button>
      </div>
      <p v-if="!deleted.length">
        {{ t('msgTrashIsEmpty') }}
      </p></template
    >
    <template v-else
      ><button
        v-for="o in instances"
        :key="o.id + o.a"
        @click="emit('edit', o)"
      >
        {{ o.a.toFormat('dd LLL yyyy') }} ·
        {{ o.day ? t('msgAllDay') : time(o.a) }}
        <strong>{{ o.title }}</strong><CloudUpload v-if="o.pending" />
        <EventArt :title="o.title" />
      </button>
      <p v-if="!instances.length">
        {{ t('msgNoMatchingEvents') }}
      </p></template
    >
  </div>
</template>
