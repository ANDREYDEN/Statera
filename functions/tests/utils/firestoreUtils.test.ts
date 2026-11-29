import { firestore } from 'firebase-admin'
import { batchWrite, MAX_BATCH_SIZE } from '../../src/utils/firestoreUtils'

function createFakeDb() {
  const batches: { writes: number[]; committed: boolean }[] = []
  const db = {
    batch: () => {
      const batch = { writes: [] as number[], committed: false }
      batches.push(batch)
      return {
        set: (item: number) => batch.writes.push(item),
        commit: async () => {
          batch.committed = true
        },
      }
    },
  }

  return { db: db as unknown as firestore.Firestore, batches }
}

describe('firestoreUtils', () => {
  describe('batchWrite', () => {
    it('commits nothing when there are no items', async () => {
      const { db, batches } = createFakeDb()

      await batchWrite([], () => {}, db)

      expect(batches).toHaveLength(0)
    })

    it('applies the operation to every item in a single batch', async () => {
      const { db, batches } = createFakeDb()

      await batchWrite(
        [1, 2, 3],
        (batch, item) => batch.set(item as never, {}),
        db
      )

      expect(batches).toEqual([{ writes: [1, 2, 3], committed: true }])
    })

    it('splits items into batches of the maximum size', async () => {
      const { db, batches } = createFakeDb()
      const items = Array.from({ length: MAX_BATCH_SIZE * 2 + 1 }, (_, i) => i)

      await batchWrite(items, (batch, item) => batch.set(item as never, {}), db)

      expect(batches.map((batch) => batch.writes.length)).toEqual([
        MAX_BATCH_SIZE,
        MAX_BATCH_SIZE,
        1,
      ])
      expect(batches.every((batch) => batch.committed)).toBe(true)
      expect(batches.flatMap((batch) => batch.writes)).toEqual(items)
    })
  })
})
