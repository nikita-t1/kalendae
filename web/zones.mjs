// Bundle the provider's local data at build time. Nitro only needs the map.
import { writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
const req = createRequire(import.meta.url)
const zones = req('@touch4it/ical-timezones/zones.js')
const { getVtimezoneComponent } = req('@touch4it/ical-timezones')
const data = {}
for (const tz of Object.keys(zones)) {
  const block = getVtimezoneComponent(tz)
  if (block)
    data[tz] = block
      .replace(/^TZURL:.*\r?\n/m, '')
      .trim()
      .replace(/\r?\n/g, '\r\n')
}
writeFileSync(
  new URL('./server/zones.json', import.meta.url),
  JSON.stringify(data),
)
