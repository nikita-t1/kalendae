<script setup lang="ts">
import AdminDashboard from '~/features/admin/AdminDashboard.vue'
import AgendaList from '~/features/events/AgendaList.vue'
import EventEditor from '~/features/events/EventEditor.vue'
import CalendarEditor from '~/features/calendars/CalendarEditor.vue'
import CalendarSidebar from '~/features/calendars/CalendarSidebar.vue'
import CalendarSplit from '~/features/calendars/CalendarSplit.vue'
import SignInForm from '~/features/account/SignInForm.vue'
import SettingsView from '~/features/settings/SettingsView.vue'
import CalendarToolbar from '~/features/calendars/CalendarToolbar.vue'
import { Plus } from 'lucide-vue-next'
import { client, newId, start, sync, enqueue } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state, expired } = useRepositoryState()

import { sections, type Section } from '~/navigation'
import { type Entry, type Calendar } from '~~/shared/calendar'
import { DateTime as D } from 'luxon'
import './style.css'
const settings = providePreferences()
const { prefs, t } = settings
const { writable, cal } = useCalendars()
const { run, error } = useAction()
const eventToEdit = shallowRef<Entry>()
const calendarToEdit = shallowRef<Calendar>()

const now = () => D.now().setZone(prefs.zone)
const selected = shallowRef<D>(now().startOf('day')),
  day = computed(() => selected.value.setLocale(t('msgEnGB')))
const router = useRouter()
const route = useRoute()
const view = computed(
  () => sections.find((key) => route.path === '/' + key) ?? 'calendar',
)
watchEffect(() => {
  if (route.path === '/admin' && state.value && !state.value.user.admin)
    void router.replace('/calendar')
})
const labels = computed(() => ({
  calendar: t('msgCalendar'),
  agenda: t('msgAgenda'),
  trash: t('msgTrash'),
  settings: t('msgSettings'),
  admin: t('msgAdmin'),
}))
useHead(() => ({
  title: state.value ? labels.value[view.value] + ' · kalendae' : 'kalendae',
}))
const collapsed = ref(false),
  drawer = ref(false),
  week = ref(false),
  query = ref('')
const dialog = ref<{ showModal: () => void; close: () => void }>(),
  modal = ref(''),
  ready = ref(false),
  setup = ref(false),
  toolbar = ref<InstanceType<typeof CalendarToolbar>>()

const { active, deleted, days, agenda, instances, eventsOn, time } = useAgenda(
  day,
  week,
  query,
  view,
  prefs,
)
useBrowserAlerts(active, settings)
const modalOpen = (s: string) => {
  error.value = ''
  modal.value = s
  drawer.value = false
  nextTick(() => dialog.value?.showModal())
}
const close = () => {
  dialog.value?.close()
  modal.value = ''
  error.value = ''
}
function today() {
  selected.value = now().startOf('day')
  goto('calendar')
}
const goto = (section: Section) => {
  const path = '/' + section
  if (route.path !== path) void router.push(path)
  drawer.value = false
  query.value = ''
}
watch(
  () => route.path,
  () => {
    drawer.value = false
    query.value = ''
    close()
  },
)
const shift = (n: number, month = false) => {
  selected.value =
    month && !week.value
      ? day.value.plus({ months: n })
      : day.value.plus({ days: n * (month ? 7 : 1) })
}
function edit(entry?: Entry) {
  const x = state.value?.events.find((e) => e.id === entry?.id)
  if (!x && !writable.value.length) return manage()
  eventToEdit.value = x
  modalOpen('event')
}
function manage(calendar?: Calendar) {
  calendarToEdit.value = calendar
  modalOpen('calendar')
}
function change(row: Entry, kind: 'delete' | 'restore', version?: string) {
  run(async () => {
    await enqueue([
      {
        id: row.id,
        calendarId: row.calendarId,
        opId: newId(),
        kind,
        version,
      },
    ])
    close()
  })
}
function keypress(e: KeyboardEvent) {
  if (!state.value || modal.value) return
  if (view.value === 'settings' || view.value === 'admin') {
    if (e.key === 'Escape') goto('calendar')
    return
  }
  if ((e.metaKey || e.ctrlKey) && e.key === 'k') {
    e.preventDefault()
    toolbar.value?.focusSearch()
    return
  }
  if ((e.target as HTMLElement)?.matches('input,textarea,select')) return
  if (e.key === 'n') edit()
  if (e.key === 'ArrowLeft') shift(-1)
  if (e.key === 'ArrowRight') shift(1)
  if (e.key === 'Escape') drawer.value = false
}
const panel = useAccountPreferences(settings, selected)
// A reset server can reject the session from a previous IndexedDB snapshot.
async function checkSetup() {
  try {
    setup.value = (await client.setupStatus()).required
  } catch {
    error.value = t('msgServerUnavailable')
  }
}
watch(expired, (signedOut) => {
  if (signedOut) void checkSetup()
})
onMounted(async () => {
  window.addEventListener('keydown', keypress)
  await start()
  if (!state.value) await checkSetup()
  ready.value = true
})
onUnmounted(() => window.removeEventListener('keydown', keypress))

function dismissInbox() {
  return run(async () => {
    const latest = state.value?.inbox[0]
    if (latest) await client.dismiss({ rev: latest.rev })
    await sync()
    close()
  })
}
</script>

<template>
  <main v-if="!ready" class="welcome">kalendae</main>
  <SignInForm
    v-else-if="!state || expired"
    v-model="setup"
    :server-error="error"
  />
  <div
    v-else
    class="shell grid h-dvh grid-cols-[clamp(202px,15.5vw,252px)_minmax(0,1fr)] tablet:grid-cols-[181px_minmax(0,1fr)] narrow:block narrow:bg-(--brand)"
    :class="{ collapsed, drawer }"
  >
    <div
      v-if="drawer"
      class="shade narrow:fixed narrow:inset-0 narrow:z-4 narrow:bg-black/40"
      @click="drawer = false"
    ></div>
    <CalendarSidebar
      v-model="collapsed"
      :view="view"
      :labels="labels"
      @create="edit()"
      @manage="manage"
      @navigate="goto"
      @inbox="modalOpen('inbox')"
    />
    <AdminDashboard
      v-if="view === 'admin' && state.user.admin"
      @back="goto('calendar')"
    />
    <SettingsView
      v-else-if="view === 'settings'"
      v-model="panel"
      :labels="labels"
      @back="goto('calendar')"
    />
    <section
      v-else
      class="workspace flex min-h-0 min-w-0 flex-col px-[14px] pb-[14px] tablet:px-[10px] tablet:pb-[12px] narrow:h-full narrow:p-0"
    >
      <CalendarToolbar
        ref="toolbar"
        v-model:query="query"
        v-model:week="week"
        :day="day"
        :view="view"
        @menu="drawer = true"
        @shift="shift"
        @today="today"
        @navigate="goto"
      />
      <AgendaList
        v-if="view === 'trash' || agenda"
        v-model:query="query"
        :trash="view === 'trash'"
        :deleted="deleted"
        :instances="instances"
        :time="time"
        @restore="change($event, 'restore')"
        @edit="edit"
      />
      <CalendarSplit
        v-else
        v-model:selected="selected"
        v-model:week="week"
        :day="day"
        :days="days"
        :events-on="eventsOn"
        :time="time"
        @edit="edit"
        @shift="shift"
      />
      <button
        class="fab fixed right-[22px] bottom-[24px] size-[56px] rounded-[16px] bg-(--accent) text-[#171a2c] shadow-[0_4px_12px_#1113] [&_svg]:size-[28px] phone hidden narrow:flex"
        @click="edit()"
        :aria-label="t('msgNewEvent')"
      >
        <Plus />
      </button>
    </section>
    <AppDialog ref="dialog" @dismiss="close">
      <EventEditor
        v-if="modal === 'event'"
        :entry="eventToEdit"
        :day="day"
        @close="close"
        @change="change"
      />
      <CalendarEditor
        v-if="modal === 'calendar'"
        :calendar="calendarToEdit"
        @close="close"
      />
      <template v-if="modal === 'inbox'">
        <h2>{{ t('msgSharedCalendars') }}</h2>
        <p v-for="note in state.inbox" :key="note.rev">
          {{ cal(note.cal)?.name }} ·
          {{ note.removed ? t('msgDeleted') : t('msgUpdated') }}
          · {{ new Date(note.at).toLocaleString() }}
        </p>
        <button class="primary" @click="dismissInbox">
          {{ t('msgMarkAsRead') }}
        </button>
      </template>
      <FormNotice :error="error" />
    </AppDialog>
  </div>
</template>
