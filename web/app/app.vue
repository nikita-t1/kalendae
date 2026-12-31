<script setup lang="ts">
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
} from 'lucide-vue-next';
import { client, newId, start, sync, state, expired, enqueue } from '~/repository';
import { sections, type Section } from '~/navigation';
import { type Entry, type Calendar } from '~~/shared/calendar';
import { DateTime as D } from 'luxon';
import './style.css';
const settings = providePreferences();
const {
  prefs,
  t,
  weather: { choosePlace },
} = settings;
const { writable, cal } = useCalendars();
const { run, error } = useAction();
const eventToEdit = shallowRef<Entry>();
const calendarToEdit = shallowRef<Calendar>();
const panel = ref('appearance');
const now = () => D.now().setZone(prefs.zone);
const selected = shallowRef<D>(now().startOf('day')),
  day = computed(() => selected.value.setLocale(t('en-GB', 'de-DE')));
const router = useRouter();
const route = useRoute();
const view = computed(
  () => sections.find((key) => route.path === '/' + key) ?? 'calendar',
);
const labels = computed(() => ({
  calendar: t('Calendar', 'Kalender'),
  agenda: t('Agenda', 'Terminliste'),
  trash: t('Trash', 'Papierkorb'),
  settings: t('Settings', 'Einstellungen'),
}));
useHead(() => ({
  title: state.value ? labels.value[view.value] + ' · kalendae' : 'kalendae',
}));
const collapsed = ref(false),
  drawer = ref(false),
  week = ref(false),
  query = ref('');
const dialog = ref<HTMLDialogElement>(),
  modal = ref(''),
  ready = ref(false),
  setup = ref(false),
  search = ref<HTMLInputElement>();

const { active, deleted, days, agenda, instances, eventsOn, time } = useAgenda(
  day,
  week,
  query,
  view,
  prefs,
);
useBrowserAlerts(active, settings);
const modalOpen = (s: string) => {
  error.value = '';
  modal.value = s;
  drawer.value = false;
  nextTick(() => dialog.value?.showModal());
};
const close = () => {
  dialog.value?.close();
  modal.value = '';
  error.value = '';
};
const goto = (section: Section) => {
  const path = '/' + section;
  if (route.path !== path) void router.push(path);
  drawer.value = false;
  query.value = '';
};
watch(
  () => route.path,
  () => {
    drawer.value = false;
    query.value = '';
    close();
  },
);
const shift = (n: number, month = false) => {
  selected.value =
    month && !week.value
      ? day.value.plus({ months: n })
      : day.value.plus({ days: n * (month ? 7 : 1) });
};
function edit(entry?: Entry) {
  const x = state.value?.events.find((e) => e.id === entry?.id);
  if (!x && !writable.value.length) return manage();
  eventToEdit.value = x;
  modalOpen('event');
}
function manage(calendar?: Calendar) {
  calendarToEdit.value = calendar;
  modalOpen('calendar');
}
function change(row: Entry, kind: string, version?: string) {
  run(async () => {
    await enqueue([
      {
        id: row.id,
        calendarId: row.calendarId,
        opId: newId(),
        kind,
        version,
      },
    ]);
    close();
  });
}
function keypress(e: KeyboardEvent) {
  if (!state.value || modal.value) return;
  if (view.value === 'settings') {
    if (e.key === 'Escape') goto('calendar');
    return;
  }
  if ((e.metaKey || e.ctrlKey) && e.key === 'k') {
    e.preventDefault();
    search.value?.focus();
    return;
  }
  if ((e.target as HTMLElement)?.matches('input,textarea,select')) return;
  if (e.key === 'n') edit();
  if (e.key === 'ArrowLeft') shift(-1);
  if (e.key === 'ArrowRight') shift(1);
  if (e.key === 'Escape') drawer.value = false;
}
watch(
  () => state.value?.user.id,
  (uid) => {
    panel.value = 'appearance';
    choosePlace(null);
    prefs.weekNumbers = false;
    if (uid) {
      Object.assign(
        prefs,
        JSON.parse(localStorage.getItem('prefs-' + uid) || '{}'),
      );
      if (!sections.some((key) => route.path === '/' + key)) {
        const path = route.path.replace(/\/$/, '');
        const home = prefs.home === 'agenda' ? '/agenda' : '/calendar';
        void router.replace(
          sections.some((key) => path === '/' + key) ? path : home,
        );
      }
    }
  },
);
watch(
  prefs,
  () => {
    if (state.value)
      localStorage.setItem(
        'prefs-' + state.value.user.id,
        JSON.stringify(prefs),
      );
    document.documentElement.dataset.theme = prefs.theme;
    document.documentElement.lang = prefs.lang;
    selected.value = selected.value.setZone(prefs.zone, {
      keepLocalTime: true,
    });
  },
  { immediate: true },
);
// A reset server can reject the session from a previous IndexedDB snapshot.
async function checkSetup() {
  try {
    setup.value = (await client.setupStatus()).required;
  } catch {
    error.value = t('Server unavailable', 'Server nicht erreichbar');
  }
}
watch(expired, (signedOut) => {
  if (signedOut) void checkSetup();
});
onMounted(async () => {
  window.addEventListener('keydown', keypress);
  await start();
  if (!state.value) await checkSetup();
  ready.value = true;
});
onUnmounted(() => window.removeEventListener('keydown', keypress));

function dismissInbox() {
  return run(async () => {
    const latest = state.value?.inbox[0];
    if (latest) await client.dismiss({ rev: latest.rev });
    await sync();
    close();
  });
}
</script>

<template>
  <main v-if="!ready" class="welcome">kalendae</main>
  <SignInForm
    v-else-if="!state || expired"
    v-model="setup"
    :server-error="error"
  />
  <div v-else class="shell" :class="{ collapsed, drawer }">
    <div v-if="drawer" class="shade" @click="drawer = false"></div>
    <CalendarSidebar
      v-model="collapsed"
      :view="view"
      :labels="labels"
      @create="edit()"
      @manage="manage"
      @navigate="goto"
      @inbox="modalOpen('inbox')"
    />
    <SettingsView
      v-if="view === 'settings'"
      v-model="panel"
      :labels="labels"
      @back="goto('calendar')"
    />
    <section v-else class="workspace">
      <header>
        <button class="phone" @click="drawer = true" aria-label="Menu">
          <Menu />
        </button>
        <button
          class="nav"
          aria-label="Previous month"
          @click="shift(-1, true)"
        >
          <ChevronLeft />
        </button>
        <h1>{{ day.toFormat('LLLL yyyy') }}</h1>
        <button class="nav" aria-label="Next month" @click="shift(1, true)">
          <ChevronRight />
        </button>
        <button
          class="today"
          @click="
            selected = now().startOf('day');
            goto('calendar');
          "
          aria-label="Today"
        >
          <span>{{ t('Today', 'Heute') }}</span
          ><CalendarCheck class="phone" />
        </button>
        <div class="search">
          <Search /><input
            ref="search"
            v-model="query"
            :placeholder="t('Search events', 'Termine suchen')"
          /><button v-if="query" @click="query = ''"><X /></button
          ><kbd v-else>⌘ K</kbd>
        </div>
        <button @click="week = !week" class="desktop">
          <Settings2 />{{ week ? t('Month', 'Monat') : t('Week', 'Woche') }}
        </button>
        <button
          class="phone"
          @click="goto(view === 'agenda' ? 'calendar' : 'agenda')"
          aria-label="Agenda"
        >
          <CalendarRange />
        </button>
      </header>
      <div v-if="view === 'trash' || agenda" class="listing">
        <h2>
          {{
            view === 'trash'
              ? t('Trash · 30 days', 'Papierkorb · 30 Tage')
              : t('Agenda · next 12 months', 'Terminliste · nächste 12 Monate')
          }}
        </h2>
        <input
          v-model="query"
          class="phone"
          type="search"
          :placeholder="t('Search events', 'Termine suchen')"
        />
        <template v-if="view === 'trash'"
          ><div class="row" v-for="e in deleted" :key="e.id">
            <strong>{{ e.title }}</strong> {{ e.start.slice(0, 10)
            }}<button
              v-if="cal(e.calendarId).role !== 'viewer'"
              @click="change(e, 'restore')"
            >
              {{ t('Restore', 'Wiederherstellen') }}
            </button>
          </div>
          <p v-if="!deleted.length">
            {{ t('Trash is empty', 'Papierkorb ist leer') }}
          </p></template
        >
        <template v-else
          ><button v-for="o in instances" :key="o.id + o.a" @click="edit(o)">
            {{ o.a.toFormat('dd LLL yyyy') }} ·
            {{ o.day ? t('All day', 'Ganztägig') : time(o.a) }}
            <strong>{{ o.title }}</strong
            ><CloudUpload v-if="o.pending" />
            <EventArt :title="o.title" />
          </button>
          <p v-if="!instances.length">
            {{ t('No matching events', 'Keine Termine') }}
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
      <button class="fab phone" @click="edit()" aria-label="New event">
        <Plus />
      </button>
    </section>
    <dialog ref="dialog" @cancel="close">
      <button class="x" @click="close" aria-label="Close"><X /></button>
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
        <h2>{{ t('Shared calendars', 'Geteilte Kalender') }}</h2>
        <p v-for="note in state.inbox" :key="note.rev">
          {{ cal(note.cal)?.name }} ·
          {{
            note.removed
              ? t('Deleted', 'Gelöscht')
              : t('Updated', 'Aktualisiert')
          }}
          · {{ new Date(note.at).toLocaleString() }}
        </p>
        <button class="primary" @click="dismissInbox">
          {{ t('Mark as read', 'Als gelesen markieren') }}
        </button>
      </template>
      <p v-if="error" role="alert">{{ error }}</p>
    </dialog>
  </div>
</template>
