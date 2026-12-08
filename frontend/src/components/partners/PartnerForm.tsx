'use client';
import { useEffect, useRef, useState, type FormEvent } from 'react';

export function PartnerForm() {
  const [status, setStatus] = useState<'ready' | 'sending' | 'received'>('ready');
  const [error, setError] = useState('');
  const active = useRef<AbortController | null>(null);
  const previous = useRef({ body: '', id: '' });

  useEffect(() => () => active.current?.abort(), []);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (active.current || status === 'received') return;
    const form = event.currentTarget;
    const name = form.elements.namedItem('name') as HTMLInputElement;
    name.setCustomValidity(name.value.trim() ? '' : 'Please enter your name.');
    if (!form.reportValidity()) return;

    const data = new FormData(form);
    const field = (key: string) => String(data.get(key) ?? '').trim();
    const type = field('type');
    const body = {
      name: field('name'), email: field('email'),
      organization: field('org') || 'Not provided',
      organization_type: type === 'Robotics team' ? type : 'Other',
      referral: 'FindEZ Partners page', interests: ['Other'],
      other_interest: 'Partnership inquiry: ' + type,
      problem: field('msg') || undefined,
    };
    const serialized = JSON.stringify(body);
    if (serialized !== previous.current.body) previous.current = { body: serialized, id: crypto.randomUUID() };
    const controller = new AbortController();
    active.current = controller;
    const timeout = window.setTimeout(() => controller.abort(), 20000);
    setError('');
    setStatus('sending');
    try {
      const response = await fetch(process.env.NEXT_PUBLIC_API_BASE_URL + '/demo-requests', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ ...body, request_id: previous.current.id }), signal: controller.signal,
      });
      if (response.status === 429) throw new Error('Too many requests. Please try again later.');
      if (response.status === 422) throw new Error('Please check your contact details and try again.');
      if (!response.ok || (await response.json()).status !== 'received') throw new Error();
      setStatus('received');
    } catch (failure) {
      setError(failure instanceof Error && /^(Please check|Too many requests)/.test(failure.message)
        ? failure.message : 'We couldn’t confirm your request. Please try again.');
      setStatus('ready');
    } finally {
      window.clearTimeout(timeout);
      active.current = null;
    }
  }

  return <form id="form" onSubmit={submit}>
    <label>Name<input id="f-name" name="name" autoComplete="name" maxLength={120} required onInput={event => event.currentTarget.setCustomValidity('')} /></label>
    <label>Email<input id="f-email" type="email" name="email" autoComplete="email" maxLength={254} pattern={String.raw`[^@\s]+@[^@\s]+\.[^@\s]+`} required /></label>
    <label>Team or company<input id="f-org" name="org" autoComplete="organization" maxLength={180} /></label>
    <label>I’m with a<select id="f-type" name="type">
      {['Robotics team', 'Platform or software tool', 'Company', 'Lab or makerspace', 'Something else'].map(type => <option key={type}>{type}</option>)}
    </select></label>
    <label className="full">What do you keep track of today?<textarea id="f-msg" name="msg" maxLength={4000} placeholder="Parts, tools, materials, a spreadsheet, nothing yet..." /></label>
    <div className="fe"><button type="submit" className="x-p w" disabled={status !== 'ready'} aria-busy={status === 'sending'}>Send</button></div>
    {error && <div role="alert" className="ok show">{error}</div>}
    {status === 'received' && <div role="status" className="ok show">Thanks for reaching out. We’ve received your message and will reply by email.</div>}
  </form>;
}
