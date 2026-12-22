<script setup lang="ts">
import { Users } from 'lucide-vue-next';
import { api, state } from '~/repository';
const { t } = usePreferences();
const { error, run } = useAction();
const confirmation = ref('');
const newUser = reactive({ name: '', password: '' });

function createAccount() {
  return run(async () => {
    await api('users', newUser);
    newUser.name = '';
    newUser.password = '';
    confirmation.value = t('Account created', 'Konto angelegt');
  });
}
</script>

<template>
  <section v-if="state">
    <h2><Users />{{ t('Household', 'Haushalt') }}</h2>
    <template v-if="state.user.admin"
      ><h3>{{ t('New account', 'Neues Konto') }}</h3>
      <form @submit.prevent="createAccount">
        <input
          v-model="newUser.name"
          required
          :placeholder="t('Username', 'Benutzername')"
        />
        <input
          type="password"
          v-model="newUser.password"
          required
          minlength="12"
          :placeholder="t('Password', 'Passwort')"
        />
        <button class="primary">{{ t('Create', 'Erstellen') }}</button>
      </form></template
    >
    <output v-if="confirmation">{{ confirmation }}</output>
    <p v-if="error" role="alert">{{ error }}</p>
  </section>
</template>
