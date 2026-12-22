import { useWeather, type Place } from '~/weather';
import type { InjectionKey } from 'vue';

function createPreferences() {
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
  return { prefs, t, weather: useWeather(prefs) };
}

const key: InjectionKey<ReturnType<typeof createPreferences>> =
  Symbol('preferences');

export function providePreferences() {
  const settings = createPreferences();
  provide(key, settings);
  return settings;
}

export function usePreferences() {
  const settings = inject(key);
  if (!settings) throw new Error('Missing preferences provider');
  return settings;
}
