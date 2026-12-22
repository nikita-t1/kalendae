import { state } from '~/repository';

export function useCalendars() {
  const calendarList = computed(() => state.value?.calendars || []);
  const writable = computed(() =>
    calendarList.value.filter((c) => c.role !== 'viewer'),
  );
  const cal = (id: string) => calendarList.value.find((c) => c.id === id)!;
  return { calendarList, writable, cal };
}
