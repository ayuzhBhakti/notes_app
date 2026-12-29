// Tests for ghar_tracker_receiver.gs, run against a fake spreadsheet:
//   node --test supabase/reports/ghar_tracker_receiver.test.mjs
// Ported from Reelo's (Video Editor-login/supabase/reports/reelo_tracker_receiver.test.mjs), plus
// the Raw Data GA columns and setupTabs.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const SOURCE = readFileSync(new URL('./ghar_tracker_receiver.gs', import.meta.url), 'utf8');
const SPREADSHEET_ID = '1awa7Lw2M82scxC88h6Q6geXFE4nxLb6VMS0EdIKHzNA';
const BE_HEADERS = [
  'Date', 'Sign ups', 'Trials (of sign ups)', 'S1 (D30)', 'Trials (of sign ups) %', 'S1 (D30) %',
  'Overall Spends', 'Trial CAC', 'Trial CAC (with GST)', 'Subscription CAC', 'Subscription CAC (with GST)',
  'Revenue', 'CPS', 'S1 (D30) Amount',
];
const RAW_HEADERS = [
  'Date', 'Meta Spend', 'Google Spend', 'Overall Spend', 'Meta Trials', 'Google Trials', 'Meta Subs',
  'Google Subs', 'Meta CAC', 'Google CAC', 'Meta Subs CAC', 'Google Subs CAC', 'Meta T2S', 'Google T2S',
];
const G2_FORMULA = '=ARRAYFORMULA(spend)';
const OTHER_TABS = [
  'CA_Daily_Marketing_Tracker', 'BE_data_CA_Daily', 'Raw Data CA',
  'CW_Daily_Marketing_Tracker', 'BE_data_CW_Daily', 'Raw Data CW',
  'RL_Daily_Marketing_Tracker', 'BE_data_RL_Daily', 'Raw Data RL',
];

/** "B2" or "B2:C10" as [row, col, rows, cols]. */
function parseA1(a1) {
  const cell = (s) => {
    const m = /^([A-Z]+)(\d+)$/.exec(s);
    let col = 0;
    for (const ch of m[1]) col = col * 26 + (ch.charCodeAt(0) - 64);
    return [Number(m[2]), col];
  };
  const [from, to = from] = a1.split(':');
  const [r1, c1] = cell(from);
  const [r2, c2] = cell(to);
  return [r1, c1, r2 - r1 + 1, c2 - c1 + 1];
}

/** A tab as a sparse grid of 1-based [row][col] cells, recording every write and every other call. */
function fakeSheet(name) {
  const cells = new Map();
  const writes = [];
  const calls = [];
  const key = (r, c) => `${r},${c}`;
  const get = (r, c) => (cells.has(key(r, c)) ? cells.get(key(r, c)) : '');
  const sheet = {
    name, cells, writes, calls, maxRows: 1000,
    put(r, c, v) { cells.set(key(r, c), v); },
    getName: () => name,
    getMaxRows() { return this.maxRows; },
    insertRowsAfter(after, n) { this.maxRows += n; calls.push(['insertRowsAfter', after, n]); },
    getLastRow() {
      let last = 0;
      for (const [k, v] of cells) if (v !== '') last = Math.max(last, Number(k.split(',')[0]));
      return last;
    },
    getRange(row, col = 1, rows = 1, cols = 1) {
      if (typeof row === 'string') [row, col, rows, cols] = parseA1(row);
      const block = () => Array.from({ length: rows }, (_, i) => Array.from({ length: cols }, (_, j) => get(row + i, col + j)));
      const range = {
        a1: [row, col, rows, cols],
        getValues: block,
        getDisplayValues: () => block().map((r) => r.map((v) => (v === '' ? '' : String(v)))),
        setValues(values) {
          assert.equal(values.length, rows, 'setValues height matches the range');
          values.forEach((r, i) => {
            assert.equal(r.length, cols, 'setValues width matches the range');
            r.forEach((v, j) => cells.set(key(row + i, col + j), v));
          });
          writes.push({ row, col, rows, cols });
          return range;
        },
        setFormula(f) { cells.set(key(row, col), f); writes.push({ row, col, rows: 1, cols: 1 }); return range; },
      };
      return range;
    },
  };
  // Every other range method (formatting) is recorded and chains on the same proxy.
  const plainGetRange = sheet.getRange.bind(sheet);
  sheet.getRange = (...args) => {
    const r = plainGetRange(...args);
    const p = new Proxy(r, {
      get(target, prop) {
        if (['getValues', 'getDisplayValues', 'setValues', 'setFormula', 'a1'].includes(prop)) {
          const v = target[prop];
          return typeof v === 'function' ? (...a) => { const out = v(...a); return out === target ? p : out; } : v;
        }
        return (...a) => { calls.push([prop, target.a1, ...a]); return p; };
      },
    });
    return p;
  };
  for (const m of ['setRowHeight', 'setColumnWidth', 'setFrozenRows', 'setFrozenColumns', 'setConditionalFormatRules']) {
    sheet[m] = (...a) => { calls.push([m, ...a]); };
  }
  return sheet;
}

function load({ secret = 'right-secret', lockFree = true, withGaTabs = true } = {}) {
  const tabs = {};
  for (const n of OTHER_TABS) tabs[n] = fakeSheet(n);
  BE_HEADERS.forEach((h, i) => tabs.BE_data_RL_Daily.put(1, i + 1, h));
  RAW_HEADERS.forEach((h, i) => tabs['Raw Data CA'].put(1, i + 1, h));
  const order = [...OTHER_TABS];
  if (withGaTabs) {
    tabs.GA_Daily_Marketing_Tracker = fakeSheet('GA_Daily_Marketing_Tracker');
    tabs.BE_data_GA_Daily = fakeSheet('BE_data_GA_Daily');
    tabs['Raw Data GA'] = fakeSheet('Raw Data GA');
    BE_HEADERS.forEach((h, i) => tabs.BE_data_GA_Daily.put(1, i + 1, h));
    RAW_HEADERS.forEach((h, i) => tabs['Raw Data GA'].put(1, i + 1, h));
    tabs.BE_data_GA_Daily.put(2, 7, G2_FORMULA);
    ['2026-12-15', '2026-12-16', '2026-12-17'].forEach((d, i) => tabs['Raw Data GA'].put(i + 2, 1, d));
    tabs['Raw Data GA'].put(3, 2, 1500);   // spend typed by hand on 16 Dec
    order.push('GA_Daily_Marketing_Tracker', 'BE_data_GA_Daily', 'Raw Data GA');
  }
  const opened = [];
  const inserted = [];
  const ruleBuilder = () => {
    const b = {
      calls: [],
      setGradientMinpoint(c) { b.calls.push(['min', c]); return b; },
      setGradientMidpointWithValue(c, t, v) { b.calls.push(['mid', c, t, v]); return b; },
      setGradientMaxpoint(c) { b.calls.push(['max', c]); return b; },
      setRanges(r) { b.calls.push(['ranges', r.map((x) => x.a1)]); return b; },
      build() { return b.calls; },
    };
    return b;
  };
  const context = {
    SpreadsheetApp: {
      InterpolationType: { PERCENTILE: 'PERCENTILE' },
      newConditionalFormatRule: ruleBuilder,
      openById(id) {
        assert.equal(id, SPREADSHEET_ID);
        return {
          getSheetByName: (n) => { opened.push(n); return tabs[n] || null; },
          getSheets: () => order.map((n) => tabs[n]),
          insertSheet(n, index) {
            assert.equal(index, order.length, 'new tabs go after the last tab');
            tabs[n] = fakeSheet(n);
            order.push(n);
            inserted.push(n);
            return tabs[n];
          },
        };
      },
    },
    PropertiesService: { getScriptProperties: () => ({ getProperty: (k) => (k === 'TRACKER_SECRET' ? secret : null) }) },
    LockService: { getScriptLock: () => ({ tryLock: () => lockFree, releaseLock() {} }) },
    ContentService: {
      MimeType: { JSON: 'json' },
      createTextOutput: (text) => ({ text, setMimeType() { return this; } }),
    },
    Logger: { log() {} },
  };
  vm.createContext(context);
  vm.runInContext(SOURCE, context);
  const post = (body) => JSON.parse(context.doPost({ postData: { contents: JSON.stringify(body) } }).text);
  return { post, tabs, opened, inserted, order, context };
}

const row = (date, signups, tos, trials, s1, amount, [mt, gt, ms, gs] = [0, 0, 0, 0]) => ({
  report_date: date, signups, trials_of_signups: tos, trials_total: trials, s1_d30: s1, s1_amount: amount,
  meta_trials: mt, google_trials: gt, meta_subs: ms, google_subs: gs,
});

const beRows = (sheet) => {
  const out = [];
  for (let r = 2; ; r++) {
    const date = sheet.getRange(r, 1).getValues()[0][0];
    if (date === '') return out;
    out.push([...sheet.getRange(r, 1, 1, 6).getValues()[0], sheet.getRange(r, 14).getValues()[0][0]]);
  }
};
const rawRows = (sheet) => {
  const out = [];
  for (let r = 2; ; r++) {
    const date = sheet.getRange(r, 1).getValues()[0][0];
    if (date === '') return out;
    out.push(sheet.getRange(r, 1, 1, 8).getValues()[0]);
  }
};

test('writes BE rows oldest first with percentages and the amount in N', () => {
  const { post, tabs } = load();
  const reply = post({ secret: 'right-secret', rows: [
    row('2026-12-19', 3560, 154, 154, 16, 7984),
    row('2026-12-15', 19, 1, 1, 0, 0),
    row('2026-12-16', 776, 26, 26, 2, 798),
  ] });
  assert.deepEqual(reply, { ok: true, updated: 0, appended: 3, raw_dates_added: 1, from: '2026-12-15', to: '2026-12-19' });
  assert.deepEqual(beRows(tabs.BE_data_GA_Daily), [
    ['2026-12-15', 19, 1, 0, 1 / 19, 0, 0],
    ['2026-12-16', 776, 26, 2, 26 / 776, 2 / 26, 798],
    ['2026-12-19', 3560, 154, 16, 154 / 3560, 16 / 154, 7984],
  ]);
});

test('percentages are blank, not 0, with nothing to divide by', () => {
  const { post, tabs } = load();
  post({ secret: 'right-secret', rows: [row('2026-12-15', 0, 0, 0, 0, 0)] });
  assert.deepEqual(beRows(tabs.BE_data_GA_Daily), [['2026-12-15', 0, 0, 0, '', '', 0]]);
});

test('upserts by date: updates changed days, adds new ones, keeps the rest', () => {
  const { post, tabs } = load();
  post({ secret: 'right-secret', rows: [row('2026-12-16', 10, 1, 1, 0, 0), row('2026-12-17', 20, 2, 2, 0, 0)] });
  const reply = post({ secret: 'right-secret', rows: [
    row('2026-12-17', 20, 2, 2, 1, 499),  // its debit came in
    row('2026-12-18', 30, 3, 3, 0, 0),    // new day
    row('2026-12-15', 5, 0, 0, 0, 0),     // older day, lands first
  ] });
  assert.equal(reply.updated, 1);
  assert.equal(reply.appended, 2);
  assert.deepEqual(beRows(tabs.BE_data_GA_Daily).map((r) => [r[0], r[3], r[6]]), [
    ['2026-12-15', 0, 0], ['2026-12-16', 0, 0], ['2026-12-17', 1, 499], ['2026-12-18', 0, 0],
  ]);
});

test('writes Meta / Google trials and subs into E:H of Raw Data GA and keeps the typed spend', () => {
  const { post, tabs } = load();
  post({ secret: 'right-secret', rows: [
    row('2026-12-16', 776, 26, 26, 2, 798, [24, 1, 2, 0]),
    row('2026-12-18', 2950, 129, 132, 14, 6986, [120, 4, 13, 1]),  // no row yet: added after 17 Dec
  ] });
  assert.deepEqual(rawRows(tabs['Raw Data GA']), [
    ['2026-12-15', '', '', '', '', '', '', ''],
    ['2026-12-16', 1500, '', '', 24, 1, 2, 0],
    ['2026-12-17', '', '', '', '', '', '', ''],
    ['2026-12-18', '', '', '', 120, 4, 13, 1],
  ]);
  for (const w of tabs['Raw Data GA'].writes) {
    const lastCol = w.col + w.cols - 1;
    assert.ok((w.col === 1 && w.cols === 1) || (w.col === 5 && lastCol === 8), `wrote columns ${w.col}..${lastCol}`);
  }
});

test('never writes G:M of BE, the tracker tab, or any other app tab', () => {
  const { post, tabs, opened } = load();
  post({ secret: 'right-secret', rows: [row('2026-12-15', 10, 1, 1, 1, 499), row('2026-12-16', 1, 0, 0, 0, 0)] });
  for (const w of tabs.BE_data_GA_Daily.writes) {
    const lastCol = w.col + w.cols - 1;
    assert.ok(lastCol <= 6 || (w.col === 14 && w.cols === 1), `wrote columns ${w.col}..${lastCol}`);
  }
  assert.equal(tabs.BE_data_GA_Daily.getRange(2, 7).getValues()[0][0], G2_FORMULA);
  for (const n of [...OTHER_TABS, 'GA_Daily_Marketing_Tracker']) assert.equal(tabs[n].writes.length, 0, n);
  assert.deepEqual([...new Set(opened)], ['BE_data_GA_Daily', 'Raw Data GA']);
});

test('refuses a wrong or missing secret without touching the sheet', () => {
  const wrong = load();
  assert.deepEqual(wrong.post({ secret: 'nope', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] }), { ok: false, error: 'bad secret' });
  assert.deepEqual(wrong.post({ rows: [row('2026-12-15', 1, 0, 0, 0, 0)] }), { ok: false, error: 'bad secret' });
  assert.equal(wrong.tabs.BE_data_GA_Daily.writes.length, 0);

  const unset = load({ secret: null });
  assert.equal(unset.post({ secret: '', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] }).error, 'TRACKER_SECRET is not set on the script');
  assert.equal(unset.tabs.BE_data_GA_Daily.writes.length, 0);
});

test('refuses bad rows and writes nothing', () => {
  const cases = [
    [{ rows: [] }, 'no rows'],
    [{ rows: [row('2026-12-1', 1, 0, 0, 0, 0)] }, 'row 0: bad report_date'],
    [{ rows: [row('2026-12-15', -1, 0, 0, 0, 0)] }, 'row 0: bad signups'],
    [{ rows: [row('2026-12-15', 1.5, 0, 0, 0, 0)] }, 'row 0: bad signups'],
    [{ rows: [{ ...row('2026-12-15', 1, 0, 0, 0, 0), s1_d30: undefined }] }, 'row 0: bad s1_d30'],
    [{ rows: [{ ...row('2026-12-15', 1, 0, 0, 0, 0), google_subs: null }] }, 'row 0: bad google_subs'],
    [{ rows: [row('2026-12-15', 1, 0, 0, 0, 0, [-2, 0, 0, 0])] }, 'row 0: bad meta_trials'],
    [{ rows: [row('2026-12-15', 1, 0, 0, 0, 'x')] }, 'row 0: bad s1_amount'],
    [{ rows: [row('2026-12-15', 1, 0, 0, 0, 0), row('2026-12-15', 2, 0, 0, 0, 0)] }, 'row 1: 2026-12-15 sent twice'],
  ];
  for (const [body, error] of cases) {
    const { post, tabs } = load();
    assert.deepEqual(post({ secret: 'right-secret', ...body }), { ok: false, error });
    assert.equal(tabs.BE_data_GA_Daily.writes.length + tabs['Raw Data GA'].writes.length, 0, error);
  }
});

test('refuses to write when a header was renamed, on either tab', () => {
  const be = load();
  be.tabs.BE_data_GA_Daily.put(1, 4, 'Subs');
  let reply = be.post({ secret: 'right-secret', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] });
  assert.equal(reply.ok, false);
  assert.match(reply.error, /column 4 is headed "Subs"/);

  const raw = load();
  raw.tabs['Raw Data GA'].put(1, 7, 'Subs');
  reply = raw.post({ secret: 'right-secret', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] });
  assert.equal(reply.ok, false);
  assert.match(reply.error, /Raw Data GA column 7 is headed "Subs"/);
  assert.equal(raw.tabs.BE_data_GA_Daily.writes.length + raw.tabs['Raw Data GA'].writes.length, 0);
});

test('answers busy when another delivery holds the lock', () => {
  const { post, tabs } = load({ lockFree: false });
  assert.deepEqual(post({ secret: 'right-secret', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] }), { ok: false, error: 'busy' });
  assert.equal(tabs.BE_data_GA_Daily.writes.length, 0);
});

test('a body that is not JSON is refused', () => {
  const { context } = load();
  const reply = JSON.parse(context.doPost({ postData: { contents: '{not json' } }).text);
  assert.deepEqual(reply, { ok: false, error: 'body is not JSON' });
});

test('says to run setupTabs when the GA tabs do not exist yet', () => {
  const { post } = load({ withGaTabs: false });
  const reply = post({ secret: 'right-secret', rows: [row('2026-12-15', 1, 0, 0, 0, 0)] });
  assert.equal(reply.ok, false);
  assert.match(reply.error, /no tab named BE_data_GA_Daily: run setupTabs first/);
});

test('setupTabs adds the three GA tabs after the last tab, with headers, formulas and dates', () => {
  const { context, tabs, inserted } = load({ withGaTabs: false });
  context.setupTabs();
  assert.deepEqual(inserted, ['GA_Daily_Marketing_Tracker', 'BE_data_GA_Daily', 'Raw Data GA']);
  for (const n of OTHER_TABS) assert.equal(tabs[n].writes.length + tabs[n].calls.length, 0, `${n} untouched`);

  const tracker = tabs.GA_Daily_Marketing_Tracker;
  assert.equal(tracker.getRange('A2').getValues()[0][0],
    '=IFERROR(SORT(FILTER(BE_data_GA_Daily!A2:L1000,BE_data_GA_Daily!A2:A1000<>""),1,FALSE),"")');
  assert.equal(tracker.getRange('N1').getValues()[0][0], 'ROAS');

  const be = tabs.BE_data_GA_Daily;
  assert.deepEqual(be.getRange(1, 1, 1, 14).getValues()[0], BE_HEADERS);
  assert.match(be.getRange('G2').getValues()[0][0], /'Raw Data GA'!D2:D1000/);
  assert.equal(be.getRange('L2').getValues()[0][0], '=ARRAYFORMULA(IF(D2:D1000="","",0.82*N2:N1000))');

  const raw = tabs['Raw Data GA'];
  assert.deepEqual(raw.getRange(1, 1, 1, 14).getValues()[0], RAW_HEADERS);
  const dates = rawRows(raw).map((r) => r[0]);
  assert.equal(dates.length, 17);
  assert.equal(dates[0], '2026-12-15');
  assert.equal(dates[16], '2026-12-31');

  // Frozen panes and colour scales as on the RL / CA tabs.
  assert.ok(raw.calls.some((c) => c[0] === 'setFrozenColumns' && c[1] === 1));
  const rules = be.calls.find((c) => c[0] === 'setConditionalFormatRules')[1];
  assert.equal(rules.length, 3);
  assert.deepEqual(rules[0][0], ['min', '#57bb8a']);
  assert.deepEqual(rules[0][1], ['mid', '#ffffff', 'PERCENTILE', '50']);

  // The new tabs then accept a delivery.
  const reply = JSON.parse(context.doPost({ postData: { contents: JSON.stringify({ secret: 'right-secret',
    rows: [row('2026-12-15', 19, 1, 1, 0, 0, [1, 0, 0, 0])] }) } }).text);
  assert.equal(reply.ok, true);
  assert.equal(reply.raw_dates_added, 0);
});

test('setupTabs creates all three tabs before writing any formula', () => {
  const { context, tabs, inserted } = load({ withGaTabs: false });
  const events = [];
  const realInsert = context.SpreadsheetApp.openById;
  context.SpreadsheetApp.openById = (id) => {
    const ss = realInsert(id);
    return {
      ...ss,
      insertSheet(n, index) {
        events.push(`insert ${n}`);
        const sheet = ss.insertSheet(n, index);
        const realGetRange = sheet.getRange;
        sheet.getRange = (...a) => {
          const r = realGetRange(...a);
          return new Proxy(r, {
            get(t, p) {
              if (p === 'setFormula') return (f) => { events.push(`formula ${n}`); return t.setFormula(f); };
              return t[p];
            },
          });
        };
        return sheet;
      },
    };
  };
  context.setupTabs();
  assert.deepEqual(inserted, ['GA_Daily_Marketing_Tracker', 'BE_data_GA_Daily', 'Raw Data GA']);
  const firstFormula = events.findIndex((e) => e.startsWith('formula'));
  assert.deepEqual(events.slice(0, 3), ['insert GA_Daily_Marketing_Tracker', 'insert BE_data_GA_Daily', 'insert Raw Data GA']);
  assert.equal(firstFormula, 3);
  assert.ok(tabs['Raw Data GA']);
});

test('relinkFormulas re-enters only the formula cells of the GA tabs', () => {
  const { context, tabs } = load({ withGaTabs: false });
  context.setupTabs();
  const be = tabs.BE_data_GA_Daily;
  be.put(2, 1, '2026-12-15');
  be.put(2, 14, 798);
  tabs['Raw Data GA'].put(2, 2, 1500);
  const before = Object.fromEntries(Object.keys(tabs).map((n) => [n, tabs[n].writes.length]));
  context.relinkFormulas();
  for (const n of Object.keys(tabs)) {
    const added = tabs[n].writes.slice(before[n]);
    if (!n.startsWith('GA_') && !n.endsWith('_GA_Daily') && n !== 'Raw Data GA') {
      assert.equal(added.length, 0, `${n} untouched`);
      continue;
    }
    for (const w of added) assert.ok(w.rows === 1 && w.cols === 1, `${n}: one cell at a time`);
  }
  assert.equal(tabs.GA_Daily_Marketing_Tracker.getRange('A2').getValues()[0][0],
    '=IFERROR(SORT(FILTER(BE_data_GA_Daily!A2:L1000,BE_data_GA_Daily!A2:A1000<>""),1,FALSE),"")');
  assert.match(be.getRange('G2').getValues()[0][0], /'Raw Data GA'!D2:D1000/);
  assert.equal(be.getRange('A2').getValues()[0][0], '2026-12-15');
  assert.equal(be.getRange('N2').getValues()[0][0], 798);
  assert.equal(tabs['Raw Data GA'].getRange('B2').getValues()[0][0], 1500);
});

test('relinkFormulas refuses when a GA tab is missing', () => {
  const { context } = load({ withGaTabs: false });
  assert.throws(() => context.relinkFormulas(), /no tab named GA_Daily_Marketing_Tracker: run setupTabs first/);
});

test('setupTabs refuses, changing nothing, when any GA tab already exists', () => {
  const { context, tabs, inserted } = load({ withGaTabs: false });
  tabs['Raw Data GA'] = fakeSheet('Raw Data GA');
  assert.throws(() => context.setupTabs(), /Raw Data GA already exists; nothing was changed/);
  assert.deepEqual(inserted, []);
});
