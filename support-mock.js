'use strict';

function createSupport(mode = 'normal') {
  const tickets = new Map();
  const sessions = [];
  const reviews = [];
  function start() {
    const session = { id: 'S-' + (sessions.length + 1), events: [], state: 'active', eligible: true };
    sessions.push(session);
    return session;
  }
  function transfer(session, reason = session.reason) {
    session.reason = reason;
    const key = 'H-' + session.id;
    session.state = 'pending';
    session.answer = null;
    if (mode !== 'outage') {
      const previous = tickets.get(key);
      tickets.set(key, previous || { id: 'T-' + session.id, session: session.id, topic: session.topic, reason });
      if (mode !== 'lost acknowledgement' || previous) {
        session.state = 'escalated';
        return { state: session.state, reference: tickets.get(key).id };
      }
    }
    return { state: session.state, reference: key, alternate: 'support@example.test' };
  }
  function send(session, message) {
    if (session.state !== 'active') return { state: session.state };
    session.events.push({ type: 'received', time: new Date().toISOString(), session: session.id });
    session.topic = /export/i.test(message) ? 'report export' : 'general support';
    if (/change.*(?:owner|account)|refund|identity/i.test(message)) {
      session.eligible = false;
      return transfer(session, 'sensitive');
    }
    if (/agent|person/i.test(message)) return transfer(session, 'requested');
    if (mode === 'conflicting sources') return transfer(session, 'conflicting guidance');
    if (mode === 'no source' || session.topic !== 'report export') return transfer(session, 'no source');
    session.answer = { text: 'Reports > Export > CSV', article: 'KB-17', version: 1 };
    session.events.push({ type: 'answer' });
    return session.answer;
  }
  function resolve(session) {
    if (session.state === 'active' && session.answer) {
      session.state = 'confirmed';
      session.events.push({ type: 'confirmation' });
    }
  }
  function review(reply) {
    const verdict = reply.text === 'Reports > Export > CSV' ? 'correct' : 'incorrect';
    reviews.push({ verdict, article: reply.article, version: reply.version });
    return reviews.at(-1);
  }
  function report() {
    const eligible = sessions.filter(session => session.eligible);
    return { eligible: eligible.length, rate: eligible.length ? eligible.filter(s => s.state === 'confirmed').length / eligible.length : null };
  }
  return { start, send, resolve, review, report, tickets,
    help: session => session.state === 'active' && session.answer ? transfer(session, 'unresolved') : null,
    retry: session => session.state === 'pending' ? transfer(session) : null,
    setMode: value => { mode = value; },
    detail: (role, key) => role === 'Agent' ? { status: 200, ticket: tickets.get(key) } : { status: 403 }
  };
}
if (typeof module !== 'undefined') module.exports = createSupport;
