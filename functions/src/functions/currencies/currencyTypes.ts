export type CurrencyInfo = {
  code: string
  name: string
  symbol: string
}

export type CurrenciesResponse = {
  data: { [code: string]: CurrencyInfo }
}
export type LatestRatesResponse = {
  data: { [code: string]: { code: string; value: number } }
}
