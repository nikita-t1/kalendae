<script setup lang="ts">
import { login } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { pending } = useRepositoryState()

const { t } = usePreferences()
const { busy, error, run } = useAction()
const setup = defineModel<boolean>({ required: true })
defineProps<{ serverError: string }>()
const credentials = reactive({ name: '', password: '', setupToken: '' })

function signIn() {
  return run(async () => {
    await login(setup.value ? 'setup' : 'login', credentials)
    credentials.password = ''
    credentials.setupToken = ''
    setup.value = false
  })
}
</script>

<template>
  <main class="welcome grid min-h-dvh place-items-center p-[14px]">
    <form class="box max-w-[390px] [&>h1]:mb-[16px]" @submit.prevent="signIn">
      <h1><img src="/icon.svg" alt="" width="30" height="30" /> kalendae</h1>
      <h2>
        {{ setup ? t('msgCreateAdministrator') : t('msgSignIn') }}
      </h2>
      <p v-if="setup && pending" role="alert">
        {{ t('msgUnsentEditsAreSavedHereUseAnotherBrowser') }}
      </p>
      <label v-if="setup"
        >{{ t('setupToken')
        }}<input required type="password" v-model="credentials.setupToken"
      /></label>
      <TextField
        :label="t('msgUsername')"
        autocomplete="username"
        required
        v-model="credentials.name"
      />
      <label
        >{{ t('msgPassword')
        }}<input
          type="password"
          required
          minlength="12"
          v-model="credentials.password"
          :autocomplete="setup ? 'new-password' : 'current-password'"
      /></label>
      <FormNotice :error="error || serverError" />
      <ActionButton primary :disabled="busy || (setup && pending > 0)">
        {{ setup ? t('msgCreateAccount') : t('msgSignIn') }}
      </ActionButton>
    </form>
  </main>
</template>
