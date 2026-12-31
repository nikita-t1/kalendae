import assert from 'node:assert/strict'
const base = process.env.APP_URL
assert.ok(
  ['localhost', '127.0.0.1'].includes(new URL(base).hostname),
  'Disposable local server only',
)
const creds = { name: 'alex', password: 'test-password-only' }
async function call(path, method = 'GET', body, headers = {}, status = 200) {
  const r = await fetch(base + path, {
    method,
    headers,
    body,
    redirect: 'manual',
  })
  const text = await r.text()
  assert.equal(
    r.status,
    status,
    method +
      ' ' +
      path.split('/')[1] +
      ' ' +
      r.status +
      ' ' +
      text.slice(0, 200),
  )
  return { text, headers: r.headers }
}
const api = async (path, data, token, status) => {
  const { text } = await call(
    '/api/v1/' + path,
    data ? 'POST' : 'GET',
    data ? JSON.stringify(data) : undefined,
    {
      'content-type': 'application/json',
      origin: base,
      ...(token ? { authorization: 'Bearer ' + token } : {}),
    },
    status,
  )
  return JSON.parse(text)
}
if (process.argv[2] === 'restart') {
  const { token } = await api('login', { ...creds, mobile: true })
  assert.equal((await api('events', null, token))[0].title, 'Climbing updated')
  assert.equal(
    (await api('state', null, token)).user.displayName,
    'Alex Example',
  )
  console.log('Restart persistence passed')
  process.exit(0)
}
const setupResponse = await call('/api/v1/setup')
assert.match(setupResponse.headers.get('cache-control'), /no-store/)
assert.equal(JSON.parse(setupResponse.text).required, true)
await api('state', null, null, 401)
await call('/api/v1/login', 'POST', '{}', { 'content-type': 'text/plain' }, 415)
await call(
  '/api/v1/login',
  'POST',
  '{}',
  {
    'content-type': 'application/json',
    'x-kalendae': 'android',
    origin: 'https://other.invalid',
  },
  403,
)
await call(
  '/api/v1/events',
  'POST',
  '{',
  {
    'content-type': 'application/json',
    origin: base,
  },
  400,
)
await api('setup', { ...creds, setupToken: process.env.SETUP_TOKEN })
await api('setup', { ...creds, setupToken: process.env.SETUP_TOKEN }, null, 409)
const { token, id } = await api('login', { ...creds, mobile: true })
const calendarId = (await api('state', null, token)).calendars[0].id
await api('missing-endpoint', null, token, 404)
const sampleIcs = [
  'BEGIN:VCALENDAR',
  'VERSION:2.0',
  'BEGIN:VEVENT',
  'UID:preview-only',
  'DTSTART;VALUE=DATE:20270501',
  'DTEND;VALUE=DATE:20270502',
  'SUMMARY:Test',
  'END:VEVENT',
  'END:VCALENDAR',
  '',
].join('\r\n')
await api('import', { ics: sampleIcs }, null, 401)
await api('import', { ics: 'invalid' }, token, 400)
const preview = await api('import', { ics: sampleIcs }, token)
assert.equal(preview.events[0].uid, 'preview-only')
assert.equal(preview.events[0].data.start, '2027-05-01')
assert.equal(
  (await api('events', null, token)).some((e) => e.uid === 'preview-only'),
  false,
)
const defaults = {
  hour: 8,
  minutes: 45,
  reminders: [15],
  sunday: true,
  ampm: false,
  weekNumbers: true,
}
await api('preferences', { ...defaults, hour: 24 }, token, 400)
await api('preferences', defaults, token)
assert.deepEqual((await api('sync', {}, token)).user.preferences, defaults)
const profile = {
  displayName: '  Alex Example  ',
  avatarColor: '#008577',
  admin: false,
}
await api('profile', profile, null, 401)
await api('profile', { ...profile, displayName: 'x'.repeat(65) }, token, 400)
await api('profile', { ...profile, avatarColor: 'wrong' }, token, 400)
await api('profile', profile, token)
const account = (await api('state', null, token)).user
assert.equal(account.displayName, 'Alex Example')
assert.equal(account.avatarColor, '#008577')
assert.equal(account.name, creds.name)
assert.equal(account.admin, true)
const event = {
  opId: crypto.randomUUID(),
  id: crypto.randomUUID(),
  calendarId,
  kind: 'create',
  changes: {
    title: 'Climbing',
    start: '2026-12-21T18:30:00',
    end: '2026-12-21T20:00:00',
    zone: 'Europe/Berlin',
  },
}
const emptyPull = await api('sync', {}, token)
assert.equal(emptyPull.reset, true)
const first = await api('events', event, token)
const deltaPull = await api('sync', { cursor: emptyPull.cursor }, token)
assert.equal(deltaPull.reset, false)
assert.equal(deltaPull.events[0].id, first.id)
assert.deepEqual(
  (await api('sync', { cursor: deltaPull.cursor }, token)).events,
  [],
)
assert.equal((await api('events', event, token)).rev, first.rev)
console.log('Bootstrap, login and idempotent REST write passed')
const { token: pw } = await api('passwords', { label: 'Thunderbird' }, token)
const dav = {
  authorization: 'Basic ' + Buffer.from('alex:' + pw).toString('base64'),
}
const home = '/dav/calendars/' + id + '/',
  dir = home + calendarId + '/',
  file = dir + event.id + '.ics'
assert.equal(
  (await call('/.well-known/caldav', 'GET', undefined, {}, 301)).headers.get(
    'location',
  ),
  '/dav/',
)
for (const [path, needle] of [
  ['/dav/', home],
  [home, dir],
  [dir, file],
]) {
  const res = await call(path, 'PROPFIND', '', { ...dav, depth: '1' }, 207)
  assert.ok(res.text.includes(needle), res.text.slice(0, 200))
}
const { text, headers } = await call(file, 'GET', undefined, dav)
assert.match(text, /BEGIN:VTIMEZONE/)
assert.match(text, /TZID:Europe\/Berlin/)
const put = {
  ...dav,
  'If-Match': headers.get('ETag'),
  'content-type': 'text/calendar',
}
await call(
  file,
  'PUT',
  text.replace('SUMMARY:Climbing', 'SUMMARY:Climbing updated'),
  put,
  204,
)
await call(file, 'PUT', text, put, 412)
const query =
  '<c:calendar-query xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:d="DAV:"><d:prop><d:getetag/><c:calendar-data/></d:prop><c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VEVENT"><c:time-range start="20261201T000000Z" end="20270101T000000Z"/></c:comp-filter></c:comp-filter></c:filter></c:calendar-query>'
assert.match(
  (await call(dir, 'REPORT', query, dav, 207)).text,
  /SUMMARY:Climbing updated/,
)
const rows = await api('events', null, token)
assert.equal(rows.length, 1)
assert.equal(rows[0].title, 'Climbing updated')
assert.notEqual(rows[0].rev, first.rev)
console.log(
  'DAV discovery, conditional write, stale ETag, REPORT and REST round trip passed',
)
const { url } = await api('feeds', { calendarId }, token)
assert.match((await call(new URL(url).pathname)).text, /Climbing updated/)
const key = (await api('access', null, token)).feeds[0].key
await api('revoke', { key }, token)
await call(new URL(url).pathname, 'GET', undefined, {}, 404)
const other = { ...creds, name: 'sam' }
await api('users', other, token)
const sam = (await api('login', { ...other, mobile: true })).token
assert.equal((await api('events', null, sam)).length, 0)
const change = (kind) => ({ ...event, opId: crypto.randomUUID(), kind })
await api('events', change('update'), sam, 404)
await api('share', { calendarId, name: 'sam', role: 'viewer' }, token)
await api('events', change('update'), sam, 403)
await api('events', change('delete'), token)
await api('events', change('update'), token, 410)
assert.equal((await api('state', null, sam)).user.displayName, '')
const notifications = (await api('state', null, sam)).inbox
assert.equal(notifications.length, 1)
assert.ok(notifications[0].removed)
assert.equal((await api('state', null, token)).inbox.length, 0)
await api('dismiss', { rev: notifications[0].rev }, sam)
assert.equal((await api('state', null, sam)).inbox.length, 0)
await api('events', change('restore'), token)
assert.equal((await api('events', null, sam)).length, 1)
await api('share', { calendarId, name: 'sam', role: 'editor' }, token)
const edits = ['Climbing together', 'Late workout'].map((title) => ({
  ...change('update'),
  changes: { title },
}))
const samEdit = await api('events', edits[0], sam)
const lastEdit = await api('events', edits[1], token)
assert.equal(lastEdit.title, 'Late workout')
// Retry a previously committed partner edit as if its reply was lost.
for (let i = 0; i < 2; i++) {
  const echoed = await api('events', edits[0], sam)
  assert.equal(echoed.rev, lastEdit.rev)
  assert.equal(echoed.title, lastEdit.title)
}
assert.equal((await api('state', null, token)).inbox.length, 1)
const history = await api('history?id=' + event.id, null, token)
assert.match(
  history.find((h) => h.rev === samEdit.rev).ics,
  /Climbing together/,
)
const previous = history.find((h) => h.ics.includes('SUMMARY:Climbing updated'))
const restored = await api(
  'events',
  { ...change('restore'), version: previous.rev },
  token,
)
assert.equal(restored.title, 'Climbing updated')
assert.equal(restored.uid, first.uid)
console.log('Overlapping edits, lost replies and version recovery passed')
await api('share', { calendarId, name: 'sam', role: 'remove' }, token)
assert.equal((await api('events', null, sam)).length, 0)
console.log('Feed revocation, privacy, sharing, stale edit and recovery passed')
if (!process.argv[2]) {
  const sub = await api(
    'subscribe',
    {
      type: 'holidays',
      country: 'DE',
      region: 'BE',
      lang: 'de',
      name: 'Feiertage',
    },
    token,
  )
  assert.ok(sub.count > 20)
  await api(
    'events',
    { ...change('create'), id: crypto.randomUUID(), calendarId: sub.id },
    token,
    403,
  )
  await api('refresh', { id: sub.id }, token)
  await api('unsubscribe', { id: sub.id }, token)
  console.log(
    'Holiday subscription, read-only permissions, refresh and removal passed',
  )
}
const syncBody = (cursor = '') =>
  '<d:sync-collection xmlns:d="DAV:"><d:sync-token>' +
  cursor +
  '</d:sync-token><d:sync-level>1</d:sync-level><d:prop><d:getetag/></d:prop></d:sync-collection>'
const cursorOf = (s) => s.match(/<d:sync-token>([^<]+)<\/d:sync-token>/)[1]
const oldToken = cursorOf(
  (await call(dir, 'REPORT', syncBody(), dav, 207)).text,
)
const newFile = dir + 'from-dav.ics'
const create = text.replace(/UID:[^\r\n]+/, 'UID:second@testing.invalid')
await call(newFile, 'PUT', create, { ...dav, 'If-None-Match': '*' }, 201)
await call(newFile, 'PUT', create, { ...dav, 'If-None-Match': '*' }, 412)
const delta = (await call(dir, 'REPORT', syncBody(oldToken), dav, 207)).text
assert.ok(delta.includes(newFile) && !delta.includes(file))
const multi =
  '<c:calendar-multiget xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav"><d:prop><d:getetag/><c:calendar-data/></d:prop><d:href>' +
  newFile +
  '</d:href></c:calendar-multiget>'
assert.match(
  (await call(dir, 'REPORT', multi, dav, 207)).text,
  /UID:second@testing.invalid/,
)
await call(newFile, 'DELETE', undefined, dav, 204)
assert.match(
  (await call(dir, 'REPORT', syncBody(cursorOf(delta)), dav, 207)).text,
  /404 Not Found/,
)
const device = (await api('access', null, token)).current
assert.ok(device.created && device.seen)
await api('sessions', { key: device.key, label: 'Test phone' }, sam, 404)
await api('sessions', { key: device.key, label: 'Test phone' }, token)
assert.equal((await api('access', null, token)).current.label, 'Test phone')
await api('sessions', { others: true }, token)
await call(file, 'GET', undefined, dav)
const davKey = (await api('access', null, token)).sessions.find(
  (x) => x.kind === 'dav',
).key
await api('revoke', { key: davKey }, token)
await call(file, 'GET', undefined, dav, 401)
console.log(
  'DAV create, incremental sync, multiget, delete and app password revocation passed',
)

const second = await api('login', { ...creds, mobile: true })
const audit = (await api('access', null, token)).activity
assert.ok(audit.some((r) => r.action === 'othersEnded'))
assert.ok(audit.some((r) => r.action === 'accessEnded' && r.kind === 'dav'))
assert.ok(
  audit.every((row) => Object.keys(row).sort().join(',') === 'action,at,kind'),
)
assert.ok(
  !(await api('access', null, sam)).activity.some(
    (r) => r.action === 'othersEnded',
  ),
)
const currentPassword = creds.password
const newPassword = 'temporary-test-change'
await api('password', { currentPassword, newPassword }, null, 401)
await api('password', { currentPassword: 'wrong', newPassword }, token, 403)
await api('password', { currentPassword, newPassword: 'short' }, token, 400)
await api('password', { currentPassword, newPassword }, token)
await api('state', null, second.token, 401)
await api('login', creds, null, 401)
await api('login', { name: creds.name, password: newPassword })
await api(
  'password',
  { currentPassword: newPassword, newPassword: currentPassword },
  token,
)
console.log(
  'Password verification, rotation and other-session revocation passed',
)

{
  const token = sam
  const calendarId = (await api('state', null, token)).calendars[0].id
  const target = await api(
    'calendars',
    { name: 'Destination', color: '#113355' },
    token,
  )
  const series = await api(
    'events',
    {
      ...event,
      calendarId,
      opId: crypto.randomUUID(),
      id: crypto.randomUUID(),
      changes: { ...event.changes, rule: 'FREQ=WEEKLY;COUNT=4' },
    },
    token,
  )
  const split = {
    opId: crypto.randomUUID(),
    calendarId,
    id: series.id,
    kind: 'update',
    expectedRev: series.rev,
    futureFrom: '2027-01-04',
    changes: { title: 'Later' },
  }
  const earlier = await api('events', split, token)
  assert.match(earlier.rule, /COUNT=2/)
  assert.equal((await api('events', split, token)).rev, earlier.rev)
  const move = {
    ...split,
    opId: crypto.randomUUID(),
    futureFrom: undefined,
    moveTo: target.id,
    changes: {},
  }
  await api('events', move, token, 409)
  move.expectedRev = earlier.rev
  await api('events', { ...move, moveTo: event.calendarId }, token, 404)
  assert.equal(
    (await api('events', null, token)).find((e) => e.id === earlier.id).rev,
    earlier.rev,
  )
  await api('events', move, token)
  await api('events', move, token)
  const matches = (await api('events', null, token)).filter(
    (e) => e.uid === series.uid && !e.deleted,
  )
  assert.equal(matches.length, 1)
  assert.equal(matches[0].calendarId, target.id)
  const paged = []
  let cursor
  do {
    const page = await api('sync', { limit: 1, cursor }, token)
    assert.ok(page.events.length <= 1)
    paged.push(...page.events)
    cursor = page.more ? page.cursor : null
  } while (cursor)
  assert.deepEqual(
    paged.map((e) => e.id),
    (await api('state', null, token)).events.map((e) => e.id),
  )
  console.log('Pagination, split, stale move and replay passed')
}
await api('admin', null, sam, 403)
const members = (await api('admin', null, token)).users
const member = members.find((u) => u.name === 'sam')
assert.deepEqual(Object.keys(member).sort(), [
  'admin',
  'disabled',
  'id',
  'name',
])
await api('admin', { id: member.id, disabled: true }, sam, 403)
await api(
  'admin',
  { id: members.find((u) => u.admin).id, disabled: true },
  token,
  404,
)
await api('admin', { id: member.id, disabled: true }, token)
await api('state', null, sam, 401)
await api('admin', { id: member.id, disabled: false }, token)
console.log('Household access and revocation passed')
