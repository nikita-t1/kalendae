<script setup lang="ts">
import { useRepositoryState } from '~/stores/session'
const { state } = useRepositoryState()

import type { splitCalendar } from '~~/shared/calendar'
type Series = ReturnType<typeof splitCalendar>
const props = defineProps<{ calendar: string; items: Series; busy: boolean }>()
const emit = defineEmits<{ confirm: [Series] }>()
const { t } = usePreferences()
const existing = computed(
  () =>
    new Set(
      state.value?.events
        .filter((e) => e.calendarId === props.calendar)
        .map((e) => e.uid),
    ),
)
const omitted = ref(new Set<string>())
watch(
  () => props.items,
  () => omitted.value.clear(),
)
const available = computed(() =>
  props.items.filter((item) => !existing.value.has(item.uid)),
)
const selected = computed(() =>
  available.value.filter((item) => !omitted.value.has(item.uid)),
)
function toggle(uid: string) {
  if (omitted.value.has(uid)) omitted.value.delete(uid)
  else omitted.value.add(uid)
}
</script>
<template>
  <section>
    <h3>
      {{ t('reviewImport') }} · {{ selected.length }} / {{ items.length }}
    </h3>
    <ActionButton
      v-if="available.length"
      @click="
        omitted = selected.length
          ? new Set(available.map((i) => i.uid))
          : new Set()
      "
    >
      {{ t(selected.length ? 'chooseNone' : 'chooseAll') }}
    </ActionButton>
    <div class="max-h-80 overflow-y-auto">
      <div
        v-for="{ uid, data, ics } in items"
        :key="uid"
        class="py-2 break-words"
      >
        <label
          ><input
            type="checkbox"
            :checked="!existing.has(uid) && !omitted.has(uid)"
            :disabled="existing.has(uid)"
            @change="toggle(uid)"
          />{{ data.title }}
          <small v-if="existing.has(uid)">{{
            t('alreadyImported')
          }}</small></label
        >
        <details>
          <summary>{{ data.start }} – {{ data.end }} {{ data.zone }}</summary>
          <p
            v-for="line in [
              data.location,
              data.notes,
              data.url,
              data.rule,
            ].filter(Boolean)"
            :key="line"
          >
            {{ line }}
          </p>
          <p>
            {{ t('msgReminders') }} · {{ data.reminders.join(', ') || '—' }} min
          </p>
          <p>{{ t('exceptionsCount') }} · {{ data.exceptions.length }}</p>
          <details>
            <summary>UID · {{ uid }}</summary>
            <pre class="whitespace-pre-wrap break-all">{{ ics }}</pre>
          </details>
        </details>
      </div>
    </div>
    <ActionButton
      :disabled="busy || !selected.length"
      @click="emit('confirm', selected)"
    >
      {{ t('importTitle') }} · {{ selected.length }}
    </ActionButton>
  </section>
</template>
