<script setup lang="ts">
import { Users } from 'lucide-vue-next'
import { client } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state } = useRepositoryState()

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
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
    v-if="state"
  >
    <h2><Users />{{ t('msgHousehold') }}</h2>
    <template v-if="state.user.admin"
      ><h3>{{ t('msgNewAccount') }}</h3>
      <form @submit.prevent="createAccount">
        <TextField
          :label="t('msgUsername')"
          v-model="newUser.name"
          required
          :placeholder="t('msgUsername')"
        />
        <TextField
          :label="t('msgPassword')"
          type="password"
          v-model="newUser.password"
          required
          minlength="12"
          :placeholder="t('msgPassword')"
        />
        <ActionButton primary :busy="busy">{{ t('msgCreate') }}</ActionButton>
      </form></template
    >
    <NuxtLink v-if="$route.path !== '/admin'" to="/admin">{{
      t('msgAdmin')
    }}</NuxtLink>
    <FormNotice :message="confirmation" />
    <FormNotice :error="error" />
  </section>
</template>
