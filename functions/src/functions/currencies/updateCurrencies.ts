import * as admin from 'firebase-admin'
import { Currency, RateHistory } from '../../types/currency'
import {
  CurrenciesResponse,
  CurrencyInfo,
  LatestRatesResponse,
} from './currencyTypes'
import { BASE_CURRENCY, MAJOR_CURRENCIES } from './currencyConstants'
import { getSearchTerms } from './currencyUtils'
import { batchWrite } from '../../utils/firestoreUtils'

const API_URL = 'https://api.currencyapi.com/v3'

export const RATE_HISTORY_DAYS = 7
const DAY_MS = 24 * 60 * 60 * 1000

/**
 * Fetches fiat currencies and their latest rates relative to {@link BASE_CURRENCY} from
 * currencyapi.com and stores each one in `currencies/{code}`.
 * {@link RATE_HISTORY_DAYS} days.
 * @param {string} apiKey currencyapi.com API key.
 * @param {Function} fetchFn Fetch implementation, injectable for tests.
 * @param {Date} now Timestamp used for `updatedAt` and the snapshot date.
 * @return {Promise<Currency[]>} The currencies that were stored.
 */
export async function updateCurrencies(
  apiKey: string,
  fetchFn: typeof fetch = fetch,
  now: Date = new Date()
): Promise<Currency[]> {
  const [infos, rates] = await Promise.all([
    fetchFromApi<CurrenciesResponse>('currencies?type=fiat', apiKey, fetchFn),
    fetchFromApi<LatestRatesResponse>(
      `latest?base_currency=${BASE_CURRENCY}&type=fiat`,
      apiKey,
      fetchFn
    ),
  ])

  const supportedInfos = Object.values(infos.data ?? {}).filter(
    (info) => rates.data?.[info.code] !== undefined
  )
  if (supportedInfos.length === 0) throw new Error('No currencies to store')

  const historyByCode = await getHistoryByCode()
  const currencies = supportedInfos.map((info) => {
    const rate = rates.data[info.code].value
    const history = updateHistory(historyByCode[info.code], rate, now)
    return toCurrency(info, rate, history, now)
  })
  await saveCurrencies(currencies)

  console.log(`Stored ${currencies.length} currencies`)
  return currencies
}

async function getHistoryByCode(): Promise<Record<string, RateHistory>> {
  const snap = await admin.firestore().collection('currencies').get()
  return Object.fromEntries(
    snap.docs.map((doc) => [doc.id, (doc.data() as Currency).history ?? {}])
  )
}

function updateHistory(
  history: RateHistory | undefined,
  rate: number,
  now: Date
): RateHistory {
  const cutoff = toDateString(
    new Date(now.getTime() - RATE_HISTORY_DAYS * DAY_MS)
  )
  const keptEntries = Object.entries(history ?? {}).filter(
    ([date]) => date >= cutoff
  )

  return { ...Object.fromEntries(keptEntries), [toDateString(now)]: rate }
}

function toCurrency(
  info: CurrencyInfo,
  rate: number,
  history: RateHistory,
  now: Date
): Currency {
  const majorIndex = MAJOR_CURRENCIES.indexOf(info.code)

  return {
    code: info.code,
    name: info.name,
    sign: info.symbol,
    rate,
    searchTerms: getSearchTerms(info.code, info.name),
    sortOrder: majorIndex === -1 ? 1000 : majorIndex,
    history,
    updatedAt: admin.firestore.Timestamp.fromDate(now),
  }
}

async function fetchFromApi<T>(
  path: string,
  apiKey: string,
  fetchFn: typeof fetch
): Promise<T> {
  const response = await fetchFn(`${API_URL}/${path}`, {
    headers: { apikey: apiKey },
  })
  if (!response.ok) {
    const error = await response.text()
    throw new Error(`Error fetching ${path} from currencyapi.com: ${error}`)
  }

  return (await response.json()) as T
}

async function saveCurrencies(currencies: Currency[]) {
  const collection = admin.firestore().collection('currencies')
  await batchWrite(currencies, (batch, currency) =>
    batch.set(collection.doc(currency.code), currency)
  )
}

function toDateString(date: Date): string {
  return date.toISOString().slice(0, 10)
}
