<script setup lang="ts">
import { Bell, ShieldCheck, LogOut } from 'lucide-vue-next'
import { api, logout } from '~/repository'
const { prefs, t } = usePreferences()
const { cal } = useCalendars()
const { error, run } = useAction()
const { accessList, refreshAccess } = useAccess()
const secret = ref('')
onMounted(() => run(refreshAccess))
async function toggleAlerts() {
  if (prefs.alerts) {
    prefs.alerts = false
    return
  }
  if (!('Notification' in window) || !('serviceWorker' in navigator))
    throw Error(t('msgNotificationsUnavailable'))
  prefs.alerts = (await Notification.requestPermission()) === 'granted'
  if (!prefs.alerts) throw Error(t('msgNotificationsBlocked'))
}

function createPassword() {
  return run(async () => {
    const password = await api('passwords', { label: 'Thunderbird' })
    secret.value = password.token
    await refreshAccess()
  })
}

function revoke(key: string) {
  return run(async () => {
    await api('revoke', { key })
    await refreshAccess()
  })
}
</script>

<template>
  <section>
    <h2><ShieldCheck />{{ t('msgNotificationsAccess') }}</h2>
    <button @click="run(toggleAlerts)">
      <Bell />{{ t('msgBrowserAlertsWhileOpen') }} ·
      {{ prefs.alerts ? t('msgOn') : t('msgOff') }}
    </button>
    <h3>Thunderbird · CalDAV</h3>
    <button @click="createPassword">
      {{ t('msgCreateAppPassword') }}
    </button>
    <h3>{{ t('msgOtherSessionsFeeds') }}</h3>
    <div
      class="row"
      v-for="s in [...accessList.sessions, ...accessList.feeds]"
      :key="s.key"
    >
      {{ s.label || (s.cal && cal(s.cal)?.name) }} · {{ s.key.slice(0, 6)
      }}<button @click="revoke(s.key)">
        {{ t('msgRevoke') }}
      </button>
    </div>
    <button @click="run(logout)"><LogOut /> {{ t('msgSignOut') }}</button>
    <output v-if="secret">{{ secret }}</output>
    <p v-if="error" role="alert">{{ error }}</p>
  </section>
</template>
