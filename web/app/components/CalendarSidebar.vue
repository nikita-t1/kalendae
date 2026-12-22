<script setup lang="ts">
import {
  CalendarDays,
  CalendarRange,
  Trash2,
  Plus,
  Check,
  Settings,
  Settings2,
  Bell,
  CloudCheck,
  CloudOff,
  CloudUpload,
  PanelLeft,
} from 'lucide-vue-next';
import { state, sync, syncing, problem, pending } from '~/repository';
import type { Calendar } from '~~/shared/calendar';
import type { Section } from '~/navigation';

defineProps<{ view: Section; labels: Record<Section, string> }>();
const collapsed = defineModel<boolean>({ required: true });
const emit = defineEmits<{
  create: [];
  navigate: [section: Section];
  manage: [calendar?: Calendar];
  inbox: [];
}>();
const { t, prefs } = usePreferences();
const { calendarList } = useCalendars();

function toggleCalendar(id: string) {
  prefs.hidden = prefs.hidden.includes(id)
    ? prefs.hidden.filter((item) => item !== id)
    : [...prefs.hidden, id];
}
</script>

<template>
  <aside v-if="state">
    <h1>
      <img src="/icon.svg" alt="" width="26" height="26" /><span>kalendae</span>
    </h1>
    <button
      class="primary new"
      @click="emit('create')"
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
      @click="emit('navigate', k)"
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
    <button class="group" @click="emit('manage')" aria-label="Add calendar">
      <span>{{ t('My calendars', 'Meine Kalender') }}</span
      ><Plus />
    </button>
    <div v-for="c in calendarList" :key="c.id" class="row">
      <button
        :aria-pressed="!prefs.hidden.includes(c.id)"
        :title="c.name"
        @click="toggleCalendar(c.id)"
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
        @click="emit('manage', c)"
      >
        <Settings2 />
      </button>
    </div>
    <footer>
      <button v-if="state.inbox?.length" @click="emit('inbox')">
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
        @click="emit('navigate', 'settings')"
        :class="{ active: view === 'settings' }"
        :aria-label="labels.settings"
        :title="labels.settings"
      >
        <b
          class="avatar"
          :style="{
            backgroundColor: state.user.avatarColor,
            color: state.user.avatarColor ? 'white' : undefined,
          }"
          >{{
            Array.from(
              state.user.displayName || state.user.name,
            )[0]?.toUpperCase()
          }}</b
        ><span>{{ labels.settings }}</span
        ><Settings />
      </button>
    </footer>
  </aside>
</template>
