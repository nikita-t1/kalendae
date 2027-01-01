<script setup lang="ts">
import {
  CalendarDays,
  CalendarRange,
  Trash2,
  Plus,
  Check,
  ShieldCheck,
  Settings,
  Settings2,
  Bell,
  CloudCheck,
  CloudOff,
  CloudUpload,
  PanelLeft,
} from 'lucide-vue-next'
import { sync } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state, syncing, problem, pending } = useRepositoryState()

import type { Calendar } from '~~/shared/calendar'
import type { Section } from '~/navigation'

defineProps<{ view: Section; labels: Record<Section, string> }>()
const collapsed = defineModel<boolean>({ required: true })
const emit = defineEmits<{
  create: []
  navigate: [section: Section]
  manage: [calendar?: Calendar]
  inbox: []
}>()
const { t, prefs } = usePreferences()
const { calendarList } = useCalendars()

function toggleCalendar(id: string) {
  prefs.hidden = prefs.hidden.includes(id)
    ? prefs.hidden.filter((item) => item !== id)
    : [...prefs.hidden, id]
}
</script>

<template>
  <aside
    class="flex flex-col overflow-auto bg-(--rail) px-[10px] py-[14px] gap-[3px] tablet:px-[7px] tablet:py-[15px] narrow:hidden [&_span]:truncate [&_button]:min-h-[36px] [&_button]:justify-start [&_button]:px-[9px] [&_button]:py-[7px] [&_button]:text-(--muted)"
    v-if="state"
  >
    <h1 class="mb-[12px] px-[9px] text-[21px] tablet:text-[19px]">
      <img src="/icon.svg" alt="" width="26" height="26" /><span>kalendae</span>
    </h1>
    <button
      class="primary new mb-[7px] text-white!"
      @click="emit('create')"
      :title="t('msgNewEvent')"
    >
      <Plus /><span>{{ t('msgNewEvent') }}</span
      ><kbd>N</kbd>
    </button>
    <button
      v-for="(label, k) in {
        calendar: t('msgCalendar'),
        agenda: t('msgAgenda'),
        trash: t('msgTrash'),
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
    <button
      class="group mt-[20px] justify-between! text-[12px] font-semibold tracking-[0.7px] uppercase"
      @click="emit('manage')"
      :aria-label="t('ariaAddCalendar')"
    >
      <span>{{ t('msgMyCalendars') }}</span><Plus />
    </button>
    <div
      v-for="c in calendarList"
      :key="c.id"
      class="row flex flex-nowrap items-center justify-between [&>button:first-child]:flex-1"
    >
      <button
        :aria-pressed="!prefs.hidden.includes(c.id)"
        :title="c.name"
        @click="toggleCalendar(c.id)"
      >
        <i
          class="grid size-[18px] shrink-0 place-items-center rounded-[5px] border border-solid border-[#8790aa44] [&_svg]:w-[14px] [&_svg]:stroke-3 [&_svg]:text-white"
          :style="{
            background: prefs.hidden.includes(c.id) ? 'transparent' : c.color,
          }"
          ><Check v-if="!prefs.hidden.includes(c.id)" /></i
        ><span>{{ c.name }}</span>
      </button>
      <button
        class="more p-[5px]! opacity-45 hover:opacity-100 [&_svg]:w-[16px]"
        :title="t('msgEditCalendar')"
        @click="emit('manage', c)"
      >
        <Settings2 />
      </button>
    </div>
    <footer
      class="mt-auto pt-[24px] [&>button]:w-full [&>button:last-child]:font-semibold [&>button:last-child]:text-(--ink) [&_svg:last-child:not(:first-child)]:ml-auto"
    >
      <button
        v-if="state.user.admin"
        :title="labels.admin"
        :aria-label="labels.admin"
        :class="{ active: view === 'admin' }"
        @click="emit('navigate', 'admin')"
      >
        <ShieldCheck /><span>{{ labels.admin }}</span>
      </button>
      <button v-if="state.inbox?.length" @click="emit('inbox')">
        <Bell /><span>{{ t('msgChanges') }} · {{ state.inbox.length }}</span>
      </button>
      <button @click="sync()" :title="(problem && t(problem)) || t('msgSync')">
        <component
          :is="problem ? CloudOff : pending ? CloudUpload : CloudCheck"
        /><span>{{
          (problem && t(problem)) ||
          (pending
            ? pending + ' ' + t('msgPending')
            : syncing
              ? t('msgSyncing')
              : t('msgAllSynced'))
        }}</span>
      </button>
      <button
        @click="collapsed = !collapsed"
        class="sidebar-toggle narrow:hidden"
        :aria-label="t('ariaToggleSidebar')"
      >
        <PanelLeft /><span>{{ t('msgCollapse') }}</span>
      </button>
      <button
        @click="emit('navigate', 'settings')"
        :class="{ active: view === 'settings' }"
        :aria-label="labels.settings"
        :title="labels.settings"
      >
        <b
          class="avatar grid size-[30px] place-items-center rounded-full bg-[#ffdcb3] text-[#4f3313]"
          :style="{
            backgroundColor: state.user.avatarColor,
            color: state.user.avatarColor ? 'white' : undefined,
          }"
          >{{
            Array.from(
              state.user.displayName || state.user.name,
            )[0]?.toUpperCase()
          }}</b><span>{{ labels.settings }}</span
        ><Settings />
      </button>
    </footer>
  </aside>
</template>
