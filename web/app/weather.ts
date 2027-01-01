import { client } from '~/repository'
import { useRepositoryState } from '~/stores/session'

export type Place = { name: string; latitude: number; longitude: number }
type Forecast = Record<string, { icon: string; high: number; low: number }>
export function useWeather(prefs: { place: Place | null; lang: string }) {
  const { state } = useRepositoryState()
  const city = ref(''),
    places = ref<Place[]>([]),
    days = ref<Forecast>({})
  const searching = ref(false),
    searchStatus = ref(''),
    unavailable = ref(false)
  const user = computed(() => state.value?.user.id)
  async function searchCity() {
    const uid = user.value
    places.value = []
    searchStatus.value = ''
    searching.value = true
    try {
      const result = await client.weather({
        city: city.value.trim(),
        language: prefs.lang,
      })
      if (user.value !== uid) return
      if (!('places' in result)) throw new Error()
      places.value = result.places
      if (!places.value.length) searchStatus.value = 'empty'
    } catch {
      searchStatus.value = 'failed'
    } finally {
      searching.value = false
    }
  }
  function choosePlace(place: Place | null) {
    prefs.place = place
    city.value = ''
    places.value = []
    searchStatus.value = ''
  }
  watch([user, () => prefs.place], ([uid, place], _, cleanup) => {
    days.value = {}
    unavailable.value = false
    if (!uid || !place) return
    let active = true
    async function update() {
      if (!place) return
      try {
        const res = await client.weather(place)
        if (active) {
          if (!('days' in res)) throw new Error()
          days.value = res.days
          unavailable.value = false
        }
      } catch {
        if (active) unavailable.value = true
      }
    }
    void update()
    const timer = setInterval(update, 3600000)
    window.addEventListener('online', update)
    cleanup(() => {
      active = false
      clearInterval(timer)
      window.removeEventListener('online', update)
    })
  })
  return {
    city,
    places,
    days,
    searching,
    searchStatus,
    unavailable,
    searchCity,
    choosePlace,
  }
}
