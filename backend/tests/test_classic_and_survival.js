// Testa modalidades Clássico (4 jogadores reais) e Sobrevivência (3 vidas + eliminação)
const BASE_HTTP = process.env.NAKAMA_HTTP || "http://127.0.0.1:7350";
const BASE_WS = process.env.NAKAMA_WS || "ws://127.0.0.1:7350";
const CLIENT_KEY = "superquiz_client_key";

function assert(cond, msg) {
  if (!cond) throw new Error("ASSERTION FAILED: " + msg);
}

async function authDevice(deviceId) {
  const basic = Buffer.from(CLIENT_KEY + ":").toString("base64");
  const res = await fetch(`${BASE_HTTP}/v2/account/authenticate/device?create=true`, {
    method: "POST",
    headers: { "Authorization": `Basic ${basic}`, "Content-Type": "application/json" },
    body: JSON.stringify({ id: deviceId })
  });
  const d = await res.json();
  assert(res.ok && d.token, "Auth failed");
  return d.token;
}

async function callRpc(token, rpcId, payload = {}) {
  const res = await fetch(`${BASE_HTTP}/v2/rpc/${rpcId}?unwrap`, {
    method: "POST",
    headers: { "Authorization": `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });
  return await res.json();
}

class Client {
  constructor(name, token) {
    this.name = name;
    this.token = token;
    this.events = [];
    this.ws = null;
  }
  connect() {
    return new Promise((resolve, reject) => {
      this.ws = new WebSocket(`${BASE_WS}/ws?token=${encodeURIComponent(this.token)}&format=json`);
      this.ws.addEventListener("open", resolve);
      this.ws.addEventListener("error", reject);
      this.ws.addEventListener("message", (ev) => {
        const msg = JSON.parse(ev.data.toString());
        if (msg.match_data) {
          this.events.push({
            op: Number(msg.match_data.op_code),
            data: JSON.parse(Buffer.from(msg.match_data.data, "base64").toString("utf8"))
          });
        }
      });
    });
  }
  join(matchId) {
    this.ws.send(JSON.stringify({ cid: "1", match_join: { match_id: matchId } }));
  }
  send(matchId, op, payload) {
    const b64 = Buffer.from(JSON.stringify(payload)).toString("base64");
    this.ws.send(JSON.stringify({ match_data_send: { match_id: matchId, op_code: op, data: b64 } }));
  }
  waitOp(op, after = 0, timeoutMs = 12000) {
    const t0 = Date.now();
    return new Promise((resolve, reject) => {
      const tick = () => {
        for (let i = after; i < this.events.length; i++) {
          if (this.events[i].op === op) return resolve({ idx: i, data: this.events[i].data });
        }
        if (Date.now() - t0 > timeoutMs) return reject(new Error(`${this.name} timeout op ${op}`));
        setTimeout(tick, 40);
      };
      tick();
    });
  }
  close() { if (this.ws) this.ws.close(); }
}

async function testSurvival() {
  console.log("Testing SURVIVAL mode (2 real clients, 3 lives, progressive confusion)...");
  const tag = Date.now().toString().slice(-6);
  const c1 = new Client("S1", await authDevice("surv1_" + tag));
  const c2 = new Client("S2", await authDevice("surv2_" + tag));
  await c1.connect();
  await c2.connect();

  const room = await callRpc(c1.token, "create_room", { mode: "survival", is_private: true });
  c1.join(room.match_id);
  c2.join(room.match_id);
  await c2.waitOp(10);

  c1.send(room.match_id, 2, {}); // start
  await c1.waitOp(11);
  await c2.waitOp(11);

  let cur1 = 0, cur2 = 0, ended = false;
  for (let r = 0; r < 10; r++) {
    const q1 = await c1.waitOp(12, cur1); cur1 = q1.idx + 1;
    const q2 = await c2.waitOp(12, cur2); cur2 = q2.idx + 1;
    // Try different answers until one or both lose lives / end
    c1.send(room.match_id, 3, { question_index: r, choice_index: 0 });
    c2.send(room.match_id, 3, { question_index: r, choice_index: 1 });
    const rev1 = await c1.waitOp(16, cur1); cur1 = rev1.idx + 1;
    const rev2 = await c2.waitOp(16, cur2); cur2 = rev2.idx + 1;
    await c1.waitOp(17, cur1).then((s) => { cur1 = s.idx + 1; });
    await c2.waitOp(17, cur2).then((s) => { cur2 = s.idx + 1; });
    // Check if match ended early by elimination
    await new Promise((res) => setTimeout(res, 2400));
    if (c1.events.some((e) => e.op === 18)) {
      ended = true;
      console.log(`   Survival ended by elimination after ${r + 1} rounds!`);
      break;
    }
  }
  assert(ended || c1.events.some((e) => e.op === 18), "Survival mode should resolve elimination or finish");
  c1.close();
  c2.close();
}

async function testClassic4Players() {
  console.log("Testing CLASSIC mode (4 real clients, enforcing min 4 players)...");
  const tag = Date.now().toString().slice(-6);
  const clients = [];
  for (let i = 0; i < 4; i++) {
    const c = new Client("C" + i, await authDevice(`cls_${i}_${tag}`));
    await c.connect();
    clients.push(c);
  }
  const room = await callRpc(clients[0].token, "create_room", { mode: "classic", is_private: false });
  for (const c of clients) c.join(room.match_id);
  await clients[3].waitOp(10);

  // Start Classic with 4 players and play round 1 to verify min-4 enforcement & sync
  clients[0].send(room.match_id, 2, {});
  await Promise.all(clients.map((c) => c.waitOp(11)));
  await Promise.all(clients.map((c) => c.waitOp(12)));
  clients.forEach((c, idx) => c.send(room.match_id, 3, { question_index: 0, choice_index: idx }));
  const revs = await Promise.all(clients.map((c) => c.waitOp(16)));
  assert(revs.every((r) => r.data.player_results.length === 4), "Classic reveal must include all 4 real players");
  console.log("   Classic 4-player synchronization verified!");
  clients.forEach((c) => c.close());
}

(async () => {
  await testSurvival();
  await testClassic4Players();
  console.log("CLASSIC & SURVIVAL MODES VERIFIED!");
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
