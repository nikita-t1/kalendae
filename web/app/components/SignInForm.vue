<script setup lang="ts">
import { login, pending } from '~/repository';
const { t } = usePreferences();
const { busy, error, run } = useAction();
const setup = defineModel<boolean>({ required: true });
defineProps<{ serverError: string }>();
const credentials = reactive({ name: '', password: '', setupToken: '' });

function signIn() {
  return run(async () => {
    await login(setup.value ? 'setup' : 'login', credentials);
    credentials.password = '';
    credentials.setupToken = '';
    setup.value = false;
  });
}
</script>

<template>
  <main class="welcome">
    <form class="box" @submit.prevent="signIn">
      <h1><img src="/icon.svg" alt="" width="30" height="30" /> kalendae</h1>
      <h2>
        {{
          setup
            ? t('Create administrator', 'Administrator anlegen')
            : t('Sign in', 'Anmelden')
        }}
      </h2>
      <p v-if="setup && pending" role="alert">
        {{
          t(
            'Unsent edits are saved here. Use another browser profile for setup.',
            'Hier sind ungesendete Änderungen gespeichert. Für die Einrichtung ein anderes Browserprofil verwenden.',
          )
        }}
      </p>
      <label v-if="setup"
        >Setup token<input
          required
          type="password"
          v-model="credentials.setupToken"
      /></label>
      <label
        >{{ t('Username', 'Benutzername')
        }}<input autocomplete="username" required v-model="credentials.name"
      /></label>
      <label
        >{{ t('Password', 'Passwort')
        }}<input
          type="password"
          required
          minlength="12"
          v-model="credentials.password"
          :autocomplete="setup ? 'new-password' : 'current-password'"
      /></label>
      <p v-if="error || serverError" role="alert">{{ error || serverError }}</p>
      <button class="primary" :disabled="busy || (setup && pending > 0)">
        {{
          setup
            ? t('Create account', 'Konto anlegen')
            : t('Sign in', 'Anmelden')
        }}
      </button>
    </form>
  </main>
</template>
