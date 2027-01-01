import { clean } from '../database/maintenance'
import { init } from '../database/connection'
import { refreshSources } from '../services/sources'
export default defineNitroPlugin(async (app) => {
  await init()
  await clean()
  const t = setInterval(
    () =>
      clean()
        .then(refreshSources)
        .catch(() => console.error('Cleanup failed')),
    3600000,
  )
  app.hooks.hook('close', () => {
    clearInterval(t)
  })
})
