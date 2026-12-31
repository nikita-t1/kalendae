import { DateTime } from 'luxon'
import { occurrences, type Entry } from './calendar.ts'

// Compare instants with exclusive ends. Expand each series once per save.
export function overlaps(draft: Entry, events: Entry[], anchor: string) {
  const first = DateTime.fromISO(draft.start, {
    zone: draft.zone || 'local',
  }).toLocal()
  const last = DateTime.fromISO(draft.end, {
    zone: draft.zone || 'local',
  }).toLocal()
  const from = draft.rule
    ? DateTime.max(first, DateTime.fromISO(anchor).startOf('day'))
    : first
  const until = draft.rule ? from.plus({ days: 366 }) : last
  const slots = occurrences(draft, from, until).sort(
    (a, b) => a.a.toMillis() - b.a.toMillis(),
  )
  const matches: { title: string; at: DateTime }[] = []
  for (const event of events) {
    if (event.deleted || draft.id === event.id) continue
    const other = occurrences(event, from, until).sort(
      (a, b) => a.a.toMillis() - b.a.toMillis(),
    )
    let index = 0
    for (const slot of other) {
      while (index < slots.length && slots[index]!.b <= slot.a) index++
      if (index === slots.length) break
      if (slots[index]!.a < slot.b) {
        matches.push({
          title: slot.title,
          at: DateTime.max(slot.a, slots[index]!.a),
        })
        break
      }
    }
  }
  return matches.sort((a, b) => a.at.toMillis() - b.at.toMillis())
}
