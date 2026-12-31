import { defineStore } from 'pinia'
import type { Place } from '~/weather'

export const usePreferencesStore = defineStore('preferences', () => {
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
  return { prefs }
})
