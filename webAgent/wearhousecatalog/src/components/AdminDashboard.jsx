import React, { useEffect, useState } from 'react';
import { signOut } from 'firebase/auth';
import {
  collection,
  doc,
  getDoc,
  onSnapshot,
  serverTimestamp,
  setDoc,
} from 'firebase/firestore';
import {
  deleteObject,
  getDownloadURL,
  ref,
  uploadBytes,
} from 'firebase/storage';
import { httpsCallable } from 'firebase/functions';
import { auth, db, functions, storage } from '../firebase';

const EMPTY_PRODUCT = {
  id: '',
  name: '',
  brand: '',
  category: '',
  subCategory: '',
  description: '',
  volume: '',
  flavor: '',
  mrp: '',
  mrp_unit: '',
  seller_price: '',
  imageUrl: '',
};

const EMPTY_DISTRIBUTOR = { code: '', name: '' };
const EMPTY_USER = {
  email: '',
  password: '',
  role: 'AGENT_DEPOT',
  distributorCode: '',
};

const inputClass =
  'w-full rounded-lg border border-gray-300 bg-white px-3 py-2 text-sm text-gray-800 outline-none focus:border-blue-500 focus:ring-2 focus:ring-blue-100';
const buttonClass =
  'rounded-lg bg-blue-700 px-4 py-2 text-sm font-semibold text-white transition hover:bg-blue-800 disabled:cursor-not-allowed disabled:opacity-60';

function Field({ label, value, onChange, type = 'text', ...props }) {
  return (
    <label className="block space-y-1">
      <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
        {label}
      </span>
      <input
        className={inputClass}
        type={type}
        value={value}
        onChange={(event) => onChange(event.target.value)}
        {...props}
      />
    </label>
  );
}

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

function SectionHeading({ title, description, onAdd, addLabel }) {
  return (
    <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
      <div>
        <h2 className="text-xl font-bold text-gray-800">{title}</h2>
        <p className="mt-1 text-sm text-gray-500">{description}</p>
      </div>
      {onAdd && (
        <button className={buttonClass} onClick={onAdd} type="button">
          {addLabel}
        </button>
      )}
    </div>
  );
}

function ProductsManager({ products }) {
  const [draft, setDraft] = useState(EMPTY_PRODUCT);
  const [editing, setEditing] = useState(false);
  const [showForm, setShowForm] = useState(false);
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    if (!imageFile) {
      setImagePreview('');
      return undefined;
    }

    const previewUrl = URL.createObjectURL(imageFile);
    setImagePreview(previewUrl);
    return () => URL.revokeObjectURL(previewUrl);
  }, [imageFile]);

  const resetForm = () => {
    setDraft(EMPTY_PRODUCT);
    setEditing(false);
    setImageFile(null);
    setError('');
    setShowForm(false);
  };

  const startNew = () => {
    setDraft(EMPTY_PRODUCT);
    setEditing(false);
    setImageFile(null);
    setError('');
    setNotice('');
    setShowForm(true);
  };

  const startEdit = (product) => {
    setDraft({
      ...EMPTY_PRODUCT,
      ...product,
      id: product.id,
      mrp: String(product.mrp ?? ''),
      mrp_unit: String(product.mrp_unit ?? product.mrp_un ?? ''),
      seller_price: String(product.seller_price ?? ''),
    });
    setEditing(true);
    setImageFile(null);
    setError('');
    setNotice('');
    setShowForm(true);
  };

  const updateDraft = (field, value) => {
    setDraft((current) => ({ ...current, [field]: value }));
  };

  const handleImageChange = (event) => {
    const file = event.target.files?.[0] || null;
    setError('');
    if (file && !file.type.startsWith('image/')) {
      setError('Choisissez un fichier image valide.');
      setImageFile(null);
      return;
    }
    if (file && file.size > 10 * 1024 * 1024) {
      setError('L’image ne doit pas dépasser 10 Mo.');
      setImageFile(null);
      return;
    }
    setImageFile(file);
  };

  const saveProduct = async (event) => {
    event.preventDefault();
    setError('');
    setNotice('');

    const id = draft.id.trim();
    const name = draft.name.trim();
    if (!id || !name || id.includes('/')) {
      setError('Le code article et le nom sont obligatoires; le code ne peut pas contenir "/".');
      return;
    }
    if (!editing && !imageFile && !draft.imageUrl) {
      setError('Ajoutez une image pour le nouvel article.');
      return;
    }

    const mrp = Number(draft.mrp || 0);
    const mrpUnit = Number(draft.mrp_unit || 0);
    const sellerPrice = Number(draft.seller_price || 0);
    if (![mrp, mrpUnit, sellerPrice].every((value) => Number.isFinite(value) && value >= 0)) {
      setError('Les prix doivent être des nombres positifs.');
      return;
    }

    let uploadedImageRef = null;
    setBusy(true);
    try {
      const productRef = doc(db, 'products', id);
      if (!editing && (await getDoc(productRef)).exists()) {
        throw new Error('Un article avec ce code existe déjà.');
      }

      let imageUrl = draft.imageUrl || '';
      if (imageFile) {
        const safeFileName = imageFile.name.replace(/[^\w.-]/g, '_');
        uploadedImageRef = ref(
          storage,
          `product-images/${encodeURIComponent(id)}/${Date.now()}-${safeFileName}`,
        );
        await uploadBytes(uploadedImageRef, imageFile, {
          contentType: imageFile.type,
        });
        imageUrl = await getDownloadURL(uploadedImageRef);
      }

      const productData = {
        id,
        name,
        brand: draft.brand.trim(),
        category: draft.category.trim(),
        subCategory: draft.subCategory.trim(),
        description: draft.description.trim(),
        volume: draft.volume.trim(),
        flavor: draft.flavor.trim(),
        mrp,
        mrp_unit: mrpUnit,
        mrp_un: mrpUnit,
        seller_price: sellerPrice,
        imageUrl,
        updatedAt: serverTimestamp(),
      };
      if (!editing) productData.createdAt = serverTimestamp();

      try {
        await setDoc(productRef, productData, { merge: true });
      } catch (writeError) {
        if (uploadedImageRef) {
          try {
            await deleteObject(uploadedImageRef);
          } catch (cleanupError) {
            console.error('Unable to remove unused uploaded image:', cleanupError);
          }
        }
        throw writeError;
      }

      setNotice(editing ? 'Article mis à jour.' : 'Article ajouté.');
      resetForm();
    } catch (saveError) {
      console.error('Unable to save product:', saveError);
      setError(saveError.message || 'Impossible d’enregistrer cet article.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <section>
      <SectionHeading
        title="Articles"
        description="Ajoutez des produits et modifiez leurs informations pour le catalogue SFA."
        onAdd={startNew}
        addLabel="Nouvel article"
      />
      <Notice>{notice}</Notice>
      {showForm && (
        <form
          onSubmit={saveProduct}
          className="mb-6 rounded-xl border border-gray-200 bg-white p-5 shadow-sm"
        >
          <div className="mb-4 flex items-center justify-between gap-3">
            <h3 className="font-bold text-gray-800">
              {editing ? `Modifier ${draft.id}` : 'Créer un article'}
            </h3>
            <button type="button" onClick={resetForm} className="text-sm text-gray-500 hover:text-gray-800">
              Fermer
            </button>
          </div>
          <Notice error>{error}</Notice>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <Field label="Code article" value={draft.id} onChange={(value) => updateDraft('id', value)} required disabled={editing} />
            <Field label="Nom" value={draft.name} onChange={(value) => updateDraft('name', value)} required />
            <Field label="Marque" value={draft.brand} onChange={(value) => updateDraft('brand', value)} />
            <Field label="Catégorie" value={draft.category} onChange={(value) => updateDraft('category', value)} />
            <Field label="Sous-catégorie" value={draft.subCategory} onChange={(value) => updateDraft('subCategory', value)} />
            <Field label="Contenance" value={draft.volume} onChange={(value) => updateDraft('volume', value)} />
            <Field label="Saveur" value={draft.flavor} onChange={(value) => updateDraft('flavor', value)} />
            <Field label="Prix MRP" type="number" min="0" step="0.01" value={draft.mrp} onChange={(value) => updateDraft('mrp', value)} />
            <Field label="MRP unité" type="number" min="0" step="0.01" value={draft.mrp_unit} onChange={(value) => updateDraft('mrp_unit', value)} />
            <Field label="Prix vendeur" type="number" min="0" step="0.01" value={draft.seller_price} onChange={(value) => updateDraft('seller_price', value)} />
          </div>
          <label className="mt-4 block space-y-1">
            <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
              Description
            </span>
            <textarea
              className={inputClass}
              rows="2"
              value={draft.description}
              onChange={(event) => updateDraft('description', event.target.value)}
            />
          </label>
          <div className="mt-4 flex flex-wrap items-center gap-4">
            <label className="block space-y-1">
              <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">
                Image produit (max 10 Mo)
              </span>
              <input
                type="file"
                accept="image/*"
                onChange={handleImageChange}
                className="block w-full text-sm text-gray-600 file:mr-3 file:rounded-lg file:border-0 file:bg-blue-50 file:px-3 file:py-2 file:text-sm file:font-semibold file:text-blue-700"
              />
            </label>
            {(imageFile || draft.imageUrl) && (
              <img
                src={imagePreview || draft.imageUrl}
                alt="Aperçu de l’article"
                className="h-16 w-16 rounded-lg border border-gray-200 object-contain p-1"
              />
            )}
          </div>
          <div className="mt-5 flex gap-2">
            <button className={buttonClass} type="submit" disabled={busy}>
              {busy ? 'Enregistrement...' : editing ? 'Enregistrer les modifications' : 'Ajouter l’article'}
            </button>
            <button className="rounded-lg border border-gray-300 px-4 py-2 text-sm text-gray-700" type="button" onClick={resetForm}>
              Annuler
            </button>
          </div>
        </form>
      )}

      <div className="overflow-x-auto rounded-xl border border-gray-200 bg-white shadow-sm">
        <table className="w-full min-w-[700px] text-left text-sm">
          <thead className="bg-gray-50 text-xs uppercase text-gray-500">
            <tr>
              <th className="px-4 py-3">Article</th>
              <th className="px-4 py-3">Marque / catégorie</th>
              <th className="px-4 py-3">MRP</th>
              <th className="px-4 py-3">Prix vendeur</th>
              <th className="px-4 py-3 text-right">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-100">
            {products.map((product) => (
              <tr key={product.id}>
                <td className="px-4 py-3">
                  <div className="flex items-center gap-3">
                    {product.imageUrl ? (
                      <img src={product.imageUrl} alt="" className="h-10 w-10 rounded-md object-contain" />
                    ) : (
                      <div className="h-10 w-10 rounded-md bg-gray-100" />
                    )}
                    <div>
                      <div className="font-semibold text-gray-800">{product.name || 'Sans nom'}</div>
                      <div className="font-mono text-xs text-gray-500">{product.id}</div>
                    </div>
                  </div>
                </td>
                <td className="px-4 py-3 text-gray-600">
                  {product.brand || '—'} / {product.category || '—'}
                </td>
                <td className="px-4 py-3">{product.mrp ?? '—'}</td>
                <td className="px-4 py-3">{product.seller_price ?? '—'}</td>
                <td className="px-4 py-3 text-right">
                  <button className="font-semibold text-blue-700 hover:text-blue-900" onClick={() => startEdit(product)}>
                    Modifier
                  </button>
                </td>
              </tr>
            ))}
            {!products.length && (
              <tr><td className="px-4 py-8 text-center text-gray-500" colSpan="5">Aucun article.</td></tr>
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function DistributorsManager({ distributors }) {
  const [draft, setDraft] = useState(EMPTY_DISTRIBUTOR);
  const [editing, setEditing] = useState(false);
  const [showForm, setShowForm] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const resetForm = () => {
    setDraft(EMPTY_DISTRIBUTOR);
    setEditing(false);
    setShowForm(false);
    setError('');
  };

  const startEdit = (distributor) => {
    setDraft({
      code: distributor.id,
      name: distributor.name || '',
    });
    setEditing(true);
    setShowForm(true);
    setError('');
    setNotice('');
  };

  const saveDistributor = async (event) => {
    event.preventDefault();
    const code = draft.code.trim();
    const name = draft.name.trim();
    setError('');
    setNotice('');
    if (!code || !name || code.includes('/')) {
      setError('Le code et le nom du distributeur sont obligatoires.');
      return;
    }

    setBusy(true);
    try {
      const distributorRef = doc(db, 'distributors', code);
      const existing = await getDoc(distributorRef);
      if (!editing && existing.exists()) {
        throw new Error('Ce code distributeur existe déjà.');
      }
      const data = {
        distributorCode: code,
        name,
        updatedAt: serverTimestamp(),
      };
      if (!editing) data.createdAt = serverTimestamp();
      await setDoc(distributorRef, data, { merge: true });
      setNotice(editing ? 'Distributeur mis à jour.' : 'Distributeur ajouté.');
      resetForm();
    } catch (saveError) {
      console.error('Unable to save distributor:', saveError);
      setError(saveError.message || 'Impossible d’enregistrer le distributeur.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <section>
      <SectionHeading
        title="Distributeurs"
        description="Chaque distributeur est enregistré avec son code et son nom."
        onAdd={() => {
          setDraft(EMPTY_DISTRIBUTOR);
          setEditing(false);
          setError('');
          setNotice('');
          setShowForm(true);
        }}
        addLabel="Nouveau distributeur"
      />
      <Notice>{notice}</Notice>
      {showForm && (
        <form onSubmit={saveDistributor} className="mb-6 rounded-xl border border-gray-200 bg-white p-5 shadow-sm">
          <h3 className="mb-4 font-bold text-gray-800">{editing ? 'Modifier le distributeur' : 'Créer un distributeur'}</h3>
          <Notice error>{error}</Notice>
          <div className="grid gap-4 sm:grid-cols-2">
            <Field label="Code distributeur" value={draft.code} onChange={(value) => setDraft((current) => ({ ...current, code: value }))} required disabled={editing} />
            <Field label="Nom" value={draft.name} onChange={(value) => setDraft((current) => ({ ...current, name: value }))} required />
          </div>
          <div className="mt-5 flex gap-2">
            <button className={buttonClass} type="submit" disabled={busy}>
              {busy ? 'Enregistrement...' : editing ? 'Enregistrer' : 'Ajouter'}
            </button>
            <button className="rounded-lg border border-gray-300 px-4 py-2 text-sm text-gray-700" type="button" onClick={resetForm}>
              Annuler
            </button>
          </div>
        </form>
      )}
      <div className="overflow-x-auto rounded-xl border border-gray-200 bg-white shadow-sm">
        <table className="w-full text-left text-sm">
          <thead className="bg-gray-50 text-xs uppercase text-gray-500">
            <tr><th className="px-4 py-3">Code</th><th className="px-4 py-3">Nom</th><th className="px-4 py-3 text-right">Action</th></tr>
          </thead>
          <tbody className="divide-y divide-gray-100">
            {distributors.map((distributor) => (
              <tr key={distributor.id}>
                <td className="px-4 py-3 font-mono">{distributor.id}</td>
                <td className="px-4 py-3">{distributor.name || '—'}</td>
                <td className="px-4 py-3 text-right">
                  <button className="font-semibold text-blue-700 hover:text-blue-900" onClick={() => startEdit(distributor)}>
                    Modifier
                  </button>
                </td>
              </tr>
            ))}
            {!distributors.length && (
              <tr><td className="px-4 py-8 text-center text-gray-500" colSpan="3">Aucun distributeur.</td></tr>
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function UsersManager({ users, distributors }) {
  const [draft, setDraft] = useState(EMPTY_USER);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const createUser = async (event) => {
    event.preventDefault();
    setError('');
    setNotice('');
    if (draft.role === 'AGENT_DEPOT' && !draft.distributorCode.trim()) {
      setError('Choisissez un distributeur pour cet agent.');
      return;
    }

    setBusy(true);
    try {
      const createManagedUser = httpsCallable(functions, 'createManagedUser');
      const result = await createManagedUser({
        email: draft.email.trim(),
        password: draft.password,
        role: draft.role,
        distributorCode: draft.role === 'AGENT_DEPOT' ? draft.distributorCode.trim() : '',
      });
      setNotice(`Compte créé. UID : ${result.data.uid}`);
      setDraft(EMPTY_USER);
    } catch (createError) {
      console.error('Unable to create user:', createError);
      setError(createError.message || 'Impossible de créer ce compte.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <section>
      <SectionHeading
        title="Utilisateurs"
        description="Créez un compte Firebase Authentication et son profil Firestore."
      />
      <div className="mb-6 rounded-xl border border-gray-200 bg-white p-5 shadow-sm">
        <h3 className="mb-4 font-bold text-gray-800">Créer un utilisateur</h3>
        <Notice>{notice}</Notice>
        <Notice error>{error}</Notice>
        <form onSubmit={createUser}>
          <div className="grid gap-4 sm:grid-cols-2">
            <Field label="Adresse e-mail" type="email" value={draft.email} onChange={(value) => setDraft((current) => ({ ...current, email: value }))} required />
            <Field label="Mot de passe temporaire (8 caractères minimum)" type="password" minLength="8" value={draft.password} onChange={(value) => setDraft((current) => ({ ...current, password: value }))} required />
            <label className="block space-y-1">
              <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">Rôle</span>
              <select className={inputClass} value={draft.role} onChange={(event) => setDraft((current) => ({ ...current, role: event.target.value }))}>
                <option value="AGENT_DEPOT">AGENT_DEPOT</option>
                <option value="GMS">GMS</option>
                <option value="ADMIN">ADMIN</option>
              </select>
            </label>
            {draft.role === 'AGENT_DEPOT' && (
              <label className="block space-y-1">
                <span className="text-xs font-semibold uppercase tracking-wide text-gray-600">Distributeur</span>
                <select
                  className={inputClass}
                  value={draft.distributorCode}
                  onChange={(event) => setDraft((current) => ({ ...current, distributorCode: event.target.value }))}
                  required
                >
                  <option value="">Choisir un distributeur</option>
                  {distributors.map((distributor) => (
                    <option key={distributor.id} value={distributor.id}>
                      {distributor.id} — {distributor.name || 'Sans nom'}
                    </option>
                  ))}
                </select>
              </label>
            )}
          </div>
          <button className={`${buttonClass} mt-5`} type="submit" disabled={busy}>
            {busy ? 'Création...' : 'Créer le compte'}
          </button>
        </form>
      </div>
      <div className="overflow-x-auto rounded-xl border border-gray-200 bg-white shadow-sm">
        <table className="w-full min-w-[600px] text-left text-sm">
          <thead className="bg-gray-50 text-xs uppercase text-gray-500">
            <tr><th className="px-4 py-3">E-mail</th><th className="px-4 py-3">Rôle</th><th className="px-4 py-3">Distributeur</th></tr>
          </thead>
          <tbody className="divide-y divide-gray-100">
            {users.map((account) => (
              <tr key={account.id}>
                <td className="px-4 py-3">{account.email || account.id}</td>
                <td className="px-4 py-3">{account.role || '—'}</td>
                <td className="px-4 py-3">{account.distributorCode || '—'}</td>
              </tr>
            ))}
            {!users.length && (
              <tr><td className="px-4 py-8 text-center text-gray-500" colSpan="3">Aucun profil utilisateur.</td></tr>
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}

export default function AdminDashboard({ user }) {
  const [activeTab, setActiveTab] = useState('products');
  const [products, setProducts] = useState([]);
  const [distributors, setDistributors] = useState([]);
  const [users, setUsers] = useState([]);
  const [loaded, setLoaded] = useState({ products: false, distributors: false, users: false });
  const [loadError, setLoadError] = useState('');

  useEffect(() => {
    const markLoaded = (key) => setLoaded((current) => ({ ...current, [key]: true }));
    const reportError = (error) => {
      console.error('Unable to load admin data:', error);
      setLoadError('Impossible de charger les données administratives. Vérifiez les règles Firebase.');
    };

    const unsubscribeProducts = onSnapshot(
      collection(db, 'products'),
      (snapshot) => {
        setProducts(snapshot.docs.map((item) => ({ id: item.id, ...item.data() })));
        markLoaded('products');
      },
      reportError,
    );
    const unsubscribeDistributors = onSnapshot(
      collection(db, 'distributors'),
      (snapshot) => {
        setDistributors(snapshot.docs.map((item) => ({ id: item.id, ...item.data() })));
        markLoaded('distributors');
      },
      reportError,
    );
    const unsubscribeUsers = onSnapshot(
      collection(db, 'users'),
      (snapshot) => {
        setUsers(snapshot.docs.map((item) => ({ id: item.id, ...item.data() })));
        markLoaded('users');
      },
      reportError,
    );

    return () => {
      unsubscribeProducts();
      unsubscribeDistributors();
      unsubscribeUsers();
    };
  }, []);

  const allLoaded = loaded.products && loaded.distributors && loaded.users;
  const tabs = [
    { id: 'products', label: `Articles (${products.length})` },
    { id: 'distributors', label: `Distributeurs (${distributors.length})` },
    { id: 'users', label: `Utilisateurs (${users.length})` },
  ];

  return (
    <div className="min-h-screen bg-gray-100">
      <header className="bg-white shadow-sm">
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-4 px-5 py-4">
          <div>
            <div className="text-xs font-bold uppercase tracking-widest text-blue-700">Administration</div>
            <h1 className="text-xl font-bold text-gray-800">Gestion du catalogue et des accès</h1>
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
      <main className="mx-auto max-w-7xl px-5 py-6">
        <nav className="mb-6 flex flex-wrap gap-2">
          {tabs.map((tab) => (
            <button
              key={tab.id}
              onClick={() => setActiveTab(tab.id)}
              className={`rounded-lg px-4 py-2 text-sm font-semibold ${
                activeTab === tab.id
                  ? 'bg-blue-700 text-white'
                  : 'bg-white text-gray-700 shadow-sm hover:bg-gray-50'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </nav>
        <Notice error>{loadError}</Notice>
        {!allLoaded ? (
          <div className="rounded-xl bg-white p-8 text-center text-sm text-gray-500 shadow-sm">
            Chargement des données...
          </div>
        ) : (
          <>
            {activeTab === 'products' && <ProductsManager products={products} />}
            {activeTab === 'distributors' && <DistributorsManager distributors={distributors} />}
            {activeTab === 'users' && <UsersManager users={users} distributors={distributors} />}
          </>
        )}
      </main>
    </div>
  );
}
