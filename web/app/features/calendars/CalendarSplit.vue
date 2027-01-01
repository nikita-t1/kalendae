<script setup lang="ts">
import EventArt from '~/features/events/EventArt.vue'
import {
  CalendarDays,
  ChevronLeft,
  ChevronRight,
  CloudUpload,
  Repeat2,
  Clock,
  MapPin,
  Plus,
} from 'lucide-vue-next'
import { DateTime as D } from 'luxon'
import type { Entry, occurrences } from '~~/shared/calendar'

defineProps<{
  day: D
  days: D[]
  eventsOn: (day: D) => ReturnType<typeof occurrences>
  time: (value: D) => string
}>()
const selected = defineModel<D>('selected', { required: true })
const week = defineModel<boolean>('week', { required: true })
const emit = defineEmits<{
  edit: [entry?: Entry]
  shift: [amount: number, month?: boolean]
}>()
const {
  prefs,
  t,
  weather: { days: forecast },
} = usePreferences()
const { cal } = useCalendars()
const now = () => D.now().setZone(prefs.zone)

function editOn(day: D, entry: Entry) {
  selected.value = day
  emit('edit', entry)
}
let touch = [0, 0]
function swipe(e: TouchEvent, area: string) {
  const p = e.changedTouches[0]!,
    dx = touch[0]! - p.clientX,
    dy = touch[1]! - p.clientY
  if (area === 'split') {
    if (Math.abs(dy) > 18) week.value = dy > 0
    return
  }
  if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy) * 1.5)
    emit('shift', dx > 0 ? 1 : -1, area === 'month')
}
const begin = (e: TouchEvent) => {
  touch = [e.touches[0]!.clientX, e.touches[0]!.clientY]
}
</script>

<template>
  <div
    class="content grid min-h-0 flex-1 grid-cols-[minmax(0,1fr)_clamp(270px,22vw,380px)] gap-(--space-md) tablet:gap-[10px] tablet:grid-cols-[1fr_230px] narrow:flex narrow:flex-col narrow:gap-0"
  >
    <section
      class="month grid grid-cols-7 overflow-auto rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) narrow:shrink-0 narrow:touch-pan-y narrow:rounded-none narrow:border-none narrow:bg-transparent narrow:px-[10px] narrow:pb-[16px] narrow:text-white"
      :class="{ numbered: prefs.weekNumbers }"
      @touchstart.passive="begin"
      @touchend="swipe($event, 'month')"
      :style="{ '--weeks': days.length / 7 }"
    >
      <div
        v-if="prefs.weekNumbers"
        class="weekday self-center text-center text-[13px] tracking-[0.45px] text-(--muted) uppercase narrow:text-[12px] narrow:text-[#e1e4ff]"
      >
        {{ t('msgWk') }}
      </div>
      <div
        class="weekday self-center text-center text-[13px] tracking-[0.45px] text-(--muted) uppercase narrow:text-[12px] narrow:text-[#e1e4ff]"
        v-for="d in days.slice(0, 7)"
        :key="d.weekday"
      >
        {{ d.toFormat('ccc') }}
      </div>
      <template v-for="(d, i) in days" :key="d.toISODate()!">
        <div
          v-if="prefs.weekNumbers && i % 7 === 0"
          class="week-number border-0 border-t border-solid border-(--line) bg-(--canvas) pt-[10px] text-center text-[12px] text-(--muted) narrow:border-none narrow:bg-transparent narrow:pt-[7px] narrow:text-[#dae0ff]"
        >
          {{ days[i + 3]!.weekNumber }}
        </div>
        <div
          class="cell cursor-pointer overflow-auto border-0 border-s border-t border-solid border-(--line) p-[4px] wide:hover:bg-(--canvas) narrow:flex narrow:flex-col narrow:items-center narrow:border-0 narrow:p-0"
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
            class="number size-[30px] rounded-full text-[length:var(--type-body)] font-medium wide:inline-flex wide:align-middle"
            :aria-label="d.toISODate()!"
            :aria-pressed="d.hasSame(day, 'day')"
          >
            {{ d.day }}
          </button>
          <div
            class="chips mt-[3px] grid gap-[3px] narrow:mt-px narrow:flex [&_span]:truncate [&_svg]:size-[13px] narrow:[&_span]:hidden narrow:[&_svg]:hidden"
          >
            <button
              v-for="o in eventsOn(d).slice(0, prefs.chipCount)"
              :key="o.id + o.a"
              :style="{ '--color': cal(o.calendarId).color }"
              @click.stop="editOn(d, o)"
              :title="o.title"
            >
              <CloudUpload v-if="o.pending" /><Repeat2
                v-else-if="o.rule"
              /><span>{{ o.title }}</span>
            </button>
            <button
              class="overflow narrow:hidden"
              v-if="eventsOn(d).length > prefs.chipCount"
            >
              +{{ eventsOn(d).length - prefs.chipCount }}
            </button>
          </div>
        </div></template
      >
    </section>
    <section
      class="agenda min-w-0 overflow-auto px-px py-[8px] narrow:flex-1 narrow:touch-pan-y narrow:rounded-t-[19px] narrow:bg-(--surface) narrow:px-[17px] narrow:pt-0 narrow:pb-[94px]"
      @touchstart.passive="begin"
      @touchend="swipe($event, 'day')"
    >
      <button
        class="handle m-auto px-[32px] py-[11px] after:h-[4px] after:w-[42px] after:rounded-[4px] after:bg-[#a9adc3] phone hidden narrow:flex"
        :aria-label="t('ariaToggleWeek')"
        @click="week = !week"
        @touchstart.passive.stop="begin"
        @touchend.stop="swipe($event, 'split')"
      ></button>
      <div
        class="heading mb-[9px] flex items-center justify-between narrow:mt-[5px] narrow:mb-[12px] tablet:[&_h2]:text-[15px] narrow:[&_h2]:text-[length:var(--type-body)] [&_button]:p-[4px] [&_button]:text-(--muted)"
      >
        <button @click="emit('shift', -1)" :aria-label="t('ariaPreviousDay')">
          <ChevronLeft />
        </button>
        <h2>{{ day.toFormat(t('msgCcccDLLLL')) }}</h2>
        <button @click="emit('shift', 1)" :aria-label="t('ariaNextDay')">
          <ChevronRight />
        </button>
      </div>
      <div
        class="day-weather mb-[10px] text-center text-[13px] text-(--muted)"
        v-if="forecast[day.toISODate()!]"
      >
        {{ forecast[day.toISODate()!]!.icon }}
        {{ forecast[day.toISODate()!]!.high }}° /
        {{ forecast[day.toISODate()!]!.low }}°C ·
        <a href="https://open-meteo.com/" target="_blank" rel="noreferrer"
          >Open-Meteo</a
        >
      </div>
      <div
        v-if="!eventsOn(day).length"
        class="empty my-[15%] text-center text-(--muted) [&>svg]:size-[36px] [&>svg]:mb-[12px] [&>svg]:opacity-65 [&_button]:mx-auto [&_button]:my-[10px] [&_button]:text-(--focus)"
      >
        <CalendarDays />
        <p>
          {{ t('msgNoEventsForThisDay') }}
        </p>
        <button @click="emit('edit')"><Plus />{{ t('msgNewEvent') }}</button>
      </div>
      <button
        class="card mb-[8px] block w-full rounded-(--radius-card) p-[12px] shadow-[0_3px_6px_#25295205] [overflow-wrap:anywhere] tablet:p-[14px] narrow:m-0 narrow:flex narrow:justify-start narrow:rounded-none narrow:px-[2px] narrow:py-[10px] narrow:shadow-none [&_svg]:size-[16px]"
        v-for="o in eventsOn(day)"
        :key="o.id + o.a"
        :style="{ '--color': cal(o.calendarId).color }"
        @click="emit('edit', o)"
      >
        <EventArt :title="o.title" />
        <time class="min-w-[70px] font-medium phone hidden narrow:flex">{{
          o.day ? t('msgAllDay') : time(o.a)
        }}</time>
        <div>
          <strong
            class="text-[length:var(--type-body)] font-semibold narrow:font-medium"
            >{{ o.title }}</strong
          >
          <p class="my-[6px] flex items-center gap-[7px] narrow:hidden">
            <Clock />{{ o.day ? t('msgAllDay') : time(o.a) + ' – ' + time(o.b)
            }}<Repeat2 v-if="o.rule" />
          </p>
          <p
            class="my-[6px] flex items-center gap-[7px] narrow:hidden"
            v-if="prefs.showLocation && o.location"
          >
            <MapPin />{{ o.location }}
          </p>
          <small
            class="mt-[6px] inline-block rounded-[20px] px-[10px] py-[4px] font-medium narrow:hidden"
            ># {{ cal(o.calendarId).name }}</small
          ><em
            class="mt-[5px] flex items-center gap-[10px] text-[13px] text-(--muted) not-italic"
            v-if="o.pending"
            ><CloudUpload /> {{ t('msgPendingSync') }}</em
          >
        </div>
      </button>
    </section>
  </div>
</template>
