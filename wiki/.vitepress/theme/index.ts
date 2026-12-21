import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import ElTag from './components/ElTag.vue'
import DataTable from './components/DataTable.vue'
import UnitCard from './components/UnitCard.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('ElTag', ElTag)
    app.component('DataTable', DataTable)
    app.component('UnitCard', UnitCard)
  },
} satisfies Theme
