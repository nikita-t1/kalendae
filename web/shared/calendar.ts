import ICAL from 'ical.js'
import { DateTime } from 'luxon'
import { z } from 'zod'
export const fields = z.object({
  title: z.string().trim().min(1).max(500),
  start: z.string().max(19),
  end: z.string().max(19),
  zone: z.string().max(100).default('UTC'),
  notes: z.string().max(50000).default(''),
  location: z.string().max(500).default(''),
  url: z
    .string()
    .regex(/^(https?:\/\/[^\s]+)?$/)
    .max(2000)
    .default(''),
  rule: z.string().max(500).default(''),
  reminders: z.array(z.number().int().min(0).max(525600)).max(8).default([]),
})
export type Fields = z.infer<typeof fields>
export type Entry = Fields & {
  id: string
  calendarId: string
  uid: string
  rev: string
  ics: string
  deleted?: string | null
  pending?: boolean
}
export type Calendar = {
  source?: string | null
  failed?: boolean | null
  checked?: string | null
  id: string
  name: string
  color: string
  role: string
}
const stamp = (t: DateTime) => t.toFormat("yyyy-MM-dd'T'HH:mm:ss")
function check(f: Fields) {
  const day = f.start.length === 10
  const a = DateTime.fromISO(f.start, { zone: f.zone || 'UTC' }),
    b = DateTime.fromISO(f.end, { zone: f.zone || 'UTC' })
  if (
    !a.isValid ||
    !b.isValid ||
    b <= a ||
    (day
      ? a.toISODate() !== f.start || b.toISODate() !== f.end
      : stamp(a) !== f.start || stamp(b) !== f.end)
  )
    throw Error('Invalid event interval')
  if (f.rule) {
    const rule = ICAL.Recur.fromString(f.rule)
    if (
      !['DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY'].includes(rule.freq) ||
      rule.interval < 1 ||
      rule.interval > 1000 ||
      /BY(HOUR|MINUTE|SECOND)/i.test(f.rule) ||
      (rule.count && rule.count > 50000)
    )
      throw Error('Unsupported recurrence')
  }
  return f
}
export function fresh() {
  const c = new ICAL.Component('vcalendar')
  c.addPropertyWithValue('version', '2.0')
  c.addPropertyWithValue('prodid', '-//kalendae//Calendar//EN')
  return c
}
export function parseCalendar(raw: string) {
  if (
    raw.length > 1500000 ||
    !/^BEGIN:VCALENDAR\r?\n/i.test(raw) ||
    /\0/.test(raw)
  )
    throw Error('Invalid calendar')
  const c = new ICAL.Component(ICAL.parse(raw))
  if (
    c.name !== 'vcalendar' ||
    c.hasProperty('method') ||
    c
      .getAllSubcomponents()
      .some((x) => !['vevent', 'vtimezone'].includes(x.name))
  )
    throw Error('VEVENT only')
  return c
}
const master = (c: ICAL.Component) =>
  c.getAllSubcomponents('vevent').find((e) => !e.hasProperty('recurrence-id'))!
const val = (c: ICAL.Component, n: string) =>
  String(c.getFirstPropertyValue(n) ?? '')
function extract(c: ICAL.Component): Fields {
  const e = new ICAL.Event(c),
    t = e.startDate
  const zone = t.isDate
    ? ''
    : t.toString().endsWith('Z')
      ? 'UTC'
      : String(c.getFirstProperty('dtstart')?.getParameter('tzid') || '')
  const reminders = c
    .getAllSubcomponents('valarm')
    .map((a) => a.getFirstPropertyValue('trigger'))
    .filter((v) => v instanceof ICAL.Duration)
    .map((v) => -v.toSeconds() / 60)
    .filter((v) => v >= 0)
  return check(
    fields.parse({
      start: t.toString().replace(/Z$/, ''),
      end: e.endDate.toString().replace(/Z$/, ''),
      zone,
      title: val(c, 'summary') || 'Untitled',
      notes: val(c, 'description'),
      location: val(c, 'location'),
      url: val(c, 'url'),
      rule: val(c, 'rrule'),
      reminders,
    }),
  )
}
export function readEvent(raw: string) {
  const c = parseCalendar(raw),
    m = master(c)
  if (!m) throw Error('Missing master')
  const uid = z.string().min(1).max(512).parse(val(m, 'uid'))
  const events = c.getAllSubcomponents('vevent')
  if (
    events.length > 512 ||
    events.some(
      (e) =>
        val(e, 'uid') !== uid || (e !== m && !e.hasProperty('recurrence-id')),
    )
  )
    throw Error('One series per object')
  // Mobile clients expand the master in civil time using these overrides.
  const key = (value: unknown) => String(value).replace(/Z$/, '')
  const exceptions: Array<{ original: string } & Partial<Fields>> = []
  for (const p of m.getAllProperties('exdate')) {
    for (const d of p.getValues()) exceptions.push({ original: key(d) })
  }
  for (const e of events) {
    if (e !== m)
      exceptions.push({
        original: key(val(e, 'recurrence-id')),
        ...(val(e, 'status') === 'CANCELLED' ? {} : extract(e)),
      })
  }
  return {
    uid,
    data: { ...extract(m), exceptions },
    ics: c.toString() + '\r\n',
  }
}
export function editEvent(uid: string, input: Fields, previous?: string) {
  const f = check(fields.parse(input))
  const c = previous ? parseCalendar(previous) : fresh()
  const m = previous ? master(c) : new ICAL.Component('vevent')
  if (!previous) c.addSubcomponent(m)
  const before = previous ? extract(m) : null
  m.updatePropertyWithValue('uid', uid)
  m.updatePropertyWithValue('dtstamp', ICAL.Time.fromJSDate(new Date(), true))
  m.updatePropertyWithValue('sequence', Number(val(m, 'sequence') || 0) + 1)
  for (const [name, value] of Object.entries({
    summary: f.title,
    description: f.notes,
    location: f.location,
    url: f.url,
  })) {
    if (value) m.updatePropertyWithValue(name, value)
    else m.removeAllProperties(name)
  }
  if (
    !before ||
    before.start !== f.start ||
    before.end !== f.end ||
    before.zone !== f.zone
  ) {
    m.removeAllProperties('duration')
    for (const [k, v] of [
      ['dtstart', f.start],
      ['dtend', f.end],
    ] as const) {
      m.removeAllProperties(k)
      const p = m.addPropertyWithValue(
        k,
        ICAL.Time.fromString(
          v + (v.length > 10 && f.zone === 'UTC' ? 'Z' : ''),
          null,
        ),
      )
      if (v.length > 10 && f.zone && f.zone !== 'UTC')
        p.setParameter('tzid', f.zone)
    }
  }
  if (before?.rule !== f.rule) {
    m.removeAllProperties('rrule')
    if (f.rule) m.addPropertyWithValue('rrule', ICAL.Recur.fromString(f.rule))
  }
  if (JSON.stringify(before?.reminders) !== JSON.stringify(f.reminders)) {
    m.removeAllSubcomponents('valarm')
    for (const minutes of f.reminders) {
      const a = new ICAL.Component('valarm')
      a.addPropertyWithValue('action', 'DISPLAY')
      a.addPropertyWithValue('description', f.title)
      a.addPropertyWithValue(
        'trigger',
        ICAL.Duration.fromSeconds(-60 * minutes),
      )
      m.addSubcomponent(a)
    }
  }
  return readEvent(c.toString())
}
export function splitCalendar(raw: string) {
  const c = parseCalendar(raw),
    groups = new Map<string, ICAL.Component>()
  const zones = c.getAllSubcomponents('vtimezone')
  const zoneSize = zones.reduce((n, z) => n + z.toString().length, 0)
  for (const e of c.getAllSubcomponents('vevent')) {
    const uid = val(e, 'uid')
    if (!groups.has(uid)) {
      if ((groups.size + 1) * zoneSize > 12_000_000)
        throw Error('Too much timezone data')
      const g = fresh()
      for (const tz of zones) g.addSubcomponent(new ICAL.Component(tz.toJSON()))
      groups.set(uid, g)
    }
    groups.get(uid)!.addSubcomponent(new ICAL.Component(e.toJSON()))
  }
  return [...groups.values()].map((g) => readEvent(g.toString()))
}
export function combine(rows: { ics: string }[]) {
  const c = fresh(),
    zones = new Set<string>()
  for (const row of rows) {
    for (const x of parseCalendar(row.ics).getAllSubcomponents()) {
      if (x.name === 'vtimezone') {
        const key = val(x, 'tzid')
        if (zones.has(key)) continue
        zones.add(key)
      }
      c.addSubcomponent(new ICAL.Component(x.toJSON()))
    }
  }
  return c.toString() + '\r\n'
}
// Iterate in civil time so a 9am meeting stays at 9am across DST.
export function occurrences(resource: Entry, from: DateTime, to: DateTime) {
  const result: (Entry & { a: DateTime; b: DateTime; day: boolean })[] = []
  function emit(f: Fields, start = f.start) {
    const day = f.start.length === 10,
      zone = day || !f.zone ? from.zoneName! : f.zone
    const a = DateTime.fromISO(start, { zone })
    const first = DateTime.fromISO(f.start, { zone }),
      last = DateTime.fromISO(f.end, { zone })
    const b = day
      ? a.plus({ days: last.diff(first, 'days').days })
      : a.plus(last.diff(first))
    if (a < to && b > from)
      result.push({
        ...resource,
        ...f,
        a: a.setZone(from.zoneName!),
        b: b.setZone(from.zoneName!),
        day,
      })
  }
  if (
    !resource.rule &&
    !/\n(RDATE|RECURRENCE-ID|STATUS:CANCELLED)/i.test(resource.ics)
  ) {
    emit(resource)
    return result
  }
  const c = parseCalendar(resource.ics),
    m = master(c),
    excluded = new Set<string>()
  if (val(m, 'status') === 'CANCELLED') return result
  for (const x of c.getAllSubcomponents('vevent')) {
    if (x === m) continue
    excluded.add(val(x, 'recurrence-id'))
    if (val(x, 'status') !== 'CANCELLED') emit(extract(x))
  }
  const it = new ICAL.Event(m).iterator()
  for (let n = 0; n < 50000; n++) {
    const t = it.next()
    if (!t) break
    const key = t.toString(),
      start = key.replace(/Z$/, '')
    if (start.slice(0, 10) > to.plus({ days: 2 }).toISODate()!) break
    if (!excluded.has(key)) emit(resource, start)
  }
  return result
}

// Partition by the original recurrence date, even if an override was moved
// across the boundary. Preserve the parameters on multi-value EXDATE lines.
function seriesPart(raw: string, day: string, future: boolean, uid: string) {
  const calendar = parseCalendar(raw)
  const base = master(calendar)
  const belongs = (value: unknown) =>
    String(value).slice(0, 10) >= day === future
  const zone = base.getFirstProperty('dtstart')?.getParameter('tzid')
  const utc = val(base, 'dtstart').endsWith('Z')
  function compatible(prop: ICAL.Property) {
    if (
      prop.getParameter('tzid') !== zone ||
      prop.getParameter('range') ||
      prop.getValues().some((value) => String(value).endsWith('Z') !== utc)
    )
      throw Error('Unsupported recurrence reference')
  }
  for (const property of [...base.getAllProperties('exdate')]) {
    compatible(property)
    const dates = property.getValues().filter(belongs)
    if (dates.length) property.setValues(dates)
    else base.removeProperty(property)
  }
  for (const event of [...calendar.getAllSubcomponents('vevent')]) {
    if (event === base) continue
    const recurrence = event.getFirstProperty('recurrence-id')!
    compatible(recurrence)
    if (!belongs(recurrence.getFirstValue())) calendar.removeSubcomponent(event)
    else event.updatePropertyWithValue('uid', uid)
  }
  return calendar.toString()
}

export function splitSeries(
  raw: string,
  day: string,
  patch: Fields,
  uid: string,
) {
  const { data, uid: original } = readEvent(raw)
  const m = master(parseCalendar(raw))
  if (
    (data.exceptions.length &&
      (patch.start !== data.start ||
        patch.rule !== data.rule ||
        patch.zone !== data.zone ||
        data.exceptions.some((e) => e.original.slice(0, 10) === day))) ||
    m.hasProperty('rdate') ||
    m.hasProperty('exrule') ||
    m.getAllProperties('rrule').length !== 1 ||
    !DateTime.fromISO(day).isValid
  )
    throw Error('Unsupported split')
  const rule = ICAL.Recur.fromString(data.rule)
  const iterator = rule.iterator(new ICAL.Event(m).startDate)
  for (let i = 0; i < 50000; i++) {
    const next = iterator.next()
    if (!next) break
    const key = next.toString().slice(0, 10)
    if (key < day) continue
    if (!i || key !== day) break
    const days = DateTime.fromISO(day, { zone: 'utc' }).diff(
      DateTime.fromISO(data.start.slice(0, 10), { zone: 'utc' }),
      'days',
    ).days
    const shift = (s: string) =>
      DateTime.fromISO(s, { zone: 'utc' }).plus({ days }).toISODate()! +
      s.slice(10)
    const count = rule.count
    if (count) rule.count = count - i
    const future = editEvent(
      uid,
      {
        ...patch,
        start: shift(patch.start),
        end: shift(patch.end),
        rule: patch.rule === data.rule ? rule.toString() : patch.rule,
      },
      seriesPart(raw, day, true, uid),
    )
    rule.count = i
    rule.until = null
    return {
      past: editEvent(
        original,
        { ...data, rule: rule.toString() },
        seriesPart(raw, day, false, original),
      ),
      future,
    }
  }
  throw Error('Choose a later occurrence')
}
