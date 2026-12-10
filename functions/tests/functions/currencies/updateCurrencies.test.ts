import * as admin from 'firebase-admin'
import { updateCurrencies } from '../../../src/functions/currencies/updateCurrencies'
import { Currency, RateHistory } from '../../../src/types/currency'
import { deleteAllData } from '../../testUtils'

admin.initializeApp()

const API_KEY = 'test-key'
const NOW = new Date('2026-11-25T00:00:00Z')
const CURRENCIES_RESPONSE = {
  data: {
    USD: { code: 'USD', name: 'US Dollar', symbol: '$' },
    EUR: { code: 'EUR', name: 'Euro', symbol: '€' },
    AED: { code: 'AED', name: 'United Arab Emirates Dirham', symbol: 'AED' },
  },
}
const LATEST_RESPONSE = {
  meta: { last_updated_at: '2026-11-24T23:59:59Z', base_currency: 'CAD' },
  data: {
    USD: { code: 'USD', value: 0.72 },
    EUR: { code: 'EUR', value: 0.9 },
    AED: { code: 'AED', value: 3.67 },
  },
}

describe('updateCurrencies', () => {
  beforeEach(deleteAllData)

  it('stores every currency with its latest rate', async () => {
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)

    await updateCurrencies(API_KEY, fetchFn, NOW)

    const eur = await getCurrency('EUR')
    expect(eur.name).toEqual('Euro')
    expect(eur.sign).toEqual('€')
    expect(eur.rate).toEqual(0.9)
    expect(eur.searchTerms).toEqual(expect.arrayContaining(['e', 'eu', 'eur']))
  })

  it('adds the latest rate to the history', async () => {
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)

    await updateCurrencies(API_KEY, fetchFn, NOW)

    const eur = await getCurrency('EUR')
    expect(eur.history).toEqual({ '2026-11-25': 0.9 })
  })

  it('keeps the history from previous days', async () => {
    await seedHistory('EUR', { '2026-11-24': 0.8 })
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)

    await updateCurrencies(API_KEY, fetchFn, NOW)

    const eur = await getCurrency('EUR')
    expect(eur.history).toEqual({ '2026-11-24': 0.8, '2026-11-25': 0.9 })
  })

  it('sortOrders major currencies first', async () => {
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)

    await updateCurrencies(API_KEY, fetchFn, NOW)

    const usd = await getCurrency('USD')
    const eur = await getCurrency('EUR')
    const aed = await getCurrency('AED')
    expect(usd.sortOrder).toBeLessThan(eur.sortOrder)
    expect(eur.sortOrder).toBeLessThan(aed.sortOrder)
  })

  it('drops rates older than 7 days from the history', async () => {
    await seedHistory('EUR', { '2026-11-17': 0.7, '2026-11-18': 0.8 })
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)

    await updateCurrencies(API_KEY, fetchFn, NOW)

    const eur = await getCurrency('EUR')
    expect(eur.history).toEqual({ '2026-11-18': 0.8, '2026-11-25': 0.9 })
  })

  it('does not change the history when a request fails', async () => {
    await seedHistory('EUR', { '2026-11-01': 0.7 })
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, LATEST_RESPONSE)
    fetchFn.mockResolvedValueOnce(errorResponse())

    await expect(updateCurrencies(API_KEY, fetchFn, NOW)).rejects.toThrow()

    const eur = await getCurrency('EUR')
    expect(eur.history).toEqual({ '2026-11-01': 0.7 })
  })

  it('does not store anything when a request fails', async () => {
    const fetchFn = mockFetch(CURRENCIES_RESPONSE, { message: 'Unauthorized' })
    fetchFn.mockResolvedValueOnce(errorResponse())

    await expect(updateCurrencies(API_KEY, fetchFn, NOW)).rejects.toThrow()

    const docs = await admin.firestore().collection('currencies').get()
    expect(docs.empty).toBe(true)
  })

  it('does not store an empty response', async () => {
    const fetchFn = mockFetch({ data: {} }, { data: {} })

    await expect(updateCurrencies(API_KEY, fetchFn, NOW)).rejects.toThrow()

    const docs = await admin.firestore().collection('currencies').get()
    expect(docs.empty).toBe(true)
  })
})

async function seedHistory(code: string, history: RateHistory) {
  await admin.firestore().doc(`currencies/${code}`).set({ code, history })
}

async function getCurrency(code: string): Promise<Currency> {
  const doc = await admin.firestore().doc(`currencies/${code}`).get()
  return doc.data() as Currency
}

function mockFetch(currenciesBody: object, latestBody: object): jest.Mock {
  return jest.fn((url: string) => {
    const body = url.includes('/currencies') ? currenciesBody : latestBody
    return Promise.resolve(successResponse(body))
  })
}

function successResponse(body: object) {
  return {
    ok: true,
    json: async () => body,
    text: async () => JSON.stringify(body),
  }
}

function errorResponse() {
  return {
    ok: false,
    json: async () => ({ message: 'Unauthorized' }),
    text: async () => 'Unauthorized',
  }
}
