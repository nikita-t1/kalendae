<script setup lang="ts">
import palette from '~~/shared/design.json'
import { UserRound } from 'lucide-vue-next'
import { client, sync } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { user } = useRepositoryState()

const { t } = usePreferences()
const { busy, error, run } = useAction()
const passwordMessage = ref('')
const profileMessage = ref('')
const displayName = ref('')
const avatarColor = ref(palette.brand)
const avatarColors = computed(() => ({
  [palette.brand]: 'Indigo',
  [palette.teal]: t('msgTeal'),
  [palette.rust]: 'Orange',
  [palette.pink]: 'Pink',
  [palette.purple]: t('msgPurple'),
}))
watch(
  () => user.value?.id,
  () => {
    displayName.value = user.value?.displayName || ''
    avatarColor.value = user.value?.avatarColor || palette.brand
    passwordMessage.value = profileMessage.value = ''
  },
  { immediate: true },
)
function saveProfile() {
  profileMessage.value = ''
  void run(async () => {
    await client.saveProfile({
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
      throw new LocalizedError(t('msgPasswordsDoNotMatch'))
    try {
      await client.changePassword({
        currentPassword: String(fields.get('currentPassword') ?? ''),
        newPassword: String(fields.get('newPassword') ?? ''),
      })
    } catch (err) {
      throw new LocalizedError(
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
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
    v-if="user"
  >
    <h2><UserRound />{{ t('msgProfile') }}</h2>
    <div class="row flex flex-wrap items-center justify-between gap-[10px]">
      <b
        class="avatar grid size-[30px] place-items-center rounded-full bg-[#ffdcb3] text-[#4f3313]"
        :style="{ backgroundColor: avatarColor, color: 'white' }"
        >{{ Array.from(displayName.trim() || user.name)[0]?.toUpperCase() }}</b
      >
      <span
        >{{ user.name }} ·
        {{ user.admin ? 'Administrator' : t('msgMember') }}</span
      >
    </div>
    <form @submit.prevent="saveProfile" @input="profileMessage = ''">
      <TextField
        :label="t('msgDisplayName')"
        v-model="displayName"
        maxlength="64"
        :placeholder="user.name"
        :disabled="busy"
        autocomplete="nickname"
      />
      <SelectField
        :label="t('msgAvatarColor')"
        v-model="avatarColor"
        :disabled="busy"
      >
        <option :key="hex" v-for="(label, hex) in avatarColors" :value="hex">
          {{ label }}
        </option>
      </SelectField>
      <ActionButton :busy="busy">{{ t('msgSaveProfile') }}</ActionButton>
      <FormNotice :message="profileMessage" />
    </form>
    <FormNotice :error="error" />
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
      <ActionButton :busy="busy">{{ t('msgChangePassword') }}</ActionButton>
      <FormNotice :message="passwordMessage" />
    </form>
  </section>
</template>
