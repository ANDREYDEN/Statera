import { RecordCurrency } from './currency'

export type UserGroup = {
    groupId: string
    name: string
    memberCount: number
    unmarkedExpenses?: number
    balance?: {[from: string]: {[to: string]: number }}
    currency?: RecordCurrency
    /** Only set on groups created before `currency` was introduced */
    currencySign?: string
}
