import js from '@eslint/js'
import ts from 'typescript-eslint'
import vue from 'eslint-plugin-vue'

export default [
  { ignores: ['app/generated/**','.nuxt/**','.output/**','dist/**'] },
  js.configs.recommended,
  ...ts.configs.recommended,
  ...vue.configs['flat/essential'],
  { files:['**/*.vue'],languageOptions:{parserOptions:{parser:ts.parser,extraFileExtensions:['.vue']}},
    rules:{'vue/multi-word-component-names':'off'} },
  { files:['**/*.{vue,ts}'],rules:{'no-undef':'off','@typescript-eslint/no-unused-vars':['error',{argsIgnorePattern:'^_'}]} },
]
