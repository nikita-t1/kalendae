import type { DateTime as D } from 'luxon'
import { occurrences, type Entry } from '~~/shared/calendar'
import { useRepositoryState } from '~/stores/session'

export function useAgenda(
  day: ComputedRef<D>,
  week: Ref<boolean>,
  query: Ref<string>,
  view: ComputedRef<string>,
  prefs: ReturnType<typeof usePreferences>['prefs'],
) {
  const { state } = useRepositoryState()
  const active = computed(
    () =>
      state.value?.events.filter(
        (x) => !x.deleted && !prefs.hidden.includes(x.calendarId),
      ) || [],
  )
  const matches = (x: Entry) =>
    [x.title, x.location, x.notes]
      .join(' ')
      .toLowerCase()
      .includes(query.value.toLowerCase())
  const filtered = computed(() => active.value.filter(matches))
  const deleted = computed(
    () => state.value?.events.filter((x) => x.deleted && matches(x)) || [],
  )
  const first = (d: D) =>
    d.minus({ days: prefs.sun ? d.weekday % 7 : d.weekday - 1 })
  const days = computed(() => {
    const f = first(week.value ? day.value : day.value.startOf('month'))
    const end = week.value
      ? f.plus({ days: 7 })
      : first(day.value.endOf('month').startOf('day')).plus({ days: 7 })
    return Array.from(
      { length: Math.round(end.diff(f, 'days').days) },
      (_, i) => f.plus({ days: i }),
    )
  })
  const agenda = computed(() => view.value === 'agenda' || !!query.value)
  const instances = computed(() => {
    const a = agenda.value ? day.value : days.value[0]!,
      b = agenda.value
        ? a.plus({ years: 1 })
        : days.value.at(-1)!.plus({ days: 1 })
    return filtered.value
      .flatMap((x) => occurrences(x, a, b))
      .sort((x, y) => +x.a - +y.a)
  })
  const eventsOn = (d: D) =>
    instances.value.filter((o) => o.a < d.plus({ days: 1 }) && o.b > d)
  const time = (d: D) => d.toFormat(prefs.ampm ? 'h:mm a' : 'HH:mm')
  return { active, deleted, days, agenda, instances, eventsOn, time }
}
