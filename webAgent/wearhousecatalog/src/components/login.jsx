import React, { useState } from 'react';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';

export default function Login() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const auth = getAuth();

  const handleLogin = async (e) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      await signInWithEmailAndPassword(auth, email, password);
    } catch (err) {
      console.error(err);
      setError('Identifiants incorrects ou compte inexistant.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-900 via-blue-700 to-red-600 flex items-center justify-center p-4 relative overflow-hidden">
      {/* Halos lumineux en arrière-plan */}
      <div className="absolute -top-32 -left-32 w-96 h-96 bg-blue-500 rounded-full mix-blend-multiply filter blur-3xl opacity-40"></div>
      <div className="absolute -bottom-32 -right-32 w-96 h-96 bg-red-500 rounded-full mix-blend-multiply filter blur-3xl opacity-40"></div>

      <div className="max-w-4xl w-full bg-white/10 backdrop-blur-md rounded-2xl shadow-2xl overflow-hidden border border-white/20 flex flex-col md:flex-row items-center">
        
        {/* Section Illustration Canette Pepsi */}
        <div className="w-full md:w-1/2 p-8 flex flex-col items-center justify-center bg-gradient-to-b from-blue-600/30 to-blue-900/40 border-b md:border-b-0 md:border-r border-white/10">
          <div className="relative w-40 h-72 my-4 transform hover:scale-105 transition-transform duration-300">
            {/* Haut de la canette */}
            <div className="w-36 h-6 bg-gradient-to-r from-gray-300 via-gray-100 to-gray-400 rounded-t-full mx-auto shadow-inner border-b border-gray-400"></div>
            
            {/* Corps de la canette */}
            <div className="w-40 h-64 bg-gradient-to-r from-blue-800 via-blue-600 to-blue-900 rounded-2xl shadow-2xl relative overflow-hidden flex flex-col items-center justify-between py-6 border-x border-gray-400/20">
              
              {/* Logo Pepsi Globe */}
              <div className="w-20 h-20 rounded-full bg-white p-1 shadow-lg transform -rotate-12 overflow-hidden relative my-auto">
                <div className="w-full h-full rounded-full relative overflow-hidden bg-white">
                  <div className="absolute top-0 left-0 w-full h-[45%] bg-red-600"></div>
                  <div className="absolute top-[35%] left-[-10%] w-[120%] h-[30%] bg-white -rotate-12 rounded-full"></div>
                  <div className="absolute bottom-0 left-0 w-full h-[45%] bg-blue-700"></div>
                </div>
              </div>

              <span className="text-white font-extrabold tracking-widest text-lg uppercase drop-shadow-md">
                PEPSI
              </span>
            </div>
          </div>
          <h3 className="text-white text-xl font-bold mt-2">Dépôt Pepsi</h3>
          <p className="text-blue-200 text-xs text-center mt-1">Gestion & Logistique</p>
        </div>

        {/* Formulaire de connexion */}
        <div className="w-full md:w-1/2 p-8 bg-white/90 backdrop-blur-lg">
          <div className="text-center mb-6">
            <h2 className="text-2xl font-bold text-gray-800">Connexion Agent Dépôt</h2>
            <p className="text-xs text-gray-500 mt-1">
              Veuillez vous connecter pour accéder à votre espace
            </p>
          </div>

          {error && (
            <div className="mb-4 bg-red-50 border border-red-200 text-red-600 px-4 py-2.5 rounded-lg text-xs text-center font-medium">
              {error}
            </div>
          )}

          <form onSubmit={handleLogin} className="space-y-4">
            <div>
              <label className="block text-xs font-semibold text-gray-700 mb-1 uppercase tracking-wider">
                Adresse Email
              </label>
              <div className="relative">
                <input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="agent@depot.com"
                  className="w-full px-4 py-2.5 pl-10 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-600 focus:border-transparent focus:outline-none text-sm bg-gray-50/50"
                />
                <svg className="w-5 h-5 text-gray-400 absolute left-3 top-2.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
                </svg>
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-gray-700 mb-1 uppercase tracking-wider">
                Mot de passe
              </label>
              <div className="relative">
                <input
                  type="password"
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full px-4 py-2.5 pl-10 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-600 focus:border-transparent focus:outline-none text-sm bg-gray-50/50"
                />
                <svg className="w-5 h-5 text-gray-400 absolute left-3 top-2.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
                </svg>
              </div>
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full bg-blue-600 hover:bg-blue-700 active:bg-blue-800 text-white font-bold py-3 rounded-lg shadow-md hover:shadow-lg transition-all duration-200 text-sm disabled:opacity-50 mt-2"
            >
              {loading ? 'Connexion en cours...' : 'Se connecter'}
            </button>
          </form>
        </div>

      </div>
    </div>
  );
}