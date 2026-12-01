import { firestore } from 'firebase-admin'

export const MAX_BATCH_SIZE = 500

/**
 * Executes a series of batch writes performing `operation` on every `item`.
 * @param {T[]} items - items to operate on
 * @param {function} operation - a callback that takes the individual item and a batch and performs the desired batch manipulation
 * @param {firestore.Firestore} db - firestore instance
 */
export async function batchWrite<T>(
  items: T[],
  operation: (batch: firestore.WriteBatch, item: T) => void,
  db: firestore.Firestore = firestore()
): Promise<void> {
  for (let i = 0; i < items.length; i += MAX_BATCH_SIZE) {
    const batch = db.batch()
    const chunk = items.slice(i, i + MAX_BATCH_SIZE)
    for (const item of chunk) {
      operation(batch, item)
    }
    await batch.commit()
  }
}
