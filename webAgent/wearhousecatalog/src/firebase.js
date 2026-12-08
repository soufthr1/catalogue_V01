import { initializeApp, getApps, getApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';
import { getFunctions } from 'firebase/functions';
import { getStorage } from 'firebase/storage';

const firebaseConfig = {
  apiKey: "AIzaSyAjXIJR6EmGHwSIkHB7D9s7sjuDRea5sdo",
  authDomain: "wearhousecatalog.firebaseapp.com",
  projectId: "wearhousecatalog",
  storageBucket: "wearhousecatalog.firebasestorage.app",
  messagingSenderId: "934520783035",
  appId: "1:934520783035:web:560622824057b58e5be99e",
  measurementId: "G-GX39FK99V7"
};

const app = getApps().length === 0 ? initializeApp(firebaseConfig) : getApp();
export const auth = getAuth(app);
export const db = getFirestore(app);
export const functions = getFunctions(app);
export const storage = getStorage(app);