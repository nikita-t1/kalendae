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
} from 'lucide-vue-next'
import { useRepositoryState } from '~/stores/session'
const { state } = useRepositoryState()

const { t } = usePreferences()
import type { Section } from '~/navigation'
defineProps<{ labels: Record<Section, string> }>()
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
  <SettingsLayout :title="labels.settings" v-if="state" @back="emit('back')"
    ><template #actions>
      <span class="ml-auto max-w-[34%] overflow-hidden text-ellipsis">{{
        state.user.displayName || state.user.name
      }}</span>
    </template>
    <main
      class="preferences mx-auto grid w-full max-w-[1100px] grid-cols-[220px_minmax(0,1fr)] items-start gap-x-6 gap-y-3 pb-4 max-[1061px]:grid-cols-1 max-[1061px]:max-w-[680px] narrow:p-[10px]"
    >
      <nav
        class="grid gap-0.5 max-[1061px]:hidden"
        :aria-label="labels.settings"
      >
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
        class="panel-picker hidden max-[1061px]:block max-[1061px]:w-full"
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
  </SettingsLayout>
</template>
