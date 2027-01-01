import { defineStore, storeToRefs } from 'pinia'
import { computed, ref, shallowRef } from 'vue'
import type { State, FailedEdit } from '../repository'

// Only publish fully reconciled snapshots. UI consumers share the same identity.
export const useCalendarStore = defineStore('calendars', () => {
  const state = shallowRef<State>()
  const calendarList = computed(() => state.value?.calendars ?? [])
  const writable = computed(() =>
    calendarList.value.filter((c) => c.role !== 'viewer'),
  )
  return { state, calendarList, writable }
})
export const useAccountStore = defineStore('account', () => {
  const calendars = useCalendarStore()
  const expired = ref(false)
  const user = computed(() => calendars.state?.user)
  return { expired, user }
})
export const useSyncStore = defineStore('sync', () => {
  const pending = ref(0)
  const problem = ref('')
  const syncing = ref(false)
  const rejected = shallowRef<FailedEdit[]>([])
  return { pending, problem, syncing, rejected }
})
export function useRepositoryState() {
  return {
    ...storeToRefs(useCalendarStore()),
    ...storeToRefs(useAccountStore()),
    ...storeToRefs(useSyncStore()),
  }
}
