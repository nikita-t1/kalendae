import palette from './shared/design.json'
import tailwindcss from '@tailwindcss/vite'

export default defineNuxtConfig({
  modules: ['@pinia/nuxt'],
  vite: { plugins: [tailwindcss()] },
  compatibilityDate: '2025-07-15',
  ssr: false,
  runtimeConfig: {
    public: {
      builtAt: new Date().toISOString(),
      revision: process.env.KALENDAE_REVISION || '',
    },
  },
  devtools: { enabled: false },
  telemetry: false,
  app: {
    head: {
      title: 'kalendae',
      meta: [{ name: 'theme-color', content: palette.brand }],
      link: [
        { rel: 'manifest', href: '/app.webmanifest' },
        { rel: 'icon', type: 'image/svg+xml', href: '/icon.svg' },
        { rel: 'apple-touch-icon', href: '/apple-touch-icon.png' },
      ],
    },
  },
  nitro: {
    preset: 'node-server',
    externals: { external: ['@node-rs/argon2', 'pg'] },
  },
})
