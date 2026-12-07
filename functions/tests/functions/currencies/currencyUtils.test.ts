import { getSearchTerms } from '../../../src/functions/currencies/currencyUtils'

describe('getSearchTerms', () => {
  it('includes prefixes of the code, the name and each word', () => {
    const terms = getSearchTerms('USD', 'US Dollar')

    expect(terms).toEqual(
      expect.arrayContaining(['u', 'us', 'usd', 'us d', 'us dollar', 'do'])
    )
  })
})
