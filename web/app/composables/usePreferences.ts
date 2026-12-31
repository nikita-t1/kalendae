import { useWeather } from '~/weather';
import { usePreferencesStore } from '~/stores/preferences'
import type { InjectionKey } from 'vue';

function createPreferences() {
  const { prefs } = usePreferencesStore()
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
