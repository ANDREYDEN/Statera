import { CurrencyInfo } from './currencyInfo'
import { UserData } from './userData'

export type Group = {
  name: string
  debtThreshold: number
  currency?: CurrencyInfo
  /** Only set on groups created before `currency` was introduced */
  currencySign?: string
  balance: { [from: string]: { [to: string]: number } }
  members: UserData[]
}
