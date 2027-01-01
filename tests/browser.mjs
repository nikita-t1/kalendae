// Run against the disposable service test seed, with Playwright installed.
import { chromium } from 'playwright'
import assert from 'node:assert/strict'
assert.ok(
  ['localhost', '127.0.0.1'].includes(new URL(process.env.APP_URL).hostname),
)
const browser = await chromium.launch({
  executablePath: process.env.CHROMIUM_PATH,
})
try {
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    timezoneId: 'Europe/Berlin',
  })
  let p = await context.newPage()
  p.setDefaultTimeout(6000)
  p.on('pageerror', (err) => console.log('ERROR', err.message))
  p.on('console', (m) => {
    if (m.type() === 'error') console.log(m.text().slice(0, 200))
  })
  await context.clock.setFixedTime(new Date('2026-12-21T09:00:00Z'))
  await p.goto(process.env.APP_URL)
  await p.locator('input[autocomplete=username]').fill('alex')
  await p.locator('.welcome h1 img').evaluate((image) => image.decode())
  await p.locator('input[type=password]').fill('test-password-only')
  await p.getByText('Sign in', { exact: true }).last().click()
  await p.locator('.new').waitFor()
  await p.keyboard.press('Control+k')
  assert.equal(await p.locator('header .search input').evaluate(input=>document.activeElement===input),true)
  await p.locator('header .search input').fill('unique search fixture')
  await p.locator('.listing').waitFor()
  await p.locator('header .search button').click()
  await p.locator('.listing').waitFor({state:'hidden'})
  const rail = p.locator('aside')
  const toggle = rail.getByRole('button', { name: 'Toggle sidebar' })
  const width = async () => (await rail.boundingBox()).width
  const expandedWidth = await width()
  await toggle.click()
  assert.ok((await width()) < expandedWidth)
  await toggle.click()
  assert.equal(await width(), expandedWidth)
  await p.evaluate(async () => {
    const api = async (path, data) =>
      (
        await fetch('/api/v1/' + path, {
          method: data ? 'POST' : 'GET',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify(data),
        })
      ).json()
    const { calendars, events } = await api('state')
    const cals = [
      calendars[0],
      await api('calendars', { name: 'Work', color: '#60acfa' }),
      await api('calendars', { name: 'Together', color: '#ff9d67' }),
      await api('calendars', { name: 'Holidays', color: '#ae78dd' }),
    ]
    await api('calendars', { ...cals[0], color: '#74c67a' })
    await api('events', {
      calendarId: cals[0].id,
      id: events.find((e) => !e.deleted).id,
      opId: crypto.randomUUID(),
      kind: 'delete',
    })
    for (const [d, c, title, hour] of [
      [4, 1, 'Design review'],
      [5, 0, 'Hike'],
      [8, 1, '1:1 with Alex'],
      [10, 2, 'Book club'],
      [13, 2, 'Birthday'],
      [14, 3, 'Flight to Oia'],
      [16, 0, 'Gym'],
      [18, 1, 'Release'],
      [21, 1, 'Team call', 9],
      [21, 0, 'Lunch with Sam', 13],
      [21, 2, 'Climbing', 18],
      [24, 2, 'Buy gifts'],
      [25, 3, 'Christmas'],
      [26, 0, 'Family lunch'],
      [29, 1, 'Plan January'],
      [31, 2, 'NYE'],
    ]) {
      const time = '2026-12-' + String(d).padStart(2, '0') + 'T'
      await api('events', {
        id: crypto.randomUUID(),
        opId: crypto.randomUUID(),
        calendarId: cals[c].id,
        kind: 'create',
        changes: {
          title,
          start:
            time +
            String(hour || 11).padStart(2, '0') +
            (hour === 18 ? ':30:00' : ':00:00'),
          end:
            time +
            (hour === 18
              ? '20:00:00'
              : hour === 9
                ? '09:30:00'
                : (hour || 11) + 1 + ':00:00'),
          zone: 'Europe/Berlin',
        },
      })
    }
    await navigator.serviceWorker.ready
  })
  await p.reload()
  await p.getByText('Lunch with Sam', { exact: true }).last().waitFor()
  assert.equal(await p.locator('.card').count(), 3)
  assert.equal(await p.locator('.card img').count(), 3)
  await p.getByRole('button', { name: 'Next day' }).click()
  await p.getByText('No events for this day').waitFor()
  await p.getByRole('button', { name: 'Previous day' }).click()
  const columns = (selector) => p.locator(selector).evaluate(el=>getComputedStyle(el).gridTemplateColumns.split(' ').length)
  assert.equal(await columns('.month'), 7)
  assert.equal(await columns('.content'), 2)
  await p.setViewportSize({width:980,height:800})
  assert.equal(await columns('.content'), 2)
  await p.setViewportSize({width:1440,height:900})
  await p.locator('.heading').hover()
  await p.screenshot({ path: (process.env.OUTPUT_DIR || '.') + '/desktop.png' })
  await p.setViewportSize({ width: 390, height: 844 })
  // Resize can leave the desktop color transition running during a screenshot.
  const dayCell = p.locator('.cell:not(.outside):not(.selected)').first()
  await dayCell.hover()
  await p.screenshot({ animations: 'disabled', path: (process.env.OUTPUT_DIR || '.') + '/phone.png' })
  assert.equal(await dayCell.evaluate(el => getComputedStyle(el).backgroundColor), 'rgba(0, 0, 0, 0)')
  assert.equal(await dayCell.locator('.number').evaluate(el => getComputedStyle(el).color), 'rgb(255, 255, 255)')
  assert.equal(await p.locator('.selected .number').evaluate(el => getComputedStyle(el).backgroundColor), 'rgb(255, 255, 255)')
  await context.setOffline(true)
  await p.locator('.fab').click()
  await p.locator('dialog input[required]').first().fill('Train ride')
  await p.locator('dialog img').evaluate((img) => img.decode())
  const saveOffline = p.getByRole('button', { name: 'Save', exact: true })
  let warning = ''
  p.once('dialog', async (dialog) => {
    warning = dialog.message()
    await dialog.dismiss()
  })
  await saveOffline.click()
  assert.match(warning, /Overlapping appointments/)
  assert.match(warning, /Team call/)
  assert.equal(await p.locator('.card em').count(), 0)
  p.once('dialog', (dialog) => dialog.accept())
  await saveOffline.click()
  await p.waitForSelector('.card em')
  await p.close()
  p = await context.newPage()
  p.setDefaultTimeout(7500)
  await p.setViewportSize({ width: 390, height: 844 })
  await p.goto(process.env.APP_URL, { waitUntil: 'domcontentloaded' })
  await p.waitForSelector('.card em')
  await p.locator('.card:has(em) img').evaluate((img) => img.decode())
  const icons = await p.evaluate(async () => {
    const manifest = await (
      await fetch(document.querySelector('link[rel=manifest]').href)
    ).json()
    const sources = [
      ...manifest.icons.map((icon) => icon.src),
      document.querySelector('link[rel=apple-touch-icon]').getAttribute('href'),
    ]
    return Promise.all(
      sources.map(async (src) => {
        const image = new Image()
        image.src = src
        await image.decode()
        return [src, image.naturalWidth, image.naturalHeight]
      }),
    )
  })
  assert.deepEqual(
    Object.fromEntries(icons.map(([src, w, h]) => [src, [w, h]])),
    {
      '/icon.svg': [464, 464],
      '/icon-192.png': [192, 192],
      '/icon-512.png': [512, 512],
      '/icon-maskable.png': [512, 512],
      '/apple-touch-icon.png': [180, 180],
    },
  )
  console.log('Offline app icon decoding OK')
  console.log('Offline tab close and reopen OK')
  await context.setOffline(false)
  await p.waitForSelector('.card em', { state: 'detached' })
  const ok = await p.evaluate(async () =>
    (await (await fetch('/api/v1/events')).json()).some(
      (x) => x.title === 'Train ride',
    ),
  )
  if (!ok) throw Error('Missing event')
  console.log('Synced offline event')
  await p.setViewportSize({ width: 1440, height: 940 })
  await p.getByRole('button', { name: 'Add calendar' }).click()
  await p
    .locator('dialog')
    .getByLabel('Name', { exact: true })
    .fill('Browser fixture')
  await p
    .locator('dialog')
    .getByRole('button', { name: 'Save', exact: true })
    .click()
  await p
    .locator('aside')
    .getByText('Browser fixture', { exact: true })
    .waitFor()
  const editCalendar = p
    .locator('aside .row')
    .filter({ hasText: 'Browser fixture' })
    .locator('.more')
  const previewFile = async () => {
    await editCalendar.click()
    await p.locator('dialog input[type=file]').setInputFiles({
      name: 'review.ics',
      mimeType: 'text/calendar',
      buffer: Buffer.from(
        [
          'BEGIN:VCALENDAR',
          'VERSION:2.0',
          ...['Keep', 'Skip'].flatMap((title) => [
            'BEGIN:VEVENT',
            'UID:' + title + '@example.invalid',
            'DTSTART;VALUE=DATE:20280101',
            'DTEND;VALUE=DATE:20280102',
            'SUMMARY:' + title,
            'END:VEVENT',
          ]),
          'END:VCALENDAR',
          '',
        ].join('\r\n'),
      ),
    })
  }
  await previewFile()
  await p.getByRole('checkbox', { name: 'Skip' }).uncheck()
  const imported = p.waitForResponse(
    (r) =>
      r.url().endsWith('/api/v1/events') && r.request().method() === 'POST',
  )
  await p.getByRole('button', { name: 'Import .ics · 1' }).click()
  assert.ok((await imported).ok())
  await previewFile()
  await p.getByText('Already in calendar or Trash').waitFor()
  assert.equal(
    await p.getByRole('checkbox', { name: /Keep/ }).isDisabled(),
    true,
  )
  assert.equal(
    await p.getByRole('checkbox', { name: 'Skip' }).isChecked(),
    true,
  )
  await p.getByRole('button', { name: 'Close', exact: true }).click()
  await p.getByRole('button', { name: 'Administration', exact: true }).click()
  await p.waitForURL('**/admin')
  await p.getByText('sam', { exact: true }).waitFor()
  p.once('dialog', (dialog) => dialog.accept())
  await p.getByRole('button', { name: 'Disable', exact: true }).click()
  await p.getByRole('button', { name: 'Enable', exact: true }).click()
  await p.getByRole('button', { name: 'Disable', exact: true }).waitFor()
  await p.screenshot({ path: (process.env.OUTPUT_DIR || '.') + '/admin.png' })
  await p.getByRole('button', { name: 'Settings', exact: true }).click()
  await p.waitForURL('**/settings')
  await p.getByRole('heading', { name: 'Settings', exact: true }).waitFor()
  const size = (selector) =>
    p
      .locator(selector)
      .first()
      .evaluate((e) => parseFloat(getComputedStyle(e).fontSize))
  assert.equal(await size('header h1'), 22)
  assert.equal(await size('.preferences h2'), 16)
  const settings = p.locator('.preferences')
  const menu = (name) =>
    settings.locator('nav').getByRole('button', { name, exact: true }).click()
  await menu('Profile')
  await settings.getByLabel('Display name').fill('Alex Mobile')
  await settings.getByLabel('Avatar color').selectOption('#7E22CE')
  await settings.getByRole('button', { name: 'Save profile' }).click()
  await settings.getByText('Profile saved').waitFor()
  await p.locator('.settings-page header').getByText('Alex Mobile').waitFor()
  await settings.getByLabel('Current password').waitFor()
  await menu('Notifications & access')
  await settings.getByText(/Last successful sync/).waitFor()
  await settings.locator('summary').filter({ hasText: 'This device' }).click()
  await settings.getByRole('button', { name: 'Rename session' }).click()
  await settings
    .locator('dialog')
    .getByLabel('Rename session')
    .fill('Browser test')
  await settings.locator('dialog').getByRole('button', { name: 'Save' }).click()
  await settings
    .locator('summary')
    .filter({ hasText: 'Browser test' })
    .waitFor()
  await settings.getByText(/Security activity/).click()
  assert.ok((await settings.getByText(/Session renamed/).count()) >= 2)
  await menu('Info')
  await settings.getByText('AGPL-3.0-or-later').waitFor()
  if (process.env.KALENDAE_REVISION) {
    await settings.getByText(process.env.KALENDAE_REVISION).waitFor()
  }
  await menu('Export calendars')
  const expectedName = await settings
    .locator('a[download]')
    .first()
    .getAttribute('download')
  const download = p.waitForEvent('download')
  await settings.locator('a[download]').first().click()
  assert.equal(await (await download).failure(), null)
  assert.equal((await download).suggestedFilename(), expectedName)
  await menu('Calendar view')
  await settings.getByLabel('Show ISO week numbers').check()
  await p.route('**/api/v1/weather', (route) =>
    route.fulfill({
      json: route.request().postDataJSON().city
        ? {
            places: [
              { name: 'Berlin, Germany', latitude: 52.52, longitude: 13.41 },
            ],
          }
        : { days: { '2026-12-21': { icon: '☀️', high: 5, low: -2 } } },
    }),
  )
  await menu('Weather')
  await settings.getByPlaceholder('City or postal code').fill('Berlin')
  await settings.locator('.city-search button').click()
  await settings.getByText('Berlin, Germany').click()
  await p.locator('header button').first().click()
  await p
    .locator('.day-weather')
    .getByText(/5° \/ -2°C/)
    .waitFor()
  assert.deepEqual(await p.locator('.week-number').allTextContents(), [
    '49',
    '50',
    '51',
    '52',
    '53',
  ])
  await p.setViewportSize({ width: 360, height: 720 })
  await p.getByRole('button', { name: 'Toggle week' }).click()
  assert.deepEqual(await p.locator('.week-number').allTextContents(), ['52'])
  assert.equal(await p.locator('.weather').count(), 0)
  assert.doesNotMatch(await p.locator('.day-weather').innerText(), /Berlin/)
  await p.getByRole('button', { name: 'Toggle week' }).click()
  await p.setViewportSize({ width: 1440, height: 940 })
  await p.getByRole('button', { name: 'Settings', exact: true }).click()
  await menu('New events')
  await settings.getByLabel('Duration').selectOption('45')
  await settings.getByLabel('15 min before').check()
  await menu('Appearance & region')
  const urlBefore = p.url()
  const before = await p.evaluate(() => history.length)
  await settings.getByLabel('Language').selectOption('de')
  await p.getByRole('heading', { name: 'Einstellungen', exact: true }).waitFor()
  assert.equal(p.url(), urlBefore)
  assert.equal(await p.evaluate(() => history.length), before)
  await p.screenshot({ path: (process.env.OUTPUT_DIR || '.') + '/prefs.png' })
  await p.reload()
  await p.getByRole('heading', { name: 'Einstellungen', exact: true }).waitFor()
  assert.equal(new URL(p.url()).pathname, '/settings')
  await menu('Neue Termine')
  assert.equal(await settings.getByLabel('Dauer').inputValue(), '45')
  await p.setViewportSize({ width: 390, height: 844 })
  assert.equal(await size('header h1'), 18)
  assert.equal(await p.locator('.settings-page').evaluate(el=>getComputedStyle(el).paddingTop),'0px')
  await p.screenshot({
    animations: 'disabled',
    path: (process.env.OUTPUT_DIR || '.') + '/prefs-phone.png',
  })
  assert.ok(
    await p.evaluate(
      () => document.documentElement.scrollWidth <= window.innerWidth,
    ),
  )
  await p.setViewportSize({ width: 1440, height: 940 })
  await p.getByRole('button', { name: 'Papierkorb', exact: true }).click()
  await p.waitForURL('**/trash')
  await p.goBack()
  await p.waitForURL('**/settings')
  await p.goForward()
  await p.waitForURL('**/trash')
  await context.setOffline(true)
  await p.reload({ waitUntil: 'domcontentloaded' })
  await p.getByRole('heading', { name: /Papierkorb/ }).waitFor()
  assert.equal(new URL(p.url()).pathname, '/trash')
  await p.getByRole('button', { name: 'Terminliste', exact: true }).click()
  await p.waitForURL('**/agenda')
  await p.getByRole('button', { name: 'Kalender', exact: true }).click()
  await p.waitForURL('**/calendar')
  await p.locator('.new').click()
  const form = p.locator('dialog form')
  assert.equal(await form.getByLabel('Zeitzone').count(), 0)
  await form.locator('input[required]').first().fill('Pilates')
  await form.getByLabel('Wiederholung').selectOption('custom')
  await form.getByText('Regel erstellen').click()
  await form.getByLabel('Häufigkeit').selectOption({ label: 'Monate' })
  await form.getByRole('button', { name: 'Regel übernehmen' }).click()
  assert.equal(
    await form.getByLabel('iCalendar-Regel').inputValue(),
    'FREQ=MONTHLY;INTERVAL=1;BYDAY=-1FR',
  )
  await form.getByLabel('Wiederholung').selectOption({ label: 'Wöchentlich' })
  assert.ok(await form.getByLabel('15 Min. vorher').isChecked())
  await form.getByLabel('1 Stunde vorher').check()
  await p.screenshot({ path: (process.env.OUTPUT_DIR || '.') + '/event2.png' })
  let germanWarning = ''
  p.once('dialog', async (dialog) => {
    germanWarning = dialog.message()
    await dialog.accept()
  })
  await form.getByRole('button', { name: 'Speichern', exact: true }).click()
  assert.match(germanWarning, /Terminüberschneidungen/)
  await p.waitForSelector('.card em')
  await context.setOffline(false)
  await p.waitForSelector('.card em', { state: 'detached' })
  const saved = await p.evaluate(async () =>
    (await (await fetch('/api/v1/events')).json()).find(
      (x) => x.title === 'Pilates',
    ),
  )
  assert.equal(saved.zone, 'Europe/Berlin')
  assert.equal(saved.rule, 'FREQ=WEEKLY')
  assert.deepEqual(saved.reminders, [15, 60])
  assert.ok(saved.end.endsWith('09:45:00'))
  await p.setViewportSize({ width: 390, height: 844 })
  await p.locator('.card').filter({ hasText: 'Pilates' }).first().click()
  assert.equal(
    await form.getByLabel('Wiederholung').inputValue(),
    'FREQ=WEEKLY',
  )
  assert.ok(await form.getByLabel('1 Stunde vorher').isChecked())
  await p.screenshot({
    path: (process.env.OUTPUT_DIR || '.') + '/event-phone.png',
  })
  await p.getByRole('button', { name: 'Schließen', exact: true }).click()
  await p.getByRole('button', { name: 'Menü', exact: true }).click()
  await p.getByRole('button', { name: 'Einstellungen', exact: true }).click()
  await p.waitForURL('**/settings')
  await context.setOffline(true)
  await p.reload({ waitUntil: 'domcontentloaded' })
  await p.getByRole('heading', { name: 'Einstellungen', exact: true }).waitFor()
  assert.equal(new URL(p.url()).pathname, '/settings')
  await settings.locator('.panel-picker').selectOption('events')
  assert.equal(await settings.getByLabel('Dauer').inputValue(), '45')
  await settings.locator('.panel-picker').selectOption('appearance')
  await settings.getByLabel('Sprache').selectOption('en')
  await p.getByRole('heading', { name: 'Settings', exact: true }).waitFor()
  assert.equal(new URL(p.url()).pathname, '/settings')
  await context.setOffline(false)
  console.log(
    'Stable English URLs in both languages, offline history, settings, recurrence and reminders passed',
  )
} finally {
  await browser.close()
}
