import { client } from '~/repository'

export interface Session {
  key: string
  label: string
  kind: string
  expires: string
  seen?: string | null
  created?: string | null
}
interface Access {
  activity?: { at: string; action: string; kind: string }[]
  current?: Session
  members: { name: string; cal: string; role: string }[]
  sessions: Session[]
  feeds: { key: string; cal: string; label?: never }[]
}

export function useAccess() {
  const accessList = ref<Access>({ members: [], sessions: [], feeds: [] })
  async function refreshAccess() {
    accessList.value = await client.access()
  }
  return { accessList, refreshAccess }
}
