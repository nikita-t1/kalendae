<script setup lang="ts">
import AdminDashboard from '~/features/admin/AdminDashboard.vue'
import EventArt from '~/features/events/EventArt.vue'
import EventEditor from '~/features/events/EventEditor.vue'
import CalendarEditor from '~/features/calendars/CalendarEditor.vue'
import CalendarSidebar from '~/features/calendars/CalendarSidebar.vue'
import CalendarSplit from '~/features/calendars/CalendarSplit.vue'
import SignInForm from '~/features/account/SignInForm.vue'
import SettingsView from '~/features/settings/SettingsView.vue'
import {
  ChevronLeft,
  ChevronRight,
  CalendarCheck,
  CalendarRange,
  Plus,
  CloudUpload,
  Settings2,
  Search,
  Menu,
  X,
} from 'lucide-vue-next'
import { client, newId, start, sync, enqueue } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state, expired } = useRepositoryState()

import { sections, type Section } from '~/navigation'
import { type Entry, type Calendar } from '~~/shared/calendar'
import { DateTime as D } from 'luxon'
import './style.css'
const settings = providePreferences()
const {
  prefs,
  t,
  weather: { choosePlace },
} = settings
const { writable, cal } = useCalendars()
const { run, error } = useAction()
const eventToEdit = shallowRef<Entry>()
const calendarToEdit = shallowRef<Calendar>()
const panel = ref('appearance')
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
  search = ref<HTMLInputElement>()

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
    search.value?.focus()
    return
  }
  if ((e.target as HTMLElement)?.matches('input,textarea,select')) return
  if (e.key === 'n') edit()
  if (e.key === 'ArrowLeft') shift(-1)
  if (e.key === 'ArrowRight') shift(1)
  if (e.key === 'Escape') drawer.value = false
}
watch(
  () => state.value?.user.id,
  (uid) => {
    panel.value = 'appearance'
    choosePlace(null)
    prefs.weekNumbers = false
    if (uid) {
      Object.assign(
        prefs,
        JSON.parse(localStorage.getItem('prefs-' + uid) || '{}'),
      )
      if (!sections.some((key) => route.path === '/' + key)) {
        const path = route.path.replace(/\/$/, '')
        const home = prefs.home === 'agenda' ? '/agenda' : '/calendar'
        void router.replace(
          sections.some((key) => path === '/' + key) ? path : home,
        )
      }
    }
  },
)
watch(
  prefs,
  () => {
    if (state.value)
      localStorage.setItem(
        'prefs-' + state.value.user.id,
        JSON.stringify(prefs),
      )
    document.documentElement.dataset.theme = prefs.theme
    document.documentElement.lang = prefs.lang
    selected.value = selected.value.setZone(prefs.zone, {
      keepLocalTime: true,
    })
  },
  { immediate: true },
)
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
      <header
        class="flex shrink-0 items-center h-[clamp(56px,7vh,66px)] gap-[10px] tablet:gap-[7px] narrow:h-[62px] narrow:gap-[4px] narrow:px-[10px] narrow:py-[6px] narrow:text-white"
      >
        <button
          class="phone hidden narrow:flex"
          @click="drawer = true"
          :aria-label="t('ariaMenu')"
        >
          <Menu />
        </button>
        <button
          class="nav border border-solid border-(--line) bg-(--surface) p-[8px] text-(--focus) narrow:hidden"
          :aria-label="t('ariaPreviousMonth')"
          @click="shift(-1, true)"
        >
          <ChevronLeft />
        </button>
        <h1>{{ day.toFormat('LLLL yyyy') }}</h1>
        <button
          class="nav border border-solid border-(--line) bg-(--surface) p-[8px] text-(--focus) narrow:hidden"
          :aria-label="t('ariaNextMonth')"
          @click="shift(1, true)"
        >
          <ChevronRight />
        </button>
        <button
          class="today rounded-[20px] border border-solid border-(--line) bg-(--surface) px-[17px] py-[7px] text-(--focus) narrow:border-none narrow:bg-transparent narrow:p-[8px] narrow:text-white narrow:[&>span]:hidden"
          @click="today"
          :aria-label="t('msgToday')"
        >
          <span>{{ t('msgToday') }}</span><CalendarCheck
            class="phone hidden narrow:flex"
          />
        </button>
        <div
          class="search ml-auto flex w-[min(32%,390px)] items-center gap-[10px] rounded-(--radius-control) border border-solid border-[#919ab4] bg-(--surface) px-[10px] text-(--muted) narrow:hidden [&>input]:border-none [&>input]:bg-transparent [&>input]:pl-0 [&>button]:p-[2px]"
        >
          <Search /><input
            ref="search"
            v-model="query"
            :placeholder="t('msgSearchEvents')"
          /><button
            :aria-label="t('ariaClear')"
            v-if="query"
            @click="query = ''"
          >
            <X /></button
          ><kbd v-else>⌘ K</kbd>
        </div>
        <button @click="week = !week" class="desktop narrow:hidden">
          <Settings2 />{{ week ? t('msgMonth') : t('msgWeek') }}
        </button>
        <button
          class="phone hidden narrow:flex"
          @click="goto(view === 'agenda' ? 'calendar' : 'agenda')"
          :aria-label="t('msgAgenda')"
        >
          <CalendarRange />
        </button>
      </header>
      <div
        v-if="view === 'trash' || agenda"
        class="listing overflow-auto rounded-[16px] bg-(--surface) p-[22px] narrow:flex-1 narrow:touch-pan-y narrow:rounded-b-none narrow:px-[17px] narrow:pt-[18px] narrow:pb-[94px] [&>h2]:mb-[16px] [&>button]:w-full [&>button]:justify-start [&>button]:flex-wrap [&>button]:border-b [&>button]:border-solid [&>button]:border-(--line) [&>button]:p-(--space-lg) [&_.row_button]:text-(--focus)"
      >
        <h2>
          {{
            view === 'trash' ? t('msgTrash30Days') : t('msgAgendaNext12Months')
          }}
        </h2>
        <input
          v-model="query"
          class="phone hidden narrow:flex"
          type="search"
          :placeholder="t('msgSearchEvents')"
        />
        <template v-if="view === 'trash'"
          ><div
            class="row flex flex-wrap items-center justify-between gap-[10px]"
            v-for="e in deleted"
            :key="e.id"
          >
            <strong>{{ e.title }}</strong> {{ e.start.slice(0, 10)
            }}<button
              v-if="cal(e.calendarId).role !== 'viewer'"
              @click="change(e, 'restore')"
            >
              {{ t('msgRestore') }}
            </button>
          </div>
          <p v-if="!deleted.length">
            {{ t('msgTrashIsEmpty') }}
          </p></template
        >
        <template v-else
          ><button v-for="o in instances" :key="o.id + o.a" @click="edit(o)">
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
