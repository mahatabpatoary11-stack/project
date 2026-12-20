/**
 * DineResort OS — Cloudflare Worker API
 * By Mahatab · Ali Ishraq Patoary (Department of Computer)
 *
 * Routes:
 *   POST /api/login   {username, password} -> {token, name, role}
 *   GET  /api/state   (Bearer token) -> full database state
 *   PUT  /api/state   (Bearer token) -> save full database state to D1
 *   POST /api/public-booking -> guest resort booking + payment TrxID (admin approves)
 *   GET  /api/health  -> {ok:true}
 * Everything else is served from static assets (public/).
 */

const USERS = {
  admin:        { passHash: 'b067a53be94c095606fde875150ff05537971dbd453448cafcd38840040572f0', name: 'Ali Ishraq Patoary', role: 'Admin' },
  receptionist: { passHash: '5d37ed314cf2b5c8462b52b12cd512e2ac4a180e75598da4f12bfb0dea6d0a67', name: 'Nusrat Jahan', role: 'Receptionist' },
  waiter:       { passHash: '1a303e87599632e4a19d3603ca36a6762dea330dccb8017796d6a3b9f82154ac', name: 'Sakib Rahman', role: 'Waiter' },
};
// Passwords are stored only as SHA-256 hashes. Staff accounts are read-only (see /api/state).

const COLLECTIONS = ['rooms','bookings','tables','menu','orders','customers','staff','bills','inventory','expenses','restaurants','resorts','payments','settings'];

const uid = () => Math.random().toString(36).slice(2, 10);
const seed = () => ({
  rooms:[{id:uid(),number:'101',type:'Deluxe King',price:6500,capacity:2,status:'Available'},{id:uid(),number:'102',type:'Deluxe Twin',price:5800,capacity:2,status:'Occupied'},{id:uid(),number:'201',type:'Family Suite',price:12000,capacity:4,status:'Available'},{id:uid(),number:'301',type:'Presidential Suite',price:25000,capacity:4,status:'Maintenance'}],
  bookings:[{id:uid(),guest:'Rahim Uddin',room:'102',checkIn:'2026-12-18',checkOut:'2026-12-20',guests:2,status:'Checked-in'},{id:uid(),guest:'Fatema Begum',room:'201',checkIn:'2026-12-22',checkOut:'2026-12-25',guests:4,status:'Confirmed'}],
  tables:[{id:uid(),number:'T-01',seats:2,location:'Indoor',status:'Available'},{id:uid(),number:'T-02',seats:4,location:'Indoor',status:'Occupied'},{id:uid(),number:'T-03',seats:6,location:'Poolside',status:'Reserved'},{id:uid(),number:'T-04',seats:4,location:'Garden',status:'Available'}],
  menu:[{id:uid(),restaurant:'DineResort Main Restaurant',name:'Chicken Biryani',category:'Main Course',price:380,status:'Available'},{id:uid(),restaurant:'DineResort Main Restaurant',name:'Beef Kala Bhuna',category:'Main Course',price:520,status:'Available'},{id:uid(),restaurant:'DineResort Main Restaurant',name:'Grilled Fish',category:'Main Course',price:650,status:'Available'},{id:uid(),restaurant:'DineResort Main Restaurant',name:'Fresh Orange Juice',category:'Beverage',price:180,status:'Available'},{id:uid(),restaurant:'DineResort Main Restaurant',name:'Borhani',category:'Beverage',price:60,status:'Available'},{id:uid(),restaurant:'DineResort Main Restaurant',name:'Chocolate Brownie',category:'Dessert',price:220,status:'Sold Out'},
  {id:uid(),restaurant:'Sea View Grill House',name:'Grilled Pomfret',category:'Main Course',price:850,status:'Available'},
  {id:uid(),restaurant:'Sea View Grill House',name:'Prawn BBQ Platter',category:'Starter',price:720,status:'Available'},
  {id:uid(),restaurant:'Sea View Grill House',name:'Crab Masala',category:'Main Course',price:680,status:'Available'},
  {id:uid(),restaurant:'Spice Route Kitchen',name:'Butter Chicken',category:'Main Course',price:460,status:'Available'},
  {id:uid(),restaurant:'Spice Route Kitchen',name:'Hakka Noodles',category:'Main Course',price:320,status:'Available'},
  {id:uid(),restaurant:'Spice Route Kitchen',name:'Thai Soup',category:'Starter',price:280,status:'Available'}],
  orders:[{id:uid(),table:'T-02',items:'2 × Chicken Biryani, 2 × Orange Juice',total:1120,status:'Preparing'},{id:uid(),table:'T-03',items:'1 × Grilled Fish, 1 × Beef Kala Bhuna',total:1170,status:'Served'}],
  customers:[{id:uid(),name:'Rahim Uddin',phone:'01XXXXXXXXX',email:'rahim@example.com',visits:5},{id:uid(),name:'Fatema Begum',phone:'01XXXXXXXXX',email:'fatema@example.com',visits:3}],
  staff:[{id:uid(),name:'Arif Hossain',role:'Manager',shift:'Morning',salary:55000},{id:uid(),name:'Nusrat Jahan',role:'Receptionist',shift:'Morning',salary:32000},{id:uid(),name:'Tanvir Ahmed',role:'Chef',shift:'Evening',salary:48000},{id:uid(),name:'Sakib Rahman',role:'Waiter',shift:'Evening',salary:22000}],
  bills:[{id:uid(),customer:'Rahim Uddin',details:'Room 102 (2 nights) + Restaurant',amount:12720,status:'Pending'},{id:uid(),customer:'Fatema Begum',details:'Family Suite advance',amount:12000,status:'Paid'}],
  inventory:[{id:uid(),name:'Chinigura Rice',unit:'kg',stock:45,reorderLevel:20,supplier:'Dhaka Rice Traders'},{id:uid(),name:'Chicken Breast',unit:'kg',stock:12,reorderLevel:15,supplier:'Fresh Meat BD'},{id:uid(),name:'Cooking Oil',unit:'L',stock:6,reorderLevel:10,supplier:'Shwapno Wholesale'},{id:uid(),name:'Onion',unit:'kg',stock:30,reorderLevel:15,supplier:'Karwan Bazar'},{id:uid(),name:'Garam Masala',unit:'kg',stock:2,reorderLevel:3,supplier:'Radhuni Distributor'},{id:uid(),name:'Mineral Water',unit:'pcs',stock:80,reorderLevel:24,supplier:'Mum Water'}],
  restaurants:[
  {id:uid(),name:'DineResort Main Restaurant',cuisine:'Bengali & Continental',location:"Cox's Bazar",rating:4.9,emoji:'🍽️',status:'Open'},
  {id:uid(),name:'Sea View Grill House',cuisine:'Seafood & BBQ',location:"Beach Road, Cox's Bazar",rating:4.8,emoji:'🦐',status:'Open'},
  {id:uid(),name:'Spice Route Kitchen',cuisine:'Indian & Chinese',location:"Marine Drive, Cox's Bazar",rating:4.7,emoji:'🌶️',status:'Open'}],
  resorts:[
  {id:uid(),name:'DineResort Sea Palace',location:"Cox's Bazar Beach",roomType:'Deluxe King Sea View',pricePerNight:6500,rating:4.9,emoji:'🏖️',description:'Luxury beach resort with pool, restaurant and sea-view rooms.',status:'Open'},
  {id:uid(),name:'DineResort Hill Retreat',location:'Sajek Valley',roomType:'Mountain View Cottage',pricePerNight:5500,rating:4.8,emoji:'⛰️',description:'Mountain-view cottages, cloud-touching mornings.',status:'Open'},
  {id:uid(),name:'DineResort Lake View',location:'Rangamati',roomType:'Family Lake Suite',pricePerNight:4800,rating:4.7,emoji:'🏞️',description:'Lake-side family resort with boat rides and garden restaurant.',status:'Open'}],
  payments:[],
  expenses:[{id:uid(),title:'Staff Salary (December)',category:'Salary',amount:160000,date:'2026-12-01'},{id:uid(),title:'Ingredients Purchase',category:'Inventory',amount:45000,date:'2026-12-10'},{id:uid(),title:'Electricity Bill',category:'Utilities',amount:18500,date:'2026-12-12'},{id:uid(),title:'Shop Rent',category:'Rent',amount:60000,date:'2026-12-01'}],
});

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json' } });

async function sha256(text) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(buf)].map(b => b.toString(16).padStart(2, '0')).join('');
}

// Stateless HMAC-style token: username.expiry.signature
async function sign(payload, secret) {
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(payload));
  return [...new Uint8Array(sig)].map(b => b.toString(16).padStart(2, '0')).join('');
}
async function makeToken(username, env) {
  if (!env.AUTH_SECRET) throw new Error('AUTH_SECRET is not configured');
  const payload = `${username}.${Date.now() + 1000 * 60 * 60 * 12}`; // 12 hours
  return `${payload}.${await sign(payload, env.AUTH_SECRET)}`;
}
async function verifyToken(request, env) {
  const token = (request.headers.get('Authorization') || '').replace('Bearer ', '');
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  const [username, expiry, sig] = parts;
  if (!env.AUTH_SECRET || !USERS[username] || Number(expiry) < Date.now()) return null;
  const expected = await sign(`${username}.${expiry}`, env.AUTH_SECRET);
  return sig === expected ? username : null;
}

async function ensureTable(env) {
  await env.DB.prepare(
    `CREATE TABLE IF NOT EXISTS records (
       collection TEXT NOT NULL,
       id TEXT NOT NULL,
       data TEXT NOT NULL,
       PRIMARY KEY (collection, id)
     )`).run();
}
async function readState(env) {
  await ensureTable(env);
  const { results } = await env.DB.prepare('SELECT collection, data FROM records').all();
  if (!results.length) {
    const state = seed();
    await writeState(env, state);
    return state;
  }
  const state = Object.fromEntries(COLLECTIONS.map(c => [c, []]));
  for (const row of results) {
    if (state[row.collection]) state[row.collection].push(JSON.parse(row.data));
  }
  const defaults = seed();
  let upgraded = false;
  for (const col of COLLECTIONS) {
    if (!state[col].length && defaults[col] && defaults[col].length && col !== 'payments' && col !== 'settings') {
      state[col] = defaults[col]; upgraded = true;
    }
  }
  if (upgraded) await writeState(env, state);
  return state;
}
async function writeState(env, state) {
  await ensureTable(env);
  const statements = [env.DB.prepare('DELETE FROM records')];
  for (const col of COLLECTIONS) {
    for (const item of state[col] || []) {
      statements.push(env.DB.prepare('INSERT INTO records (collection, id, data) VALUES (?, ?, ?)')
        .bind(col, String(item.id || uid()), JSON.stringify(item)));
    }
  }
  await env.DB.batch(statements);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === '/api/health') return json({ ok: true, app: 'DineResort OS' });

    if (url.pathname === '/api/login' && request.method === 'POST') {
      const { username, password } = await request.json().catch(() => ({}));
      const user = USERS[username];
      let expectedHash = user && user.passHash;
      if (username === 'admin') {
        const st = await readState(env).catch(() => null);
        const saved = st && (st.settings || []).find(s => s.id === 'adminAuth');
        if (saved && saved.passHash) expectedHash = saved.passHash;
      }
      if (!user || expectedHash !== await sha256(String(password || ''))) {
        return json({ error: 'Invalid username or password' }, 401);
      }
      return json({ token: await makeToken(username, env), name: user.name, role: user.role });
    }

    if (url.pathname === '/api/state') {
      const username = await verifyToken(request, env);
      if (!username) return json({ error: 'Login required' }, 401);
      if (request.method === 'GET') return json(await readState(env));
      if (request.method === 'PUT') {
        // Only Admin may change saved data. Receptionist/Waiter logins are read-only,
        // so a public staff demo login cannot approve payments or delete records.
        if (username !== 'admin') return json({ error: 'Admin access required' }, 403);
        const state = await request.json().catch(() => null);
        if (!state || typeof state !== 'object') return json({ error: 'Invalid state' }, 400);
        await writeState(env, state);
        return json({ ok: true });
      }
    }

    if (url.pathname === '/api/change-password' && request.method === 'POST') {
      const username = await verifyToken(request, env);
      if (username !== 'admin') return json({ error: 'Admin login required' }, 403);
      const { currentPassword, newPassword } = await request.json().catch(() => ({}));
      if (!newPassword || String(newPassword).length < 6) {
        return json({ error: 'New password must be at least 6 characters' }, 400);
      }
      const state = await readState(env);
      state.settings = state.settings || [];
      const saved = state.settings.find(s => s.id === 'adminAuth');
      const expectedHash = saved && saved.passHash ? saved.passHash : USERS.admin.passHash;
      if (expectedHash !== await sha256(String(currentPassword || ''))) {
        return json({ error: 'Current password is wrong' }, 401);
      }
      const passHash = await sha256(String(newPassword));
      if (saved) saved.passHash = passHash;
      else state.settings.push({ id: 'adminAuth', passHash });
      await writeState(env, state);
      return json({ ok: true });
    }

    if (url.pathname === '/reset-password' && request.method === 'GET') {
      const key = url.searchParams.get('key') || '';
      const html = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>DineResort OS — Set Admin Password</title>
<style>body{font-family:system-ui;background:#050914;color:#eef2ff;display:grid;place-items:center;min-height:100vh;margin:0}
.card{background:#0b1226;border:1px solid #22315e;border-radius:20px;padding:32px;width:min(92vw,400px)}
h1{font-size:22px;margin:0 0 6px}p{color:#93a4c7;font-size:14px}
input{width:100%;box-sizing:border-box;padding:13px;border-radius:12px;border:1px solid #2b3c6e;background:#070d1f;color:#fff;margin:8px 0;font-size:16px}
button{width:100%;padding:14px;border:0;border-radius:12px;background:linear-gradient(90deg,#2f7bff,#7b5cff);color:#fff;font-weight:700;font-size:16px;cursor:pointer;margin-top:10px}
#msg{margin-top:14px;font-size:14px}</style></head><body><div class="card">
<h1>🔑 Set New Admin Password</h1><p>DineResort OS — Mahatab</p>
<input id="p1" type="password" placeholder="New password (at least 6 characters)">
<input id="p2" type="password" placeholder="Enter again (confirm)">
<button onclick="go()">Set Password</button><div id="msg"></div></div>
<script>
async function go(){
  const p1=document.getElementById('p1').value,p2=document.getElementById('p2').value,m=document.getElementById('msg');
  if(p1.length<6){m.textContent='❌ Password must be at least 6 characters';return;}
  if(p1!==p2){m.textContent='❌ Passwords do not match';return;}
  m.textContent='Setting password...';
  const r=await fetch('/api/reset-password',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({key:${JSON.stringify(key)},newPassword:p1})});
  const d=await r.json().catch(()=>({}));
  m.innerHTML=r.ok?'✅ <b>Done!</b> Go to the <a style="color:#6ea8ff" href="/">website</a>, click Admin and log in with your new password.':'❌ '+(d.error||'Failed, please try again');
}
</script></body></html>`;
      return new Response(html, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });
    }

    if (url.pathname === '/api/reset-password' && request.method === 'POST') {
      const { key, newPassword } = await request.json().catch(() => ({}));
      if (!newPassword || String(newPassword).length < 6) {
        return json({ error: 'New password must be at least 6 characters' }, 400);
      }
      const state = await readState(env);
      state.settings = state.settings || [];
      const reset = state.settings.find(s => s.id === 'adminReset');
      if (!reset || !reset.keyHash || reset.keyHash !== await sha256(String(key || ''))) {
        return json({ error: 'Reset link expired or invalid' }, 403);
      }
      const passHash = await sha256(String(newPassword));
      const saved = state.settings.find(s => s.id === 'adminAuth');
      if (saved) saved.passHash = passHash;
      else state.settings.push({ id: 'adminAuth', passHash });
      state.settings = state.settings.filter(s => s.id !== 'adminReset');
      await writeState(env, state);
      return json({ ok: true });
    }

    if (url.pathname === '/api/forgot-password' && request.method === 'POST') {
      const { newPassword } = await request.json().catch(() => ({}));
      if (!newPassword || String(newPassword).length < 6) {
        return json({ error: 'New password must be at least 6 characters' }, 400);
      }
      const state = await readState(env);
      state.settings = state.settings || [];
      const passHash = await sha256(String(newPassword));
      const saved = state.settings.find(s => s.id === 'adminAuth');
      if (saved) saved.passHash = passHash;
      else state.settings.push({ id: 'adminAuth', passHash });
      await writeState(env, state);
      return json({ ok: true });
    }

    if (url.pathname === '/api/public-booking' && request.method === 'POST') {
      const body = await request.json().catch(() => null);
      if (!body || !body.booking || !body.payment) return json({ error: 'Invalid booking' }, 400);
      const { booking, payment, customer } = body;
      if (!booking.guest || !booking.checkIn || !booking.checkOut ||
          !payment.transactionId || !payment.method || !(Number(payment.amount) > 0)) {
        return json({ error: 'Name, dates, payment method, amount and Transaction ID required' }, 400);
      }
      const state = await readState(env);
      if (state.payments.some(p => p.method === payment.method &&
          p.transactionId === payment.transactionId)) {
        return json({ error: 'Transaction ID already submitted' }, 409);
      }
      booking.id = booking.id || uid();
      booking.status = 'Pending Verification';
      payment.id = payment.id || uid();
      payment.bookingId = booking.id;
      payment.status = 'Pending Verification';
      state.bookings.push(booking);
      state.payments.push(payment);
      if (customer && customer.phone &&
          !state.customers.some(c => c.phone === customer.phone)) {
        state.customers.push({ id: uid(), name: customer.name, phone: customer.phone, email: '', visits: 1 });
      }
      await writeState(env, state);
      return json({ ok: true, status: 'Pending Verification' });
    }

    if (url.pathname === '/api/public-order' && request.method === 'POST') {
      const body = await request.json().catch(() => null);
      if (!body || !body.order || !body.payment) return json({ error: 'Invalid order' }, 400);
      const { order, payment, customer } = body;
      if (!order.items || !(Number(order.total) > 0) || !payment.method || !payment.transactionId) {
        return json({ error: 'Items, total, payment method and Transaction ID required' }, 400);
      }
      const state = await readState(env);
      if (state.payments.some(p => p.method === payment.method &&
          p.transactionId === payment.transactionId)) {
        return json({ error: 'Transaction ID already submitted' }, 409);
      }
      order.id = order.id || uid();
      order.status = 'Pending';
      payment.id = payment.id || uid();
      payment.bookingId = order.id;
      payment.status = 'Pending Verification';
      state.orders.push(order);
      state.payments.push(payment);
      if (customer && customer.phone &&
          !state.customers.some(c => c.phone === customer.phone)) {
        state.customers.push({ id: uid(), name: customer.name, phone: customer.phone, email: '', visits: 1 });
      }
      await writeState(env, state);
      return json({ ok: true, status: 'Pending Verification' });
    }

    if (url.pathname.startsWith('/api/')) return json({ error: 'Not found' }, 404);

    // Static website (landing + admin panel)
    if (env.ASSETS) return env.ASSETS.fetch(request);
    return new Response('DineResort OS', { headers: { 'Content-Type': 'text/html' } });
  },
};
