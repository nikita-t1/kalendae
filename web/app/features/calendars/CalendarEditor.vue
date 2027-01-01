<script setup lang="ts">
import ImportPreview from './ImportPreview.vue'
import { client, newId, sync, enqueue } from '~/repository'
import { splitCalendar, type Calendar } from '~~/shared/calendar'
const { prefs, t } = usePreferences()
const { cal } = useCalendars()
const { busy, error, run } = useAction()
const props = defineProps<{ calendar?: Calendar }>()
const emit = defineEmits<{ close: [] }>()
const close = () => emit('close')
const { accessList, refreshAccess } = useAccess()
const secret = ref('')
const confirm = window.confirm.bind(window)
const subscription = reactive({
  type: 'holidays' as 'holidays' | 'ics',
  country: 'DE',
  region: '',
  url: '',
  name: '',
})
const sharing = reactive({
    name: '',
    role: 'viewer' as 'viewer' | 'editor' | 'remove',
  }),
  calForm = reactive({ id: '', color: '#4398EE', name: '' })
const imported = ref<ReturnType<typeof splitCalendar>>([])
function importFile(e: Event) {
  run(async () => {
    const f = (e.target as HTMLInputElement).files?.[0]
    if (!f) return
    imported.value = []
    imported.value = splitCalendar(await f.text())
    if (!imported.value.length) throw new LocalizedError(t('importEmpty'))
  })
}
function importEvents(selected: ReturnType<typeof splitCalendar>) {
  run(async () => {
    await enqueue(
      selected.map((item) => ({
        opId: newId(),
        id: newId(),
        calendarId: calForm.id,
        kind: 'create',
        ics: item.ics,
      })),
    )
    imported.value = []
    close()
  })
}

const c = props.calendar
if (c) {
  Object.assign(calForm, { id: c.id, name: c.name, color: c.color })
  // Retrieving members must not swallow a file selection while the request runs.
  onMounted(async () => {
    try {
      await refreshAccess()
    } catch (cause) {
      if (!error.value && cause instanceof Error)
        error.value = t('msgServerUnavailable')
    }
  })
}

function saveCalendar() {
  return run(async () => {
    await client.saveCalendar(calForm)
    await sync()
    close()
  })
}

function subscribe() {
  return run(async () => {
    await client.subscribe({ ...subscription, lang: prefs.lang })
    subscription.url = ''
    await sync()
    close()
  })
}

function refreshSubscription() {
  return run(async () => {
    await client.refresh({ id: calForm.id })
    await sync()
  })
}

function unsubscribe() {
  return run(async () => {
    if (!confirm(t('msgRemoveSubscription'))) return
    await client.unsubscribe({ id: calForm.id })
    await sync()
    close()
  })
}

function share() {
  return run(async () => {
    await client.share({ ...sharing, calendarId: calForm.id })
    await refreshAccess()
  })
}

function createLink() {
  return run(async () => {
    const feed = await client.createFeed({ calendarId: calForm.id })
    secret.value = feed.url
  })
}
</script>

<template>
  <h2>{{ t('msgCalendar') }}</h2>
  <form
    v-if="!calForm.id || cal(calForm.id)?.role === 'owner'"
    @submit.prevent="saveCalendar"
  >
    <label>Name<input v-model="calForm.name" required /></label>
    <TextField :label="t('msgColor')" type="color" v-model="calForm.color" />
    <ActionButton primary>{{ t('msgSave') }}</ActionButton>
  </form>
  <details v-if="!calForm.id">
    <summary>
      {{ t('msgPublicHolidaysSubscriptions') }}
    </summary>
    <form @submit.prevent="subscribe">
      <select v-model="subscription.type">
        <option value="holidays">
          {{ t('msgPublicHolidays') }}
        </option>
        <option value="ics">WebCal / ICS</option>
      </select>
      <input v-model="subscription.name" placeholder="Name" required />
      <template v-if="subscription.type === 'holidays'">
        <TextField
          :label="t('msgCountryCode')"
          v-model="subscription.country"
          required
          maxlength="2"
        />
        <label
          >{{ t('msgRegionCodeOptional')
          }}<input
            v-model="subscription.region"
            placeholder="BE, BY, NW…"
            list="regions"
        /></label>
        <datalist id="regions">
          <option
            :key="r"
            v-for="r in 'BB BE BW BY HB HE HH MV NI NW RP SH SL SN ST TH'.split(
              ' ',
            )"
            :value="r"
          />
        </datalist>
        <small>date-holidays · CC BY-SA 4.0</small>
      </template>
      <input
        v-else
        v-model="subscription.url"
        type="url"
        required
        placeholder="https://…/calendar.ics"
      />
      <ActionButton primary>{{ t('msgSubscribe') }}</ActionButton>
    </form>
  </details>
  <template v-if="calForm.id">
    <template v-if="cal(calForm.id)?.source">
      <p>
        {{ cal(calForm.id)?.failed ? t('msgRefreshFailed') : t('msgReadOnly') }}
      </p>
      <ActionButton @click="refreshSubscription">
        {{ t('msgRefresh') }}
      </ActionButton>
      <ActionButton @click="unsubscribe">
        {{ t('msgUnsubscribe') }}
      </ActionButton></template
    >
    <a :href="client.exportCalendarUrl(calForm.id)">{{ t('exportFile') }}</a>
    <label v-if="cal(calForm.id)?.role !== 'viewer'"
      >{{ t('importTitle')
      }}<input type="file" :disabled="busy" accept=".ics" @change="importFile"
    /></label>
    <ImportPreview
      v-if="imported.length"
      :calendar="calForm.id"
      :items="imported"
      :busy="busy"
      @confirm="importEvents"
    />
    <template v-if="cal(calForm.id)?.role === 'owner'">
      <h3>{{ t('msgShareWithAUser') }}</h3>
      <form @submit.prevent="share">
        <input
          v-model="sharing.name"
          required
          :placeholder="t('msgUsername')"
        />
        <select v-model="sharing.role">
          <option value="viewer">{{ t('msgViewer') }}</option>
          <option value="editor">{{ t('msgEditor') }}</option>
          <option value="remove">{{ t('msgRemove') }}</option>
        </select>
        <ActionButton primary>{{ t('msgApply') }}</ActionButton>
      </form>
      <p
        :key="m.name"
        v-for="m in accessList.members.filter((x) => x.cal === calForm.id)"
      >
        {{ m.name }} · {{ m.role }}
      </p>
      <h3>WebCal</h3>
      <ActionButton @click="createLink">
        {{ t('msgCreatePrivateSubscriptionLink') }}
      </ActionButton>
    </template></template
  >
  <FormNotice :message="secret" />
  <FormNotice :error="error" />
</template>
