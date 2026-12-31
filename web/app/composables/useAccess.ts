import { client } from '~/repository';

interface Access {
  members: { name: string; cal: string; role: string }[];
  sessions: { key: string; label: string; cal?: never }[];
  feeds: { key: string; cal: string; label?: never }[];
}

export function useAccess() {
  const accessList = ref<Access>({ members: [], sessions: [], feeds: [] });
  async function refreshAccess() {
    accessList.value = await client.access();
  }
  return { accessList, refreshAccess };
}
