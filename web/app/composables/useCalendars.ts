import { useRepositoryState } from '~/stores/session'
export function useCalendars() {
  const { calendarList, writable } = useRepositoryState()
  const cal = (id: string) => calendarList.value.find((c) => c.id === id)!
  return { calendarList, writable, cal }
}
