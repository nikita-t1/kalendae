<script setup lang="ts">
import { ArrowLeft, Users, RefreshCw } from 'lucide-vue-next'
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
  <section
    class="workspace settings-page overflow-y-auto bg-[var(--canvas)] flex min-h-0 min-w-0 flex-col px-[14px] pb-[14px] tablet:px-[10px] tablet:pb-[12px] narrow:h-full narrow:p-0 narrow:[&>header]:bg-(--brand) narrow:[&>header]:px-[14px]"
  >
    <header
      class="flex shrink-0 items-center h-[clamp(56px,7vh,66px)] gap-[10px] tablet:gap-[7px] narrow:h-[62px] narrow:gap-[4px] narrow:px-[10px] narrow:py-[6px] narrow:text-white mx-auto w-full max-w-[1100px]"
    >
      <ActionButton @click="$emit('back')" :aria-label="t('msgCalendar')">
        <ArrowLeft />
      </ActionButton>
      <h1>{{ t('msgAdmin') }}</h1>
      <ActionButton
        class="ml-auto"
        @click="refresh"
        :disabled="busy"
        :aria-label="t('msgRefresh')"
      >
        <RefreshCw />
      </ActionButton>
    </header>
    <main
      class="preferences mx-auto grid w-full max-w-[1100px] items-start gap-5 lg:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)] max-[1061px]:grid-cols-1 max-[1061px]:max-w-[680px] narrow:p-[10px]"
    >
      <section
        class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
        :aria-busy="busy"
      >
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
      </section>
      <Household @created="refresh" />
    </main>
  </section>
</template>
