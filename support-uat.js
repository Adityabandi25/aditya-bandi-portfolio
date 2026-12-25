'use strict';

const briefing = [
  'Log chat intake', 'Route sensitive requests', 'Cite approved content',
  'Escalate missing content', 'Record explicit resolution', 'Honor agent requests',
  'Transfer minimal context', 'Deduplicate a retry', 'Show a pending reference',
  'Record an incorrect answer', 'Include abandonment in the denominator',
  'Deny report viewers case access', 'Escalate conflicting sources',
  'Escalate unresolved answers', 'Recover queued handoff'
];
function runUat(createSupport) {
  const cases = [
    (m,s) => {m.send(s,'export');return s.events.filter(e=>e.type==='received' && e.session===s.id && Date.parse(e.time)).length===1;},
    (m,s) => m.send(s,'change account owner').state==='escalated' && !s.answer && !s.eligible,
    (m,s) => {const r=m.send(s,'export');return r.article==='KB-17' && r.text==='Reports > Export > CSV';},
    (m,s) => {m.setMode('no source');return m.send(s,'export').state==='escalated' && !s.answer;},
    (m,s) => {m.send(s,'export');m.resolve(s);m.resolve(s);return s.events.filter(e=>e.type==='confirmation').length===1 && !m.tickets.size;},
    (m,s) => {m.send(s,'export');return m.send(s,'agent please').state==='escalated' && !s.answer;},
    (m,s) => {m.send(s,'export failed, demo@example.test');m.help(s);const t=[...m.tickets.values()][0];return t.topic==='report export' && t.session===s.id && t.reason==='unresolved' && !JSON.stringify(t).includes('demo@example.test');},
    (m,s) => {m.setMode('lost acknowledgement');const p=m.send(s,'agent');const id=[...m.tickets.values()][0].id;return p.state==='pending' && m.retry(s).reference===id && m.tickets.size===1;},
    (m,s) => {m.setMode('outage');const p=m.send(s,'agent');return p.state==='pending' && p.reference.startsWith('H-') && p.alternate && !m.tickets.size;},
    m => {const v=m.review({text:'Settings > Save',article:'KB-17',version:1});return v.verdict==='incorrect' && v.version===1;},
    (m,s) => {for(let i=0;i<10;i++){const a=i===0?s:m.start();if(i<4){m.send(a,'export');m.resolve(a);}else if(i<8)m.send(a,'agent');else a.state='abandoned';}return m.report().eligible===10 && m.report().rate===0.4;},
    (m,s) => {m.send(s,'agent');const key='H-'+s.id;return m.detail('Agent',key).ticket && JSON.stringify(m.detail('Report Viewer',key))==='{"status":403}';},
    (m,s) => {m.setMode('conflicting sources');return m.send(s,'export').state==='escalated' && !s.answer && s.reason==='conflicting guidance';},
    (m,s) => {m.send(s,'export');m.help(s);return s.reason==='unresolved' && m.tickets.size===1 && !s.events.some(e=>e.type==='confirmation');},
    (m,s) => {m.setMode('outage');m.send(s,'agent');m.setMode('normal');const r=m.retry(s);m.retry(s);return r.reference.startsWith('T-') && s.state==='escalated' && m.tickets.size===1;}
  ];
  return cases.map((test,index)=>{
    const mock=createSupport();
    let passed=false;
    try { passed=Boolean(test(mock,mock.start())); } catch (error) { console.error(error); }
    return {id:'UAT-'+String(index+1).padStart(2,'0'), title:briefing[index], passed};
  });
}
if(typeof module!=='undefined'){
  const results=runUat(require('./mock'));
  for(const r of results) console.log(r.id+' '+(r.passed?'PASS':'FAIL')+' '+r.title);
  process.exitCode=results.every(r=>r.passed)?0:1;
}
