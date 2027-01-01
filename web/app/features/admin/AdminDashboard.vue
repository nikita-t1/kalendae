<script setup lang="ts">
import { Users, RefreshCw } from 'lucide-vue-next'
import Household from '../settings/Household.vue'
import { client } from '~/repository'

defineEmits<{ back: [] }>()
const { t } = usePreferences()
const { busy, error, run } = useAction()
type Account = Awaited<ReturnType<typeof client.household>>['users'][number]
const accounts = ref<Account[]>([])
const disabled = computed(
  () => accounts.value.filter((account) => account.disabled).length,
)
async function load() {
  accounts.value = (await client.household()).users
}
function refresh() {
  return run(load)
}
function toggle(account: Account) {
  if (
    !account.disabled &&
    !window.confirm(t('msgDisableConfirm', { name: account.name }))
  )
    return
  return run(async () => {
    await client.setDisabled({ id: account.id, disabled: !account.disabled })
    await load()
  })
}
onMounted(refresh)
</script>
<template>
  <SettingsLayout :title="t('msgAdmin')" @back="$emit('back')"
    ><template #actions>
      <ActionButton
        class="ml-auto"
        @click="refresh"
        :disabled="busy"
        :aria-label="t('msgRefresh')"
      >
        <RefreshCw />
      </ActionButton>
    </template>
    <main
      class="preferences mx-auto grid w-full max-w-[1100px] items-start gap-5 lg:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)] max-[1061px]:grid-cols-1 max-[1061px]:max-w-[680px] narrow:p-[10px]"
    >
      <SettingsPanel :aria-busy="busy">
        <h2><Users />{{ t('msgAccounts') }}</h2>
        <div class="grid grid-cols-2 gap-2">
          <div
            v-for="(count, label) in {
              [t('msgActive')]: accounts.length - disabled,
              [t('msgDisabled')]: disabled,
            }"
            :key="label"
            class="rounded-lg bg-[var(--rail)] px-4 py-3"
          >
            <strong class="block text-2xl">{{ count }}</strong>{{ label }}
          </div>
        </div>
        <FormNotice :error="error" />
        <div
          v-for="account in accounts"
          :key="account.id"
          class="data-row flex flex-wrap items-center gap-2 border-t border-solid border-(--line) pt-[10px] [overflow-wrap:anywhere] max-[1061px]:gap-[6px]"
        >
          <strong>{{ account.name }}</strong>
          <small>{{
            account.admin
              ? 'Admin'
              : account.disabled
                ? t('msgDisabled')
                : t('msgActive')
          }}</small>
          <ActionButton
            v-if="!account.admin"
            class="ml-auto"
            :disabled="busy"
            @click="toggle(account)"
          >
            {{ account.disabled ? t('msgEnable') : t('msgDisable') }}
          </ActionButton>
        </div>
      </SettingsPanel>
      <Household @created="refresh" />
    </main>
  </SettingsLayout>
</template>
