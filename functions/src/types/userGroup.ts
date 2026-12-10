import { CurrencyInfo } from './currencyInfo'

export type UserGroup = {
  groupId: string
  name: string
  memberCount: number
  unmarkedExpenses?: number
  balance?: { [from: string]: { [to: string]: number } }
  currency?: CurrencyInfo
  /** Only set on groups created before `currency` was introduced */
  currencySign?: string
}
