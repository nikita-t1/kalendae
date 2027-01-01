<script setup lang="ts">
import EventArt from '~/features/events/EventArt.vue'
import RuleBuilder from '~/features/events/RuleBuilder.vue'
import ReminderList from '~/features/events/ReminderList.vue'
import { Trash2, Copy } from 'lucide-vue-next'
import { overlaps } from '~~/shared/overlaps'
import { client, sync, newId, enqueue } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state, pending } = useRepositoryState()

import { fields, editEvent, type Entry } from '~~/shared/calendar'
import { DateTime as D } from 'luxon'
const { prefs, t } = usePreferences()
const { cal, writable, calendarList } = useCalendars()
const { busy, error, run } = useAction()
const props = defineProps<{ entry?: Entry; day: D }>()
const emit = defineEmits<{
  close: []
  change: [entry: Entry, kind: 'delete' | 'restore', version?: string]
}>()
const future = ref(false)
const boundary = ref(props.day.toISODate()!)
const allDay = ref(props.entry?.start.length === 10)
const original = shallowRef(props.entry)
const versions = ref<{ rev: string; at: string }[]>([])

const repeatRules = computed<Record<string, string>>(() => ({
  '': t('msgDoesNotRepeat'),
  'FREQ=DAILY': t('msgDaily'),
  'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR': t('msgEveryWeekday'),
  'FREQ=WEEKLY': t('msgWeekly'),
  'FREQ=WEEKLY;INTERVAL=2': t('msgEveryTwoWeeks'),
  'FREQ=MONTHLY': t('msgMonthly'),
  'FREQ=YEARLY': t('msgYearly'),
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
    const preview = editEvent(x?.uid || uid + '@kalendae', changes, x?.ics)
    const patch = Object.fromEntries(
      Object.entries(changes).filter(
        ([k, v]) =>
          !x || JSON.stringify(x[k as keyof Entry]) !== JSON.stringify(v),
      ),
    )
    if (
      !x ||
      future.value ||
      ['start', 'end', 'zone', 'rule'].some((key) => key in patch)
    ) {
      const matches = overlaps(
        {
          ...preview,
          ...preview.data,
          id: uid,
          calendarId: d.calendarId,
          rev: x?.rev ?? '0',
        },
        state.value?.events ?? [],
        future.value
          ? boundary.value
          : x
            ? props.day.toISODate()!
            : changes.start.slice(0, 10),
      )
      if (matches.length) {
        const message = [
          t('overlapTitle') + ' · ' + matches.length,
          ...matches
            .slice(0, 5)
            .map(
              (m) =>
                m.at.setLocale(prefs.lang).toLocaleString(D.DATETIME_SHORT) +
                ' · ' +
                m.title,
            ),
          changes.rule ? t('overlapYear') : '',
          t('saveAnyway'),
        ].join('\n')
        if (!window.confirm(message)) return
      }
    }
    if (x && (future.value || x.calendarId !== d.calendarId)) {
      if (pending.value) throw new LocalizedError(t('msgSyncFirst'))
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
      {{ original ? t('msgEvent') : t('msgNewEvent') }}
    </h2>
    <EventArt :title="draft.title" banner />
    <fieldset
      :disabled="!!original && cal(original.calendarId).role === 'viewer'"
    >
      <TextField
        :label="t('msgTitle')"
        required
        v-model="draft.title"
        autofocus
        maxlength="500"
      />
      <SelectField
        :label="t('msgCalendar')"
        v-model="draft.calendarId"
        :disabled="future"
      >
        <option
          :key="c.id"
          v-for="c in original && cal(original.calendarId).role === 'viewer'
            ? calendarList
            : writable"
          :value="c.id"
        >
          {{ c.name }}
        </option>
      </SelectField>
      <label
        class="line flex cursor-pointer items-center gap-[10px] min-h-[32px]"
        ><input type="checkbox" v-model="allDay" @change="toggleDay" />{{
          t('msgAllDay')
        }}</label
      >
      <div class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1">
        <label
          >{{ t('msgStart')
          }}<input
            required
            v-model="draft.start"
            :type="allDay ? 'date' : 'datetime-local'" /></label
        ><label
          >{{ allDay ? t('msgEndExclusive') : t('msgEnd')
          }}<input
            required
            v-model="draft.end"
            :type="allDay ? 'date' : 'datetime-local'"
        /></label>
      </div>
      <SelectField :label="t('msgRepeat')" v-model="repeat">
        <option v-for="(label, rule) in repeatRules" :key="rule" :value="rule">
          {{ label }}
        </option>
        <option value="custom">
          {{ t('msgCustomRule') }}
        </option>
      </SelectField>
      <RuleBuilder v-if="customRule" v-model="draft.rule" />
      <label v-if="customRule"
        >{{ t('msgICalendarRule')
        }}<input
          v-model="draft.rule"
          required
          placeholder="FREQ=WEEKLY;COUNT=4"
      /></label>
      <template
        v-if="original?.rule && original.calendarId === draft.calendarId"
      >
        <label
          class="line flex cursor-pointer items-center gap-[10px] min-h-[32px]"
          ><input type="checkbox" v-model="future" />{{
            t('msgThisAndFutureOccurrences')
          }}</label
        >
        <label v-if="future"
          >{{ t('msgFromALaterOccurrenceSeriesDatesAbove')
          }}<input type="date" required v-model="boundary"
        /></label>
      </template>
      <small v-if="original?.rule && !future">{{
        t('msgChangesApplyToTheEntireSeries')
      }}</small>
      <ReminderList :lang="prefs.lang" v-model="draft.reminders" />
      <TextField :label="t('msgLocation')" v-model="draft.location" />
      <label
        >{{ t('msgNotes') }}<textarea v-model="draft.notes"></textarea>
      </label>
      <label>URL<input type="url" v-model="draft.url" /></label>
      <div class="row flex flex-wrap items-center justify-between gap-[10px]">
        <ActionButton primary :disabled="busy">
          {{ t('msgSave') }}
        </ActionButton>
        <ActionButton
          v-if="original"
          type="button"
          @click="original = undefined"
        >
          <Copy />{{ t('msgDuplicate') }}
        </ActionButton>
        <ActionButton
          v-if="original"
          type="button"
          class="danger"
          @click="emit('change', original, 'delete')"
        >
          <Trash2 />{{ t('msgDelete') }}
        </ActionButton>
      </div>
      <ActionButton v-if="original" type="button" @click="showHistory">
        {{ t('msgShowHistory') }}
      </ActionButton>
      <ActionButton
        type="button"
        v-for="v in versions"
        :key="v.rev"
        @click="emit('change', original!, 'restore', v.rev)"
      >
        {{ t('msgRestore') }}
        {{ new Date(v.at).toLocaleString() }}
      </ActionButton>
    </fieldset>
  </form>
  <FormNotice :error="error" />
</template>
