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
  /** Daily rates of the last `RATE_HISTORY_DAYS` days, keyed by `YYYY-MM-DD` */
  history: RateHistory
  updatedAt: firestore.Timestamp
}

export type RateHistory = { [date: string]: number }
