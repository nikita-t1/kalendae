import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { DateTime } from 'luxon'
import {
  splitCalendar,
  combine,
  editEvent,
  occurrences,
  fields,
} from '../shared/calendar.ts'
const fixture = (n: string) =>
  readFileSync('../docs/handoff/fixtures/' + n, 'utf8')
const expected = JSON.parse(fixture('expected.json'))
const dt = (s: string) => DateTime.fromISO(s, { zone: expected.zone })
const expand = (e: any) =>
  occurrences({ ...e, ...e.data }, dt(expected.range[0]), dt(expected.range[1]))
    .map((o) => o.a.toISO()?.slice(0, 16))
    .sort()
test('UTC, DST, EXDATE, moved instance and all-day survive export', () => {
  const rows = splitCalendar(combine(splitCalendar(fixture('recurrence.ics'))))
  assert.equal(rows.length, 2)
  assert.deepEqual(expand(rows[0]), expected.weeklyStartsLocal)
  assert.deepEqual(expand(rows[1]), ['2026-03-29T00:00'])
})
test('Berlin wall clock and alarms', () => {
  const e = editEvent(
    'abc',
    fields.parse({
      title: 'Ä, test',
      start: '2026-03-23T09:00:00',
      end: '2026-03-23T10:00:00',
      zone: 'Europe/Berlin',
      rule: 'FREQ=WEEKLY;COUNT=2',
      reminders: [15],
    }),
  )
  assert.equal(e.data.zone, 'Europe/Berlin')
  assert.deepEqual(e.data.reminders, [15])
  assert.deepEqual(expand(e), ['2026-03-23T09:00', '2026-03-30T09:00'])
})

import { splitSeries } from '../shared/calendar.ts'
test('a split preserves earlier dates and remaining count', () => {
  const e = editEvent(
    'a',
    fields.parse({
      title: 'Before',
      start: '2026-03-20',
      end: '2026-03-21',
      rule: 'FREQ=WEEKLY;COUNT=5',
    }),
  )
  const { past, future } = splitSeries(
    e.ics,
    '2026-04-03',
    { ...e.data, title: 'After' },
    'b',
  )
  assert.equal(past.data.rule, 'FREQ=WEEKLY;COUNT=2')
  assert.equal(future.data.rule, 'FREQ=WEEKLY;COUNT=3')
  assert.equal(future.data.end, '2026-04-04')
  assert.equal(future.uid, 'b')
  assert.throws(() => splitSeries(e.ics, '2026-04-02', e.data, 'b'))
  const complex = splitCalendar(fixture('recurrence.ics'))[0]!
  assert.throws(() => splitSeries(complex.ics, '2026-04-03', complex.data, 'b'))
})

test('future edits partition recurring overrides without duplicating them', () => {
  const source = splitCalendar(fixture('recurrence.ics'))[0]!
  const { past, future } = splitSeries(
    source.ics,
    '2026-03-30',
    { ...source.data, title: 'Updated' },
    'future',
  )
  assert.equal(past.data.exceptions.length, 0)
  assert.deepEqual(future.data.exceptions, source.data.exceptions)
  assert.deepEqual(
    [...expand(past), ...expand(future)],
    expected.weeklyStartsLocal,
  )
  assert.equal(future.ics.match(/UID:future/g)?.length, 2)
  assert.throws(() => splitSeries(source.ics, '2026-04-06', source.data, 'bad'))
  assert.throws(() =>
    splitSeries(source.ics, '2026-03-30', { ...source.data, rule: '' }, 'bad'),
  )
})
