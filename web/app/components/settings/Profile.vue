<script setup lang="ts">
import { UserRound } from 'lucide-vue-next'
import { api, sync, state } from '~/repository'
const { t } = usePreferences()
const { busy, error, run } = useAction()
const passwordMessage = ref('')
const profileMessage = ref('')
const displayName = ref('')
const avatarColor = ref('#3F51B5')
const avatarColors = computed(() => ({
  '#3F51B5': 'Indigo',
  '#008577': t('Teal', 'Petrol'),
  '#C2410C': 'Orange',
  '#BE185D': 'Pink',
  '#7E22CE': t('Purple', 'Violett'),
}))
watch(
  () => state.value?.user.id,
  () => {
    displayName.value = state.value?.user.displayName || ''
    avatarColor.value = state.value?.user.avatarColor || '#3F51B5'
    passwordMessage.value = profileMessage.value = ''
  },
  { immediate: true },
)
function saveProfile() {
  profileMessage.value = ''
  void run(async () => {
    await api('profile', {
      displayName: displayName.value.trim(),
      avatarColor: avatarColor.value,
    })
    await sync()
    profileMessage.value = t('Profile saved', 'Profil gespeichert')
  })
}
function submitPassword(event: Event) {
  const form = event.currentTarget as HTMLFormElement
  const fields = new FormData(form)
  passwordMessage.value = ''
  void run(async () => {
    if (fields.get('newPassword') !== fields.get('confirmPassword'))
      throw Error(
        t('Passwords do not match', 'Passwörter stimmen nicht überein'),
      )
    try {
      await api('password', {
        currentPassword: fields.get('currentPassword'),
        newPassword: fields.get('newPassword'),
      })
    } catch (err) {
      throw Error(
        err instanceof Error && 'status' in err && err.status === 403
          ? t('Incorrect current password', 'Das aktuelle Passwort ist falsch')
          : t(
              'Could not change password. Check your connection and sign-in.',
              'Passwortänderung fehlgeschlagen. Verbindung und Anmeldung prüfen.',
            ),
        { cause: err },
      )
    }
    form.reset()
    passwordMessage.value = t('Password changed', 'Passwort geändert')
  })
}
</script>

<template>
  <section v-if="state">
    <h2><UserRound />{{ t('Profile', 'Profil') }}</h2>
    <div class="row">
      <b
        class="avatar"
        :style="{ backgroundColor: avatarColor, color: 'white' }"
        >{{
          Array.from(displayName.trim() || state.user.name)[0]?.toUpperCase()
        }}</b
      >
      <span
        >{{ state.user.name }} ·
        {{ state.user.admin ? 'Administrator' : t('Member', 'Mitglied') }}</span
      >
    </div>
    <form @submit.prevent="saveProfile" @input="profileMessage = ''">
      <label
        >{{ t('Display name', 'Anzeigename') }}
        <input
          v-model="displayName"
          maxlength="64"
          :placeholder="state.user.name"
          :disabled="busy"
          autocomplete="nickname"
        />
      </label>
      <label
        >{{ t('Avatar color', 'Avatarfarbe') }}
        <select v-model="avatarColor" :disabled="busy">
          <option :key="hex" v-for="(label, hex) in avatarColors" :value="hex">
            {{ label }}
          </option>
        </select>
      </label>
      <button :disabled="busy">
        {{ t('Save profile', 'Profil speichern') }}
      </button>
      <output v-if="profileMessage">{{ profileMessage }}</output>
    </form>
    <p v-if="error" role="alert">{{ error }}</p>
    <h3>{{ t('Change password', 'Passwort ändern') }}</h3>
    <form @submit.prevent="submitPassword" @input="passwordMessage = ''">
      <label
        >{{ t('Current password', 'Aktuelles Passwort') }}
        <input
          type="password"
          name="currentPassword"
          autocomplete="current-password"
          required
          maxlength="256"
        />
      </label>
      <label
        >{{
          t(
            'New password (12–256 characters)',
            'Neues Passwort (12–256 Zeichen)',
          )
        }}
        <input
          type="password"
          name="newPassword"
          autocomplete="new-password"
          required
          minlength="12"
          maxlength="256"
        />
      </label>
      <label
        >{{ t('Confirm new password', 'Neues Passwort bestätigen') }}
        <input
          type="password"
          name="confirmPassword"
          autocomplete="new-password"
          required
          maxlength="256"
        />
      </label>
      <small>{{
        t(
          'Other browsers and phones will be signed out. App passwords stay active.',
          'Andere Browser und Geräte werden abgemeldet. App-Passwörter bleiben gültig.',
        )
      }}</small>
      <button :disabled="busy">
        {{ t('Change password', 'Passwort ändern') }}
      </button>
      <output v-if="passwordMessage">{{ passwordMessage }}</output>
    </form>
  </section>
</template>
