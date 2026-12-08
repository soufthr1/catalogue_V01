import React, { useState, useEffect } from 'react';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { 
  doc, 
  getDoc, 
  collection, 
  onSnapshot, 
  setDoc, 
  serverTimestamp 
} from 'firebase/firestore';

import { db, auth } from '../firebase'; // Vérifiez le chemin vers votre config Firebase

export default function AgentDepotDashboard() {
  const [user, setUser] = useState(null);
  const [distributorCode, setDistributorCode] = useState(null);
  const [products, setProducts] = useState([]);
  const [outOfStockMap, setOutOfStockMap] = useState({});
  const [searchTerm, setSearchTerm] = useState('');
  const [filterMode, setFilterMode] = useState('ALL'); // 'ALL', 'OUT_OF_STOCK', 'AVAILABLE'

  // 1. Récupération de l'agent connecté et de son code distributeur (ex: 9511)
  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (currentUser) => {
      if (currentUser) {
        setUser(currentUser);
        // Récupère le distributorCode depuis users/{uid}
        const userDoc = await getDoc(doc(db, 'users', currentUser.uid));
        if (userDoc.exists()) {
          setDistributorCode(userDoc.data().distributorCode);
        }
      } else {
        setUser(null);
        setDistributorCode(null);
      }
    });
    return () => unsubscribe();
  }, []);

  // 2. Écoute en temps réel des ruptures du dépôt (subcollection outOfStockItems)
  useEffect(() => {
    if (!distributorCode) return;

    const outOfStockRef = collection(db, 'distributors', distributorCode, 'outOfStockItems');
    const unsubscribe = onSnapshot(outOfStockRef, (snapshot) => {
      const map = {};
      snapshot.docs.forEach((docSnap) => {
        map[docSnap.id] = docSnap.data().isOutOfStock;
      });
      setOutOfStockMap(map);
    });

    return () => unsubscribe();
  }, [distributorCode]);

  // 3. Charger le catalogue général produits (Collection globale 'products')
  useEffect(() => {
    const productsRef = collection(db, 'products');
    const unsubscribe = onSnapshot(productsRef, (snapshot) => {
      const list = snapshot.docs.map(docSnap => ({ id: docSnap.id, ...docSnap.data() }));
      setProducts(list);
    });
    return () => unsubscribe();
  }, []);

  // 4. Inverser l'état de rupture d'un produit (Switch On/Off)
  const toggleOutOfStock = async (productId, currentStatus) => {
    if (!distributorCode || !user) return;

    const itemRef = doc(db, 'distributors', distributorCode, 'outOfStockItems', productId);

    await setDoc(itemRef, {
      productId: productId,
      isOutOfStock: !currentStatus,
      updatedBy: user.email,
      updatedAt: serverTimestamp()
    }, { merge: true });
  };

  /*5. Fonction TEMPORAIRE pour peupler le catalogue général 'products'
  const seedProducts = async () => {
    try {
      await setDoc(doc(db, "products", "6091"), { name: "PEPSI 33 CL PET PACK 12 MAD 3", category: "AERATED WATER - SWEET" });
      await setDoc(doc(db, "products", "8657"), { name: "M.POMME LC 1L PET x8", category: "AERATED WATER - SWEET" });
      await setDoc(doc(db, "products", "8658"), { name: "M.CITRON LC 1L PETx8", category: "AERATED WATER - SWEET" });
      await setDoc(doc(db, "products", "8778"), { name: "M.TROPICAL PET1LX8", category: "AERATED WATER - SWEET" });
      await setDoc(doc(db, "products", "6324"), { name: "AQUAFINA 50CL", category: "AERATED WATER - SWEET" });
      alert("✅ Produits de test créés avec succès dans la collection 'products' !");
    } catch (error) {
      console.error("Erreur lors de la création :", error);
      alert("❌ Erreur : " + error.message);
    }
  };*/
  // Fonction pour peupler/mettre à jour les produits avec toutes les informations
/*const seedProducts = async () => {
  try {
    const productsList = [
      {
        id: "6091",
        name: "PEPSI 33 CL PET PACK 12 MAD 3",
        brand: "Pepsi",
        category: "AERATED WATER - SWEET",
        subCategory: "PEPSI COLA",
        description: "PEPSI",
        volume: "33 CL",
        flavor: "Original",
        mrp: 42,
        mrp_unit: 3.2,
        seller_price: 38.4,
        imageUrl: "https://firebasestorage.googleapis.com/v0/b/votre-app.appspot.com/o/pepsi.jpg?alt=media"
      },
      {
        id: "6092",
        name: "PEPSI 1.5L PET",
        brand: "Pepsi",
        category: "AERATED WATER - SWEET",
        subCategory: "PEPSI COLA",
        description: "Bouteille Pepsi 1.5L",
        volume: "1.5L",
        flavor: "Original",
        mrp: 11,
        mrp_unit: 11,
        seller_price: 10,
        imageUrl: "https://firebasestorage.googleapis.com/v0/b/votre-app.appspot.com/o/pepsi15.jpg?alt=media"
      }
    ];

    for (const p of productsList) {
      await setDoc(doc(db, "products", p.id), p, { merge: true });
    }

    alert("✅ Produits enrichis mis à jour dans Firebase avec succès !");
  } catch (error) {
    console.error("Erreur lors de la mise à jour :", error);
    alert("❌ Erreur : " + error.message);
  }
};*/

  // Filtrage local pour la recherche et les onglets
  const filteredProducts = products.filter((p) => {
    const isOutOfStock = !!outOfStockMap[p.id];
    const matchesSearch = (p.name || '').toLowerCase().includes(searchTerm.toLowerCase()) || 
                          (p.id || '').toLowerCase().includes(searchTerm.toLowerCase());

    if (!matchesSearch) return false;
    if (filterMode === 'OUT_OF_STOCK') return isOutOfStock;
    if (filterMode === 'AVAILABLE') return !isOutOfStock;
    return true;
  });

  const totalOutOfStock = Object.values(outOfStockMap).filter(Boolean).length;

  return (
    <div className="min-h-screen bg-gray-100 p-6">
      {/* En-tête */}
      <header className="bg-white rounded-lg shadow-sm p-4 mb-6 flex justify-between items-center">
        <div>
          <h1 className="text-xl font-bold text-gray-800">Gestion des Ruptures de Stock</h1>
          <p className="text-sm text-gray-500">
            Dépôt Connecté : <span className="font-semibold text-blue-600">{distributorCode || 'Chargement...'}</span> | Agent : {user?.email}
          </p>
        </div>
        <button 
          onClick={() => signOut(auth)}
          className="bg-red-50 hover:bg-red-100 text-red-600 px-4 py-2 rounded-lg text-sm font-medium transition-colors"
        >
          Déconnexion
        </button>
      </header>

      {/* Bouton Temporaire pour injecter les produits dans Firebase 
      <div className="mb-4 text-right">
        <button 
          onClick={seedProducts}
          className="bg-purple-600 hover:bg-purple-700 text-white font-bold py-2 px-4 rounded-lg text-sm shadow transition-colors"
        >
          ⚡ Créer les produits de test dans Firebase
        </button>
      </div>*/}
      

      {/* Cartes de statistiques rapides */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
        <div className="bg-white p-4 rounded-lg shadow-sm border-l-4 border-blue-500">
          <p className="text-xs text-gray-500 uppercase font-semibold">Total Articles Catalogue</p>
          <p className="text-2xl font-bold text-gray-800">{products.length}</p>
        </div>
        <div className="bg-white p-4 rounded-lg shadow-sm border-l-4 border-red-500">
          <p className="text-xs text-gray-500 uppercase font-semibold">Articles en Rupture</p>
          <p className="text-2xl font-bold text-red-600">{totalOutOfStock}</p>
        </div>
        <div className="bg-white p-4 rounded-lg shadow-sm border-l-4 border-green-500">
          <p className="text-xs text-gray-500 uppercase font-semibold">Articles Disponibles</p>
          <p className="text-2xl font-bold text-green-600">{products.length - totalOutOfStock}</p>
        </div>
      </div>

      {/* Barre de contrôle : Recherche et Filtres */}
      <div className="bg-white p-4 rounded-lg shadow-sm mb-6 flex flex-col md:flex-row gap-4 justify-between">
        <input 
          type="text"
          placeholder="Rechercher par nom ou code article..."
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
          className="border rounded-lg px-4 py-2 w-full md:w-1/2 focus:outline-none focus:ring-2 focus:ring-blue-500"
        />
        <div className="flex gap-2">
          <button 
            onClick={() => setFilterMode('ALL')}
            className={`px-4 py-2 rounded-lg text-sm font-medium ${filterMode === 'ALL' ? 'bg-blue-600 text-white' : 'bg-gray-100 text-gray-700'}`}
          >
            Tous ({products.length})
          </button>
          <button 
            onClick={() => setFilterMode('OUT_OF_STOCK')}
            className={`px-4 py-2 rounded-lg text-sm font-medium ${filterMode === 'OUT_OF_STOCK' ? 'bg-red-600 text-white' : 'bg-gray-100 text-gray-700'}`}
          >
            En Rupture ({totalOutOfStock})
          </button>
          <button 
            onClick={() => setFilterMode('AVAILABLE')}
            className={`px-4 py-2 rounded-lg text-sm font-medium ${filterMode === 'AVAILABLE' ? 'bg-green-600 text-white' : 'bg-gray-100 text-gray-700'}`}
          >
            Disponibles ({products.length - totalOutOfStock})
          </button>
        </div>
      </div>

      {/* Tableau des produits */}
      <div className="bg-white rounded-lg shadow-sm overflow-hidden">
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-gray-50 border-b text-xs uppercase font-semibold text-gray-600">
              <th className="p-4">Code Article</th>
              <th className="p-4">Désignation Produit</th>
              <th className="p-4">Catégorie</th>
              <th className="p-4">État Stock Dépôt</th>
              <th className="p-4 text-center">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-100 text-sm">
            {filteredProducts.map((p) => {
              const isOutOfStock = !!outOfStockMap[p.id];
              return (
                <tr key={p.id} className={isOutOfStock ? 'bg-red-50/50' : 'hover:bg-gray-50'}>
                  <td className="p-4 font-mono font-medium text-gray-700">{p.id}</td>
                  <td className="p-4 font-semibold text-gray-800">{p.name}</td>
                  <td className="p-4 text-gray-500">{p.category || 'Général'}</td>
                  <td className="p-4">
                    {isOutOfStock ? (
                      <span className="bg-red-100 text-red-700 px-3 py-1 rounded-full text-xs font-bold">
                        EN RUPTURE
                      </span>
                    ) : (
                      <span className="bg-green-100 text-green-700 px-3 py-1 rounded-full text-xs font-bold">
                        DISPONIBLE
                      </span>
                    )}
                  </td>
                  <td className="p-4 text-center">
                    <button
                      onClick={() => toggleOutOfStock(p.id, isOutOfStock)}
                      className={`px-4 py-2 rounded-lg text-xs font-bold transition-colors ${
                        isOutOfStock 
                          ? 'bg-green-600 hover:bg-green-700 text-white' 
                          : 'bg-red-600 hover:bg-red-700 text-white'
                      }`}
                    >
                      {isOutOfStock ? 'REMETTRE EN STOCK' : 'MARQUER EN RUPTURE'}
                    </button>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </div>
  );
}