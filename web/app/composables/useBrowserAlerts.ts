import { state, expired } from '~/repository';
import { occurrences, type Entry } from '~~/shared/calendar';
import { DateTime } from 'luxon';

export function useBrowserAlerts(
  active: ComputedRef<Entry[]>,
  settings: ReturnType<typeof usePreferences>,
) {
  const { prefs, t } = settings;
  async function alerts() {
    const s = state.value;
    if (
      !s ||
      expired.value ||
      !prefs.alerts ||
      !('Notification' in window) ||
      Notification.permission !== 'granted'
    )
      return;
    const reg = await navigator.serviceWorker.getRegistration();
    if (!reg?.active) return;
    const instant = DateTime.now().setZone(prefs.zone);
    async function notify(tag: string, title: string) {
      const key = 'last-alert-' + s!.user.id + '-' + tag;
      if (localStorage.getItem(key)) return;
      await reg!.showNotification('kalendae', {
        body: title,
        tag,
        icon: '/icon-192.png',
      });
      localStorage.setItem(key, String(Date.now()));
    }
    if (s.inbox[0])
      await notify(
        'shared-' + s.inbox[0].rev,
        t('A shared calendar changed', 'Ein geteilter Kalender wurde geändert'),
      );
    for (const e of active.value) {
      if (!e.reminders.length) continue;
      const max = Math.max(...e.reminders);
      const events = occurrences(
        e,
        instant.minus({ minutes: 1 }),
        instant.plus({ minutes: max + 1 }),
      );
      for (const o of events)
        for (const m of o.reminders) {
          const delta = instant.diff(
            o.a.minus({ minutes: m }),
            'seconds',
          ).seconds;
          if (delta >= 0 && delta < 60)
            await notify([e.id, +o.a, m].join('-'), o.title);
        }
    }
  }

  const timer = setInterval(() => {
    alerts().catch(() => {
      prefs.alerts = false;
    });
  }, 30000);
  onUnmounted(() => clearInterval(timer));
}
