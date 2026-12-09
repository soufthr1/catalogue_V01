import React, { useState, useEffect } from 'react';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from './firebase';
import Login from './components/login';
import AgentDepotDashboard from './components/AgentDepotDashboard';
import AdminDashboard from './components/AdminDashboard';
import GmsDashboard from './components/GmsDashboard';

export default function App() {
  const [user, setUser] = useState(null);
  const [role, setRole] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    let active = true;
    const unsubscribe = onAuthStateChanged(auth, async (currentUser) => {
      if (!currentUser) {
        if (active) {
          setUser(null);
          setRole(null);
          setError('');
          setLoading(false);
        }
        return;
      }

      setLoading(true);
      setError('');
      try {
        const profile = await getDoc(doc(db, 'users', currentUser.uid));
        if (!active) return;
        setUser(currentUser);
        setRole(profile.exists() ? profile.data().role : null);
      } catch (loadError) {
        console.error('Unable to load user profile:', loadError);
        if (active) {
          setUser(currentUser);
          setRole(null);
          setError('Impossible de vérifier votre profil. Réessayez.');
        }
      } finally {
        if (active) setLoading(false);
      }
    });

    return () => {
      active = false;
      unsubscribe();
    };
  }, []);

  if (loading) {
    return (
      <div className="min-h-screen bg-blue-900 flex items-center justify-center text-white font-bold">
        Chargement de l'application...
      </div>
    );
  }

  if (!user) return <Login />;
  if (role === 'ADMIN') return <AdminDashboard user={user} />;
  if (role === 'AGENT_DEPOT') return <AgentDepotDashboard />;
  if (role === 'GMS') return <GmsDashboard user={user} />;

  return (
    <div className="min-h-screen flex flex-col items-center justify-center gap-4 bg-gray-100 p-6 text-center">
      <p className="max-w-md text-sm text-gray-700">
        {error || 'Votre compte n’a pas de rôle autorisé. Contactez un administrateur.'}
      </p>
      {error && (
        <button
          onClick={() => window.location.reload()}
          className="rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white"
        >
          Réessayer
        </button>
      )}
      <button
        onClick={() => signOut(auth)}
        className="rounded-lg bg-gray-700 px-4 py-2 text-sm font-semibold text-white"
      >
        Déconnexion
      </button>
    </div>
  );
}