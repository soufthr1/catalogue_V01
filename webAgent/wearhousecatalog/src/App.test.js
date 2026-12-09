import { render, screen, waitFor } from '@testing-library/react';
import { onAuthStateChanged } from 'firebase/auth';
import { getDoc } from 'firebase/firestore';
import App from './App';

jest.mock('firebase/auth', () => ({
  onAuthStateChanged: jest.fn(),
  signOut: jest.fn(),
}));

jest.mock('firebase/firestore', () => ({
  doc: jest.fn(),
  getDoc: jest.fn(),
}));

jest.mock('./firebase', () => ({ auth: {}, db: {} }));
jest.mock('./components/login', () => () => <div>Login screen</div>);
jest.mock('./components/AgentDepotDashboard', () => () => <div>Agent dashboard</div>);
jest.mock('./components/AdminDashboard', () => () => <div>Admin dashboard</div>);
jest.mock('./components/GmsDashboard', () => () => <div>GMS dashboard</div>);

beforeEach(() => {
  jest.clearAllMocks();
});

test('shows the login screen when nobody is signed in', async () => {
  onAuthStateChanged.mockImplementation((auth, callback) => {
    callback(null);
    return jest.fn();
  });

  render(<App />);

  expect(await screen.findByText('Login screen')).toBeInTheDocument();
});

test('routes an ADMIN profile to the admin dashboard', async () => {
  onAuthStateChanged.mockImplementation((auth, callback) => {
    callback({ uid: 'admin-uid', email: 'admin@example.com' });
    return jest.fn();
  });
  getDoc.mockResolvedValue({
    exists: () => true,
    data: () => ({ role: 'ADMIN' }),
  });

  render(<App />);

  await waitFor(() => {
    expect(screen.getByText('Admin dashboard')).toBeInTheDocument();
  });
});

test('routes an AGENT_DEPOT profile to the agent dashboard', async () => {
  onAuthStateChanged.mockImplementation((auth, callback) => {
    callback({ uid: 'agent-uid', email: 'agent@example.com' });
    return jest.fn();
  });
  getDoc.mockResolvedValue({
    exists: () => true,
    data: () => ({ role: 'AGENT_DEPOT' }),
  });

  render(<App />);

  await waitFor(() => {
    expect(screen.getByText('Agent dashboard')).toBeInTheDocument();
  });
});

test('routes a GMS profile to the GMS dashboard', async () => {
  onAuthStateChanged.mockImplementation((auth, callback) => {
    callback({ uid: 'gms-uid', email: 'gms@example.com' });
    return jest.fn();
  });
  getDoc.mockResolvedValue({
    exists: () => true,
    data: () => ({ role: 'GMS' }),
  });

  render(<App />);

  await waitFor(() => {
    expect(screen.getByText('GMS dashboard')).toBeInTheDocument();
  });
});
