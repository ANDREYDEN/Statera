import { firestore } from 'firebase-admin'

export type Currency = {
  code: string
  name: string
  sign: string
  /** Amount of this currency that equals one unit of `BASE_CURRENCY` */
  rate: number
  /** Lowercase prefixes of the code and name used to search currencies */
  searchTerms: string[]
  sortOrder: number
  updatedAt: firestore.Timestamp
}

export type RecordCurrency = {
  code: string
  sign: string
}

/** Document in `currencies/{code}/rates/{YYYY-MM-DD}` */
export type CurrencyRate = {
  date: string
  rate: number
}
