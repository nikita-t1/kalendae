<script setup lang="ts">
import { client } from '~/repository'
import { Bell, ShieldCheck, LogOut } from 'lucide-vue-next'
import {
  state,
  sync,
  pending,
  problem,
  rejected,
  resolveEdit,
  syncing,
  api,
  logout,
} from '~/repository'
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

function discard(job: import('~/repository').FailedEdit) {
  if (window.confirm(t('syncDiscard')))
    return run(() => resolveEdit(job, false))
}
const devices = computed(() =>
  accessList.value.current
    ? [accessList.value.current, ...accessList.value.sessions]
    : accessList.value.sessions,
)
function date(value?: string | null) {
  return value ? new Date(value).toLocaleString(prefs.lang) : '—'
}
const renameDialog = ref<{ showModal: () => void; close: () => void }>()
const sessionKey = ref('')
const newLabel = ref('')
function manage(key?: string, name?: string) {
  if (key) {
    sessionKey.value = key
    newLabel.value = name ?? ''
    renameDialog.value?.showModal()
  } else if (window.confirm(t('sessionEnd') + '?')) {
    return run(async () => {
      await client.manageSession({ others: true })
      await refreshAccess()
    })
  }
}
function rename() {
  renameDialog.value?.close()
  return run(async () => {
    await client.manageSession({
      key: sessionKey.value,
      label: newLabel.value.trim(),
    })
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
    <AppDialog ref="renameDialog">
      <form @submit.prevent="rename">
        <TextField
          v-model="newLabel"
          :label="t('sessionName')"
          required
          maxlength="80"
        />
        <ActionButton primary>{{ t('msgSave') }}</ActionButton>
      </form>
    </AppDialog>
    <h3>{{ t('syncTitle') }}</h3>
    <p>
      {{ t('syncLast') }} ·
      {{
        state?.lastSync
          ? new Date(state.lastSync).toLocaleString(prefs.lang)
          : '—'
      }}
    </p>
    <p>
      {{ t('syncWaiting') }} · {{ pending - rejected.length }} ·
      {{ t('syncReview') }} · {{ rejected.length }}
    </p>
    <p v-if="problem && problem !== 'Review unsent edits'" role="alert">
      {{ problem }} · {{ t('syncNetwork') }}
    </p>
    <button :disabled="syncing" @click="sync">
      {{ t(syncing ? 'syncActive' : 'syncRetry') }}
    </button>
    <h3 v-if="rejected.length">{{ t('syncReview') }}</h3>
    <details v-for="job in rejected" :key="job.seq">
      <summary>
        {{ job.op?.kind ?? t('syncLost') }} · {{ job.error }} · #{{ job.seq }}
      </summary>
      <p v-if="job.op">
        {{ t(job.error === 424 ? 'syncBlocked' : 'syncFix') }}
      </p>
      <pre class="whitespace-pre-wrap break-all">{{
        JSON.stringify(job.op?.changes ?? job.op?.ics ?? job.op, null, 2)
      }}</pre>
      <button
        v-if="job.op && job.error !== 424"
        :disabled="syncing"
        @click="run(() => resolveEdit(job, true))"
      >
        {{ t('syncRetry') }}
      </button>
      <button :disabled="syncing" @click="discard(job)">
        {{ t('syncDrop') }}
      </button>
    </details>
    <button @click="run(toggleAlerts)">
      <Bell />{{ t('msgBrowserAlertsWhileOpen') }} ·
      {{ prefs.alerts ? t('msgOn') : t('msgOff') }}
    </button>
    <h3>Thunderbird · CalDAV</h3>
    <button @click="createPassword">
      {{ t('msgCreateAppPassword') }}
    </button>
    <h3>{{ t('msgOtherSessionsFeeds') }}</h3>
    <details v-for="s in devices" :key="s.key">
      <summary>
        {{ s.label }} · {{ s.kind }}
        {{ s.key === accessList.current?.key ? t('sessionHere') : '' }}
      </summary>
      <p>{{ t('sessionCreated') }} · {{ date(s.created) }}</p>
      <p>{{ t('sessionSeen') }} · {{ date(s.seen) }}</p>
      <p>{{ t('sessionExpires') }} · {{ date(s.expires) }}</p>
      <button @click="manage(s.key, s.label)">{{ t('sessionName') }}</button>
      <button v-if="s.key !== accessList.current?.key" @click="revoke(s.key)">
        {{ t('msgRevoke') }}
      </button>
    </details>
    <button @click="manage()">{{ t('sessionEnd') }}</button>
    <div class="row" v-for="s in accessList.feeds" :key="s.key">
      {{ s.label || (s.cal && cal(s.cal)?.name) }} · {{ s.key.slice(0, 6)
      }}<button @click="revoke(s.key)">
        {{ t('msgRevoke') }}
      </button>
    </div>
    <details>
      <summary>{{ t('securityActivity') }}</summary>
      <p v-for="(row, i) in accessList.activity" :key="i">
        {{ date(row.at) }} · {{ t(row.action) }} {{ row.kind }}
      </p>
    </details>
    <button @click="run(logout)"><LogOut /> {{ t('msgSignOut') }}</button>
    <FormNotice :message="secret" />
    <FormNotice :error="error" />
  </section>
</template>
