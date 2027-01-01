import { z } from 'zod'
import type { components } from './generated/schema'
import {
  createClient,
  parseMutation,
  parseState,
  parseCursor,
} from './generated/client'
import Dexie from 'dexie'
import { useRepositoryState } from './stores/session'
import {
  fields,
  editEvent,
  readEvent,
  type Calendar,
  type Entry,
} from '../shared/calendar'

type Schemas = components['schemas']
export type State = Omit<Schemas['State'], 'events' | 'calendars'> & {
  lastSync?: string
  cursor?: Schemas['Cursor']
  calendars: Calendar[]
  events: Entry[]
}
export type Op = Schemas['Mutation']
type QueuedEdit = { seq: number; owner: string; op?: Op; error?: number | null }
export type FailedEdit = QueuedEdit & { error: number }
const local = new Dexie('kalendae')
local.version(1).stores({ snap: '', queue: '++seq,owner' })
const snap = local.table<State, string>('snap')
const generationKeys = local.table<string, string>('snap')
const queue = local.table<QueuedEdit, number, Omit<QueuedEdit, 'seq'>>('queue')
const storedState = parseState.extend({
  lastSync: z.string().optional(),
  cursor: parseCursor.optional(),
})
async function readSnapshot(): Promise<State | undefined> {
  const raw = await snap.get('active')
  return raw && storedState.parse(raw)
}
const failure = z.object({
  statusMessage: z.string().optional(),
  message: z.string().optional(),
})
export async function resolveEdit(job: FailedEdit, retry: boolean) {
  const { syncing, state } = useRepositoryState()
  if (syncing.value || job.owner !== state.value?.user.id) return
  await local.transaction('rw', snap, queue, async () => {
    if ((await snap.get('active'))?.user.id !== job.owner) return
    if (retry && job.op) await queue.update(job.seq, { error: null })
    else await queue.delete(job.seq)
    await generationKeys.put(newId(), 'generation')
  })
  await refresh()
  await sync()
}
async function request(route: string, data?: unknown): Promise<unknown> {
  const response = await fetch('/api/v1/' + route, {
    method: data ? 'POST' : 'GET',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data),
    signal: AbortSignal.timeout(15000),
  })
  if (response.ok && route.startsWith('export?')) return response.text()
  const result: unknown = await response.json()
  const details = failure.safeParse(result).data
  if (!response.ok)
    throw Object.assign(
      Error(details?.statusMessage || details?.message || response.statusText),
      { status: response.status },
    )
  return result
}
export const client = createClient(request)

async function refresh() {
  const { rejected, state, pending } = useRepositoryState()
  const s = await readSnapshot()
  if (!s) {
    rejected.value = []
    state.value = undefined
    pending.value = 0
    return
  }
  const jobs = await queue.where('owner').equals(s.user.id).toArray()
  rejected.value = jobs.filter((j): j is FailedEdit => !!j.error)
  for (const { op, error } of jobs) {
    if (error || !op || !parseMutation.safeParse(op).success) continue
    const i = s.events.findIndex((x) => x.id === op.id)
    const prior = s.events[i]
    if (!s.calendars.some((c) => c.id === op.calendarId)) continue
    if (op.kind === 'delete' || op.kind === 'restore') {
      if (prior) {
        prior.deleted =
          op.kind === 'delete' ? new Date().toISOString() : undefined
        prior.pending = true
      }
      continue
    }
    if (prior?.deleted || (!prior && op.kind !== 'create')) continue
    const item = op.ics
      ? readEvent(op.ics)
      : editEvent(
          prior?.uid || op.id + '@kalendae',
          fields.parse({ ...prior, ...op.changes }),
          prior?.ics,
        )
    const row = {
      ...item.data,
      uid: item.uid,
      ics: item.ics,
      id: op.id,
      calendarId: op.calendarId,
      rev: prior?.rev || '0',
      pending: true,
    }
    if (i < 0) s.events.push(row)
    else s.events[i] = row
  }
  pending.value = jobs.length
  state.value = s
}
export async function enqueue(ops: Op[]) {
  const { state } = useRepositoryState()
  const owner = state.value!.user.id
  await queue.bulkAdd(ops.map((op) => ({ op: parseMutation.parse(op), owner })))
  await refresh()
  void sync()
}
export async function login(
  route: 'setup' | 'login',
  b: Parameters<typeof client.setup>[0],
) {
  const { state, pending, expired, problem } = useRepositoryState()
  const user = await client[route](b)
  if (state.value && state.value.user.id !== user.id && pending.value)
    throw Error('requestAccount')
  expired.value = false
  await sync()
  if (!state.value || expired.value)
    throw Error(problem.value || 'requestLogin')
}
export async function logout() {
  const { pending, syncing, state, problem } = useRepositoryState()
  if (pending.value || syncing.value) throw Error('msgSyncFirst')
  await client.logout({})
  await local.transaction('rw', snap, async () => {
    await snap.delete('active')
    await generationKeys.put(newId(), 'generation')
  })
  state.value = undefined
  problem.value = ''
  location.reload()
}
// Plain HTTP LAN previews lack Web Locks and randomUUID. getRandomValues
// remains available. Keep UUIDv4 identifiers compatible with both clients.
export function newId(): string {
  if (crypto.randomUUID) return crypto.randomUUID()
  const bytes = crypto.getRandomValues(new Uint8Array(16))
  bytes[6] = (bytes[6]! & 15) | 64
  bytes[8] = (bytes[8]! & 63) | 128
  return Array.from(
    bytes,
    (b, i) =>
      ([4, 6, 8, 10].includes(i) ? '-' : '') + b.toString(16).padStart(2, '0'),
  ).join('')
}

async function pull(prior?: State): Promise<State> {
  let page = await client.pull({
    cursor: prior?.cursor,
  })
  const rows = new Map<string, Entry>()
  if (!page.reset && prior?.user.id === page.user.id) {
    for (const e of prior.events)
      if (!e.deleted || Date.parse(e.deleted) >= Date.parse(page.cutoff))
        rows.set(e.id, e)
  }
  const account = page.user.id
  while (true) {
    if (page.reset) rows.clear()
    for (const e of page.events) rows.set(e.id, e)
    if (!page.more) break
    page = await client.pull({
      cursor: page.cursor,
    })
    if (page.user.id !== account) throw Error('Sign-in changed')
  }
  return {
    ...page,
    lastSync: new Date().toISOString(),
    events: [...rows.values()],
  }
}
let rerun = false
let retryTimer: ReturnType<typeof setTimeout> | undefined
let attempt = 0
export async function sync() {
  const { syncing, pending, problem, rejected, expired } = useRepositoryState()
  if (syncing.value) {
    rerun = true
    return
  }
  clearTimeout(retryTimer)
  syncing.value = true
  try {
    const reconcile = async () => {
      // Without Web Locks, receipts deduplicate concurrent replays. Only
      // commit if another tab hasn't advanced the snapshot in the meantime.
      const generation = await generationKeys.get('generation')
      const localState = await readSnapshot()
      const fresh = await pull(localState)
      if (
        localState &&
        localState.user.id !== fresh.user.id &&
        (await queue.count())
      )
        throw Error('Account changed. Sign into the original account.')
      const jobs = await queue.where('owner').equals(fresh.user.id).toArray()
      const done: number[] = []
      const failures: FailedEdit[] = []
      const blocked = new Set<string>()
      for (const job of jobs) {
        const decoded = parseMutation.safeParse(job.op)
        const op = decoded.data
        if (!op || (job.error && job.error !== 424)) {
          if (typeof job.op?.id === 'string') blocked.add(job.op.id)
          failures.push({ ...job, error: job.error ?? 400 })
          continue
        }
        if (
          !fresh.calendars.some(
            (c) => c.id === op.calendarId && c.role !== 'viewer',
          )
        ) {
          blocked.add(op.id)
          failures.push({ ...job, error: 403 })
          continue
        }
        if (blocked.has(op.id)) {
          failures.push({ ...job, error: 424 })
          continue
        }
        try {
          await client.mutate(op)
          done.push(job.seq)
        } catch (err) {
          if (!(
            err instanceof Error &&
            'status' in err &&
            typeof err.status === 'number'
          ))
            throw err
          if (![400, 403, 404, 409, 410, 413, 422].includes(err.status))
            throw err
          failures.push({ ...job, error: err.status })
          blocked.add(op.id)
        }
      }
      const latest = done.length ? await pull(fresh) : fresh
      if (latest.user.id !== fresh.user.id) throw Error('Sign-in changed')
      await local.transaction('rw', snap, queue, async () => {
        if ((await generationKeys.get('generation')) !== generation) return
        await generationKeys.put(newId(), 'generation')
        await snap.put(latest, 'active')
        for (const job of failures) {
          if (!latest.calendars.some((c) => c.id === job.op?.calendarId)) {
            delete job.op
            job.error = 403
          }
          await queue.put(job)
        }
        await queue.bulkDelete(done)
      })
      problem.value = failures.length ? 'syncReview' : ''
      await refresh()
    }
    if (navigator.locks)
      await navigator.locks.request('kalendae-sync', reconcile)
    else await reconcile()
    attempt = 0
  } catch (cause) {
    const err =
      cause instanceof Error &&
      'status' in cause &&
      typeof cause.status === 'number'
        ? { status: cause.status, message: cause.message }
        : { status: 0, message: 'Offline' }
    if (err.status === 401) expired.value = true
    problem.value =
      err.status === 401
        ? 'requestLogin'
        : err.status === 403
          ? 'requestDenied'
          : err.status
            ? 'msgServerUnavailable'
            : 'requestOffline'
    // A tab opened offline can regain connectivity without an online event.
    if (
      pending.value > rejected.value.length &&
      attempt < 6 &&
      !expired.value &&
      (!err.status ||
        err.status === 408 ||
        err.status === 429 ||
        err.status >= 500)
    ) {
      const floor = Math.min(30000, 1000 * 2 ** attempt++)
      retryTimer = setTimeout(
        () => {
          if (pending.value && !expired.value) void sync()
        },
        floor * (1 + Math.random()),
      )
    }
  } finally {
    syncing.value = false
    if (rerun) {
      rerun = false
      void sync()
    }
  }
}
export async function start() {
  const { state, expired } = useRepositoryState()
  await refresh()
  if (state.value) void sync()
  window.addEventListener('online', () => void sync())
  setInterval(() => {
    if (state.value && !document.hidden && !expired.value) void sync()
  }, 60000)
  if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js')
}
