import { client } from '~/repository'

type Access = Awaited<ReturnType<typeof client.access>>
export type Session = Access['sessions'][number]

export function useAccess() {
  const accessList = ref<Access>({
    activity: [],
    members: [],
    sessions: [],
    feeds: [],
  })
  async function refreshAccess() {
    accessList.value = await client.access()
  }
  return { accessList, refreshAccess }
}
