// Teste de integração real do backend Nakama + PostgreSQL + Multiplayer Autoritativo
// Executa múltiplos clientes independentes reais via HTTP REST + WebSocket (sem simulação!)

const BASE_HTTP = process.env.NAKAMA_HTTP || "http://127.0.0.1:7350";
const BASE_WS = process.env.NAKAMA_WS || "ws://127.0.0.1:7350";
const CLIENT_KEY = "superquiz_client_key";

function assert(cond, msg) {
  if (!cond) throw new Error("ASSERTION FAILED: " + msg);
}

async function authDevice(deviceId, username) {
  const basic = Buffer.from(CLIENT_KEY + ":").toString("base64");
  const res = await fetch(`${BASE_HTTP}/v2/account/authenticate/device?create=true&username=${encodeURIComponent(username)}`, {
    method: "POST",
    headers: { "Authorization": `Basic ${basic}`, "Content-Type": "application/json" },
    body: JSON.stringify({ id: deviceId })
  });
  const data = await res.json();
  assert(res.ok && data.token, `Auth failed for ${username}: ${JSON.stringify(data)}`);
  return data.token;
}

async function callRpc(token, rpcId, payload = {}) {
  const res = await fetch(`${BASE_HTTP}/v2/rpc/${rpcId}?unwrap`, {
    method: "POST",
    headers: { "Authorization": `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });
  const data = await res.json();
  return { ok: res.ok, status: res.status, data };
}

class RealPlayerClient {
  constructor(name, token) {
    this.name = name;
    this.token = token;
    this.ws = null;
    this.events = [];
    this.userId = null;
  }

  async fetchAccount() {
    const res = await fetch(`${BASE_HTTP}/v2/account`, {
      headers: { "Authorization": `Bearer ${this.token}` }
    });
    const d = await res.json();
    this.userId = d.user.id;
    return d.user;
  }

  connectWs() {
    return new Promise((resolve, reject) => {
      const ws = new WebSocket(`${BASE_WS}/ws?token=${encodeURIComponent(this.token)}&format=json`);
      this.ws = ws;
      ws.addEventListener("open", () => resolve());
      ws.addEventListener("error", (e) => reject(new Error("WS error: " + e.message)));
      ws.addEventListener("message", (ev) => {
        const raw = ev.data.toString();
        const msg = JSON.parse(raw);
        if (msg.match_data) {
          const op = Number(msg.match_data.op_code);
          const decoded = msg.match_data.data
            ? JSON.parse(Buffer.from(msg.match_data.data, "base64").toString("utf8"))
            : {};
          this.events.push({ type: "match_data", op, data: decoded });
        } else {
          if (msg.error) console.error(`[${this.name} WS ERROR]`, raw);
          this.events.push({ type: msg.match ? "match" : "other", msg });
        }
      });
    });
  }

  sendMatchData(matchId, opCode, payload) {
    const b64 = Buffer.from(JSON.stringify(payload)).toString("base64");
    this.ws.send(JSON.stringify({ match_data_send: { match_id: matchId, op_code: opCode, data: b64 } }));
  }

  joinMatch(matchId) {
    this.ws.send(JSON.stringify({ cid: String(Date.now()), match_join: { match_id: matchId } }));
  }

  waitForOp(opCode, timeoutMs = 15000, afterIndex = 0) {
    const start = Date.now();
    return new Promise((resolve, reject) => {
      const check = () => {
        for (let i = afterIndex; i < this.events.length; i++) {
          if (this.events[i].type === "match_data" && this.events[i].op === opCode) {
            return resolve({ index: i, data: this.events[i].data });
          }
        }
        if (Date.now() - start > timeoutMs) {
          return reject(new Error(`${this.name} timed out waiting for opCode ${opCode}`));
        }
        setTimeout(check, 50);
      };
      check();
    });
  }

  close() {
    if (this.ws) this.ws.close();
  }
}

async function runTests() {
  console.log("1) Autenticando dois jogadores reais independentes...");
  const tag = Date.now().toString().slice(-6);
  const t1 = await authDevice("test_dev_alpha_" + tag, "Alpha_" + tag);
  const t2 = await authDevice("test_dev_beta_" + tag, "Beta_" + tag);
  const t3 = await authDevice("test_dev_gamma_" + tag, "Gamma_" + tag);

  const c1 = new RealPlayerClient("Alpha", t1);
  const c2 = new RealPlayerClient("Beta", t2);
  await c1.fetchAccount();
  await c2.fetchAccount();

  console.log("2) Testando perfil, segurança de loja e saldo...");
  const p1 = await callRpc(t1, "get_player_profile", {});
  assert(p1.ok && p1.data.coins >= 250, "Perfil inicial deve ter moedas");
  const badBuy = await callRpc(t1, "buy_shop_item", { category: "hats", item_id: "hat_halo" });
  assert(badBuy.data.ok === false, "Deve bloquear compra sem moedas suficientes (halo custa 400)");
  await new Promise((r) => setTimeout(r, 350));
  const goodBuy = await callRpc(t1, "buy_shop_item", { category: "hats", item_id: "hat_cap" });
  console.log("   goodBuy:", JSON.stringify(goodBuy));
  assert(goodBuy.data.ok === true && goodBuy.data.profile.coins === p1.data.coins - 120, "Compra válida deve descontar moedas no servidor");

  console.log("3) Testando criação de sala privada + entrada por código...");
  await c1.connectWs();
  await c2.connectWs();
  const roomRes = await callRpc(t1, "create_room", { mode: "blitz", is_private: true });
  assert(roomRes.ok && roomRes.data.code && roomRes.data.match_id, "Sala deve retornar código e match_id");
  const code = roomRes.data.code;
  const matchId = roomRes.data.match_id;
  console.log("   Sala criada com código:", code);

  const joinRes = await callRpc(t2, "join_room_by_code", { code });
  assert(joinRes.ok && joinRes.data.match_id === matchId, "Cliente 2 deve resolver código da sala");

  c1.joinMatch(matchId);
  await c1.waitForOp(10, 5000);
  c2.joinMatch(matchId);
  const lobbyEv = await c2.waitForOp(10, 5000);
  assert(lobbyEv.data.players.length === 2, "Lobby deve sincronizar 2 jogadores reais");

  console.log("4) Testando início de partida Blitz, bloqueio de intruso após início, ajudas e respostas diferentes...");
  c1.sendMatchData(matchId, 2, {}); // START_MATCH
  await c1.waitForOp(11, 5000);
  await c2.waitForOp(11, 5000);

  // Intruso tentando entrar após início via RPC
  const lateJoin = await callRpc(t3, "join_room_by_code", { code });
  assert(lateJoin.data.ok === false, "Não pode permitir entrada em partida já iniciada!");

  // Jogar todas as 5 perguntas do modo Blitz
  let c1Cursor = 0;
  let c2Cursor = 0;
  for (let round = 0; round < 5; round++) {
    const q1 = await c1.waitForOp(12, 10000, c1Cursor);
    const q2 = await c2.waitForOp(12, 10000, c2Cursor);
    c1Cursor = q1.index + 1;
    c2Cursor = q2.index + 1;
    assert(q1.data.prompt === q2.data.prompt, "Ambos devem ver a mesma pergunta simultaneamente");
    assert(q1.data.correct_index === undefined, "Servidor NÃO pode enviar correct_index antes do reveal!");

    if (round === 0) {
      // Testar ajuda 50:50 e proteção contra reutilização após esgotar
      c1.sendMatchData(matchId, 4, { question_index: round, lifeline: "5050" });
      const lf = await c1.waitForOp(15, 5000, c1Cursor);
      assert(lf.data.removed_indices.length === 2, "50:50 deve remover 2 opções");
      c1.sendMatchData(matchId, 4, { question_index: round, lifeline: "5050" });
      const lfErr = await c1.waitForOp(20, 5000, c1Cursor);
      assert(lfErr.data.message, "Servidor deve bloquear uso repetido de ajuda esgotada");

      // Testar desconexão e reconexão real no meio da rodada!
      c2.close();
      await c1.waitForOp(19, 5000, c1Cursor);
      await c2.connectWs();
      c2.joinMatch(matchId);
      const q2Rejoin = await c2.waitForOp(12, 5000, 0);
      assert(q2Rejoin.data.question_index === round, "Reconexão deve receber pergunta atual!");
    }

    // Enviar respostas diferentes + tentativa de resposta duplicada
    c1.sendMatchData(matchId, 3, { question_index: round, choice_index: round % 4 });
    c1.sendMatchData(matchId, 3, { question_index: round, choice_index: (round + 1) % 4 }); // duplicada ignorada
    c2.sendMatchData(matchId, 3, { question_index: round, choice_index: (round + 2) % 4 });

    const rev1 = await c1.waitForOp(16, 15000, c1Cursor);
    const rev2 = await c2.waitForOp(16, 15000, c2Cursor);
    c1Cursor = rev1.index + 1;
    c2Cursor = rev2.index + 1;
    assert(rev1.data.correct_index === rev2.data.correct_index, "Reveal sincronizado");

    const sb1 = await c1.waitForOp(17, 8000, c1Cursor);
    const sb2 = await c2.waitForOp(17, 8000, c2Cursor);
    c1Cursor = sb1.index + 1;
    c2Cursor = sb2.index + 1;
  }

  console.log("5) Verificando encerramento, pódio, histórico e ranking global persistidos no PostgreSQL...");
  const end1 = await c1.waitForOp(18, 8000, c1Cursor);
  const end2 = await c2.waitForOp(18, 8000, c2Cursor);
  assert(end1.data.standings.length === 2 && end2.data.standings.length === 2, "Pódio final deve ter os 2 jogadores");

  const hist1 = await callRpc(t1, "get_match_history", {});
  assert(hist1.ok && hist1.data.history.length >= 1, "Histórico persistido no PostgreSQL");
  const rank1 = await callRpc(t1, "get_rankings", {});
  assert(rank1.ok && Array.isArray(rank1.data.global), "Ranking global acessível");

  c1.close();
  c2.close();
  console.log("ALL REAL MULTIPLAYER, SECURITY, RECONNECT & PERSISTENCE TESTS PASSED!");
}

runTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
