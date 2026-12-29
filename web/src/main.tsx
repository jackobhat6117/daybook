import { AiConnect } from '@tensorpass/aiconnect';
import { AiConnectProvider } from '@tensorpass/aiconnect-react';
import '@tensorpass/aiconnect-react/styles.css';
import { createRoot } from 'react-dom/client';
import { App } from './App.tsx';
import './app.css';

// Free answers stay off: calendar events are personal, and free models may train on what they receive.
const client = new AiConnect({ siteKey: import.meta.env.VITE_TENSORPASS_SITE_KEY || undefined, freeAnswers: false });

createRoot(document.getElementById('root')!).render(
  <AiConnectProvider client={client} locale="en">
    <App />
  </AiConnectProvider>,
);
