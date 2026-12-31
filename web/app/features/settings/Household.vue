<script setup lang="ts">
import { Users } from 'lucide-vue-next'
import { client, state } from '~/repository'
const { t } = usePreferences()
const emit = defineEmits<{ created: [] }>()
const { busy, error, run } = useAction()
const confirmation = ref('')
const newUser = reactive({ name: '', password: '' })

function createAccount() {
  return run(async () => {
    await client.createUser(newUser)
    emit('created')
    newUser.name = ''
    newUser.password = ''
    confirmation.value = t('msgAccountCreated')
  })
}
</script>

<template>
  <section v-if="state">
    <h2><Users />{{ t('msgHousehold') }}</h2>
    <template v-if="state.user.admin"
      ><h3>{{ t('msgNewAccount') }}</h3>
      <form @submit.prevent="createAccount">
        <input
          v-model="newUser.name"
          required
          :placeholder="t('msgUsername')"
        />
        <input
          type="password"
          v-model="newUser.password"
          required
          minlength="12"
          :placeholder="t('msgPassword')"
        />
        <button class="primary" :disabled="busy">{{ t('msgCreate') }}</button>
      </form></template
    >
    <NuxtLink v-if="$route.path !== '/admin'" to="/admin">{{
      t('msgAdmin')
    }}</NuxtLink>
    <output v-if="confirmation">{{ confirmation }}</output>
    <p v-if="error" role="alert">{{ error }}</p>
  </section>
</template>
