// Run from the repository root with the browser test dependencies installed.
// Keep icon.svg to solid, opaque, untransformed paths shared by both renderers.
import { readFile, writeFile } from 'node:fs/promises'
import { chromium } from 'playwright'

const svg = await readFile('web/public/icon.svg', 'utf8')
const browser = await chromium.launch({
  executablePath: process.env.CHROMIUM_PATH,
})
try {
  const page = await browser.newPage()
  const { size, paths } = await page.evaluate((source) => {
    const root = new DOMParser().parseFromString(
      source,
      'image/svg+xml',
    ).documentElement
    const { x, y, width, height } = root.viewBox.baseVal
    if (x || y || width !== height) throw Error('Expected a square icon')
    const paths = [...root.querySelectorAll(':scope > :not(title)')].map(
      (p) => {
        const fill = p.getAttribute('fill')
        if (
          p.localName !== 'path' ||
          p.attributes.length !== 2 ||
          !/^#[0-9a-f]{6}$/i.test(fill) ||
          !p.getAttribute('d')
        ) {
          throw Error('Expected plain SVG paths with solid fill')
        }
        return { fill, d: p.getAttribute('d') }
      },
    )
    return { size: width, paths }
  }, svg)

  const vector = `<!-- Exported from web/public/icon.svg by tests/export-icons.mjs -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="48dp" android:height="48dp"
    android:viewportWidth="${size}" android:viewportHeight="${size}">
${paths.map(({ fill, d }) => `    <path android:fillColor="${fill}" android:pathData="${d}"/>`).join('\n')}
</vector>
`
  await writeFile(
    'mobile/android/app/src/main/res/drawable/kalendae.xml',
    vector,
  )

  for (const [file, pixels, scale] of [
    ['icon-192.png', 192, 1],
    ['icon-512.png', 512, 1],
    ['icon-maskable.png', 512, 0.62],
    ['apple-touch-icon.png', 180, 0.8],
  ]) {
    const png = await page.evaluate(
      async ({ svg, pixels, scale }) => {
        const icon = new Image()
        icon.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg)
        await icon.decode()
        const canvas = document.createElement('canvas')
        canvas.width = canvas.height = pixels
        const ctx = canvas.getContext('2d')
        if (scale < 1) {
          ctx.fillStyle = '#F5F6FC'
          ctx.fillRect(0, 0, pixels, pixels)
        }
        const inset = (pixels * (1 - scale)) / 2
        ctx.drawImage(icon, inset, inset, pixels * scale, pixels * scale)
        return canvas.toDataURL().split(',')[1]
      },
      { svg, pixels, scale },
    )
    const bytes = Buffer.from(png, 'base64')
    await writeFile('web/public/' + file, bytes)
    if (pixels === 192) await writeFile('mobile/assets/kalendae.png', bytes)
  }
} finally {
  await browser.close()
}
