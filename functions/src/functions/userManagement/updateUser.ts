import { UserData } from '../../types/userData'
import * as admin from 'firebase-admin'
import { auth } from 'firebase-admin'
import { propertyChanged } from '../../utils'
import { Group } from '../../types/group'
import { batchWrite } from '../../utils/firestoreUtils'

export async function updateUser(
  userId: string,
  oldUserData: UserData,
  newUserData: UserData
) {
  const targetPropertyChanged = propertyChanged(
    oldUserData,
    newUserData,
    'name',
    'photoURL',
    'paymentInfo'
  )

  console.log('updateUser params', {
    userId,
    oldUserData,
    newUserData,
    targetPropertyChanged,
  })
  if (targetPropertyChanged) {
    try {
      await updateUsersInGroups(userId, newUserData)
    } catch (e) {
      console.error('Something went wrong while updating user in groups', e)
    }

    try {
      await updateUserInContacts(userId, newUserData)
    } catch (e) {
      console.error('Something went wrong while updating user in contacts', e)
    }

    try {
      await updateAuthUser(userId, newUserData)
    } catch (e) {
      console.error('Something went wrong while updating user in Auth', e)
    }
  }
}

async function updateUsersInGroups(userId: string, userData: UserData) {
  const groupsSnap = await admin
    .firestore()
    .collection('groups')
    .where('memberIds', 'array-contains', userId)
    .get()

  await batchWrite(groupsSnap.docs, (batch, groupDoc) => {
    const members = (groupDoc.data() as Group).members.map((member) => {
      if (member.uid === userId) {
        return {
          ...member,
          name: userData.name,
          photoURL: userData.photoURL ?? null,
          paymentInfo: userData.paymentInfo ?? null,
        }
      }
      return member
    })

    batch.update(groupDoc.ref, { members })
  })

  console.log(`Updated user in ${groupsSnap.docs.length} groups`)
}

async function updateUserInContacts(userId: string, userData: UserData) {
  const contactsSnap = await admin
    .firestore()
    .collectionGroup('contacts')
    .where('uid', '==', userId)
    .get()

  await batchWrite(contactsSnap.docs, (batch, contactDoc) => {
    batch.update(contactDoc.ref, {
      name: userData.name,
      photoURL: userData.photoURL ?? null,
    })
  })

  console.log(`Updated user in ${contactsSnap.docs.length} contacts`)
}

async function updateAuthUser(userId: string, userData: UserData) {
  await auth().updateUser(userId, {
    photoURL: userData.photoURL,
    displayName: userData.name,
  })
  console.log(`Updated auth user ${userId}`)
}
