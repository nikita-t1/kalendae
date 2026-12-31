<script setup lang="ts">
import { Trash2, Copy } from 'lucide-vue-next'
import { client, pending, sync, newId, enqueue } from '~/repository'
import { fields, editEvent, type Entry } from '~~/shared/calendar'
import { DateTime as D } from 'luxon'
import ReminderList from '~/ReminderList.vue'
const { prefs, t } = usePreferences()
const { cal, writable, calendarList } = useCalendars()
const { busy, error, run } = useAction()
const props = defineProps<{ entry?: Entry; day: D }>()
const emit = defineEmits<{
  close: []
  change: [entry: Entry, kind: string, version?: string]
}>()
const future = ref(false)
const boundary = ref(props.day.toISODate()!)
const allDay = ref(props.entry?.start.length === 10)
const original = shallowRef(props.entry)
const versions = ref<{ rev: string; at: string }[]>([])

const repeatRules = computed<Record<string, string>>(() => ({
  '': t('Does not repeat', 'Keine Wiederholung'),
  'FREQ=DAILY': t('Daily', 'Täglich'),
  'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR': t('Every weekday', 'Montag bis Freitag'),
  'FREQ=WEEKLY': t('Weekly', 'Wöchentlich'),
  'FREQ=WEEKLY;INTERVAL=2': t('Every two weeks', 'Alle zwei Wochen'),
  'FREQ=MONTHLY': t('Monthly', 'Monatlich'),
  'FREQ=YEARLY': t('Yearly', 'Jährlich'),
}))
const iso = (d: D) => d.toFormat("yyyy-MM-dd'T'HH:mm")
function initialDraft() {
  const x = props.entry
  const d = props.day
    .setZone(D.local().zoneName, { keepLocalTime: true })
    .set({ hour: prefs.hour })
  const data = x || {
    title: '',
    calendarId: (
      writable.value.find((c) => c.id === prefs.defaultCalendar) ??
      writable.value[0]!
    ).id,
    start: iso(d),
    end: iso(d.plus({ minutes: prefs.minutes })),
    zone: D.local().zoneName,
    rule: '',
    notes: '',
    location: '',
    url: '',
  }
  return {
    ...data,
    reminders: [...(x?.reminders ?? prefs.defaultReminders)],
    start: data.start.slice(0, 16),
    end: data.end.slice(0, 16),
  }
}
const draft = reactive(initialDraft())
const customRule = ref(!Object.hasOwn(repeatRules.value, draft.rule))
const repeat = computed({
  get: () => (customRule.value ? 'custom' : draft.rule),
  set: (v: string) => {
    customRule.value = v === 'custom'
    draft.rule = customRule.value ? '' : v
  },
})

function toggleDay() {
  const d = draft
  const start = D.fromISO(d.start.slice(0, 10)).set({ hour: prefs.hour })
  if (!start.isValid) return
  d.start = allDay.value ? start.toISODate() : iso(start)
  d.end = allDay.value
    ? start.plus({ days: 1 }).toISODate()
    : iso(start.plus({ minutes: prefs.minutes }))
  if (!allDay.value && !d.zone) d.zone = D.local().zoneName
}
function save() {
  run(async () => {
    const x = original.value,
      d = draft,
      uid = x?.id || newId()
    const changes = fields.parse({
      ...d,
      zone: allDay.value ? '' : d.zone,
      start: d.start + (allDay.value ? '' : ':00'),
      end: d.end + (allDay.value ? '' : ':00'),
    })
    editEvent(x?.uid || uid + '@kalendae', changes, x?.ics)
    const patch = Object.fromEntries(
      Object.entries(changes).filter(
        ([k, v]) =>
          !x || JSON.stringify(x[k as keyof Entry]) !== JSON.stringify(v),
      ),
    )
    if (x && (future.value || x.calendarId !== d.calendarId)) {
      if (pending.value) throw Error(t('Sync first', 'Zuerst synchronisieren'))
      await client.mutate({
        id: x.id,
        calendarId: x.calendarId,
        kind: 'update',
        opId: newId(),
        changes: patch,
        moveTo: x.calendarId !== d.calendarId ? d.calendarId : undefined,
        futureFrom: future.value ? boundary.value : undefined,
        expectedRev: x.rev,
      })
      await sync()
      emit('close')
      return
    }
    await enqueue([
      {
        id: uid,
        calendarId: d.calendarId,
        opId: newId(),
        kind: x ? 'update' : 'create',
        changes: patch,
      },
    ])
    emit('close')
  })
}

function showHistory() {
  return run(async () => {
    if (original.value) versions.value = await client.history(original.value.id)
  })
}
</script>

<template>
  <form @submit.prevent="save">
    <h2>
      {{ original ? t('Event', 'Termin') : t('New event', 'Neuer Termin') }}
    </h2>
    <EventArt :title="draft.title" banner />
    <fieldset
      :disabled="!!original && cal(original.calendarId).role === 'viewer'"
    >
      <label
        >{{ t('Title', 'Titel')
        }}<input required v-model="draft.title" autofocus maxlength="500"
      /></label>
      <label
        >{{ t('Calendar', 'Kalender')
        }}<select v-model="draft.calendarId" :disabled="future">
          <option
            :key="c.id"
            v-for="c in original && cal(original.calendarId).role === 'viewer'
              ? calendarList
              : writable"
            :value="c.id"
          >
            {{ c.name }}
          </option>
        </select></label
      >
      <label class="line"
        ><input type="checkbox" v-model="allDay" @change="toggleDay" />{{
          t('All day', 'Ganztägig')
        }}</label
      >
      <div class="pair">
        <label
          >{{ t('Start', 'Beginn')
          }}<input
            required
            v-model="draft.start"
            :type="allDay ? 'date' : 'datetime-local'" /></label
        ><label
          >{{
            allDay ? t('End (exclusive)', 'Ende (exklusiv)') : t('End', 'Ende')
          }}<input
            required
            v-model="draft.end"
            :type="allDay ? 'date' : 'datetime-local'"
        /></label>
      </div>
      <label
        >{{ t('Repeat', 'Wiederholung') }}
        <select v-model="repeat">
          <option
            v-for="(label, rule) in repeatRules"
            :key="rule"
            :value="rule"
          >
            {{ label }}
          </option>
          <option value="custom">
            {{ t('Custom rule', 'Eigene Regel') }}
          </option>
        </select>
      </label>
      <RuleBuilder v-if="customRule" v-model="draft.rule" />
      <label v-if="customRule"
        >{{ t('iCalendar rule', 'iCalendar-Regel')
        }}<input
          v-model="draft.rule"
          required
          placeholder="FREQ=WEEKLY;COUNT=4"
      /></label>
      <template
        v-if="original?.rule && original.calendarId === draft.calendarId"
      >
        <label class="line"
          ><input type="checkbox" v-model="future" />{{
            t('This and future occurrences', 'Diese und folgende Termine')
          }}</label
        >
        <label v-if="future"
          >{{
            t(
              'From a later occurrence (series dates above)',
              'Ab einem späteren Termin (Seriendaten oben)',
            )
          }}<input type="date" required v-model="boundary"
        /></label>
      </template>
      <small v-if="original?.rule && !future">{{
        t(
          'Changes apply to the entire series.',
          'Änderungen gelten für die gesamte Serie.',
        )
      }}</small>
      <ReminderList :lang="prefs.lang" v-model="draft.reminders" />
      <label
        >{{ t('Location', 'Ort') }}<input v-model="draft.location"
      /></label>
      <label
        >{{ t('Notes', 'Notizen') }}<textarea v-model="draft.notes"></textarea>
      </label>
      <label>URL<input type="url" v-model="draft.url" /></label>
      <div class="row">
        <button class="primary" :disabled="busy">
          {{ t('Save', 'Speichern') }}
        </button>
        <button v-if="original" type="button" @click="original = undefined">
          <Copy />{{ t('Duplicate', 'Duplizieren') }}
        </button>
        <button
          v-if="original"
          type="button"
          class="danger"
          @click="emit('change', original, 'delete')"
        >
          <Trash2 />{{ t('Delete', 'Löschen') }}
        </button>
      </div>
      <button v-if="original" type="button" @click="showHistory">
        {{ t('Show history', 'Verlauf') }}
      </button>
      <button
        type="button"
        v-for="v in versions"
        :key="v.rev"
        @click="emit('change', original!, 'restore', v.rev)"
      >
        {{ t('Restore', 'Wiederherstellen') }}
        {{ new Date(v.at).toLocaleString() }}
      </button>
    </fieldset>
  </form>
  <p v-if="error" role="alert">{{ error }}</p>
</template>
