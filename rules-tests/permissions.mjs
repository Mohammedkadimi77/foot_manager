import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, collection, getDocs, getDoc, setDoc, deleteDoc, updateDoc } from 'firebase/firestore';
import { readFileSync } from 'node:fs';

const env = await initializeTestEnvironment({
  projectId: 'demo-foot-manager',
  firestore: {
    host: '127.0.0.1', port: 18751,
    rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8')
  }
});
try {
  const owner = env.authenticatedContext('coachA').firestore();
  const other = env.authenticatedContext('coachB').firestore();
  const guest = env.unauthenticatedContext().firestore();
  const team = 'teams/coachA';
  await assertFails(setDoc(doc(other, team), {coachId: 'coachB'}));
  await assertFails(setDoc(doc(owner, team), {coachId: 'coachB'}));
  await assertSucceeds(setDoc(doc(owner, team), {coachId: 'coachA'}));
  await assertSucceeds(getDoc(doc(owner, team)));
  await assertFails(updateDoc(doc(owner, team), {coachId: 'coachB'}));
  await assertFails(getDocs(collection(owner, 'teams')));
  for (const db of [other, guest]) {
    await assertFails(getDoc(doc(db, team)));
    await assertFails(deleteDoc(doc(db, team)));
  }
  for (const name of ['players','matches','matches/game/events','training_sessions','player_goals','attendance']) {
    const path = 'users/coachA/' + name;
    const id = path + '/example';
    await assertSucceeds(setDoc(doc(owner, id), {date: 1}));
    await assertSucceeds(getDocs(collection(owner, path)));
    for (const db of [other, guest]) {
      await assertFails(getDoc(doc(db, id)));
      await assertFails(getDocs(collection(db, path)));
      await assertFails(setDoc(doc(db, id), {date: 2}));
      await assertFails(deleteDoc(doc(db, id)));
    }
    await assertSucceeds(deleteDoc(doc(owner, id)));
  }
  for (const path of ['sessions','players','matches','users/coachA/roles']) {
    await assertFails(getDocs(collection(owner, path)));
    await assertFails(setDoc(doc(owner, path + '/example'), {role: 'admin'}));
  }
  console.log('PASS: team ownership, private records, nested events, guest and cross-account denial');
} finally {
  await env.cleanup();
}
