export function getSearchTerms(code: string, name: string): string[] {
  const phrases = [code, name, ...name.split(/\s+/)]
  const terms = phrases.flatMap((phrase) => getPrefixes(phrase.toLowerCase()))
  return [...new Set(terms)]
}

export function getPrefixes(text: string): string[] {
  return Array.from({ length: text.length }, (_, i) => text.slice(0, i + 1))
}
