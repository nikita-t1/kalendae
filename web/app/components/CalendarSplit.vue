<script setup lang="ts">
import {
  CalendarDays,
  ChevronLeft,
  ChevronRight,
  CloudUpload,
  Repeat2,
  Clock,
  MapPin,
  Plus,
} from 'lucide-vue-next';
import { DateTime as D } from 'luxon';
import type { Entry, occurrences } from '~~/shared/calendar';

defineProps<{
  day: D;
  days: D[];
  eventsOn: (day: D) => ReturnType<typeof occurrences>;
  time: (value: D) => string;
}>();
const selected = defineModel<D>('selected', { required: true });
const week = defineModel<boolean>('week', { required: true });
const emit = defineEmits<{
  edit: [entry?: Entry];
  shift: [amount: number, month?: boolean];
}>();
const {
  prefs,
  t,
  weather: { days: forecast },
} = usePreferences();
const { cal } = useCalendars();
const now = () => D.now().setZone(prefs.zone);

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
    emit('shift', dx > 0 ? 1 : -1, area === 'month');
}
const begin = (e: TouchEvent) => {
  touch = [e.touches[0]!.clientX, e.touches[0]!.clientY];
};
</script>

<template>
  <div class="content">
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
          @dblclick="emit('edit')"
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
              v-for="o in eventsOn(d).slice(0, prefs.chipCount)"
              :key="o.id + o.a"
              :style="{ '--color': cal(o.calendarId).color }"
              @click.stop="
                selected = d;
                emit('edit', o);
              "
              :title="o.title"
            >
              <CloudUpload v-if="o.pending" /><Repeat2
                v-else-if="o.rule"
              /><span>{{ o.title }}</span>
            </button>
            <button
              class="overflow"
              v-if="eventsOn(d).length > prefs.chipCount"
            >
              +{{ eventsOn(d).length - prefs.chipCount }}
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
        <button @click="emit('shift', -1)" aria-label="Previous day">
          <ChevronLeft />
        </button>
        <h2>{{ day.toFormat(t('cccc, d LLLL', 'cccc, d. LLLL')) }}</h2>
        <button @click="emit('shift', 1)" aria-label="Next day">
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
      <div v-if="!eventsOn(day).length" class="empty">
        <CalendarDays />
        <p>
          {{ t('No events for this day', 'Keine Termine an diesem Tag') }}
        </p>
        <button @click="emit('edit')">
          <Plus />{{ t('New event', 'Neuer Termin') }}
        </button>
      </div>
      <button
        class="card"
        v-for="o in eventsOn(day)"
        :key="o.id + o.a"
        :style="{ '--color': cal(o.calendarId).color }"
        @click="emit('edit', o)"
      >
        <EventArt :title="o.title" />
        <time class="phone">{{
          o.day ? t('All day', 'Ganztägig') : time(o.a)
        }}</time>
        <div>
          <strong>{{ o.title }}</strong>
          <p>
            <Clock />{{
              o.day ? t('All day', 'Ganztägig') : time(o.a) + ' – ' + time(o.b)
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
</template>
