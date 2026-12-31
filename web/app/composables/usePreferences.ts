import { useI18n } from 'vue-i18n'
import { useWeather } from '~/weather'
import { usePreferencesStore } from '~/stores/preferences'
import type { InjectionKey } from 'vue'

function createPreferences() {
  const { prefs } = usePreferencesStore()
  const { locale, t } = useI18n({ useScope: 'global' })
  watch(
    () => prefs.lang,
    (value) => {
      locale.value = value
    },
    { immediate: true, flush: 'sync' },
  )
  return { prefs, t, weather: useWeather(prefs) }
}

const key: InjectionKey<ReturnType<typeof createPreferences>> =
  Symbol('preferences')

export function providePreferences() {
  const settings = createPreferences()
  provide(key, settings)
  return settings
}

export function usePreferences() {
  const settings = inject(key)
  if (!settings) throw new Error('Missing preferences provider')
  return settings
}
