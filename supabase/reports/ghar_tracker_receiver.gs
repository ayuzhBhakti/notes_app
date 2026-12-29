/**
 * The receiving end of Ghar AI's daily push into the "CashAlert: Daily Marketing Tracker"
 * spreadsheet (docs/MARKETING_TRACKER.md). Ported from Reelo's receiver
 * (Video Editor-login/supabase/reports/reelo_tracker_receiver.gs), plus the Meta / Google columns
 * that CashAlert's raw-data receiver writes. The other half is
 * supabase/migrations/20261221120000_marketing_tracker.sql, which POSTs once a morning at 09:10 IST
 *
 *   { "secret": "...", "rows": [ { "report_date": "2026-12-19", "signups": 3560,
 *       "trials_of_signups": 154, "trials_total": 154, "s1_d30": 16, "s1_amount": 7984,
 *       "meta_trials": 140, "google_trials": 3, "meta_subs": 15, "google_subs": 0 }, ... ] }
 *
 * for the last 35 days, because a row keeps changing until its 30-day window closes. Each day is
 * an upsert on its date.
 *
 * It writes ONLY:
 *   BE_data_GA_Daily  A:F and N   (G:M and O are formulas: spend, CAC, revenue = 0.82 x N, CPL)
 *   Raw Data GA       A (a missing date only) and E:H (Meta / Google trials and subs)
 *                     Spend in B:C is typed by hand and never written; D and I:N are formulas.
 * The spreadsheet also holds CashAlert's, Clean Wire's and Reelo's tabs; this script never opens
 * them. `setupTabs` creates the three GA tabs once and refuses to touch a tab that already exists.
 *
 * ---------------------------------------------------------------- setup
 *
 * 1. Open https://script.new: a NEW standalone project. Never paste this into the tracker's own
 *    Extensions > Apps Script project (CashAlert's sync lives there, and two files in one project
 *    share every function name), nor into Clean Wire's or Reelo's receiver project.
 * 2. Paste this in, name the project "Ghar AI tracker receiver", save.
 * 3. Project Settings > Script Properties: add TRACKER_SECRET with a new long random value (not
 *    another app's).
 * 4. Run `setupTabs` once. Google asks for permission to see and edit your spreadsheets; allow it.
 *    It adds GA_Daily_Marketing_Tracker, BE_data_GA_Daily and Raw Data GA after the last tab.
 * 5. Run `setup`. The log must say every header was found and the secret is set.
 * 6. Deploy > New deployment > Web app. Execute as: Me. Who has access: Anyone.
 *    "Anyone" lets the database post at all; the secret is what stops anyone else. Never remove it.
 * 7. Put the /exec URL in app_config.marketing_tracker_url and the secret in
 *    app_config.marketing_tracker_secret in Supabase, then send the history once:
 *      select public.push_marketing_tracker(date '2026-12-15', (now() at time zone 'Asia/Kolkata')::date - 1);
 *
 * Re-deploying after an edit needs Deploy > Manage deployments > edit > New version; a plain save
 * does not change what the /exec URL serves.
 *
 * ---------------------------------------------------------------- checking a run
 *
 * The sheet is the reliable record. pg_net keeps the reply in net._http_response: a 200 carrying
 * {"ok":true,...} is a success; {"ok":false,"error":...} names the problem. A 404 with a Google HTML
 * page usually means the write already happened: look at the sheet. Re-posting is always safe.
 */

// "CashAlert: Daily Marketing Tracker".
var SPREADSHEET_ID = '1awa7Lw2M82scxC88h6Q6geXFE4nxLb6VMS0EdIKHzNA';

var TRACKER_SHEET = 'GA_Daily_Marketing_Tracker';
var BE_SHEET = 'BE_data_GA_Daily';
var RAW_SHEET = 'Raw Data GA';
// The only tabs doPost may write. openTab_ refuses any other name.
var WRITABLE = [BE_SHEET, RAW_SHEET];

// BE_data_GA_Daily A:F, in order. The script refuses to write if row 1 differs.
var BE_HEADERS = [
  'Date',
  'Sign ups',
  'Trials (of sign ups)',
  'S1 (D30)',
  'Trials (of sign ups) %',
  'S1 (D30) %'
];
// Column N: what the S1 subscribers' first debits paid. Revenue (L) is 0.82 x this.
var AMOUNT_COLUMN = 14;
var AMOUNT_HEADER = 'S1 (D30) Amount';

// Raw Data GA: A is the date, E:H the four counted columns.
var RAW_COUNT_COLUMN = 5;
var RAW_COUNT_HEADERS = ['Meta Trials', 'Google Trials', 'Meta Subs', 'Google Subs'];
var RAW_COUNT_FIELDS = ['meta_trials', 'google_trials', 'meta_subs', 'google_subs'];

var COUNT_FIELDS = ['signups', 'trials_of_signups', 'trials_total', 's1_d30'].concat(RAW_COUNT_FIELDS);
var DATE_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

function doPost(e) {
  var body;
  try {
    body = JSON.parse((e && e.postData && e.postData.contents) || '{}');
  } catch (err) {
    return reply_({ ok: false, error: 'body is not JSON' });
  }

  var secret = String(PropertiesService.getScriptProperties().getProperty('TRACKER_SECRET') || '').trim();
  var checked = validateBody_(body, secret);
  if (!checked.ok) return reply_(checked);

  // Two deliveries at once must not interleave their read and write.
  var lock = LockService.getScriptLock();
  if (!lock.tryLock(30000)) return reply_({ ok: false, error: 'busy' });
  try {
    return reply_(writeRows_(checked.rows));
  } catch (err) {
    return reply_({ ok: false, error: String(err) });
  } finally {
    lock.releaseLock();
  }
}

/** Every reply is JSON, so a refused post shows a readable reason in net._http_response. */
function reply_(payload) {
  return ContentService.createTextOutput(JSON.stringify(payload)).setMimeType(ContentService.MimeType.JSON);
}

/**
 * Checks the secret and every row before anything is written. Returns { ok: true, rows } with each
 * row normalised and sorted oldest first, or { ok: false, error }. Pure: no sheet access.
 */
function validateBody_(body, expectedSecret) {
  if (!expectedSecret) return { ok: false, error: 'TRACKER_SECRET is not set on the script' };
  if (!body || String(body.secret == null ? '' : body.secret).trim() !== expectedSecret) {
    return { ok: false, error: 'bad secret' };
  }
  if (!Array.isArray(body.rows) || body.rows.length === 0) return { ok: false, error: 'no rows' };

  var rows = [];
  var seen = {};
  for (var i = 0; i < body.rows.length; i++) {
    var r = body.rows[i] || {};
    var date = String(r.report_date == null ? '' : r.report_date).trim();
    if (!DATE_PATTERN.test(date)) return { ok: false, error: 'row ' + i + ': bad report_date' };
    if (seen[date]) return { ok: false, error: 'row ' + i + ': ' + date + ' sent twice' };
    seen[date] = true;

    var row = { date: date };
    for (var f = 0; f < COUNT_FIELDS.length; f++) {
      var raw = r[COUNT_FIELDS[f]];
      var n = Number(raw);
      if (raw === null || raw === undefined || raw === '' || !isFinite(n) || n < 0 || Math.floor(n) !== n) {
        return { ok: false, error: 'row ' + i + ': bad ' + COUNT_FIELDS[f] };
      }
      row[COUNT_FIELDS[f]] = n;
    }
    var amount = Number(r.s1_amount);
    if (r.s1_amount === null || r.s1_amount === undefined || r.s1_amount === '' || !isFinite(amount) || amount < 0) {
      return { ok: false, error: 'row ' + i + ': bad s1_amount' };
    }
    row.s1_amount = amount;
    rows.push(row);
  }
  rows.sort(function (a, b) { return a.date < b.date ? -1 : a.date > b.date ? 1 : 0; });
  return { ok: true, rows: rows };
}

/** One payload row as the A:F cells and the N cell. Percentages are blank, not 0, with nothing to divide by. */
function toCells_(row) {
  return {
    date: row.date,
    cells: [
      row.date,
      row.signups,
      row.trials_of_signups,
      row.s1_d30,
      row.signups > 0 ? row.trials_of_signups / row.signups : '',
      row.trials_total > 0 ? row.s1_d30 / row.trials_total : ''
    ],
    amount: row.s1_amount
  };
}

/**
 * Upserts `incoming` (validated rows) into `existing` ({ date, cells, amount } read from the sheet)
 * and returns every day, oldest first, with counts of what changed. Pure: no sheet access.
 */
function mergeRows_(existing, incoming) {
  var byDate = {};
  existing.forEach(function (row) { byDate[row.date] = row; });

  var updated = 0;
  var appended = 0;
  incoming.forEach(function (row) {
    if (Object.prototype.hasOwnProperty.call(byDate, row.date)) updated++;
    else appended++;
    byDate[row.date] = toCells_(row);
  });

  var all = Object.keys(byDate).sort().map(function (date) { return byDate[date]; });
  return { rows: all, updated: updated, appended: appended };
}

function writeRows_(incoming) {
  var ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  var be = openTab_(ss, BE_SHEET);
  var rawSheet = openTab_(ss, RAW_SHEET);
  checkBeHeaders_(be);
  checkRawHeaders_(rawSheet);

  var merged = mergeRows_(readExisting_(be), incoming);
  var n = merged.rows.length;
  // Dates go in as ISO strings, which Sheets reads as dates and the column shows as yyyy-mm-dd.
  // The rows are rewritten in date order instead of sorting the tab, so G:M stay where they are.
  be.getRange(2, 1, n, BE_HEADERS.length).setValues(merged.rows.map(function (r) { return r.cells; }));
  be.getRange(2, AMOUNT_COLUMN, n, 1).setValues(merged.rows.map(function (r) { return [r.amount]; }));

  var rawAdded = writeRaw_(rawSheet, incoming);

  return {
    ok: true,
    updated: merged.updated,
    appended: merged.appended,
    raw_dates_added: rawAdded,
    from: incoming[0].date,
    to: incoming[incoming.length - 1].date
  };
}

/** The rows already on BE_data_GA_Daily: filled from row 2 with no gaps, so the first empty date ends them. */
function readExisting_(sheet) {
  var last = sheet.getLastRow();
  if (last < 2) return [];
  var height = last - 1;
  var shown = sheet.getRange(2, 1, height, BE_HEADERS.length).getDisplayValues();
  var values = sheet.getRange(2, 1, height, BE_HEADERS.length).getValues();
  var amounts = sheet.getRange(2, AMOUNT_COLUMN, height, 1).getValues();

  var rows = [];
  for (var i = 0; i < height; i++) {
    var date = String(shown[i][0]).trim();
    if (date === '') break;
    if (!DATE_PATTERN.test(date)) throw new Error('row ' + (i + 2) + ' has date "' + date + '", expected yyyy-mm-dd');
    var cells = values[i].slice();
    cells[0] = date;
    rows.push({ date: date, cells: cells, amount: amounts[i][0] });
  }
  return rows;
}

/**
 * Writes E:H of Raw Data GA on each incoming date's row. A date with no row yet is added after the
 * last dated row; B:C (spend, typed by hand) are never written. Returns how many dates were added.
 */
function writeRaw_(sheet, incoming) {
  var last = sheet.getLastRow();
  var shown = last >= 2 ? sheet.getRange(2, 1, last - 1, 1).getDisplayValues() : [];
  var rowOf = {};
  var lastDated = 1;
  for (var i = 0; i < shown.length; i++) {
    var date = String(shown[i][0]).trim();
    if (date === '') continue;
    if (!DATE_PATTERN.test(date)) throw new Error(RAW_SHEET + ' row ' + (i + 2) + ' has date "' + date + '", expected yyyy-mm-dd');
    rowOf[date] = i + 2;
    lastDated = i + 2;
  }

  var added = 0;
  incoming.forEach(function (row) {
    var r = rowOf[row.date];
    if (!r) {
      lastDated++;
      r = lastDated;
      sheet.getRange(r, 1, 1, 1).setValues([[row.date]]);
      rowOf[row.date] = r;
      added++;
    }
    sheet.getRange(r, RAW_COUNT_COLUMN, 1, RAW_COUNT_FIELDS.length)
      .setValues([RAW_COUNT_FIELDS.map(function (f) { return row[f]; })]);
  });
  return added;
}

function openTab_(ss, name) {
  if (WRITABLE.indexOf(name) < 0) throw new Error('this script writes only ' + WRITABLE.join(' and '));
  var sheet = ss.getSheetByName(name);
  if (!sheet) throw new Error('no tab named ' + name + ': run setupTabs first');
  return sheet;
}

function checkBeHeaders_(sheet) {
  var row = sheet.getRange(1, 1, 1, AMOUNT_COLUMN).getDisplayValues()[0];
  BE_HEADERS.forEach(function (h, i) {
    if (String(row[i]).trim() !== h) {
      throw new Error(BE_SHEET + ' column ' + (i + 1) + ' is headed "' + row[i] + '", expected "' + h + '"');
    }
  });
  if (String(row[AMOUNT_COLUMN - 1]).trim() !== AMOUNT_HEADER) {
    throw new Error(BE_SHEET + ' column N is headed "' + row[AMOUNT_COLUMN - 1] + '", expected "' + AMOUNT_HEADER + '"');
  }
}

function checkRawHeaders_(sheet) {
  var row = sheet.getRange(1, 1, 1, RAW_COUNT_COLUMN + RAW_COUNT_HEADERS.length - 1).getDisplayValues()[0];
  if (String(row[0]).trim() !== 'Date') throw new Error(RAW_SHEET + ' column A is headed "' + row[0] + '", expected "Date"');
  RAW_COUNT_HEADERS.forEach(function (h, i) {
    var got = String(row[RAW_COUNT_COLUMN - 1 + i]).trim();
    if (got !== h) throw new Error(RAW_SHEET + ' column ' + (RAW_COUNT_COLUMN + i) + ' is headed "' + got + '", expected "' + h + '"');
  });
}

/** Run once from the editor before deploying: grants permissions and checks the tabs and the secret. */
function setup() {
  var ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  checkBeHeaders_(openTab_(ss, BE_SHEET));
  checkRawHeaders_(openTab_(ss, RAW_SHEET));
  if (!ss.getSheetByName(TRACKER_SHEET)) throw new Error('no tab named ' + TRACKER_SHEET + ': run setupTabs first');
  Logger.log('Every header on ' + BE_SHEET + ' and ' + RAW_SHEET + ' was found.');
  Logger.log(
    PropertiesService.getScriptProperties().getProperty('TRACKER_SECRET')
      ? 'TRACKER_SECRET is set.'
      : 'TRACKER_SECRET is NOT set: add it under Project Settings > Script Properties.'
  );
}

// ---------------------------------------------------------------- building the tabs (once)
//
// The layout copies Reelo's tabs (RL_Daily_Marketing_Tracker, BE_data_RL_Daily) column for column,
// and CashAlert's Raw Data CA for the raw tab (it has the Meta / Google subs columns). Formats,
// colour scales, widths, header height and frozen panes are the same as theirs.

var YELLOW = '#ffff00';
var GREEN = '#00ff00';
var CYAN = '#00ffff';
var RUPEE = '[$₹]#,##0';
var LAST_ROW = 1000;
var RAW_FIRST_DATE = '2026-12-15';
var RAW_LAST_DATE = '2026-12-31';

var TAB_SPECS = [
  {
    name: TRACKER_SHEET,
    headers: ['Date', 'Sign ups', 'Trials (of sign ups)', 'S1 (D30)', 'Trials (of sign ups) %', 'S1 (D30) %',
      'Overall Spends', 'Trial CAC', 'Trial CAC (with GST)', 'Subscription CAC', 'Subscription CAC (with GST)',
      'Revenue', 'CPL', 'ROAS'],
    unfilled: ['M', 'N'],
    formulas: {
      A2: '=IFERROR(SORT(FILTER(BE_data_GA_Daily!A2:L1000,BE_data_GA_Daily!A2:A1000<>""),1,FALSE),"")',
      M2: '=ARRAYFORMULA(IF((A2:A1000="")+(G2:G1000=""),"",IFERROR(G2:G1000/B2:B1000,"")))',
      N2: '=ARRAYFORMULA(IF(A2:A1000="","",IFERROR((L2:L1000/G2:G1000)*100,"")))',
      O1: '=ARRAYFORMULA(IF(ROW(A:A)=1,"Overall Spends (with GST)",IF(A:A="","",IF(G:G="","",IFERROR(ROUND(G:G*1.18,0),"")))))'
    },
    formats: { A: 'yyyy-mm-dd', B: '0', C: '0', D: '0', E: '0.0%', F: '0.0%', G: RUPEE, H: RUPEE, I: RUPEE,
      J: RUPEE, K: RUPEE, L: RUPEE, M: '0.0', N: '0.0', O: RUPEE },
    widths: { A: 16, B: 12.1, C: 14.1, D: 10, E: 17.4, F: 14.4, G: 14, H: 11, I: 13, J: 14, K: 16, L: 13, M: 8.7, N: 8.7, O: 13.6 },
    frozenRows: 1, frozenColumns: 0,
    scales: [['H', 'green-red'], ['I', 'green-red'], ['E', 'white-green'], ['F', 'red-green']]
  },
  {
    name: BE_SHEET,
    headers: BE_HEADERS.concat(['Overall Spends', 'Trial CAC', 'Trial CAC (with GST)', 'Subscription CAC',
      'Subscription CAC (with GST)', 'Revenue', 'CPS', AMOUNT_HEADER]),
    unfilled: [],
    formulas: {
      G2: "=ARRAYFORMULA(IF(A2:A1000=\"\", \"\", IFERROR(VLOOKUP(TO_TEXT(A2:A1000), {TO_TEXT('Raw Data GA'!A2:A1000), 'Raw Data GA'!D2:D1000}, 2, FALSE), \"\")))",
      H2: '=ARRAYFORMULA(IF((G2:G1000="")+(C2:C1000=0),"",G2:G1000/C2:C1000))',
      I2: '=ARRAYFORMULA(IF(H2:H1000="","",H2:H1000*1.18))',
      J2: '=ARRAYFORMULA(IF((G2:G1000="")+(D2:D1000=0),"",G2:G1000/D2:D1000))',
      K2: '=ARRAYFORMULA(IF(J2:J1000="","",J2:J1000*1.18))',
      L2: '=ARRAYFORMULA(IF(D2:D1000="","",0.82*N2:N1000))',
      M2: '=ARRAYFORMULA(IF((G2:G1000="")+(B2:B1000=0),"",G2:G1000/B2:B1000))',
      O1: '=ARRAYFORMULA(IF(ROW(A:A)=1,"Overall Spends (with GST)",IF(A:A="","",IF(G:G="","",IFERROR(ROUND(G:G*1.18,0),"")))))'
    },
    formats: { A: 'yyyy-mm-dd', B: '0', C: '0', D: '0', E: '0.0%', F: '0.0%', G: RUPEE, H: RUPEE, I: RUPEE,
      J: RUPEE, K: RUPEE, L: RUPEE, M: '0', N: RUPEE, O: RUPEE },
    widths: { A: 12, B: 11, C: 13, D: 10, E: 13, F: 10.6, G: 8.7, H: 10.6, I: 20.3, J: 20.1, K: 23, L: 13, M: 12.3, N: 14.4, O: 15.9 },
    frozenRows: 1, frozenColumns: 0,
    scales: [['H:I', 'green-red'], ['J:K', 'green-red'], ['E', 'white-green']]
  },
  {
    name: RAW_SHEET,
    headers: ['Date', 'Meta Spend', 'Google Spend', 'Overall Spend'].concat(RAW_COUNT_HEADERS,
      ['Meta CAC', 'Google CAC', 'Meta Subs CAC', 'Google Subs CAC', 'Meta T2S', 'Google T2S']),
    headerColours: { E: GREEN, F: GREEN, I: CYAN, J: CYAN, M: CYAN, N: CYAN },
    unfilled: [],
    formulas: {
      D2: '=ARRAYFORMULA(IF((A2:A1000="")+((B2:B1000="")*(C2:C1000="")),"",B2:B1000+C2:C1000))',
      I2: '=ARRAYFORMULA(IF((B2:B1000="")+(E2:E1000=0),"",B2:B1000/E2:E1000))',
      J2: '=ARRAYFORMULA(IF((C2:C1000="")+(F2:F1000=0),"",C2:C1000/F2:F1000))',
      K2: '=ARRAYFORMULA(IF((B2:B1000="")+(G2:G1000=0),"",B2:B1000/G2:G1000))',
      L2: '=ARRAYFORMULA(IF((C2:C1000="")+(H2:H1000=0),"",C2:C1000/H2:H1000))',
      M2: '=ARRAYFORMULA(IF((A2:A1000="")+(E2:E1000=0),"",G2:G1000/E2:E1000))',
      N2: '=ARRAYFORMULA(IF((A2:A1000="")+(F2:F1000=0),"",H2:H1000/F2:F1000))'
    },
    formats: { A: 'yyyy-mm-dd', B: '#,##0', C: '#,##0', D: '#,##0', E: '#,##0', F: '#,##0', G: '#,##0', H: '#,##0',
      I: RUPEE, J: RUPEE, K: RUPEE, L: RUPEE, M: '0.00%', N: '0.00%' },
    widths: { A: 13.7, B: 13, C: 13, D: 13, E: 12.6, F: 14.4, G: 11.6, H: 14, I: 11, J: 13.4, K: 16.7, L: 19.1, M: 12.3, N: 12.7 },
    frozenRows: 1, frozenColumns: 1,
    scales: []
  }
];

// The colour scales on the RL tabs: [min, mid at the 50th percentile (or none), max].
var SCALES = {
  'green-red': ['#57bb8a', '#ffffff', '#e67c73'],
  'red-green': ['#e67c73', '#b7e1cd', '#57bb8a'],
  'white-green': ['#ffffff', null, '#57bb8a']
};

/**
 * Run once from the editor: adds the three GA tabs after the last tab. Never changes an existing tab.
 * All three tabs are created before any formula is written: a formula that names a tab which does
 * not exist yet stays broken in Sheets even after the tab appears (2026-12-21).
 */
function setupTabs() {
  var ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  TAB_SPECS.forEach(function (spec) {
    if (ss.getSheetByName(spec.name)) throw new Error('a tab named ' + spec.name + ' already exists; nothing was changed');
  });
  var sheets = TAB_SPECS.map(function (spec) { return ss.insertSheet(spec.name, ss.getSheets().length); });
  TAB_SPECS.forEach(function (spec, i) { buildTab_(sheets[i], spec); });
  Logger.log('Added ' + TAB_SPECS.map(function (s) { return s.name; }).join(', ') + '.');
}

/**
 * Run from the editor to re-enter every formula of the three GA tabs, and nothing else: no value,
 * format or other tab is touched. For tabs made by the first setupTabs, whose formulas were written
 * before the tabs they name existed and so did not resolve.
 */
function relinkFormulas() {
  var ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  var sheets = TAB_SPECS.map(function (spec) {
    var sheet = ss.getSheetByName(spec.name);
    if (!sheet) throw new Error('no tab named ' + spec.name + ': run setupTabs first');
    return sheet;
  });
  TAB_SPECS.forEach(function (spec, i) {
    Object.keys(spec.formulas).forEach(function (cell) {
      var range = sheets[i].getRange(cell);
      range.setFormula('');
      range.setFormula(spec.formulas[cell]);
    });
  });
  Logger.log('Re-entered the formulas of ' + TAB_SPECS.map(function (s) { return s.name; }).join(', ') + '.');
}

function buildTab_(sheet, spec) {
  var width = spec.headers.length + (spec.formulas.O1 ? 1 : 0);
  if (sheet.getMaxRows() < LAST_ROW) sheet.insertRowsAfter(sheet.getMaxRows(), LAST_ROW - sheet.getMaxRows());

  sheet.getRange(1, 1, 1, spec.headers.length).setValues([spec.headers]);
  sheet.getRange(1, 1, 1, width)
    .setFontFamily('Arial').setFontSize(10).setFontWeight('bold').setWrap(true)
    .setHorizontalAlignment('center').setVerticalAlignment('middle').setBackground(YELLOW);
  spec.unfilled.forEach(function (col) { sheet.getRange(col + '1').setBackground(null); });
  Object.keys(spec.headerColours || {}).forEach(function (col) {
    sheet.getRange(col + '1').setBackground(spec.headerColours[col]);
  });
  sheet.setRowHeight(1, 42);
  sheet.getRange(2, 1, LAST_ROW - 1, width).setHorizontalAlignment('center').setVerticalAlignment('middle');

  Object.keys(spec.formats).forEach(function (col) {
    sheet.getRange(col + '2:' + col + LAST_ROW).setNumberFormat(spec.formats[col]);
  });
  Object.keys(spec.widths).forEach(function (col) {
    sheet.setColumnWidth(columnNumber_(col), Math.round(spec.widths[col] * 7 + 5));
  });
  Object.keys(spec.formulas).forEach(function (cell) {
    sheet.getRange(cell).setFormula(spec.formulas[cell]);
  });
  if (spec.name === RAW_SHEET) {
    var dates = isoDates_(RAW_FIRST_DATE, RAW_LAST_DATE).map(function (d) { return [d]; });
    sheet.getRange(2, 1, dates.length, 1).setValues(dates);
  }
  sheet.setFrozenRows(spec.frozenRows);
  sheet.setFrozenColumns(spec.frozenColumns);
  sheet.setConditionalFormatRules(spec.scales.map(function (s) { return scaleRule_(sheet, s[0], SCALES[s[1]]); }));
}

function scaleRule_(sheet, cols, colours) {
  var parts = cols.split(':');
  var range = sheet.getRange(parts[0] + '2:' + (parts[1] || parts[0]) + LAST_ROW);
  var rule = SpreadsheetApp.newConditionalFormatRule().setGradientMinpoint(colours[0]);
  if (colours[1]) rule = rule.setGradientMidpointWithValue(colours[1], SpreadsheetApp.InterpolationType.PERCENTILE, '50');
  return rule.setGradientMaxpoint(colours[2]).setRanges([range]).build();
}

function columnNumber_(letters) {
  var n = 0;
  for (var i = 0; i < letters.length; i++) n = n * 26 + (letters.charCodeAt(i) - 64);
  return n;
}

/** Every date from `from` to `to`, inclusive, as yyyy-mm-dd. Pure. */
function isoDates_(from, to) {
  var out = [];
  var d = new Date(from + 'T00:00:00Z');
  var end = new Date(to + 'T00:00:00Z');
  while (d <= end) {
    out.push(d.toISOString().slice(0, 10));
    d = new Date(d.getTime() + 86400000);
  }
  return out;
}
