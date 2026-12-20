(function () {
  const params = new URLSearchParams(window.location.search);
  let sheetId = extractSheetId(params.get('sheet') || localStorage.getItem('apt_sheet_id') || '');
  let activeTab = 'dashboard';

  // On Android, try opening the installed app first; fall back to this web page if not installed.
  if (
    sheetId &&
    !params.get('web') &&
    !sessionStorage.getItem('tried_app_' + sheetId) &&
    /Android/i.test(navigator.userAgent)
  ) {
    sessionStorage.setItem('tried_app_' + sheetId, '1');
    const fallbackUrl = new URL(window.location.href);
    fallbackUrl.searchParams.set('web', '1');
    const intentUrl =
      `intent://join?sheet=${encodeURIComponent(sheetId)}` +
      `#Intent;scheme=aptmaint;package=com.apartment.maintenance.v2;` +
      `S.browser_fallback_url=${encodeURIComponent(fallbackUrl.toString())};end`;
    window.location.replace(intentUrl);
  }
  let selectedMonth = new Date(new Date().getFullYear(), new Date().getMonth(), 1);
  let selectedCategory = 'ALL';
  let refreshTimer = null;

  const state = {
    settings: {
      apartmentName: 'My Apartment',
      totalFloors: 5,
      flatsPerFloor: 4,
      occupiedRate: 1500,
      vacantRate: 1000,
      openingBalance: 0,
    },
    flats: [],
    payments: [],
    expenses: [],
    exigencyFunds: [],
    contacts: [],
    lastLoaded: null,
  };

  const landingEl = document.getElementById('landing-screen');
  const appShellEl = document.getElementById('app-shell');
  const sheetInputBox = document.getElementById('sheet-input-box');
  const manualInput = document.getElementById('manual-sheet-id');
  const landingSheetPill = document.getElementById('landing-sheet-pill');
  const landingSheetCode = document.getElementById('landing-sheet-code');
  const landingError = document.getElementById('landing-error');
  const tabContent = document.getElementById('tab-content');
  const modalBackdrop = document.getElementById('modal-backdrop');
  const modalSheet = document.getElementById('modal-sheet');

  if (sheetId) {
    landingSheetPill.classList.remove('hidden');
    landingSheetCode.textContent = sheetId;
    const openBtn = document.getElementById('btn-open-app');
    openBtn.href = `aptmaint://join?sheet=${encodeURIComponent(sheetId)}`;
    openBtn.classList.remove('hidden');
  } else {
    sheetInputBox.classList.remove('hidden');
  }

  document.getElementById('btn-copy-sheet').addEventListener('click', () => {
    if (!sheetId) return;
    navigator.clipboard?.writeText(sheetId);
    document.getElementById('btn-copy-sheet').textContent = 'Copied!';
    setTimeout(() => {
      document.getElementById('btn-copy-sheet').textContent = 'Copy';
    }, 1500);
  });

  document.getElementById('btn-web-mode').addEventListener('click', async () => {
    landingError.classList.add('hidden');
    if (!sheetId) {
      sheetId = extractSheetId(manualInput.value);
    }
    if (!sheetId) {
      landingError.textContent = 'Please enter a valid Sheet ID or invite link.';
      landingError.classList.remove('hidden');
      return;
    }
    localStorage.setItem('apt_sheet_id', sheetId);
    document.getElementById('btn-web-mode').textContent = 'Loading data...';
    try {
      await loadAllSheets();
      landingEl.classList.add('hidden');
      appShellEl.classList.remove('hidden');
      render();
      startAutoRefresh();
    } catch (err) {
      document.getElementById('btn-web-mode').innerHTML = '<span>🌐</span><span>Use Web-Only Mode</span>';
      landingError.textContent = 'Could not load Google Sheet. Make sure the admin enabled sharing.';
      landingError.classList.remove('hidden');
    }
  });

  document.getElementById('btn-refresh').addEventListener('click', async () => {
    await loadAllSheets();
    render();
  });

  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.addEventListener('click', () => {
      activeTab = btn.dataset.tab;
      document.querySelectorAll('.nav-item').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
      render();
    });
  });

  modalBackdrop.addEventListener('click', (e) => {
    if (e.target === modalBackdrop) modalBackdrop.classList.add('hidden');
  });

  function startAutoRefresh() {
    if (refreshTimer) clearInterval(refreshTimer);
    refreshTimer = setInterval(async () => {
      try {
        await loadAllSheets();
        render();
      } catch (_) {}
    }, 10000);
  }

  function extractSheetId(raw) {
    const t = (raw || '').trim();
    if (!t) return '';
    try {
      const u = new URL(t);
      if (u.searchParams.get('sheet')) return u.searchParams.get('sheet').trim();
    } catch (_) {}
    const m = t.match(/\/spreadsheets\/d\/([a-zA-Z0-9-_]+)/);
    if (m) return m[1];
    if (/^[a-zA-Z0-9-_]{20,}$/.test(t)) return t;
    return '';
  }

  async function fetchSheetTab(tabName) {
    const url = `https://docs.google.com/spreadsheets/d/${encodeURIComponent(sheetId)}/gviz/tq?tqx=out:csv&sheet=${encodeURIComponent(tabName)}`;
    const res = await fetch(url);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const text = await res.text();
    return parseCsv(text);
  }

  function parseCsv(text) {
    const rows = [];
    let row = [];
    let cell = '';
    let inQuotes = false;
    for (let i = 0; i < text.length; i++) {
      const ch = text[i];
      if (inQuotes) {
        if (ch === '"' && text[i + 1] === '"') {
          cell += '"';
          i++;
        } else if (ch === '"') {
          inQuotes = false;
        } else {
          cell += ch;
        }
      } else if (ch === '"') {
        inQuotes = true;
      } else if (ch === ',') {
        row.push(cell);
        cell = '';
      } else if (ch === '\r') {
        continue;
      } else if (ch === '\n') {
        row.push(cell);
        rows.push(row);
        row = [];
        cell = '';
      } else {
        cell += ch;
      }
    }
    if (cell.length > 0 || row.length > 0) {
      row.push(cell);
      rows.push(row);
    }
    return rows;
  }

  async function loadAllSheets() {
    const [settingsRows, flatRows, maintRows, expRows, indexRows, contactRows] = await Promise.all([
      fetchSheetTab('Settings'),
      fetchSheetTab('Flats'),
      fetchSheetTab('Maintenance'),
      fetchSheetTab('Expenses'),
      fetchSheetTab('Exigency_Index'),
      fetchSheetTab('Important_Contacts'),
    ]);

    const sMap = {};
    settingsRows.forEach((r) => {
      if (r.length >= 2) {
        const k = String(r[0]).trim();
        const v = String(r[1]).trim();
        if (k && v) {
          sMap[k] = v;
          sMap[k.toLowerCase()] = v;
        }
      }
    });
    const resolvedName =
      sMap.apartmentName ||
      sMap.apartmentname ||
      sMap['apartment name'] ||
      sMap.societyName ||
      sMap.societyname ||
      '';
    state.settings = {
      apartmentName: resolvedName || state.settings.apartmentName || 'My Apartment',
      totalFloors: parseInt(sMap.totalFloors || sMap.totalfloors || '5', 10) || 5,
      flatsPerFloor: parseInt(sMap.flatsPerFloor || sMap.flatsperfloor || '4', 10) || 4,
      occupiedRate: parseFloat(sMap.occupiedRate || sMap.occupiedrate || '1500') || 1500,
      vacantRate: parseFloat(sMap.vacantRate || sMap.vacantrate || '1000') || 1000,
      openingBalance: parseFloat(sMap.openingBalance || sMap.openingbalance || '0') || 0,
    };

    state.flats = flatRows
      .filter((r) => r[0] && String(r[0]).trim() !== 'Flat Number')
      .map((r) => {
        let mOcc = {};
        let mBy = {};
        try { if (r[8]) mOcc = JSON.parse(r[8]); } catch (_) {}
        try { if (r[9]) mBy = JSON.parse(r[9]); } catch (_) {}
        const parsedFloor = parseInt(r[1], 10);
        const flatNo = String(r[0]).trim();
        const block = String(r[10] || '').trim();
        const floorLabel = String(r[11] || '').trim();
        return {
          id: block ? `${block}-${flatNo}` : flatNo,
          flatNumber: flatNo,
          floor: Number.isNaN(parsedFloor) ? 1 : parsedFloor,
          block,
          floorLabel,
          isOccupied: String(r[2] || 'YES').toUpperCase() !== 'NO',
          occupiedBy: String(r[3] || 'OWNER').toLowerCase() === 'tenant' ? 'tenant' : 'owner',
          ownerName: String(r[4] || ''),
          ownerPhone: String(r[5] || ''),
          residentName: String(r[6] || ''),
          phone: String(r[7] || ''),
          monthlyOccupancy: mOcc,
          monthlyOccupiedBy: mBy,
        };
      });

    state.payments = maintRows
      .filter((r) => r[0] && String(r[0]).trim() !== 'Month' && r[1])
      .map((r) => ({
        monthKey: normalizeMonthKey(String(r[0])),
        flatNumber: String(r[1]).trim(),
        isPaid: String(r[2] || '').trim().toUpperCase() === 'PAID',
        amountPaid: parseAmount(r[3]),
        paidDate: String(r[4] || ''),
        paidVia: String(r[5] || 'UPI'),
        notes: String(r[6] || ''),
      }));

    state.expenses = expRows
      .filter((r) => r[0] && String(r[0]).trim() !== 'ID')
      .map((r) => ({
        id: String(r[0]),
        date: String(r[1] || ''),
        title: String(r[2] || ''),
        category: String(r[3] || 'miscellaneous'),
        amount: parseAmount(r[4]),
        paidTo: String(r[5] || ''),
        paidVia: String(r[6] || 'UPI'),
        notes: String(r[7] || ''),
        exigencyFundId: r[8] ? String(r[8]).trim() : null,
      }));

    const funds = [];
    for (const r of indexRows) {
      if (!r[0] || String(r[0]).trim() === 'ID' || !r[2]) continue;
      const fRows = await fetchSheetTab(String(r[2]));
      const payments = fRows
        .filter((fr) => fr[0] && String(fr[0]).trim() !== 'Flat Number')
        .map((fr) => ({
          flatNumber: String(fr[0]).trim(),
          isPaid: String(fr[1] || '').trim().toUpperCase() === 'PAID',
          amountPaid: parseAmount(fr[2]),
          paidDate: String(fr[3] || ''),
          paidVia: String(fr[4] || 'UPI'),
        }));
      funds.push({
        id: String(r[0]),
        title: String(r[1] || ''),
        description: String(r[3] || ''),
        amountPerFlat: parseAmount(r[4]),
        createdAt: String(r[5] || ''),
        payments,
      });
    }
    state.exigencyFunds = funds;

    state.contacts = contactRows
      .filter((r) => r[0] && String(r[0]).trim() !== 'ID' && r[1])
      .map((r) => ({
        id: String(r[0]),
        name: String(r[1] || ''),
        category: String(r[2] || 'Other'),
        phone: String(r[3] || ''),
        notes: String(r[4] || ''),
      }));

    state.lastLoaded = new Date();
    document.title = state.settings.apartmentName;
    document.getElementById('society-name').textContent = state.settings.apartmentName;
    document.getElementById('society-meta').textContent =
      `View-Only Web • ${state.settings.totalFloors} Floors • ${state.flats.length} Flats`;
  }

  function parseAmount(v) {
    const n = parseFloat(String(v || '0').replace(/[^0-9.-]/g, ''));
    return isNaN(n) ? 0 : n;
  }

  function normalizeMonthKey(raw) {
    const s = String(raw || '').trim();
    if (/^\d{4}-\d{2}$/.test(s)) return s;
    const d = new Date(s);
    if (!isNaN(d.getTime())) {
      return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
    }
    return s;
  }

  function monthKey(d) {
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
  }

  function formatMonth(d) {
    return d.toLocaleDateString('en-IN', { month: 'long', year: 'numeric' });
  }

  function inr(n) {
    return '₹' + Math.round(n || 0).toLocaleString('en-IN');
  }

  function isOccupiedForMonth(flat, mKey) {
    if (Object.prototype.hasOwnProperty.call(flat.monthlyOccupancy, mKey)) {
      return flat.monthlyOccupancy[mKey];
    }
    const earlier = Object.keys(flat.monthlyOccupancy).filter((k) => k <= mKey).sort();
    if (earlier.length) return flat.monthlyOccupancy[earlier[earlier.length - 1]];
    return flat.isOccupied;
  }

  function occupiedByForMonth(flat, mKey) {
    if (Object.prototype.hasOwnProperty.call(flat.monthlyOccupiedBy, mKey)) {
      return flat.monthlyOccupiedBy[mKey];
    }
    const earlier = Object.keys(flat.monthlyOccupiedBy).filter((k) => k <= mKey).sort();
    if (earlier.length) return flat.monthlyOccupiedBy[earlier[earlier.length - 1]];
    return flat.occupiedBy;
  }

  function expectedFeeForFlat(flat, d) {
    const prev = new Date(d.getFullYear(), d.getMonth() - 1, 1);
    return isOccupiedForMonth(flat, monthKey(prev))
      ? state.settings.occupiedRate
      : state.settings.vacantRate;
  }

  function getTotals() {
    const totalMaint = state.payments.filter((p) => p.isPaid).reduce((s, p) => s + p.amountPaid, 0);
    const totalExig = state.exigencyFunds.reduce(
      (s, f) => s + f.payments.filter((p) => p.isPaid).reduce((fs, p) => fs + p.amountPaid, 0),
      0
    );
    const totalExp = state.expenses.reduce((s, e) => s + e.amount, 0);
    const currentBalance = state.settings.openingBalance + totalMaint + totalExig - totalExp;
    return { totalInflow: totalMaint + totalExig, totalExp, currentBalance };
  }

  function render() {
    if (activeTab === 'dashboard') renderDashboard();
    else if (activeTab === 'maintenance') renderMaintenance();
    else if (activeTab === 'expenses') renderExpenses();
    else if (activeTab === 'exigency') renderExigency();
    else if (activeTab === 'contacts') renderContacts();
  }

  function renderDashboard() {
    const { totalInflow, totalExp, currentBalance } = getTotals();
    const mKey = monthKey(selectedMonth);
    const monthPayments = state.payments.filter((p) => p.monthKey === mKey && p.isPaid);
    const collected = monthPayments.reduce((s, p) => s + p.amountPaid, 0);
    const expected = state.flats.reduce((s, f) => s + expectedFeeForFlat(f, selectedMonth), 0);
    const pending = Math.max(0, expected - collected);
    const pct = state.flats.length ? Math.round((monthPayments.length / state.flats.length) * 100) : 0;

    const activeExig = state.exigencyFunds[0];
    let exigHtml = '';
    if (activeExig) {
      const exCol = activeExig.payments.filter((p) => p.isPaid).reduce((s, p) => s + p.amountPaid, 0);
      const exPaid = activeExig.payments.filter((p) => p.isPaid).length;
      const exTarget = activeExig.amountPerFlat * activeExig.payments.length;
      exigHtml = `
        <div class="amber-banner" onclick="document.querySelector('[data-tab=exigency]').click()">
          <div style="font-size:22px">📢</div>
          <div style="flex:1">
            <div style="font-size:10px;font-weight:800;color:#b45309">ACTIVE EXIGENCY FUND (${inr(activeExig.amountPerFlat)}/flat)</div>
            <div style="font-size:14px;font-weight:700">${escapeHtml(activeExig.title)}</div>
            <div style="font-size:11.5px;color:#475569">Collected: ${inr(exCol)} / ${inr(exTarget)} (${exPaid}/${activeExig.payments.length} paid)</div>
          </div>
          <div>›</div>
        </div>
      `;
    }

    const monthExps = state.expenses.filter((e) => normalizeMonthKey(e.date) === mKey);

    tabContent.innerHTML = `
      <div class="balance-card">
        <div class="balance-label">SOCIETY CURRENT BALANCE</div>
        <div class="balance-amount">${inr(currentBalance)}</div>
        <div class="balance-sub">Base Opening: ${inr(state.settings.openingBalance)}</div>
        <div class="inflow-box">
          <div class="inflow-item"><small>Total Inflow</small><strong>${inr(totalInflow)}</strong></div>
          <div class="inflow-item"><small>Total Expenses</small><strong>${inr(totalExp)}</strong></div>
        </div>
      </div>
      ${exigHtml}
      <div class="card">
        <div style="font-weight:800;font-size:14px;margin-bottom:10px">${formatMonth(selectedMonth)} Collections</div>
        <div class="stat-grid-3">
          <div class="stat-col"><small>Collected</small><strong class="text-green">${inr(collected)}</strong><small>${monthPayments.length} Paid</small></div>
          <div class="stat-col"><small>Pending</small><strong class="text-red">${inr(pending)}</strong><small>${Math.max(0, state.flats.length - monthPayments.length)} Pending</small></div>
          <div class="stat-col"><small>Month Total</small><strong class="text-blue">${inr(expected)}</strong><small>${state.flats.length} Flats</small></div>
        </div>
        <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
        <div style="font-size:11.5px;color:#475569">${pct}% collected (${monthPayments.length} of ${state.flats.length} flats paid)</div>
      </div>
      <div class="card">
        <div style="font-weight:800;font-size:14px;margin-bottom:8px">Recent Expense Logs</div>
        ${monthExps.length === 0 ? '<div style="color:#64748b;font-size:12.5px">No expenses logged this month.</div>' : monthExps.slice(0, 4).map(expenseRowHtml).join('')}
      </div>
    `;
  }

  function renderMaintenance() {
    const mKey = monthKey(selectedMonth);
    const blocks = Array.from(new Set(state.flats.map((f) => f.block).filter(Boolean)));
    const blockGroups = blocks.length > 1 ? blocks : [null];
    const blocksHtml = blockGroups.map((blk) => {
      const scopedFlats = blk ? state.flats.filter((f) => f.block === blk) : state.flats;
      const floors = Array.from(new Set(scopedFlats.map((f) => f.floor))).sort((a, b) => b - a);
      const floorsHtml = floors.map((floor) => {
        const flats = scopedFlats.filter((f) => f.floor === floor).sort((a, b) => a.flatNumber.localeCompare(b.flatNumber));
        const label = (flats[0] && flats[0].floorLabel) ? flats[0].floorLabel.toUpperCase() : (floor === 0 ? 'GF' : `FLOOR ${floor}`);
        const paidCount = flats.filter((f) => state.payments.some((p) => p.monthKey === mKey && (p.flatNumber === f.id || p.flatNumber === f.flatNumber) && p.isPaid)).length;
        const tiles = flats.map((f) => {
          const pay = state.payments.find((p) => p.monthKey === mKey && (p.flatNumber === f.id || p.flatNumber === f.flatNumber));
          const isPaid = pay ? pay.isPaid : false;
          const occ = isOccupiedForMonth(f, mKey);
          const by = occupiedByForMonth(f, mKey);
          const sub = !occ ? 'Vacant' : (by === 'tenant' ? (f.residentName || 'Tenant') : (f.ownerName || 'Owner'));
          const rate = expectedFeeForFlat(f, selectedMonth);
          return `
            <div class="flat-tile ${isPaid ? 'paid' : 'pending'}" onclick="window.__openFlat('${escapeHtml(f.flatNumber)}')">
              <div class="flat-num">${escapeHtml(f.flatNumber)}</div>
              <div class="flat-sub">${escapeHtml(sub)}</div>
              <span class="flat-rate ${occ ? '' : 'vac'}">₹${Math.round(rate)} • ${occ ? 'Occ' : 'Vac'}</span>
              <span class="flat-badge">${isPaid ? 'PAID' : 'PENDING'}</span>
            </div>
          `;
        }).join('');
        return `
          <div class="card">
            <div class="floor-header">
              <span class="floor-pill">${escapeHtml(label)}</span>
              <span class="paid-pill">${paidCount} / ${flats.length} Paid</span>
            </div>
            <div class="flat-grid">${tiles}</div>
          </div>
        `;
      }).join('');
      const blkHeader = blk ? `<div style="font-weight:800;font-size:14px;color:#1e3a8a;margin:8px 4px">${escapeHtml(blk)}</div>` : '';
      return blkHeader + floorsHtml;
    }).join('');

    tabContent.innerHTML = monthBarHtml() + blocksHtml;
    wireMonthBar();
  }

  function renderExpenses() {
    const mKey = monthKey(selectedMonth);
    const monthExps = state.expenses.filter((e) => normalizeMonthKey(e.date) === mKey);
    const total = monthExps.reduce((s, e) => s + e.amount, 0);
    const cats = ['ALL', ...Array.from(new Set(monthExps.map((e) => e.category)))];
    const filtered = selectedCategory === 'ALL' ? monthExps : monthExps.filter((e) => e.category === selectedCategory);

    tabContent.innerHTML = `
      ${monthBarHtml()}
      <div class="card" style="background:linear-gradient(135deg,#dc2626,#ea580c);color:#fff;border:none">
        <div style="font-size:12px;opacity:.85">Total Expenses (${formatMonth(selectedMonth)})</div>
        <div style="font-size:26px;font-weight:800;margin-top:4px">${inr(total)}</div>
      </div>
      <div class="chip-row">
        ${cats.map((c) => `<button class="chip ${selectedCategory === c ? 'active' : ''}" onclick="window.__setCat('${escapeHtml(c)}')">${c === 'ALL' ? 'All' : escapeHtml(c)}</button>`).join('')}
      </div>
      ${filtered.length === 0 ? '<div class="card" style="text-align:center;color:#64748b">No expenses found.</div>' : filtered.map((e) => `<div class="card">${expenseRowHtml(e)}</div>`).join('')}
    `;
    wireMonthBar();
  }

  function renderExigency() {
    if (!state.exigencyFunds.length) {
      tabContent.innerHTML = '<div class="card" style="text-align:center;color:#64748b">No active exigency funds.</div>';
      return;
    }
    tabContent.innerHTML = state.exigencyFunds.map((f) => {
      const col = f.payments.filter((p) => p.isPaid).reduce((s, p) => s + p.amountPaid, 0);
      const spent = state.expenses.filter((e) => e.exigencyFundId === f.id).reduce((s, e) => s + e.amount, 0);
      const rem = col - spent;
      const paidCnt = f.payments.filter((p) => p.isPaid).length;
      const target = f.amountPerFlat * f.payments.length;
      const pct = f.payments.length ? Math.round((paidCnt / f.payments.length) * 100) : 0;
      return `
        <div class="card">
          <div style="font-size:17px;font-weight:800">${escapeHtml(f.title)}</div>
          ${f.description ? `<div style="font-size:12.5px;color:#64748b;margin-top:4px">${escapeHtml(f.description)}</div>` : ''}
          <div class="stat-grid-3" style="margin-top:12px">
            <div class="stat-col"><small>Rate</small><strong class="text-blue">${inr(f.amountPerFlat)}</strong></div>
            <div class="stat-col"><small>Collected</small><strong class="text-green">${inr(col)}</strong></div>
            <div class="stat-col"><small>Target</small><strong>${inr(target)}</strong></div>
          </div>
          <div style="display:flex;justify-content:space-between;background:#f8fafc;border:1px solid #e2e8f0;border-radius:10px;padding:8px 10px;margin-top:10px;font-size:12px;font-weight:700">
            <span class="text-red">Spent: ${inr(spent)}</span>
            <span class="text-blue">Remaining: ${inr(rem)}</span>
          </div>
          <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
          <div style="font-size:11.5px;font-weight:600;margin-bottom:10px">${paidCnt} / ${f.payments.length} Flats Paid (${pct}%)</div>
          <div class="flat-grid">
            ${f.payments.map((p) => `
              <div class="flat-tile square ${p.isPaid ? 'paid' : 'pending'}">
                <div class="flat-num">${escapeHtml(p.flatNumber)}</div>
                <span class="flat-badge">${p.isPaid ? 'PAID' : 'PENDING'}</span>
              </div>
            `).join('')}
          </div>
        </div>
      `;
    }).join('');
  }

  function renderContacts() {
    const impHtml = state.contacts.length
      ? state.contacts.map((c) => `
          <div class="card">
            <div style="display:flex;align-items:center;justify-content:space-between;gap:8px">
              <div>
                <div style="display:flex;align-items:center;gap:6px">
                  <span style="font-weight:700;font-size:14.5px">${escapeHtml(c.name)}</span>
                  ${c.phone ? `<a class="call-mini" href="tel:${escapeHtml(c.phone)}" title="Call ${escapeHtml(c.name)}">📞</a>` : ''}
                </div>
                <div style="font-size:11px;color:#1e40af;font-weight:700;margin-top:2px">${escapeHtml(c.category)}</div>
                <div style="font-size:12.5px;color:#475569;margin-top:2px">${escapeHtml(c.phone)}</div>
              </div>
            </div>
          </div>
        `).join('')
      : '<div class="card" style="color:#64748b">No important contacts added yet.</div>';

    const dirHtml = state.flats.map((f) => {
      const mKey = monthKey(selectedMonth);
      const occ = isOccupiedForMonth(f, mKey);
      const isTenant = occ && occupiedByForMonth(f, mKey) === 'tenant';
      return `
        <div class="card">
          <div style="font-weight:800;font-size:14.5px;margin-bottom:4px">
            Flat ${escapeHtml(f.flatNumber)} <span style="font-weight:600;color:#64748b;font-size:12px">(${occ ? (isTenant ? 'Tenant' : 'Owner') : 'Vacant'})</span>
          </div>
          <div class="contact-line">
            <span>Owner: <strong>${escapeHtml(f.ownerName || 'Not set')}</strong>${f.ownerPhone ? ' • ' + escapeHtml(f.ownerPhone) : ''}</span>
            ${f.ownerPhone ? `<a class="call-mini" href="tel:${escapeHtml(f.ownerPhone)}" title="Call Owner">📞</a>` : ''}
          </div>
          ${isTenant ? `
            <div class="contact-line">
              <span>Tenant: <strong>${escapeHtml(f.residentName || 'Not set')}</strong>${f.phone ? ' • ' + escapeHtml(f.phone) : ''}</span>
              ${f.phone ? `<a class="call-mini" href="tel:${escapeHtml(f.phone)}" title="Call Tenant">📞</a>` : ''}
            </div>
          ` : ''}
        </div>
      `;
    }).join('');

    tabContent.innerHTML = `
      <div style="font-weight:800;font-size:15px;margin-bottom:8px">Important Contacts</div>
      ${impHtml}
      <div style="font-weight:800;font-size:15px;margin:14px 0 8px">Flats & Resident Directory</div>
      ${dirHtml}
    `;
  }

  function expenseRowHtml(e) {
    return `
      <div class="list-row" style="padding:4px 0">
        <div style="min-width:0;flex:1">
          <div style="font-weight:700;font-size:13.5px">${escapeHtml(e.title)}</div>
          <div style="font-size:11px;color:#64748b">${escapeHtml(e.category)} • ${escapeHtml(e.date)}${e.paidTo ? ' • ' + escapeHtml(e.paidTo) : ''}</div>
        </div>
        <div style="text-align:right">
          <div class="text-red" style="font-weight:800;font-size:13.5px">- ${inr(e.amount)}</div>
          <div style="font-size:10px;color:#64748b">${escapeHtml(e.paidVia)}</div>
        </div>
      </div>
    `;
  }

  function isCurrentMonth(d) {
    const now = new Date();
    return d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth();
  }

  function monthBarHtml() {
    const disabled = isCurrentMonth(selectedMonth);
    return `
      <div class="month-bar">
        <button id="prev-month" class="month-btn">‹</button>
        <strong>${formatMonth(selectedMonth)}</strong>
        <button id="next-month" class="month-btn" ${disabled ? 'disabled style="opacity:0.35;cursor:default"' : ''}>›</button>
      </div>
    `;
  }

  function wireMonthBar() {
    document.getElementById('prev-month')?.addEventListener('click', () => {
      selectedMonth = new Date(selectedMonth.getFullYear(), selectedMonth.getMonth() - 1, 1);
      render();
    });
    document.getElementById('next-month')?.addEventListener('click', () => {
      if (isCurrentMonth(selectedMonth)) return;
      selectedMonth = new Date(selectedMonth.getFullYear(), selectedMonth.getMonth() + 1, 1);
      render();
    });
  }

  window.__setCat = (c) => {
    selectedCategory = c;
    renderExpenses();
  };

  window.__openFlat = (flatNo) => {
    const f = state.flats.find((x) => x.flatNumber === flatNo);
    if (!f) return;
    const mKey = monthKey(selectedMonth);
    const pay = state.payments.find((p) => p.monthKey === mKey && p.flatNumber === flatNo);
    const occ = isOccupiedForMonth(f, mKey);
    const isTenant = occ && occupiedByForMonth(f, mKey) === 'tenant';
    modalSheet.innerHTML = `
      <div style="font-size:18px;font-weight:800;margin-bottom:10px">Flat ${escapeHtml(f.flatNumber)} • ${formatMonth(selectedMonth)}</div>
      <div class="detail-row"><span>Status</span><strong>${pay?.isPaid ? 'PAID' : 'PENDING'}</strong></div>
      <div class="detail-row"><span>Amount</span><strong>${inr(pay?.isPaid ? pay.amountPaid : expectedFeeForFlat(f, selectedMonth))}</strong></div>
      <div class="detail-row"><span>Payment Date</span><strong>${escapeHtml(pay?.paidDate || '—')}</strong></div>
      <div class="detail-row"><span>Payment Mode</span><strong>${escapeHtml(pay?.paidVia || '—')}</strong></div>
      <div class="detail-row"><span>Owner</span><strong>${escapeHtml(f.ownerName || 'Not set')} ${f.ownerPhone ? `<a class="call-btn" href="tel:${escapeHtml(f.ownerPhone)}">📞 ${escapeHtml(f.ownerPhone)}</a>` : ''}</strong></div>
      ${isTenant ? `<div class="detail-row"><span>Resident (Tenant)</span><strong>${escapeHtml(f.residentName || 'Not set')} ${f.phone ? `<a class="call-btn" href="tel:${escapeHtml(f.phone)}">📞 ${escapeHtml(f.phone)}</a>` : ''}</strong></div>` : ''}
      <button class="btn-primary" style="margin-top:14px" onclick="document.getElementById('modal-backdrop').classList.add('hidden')">Close</button>
    `;
    modalBackdrop.classList.remove('hidden');
  };

  function escapeHtml(str) {
    return String(str || '').replace(/[&<>"']/g, (m) => ({
      '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
    }[m]));
  }
})();
