import React, { useEffect, useMemo, useState } from 'react';
import { signOut } from 'firebase/auth';
import {
  collection,
  deleteDoc,
  doc,
  onSnapshot,
  query,
  serverTimestamp,
  setDoc,
  where,
} from 'firebase/firestore';
import { deleteObject, getDownloadURL, ref, uploadBytes } from 'firebase/storage';
import { auth, db, storage } from '../firebase';

const inputClass =
  'w-full rounded-lg border border-gray-300 bg-white px-3 py-2 text-sm text-gray-800 outline-none focus:border-blue-500 focus:ring-2 focus:ring-blue-100';

function Notice({ children, error = false }) {
  if (!children) return null;
  return (
    <div
      role={error ? 'alert' : 'status'}
      className={`mb-4 rounded-lg border px-4 py-3 text-sm ${
        error
          ? 'border-red-200 bg-red-50 text-red-700'
          : 'border-green-200 bg-green-50 text-green-700'
      }`}
    >
      {children}
    </div>
  );
}

export default function GmsDashboard({ user }) {
  const [franchises, setFranchises] = useState([]);
  const [products, setProducts] = useState([]);
  const [selectedFranchiseId, setSelectedFranchiseId] = useState('');
  const [productSettings, setProductSettings] = useState({});
  const [priceDrafts, setPriceDrafts] = useState({});
  const [showForm, setShowForm] = useState(false);
  const [editingFranchise, setEditingFranchise] = useState(null);
  const [franchiseName, setFranchiseName] = useState('');
  const [franchiseImage, setFranchiseImage] = useState(null);
  const [search, setSearch] = useState('');
  const [busy, setBusy] = useState(false);
  const [busyProductId, setBusyProductId] = useState('');
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    const unsubscribeFranchises = onSnapshot(
      query(collection(db, 'franchises'), where('ownerUid', '==', user.uid)),
      (snapshot) => {
        const nextFranchises = snapshot.docs.map((item) => ({
          id: item.id,
          ...item.data(),
        }));
        setFranchises(nextFranchises);
        setSelectedFranchiseId((current) =>
          current && nextFranchises.some((item) => item.id === current)
            ? current
            : nextFranchises[0]?.id || '',
        );
      },
      (loadError) => {
        console.error('Unable to load GMS franchises:', loadError);
        setError('Impossible de charger les franchises.');
      },
    );
    const unsubscribeProducts = onSnapshot(
      collection(db, 'products'),
      (snapshot) => {
        setProducts(
          snapshot.docs.map((item) => ({ id: item.id, ...item.data() })),
        );
      },
      (loadError) => {
        console.error('Unable to load catalogue products:', loadError);
        setError('Impossible de charger le catalogue produits.');
      },
    );
    return () => {
      unsubscribeFranchises();
      unsubscribeProducts();
    };
  }, [user.uid]);

  useEffect(() => {
    if (!selectedFranchiseId) {
      setProductSettings({});
      setPriceDrafts({});
      return undefined;
    }

    return onSnapshot(
      collection(db, 'franchises', selectedFranchiseId, 'products'),
      (snapshot) => {
        const settings = {};
        const prices = {};
        snapshot.docs.forEach((item) => {
          settings[item.id] = item.data();
          prices[item.id] = String(item.data().seller_price ?? '');
        });
        setProductSettings(settings);
        setPriceDrafts((current) => ({ ...current, ...prices }));
      },
      (loadError) => {
        console.error('Unable to load franchise products:', loadError);
        setError('Impossible de charger les articles de cette franchise.');
      },
    );
  }, [selectedFranchiseId]);

  const visibleProducts = useMemo(() => {
    const normalizedSearch = search.trim().toLowerCase();
    if (!normalizedSearch) return products;
    return products.filter((product) =>
      `${product.id} ${product.name || ''} ${product.brand || ''}`
        .toLowerCase()
        .includes(normalizedSearch),
    );
  }, [products, search]);

  const startNewFranchise = () => {
    setEditingFranchise(null);
    setFranchiseName('');
    setFranchiseImage(null);
    setError('');
    setNotice('');
    setShowForm(true);
  };

  const startEditFranchise = () => {
    const franchise = franchises.find(
      (item) => item.id === selectedFranchiseId,
    );
    if (!franchise) return;
    setEditingFranchise(franchise);
    setFranchiseName(franchise.name || '');
    setFranchiseImage(null);
    setError('');
    setNotice('');
    setShowForm(true);
  };

  const saveFranchise = async (event) => {
    event.preventDefault();
    const name = franchiseName.trim();
    if (!name || name.includes('/')) {
      setError('Le nom de la franchise est obligatoire et ne peut pas contenir "/".');
      return;
    }
    if (
      franchiseImage &&
      (!franchiseImage.type.startsWith('image/') ||
        franchiseImage.size > 10 * 1024 * 1024)
    ) {
      setError('Choisissez une image valide de 10 Mo maximum.');
      return;
    }

    setBusy(true);
    setError('');
    setNotice('');
    let uploadedImageRef = null;
    try {
      const franchiseRef = editingFranchise
        ? doc(db, 'franchises', editingFranchise.id)
        : doc(collection(db, 'franchises'));
      let imageUrl = editingFranchise?.imageUrl || '';
      await setDoc(
        franchiseRef,
        {
          name,
          imageUrl,
          ownerUid: user.uid,
          updatedAt: serverTimestamp(),
          ...(!editingFranchise && { createdAt: serverTimestamp() }),
        },
        { merge: true },
      );

      if (franchiseImage) {
        const safeFileName = franchiseImage.name.replace(/[^\w.-]/g, '_');
        uploadedImageRef = ref(
          storage,
          `franchise-images/${franchiseRef.id}/${Date.now()}-${safeFileName}`,
        );
        await uploadBytes(uploadedImageRef, franchiseImage, {
          contentType: franchiseImage.type,
        });
        imageUrl = await getDownloadURL(uploadedImageRef);
      }

      if (franchiseImage) {
        await setDoc(
          franchiseRef,
          {
            imageUrl,
            updatedAt: serverTimestamp(),
          },
          { merge: true },
        );
      }
      setSelectedFranchiseId(franchiseRef.id);
      setShowForm(false);
      setNotice(editingFranchise ? 'Franchise mise à jour.' : 'Franchise ajoutée.');
    } catch (saveError) {
      if (uploadedImageRef) {
        try {
          await deleteObject(uploadedImageRef);
        } catch (cleanupError) {
          console.error('Unable to remove unused franchise image:', cleanupError);
        }
      }
      console.error('Unable to save franchise:', saveError);
      setError(saveError.message || 'Impossible d’enregistrer la franchise.');
    } finally {
      setBusy(false);
    }
  };

  const saveProduct = async (product) => {
    const settings = productSettings[product.id] || {};
    const isSelected = settings.isSelected === true;
    const priceValue = priceDrafts[product.id] ?? product.seller_price ?? '';
    const price = Number(priceValue);
    if (
      isSelected &&
      (!Number.isFinite(price) || price < 0 || priceValue === '')
    ) {
      setError('Saisissez un prix valide pour chaque article sélectionné.');
      return;
    }

    setBusyProductId(product.id);
    setError('');
    setNotice('');
    try {
      const productRef = doc(
        db,
        'franchises',
        selectedFranchiseId,
        'products',
        product.id,
      );
      if (!isSelected) {
        await deleteDoc(productRef);
      } else {
        await setDoc(
          productRef,
          {
            productId: product.id,
            isSelected: true,
            isOutOfStock: settings.isOutOfStock === true,
            seller_price: price,
            updatedAt: serverTimestamp(),
          },
          { merge: true },
        );
      }
      setNotice(
        isSelected
          ? `Article ${product.name || product.id} enregistré pour cette franchise.`
          : `Article retiré de cette franchise.`,
      );
    } catch (saveError) {
      console.error('Unable to save franchise product:', saveError);
      setError(saveError.message || 'Impossible d’enregistrer cet article.');
    } finally {
      setBusyProductId('');
    }
  };

  const selectedFranchise = franchises.find(
    (item) => item.id === selectedFranchiseId,
  );

  return (
    <div className="min-h-screen bg-gray-100">
      <header className="bg-white shadow-sm">
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-4 px-5 py-4">
          <div>
            <div className="text-xs font-bold uppercase tracking-widest text-blue-700">
              Espace GMS
            </div>
            <h1 className="text-xl font-bold text-gray-800">
              Gestion des franchises et des catalogues
            </h1>
            <p className="mt-1 text-xs text-gray-500">{user.email}</p>
          </div>
          <button
            onClick={() => signOut(auth)}
            className="rounded-lg bg-red-50 px-4 py-2 text-sm font-semibold text-red-700 hover:bg-red-100"
          >
            Déconnexion
          </button>
        </div>
      </header>

      <main className="mx-auto max-w-7xl space-y-6 px-5 py-6">
        <Notice error>{error}</Notice>
        <Notice>{notice}</Notice>
        <section className="rounded-xl border border-gray-200 bg-white p-5 shadow-sm">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 className="text-lg font-bold text-gray-800">Franchises</h2>
              <p className="mt-1 text-sm text-gray-500">
                Chaque franchise possède ses propres articles et prix. Son image est facultative.
              </p>
            </div>
            {franchises.length === 0 && !showForm && (
              <p className="mt-4 text-sm text-gray-500">
                Aucune franchise. Ajoutez une franchise pour commencer.
              </p>
            )}
            <button
              type="button"
              onClick={startNewFranchise}
              className="rounded-lg bg-blue-700 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-800"
            >
              Ajouter une franchise
            </button>
          </div>

          <div className="flex flex-wrap items-end gap-3">
            <label className="block min-w-64 flex-1 space-y-1">
              <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
                Franchise sélectionnée
              </span>
              <select
                className={inputClass}
                value={selectedFranchiseId}
                onChange={(event) => {
                  setSelectedFranchiseId(event.target.value);
                  setError('');
                  setNotice('');
                }}
              >
                <option value="">Choisir une franchise</option>
                {franchises.map((franchise) => (
                  <option key={franchise.id} value={franchise.id}>
                    {franchise.name}
                  </option>
                ))}
              </select>
            </label>
            {selectedFranchise && (
              <button
                type="button"
                onClick={startEditFranchise}
                className="rounded-lg border border-gray-300 px-4 py-2 text-sm font-semibold text-gray-700 hover:bg-gray-50"
              >
                Modifier le nom ou l’image
              </button>
            )}
          </div>

          {showForm && (
            <form
              onSubmit={saveFranchise}
              className="mt-5 rounded-lg border border-gray-200 bg-gray-50 p-4"
            >
              <h3 className="mb-4 font-bold text-gray-800">
                {editingFranchise ? 'Modifier la franchise' : 'Nouvelle franchise'}
              </h3>
              <div className="grid gap-4 sm:grid-cols-2">
                <label className="block space-y-1">
                  <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
                    Nom de la franchise
                  </span>
                  <input
                    className={inputClass}
                    value={franchiseName}
                    onChange={(event) => setFranchiseName(event.target.value)}
                    required
                    maxLength="100"
                    placeholder="MARJANAE, CARREFOUR, ATACADO, BIM, SUPECO..."
                  />
                </label>
                <label className="block space-y-1">
                  <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
                    Image de la franchise (facultative, nécessite Firebase Storage)
                  </span>
                  <input
                    className="block w-full text-sm text-gray-600"
                    type="file"
                    accept="image/*"
                    onChange={(event) =>
                      setFranchiseImage(event.target.files?.[0] || null)
                    }
                  />
                </label>
              </div>
              <div className="mt-4 flex gap-2">
                <button
                  type="submit"
                  disabled={busy}
                  className="rounded-lg bg-blue-700 px-4 py-2 text-sm font-semibold text-white disabled:opacity-60"
                >
                  {busy ? 'Enregistrement...' : 'Enregistrer la franchise'}
                </button>
                <button
                  type="button"
                  onClick={() => setShowForm(false)}
                  className="rounded-lg border border-gray-300 px-4 py-2 text-sm text-gray-700"
                >
                  Annuler
                </button>
              </div>
            </form>
          )}
          {selectedFranchise?.imageUrl && (
            <img
              src={selectedFranchise.imageUrl}
              alt={selectedFranchise.name}
              className="mt-4 h-20 w-20 rounded-lg border border-gray-200 object-contain p-1"
            />
          )}
        </section>

        {selectedFranchise && (
          <section className="overflow-hidden rounded-xl border border-gray-200 bg-white shadow-sm">
            <div className="flex flex-wrap items-center justify-between gap-3 p-5">
              <div>
                <h2 className="text-lg font-bold text-gray-800">
                  Articles — {selectedFranchise.name}
                </h2>
                <p className="mt-1 text-sm text-gray-500">
                  Cochez les articles à afficher sur le PDA, définissez leur prix
                  et indiquez les ruptures pour cette franchise uniquement.
                </p>
              </div>
              <input
                className={`${inputClass} max-w-sm`}
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Rechercher un article..."
              />
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-left text-sm">
                <thead className="bg-gray-50 text-xs uppercase text-gray-500">
                  <tr>
                    <th className="px-4 py-3">Afficher</th>
                    <th className="px-4 py-3">Article</th>
                    <th className="px-4 py-3">Prix franchise</th>
                    <th className="px-4 py-3">Stock</th>
                    <th className="px-4 py-3 text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                  {visibleProducts.map((product) => {
                    const settings = productSettings[product.id] || {};
                    const isSelected = settings.isSelected === true;
                    return (
                      <tr key={product.id}>
                        <td className="px-4 py-3">
                          <input
                            type="checkbox"
                            aria-label={`Afficher ${product.name || product.id}`}
                            checked={isSelected}
                            onChange={(event) =>
                              setProductSettings((current) => ({
                                ...current,
                                [product.id]: {
                                  ...current[product.id],
                                  isSelected: event.target.checked,
                                },
                              }))
                            }
                          />
                        </td>
                        <td className="px-4 py-3">
                          <div className="font-semibold text-gray-800">
                            {product.name || 'Sans nom'}
                          </div>
                          <div className="font-mono text-xs text-gray-500">
                            {product.id}
                          </div>
                        </td>
                        <td className="px-4 py-3">
                          <input
                            className="w-32 rounded border border-gray-300 px-2 py-1"
                            type="number"
                            min="0"
                            step="0.01"
                            aria-label={`Prix ${product.name || product.id}`}
                            value={
                              priceDrafts[product.id] ??
                              product.seller_price ??
                              ''
                            }
                            onChange={(event) =>
                              setPriceDrafts((current) => ({
                                ...current,
                                [product.id]: event.target.value,
                              }))
                            }
                            disabled={!isSelected}
                          />
                        </td>
                        <td className="px-4 py-3">
                          <label className="inline-flex items-center gap-2">
                            <input
                              type="checkbox"
                              checked={settings.isOutOfStock === true}
                              disabled={!isSelected}
                              onChange={(event) =>
                                setProductSettings((current) => ({
                                  ...current,
                                  [product.id]: {
                                    ...current[product.id],
                                    isOutOfStock: event.target.checked,
                                  },
                                }))
                              }
                            />
                            <span>
                              {settings.isOutOfStock ? 'Rupture' : 'Disponible'}
                            </span>
                          </label>
                        </td>
                        <td className="px-4 py-3 text-right">
                          <button
                            type="button"
                            onClick={() => saveProduct(product)}
                            disabled={busyProductId === product.id}
                            className="rounded-lg bg-blue-700 px-3 py-1.5 text-xs font-semibold text-white disabled:opacity-60"
                          >
                            {busyProductId === product.id
                              ? 'Enregistrement...'
                              : 'Enregistrer'}
                          </button>
                        </td>
                      </tr>
                    );
                  })}
                  {!visibleProducts.length && (
                    <tr>
                      <td className="px-4 py-8 text-center text-gray-500" colSpan="5">
                        Aucun article dans le catalogue.
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </section>
        )}
      </main>
    </div>
  );
}
