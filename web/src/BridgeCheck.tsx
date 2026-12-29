import { useState } from 'react';
import type { PhoneToolSource } from './phoneTools.ts';

const tomorrow = () => {
  const date = new Date();
  date.setDate(date.getDate() + 1);
  return [date.getFullYear(), String(date.getMonth() + 1).padStart(2, '0'), String(date.getDate()).padStart(2, '0')].join('-');
};

const CHECKS: { label: string; name: string; args: () => Record<string, unknown> }[] = [
  { label: 'List', name: 'list_events', args: () => ({ start_date: tomorrow(), end_date: tomorrow() }) },
  { label: 'Free', name: 'find_free_time', args: () => ({ date: tomorrow() }) },
  { label: 'Event', name: 'add_event', args: () => ({ title: 'Gym', start: `${tomorrow()}T18:00`, duration_minutes: 60 }) },
  { label: 'Remind', name: 'add_reminder', args: () => ({ title: 'Pack gym bag', due: `${tomorrow()}T08:00` }) },
];

/** Development only: calls each tool without an AI account. */
export function BridgeCheck({ tools }: { tools: PhoneToolSource }) {
  const [result, setResult] = useState('');

  const run = async (name: string, args: Record<string, unknown>) => {
    setResult(`${name}: waiting`);
    try {
      setResult(`${name}: ${await tools.callTool(name, args)}`);
    } catch (error) {
      setResult(`${name} failed: ${error instanceof Error ? error.message : String(error)}`);
    }
  };

  return (
    <div className="bridge-check">
      {CHECKS.map(({ label, name, args }) => (
        <button key={name} type="button" onClick={() => void run(name, args())}>{label}</button>
      ))}
      {result ? <output>{result}</output> : null}
    </div>
  );
}
