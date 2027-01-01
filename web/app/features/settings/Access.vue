<script setup lang="ts">
import { client } from '~/repository'
import { Bell, ShieldCheck, LogOut } from 'lucide-vue-next'
import { sync, resolveEdit, logout } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state, pending, problem, rejected, syncing } = useRepositoryState()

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
    throw new LocalizedError(t('msgNotificationsUnavailable'))
  prefs.alerts = (await Notification.requestPermission()) === 'granted'
  if (!prefs.alerts) throw new LocalizedError(t('msgNotificationsBlocked'))
}

function createPassword() {
  return run(async () => {
    const password = await client.createAppPassword({ label: 'Thunderbird' })
    if (!password.token) throw new LocalizedError(t('msgServerUnavailable'))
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
    await client.revoke({ key })
    await refreshAccess()
  })
}
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
  >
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
    <p v-if="problem && problem !== 'syncReview'" role="alert">
      {{ t(problem) }} · {{ t('syncNetwork') }}
    </p>
    <ActionButton :disabled="syncing" @click="sync">
      {{ t(syncing ? 'syncActive' : 'syncRetry') }}
    </ActionButton>
    <h3 v-if="rejected.length">{{ t('syncReview') }}</h3>
    <details v-for="job in rejected" :key="job.seq">
      <summary>
        {{
          job.op
            ? t(
                'operation' +
                  job.op.kind.charAt(0).toUpperCase() +
                  job.op.kind.slice(1),
              )
            : t('syncLost')
        }}
        · {{ job.error }} · #{{ job.seq }}
      </summary>
      <p v-if="job.op">
        {{ t(job.error === 424 ? 'syncBlocked' : 'syncFix') }}
      </p>
      <pre class="whitespace-pre-wrap break-all">{{
        JSON.stringify(job.op?.changes ?? job.op?.ics ?? job.op, null, 2)
      }}</pre>
      <ActionButton
        v-if="job.op && job.error !== 424"
        :disabled="syncing"
        @click="run(() => resolveEdit(job, true))"
      >
        {{ t('syncRetry') }}
      </ActionButton>
      <ActionButton :disabled="syncing" @click="discard(job)">
        {{ t('syncDrop') }}
      </ActionButton>
    </details>
    <ActionButton @click="run(toggleAlerts)">
      <Bell />{{ t('msgBrowserAlertsWhileOpen') }} ·
      {{ prefs.alerts ? t('msgOn') : t('msgOff') }}
    </ActionButton>
    <h3>Thunderbird · CalDAV</h3>
    <ActionButton @click="createPassword">
      {{ t('msgCreateAppPassword') }}
    </ActionButton>
    <h3>{{ t('msgOtherSessionsFeeds') }}</h3>
    <details v-for="s in devices" :key="s.key">
      <summary>
        {{ s.label }} · {{ s.kind }}
        {{ s.key === accessList.current?.key ? t('sessionHere') : '' }}
      </summary>
      <p>{{ t('sessionCreated') }} · {{ date(s.created) }}</p>
      <p>{{ t('sessionSeen') }} · {{ date(s.seen) }}</p>
      <p>{{ t('sessionExpires') }} · {{ date(s.expires) }}</p>
      <ActionButton @click="manage(s.key, s.label)">{{
        t('sessionName')
      }}</ActionButton>
      <ActionButton
        v-if="s.key !== accessList.current?.key"
        @click="revoke(s.key)"
      >
        {{ t('msgRevoke') }}
      </ActionButton>
    </details>
    <ActionButton @click="manage()">{{ t('sessionEnd') }}</ActionButton>
    <div
      class="row flex flex-wrap items-center justify-between gap-[10px]"
      v-for="s in accessList.feeds"
      :key="s.key"
    >
      {{ s.label || (s.cal && cal(s.cal)?.name) }} · {{ s.key.slice(0, 6)
      }}<ActionButton @click="revoke(s.key)">
        {{ t('msgRevoke') }}
      </ActionButton>
    </div>
    <details>
      <summary>{{ t('securityActivity') }}</summary>
      <p v-for="(row, i) in accessList.activity" :key="i">
        {{ date(row.at) }} · {{ t(row.action) }} {{ row.kind }}
      </p>
    </details>
    <ActionButton @click="run(logout)"
      ><LogOut /> {{ t('msgSignOut') }}</ActionButton
    >
    <FormNotice :message="secret" />
    <FormNotice :error="error" />
  </section>
</template>
