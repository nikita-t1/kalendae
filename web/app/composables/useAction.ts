import { useI18n } from 'vue-i18n'
export class LocalizedError extends Error {}
export function useAction() {
  const { t, te } = useI18n({ useScope: 'global' })
  const busy = ref(false)
  const error = ref('')
  async function run(fn: () => Promise<unknown>) {
    if (busy.value) return
    busy.value = true
    error.value = ''
    try {
      await fn()
    } catch (err) {
      const status = err instanceof Error && 'status' in err ? err.status : 0
      const message = err instanceof Error ? err.message : ''
      if (err instanceof LocalizedError) error.value = message
      else if (!status && message && te(message)) error.value = t(message)
      else
        error.value = t(
          status === 401
            ? 'requestLogin'
            : status === 403
              ? 'requestDenied'
              : status === 409
                ? 'requestConflict'
                : err instanceof TypeError || Number(status) >= 500
                  ? 'msgServerUnavailable'
                  : 'requestInvalid',
        )
    } finally {
      busy.value = false
    }
  }
  return { busy, error, run }
}
