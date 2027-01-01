# Kalendae web and server

Apply the [root workflow](../AGENTS.md). Consult the local nuxt, vue, nitro, pinia, vite, frontend-design and webapp-testing skills as relevant. The Nuxt 5 and Nitro beta examples can diverge from this Nuxt 4 project. Check package-lock.json and local types before copying APIs.

## Boundaries

- Use npm and the checked-in lockfile. Run commands here with Node 24 or newer. Preserve the client-rendered app, existing routing and the offline shell. Keep English paths stable across locales.
- Use Vue Composition API and script setup with TypeScript, typed props, models and emits. Group feature-specific views together. Share controls in app/components. Prefer Tailwind utilities in templates, shared tokens for themes and CSS for global rules and complex selectors. Check for utility name collisions. Use both message catalogs.
- Keep shared reactive UI state in Pinia setup stores. Use storeToRefs when destructuring reactive properties. Keep transport, Dexie persistence and replay outside views. Avoid module-scope store creation.
- Use method-specific Nitro endpoints under server/api/v1. Preserve shared authentication, origin checks, validation and error handling. Put domain operations in services and shared persistence under server/database. Keep database queries parameterized and preserve write transactions. Keep SQL out of routes. Keep private responses out of caches. Follow the [migration procedure](../docs/operations.md) for schema changes.
- Update public/openapi.json and regenerate affected clients with npm run generate:api here and node scripts/generate-mobile.mjs from the root. Edit generators and schemas instead of generated files.

## Verification

Run npm test, npm run check, npm run lint and npm run build. Use npm run format for changed sources and review the diff. Follow [operations](../docs/operations.md) for the disposable service, restart, Flutter and Playwright sequence. Use tests/browser.mjs with the installed Node Playwright harness. Check narrow and desktop layouts, both locales, focus, themes and offline behavior for affected flows. Review the shell cache version when assets change.
