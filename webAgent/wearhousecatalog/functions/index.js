const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { FieldValue, getFirestore } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');

initializeApp();

const db = getFirestore();

exports.createManagedUser = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }

  const callerProfile = await db
    .collection('users')
    .doc(request.auth.uid)
    .get();
  if (!callerProfile.exists || callerProfile.data().role !== 'ADMIN') {
    throw new HttpsError('permission-denied', 'Admin access is required.');
  }

  const email =
    typeof request.data?.email === 'string'
      ? request.data.email.trim().toLowerCase()
      : '';
  const password =
    typeof request.data?.password === 'string' ? request.data.password : '';
  const role = request.data?.role;
  const distributorCode =
    typeof request.data?.distributorCode === 'string'
      ? request.data.distributorCode.trim()
      : '';

  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError('invalid-argument', 'A valid email is required.');
  }
  if (password.length < 8) {
    throw new HttpsError(
      'invalid-argument',
      'The password must contain at least 8 characters.',
    );
  }
  if (!['ADMIN', 'AGENT_DEPOT', 'GMS'].includes(role)) {
    throw new HttpsError('invalid-argument', 'The selected role is invalid.');
  }
  if (role === 'AGENT_DEPOT') {
    if (!distributorCode) {
      throw new HttpsError(
        'invalid-argument',
        'A distributor code is required for depot agents.',
      );
    }
    const distributor = await db
      .collection('distributors')
      .doc(distributorCode)
      .get();
    if (!distributor.exists) {
      throw new HttpsError('not-found', 'The distributor does not exist.');
    }
  }

  let createdUser;
  try {
    createdUser = await getAuth().createUser({ email, password });
    const profile = {
      email,
      role,
      distributorCode: role === 'AGENT_DEPOT' ? distributorCode : null,
      createdAt: FieldValue.serverTimestamp(),
    };
    await db.collection('users').doc(createdUser.uid).set(profile);
    return { uid: createdUser.uid };
  } catch (error) {
    if (createdUser) {
      try {
        await getAuth().deleteUser(createdUser.uid);
      } catch (cleanupError) {
        console.error('Unable to roll back created Auth user:', cleanupError);
      }
    }
    if (error instanceof HttpsError) throw error;
    if (error.code === 'auth/email-already-exists') {
      throw new HttpsError('already-exists', 'That email is already in use.');
    }
    console.error('Unable to create managed user:', error);
    throw new HttpsError('internal', 'Unable to create the user profile.');
  }
});
