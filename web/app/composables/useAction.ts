export function useAction() {
  const busy = ref(false);
  const error = ref('');
  async function run(fn: () => Promise<unknown>) {
    if (busy.value) return;
    busy.value = true;
    error.value = '';
    try {
      await fn();
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error';
    } finally {
      busy.value = false;
    }
  }
  return { busy, error, run };
}
