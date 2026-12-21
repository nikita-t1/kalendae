export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  ssr: false,
  devtools: { enabled: false },
  telemetry: false,
  app: {
    head: {
      title: 'Kalendae',
      meta: [{ name: 'theme-color', content: '#3F51B5' }],
      link: [
        { rel: 'manifest', href: '/app.webmanifest' },
        { rel: 'icon', href: '/icon.svg' },
      ],
    },
  },
  nitro: {
    preset: 'node-server',
    externals: { external: ['@node-rs/argon2', 'pg'] },
  },
})
