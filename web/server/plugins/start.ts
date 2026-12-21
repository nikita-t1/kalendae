import { init, clean } from '../utils/store'
export default defineNitroPlugin(async (app) => {
  await init()
  await clean()
  const t = setInterval(
    () => clean().catch(() => console.error('Cleanup failed')),
    3600000,
  )
  app.hooks.hook('close', () => {
    clearInterval(t)
  })
})
