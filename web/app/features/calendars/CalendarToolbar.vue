<script setup lang="ts">
import type { DateTime } from 'luxon'
import type { Section } from '~/navigation'
import {
  ChevronLeft,
  ChevronRight,
  CalendarCheck,
  CalendarRange,
  Settings2,
  Search,
  Menu,
  X,
} from 'lucide-vue-next'

defineProps<{ day: DateTime; view: Section }>()
const query = defineModel<string>('query', { required: true })
const week = defineModel<boolean>('week', { required: true })
const emit = defineEmits<{
  menu: []
  today: []
  shift: [amount: number, month: boolean]
  navigate: [section: Section]
}>()
const { t } = usePreferences()
const search = ref<HTMLInputElement>()
defineExpose({ focusSearch: () => search.value?.focus() })
</script>
<template>
  <header
    class="flex shrink-0 items-center h-[clamp(56px,7vh,66px)] gap-[10px] tablet:gap-[7px] narrow:h-[62px] narrow:gap-[4px] narrow:px-[10px] narrow:py-[6px] narrow:text-white"
  >
    <button
      class="phone hidden narrow:flex"
      @click="emit('menu')"
      :aria-label="t('ariaMenu')"
    >
      <Menu />
    </button>
    <button
      class="nav border border-solid border-(--line) bg-(--surface) p-[8px] text-(--focus) narrow:hidden"
      :aria-label="t('ariaPreviousMonth')"
      @click="emit('shift', -1, true)"
    >
      <ChevronLeft />
    </button>
    <h1>{{ day.toFormat('LLLL yyyy') }}</h1>
    <button
      class="nav border border-solid border-(--line) bg-(--surface) p-[8px] text-(--focus) narrow:hidden"
      :aria-label="t('ariaNextMonth')"
      @click="emit('shift', 1, true)"
    >
      <ChevronRight />
    </button>
    <button
      class="today rounded-[20px] border border-solid border-(--line) bg-(--surface) px-[17px] py-[7px] text-(--focus) narrow:border-none narrow:bg-transparent narrow:p-[8px] narrow:text-white narrow:[&>span]:hidden"
      @click="emit('today')"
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
      /><button :aria-label="t('ariaClear')" v-if="query" @click="query = ''">
        <X /></button
      ><kbd v-else>⌘ K</kbd>
    </div>
    <button @click="week = !week" class="desktop narrow:hidden">
      <Settings2 />{{ week ? t('msgMonth') : t('msgWeek') }}
    </button>
    <button
      class="phone hidden narrow:flex"
      @click="emit('navigate', view === 'agenda' ? 'calendar' : 'agenda')"
      :aria-label="t('msgAgenda')"
    >
      <CalendarRange />
    </button>
  </header>
</template>
