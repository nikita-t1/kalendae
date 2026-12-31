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
  '#008577': t('msgTeal'),
  '#C2410C': 'Orange',
  '#BE185D': 'Pink',
  '#7E22CE': t('msgPurple'),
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
    profileMessage.value = t('msgProfileSaved')
  })
}
function submitPassword(event: Event) {
  const form = event.currentTarget as HTMLFormElement
  const fields = new FormData(form)
  passwordMessage.value = ''
  void run(async () => {
    if (fields.get('newPassword') !== fields.get('confirmPassword'))
      throw Error(t('msgPasswordsDoNotMatch'))
    try {
      await api('password', {
        currentPassword: fields.get('currentPassword'),
        newPassword: fields.get('newPassword'),
      })
    } catch (err) {
      throw Error(
        err instanceof Error && 'status' in err && err.status === 403
          ? t('msgIncorrectCurrentPassword')
          : t('msgCouldNotChangePasswordCheckYourConnectionAnd'),
        { cause: err },
      )
    }
    form.reset()
    passwordMessage.value = t('msgPasswordChanged')
  })
}
</script>

<template>
  <section v-if="state">
    <h2><UserRound />{{ t('msgProfile') }}</h2>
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
        {{ state.user.admin ? 'Administrator' : t('msgMember') }}</span
      >
    </div>
    <form @submit.prevent="saveProfile" @input="profileMessage = ''">
      <label
        >{{ t('msgDisplayName') }}
        <input
          v-model="displayName"
          maxlength="64"
          :placeholder="state.user.name"
          :disabled="busy"
          autocomplete="nickname"
        />
      </label>
      <label
        >{{ t('msgAvatarColor') }}
        <select v-model="avatarColor" :disabled="busy">
          <option :key="hex" v-for="(label, hex) in avatarColors" :value="hex">
            {{ label }}
          </option>
        </select>
      </label>
      <button :disabled="busy">
        {{ t('msgSaveProfile') }}
      </button>
      <output v-if="profileMessage">{{ profileMessage }}</output>
    </form>
    <p v-if="error" role="alert">{{ error }}</p>
    <h3>{{ t('msgChangePassword') }}</h3>
    <form @submit.prevent="submitPassword" @input="passwordMessage = ''">
      <label
        >{{ t('msgCurrentPassword') }}
        <input
          type="password"
          name="currentPassword"
          autocomplete="current-password"
          required
          maxlength="256"
        />
      </label>
      <label
        >{{ t('msgNewPassword12256Characters') }}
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
        >{{ t('msgConfirmNewPassword') }}
        <input
          type="password"
          name="confirmPassword"
          autocomplete="new-password"
          required
          maxlength="256"
        />
      </label>
      <small>{{ t('msgOtherBrowsersAndPhonesWillBeSignedOut') }}</small>
      <button :disabled="busy">
        {{ t('msgChangePassword') }}
      </button>
      <output v-if="passwordMessage">{{ passwordMessage }}</output>
    </form>
  </section>
</template>
