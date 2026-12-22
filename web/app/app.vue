<script setup lang="ts">
import { useWeather, type Place } from './weather';
import ReminderList from './ReminderList.vue';
import { DateTime as D } from 'luxon';
import {
  Download,
  Info,
  CloudSun,
  CalendarDays,
  Bell,
  Plus,
  ChevronLeft,
  ChevronRight,
  Clock,
  CalendarCheck,
  PanelLeft,
  Trash2,
  Settings2,
  Settings,
  Palette,
  CalendarPlus,
  ShieldCheck,
  UserRound,
  Users,
  Search,
  Menu,
  CloudCheck,
  CloudOff,
  CloudUpload,
  MapPin,
  Repeat2,
  X,
  RefreshCw,
  CalendarRange,
  Check,
  ArrowLeft,
  Copy,
  LogOut,
} from 'lucide-vue-next';
import {
  api,
  newId,
  login,
  start,
  sync,
  state,
  pending,
  problem,
  syncing,
  expired,
  enqueue,
  logout,
  type Op,
} from './repository';
import {
  fields,
  editEvent,
  occurrences,
  splitCalendar,
  type Entry,
  type Calendar,
} from '../shared/calendar';
import './style.css';

const confirm = window.confirm.bind(window);
const subscription = reactive({
  type: 'holidays',
  country: 'DE',
  region: '',
  url: '',
  name: '',
});
const prefs = reactive({
  lang: navigator.language.startsWith('de') ? 'de' : 'en',
  theme: 'system',
  sun: false,
  ampm: false,
  zone: 'local',
  minutes: 60,
  hour: 9,
  defaultCalendar: '',
  defaultReminders: [] as number[],
  home: 'calendar',
  chipCount: 3,
  showLocation: true,
  weekNumbers: false,
  place: null as Place | null,
  weekends: false,
  hidden: [] as string[],
  alerts: false,
});
const t = (en: string, de: string) => (prefs.lang === 'de' ? de : en);
const {
  city,
  places,
  days: forecast,
  searching,
  searchStatus,
  unavailable,
  searchCity,
  choosePlace,
} = useWeather(prefs);
const panel = ref('appearance');
const panels = computed(() => [
  { id: 'profile', icon: UserRound, label: t('Profile', 'Profil') },
  {
    id: 'appearance',
    icon: Palette,
    label: t('Appearance & region', 'Darstellung und Region'),
  },
  {
    id: 'calendar',
    icon: CalendarDays,
    label: t('Calendar view', 'Kalenderansicht'),
  },
  { id: 'events', icon: CalendarPlus, label: t('New events', 'Neue Termine') },
  { id: 'weather', icon: CloudSun, label: t('Weather', 'Wetter') },
  {
    id: 'export',
    icon: Download,
    label: t('Export calendars', 'Kalender exportieren'),
  },
  {
    id: 'access',
    icon: ShieldCheck,
    label: t('Notifications & access', 'Hinweise und Zugriff'),
  },
  ...(state.value?.user.admin
    ? [{ id: 'household', icon: Users, label: t('Household', 'Haushalt') }]
    : []),
  { id: 'info', icon: Info, label: 'Info' },
]);
const server = location.origin;
const { builtAt: buildDate, revision } = useRuntimeConfig().public;
const now = () => D.now().setZone(prefs.zone);
const selected = shallowRef<D>(now().startOf('day')),
  day = computed(() => selected.value.setLocale(t('en-GB', 'de-DE')));
const router = useRouter();
const route = useRoute();
const sections = ['calendar', 'agenda', 'trash', 'settings'] as const;
type Section = (typeof sections)[number];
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
  error = ref(''),
  busy = ref(false),
  ready = ref(false),
  setup = ref(false),
  search = ref<HTMLInputElement>();
const credentials = reactive({ name: '', password: '', setupToken: '' });
const accessList = ref<any>({ members: [], feeds: [], sessions: [] }),
  secret = ref(''),
  newUser = reactive({ name: '', password: '' });
watch(panel, () => {
  secret.value = '';
  error.value = '';
});
const sharing = reactive({ name: '', role: 'viewer' }),
  calForm = reactive({ id: '', color: '#4398EE', name: '' });
const calendarList = computed(() => state.value?.calendars || []);
const writable = computed(() =>
  calendarList.value.filter((c) => c.role !== 'viewer'),
);
const cal = (id: string) => calendarList.value.find((c) => c.id === id)!;
const draft = ref<any>({}),
  allDay = ref(false),
  customRule = ref(false),
  original = ref<Entry>(),
  versions = ref<any[]>([]);
const repeatRules = computed<Record<string, string>>(() => ({
  '': t('Does not repeat', 'Keine Wiederholung'),
  'FREQ=DAILY': t('Daily', 'Täglich'),
  'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR': t('Every weekday', 'Montag bis Freitag'),
  'FREQ=WEEKLY': t('Weekly', 'Wöchentlich'),
  'FREQ=WEEKLY;INTERVAL=2': t('Every two weeks', 'Alle zwei Wochen'),
  'FREQ=MONTHLY': t('Monthly', 'Monatlich'),
  'FREQ=YEARLY': t('Yearly', 'Jährlich'),
}));
const repeat = computed({
  get: () => (customRule.value ? 'custom' : draft.value.rule),
  set: (v: string) => {
    customRule.value = v === 'custom';
    draft.value.rule = customRule.value ? '' : v;
  },
});
const active = computed(
  () =>
    state.value?.events.filter(
      (x) => !x.deleted && !prefs.hidden.includes(x.calendarId),
    ) || [],
);
const matches = (x: Entry) =>
  [x.title, x.location, x.notes]
    .join(' ')
    .toLowerCase()
    .includes(query.value.toLowerCase());
const filtered = computed(() => active.value.filter(matches));
const deleted = computed(
  () => state.value?.events.filter((x) => x.deleted && matches(x)) || [],
);
const first = (d: D) =>
  d.minus({ days: prefs.sun ? d.weekday % 7 : d.weekday - 1 });
const days = computed(() => {
  const f = first(week.value ? day.value : day.value.startOf('month'));
  const end = week.value
    ? f.plus({ days: 7 })
    : first(day.value.endOf('month').startOf('day')).plus({ days: 7 });
  return Array.from({ length: Math.round(end.diff(f, 'days').days) }, (_, i) =>
    f.plus({ days: i }),
  );
});
const agenda = computed(() => view.value === 'agenda' || !!query.value);
const instances = computed(() => {
  const a = agenda.value ? day.value : days.value[0]!,
    b = agenda.value
      ? a.plus({ years: 1 })
      : days.value.at(-1)!.plus({ days: 1 });
  return filtered.value
    .flatMap((x) => occurrences(x, a, b))
    .sort((x, y) => +x.a - +y.a);
});
const on = (d: D) =>
  instances.value.filter((o) => o.a < d.plus({ days: 1 }) && o.b > d);
const time = (d: D) => d.toFormat(prefs.ampm ? 'h:mm a' : 'HH:mm');
const iso = (d: D) => d.toFormat("yyyy-MM-dd'T'HH:mm");
const modalOpen = (s: string) => {
  error.value = '';
  secret.value = '';
  modal.value = s;
  drawer.value = false;
  nextTick(() => dialog.value?.showModal());
};
const close = () => {
  dialog.value?.close();
  modal.value = '';
  error.value = '';
  secret.value = '';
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
watch([view, () => state.value?.user.id], ([section, uid]) => {
  if (uid && section === 'settings') void run(refreshAccess);
});
const shift = (n: number, month = false) => {
  selected.value =
    month && !week.value
      ? day.value.plus({ months: n })
      : day.value.plus({ days: n * (month ? 7 : 1) });
};
let touch = [0, 0];
function swipe(e: TouchEvent, area: string) {
  const p = e.changedTouches[0]!,
    dx = touch[0]! - p.clientX,
    dy = touch[1]! - p.clientY;
  if (area === 'split') {
    if (Math.abs(dy) > 18) week.value = dy > 0;
    return;
  }
  if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy) * 1.5)
    shift(dx > 0 ? 1 : -1, area === 'month');
}
const begin = (e: TouchEvent) => {
  touch = [e.touches[0]!.clientX, e.touches[0]!.clientY];
};
async function run(fn: () => Promise<any>) {
  if (busy.value) return;
  busy.value = true;
  error.value = '';
  try {
    await fn();
  } catch (err: any) {
    error.value = err.message || 'Error';
  } finally {
    busy.value = false;
  }
}
const passwordMessage = ref('');
const profileMessage = ref('');
const displayName = ref('');
const avatarColor = ref('#3F51B5');
const avatarColors = computed(() => ({
  '#3F51B5': 'Indigo', '#008577': t('Teal', 'Petrol'), '#C2410C': 'Orange',
  '#BE185D': 'Pink', '#7E22CE': t('Purple', 'Violett'),
}));
watch([view, panel, () => state.value?.user.id], () => {
  displayName.value = state.value?.user.displayName || '';
  avatarColor.value = state.value?.user.avatarColor || '#3F51B5';
  passwordMessage.value = profileMessage.value = '';
});
function saveProfile() {
  profileMessage.value = '';
  void run(async () => {
    await api('profile', { displayName: displayName.value.trim(), avatarColor: avatarColor.value });
    await sync();
    profileMessage.value = t('Profile saved', 'Profil gespeichert');
  });
}
function submitPassword(event: Event) {
  const form = event.currentTarget as HTMLFormElement;
  const fields = new FormData(form);
  passwordMessage.value = '';
  void run(async () => {
    if (fields.get('newPassword') !== fields.get('confirmPassword'))
      throw Error(t('Passwords do not match', 'Passwörter stimmen nicht überein'));
    try {
      await api('password', {
        currentPassword: fields.get('currentPassword'),
        newPassword: fields.get('newPassword'),
      });
    } catch (err: any) {
      throw Error(err.status === 403
        ? t('Incorrect current password', 'Das aktuelle Passwort ist falsch')
        : t('Could not change password. Check your connection and sign-in.', 'Passwortänderung fehlgeschlagen. Verbindung und Anmeldung prüfen.'));
    }
    form.reset();
    passwordMessage.value = t('Password changed', 'Passwort geändert');
    await refreshAccess();
  });
}
function edit(entry?: Entry) {
  const x = state.value?.events.find((e) => e.id === entry?.id);
  if (!x && !writable.value.length) return manage();
  const d = day.value
    .setZone(D.local().zoneName, { keepLocalTime: true })
    .set({ hour: prefs.hour });
  allDay.value = x?.start.length === 10;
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
  };
  original.value = x;
  draft.value = {
    ...data,
    reminders: [...(x?.reminders ?? prefs.defaultReminders)],
    start: data.start.slice(0, 16),
    end: data.end.slice(0, 16),
  };
  customRule.value = !Object.hasOwn(repeatRules.value, data.rule);
  versions.value = [];
  modalOpen('event');
}
function toggleDay() {
  const d = draft.value;
  const start = D.fromISO(d.start.slice(0, 10)).set({ hour: prefs.hour });
  d.start = allDay.value ? start.toISODate() : iso(start);
  d.end = allDay.value
    ? start.plus({ days: 1 }).toISODate()
    : iso(start.plus({ minutes: prefs.minutes }));
  if (!allDay.value && !d.zone) d.zone = D.local().zoneName;
}
function save() {
  run(async () => {
    const x = original.value,
      d = draft.value,
      uid = x?.id || newId();
    const changes = fields.parse({
      ...d,
      zone: allDay.value ? '' : d.zone,
      start: d.start + (allDay.value ? '' : ':00'),
      end: d.end + (allDay.value ? '' : ':00'),
    });
    editEvent(x?.uid || uid + '@kalendae', changes, x?.ics);
    const patch = Object.fromEntries(
      Object.entries(changes).filter(
        ([k, v]) =>
          !x || JSON.stringify(x[k as keyof Entry]) !== JSON.stringify(v),
      ),
    );
    await enqueue([
      {
        id: uid,
        calendarId: d.calendarId,
        opId: newId(),
        kind: x ? 'update' : 'create',
        changes: patch,
      },
    ]);
    close();
  });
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
async function refreshAccess() {
  accessList.value = await api('access');
}
function manage(c?: Calendar) {
  imported.value = [];
  Object.assign(
    calForm,
    c
      ? { id: c.id, name: c.name, color: c.color }
      : { id: '', name: '', color: '#4398EE' },
  );
  modalOpen('calendar');
  if (c) run(refreshAccess);
}
const imported = ref<ReturnType<typeof splitCalendar>>([]);
function importFile(e: Event) {
  run(async () => {
    const f = (e.target as HTMLInputElement).files?.[0];
    if (!f) return;
    imported.value = splitCalendar(await f.text()).filter(
      (item) =>
        !state.value?.events.some(
          (r) => r.calendarId === calForm.id && r.uid === item.uid,
        ),
    );
  });
}
function importEvents() {
  run(async () => {
    await enqueue(
      imported.value.map((item) => ({
        opId: newId(),
        id: newId(),
        calendarId: calForm.id,
        kind: 'create',
        ics: item.ics,
      })),
    );
    imported.value = [];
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
async function toggleAlerts() {
  if (prefs.alerts) {
    prefs.alerts = false;
    return;
  }
  if (!('Notification' in window) || !('serviceWorker' in navigator))
    throw Error(
      t('Notifications unavailable', 'Benachrichtigungen nicht verfügbar'),
    );
  prefs.alerts = (await Notification.requestPermission()) === 'granted';
  if (!prefs.alerts)
    throw Error(t('Notifications blocked', 'Benachrichtigungen blockiert'));
}
async function alerts() {
  const s = state.value;
  if (
    !s ||
    expired.value ||
    !prefs.alerts ||
    !('Notification' in window) ||
    Notification.permission !== 'granted'
  )
    return;
  const reg = await navigator.serviceWorker.getRegistration();
  if (!reg?.active) return;
  const instant = now();
  async function notify(tag: string, title: string) {
    const key = 'last-alert-' + s!.user.id + '-' + tag;
    if (localStorage.getItem(key)) return;
    await reg!.showNotification('kalendae', {
      body: title,
      tag,
      icon: '/icon-192.png',
    });
    localStorage.setItem(key, String(Date.now()));
  }
  if (s.inbox[0])
    await notify(
      'shared-' + s.inbox[0].rev,
      t('A shared calendar changed', 'Ein geteilter Kalender wurde geändert'),
    );
  for (const e of active.value) {
    if (!e.reminders.length) continue;
    const max = Math.max(...e.reminders);
    const events = occurrences(
      e,
      instant.minus({ minutes: 1 }),
      instant.plus({ minutes: max + 1 }),
    );
    for (const o of events)
      for (const m of o.reminders) {
        const delta = instant.diff(
          o.a.minus({ minutes: m }),
          'seconds',
        ).seconds;
        if (delta >= 0 && delta < 60)
          await notify([e.id, +o.a, m].join('-'), o.title);
      }
  }
}
// A reset server can reject the session from a previous IndexedDB snapshot.
async function checkSetup() {
  try {
    setup.value = (await api('setup')).required;
  } catch {
    error.value = t('Server unavailable', 'Server nicht erreichbar');
  }
}
watch(expired, (signedOut) => {
  if (signedOut) void checkSetup();
});
onMounted(async () => {
  setInterval(
    () =>
      alerts().catch(() => {
        prefs.alerts = false;
      }),
    30000,
  );
  window.addEventListener('keydown', keypress);
  await start();
  if (!state.value) await checkSetup();
  ready.value = true;
});
</script>
<template>
  <main v-if="!ready" class="welcome">kalendae</main>
  <main v-else-if="!state || expired" class="welcome">
    <form
      class="box"
      @submit.prevent="
        run(async () => {
          await login(setup ? 'setup' : 'login', credentials);
          credentials.password = '';
          credentials.setupToken = '';
          setup = false;
        })
      "
    >
      <h1><img src="/icon.svg" alt="" width="30" height="30" /> kalendae</h1>
      <h2>
        {{
          setup
            ? t('Create administrator', 'Administrator anlegen')
            : t('Sign in', 'Anmelden')
        }}
      </h2>
      <p v-if="setup && pending" role="alert">
        {{ t('Unsent edits are saved here. Use another browser profile for setup.', 'Hier sind ungesendete Änderungen gespeichert. Für die Einrichtung ein anderes Browserprofil verwenden.') }}
      </p>
      <label v-if="setup"
        >Setup token<input
          required
          type="password"
          v-model="credentials.setupToken"
      /></label>
      <label
        >{{ t('Username', 'Benutzername')
        }}<input autocomplete="username" required v-model="credentials.name"
      /></label>
      <label
        >{{ t('Password', 'Passwort')
        }}<input
          type="password"
          required
          minlength="12"
          v-model="credentials.password"
          :autocomplete="setup ? 'new-password' : 'current-password'"
      /></label>
      <p v-if="error" role="alert">{{ error }}</p>
      <button class="primary" :disabled="busy || (setup && pending > 0)">
        {{
          setup
            ? t('Create account', 'Konto anlegen')
            : t('Sign in', 'Anmelden')
        }}
      </button>
    </form>
  </main>
  <div v-else class="shell" :class="{ collapsed, drawer }">
    <div v-if="drawer" class="shade" @click="drawer = false"></div>
    <aside>
      <h1>
        <img src="/icon.svg" alt="" width="26" height="26" /><span
          >kalendae</span
        >
      </h1>
      <button
        class="primary new"
        @click="edit()"
        :title="t('New event', 'Neuer Termin')"
      >
        <Plus /><span>{{ t('New event', 'Neuer Termin') }}</span
        ><kbd>N</kbd>
      </button>
      <button
        v-for="(label, k) in {
          calendar: t('Calendar', 'Kalender'),
          agenda: t('Agenda', 'Terminliste'),
          trash: t('Trash', 'Papierkorb'),
        }"
        :key="k"
        :aria-current="view === k ? 'page' : undefined"
        :class="{ active: view === k }"
        @click="goto(k)"
        :title="label"
      >
        <component
          :is="
            k === 'calendar'
              ? CalendarDays
              : k === 'agenda'
                ? CalendarRange
                : Trash2
          "
        /><span>{{ label }}</span>
      </button>
      <button class="group" @click="manage()" aria-label="Add calendar">
        <span>{{ t('My calendars', 'Meine Kalender') }}</span><Plus />
      </button>
      <div v-for="c in calendarList" :key="c.id" class="row">
        <button
          :aria-pressed="!prefs.hidden.includes(c.id)"
          :title="c.name"
          @click="
            prefs.hidden = prefs.hidden.includes(c.id)
              ? prefs.hidden.filter((i) => i !== c.id)
              : [...prefs.hidden, c.id]
          "
        >
          <i
            :style="{
              background: prefs.hidden.includes(c.id) ? 'transparent' : c.color,
            }"
            ><Check v-if="!prefs.hidden.includes(c.id)" /></i
          ><span>{{ c.name }}</span>
        </button>
        <button
          class="more"
          :title="t('Edit calendar', 'Kalender bearbeiten')"
          @click="manage(c)"
        >
          <Settings2 />
        </button>
      </div>
      <footer>
        <button v-if="state.inbox?.length" @click="modalOpen('inbox')">
          <Bell /><span
            >{{ t('Changes', 'Änderungen') }} · {{ state.inbox.length }}</span
          >
        </button>
        <button @click="sync()" :title="problem || t('Sync', 'Abgleichen')">
          <component
            :is="problem ? CloudOff : pending ? CloudUpload : CloudCheck"
          /><span>{{
            problem ||
            (pending
              ? pending + ' ' + t('pending', 'ausstehend')
              : syncing
                ? t('Syncing', 'Abgleich')
                : t('All synced', 'Synchronisiert'))
          }}</span>
        </button>
        <button
          @click="collapsed = !collapsed"
          class="collapse"
          aria-label="Toggle sidebar"
        >
          <PanelLeft /><span>{{ t('Collapse', 'Einklappen') }}</span>
        </button>
        <button
          @click="goto('settings')"
          :class="{ active: view === 'settings' }"
          :aria-label="labels.settings"
          :title="labels.settings"
        >
          <b class="avatar" :style="{ backgroundColor: state.user.avatarColor, color: state.user.avatarColor ? 'white' : undefined }">{{ Array.from(state.user.displayName || state.user.name)[0]?.toUpperCase() }}</b><span>{{
            labels.settings
          }}</span
          ><Settings />
        </button>
      </footer>
    </aside>
    <section v-if="view === 'settings'" class="workspace settings-page">
      <header>
        <button @click="goto('calendar')" :aria-label="labels.calendar">
          <ArrowLeft />
        </button>
        <h1>{{ labels.settings }}</h1>
        <span>{{ state.user.displayName || state.user.name }}</span>
      </header>
      <main class="preferences">
        <nav :aria-label="labels.settings">
          <button
            v-for="item in panels"
            :key="item.id"
            :aria-current="panel === item.id ? 'page' : undefined"
            @click="panel = item.id"
          >
            <component :is="item.icon" />{{ item.label }}
          </button>
        </nav>
        <select
          class="panel-picker"
          :aria-label="labels.settings"
          v-model="panel"
        >
          <option v-for="item in panels" :value="item.id">
            {{ item.label }}
          </option>
        </select>
        <section v-if="panel === 'profile'">
          <h2><UserRound />{{ t('Profile', 'Profil') }}</h2>
          <div class="row">
            <b class="avatar" :style="{ backgroundColor: avatarColor, color: 'white' }">{{ Array.from(displayName.trim() || state.user.name)[0]?.toUpperCase() }}</b>
            <span>{{ state.user.name }} · {{ state.user.admin ? t('Administrator', 'Administrator') : t('Member', 'Mitglied') }}</span>
          </div>
          <form @submit.prevent="saveProfile" @input="profileMessage = ''">
            <label>{{ t('Display name', 'Anzeigename') }}
              <input v-model="displayName" maxlength="64" :placeholder="state.user.name" :disabled="busy" autocomplete="nickname" />
            </label>
            <label>{{ t('Avatar color', 'Avatarfarbe') }}
              <select v-model="avatarColor" :disabled="busy">
                <option v-for="(label, hex) in avatarColors" :value="hex">{{ label }}</option>
              </select>
            </label>
            <button :disabled="busy">{{ t('Save profile', 'Profil speichern') }}</button>
            <output v-if="profileMessage">{{ profileMessage }}</output>
          </form>
          <p v-if="error" role="alert">{{ error }}</p>
          <h3>{{ t('Change password', 'Passwort ändern') }}</h3>
          <form @submit.prevent="submitPassword" @input="passwordMessage = ''">
            <label>{{ t('Current password', 'Aktuelles Passwort') }}
              <input type="password" name="currentPassword" autocomplete="current-password" required maxlength="256" />
            </label>
            <label>{{ t('New password (12–256 characters)', 'Neues Passwort (12–256 Zeichen)') }}
              <input type="password" name="newPassword" autocomplete="new-password" required minlength="12" maxlength="256" />
            </label>
            <label>{{ t('Confirm new password', 'Neues Passwort bestätigen') }}
              <input type="password" name="confirmPassword" autocomplete="new-password" required maxlength="256" />
            </label>
            <small>{{ t('Other browsers and phones will be signed out. App passwords stay active.', 'Andere Browser und Geräte werden abgemeldet. App-Passwörter bleiben gültig.') }}</small>
            <button :disabled="busy">{{ t('Change password', 'Passwort ändern') }}</button>
            <output v-if="passwordMessage">{{ passwordMessage }}</output>
          </form>
        </section>
        <section v-if="panel === 'appearance'">
          <h2>
            <Palette />{{ t('Appearance & region', 'Darstellung und Region') }}
          </h2>
          <div class="pair">
            <label
              >{{ t('Language', 'Sprache')
              }}<select v-model="prefs.lang">
                <option value="en">English</option>
                <option value="de">Deutsch</option>
              </select></label
            >
            <label
              >{{ t('Appearance', 'Design')
              }}<select v-model="prefs.theme">
                <option value="system">System</option>
                <option value="light">{{ t('Light', 'Hell') }}</option>
                <option value="dark">{{ t('Dark', 'Dunkel') }}</option>
                <option value="amoled">AMOLED</option>
              </select></label
            >
          </div>
          <label
            >{{ t('Display time zone', 'Anzeigezeitzone')
            }}<select v-model="prefs.zone">
              <option value="local">
                {{ t('Device time zone', 'Gerätezeitzone') }}
              </option>
              <option
                v-for="z in ['UTC', ...Intl.supportedValuesOf('timeZone')]"
              >
                {{ z }}
              </option>
            </select></label
          >
          <label class="line"
            ><input type="checkbox" v-model="prefs.sun" />{{
              t('Start week on Sunday', 'Wochenbeginn Sonntag')
            }}</label
          >
          <label class="line"
            ><input type="checkbox" v-model="prefs.ampm" />{{
              t('12-hour clock', '12-Stunden-Format')
            }}</label
          >
        </section>
        <section v-if="panel === 'calendar'">
          <h2><CalendarDays />{{ labels.calendar }}</h2>
          <div class="pair">
            <label
              >{{ t('Open on startup', 'Startansicht')
              }}<select v-model="prefs.home">
                <option value="calendar">{{ labels.calendar }}</option>
                <option value="agenda">{{ labels.agenda }}</option>
              </select></label
            >
            <label
              >{{ t('Events per day cell', 'Termine pro Tag')
              }}<select v-model="prefs.chipCount">
                <option v-for="n in [1, 2, 3, 4, 5]" :value="n">{{ n }}</option>
              </select></label
            >
          </div>
          <label class="line"
            ><input type="checkbox" v-model="prefs.weekNumbers" />{{
              t('Show ISO week numbers', 'Kalenderwochen anzeigen (ISO)')
            }}</label
          >
          <label class="line"
            ><input type="checkbox" v-model="prefs.weekends" />{{
              t('Shade weekends', 'Wochenenden hervorheben')
            }}</label
          >
          <label class="line"
            ><input type="checkbox" v-model="prefs.showLocation" />{{
              t(
                'Show locations in the day view',
                'Orte in der Tagesansicht anzeigen',
              )
            }}</label
          >
        </section>
        <section v-if="panel === 'events'">
          <h2><CalendarPlus />{{ t('New events', 'Neue Termine') }}</h2>
          <label
            >{{ t('Default calendar', 'Standardkalender')
            }}<select v-model="prefs.defaultCalendar">
              <option value="">
                {{
                  t('First writable calendar', 'Erster bearbeitbarer Kalender')
                }}
              </option>
              <option v-for="c in writable" :value="c.id">{{ c.name }}</option>
            </select></label
          >
          <div class="pair">
            <label
              >{{ t('Start time', 'Beginn')
              }}<select v-model="prefs.hour">
                <option v-for="i in 24" :value="i - 1">
                  {{ String(i - 1).padStart(2, '0') }}:00
                </option>
              </select></label
            >
            <label
              >{{ t('Duration', 'Dauer')
              }}<select v-model="prefs.minutes">
                <option
                  v-for="m in [
                    ...new Set([15, 30, 45, 60, 90, 120, 180, prefs.minutes]),
                  ]"
                  :value="m"
                >
                  {{ m }} min
                </option>
              </select></label
            >
          </div>
          <ReminderList :lang="prefs.lang" v-model="prefs.defaultReminders" />
        </section>
        <section v-if="panel === 'access'">
          <h2>
            <ShieldCheck />{{
              t('Notifications & access', 'Hinweise und Zugriff')
            }}
          </h2>
          <button @click="run(toggleAlerts)">
            <Bell />{{
              t(
                'Browser alerts while open',
                'Browser-Hinweise bei geöffneter App',
              )
            }}
            · {{ prefs.alerts ? t('On', 'An') : t('Off', 'Aus') }}
          </button>
          <h3>Thunderbird · CalDAV</h3>
          <button
            @click="
              run(async () => {
                secret = (await api('passwords', { label: 'Thunderbird' }))
                  .token;
                await refreshAccess();
              })
            "
          >
            {{ t('Create app password', 'App-Passwort erstellen') }}
          </button>
          <h3>{{ t('Other sessions & feeds', 'Sitzungen und Abos') }}</h3>
          <div
            class="row"
            v-for="s in [...accessList.sessions, ...accessList.feeds]"
          >
            {{ s.label || cal(s.cal)?.name }} · {{ s.key.slice(0, 6)
            }}<button
              @click="
                run(async () => {
                  await api('revoke', { key: s.key });
                  await refreshAccess();
                })
              "
            >
              {{ t('Revoke', 'Widerrufen') }}
            </button>
          </div>
          <button @click="run(logout)">
            <LogOut /> {{ t('Sign out', 'Abmelden') }}
          </button>
        </section>
        <section v-if="panel === 'household' && state.user.admin">
          <h2><Users />{{ t('Household', 'Haushalt') }}</h2>
          <template v-if="state.user.admin"
            ><h3>{{ t('New account', 'Neues Konto') }}</h3>
            <form
              @submit.prevent="
                run(async () => {
                  await api('users', newUser);
                  newUser.name = '';
                  newUser.password = '';
                  secret = t('Account created', 'Konto angelegt');
                })
              "
            >
              <input
                v-model="newUser.name"
                required
                :placeholder="t('Username', 'Benutzername')"
              />
              <input
                type="password"
                v-model="newUser.password"
                required
                minlength="12"
                :placeholder="t('Password', 'Passwort')"
              />
              <button class="primary">{{ t('Create', 'Erstellen') }}</button>
            </form></template
          >
        </section>
        <section v-if="panel === 'export'">
          <h2>
            <Download />{{ t('Export calendars', 'Kalender exportieren') }}
          </h2>
          <p>
            {{
              t(
                'Download the last synced version as an iCalendar file.',
                'Letzten synchronisierten Stand als iCalendar-Datei herunterladen.',
              )
            }}
          </p>
          <div class="row data-row" v-for="c in calendarList" :key="c.id">
            <span>{{ c.name }}</span>
            <a :href="'/api/v1/export?id=' + c.id" :download="c.name + '.ics'"
              ><Download /> .ics</a
            >
          </div>
        </section>
        <section v-if="panel === 'weather'">
          <h2><CloudSun />{{ t('Weather', 'Wetter') }}</h2>
          <p>
            {{
              t(
                'Choose a city for a 16-day forecast in °C. Your server sends the search and city coordinates to',
                'Wähle einen Ort für die 16-Tage-Vorhersage in °C. Dein Server sendet Suchbegriff und Ortskoordinaten an',
              )
            }}
            <a href="https://open-meteo.com/" target="_blank" rel="noreferrer"
              >Open-Meteo</a
            >.
          </p>
          <div v-if="prefs.place" class="row data-row">
            {{ prefs.place.name
            }}<button @click="choosePlace(null)">
              {{ t('Turn off', 'Ausschalten') }}
            </button>
          </div>
          <p role="status" v-if="unavailable || searchStatus === 'failed'">
            {{ t('Weather unavailable', 'Wetter nicht verfügbar') }}
          </p>
          <form class="city-search" @submit.prevent="searchCity">
            <input
              v-model="city"
              :placeholder="t('City or postal code', 'Ort oder Postleitzahl')"
              required
              maxlength="80"
            />
            <button
              class="primary"
              :disabled="searching || city.trim().length < 2"
            >
              <Search />{{ t('Search', 'Suchen') }}
            </button>
          </form>
          <p v-if="searchStatus === 'empty'">
            {{ t('No places found', 'Keine Orte gefunden') }}
          </p>
          <button v-for="place in places" @click="choosePlace(place)">
            <MapPin />{{ place.name }}
          </button>
        </section>
        <section v-if="panel === 'info'" class="about">
          <h2><Info />Info</h2>
          <img src="/icon.svg" width="72" height="72" alt="" />
          <h3>kalendae</h3>
          <p>
            {{
              t(
                'A self-hosted calendar for your household.',
                'Ein selbst gehosteter Kalender für deinen Haushalt.',
              )
            }}
          </p>
          <div class="row data-row">Version <code>0.1.0-alpha.5-dev</code></div>
          <div class="row data-row">
            {{ t('Built', 'Erstellt am') }}
            <span>
              {{ new Date(buildDate).toLocaleString(prefs.lang) }}
              <code v-if="revision"> · {{ revision }}</code>
            </span>
          </div>
          <div class="row data-row">
            Server <span>{{ server }}</span>
          </div>
          <div class="row data-row">
            {{ t('License', 'Lizenz') }}
            <a
              href="https://www.gnu.org/licenses/agpl-3.0.html"
              rel="noreferrer"
              target="_blank"
              >AGPL-3.0-or-later</a
            >
          </div>
          <details>
            <summary>{{ t('Quick guide', 'Kurzanleitung') }}</summary>
            <p>
              {{
                t(
                  'Select a day and press N to add an event. Use Ctrl or ⌘ + K to search. On a phone, swipe the calendar to change months or tap the divider for a week.',
                  'Tag auswählen und N für einen neuen Termin drücken. Mit Strg oder ⌘ + K suchen. Auf dem Handy im Kalender wischen, um den Monat zu wechseln, oder für die Woche auf den Trenner tippen.',
                )
              }}
            </p>
          </details>
        </section>
        <div
          class="settings-feedback"
          v-if="
            (panel === 'access' || panel === 'household') && (secret || error)
          "
        >
          <output v-if="secret && !modal">{{ secret }}</output>
          <p v-if="error && !modal" role="alert">{{ error }}</p>
        </div>
      </main>
    </section>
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
          <span>{{ t('Today', 'Heute') }}</span><CalendarCheck class="phone" />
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
            <strong>{{ o.title }}</strong><CloudUpload v-if="o.pending" />
          </button>
          <p v-if="!instances.length">
            {{ t('No matching events', 'Keine Termine') }}
          </p></template
        >
      </div>
      <div v-else class="content">
        <section
          class="month"
          :class="{ numbered: prefs.weekNumbers }"
          @touchstart.passive="begin"
          @touchend="swipe($event, 'month')"
          :style="{ '--weeks': days.length / 7 }"
        >
          <div v-if="prefs.weekNumbers" class="weekday">
            {{ t('Wk', 'KW') }}
          </div>
          <div class="weekday" v-for="d in days.slice(0, 7)" :key="d.weekday">
            {{ d.toFormat('ccc') }}
          </div>
          <template v-for="(d, i) in days" :key="d.toISODate()!">
            <div v-if="prefs.weekNumbers && i % 7 === 0" class="week-number">
              {{ days[i + 3]!.weekNumber }}
            </div>
            <div
              class="cell"
              :class="{
                weekend: prefs.weekends && d.weekday >= 6,
                outside: d.month !== day.month,
                selected: d.hasSame(day, 'day'),
                current: d.hasSame(now(), 'day'),
              }"
              @click="selected = d"
              @dblclick="edit()"
            >
              <button
                class="number"
                :aria-label="d.toISODate()!"
                :aria-pressed="d.hasSame(day, 'day')"
              >
                {{ d.day }}
              </button>
              <div class="chips">
                <button
                  v-for="o in on(d).slice(0, prefs.chipCount)"
                  :key="o.id + o.a"
                  :style="{ '--color': cal(o.calendarId).color }"
                  @click.stop="
                    selected = d;
                    edit(o);
                  "
                  :title="o.title"
                >
                  <CloudUpload v-if="o.pending" /><Repeat2
                    v-else-if="o.rule"
                  /><span>{{ o.title }}</span>
                </button>
                <button class="overflow" v-if="on(d).length > prefs.chipCount">
                  +{{ on(d).length - prefs.chipCount }}
                </button>
              </div>
            </div></template
          >
        </section>
        <section
          class="agenda"
          @touchstart.passive="begin"
          @touchend="swipe($event, 'day')"
        >
          <button
            class="handle phone"
            aria-label="Toggle week"
            @click="week = !week"
            @touchstart.passive.stop="begin"
            @touchend.stop="swipe($event, 'split')"
          ></button>
          <div class="heading">
            <button @click="shift(-1)" aria-label="Previous day">
              <ChevronLeft />
            </button>
            <h2>{{ day.toFormat(t('cccc, d LLLL', 'cccc, d. LLLL')) }}</h2>
            <button @click="shift(1)" aria-label="Next day">
              <ChevronRight />
            </button>
          </div>
          <div class="day-weather" v-if="forecast[day.toISODate()!]">
            {{ forecast[day.toISODate()!]!.icon }}
            {{ forecast[day.toISODate()!]!.high }}° /
            {{ forecast[day.toISODate()!]!.low }}°C ·
            <a href="https://open-meteo.com/" target="_blank" rel="noreferrer"
              >Open-Meteo</a
            >
          </div>
          <div v-if="!on(day).length" class="empty">
            <CalendarDays />
            <p>
              {{ t('No events for this day', 'Keine Termine an diesem Tag') }}
            </p>
            <button @click="edit()">
              <Plus />{{ t('New event', 'Neuer Termin') }}
            </button>
          </div>
          <button
            class="card"
            v-for="o in on(day)"
            :key="o.id + o.a"
            :style="{ '--color': cal(o.calendarId).color }"
            @click="edit(o)"
          >
            <time class="phone">{{
              o.day ? t('All day', 'Ganztägig') : time(o.a)
            }}</time>
            <div>
              <strong>{{ o.title }}</strong>
              <p>
                <Clock />{{
                  o.day
                    ? t('All day', 'Ganztägig')
                    : time(o.a) + ' – ' + time(o.b)
                }}<Repeat2 v-if="o.rule" />
              </p>
              <p v-if="prefs.showLocation && o.location">
                <MapPin />{{ o.location }}
              </p>
              <small># {{ cal(o.calendarId).name }}</small
              ><em v-if="o.pending"
                ><CloudUpload /> {{ t('Pending sync', 'Ausstehend') }}</em
              >
            </div>
          </button>
        </section>
      </div>
      <button class="fab phone" @click="edit()" aria-label="New event">
        <Plus />
      </button>
    </section>
    <dialog ref="dialog" @cancel="close">
      <button class="x" @click="close" aria-label="Close"><X /></button>
      <form v-if="modal === 'event'" @submit.prevent="save">
        <h2>
          {{ original ? t('Event', 'Termin') : t('New event', 'Neuer Termin') }}
        </h2>
        <fieldset
          :disabled="!!original && cal(original.calendarId).role === 'viewer'"
        >
          <label
            >{{ t('Title', 'Titel')
            }}<input required v-model="draft.title" autofocus maxlength="500"
          /></label>
          <label
            >{{ t('Calendar', 'Kalender')
            }}<select v-model="draft.calendarId" :disabled="!!original">
              <option
                v-for="c in original ? calendarList : writable"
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
                allDay
                  ? t('End (exclusive)', 'Ende (exklusiv)')
                  : t('End', 'Ende')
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
          <label v-if="customRule"
            >{{ t('iCalendar rule', 'iCalendar-Regel')
            }}<input
              v-model="draft.rule"
              required
              placeholder="FREQ=WEEKLY;COUNT=4"
          /></label>
          <small v-if="original?.rule">{{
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
            >{{ t('Notes', 'Notizen')
            }}<textarea v-model="draft.notes"></textarea>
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
              @click="change(original, 'delete')"
            >
              <Trash2 />{{ t('Delete', 'Löschen') }}
            </button>
          </div>
          <button
            v-if="original"
            type="button"
            @click="
              run(
                async () =>
                  (versions = await api('history?id=' + original!.id)),
              )
            "
          >
            {{ t('Show history', 'Verlauf') }}
          </button>
          <button
            type="button"
            v-for="v in versions"
            @click="change(original!, 'restore', v.rev)"
          >
            {{ t('Restore', 'Wiederherstellen') }}
            {{ new Date(v.at).toLocaleString() }}
          </button>
        </fieldset>
      </form>
      <template v-if="modal === 'calendar'">
        <h2>{{ t('Calendar', 'Kalender') }}</h2>
        <form
          v-if="!calForm.id || cal(calForm.id)?.role === 'owner'"
          @submit.prevent="
            run(async () => {
              await api('calendars', calForm);
              await sync();
              close();
            })
          "
        >
          <label>Name<input v-model="calForm.name" required /></label>
          <label
            >{{ t('Color', 'Farbe')
            }}<input type="color" v-model="calForm.color"
          /></label>
          <button class="primary">{{ t('Save', 'Speichern') }}</button>
        </form>
        <details v-if="!calForm.id">
          <summary>
            {{ t('Public holidays & subscriptions', 'Feiertage und Abos') }}
          </summary>
          <form
            @submit.prevent="
              run(async () => {
                await api('subscribe', { ...subscription, lang: prefs.lang });
                subscription.url = '';
                await sync();
                close();
              })
            "
          >
            <select v-model="subscription.type">
              <option value="holidays">
                {{ t('Public holidays', 'Feiertage') }}
              </option>
              <option value="ics">WebCal / ICS</option>
            </select>
            <input v-model="subscription.name" placeholder="Name" required />
            <template v-if="subscription.type === 'holidays'">
              <label
                >{{ t('Country code', 'Ländercode')
                }}<input v-model="subscription.country" required maxlength="2"
              /></label>
              <label
                >{{ t('Region code (optional)', 'Region (optional)')
                }}<input
                  v-model="subscription.region"
                  placeholder="BE, BY, NW…"
                  list="regions"
              /></label>
              <datalist id="regions">
                <option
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
            <button class="primary">{{ t('Subscribe', 'Abonnieren') }}</button>
          </form>
        </details>
        <template v-if="calForm.id">
          <template v-if="cal(calForm.id)?.source">
            <p>
              {{
                cal(calForm.id)?.failed
                  ? t('Refresh failed', 'Aktualisieren fehlgeschlagen')
                  : t('Read only', 'Schreibgeschützt')
              }}
            </p>
            <button
              @click="
                run(async () => {
                  await api('refresh', { id: calForm.id });
                  await sync();
                })
              "
            >
              {{ t('Refresh', 'Aktualisieren') }}
            </button>
            <button
              @click="
                run(async () => {
                  if (confirm(t('Remove subscription?', 'Abo entfernen?'))) {
                    await api('unsubscribe', { id: calForm.id });
                    await sync();
                    close();
                  }
                })
              "
            >
              {{ t('Unsubscribe', 'Abo entfernen') }}
            </button></template
          >
          <a :href="'/api/v1/export?id=' + calForm.id">Export .ics</a>
          <label v-if="cal(calForm.id)?.role !== 'viewer'"
            >Import .ics<input type="file" accept=".ics" @change="importFile"
          /></label>
          <button v-if="imported.length" @click="importEvents">
            Import {{ imported.length }}
          </button>
          <template v-if="cal(calForm.id)?.role === 'owner'">
            <h3>{{ t('Share with a user', 'Mit Benutzer teilen') }}</h3>
            <form
              @submit.prevent="
                run(async () => {
                  await api('share', { ...sharing, calendarId: calForm.id });
                  await refreshAccess();
                })
              "
            >
              <input
                v-model="sharing.name"
                required
                :placeholder="t('Username', 'Benutzername')"
              />
              <select v-model="sharing.role">
                <option value="viewer">{{ t('Viewer', 'Lesen') }}</option>
                <option value="editor">{{ t('Editor', 'Bearbeiten') }}</option>
                <option value="remove">{{ t('Remove', 'Entfernen') }}</option>
              </select>
              <button class="primary">{{ t('Apply', 'Übernehmen') }}</button>
            </form>
            <p
              v-for="m in accessList.members.filter(
                (x: any) => x.cal === calForm.id,
              )"
            >
              {{ m.name }} · {{ m.role }}
            </p>
            <h3>WebCal</h3>
            <button
              @click="
                run(
                  async () =>
                    (secret = (await api('feeds', { calendarId: calForm.id }))
                      .url),
                )
              "
            >
              {{
                t(
                  'Create private subscription link',
                  'Privaten Abo-Link erstellen',
                )
              }}
            </button>
          </template></template
        >
      </template>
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
        <button
          class="primary"
          @click="
            run(async () => {
              if (state?.inbox[0])
                await api('dismiss', { rev: state.inbox[0].rev });
              await sync();
              close();
            })
          "
        >
          {{ t('Mark as read', 'Als gelesen markieren') }}
        </button>
      </template>
      <output v-if="secret">{{ secret }}</output>
      <p v-if="error" role="alert">{{ error }}</p>
    </dialog>
  </div>
</template>
