<script setup lang="ts">
import SettingsAccess from '~/features/settings/Access.vue'
import SettingsAppearance from '~/features/settings/Appearance.vue'
import SettingsCalendar from '~/features/settings/Calendar.vue'
import SettingsEvents from '~/features/settings/Events.vue'
import SettingsExport from '~/features/settings/Export.vue'
import SettingsHousehold from '~/features/settings/Household.vue'
import SettingsInfo from '~/features/settings/Info.vue'
import SettingsProfile from '~/features/settings/Profile.vue'
import SettingsWeather from '~/features/settings/Weather.vue'
import {
  Download,
  Info,
  CloudSun,
  CalendarDays,
  Palette,
  CalendarPlus,
  ShieldCheck,
  UserRound,
  Users,
  ArrowLeft,
} from 'lucide-vue-next'
import { state } from '~/repository'
const { t } = usePreferences()
defineProps<{ labels: Record<string, string> }>()
const emit = defineEmits<{ back: [] }>()
const panel = defineModel<string>({ required: true })
const panels = computed(() => [
  { id: 'profile', icon: UserRound, label: t('msgProfile') },
  {
    id: 'appearance',
    icon: Palette,
    label: t('msgAppearanceRegion'),
  },
  {
    id: 'calendar',
    icon: CalendarDays,
    label: t('msgCalendarView'),
  },
  { id: 'events', icon: CalendarPlus, label: t('msgNewEvents') },
  { id: 'weather', icon: CloudSun, label: t('msgWeather') },
  {
    id: 'export',
    icon: Download,
    label: t('msgExportCalendars'),
  },
  {
    id: 'access',
    icon: ShieldCheck,
    label: t('msgNotificationsAccess'),
  },
  ...(state.value?.user.admin
    ? [{ id: 'household', icon: Users, label: t('msgHousehold') }]
    : []),
  { id: 'info', icon: Info, label: 'Info' },
])
</script>

<template>
  <section
    v-if="state"
    class="workspace settings-page overflow-y-auto bg-[var(--canvas)]"
  >
    <header class="mx-auto w-full max-w-[1100px]">
      <button @click="emit('back')" :aria-label="labels.calendar">
        <ArrowLeft />
      </button>
      <h1>{{ labels.settings }}</h1>
      <span class="ml-auto max-w-[34%] overflow-hidden text-ellipsis">{{
        state.user.displayName || state.user.name
      }}</span>
    </header>
    <main
      class="preferences mx-auto grid w-full max-w-[1100px] grid-cols-[220px_minmax(0,1fr)] items-start gap-x-6 gap-y-3 pb-4"
    >
      <nav class="grid gap-0.5" :aria-label="labels.settings">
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
        class="panel-picker hidden"
        :aria-label="labels.settings"
        v-model="panel"
      >
        <option :key="item.id" v-for="item in panels" :value="item.id">
          {{ item.label }}
        </option>
      </select>
      <SettingsProfile v-if="panel === 'profile'" />
      <SettingsAppearance v-if="panel === 'appearance'" />
      <SettingsCalendar :labels="labels" v-if="panel === 'calendar'" />
      <SettingsEvents v-if="panel === 'events'" />
      <SettingsAccess v-if="panel === 'access'" />
      <SettingsHousehold v-if="panel === 'household' && state?.user.admin" />
      <SettingsExport v-if="panel === 'export'" />
      <SettingsWeather v-if="panel === 'weather'" />
      <SettingsInfo v-if="panel === 'info'" />
    </main>
  </section>
</template>
