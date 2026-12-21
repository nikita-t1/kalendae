// Disposable service test seed only. Simulate plain HTTP browser capabilities.
import { chromium } from 'playwright'
import assert from 'node:assert/strict'
const base = process.env.APP_URL
assert.equal(new URL(base).hostname, '127.0.0.1')
const browser = await chromium.launch()
try {
  const page = await browser.newPage()
  page.setDefaultTimeout(8000)
  await page.addInitScript(() => {
    Object.defineProperty(navigator, 'locks', {value: undefined})
    Object.defineProperty(crypto, 'randomUUID', {value: undefined})
  })
  await page.goto(base.replace('127.0.0.1', 'localhost'))
  assert.equal(new URL(page.url()).origin, base)
  await page.locator('[autocomplete=username]').fill('alex')
  await page.locator('[autocomplete=current-password]').fill('test-password-only')
  await page.locator('.welcome button').click()
  await page.locator('.new').waitFor()
  await page.reload()
  await page.locator('.new').waitFor()
  await page.route('**/api/v1/state', r => r.fulfill({status:401,json:{}}))
  await page.route('**/api/v1/setup', r => r.fulfill({json:{required:true}}))
  await page.reload()
  await page.getByLabel('Setup token').waitFor()
  console.log('Loopback redirect, LAN sign-in, snapshot reload and fresh setup passed')
} finally {
  await browser.close()
}
