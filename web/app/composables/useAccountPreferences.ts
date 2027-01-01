import type { DateTime } from 'luxon'
import { sections } from '~/navigation'
import { useRepositoryState } from '~/stores/session'

export function useAccountPreferences(
  settings: ReturnType<typeof providePreferences>,
  selected: Ref<DateTime>,
) {
  const {
    prefs,
    weather: { choosePlace },
  } = settings
  const { state } = useRepositoryState()
  const route = useRoute(),
    router = useRouter()
  const panel = ref('appearance')
  watch(
    () => state.value?.user.id,
    (uid) => {
      panel.value = 'appearance'
      choosePlace(null)
      prefs.weekNumbers = false
      if (uid) {
        Object.assign(
          prefs,
          JSON.parse(localStorage.getItem('prefs-' + uid) || '{}'),
        )
        if (!sections.some((key) => route.path === '/' + key)) {
          const path = route.path.replace(/\/$/, '')
          const home = prefs.home === 'agenda' ? '/agenda' : '/calendar'
          void router.replace(
            sections.some((key) => path === '/' + key) ? path : home,
          )
        }
      }
    },
  )
  watch(
    prefs,
    () => {
      if (state.value)
        localStorage.setItem(
          'prefs-' + state.value.user.id,
          JSON.stringify(prefs),
        )
      document.documentElement.dataset.theme = prefs.theme
      document.documentElement.lang = prefs.lang
      selected.value = selected.value.setZone(prefs.zone, {
        keepLocalTime: true,
      })
    },
    { immediate: true },
  )
  return panel
}
