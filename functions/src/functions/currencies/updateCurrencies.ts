import * as admin from 'firebase-admin'
import { Currency, CurrencyRate } from '../../types/currency'
import {
  CurrenciesResponse,
  CurrencyInfo,
  LatestRatesResponse,
} from './currencyTypes'
import { BASE_CURRENCY, MAJOR_CURRENCIES } from './currencyConstants'
import { getSearchTerms } from './currencyUtils'

const API_URL = 'https://api.currencyapi.com/v3'
const MAX_BATCH_SIZE = 400


/**
 * Fetches fiat currencies and their latest rates relative to {@link BASE_CURRENCY} from
 * currencyapi.com and stores each one in `currencies/{code}`, with a daily
 * snapshot of its rate in `currencies/{code}/rates/{YYYY-MM-DD}`.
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

  const updatedAt = admin.firestore.Timestamp.fromDate(now)
  const currencies = Object.values(infos.data ?? {})
    .filter((info) => rates.data?.[info.code] !== undefined)
    .map((info) => toCurrency(info, rates.data[info.code].value, updatedAt))
  if (currencies.length === 0) throw new Error('No currencies to store')

  const date = now.toISOString().slice(0, 10)
  await saveCurrencies(currencies, date)

  console.log(`Stored ${currencies.length} currencies for ${date}`)
  return currencies
}

function toCurrency(
  info: CurrencyInfo,
  rate: number,
  updatedAt: admin.firestore.Timestamp
): Currency {
  const majorIndex = MAJOR_CURRENCIES.indexOf(info.code)

  return {
    code: info.code,
    name: info.name,
    sign: info.symbol,
    rate,
    searchTerms: getSearchTerms(info.code, info.name),
    sortOrder: majorIndex === -1 ? 1000 : majorIndex,
    updatedAt,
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

async function saveCurrencies(currencies: Currency[], date: string) {
  const collection = admin.firestore().collection('currencies')
  const writes = currencies.flatMap((currency) => {
    const currencyRef = collection.doc(currency.code)
    const rate: CurrencyRate = { date, rate: currency.rate }
    return [
      { ref: currencyRef, data: currency },
      { ref: currencyRef.collection('rates').doc(date), data: rate },
    ]
  })

  for (let i = 0; i < writes.length; i += MAX_BATCH_SIZE) {
    const batch = admin.firestore().batch()
    for (const write of writes.slice(i, i + MAX_BATCH_SIZE)) {
      batch.set(write.ref, write.data)
    }
    await batch.commit()
  }
}
