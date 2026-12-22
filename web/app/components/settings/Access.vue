<script setup lang="ts">
import { Bell, ShieldCheck, LogOut } from 'lucide-vue-next';
import { api, logout } from '~/repository';
const { prefs, t } = usePreferences();
const { cal } = useCalendars();
const { error, run } = useAction();
const { accessList, refreshAccess } = useAccess();
const secret = ref('');
onMounted(() => run(refreshAccess));
async function toggleAlerts() {
  if (prefs.alerts) {
    prefs.alerts = false;
    return;
  }
  if (!('Notification' in window) || !('serviceWorker' in navigator))
    throw Error(
      t('Notifications unavailable', 'Benachrichtigungen nicht verfügbar'),
    );
  prefs.alerts = (await Notification.requestPermission()) === 'granted';
  if (!prefs.alerts)
    throw Error(t('Notifications blocked', 'Benachrichtigungen blockiert'));
}
</script>

<template>
  <section>
    <h2>
      <ShieldCheck />{{
        t('Notifications & access', 'Hinweise und Zugriff')
      }}
    </h2>
    <button @click="run(toggleAlerts)">
      <Bell />{{
        t(
          'Browser alerts while open',
          'Browser-Hinweise bei geöffneter App',
        )
      }}
      · {{ prefs.alerts ? t('On', 'An') : t('Off', 'Aus') }}
    </button>
    <h3>Thunderbird · CalDAV</h3>
    <button
      @click="
        run(async () => {
          secret = (await api('passwords', { label: 'Thunderbird' }))
            .token;
          await refreshAccess();
        })
      "
    >
      {{ t('Create app password', 'App-Passwort erstellen') }}
    </button>
    <h3>{{ t('Other sessions & feeds', 'Sitzungen und Abos') }}</h3>
    <div
      class="row"
      v-for="s in [...accessList.sessions, ...accessList.feeds]"
    >
      {{ s.label || (s.cal && cal(s.cal)?.name) }} · {{ s.key.slice(0, 6)
      }}<button
        @click="
          run(async () => {
            await api('revoke', { key: s.key });
            await refreshAccess();
          })
        "
      >
        {{ t('Revoke', 'Widerrufen') }}
      </button>
    </div>
    <button @click="run(logout)">
      <LogOut /> {{ t('Sign out', 'Abmelden') }}
    </button>
    <output v-if="secret">{{ secret }}</output>
    <p v-if="error" role="alert">{{ error }}</p>
  </section>
</template>
