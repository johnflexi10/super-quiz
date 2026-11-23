"use strict";

var SYSTEM_USER_ID = "00000000-0000-0000-0000-000000000000";
var MATCH_MODULE = "super_quiz_match";
var LEADERBOARD_SCORE = "super_quiz_global_score";

var OP_PLAYER_READY = 1;
var OP_START_MATCH = 2;
var OP_SUBMIT_ANSWER = 3;
var OP_USE_LIFELINE = 4;
var OP_PLAYER_REACTION = 5;
var OP_UPDATE_LOADOUT = 6;
var OP_PLAY_AGAIN = 7;
var OP_FILL_BOTS = 8;
var OP_UPDATE_MATCH_SETTINGS = 9;

var BOT_ROSTER = [
    { id: "bot_luna", username: "Luna (Bot)", skill: 0.78, equipped: { character_id: "char_luna", outfit_id: "outfit_neon_purple", hair_id: "hair_pink", glasses_id: "none", hat_id: "none" } },
    { id: "bot_rafa", username: "Rafa7 (Bot)", skill: 0.71, equipped: { character_id: "char_rafa", outfit_id: "outfit_gold_vip", hair_id: "hair_default", glasses_id: "glasses_shades", hat_id: "hat_cap" } },
    { id: "bot_mika", username: "Mika (Bot)", skill: 0.65, equipped: { character_id: "char_mika", outfit_id: "outfit_emerald", hair_id: "hair_cyan", glasses_id: "glasses_nerd", hat_id: "none" } },
    { id: "bot_bia", username: "Bia (Bot)", skill: 0.62, equipped: { character_id: "char_luna", outfit_id: "outfit_royal_blue", hair_id: "hair_gold", glasses_id: "glasses_star", hat_id: "none" } }
];

var OP_LOBBY_STATE = 10;
var OP_MATCH_STARTED = 11;
var OP_QUESTION_PUSH = 12;
var OP_TIMER_SYNC = 13;
var OP_ANSWER_LOCKED = 14;
var OP_LIFELINE_RESULT = 15;
var OP_QUESTION_REVEAL = 16;
var OP_ROUND_SCOREBOARD = 17;
var OP_MATCH_ENDED = 18;
var OP_PLAYER_CONNECTION = 19;
var OP_ERROR_NOTICE = 20;

function getQuestions(nk) {
    var qRaw = nk.fileRead("questions_data.json");
    return JSON.parse(qRaw);
}

function getCatalog(nk) {
    var cRaw = nk.fileRead("shop_catalog.json");
    return JSON.parse(cRaw);
}

function checkRateLimit(nk, userId, bucket, minIntervalMs) {
    var now = Date.now();
    try {
        var recs = nk.storageRead([{ collection: "rate_limits", key: bucket, userId: userId }]);
        if (recs && recs.length > 0 && recs[0].value && (now - Number(recs[0].value.ts || 0) < minIntervalMs)) {
            return false;
        }
        nk.storageWrite([{
            collection: "rate_limits",
            key: bucket,
            userId: userId,
            value: { ts: now },
            permissionRead: 0,
            permissionWrite: 0
        }]);
    } catch (e) {}
    return true;
}

function defaultProfile(userId, username) {
    return {
        user_id: userId,
        username: username || "Jogador",
        level: 1,
        xp: 0,
        coins: 250,
        wins: 0,
        matches_played: 0,
        total_score: 0,
        correct_count: 0,
        wrong_count: 0,
        total_response_ms: 0,
        equipped: {
            character_id: "char_leo",
            outfit_id: "outfit_default",
            hair_id: "hair_default",
            skin_id: "skin_default",
            eye_id: "eye_default",
            glasses_id: "none",
            hat_id: "none",
            victory_anim_id: "Celebrate",
            effect_id: "fx_confetti_gold"
        },
        unlocked_items: [
            "char_leo", "char_luna", "char_rafa", "char_mika",
            "outfit_default", "hair_default", "none", "Celebrate", "fx_confetti_gold"
        ]
    };
}

function sanitizeUsername(name) {
    if (!name || typeof name !== "string") return "";
    var clean = name.trim().replace(/[^\wÀ-ÿ0-9 _-]/g, "");
    if (clean.length > 18) clean = clean.substring(0, 18);
    return clean;
}

function readOrCreateProfile(nk, userId, fallbackUsername) {
    var objs = nk.storageRead([{ collection: "player_profile", key: "profile", userId: userId }]);
    if (objs && objs.length > 0 && objs[0].value) {
        var prof = objs[0].value;
        prof.user_id = userId;
        return prof;
    }
    var account = nk.accountGetId(userId);
    var uname = fallbackUsername || (account && account.user ? account.user.username : "Jogador");
    var created = defaultProfile(userId, uname);
    nk.storageWrite([{
        collection: "player_profile",
        key: "profile",
        userId: userId,
        value: created,
        permissionRead: 2,
        permissionWrite: 0
    }]);
    return created;
}

function saveProfile(nk, userId, prof) {
    nk.storageWrite([{
        collection: "player_profile",
        key: "profile",
        userId: userId,
        value: prof,
        permissionRead: 2,
        permissionWrite: 0
    }]);
}

function generateRoomCode(nk) {
    for (var attempt = 0; attempt < 20; attempt++) {
        var code = String(Math.floor(1000 + Math.random() * 9000));
        var existing = nk.storageRead([{ collection: "room_codes", key: code, userId: SYSTEM_USER_ID }]);
        if (!existing || existing.length === 0) {
            return code;
        }
    }
    return String(Math.floor(10000 + Math.random() * 89999));
}

function writeRoomCodeRecord(nk, code, data) {
    nk.storageWrite([{
        collection: "room_codes",
        key: code,
        userId: SYSTEM_USER_ID,
        value: data,
        permissionRead: 1,
        permissionWrite: 0
    }]);
}

function deleteRoomCodeRecord(nk, code) {
    if (!code) return;
    try {
        nk.storageDelete([{ collection: "room_codes", key: code, userId: SYSTEM_USER_ID }]);
    } catch (e) {}
}

function modeSettings(mode) {
    if (mode === "duo") {
        return { mode: "duo", minPlayers: 2, maxPlayers: 2, questionCount: 8, timeLimitSec: 15 };
    }
    if (mode === "survival") {
        return { mode: "survival", minPlayers: 2, maxPlayers: 8, questionCount: 25, timeLimitSec: 15 };
    }
    if (mode === "blitz") {
        return { mode: "blitz", minPlayers: 2, maxPlayers: 4, questionCount: 5, timeLimitSec: 12 };
    }
    return { mode: "classic", minPlayers: 4, maxPlayers: 8, questionCount: 10, timeLimitSec: 15 };
}

function shuffleJsArray(arr) {
    for (var i = arr.length - 1; i > 0; i--) {
        var j = Math.floor(Math.random() * (i + 1));
        var tmp = arr[i];
        arr[i] = arr[j];
        arr[j] = tmp;
    }
    return arr;
}

function cloneQuestionWithShuffledOptions(q) {
    var copy = {};
    for (var key in q) {
        if (Object.prototype.hasOwnProperty.call(q, key)) {
            copy[key] = q[key];
        }
    }
    if (Object.prototype.toString.call(q.options) === "[object Array]" && q.options.length === 4) {
        var cIdx = typeof q.correct_index === "number" ? q.correct_index : 0;
        if (cIdx < 0 || cIdx > 3) cIdx = 0;
        var correctText = q.options[cIdx];
        var optsCopy = q.options.slice();
        shuffleJsArray(optsCopy);
        copy.options = optsCopy;
        var newIdx = optsCopy.indexOf(correctText);
        copy.correct_index = newIdx >= 0 ? newIdx : 0;
    }
    return copy;
}

function readRecentQuestionIds(nk, userId) {
    if (!userId) return [];
    try {
        var objs = nk.storageRead([{ collection: "question_history", key: "recent_ids", userId: userId }]);
        if (objs && objs.length > 0 && objs[0].value && Object.prototype.toString.call(objs[0].value.ids) === "[object Array]") {
            return objs[0].value.ids.slice();
        }
    } catch (e) {}
    return [];
}

function saveRecentQuestionIds(nk, userId, ids) {
    if (!userId) return;
    try {
        var trimmed = ids.length > 560 ? ids.slice(ids.length - 560) : ids;
        nk.storageWrite([{
            collection: "question_history",
            key: "recent_ids",
            userId: userId,
            value: { ids: trimmed },
            permissionRead: 0,
            permissionWrite: 0
        }]);
    } catch (e) {}
}

function pickSurvivalJsBucket(bucket, target1, target2, target3, maxTotal, pickedMap) {
    var lv1 = [];
    var lv2 = [];
    var lv3 = [];
    for (var i = 0; i < bucket.length; i++) {
        var q = bucket[i];
        if (pickedMap[q.id]) continue;
        var lvl = q.confusion_level || 1;
        if (lvl >= 3) lv3.push(q);
        else if (lvl === 2) lv2.push(q);
        else lv1.push(q);
    }
    shuffleJsArray(lv1);
    shuffleJsArray(lv2);
    shuffleJsArray(lv3);

    var out = [];
    var take1 = Math.min(target1, Math.min(lv1.length, maxTotal - out.length));
    for (var i1 = 0; i1 < take1; i1++) { out.push(lv1[i1]); pickedMap[lv1[i1].id] = true; }
    var take2 = Math.min(target2, Math.min(lv2.length, maxTotal - out.length));
    for (var i2 = 0; i2 < take2; i2++) { out.push(lv2[i2]); pickedMap[lv2[i2].id] = true; }
    var take3 = Math.min(target3, Math.min(lv3.length, maxTotal - out.length));
    for (var i3 = 0; i3 < take3; i3++) { out.push(lv3[i3]); pickedMap[lv3[i3].id] = true; }

    if (out.length < maxTotal) {
        var leftovers = lv1.slice(take1).concat(lv2.slice(take2), lv3.slice(take3));
        shuffleJsArray(leftovers);
        for (var j = 0; j < leftovers.length && out.length < maxTotal; j++) {
            var lq = leftovers[j];
            if (!pickedMap[lq.id]) {
                out.push(lq);
                pickedMap[lq.id] = true;
            }
        }
    }
    return out;
}

function pickMatchQuestions(nk, count, mode, category, hostUserId) {
    var allPool = getQuestions(nk);
    var pool = allPool;
    if (category && category !== "Todas") {
        var filtered = allPool.filter(function (q) { return q.category === category; });
        if (filtered.length >= Math.min(count, 5)) {
            pool = filtered;
        }
    }

    var recentIds = readRecentQuestionIds(nk, hostUserId);
    var seenMap = {};
    for (var r = 0; r < recentIds.length; r++) {
        seenMap[recentIds[r]] = true;
    }

    var unseen = [];
    var seen = [];
    for (var p = 0; p < pool.length; p++) {
        var item = pool[p];
        if (seenMap[item.id]) seen.push(item);
        else unseen.push(item);
    }

    var picked = [];
    var pickedMap = {};

    if (mode === "survival") {
        var n1 = Math.round(count * 0.50);
        var n3 = count >= 3 ? Math.max(1, Math.round(count * 0.15)) : 0;
        var n2 = Math.max(0, count - n1 - n3);

        picked = picked.concat(pickSurvivalJsBucket(unseen, n1, n2, n3, count, pickedMap));
        if (picked.length < count) {
            for (var rp = 0; rp < pool.length; rp++) {
                delete seenMap[pool[rp].id];
            }
            var got1 = 0, got2 = 0, got3 = 0;
            for (var gp = 0; gp < picked.length; gp++) {
                var gl = picked[gp].confusion_level || 1;
                if (gl >= 3) got3++;
                else if (gl === 2) got2++;
                else got1++;
            }
            picked = picked.concat(pickSurvivalJsBucket(
                seen,
                Math.max(0, n1 - got1),
                Math.max(0, n2 - got2),
                Math.max(0, n3 - got3),
                count - picked.length,
                pickedMap
            ));
        }
        picked.sort(function (a, b) {
            return (a.confusion_level || 1) - (b.confusion_level || 1);
        });
    } else {
        shuffleJsArray(unseen);
        var takeU = Math.min(count, unseen.length);
        for (var u = 0; u < takeU; u++) {
            picked.push(unseen[u]);
            pickedMap[unseen[u].id] = true;
        }
        if (picked.length < count) {
            for (var rp2 = 0; rp2 < pool.length; rp2++) {
                delete seenMap[pool[rp2].id];
            }
            shuffleJsArray(seen);
            for (var s = 0; s < seen.length && picked.length < count; s++) {
                if (!pickedMap[seen[s].id]) {
                    picked.push(seen[s]);
                    pickedMap[seen[s].id] = true;
                }
            }
        }
    }

    var nextRecent = [];
    var nextSet = {};
    for (var k = 0; k < recentIds.length; k++) {
        var rid = recentIds[k];
        if (seenMap[rid] && !nextSet[rid]) {
            nextRecent.push(rid);
            nextSet[rid] = true;
        }
    }
    var result = [];
    for (var m = 0; m < picked.length; m++) {
        var pq = picked[m];
        if (!nextSet[pq.id]) {
            nextRecent.push(pq.id);
            nextSet[pq.id] = true;
        }
        result.push(cloneQuestionWithShuffledOptions(pq));
    }
    saveRecentQuestionIds(nk, hostUserId, nextRecent);
    return result;
}

// ---------------- RPCs ----------------

function rpcGetPlayerProfile(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var body = {};
    try { body = payload ? JSON.parse(payload) : {}; } catch (e) {}
    var prof = readOrCreateProfile(nk, ctx.userId, sanitizeUsername(body.username));
    return JSON.stringify(prof);
}

function rpcUpdateLoadout(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    if (!checkRateLimit(nk, ctx.userId, "loadout", 250)) {
        return JSON.stringify({ error: "Muitas requisições. Aguarde um instante." });
    }
    var body = JSON.parse(payload || "{}");
    var prof = readOrCreateProfile(nk, ctx.userId, "");
    if (body.username) {
        var clean = sanitizeUsername(body.username);
        if (clean.length >= 2) {
            prof.username = clean;
            var acc = nk.accountGetId(ctx.userId);
            var existingHandle = acc && acc.user ? acc.user.username : null;
            nk.accountUpdateId(ctx.userId, existingHandle, clean, null, null, null, null, null);
        }
    }
    if (body.equipped && typeof body.equipped === "object") {
        var unlocked = prof.unlocked_items || [];
        var eq = prof.equipped || {};
        var keys = ["character_id", "outfit_id", "hair_id", "skin_id", "eye_id", "glasses_id", "hat_id", "victory_anim_id", "effect_id"];
        var freeSkinEyes = [
            "skin_default", "skin_fair", "skin_peach", "skin_golden", "skin_tan", "skin_deep",
            "eye_default", "eye_brown", "eye_blue", "eye_green", "eye_amber", "eye_violet", "eye_silver"
        ];
        for (var i = 0; i < keys.length; i++) {
            var k = keys[i];
            var val = body.equipped[k];
            if (typeof val === "string" && (val === "none" || unlocked.indexOf(val) !== -1 || freeSkinEyes.indexOf(val) !== -1)) {
                eq[k] = val;
            }
        }
        prof.equipped = eq;
    }
    saveProfile(nk, ctx.userId, prof);
    return JSON.stringify(prof);
}

function rpcBuyShopItem(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    if (!checkRateLimit(nk, ctx.userId, "buy", 300)) {
        return JSON.stringify({ ok: false, error: "Aguarde antes de comprar novamente." });
    }
    var body = JSON.parse(payload || "{}");
    var category = String(body.category || "");
    var itemId = String(body.item_id || "");
    var catalog = getCatalog(nk);
    var catItems = catalog[category];
    if (!catItems || !Array.isArray(catItems)) {
        return JSON.stringify({ ok: false, error: "Categoria inválida." });
    }
    var target = null;
    for (var i = 0; i < catItems.length; i++) {
        if (catItems[i].id === itemId) {
            target = catItems[i];
            break;
        }
    }
    if (!target) {
        return JSON.stringify({ ok: false, error: "Item não encontrado na loja." });
    }
    var prof = readOrCreateProfile(nk, ctx.userId, "");
    if (prof.unlocked_items.indexOf(itemId) !== -1) {
        return JSON.stringify({ ok: true, profile: prof });
    }
    var price = Number(target.price || 0);
    if (prof.coins < price) {
        return JSON.stringify({ ok: false, error: "Moedas insuficientes! Precisa de " + price + " moedas." });
    }
    prof.coins -= price;
    prof.unlocked_items.push(itemId);
    saveProfile(nk, ctx.userId, prof);
    return JSON.stringify({ ok: true, profile: prof });
}

function rpcCreateRoom(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    if (!checkRateLimit(nk, ctx.userId, "create_room", 800)) {
        return JSON.stringify({ error: "Aguarde antes de criar outra sala." });
    }
    var body = JSON.parse(payload || "{}");
    var mode = ["classic", "duo", "survival", "blitz"].indexOf(body.mode) !== -1 ? body.mode : "classic";
    var category = String(body.category || "Todas");
    var isPrivate = !!body.is_private;
    var cfg = modeSettings(mode);
    var maxPlayers = Math.min(cfg.maxPlayers, Math.max(cfg.minPlayers, Number(body.max_players || cfg.maxPlayers)));
    var code = generateRoomCode(nk);
    var prof = readOrCreateProfile(nk, ctx.userId, "");

    var matchId = nk.matchCreate(MATCH_MODULE, {
        code: code,
        mode: mode,
        category: category,
        is_private: isPrivate,
        max_players: maxPlayers,
        question_count: Number(body.question_count || 0),
        time_limit: Number(body.time_limit || 0),
        host_id: ctx.userId,
        host_name: prof.username
    });

    writeRoomCodeRecord(nk, code, {
        code: code,
        match_id: matchId,
        mode: mode,
        is_private: isPrivate,
        host_id: ctx.userId,
        host_name: prof.username,
        status: "lobby",
        player_count: 0,
        max_players: maxPlayers,
        created_at: Math.floor(Date.now() / 1000)
    });

    return JSON.stringify({ ok: true, match_id: matchId, code: code, mode: mode, is_private: isPrivate });
}

function rpcJoinRoomByCode(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var body = JSON.parse(payload || "{}");
    var code = String(body.code || "").trim().toUpperCase();
    if (!code) {
        return JSON.stringify({ ok: false, error: "Informe um código de sala." });
    }
    var recs = nk.storageRead([{ collection: "room_codes", key: code, userId: SYSTEM_USER_ID }]);
    if (!recs || recs.length === 0 || !recs[0].value) {
        return JSON.stringify({ ok: false, error: "Sala " + code + " não encontrada." });
    }
    var room = recs[0].value;
    if (room.status !== "lobby") {
        return JSON.stringify({ ok: false, error: "Esta partida já foi iniciada!" });
    }
    if (room.player_count >= room.max_players) {
        return JSON.stringify({ ok: false, error: "A sala já está lotada!" });
    }
    return JSON.stringify({
        ok: true,
        match_id: room.match_id,
        code: room.code,
        mode: room.mode,
        is_private: !!room.is_private
    });
}

function rpcListPublicRooms(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var res = nk.storageList(SYSTEM_USER_ID, "room_codes", 30, "");
    var rooms = [];
    var now = Math.floor(Date.now() / 1000);
    if (res && res.objects) {
        for (var i = 0; i < res.objects.length; i++) {
            var r = res.objects[i].value;
            if (!r) continue;
            if (now - (r.created_at || 0) > 3600) {
                deleteRoomCodeRecord(nk, r.code);
                continue;
            }
            if (!r.is_private && r.status === "lobby" && r.player_count < r.max_players) {
                rooms.push(r);
            }
        }
    }
    return JSON.stringify({ ok: true, rooms: rooms });
}

function rpcQuickMatch(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var body = JSON.parse(payload || "{}");
    var mode = ["classic", "duo", "survival", "blitz"].indexOf(body.mode) !== -1 ? body.mode : "classic";
    var res = nk.storageList(SYSTEM_USER_ID, "room_codes", 30, "");
    if (res && res.objects) {
        for (var i = 0; i < res.objects.length; i++) {
            var r = res.objects[i].value;
            if (r && !r.is_private && r.mode === mode && r.status === "lobby" && r.player_count < r.max_players && r.player_count > 0) {
                return JSON.stringify({ ok: true, match_id: r.match_id, code: r.code, mode: r.mode, is_private: false });
            }
        }
    }
    return rpcCreateRoom(ctx, logger, nk, JSON.stringify({ mode: mode, is_private: false, category: body.category || "Todas" }));
}

function rpcGetMatchHistory(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var res = nk.storageList(ctx.userId, "match_history", 25, "");
    var history = [];
    if (res && res.objects) {
        for (var i = 0; i < res.objects.length; i++) {
            if (res.objects[i].value) history.push(res.objects[i].value);
        }
    }
    history.sort(function (a, b) { return (b.finished_at || 0) - (a.finished_at || 0); });
    return JSON.stringify({ history: history });
}

function rpcGetRankings(ctx, logger, nk, payload) {
    if (!ctx.userId) throw Error("Unauthorized");
    var globalRows = [];
    try {
        var lb = nk.leaderboardRecordsList(LEADERBOARD_SCORE, [], 30, "", 0);
        if (lb && lb.records) {
            for (var i = 0; i < lb.records.length; i++) {
                var rec = lb.records[i];
                globalRows.push({
                    rank: rec.rank,
                    owner_id: rec.ownerId,
                    username: rec.username || "Jogador",
                    score: rec.score
                });
            }
        }
    } catch (e) {}

    var friendRows = [];
    try {
        var flist = nk.friendsList(ctx.userId, 50, 0, "");
        var friendIds = [ctx.userId];
        if (flist && flist.friends) {
            for (var f = 0; f < flist.friends.length; f++) {
                if (flist.friends[f].user && flist.friends[f].user.id) {
                    friendIds.push(flist.friends[f].user.id);
                }
            }
        }
        var flb = nk.leaderboardRecordsList(LEADERBOARD_SCORE, friendIds, 30, "", 0);
        if (flb && flb.ownerRecords) {
            for (var j = 0; j < flb.ownerRecords.length; j++) {
                var r2 = flb.ownerRecords[j];
                friendRows.push({
                    rank: r2.rank,
                    owner_id: r2.ownerId,
                    username: r2.username || "Jogador",
                    score: r2.score
                });
            }
        }
    } catch (e2) {}

    return JSON.stringify({ global: globalRows, friends: friendRows });
}

// ---------------- MATCH HANDLER (AUTHORITATIVE) ----------------

function serializePlayers(state) {
    var list = [];
    for (var i = 0; i < state.playerOrder.length; i++) {
        var uid = state.playerOrder[i];
        var p = state.players[uid];
        if (!p) continue;
        list.push({
            user_id: p.user_id,
            username: p.username,
            equipped: p.equipped,
            score: p.score,
            correct: p.correct,
            wrong: p.wrong,
            streak: p.streak,
            lives: p.lives,
            answered: p.answered,
            connected: p.connected
        });
    }
    return list;
}

function broadcastLobby(dispatcher, state) {
    dispatcher.broadcastMessage(OP_LOBBY_STATE, JSON.stringify({
        code: state.code,
        mode: state.mode,
        category: state.category,
        question_count: state.questionCount,
        time_limit: state.timeLimitSec,
        is_private: state.isPrivate,
        host_id: state.hostId,
        max_players: state.maxPlayers,
        players: serializePlayers(state)
    }));
}

function updateRoomDirectory(nk, state) {
    var cnt = 0;
    for (var i = 0; i < state.playerOrder.length; i++) {
        if (state.players[state.playerOrder[i]] && state.players[state.playerOrder[i]].connected) cnt++;
    }
    writeRoomCodeRecord(nk, state.code, {
        code: state.code,
        match_id: state.matchId,
        mode: state.mode,
        is_private: state.isPrivate,
        host_id: state.hostId,
        host_name: state.hostName,
        status: state.phase,
        player_count: cnt,
        max_players: state.maxPlayers,
        created_at: state.createdAt
    });
}

var BASE_ANSWER_POINTS = 100;

function comboMultiplierForStreak(streak) {
    if (streak >= 10) return 10;
    if (streak >= 5) return 5;
    if (streak >= 2) return 2;
    return 1;
}

function isAllInRound(qIdx, totalQ, mode) {
    if (mode === "survival") {
        return ((qIdx + 1) % 5) === 0;
    }
    return totalQ >= 3 && qIdx === totalQ - 1;
}

function computeRoundScore(oldScore, oldStreak, isCorrect, isSkipped, isAllIn) {
    if (isCorrect) {
        var newStreak = oldStreak + 1;
        var mult = comboMultiplierForStreak(newStreak);
        var normalGain = BASE_ANSWER_POINTS * mult;
        var newScore = oldScore + normalGain;
        if (isAllIn) {
            newScore = oldScore > 0 ? (oldScore * 2 + normalGain) : (normalGain * 2);
        }
        return {
            new_score: newScore,
            points_gained: newScore - oldScore,
            new_streak: newStreak,
            combo_mult: mult,
            zeroed: false
        };
    }
    if (isSkipped) {
        return {
            new_score: oldScore,
            points_gained: 0,
            new_streak: 0,
            combo_mult: 1,
            zeroed: false
        };
    }
    if (isAllIn) {
        return {
            new_score: 0,
            points_gained: -oldScore,
            new_streak: 0,
            combo_mult: 1,
            zeroed: true
        };
    }
    return {
        new_score: oldScore,
        points_gained: 0,
        new_streak: 0,
        combo_mult: 1,
        zeroed: false
    };
}

function startNextQuestion(dispatcher, state, tick) {
    var q = state.questions[state.currentQuestionIdx];
    state.phase = "question";
    state.questionStartTick = tick;
    var effectiveTimeSec = state.timeLimitSec || q.time_limit || 15;
    state.timeLimitTicks = effectiveTimeSec * 10;
    state.questionEndTick = tick + state.timeLimitTicks;
    state.lastTimerSyncTick = tick;

    var conf = Number(q.confusion_level || 1);
    for (var i = 0; i < state.playerOrder.length; i++) {
        var p = state.players[state.playerOrder[i]];
        p.answered = false;
        p.choiceIndex = -1;
        p.skipped = false;
        p.answerTick = 0;
        if (p.isBot && p.lives > 0) {
            p.botAnswerTick = tick + 20 + Math.floor(Math.random() * 65);
            var hitProb = Math.max(0.35, Math.min(0.90, Number(p.botSkill || 0.7) - (conf - 1) * 0.06));
            if (Math.random() < hitProb) {
                p.botPlannedChoice = q.correct_index;
            } else {
                var wrongs = [];
                for (var oi = 0; oi < 4; oi++) {
                    if (oi !== q.correct_index) wrongs.push(oi);
                }
                p.botPlannedChoice = wrongs[Math.floor(Math.random() * wrongs.length)];
            }
        }
    }

    var isAllIn = isAllInRound(state.currentQuestionIdx, state.questions.length, state.mode);
    // Send personalized question payload (without correct_index!)
    for (var j = 0; j < state.playerOrder.length; j++) {
        var pl = state.players[state.playerOrder[j]];
        if (!pl.connected || !pl.presence) continue;
        var payload = {
            question_index: state.currentQuestionIdx,
            total_questions: state.mode === "survival" ? 0 : state.questions.length,
            category: q.category,
            prompt: q.prompt,
            options: q.options,
            time_limit: effectiveTimeSec,
            lifelines_remaining: pl.lifelines,
            is_all_in: isAllIn
        };
        dispatcher.broadcastMessage(OP_QUESTION_PUSH, JSON.stringify(payload), [pl.presence]);
    }
}

function finalizeQuestion(dispatcher, state, tick) {
    state.phase = "reveal";
    state.phaseEndTick = tick + 35; // 3.5s fast reveal
    var q = state.questions[state.currentQuestionIdx];
    var correctIdx = q.correct_index;
    var isAllIn = isAllInRound(state.currentQuestionIdx, state.questions.length, state.mode);
    var results = [];

    for (var i = 0; i < state.playerOrder.length; i++) {
        var p = state.players[state.playerOrder[i]];
        var wasAlive = (p.lives > 0);
        var isCorrect = wasAlive && !p.skipped && (p.answered && p.choiceIndex === correctIdx);
        var gained = 0;
        var comboMult = 1;
        var zeroed = false;

        if (wasAlive) {
            var res = computeRoundScore(p.score, p.streak, isCorrect, p.skipped, isAllIn);
            p.score = res.new_score;
            p.streak = res.new_streak;
            gained = res.points_gained;
            comboMult = res.combo_mult;
            zeroed = res.zeroed;
            if (isCorrect) {
                p.correct += 1;
            } else if (!p.skipped) {
                p.wrong += 1;
                if (state.mode === "survival") {
                    p.lives = Math.max(0, p.lives - 1);
                }
            }
        }

        results.push({
            user_id: p.user_id,
            username: p.username,
            correct: isCorrect,
            skipped: p.skipped,
            points_gained: gained,
            total_score: p.score,
            streak: p.streak,
            combo_mult: comboMult,
            zeroed: zeroed,
            is_all_in: isAllIn,
            lives: p.lives
        });
    }

    dispatcher.broadcastMessage(OP_QUESTION_REVEAL, JSON.stringify({
        question_index: state.currentQuestionIdx,
        correct_index: correctIdx,
        correct_text: q.options[correctIdx],
        explanation: q.explanation,
        is_all_in: isAllIn,
        player_results: results
    }));
}

function getSortedStandings(state) {
    var arr = [];
    for (var i = 0; i < state.playerOrder.length; i++) {
        var p = state.players[state.playerOrder[i]];
        var avgMs = p.responseCount > 0 ? Math.round(p.totalResponseMs / p.responseCount) : 0;
        arr.push({
            user_id: p.user_id,
            username: p.username,
            equipped: p.equipped,
            score: p.score,
            correct: p.correct,
            wrong: p.wrong,
            streak: p.streak,
            lives: p.lives,
            avg_response_ms: avgMs
        });
    }
    arr.sort(function (a, b) {
        if (b.score !== a.score) return b.score - a.score;
        if (b.correct !== a.correct) return b.correct - a.correct;
        return a.avg_response_ms - b.avg_response_ms;
    });
    return arr;
}

function finishMatch(nk, logger, dispatcher, state) {
    state.phase = "podium";
    var standings = getSortedStandings(state);
    var nowSec = Math.floor(Date.now() / 1000);
    var winnerId = standings.length > 0 ? standings[0].user_id : "";

    for (var i = 0; i < standings.length; i++) {
        var st = standings[i];
        var plRef = state.players[st.user_id];
        if (plRef && plRef.isBot) continue;
        var rank = i + 1;
        var isWinner = (rank === 1);
        var xpEarned = 40 + st.correct * 15 + (isWinner ? 60 : 0);
        var coinsEarned = 25 + st.correct * 10 + (isWinner ? 50 : 0);

        try {
            var prof = readOrCreateProfile(nk, st.user_id, st.username);
            prof.xp += xpEarned;
            while (prof.xp >= prof.level * 200) {
                prof.xp -= prof.level * 200;
                prof.level += 1;
            }
            prof.coins += coinsEarned;
            prof.matches_played += 1;
            if (isWinner) prof.wins += 1;
            prof.total_score += st.score;
            prof.correct_count += st.correct;
            prof.wrong_count += st.wrong;
            saveProfile(nk, st.user_id, prof);

            nk.storageWrite([{
                collection: "match_history",
                key: "m_" + nowSec + "_" + state.code,
                userId: st.user_id,
                value: {
                    match_id: state.matchId,
                    mode: state.mode,
                    finished_at: nowSec,
                    player_count: standings.length,
                    rank: rank,
                    score: st.score,
                    correct: st.correct,
                    wrong: st.wrong,
                    avg_response_ms: st.avg_response_ms,
                    xp_earned: xpEarned,
                    coins_earned: coinsEarned,
                    standings: standings.map(function (x, idx) {
                        return { username: x.username, score: x.score, rank: idx + 1 };
                    })
                },
                permissionRead: 1,
                permissionWrite: 0
            }]);

            if (st.score > 0) {
                nk.leaderboardRecordWrite(LEADERBOARD_SCORE, st.user_id, st.username, st.score, 0, {});
            }
        } catch (e) {
            logger.error("Failed persisting player stats for " + st.user_id + ": " + e);
        }

        var pl = state.players[st.user_id];
        if (pl && pl.connected && pl.presence) {
            dispatcher.broadcastMessage(OP_MATCH_ENDED, JSON.stringify({
                mode: state.mode,
                is_training: false,
                standings: standings,
                xp_earned: xpEarned,
                coins_earned: coinsEarned
            }), [pl.presence]);
        }
    }

    try {
        nk.sqlExec(
            "INSERT INTO super_quiz.audit_matches (match_id, room_code, mode, player_count, winner_user_id) VALUES ($1, $2, $3, $4, $5) ON CONFLICT (match_id) DO NOTHING",
            [state.matchId, state.code, state.mode, standings.length, winnerId]
        );
    } catch (e2) {}
    deleteRoomCodeRecord(nk, state.code);
}

var matchInit = function (ctx, logger, nk, params) {
    var mode = params.mode || "classic";
    var cfg = modeSettings(mode);
    var customQ = Number(params.question_count || 0);
    var customT = Number(params.time_limit || 0);
    var state = {
        matchId: ctx.matchId,
        code: params.code || "0000",
        mode: mode,
        category: params.category || "Todas",
        isPrivate: !!params.is_private,
        minPlayers: cfg.minPlayers,
        maxPlayers: params.max_players || cfg.maxPlayers,
        questionCount: (customQ >= 3 && customQ <= 30) ? customQ : cfg.questionCount,
        timeLimitSec: (customT >= 8 && customT <= 45) ? customT : cfg.timeLimitSec,
        hostId: params.host_id || "",
        hostName: params.host_name || "Anfitrião",
        createdAt: Math.floor(Date.now() / 1000),
        phase: "lobby",
        players: {},
        playerOrder: [],
        questions: [],
        currentQuestionIdx: 0,
        questionStartTick: 0,
        questionEndTick: 0,
        timeLimitTicks: 150,
        lastTimerSyncTick: 0,
        phaseEndTick: 0,
        emptyTicks: 0,
        dirtyLobby: false,
        rejoinQueue: []
    };
    return { state: state, tickRate: 10, label: JSON.stringify({ code: state.code, mode: mode }) };
};

var matchJoinAttempt = function (ctx, logger, nk, dispatcher, tick, state, presence, metadata) {
    var existing = state.players[presence.userId];
    if (existing) {
        return { state: state, accept: true };
    }
    if (state.phase !== "lobby") {
        return { state: state, accept: false, rejectMessage: "Esta partida já está em andamento!" };
    }
    if (state.playerOrder.length >= state.maxPlayers) {
        return { state: state, accept: false, rejectMessage: "Sala lotada!" };
    }
    return { state: state, accept: true };
};

var matchJoin = function (ctx, logger, nk, dispatcher, tick, state, presences) {
    for (var i = 0; i < presences.length; i++) {
        var pres = presences[i];
        var existing = state.players[pres.userId];
        if (existing) {
            existing.connected = true;
            existing.presence = pres;
            dispatcher.broadcastMessage(OP_PLAYER_CONNECTION, JSON.stringify({
                user_id: pres.userId,
                connected: true,
                players: serializePlayers(state)
            }));
            if (state.phase === "question") {
                state.rejoinQueue.push({ user_id: pres.userId, presence: pres });
            }
        } else {
            var prof = readOrCreateProfile(nk, pres.userId, pres.username);
            state.players[pres.userId] = {
                user_id: pres.userId,
                username: prof.username || pres.username,
                equipped: prof.equipped || {},
                presence: pres,
                connected: true,
                score: 0,
                correct: 0,
                wrong: 0,
                streak: 0,
                lives: 3,
                answered: false,
                choiceIndex: -1,
                skipped: false,
                answerTick: 0,
                totalResponseMs: 0,
                responseCount: 0,
                lifelines: { "5050": 1, "audience": 1, "skip": 1 }
            };
            state.playerOrder.push(pres.userId);
            if (!state.hostId) {
                state.hostId = pres.userId;
                state.hostName = prof.username;
            }
        }
    }
    state.emptyTicks = 0;
    if (state.phase === "lobby") {
        updateRoomDirectory(nk, state);
        state.dirtyLobby = true;
    }
    return { state: state };
};

var matchLeave = function (ctx, logger, nk, dispatcher, tick, state, presences) {
    for (var i = 0; i < presences.length; i++) {
        var uid = presences[i].userId;
        var p = state.players[uid];
        if (!p) continue;
        if (state.phase === "lobby") {
            delete state.players[uid];
            state.playerOrder = state.playerOrder.filter(function (id) { return id !== uid; });
            if (state.hostId === uid && state.playerOrder.length > 0) {
                state.hostId = state.playerOrder[0];
                state.hostName = state.players[state.hostId].username;
            }
        } else {
            p.connected = false;
            p.presence = null;
            dispatcher.broadcastMessage(OP_PLAYER_CONNECTION, JSON.stringify({
                user_id: uid,
                connected: false,
                players: serializePlayers(state)
            }));
        }
    }
    if (state.phase === "lobby") {
        if (state.playerOrder.length === 0) {
            deleteRoomCodeRecord(nk, state.code);
            return null;
        }
        updateRoomDirectory(nk, state);
        state.dirtyLobby = true;
    }
    return { state: state };
};

var matchLoop = function (ctx, logger, nk, dispatcher, tick, state, messages) {
    if (state.dirtyLobby && state.phase === "lobby") {
        state.dirtyLobby = false;
        broadcastLobby(dispatcher, state);
    }
    if (state.rejoinQueue && state.rejoinQueue.length > 0) {
        while (state.rejoinQueue.length > 0) {
            var rj = state.rejoinQueue.shift();
            var rpl = state.players[rj.user_id];
            if (rpl && rpl.connected && state.phase === "question") {
                var rq = state.questions[state.currentQuestionIdx];
                dispatcher.broadcastMessage(OP_QUESTION_PUSH, JSON.stringify({
                    question_index: state.currentQuestionIdx,
                    total_questions: state.mode === "survival" ? 0 : state.questions.length,
                    category: rq.category,
                    prompt: rq.prompt,
                    options: rq.options,
                    time_limit: rq.time_limit || state.timeLimitSec,
                    lifelines_remaining: rpl.lifelines
                }), [rj.presence]);
            }
        }
    }
    var connectedCount = 0;
    for (var c = 0; c < state.playerOrder.length; c++) {
        var cp = state.players[state.playerOrder[c]];
        if (!cp.isBot && cp.connected) connectedCount++;
    }
    if (connectedCount === 0) {
        state.emptyTicks += 1;
        if (state.emptyTicks > 300) {
            deleteRoomCodeRecord(nk, state.code);
            return null;
        }
    } else {
        state.emptyTicks = 0;
    }

    for (var i = 0; i < messages.length; i++) {
        var m = messages[i];
        var uid = m.sender.userId;
        var player = state.players[uid];
        if (!player) continue;
        var data = {};
        try {
            var str = nk.binaryToString(m.data);
            if (str) data = JSON.parse(str);
        } catch (e) { continue; }

        if (m.opCode === OP_UPDATE_LOADOUT && state.phase === "lobby") {
            if (data.equipped && typeof data.equipped === "object") {
                player.equipped = data.equipped;
            }
            if (data.username) {
                var clean = sanitizeUsername(data.username);
                if (clean.length >= 2) player.username = clean;
            }
            broadcastLobby(dispatcher, state);
        } else if (m.opCode === OP_PLAYER_REACTION) {
            var allowedAnims = ["Celebrate", "Confused", "Surprise", "Sad"];
            var anim = allowedAnims.indexOf(data.anim) !== -1 ? data.anim : "Celebrate";
            dispatcher.broadcastMessage(OP_PLAYER_REACTION, JSON.stringify({ user_id: uid, anim: anim }));
        } else if (m.opCode === OP_FILL_BOTS && state.phase === "lobby") {
            if (uid !== state.hostId) {
                dispatcher.broadcastMessage(OP_ERROR_NOTICE, JSON.stringify({ message: "Apenas o anfitrião pode adicionar bots!" }), [m.sender]);
                continue;
            }
            var targetTotal = Math.min(state.maxPlayers, Math.max(state.minPlayers, Number(data.target_count || 4)));
            for (var bi = 0; bi < BOT_ROSTER.length && state.playerOrder.length < targetTotal; bi++) {
                var bt = BOT_ROSTER[bi];
                if (state.players[bt.id]) continue;
                state.players[bt.id] = {
                    user_id: bt.id,
                    username: bt.username,
                    equipped: bt.equipped,
                    presence: null,
                    isBot: true,
                    botSkill: bt.skill,
                    botAnswerTick: 0,
                    botPlannedChoice: 0,
                    connected: true,
                    score: 0,
                    correct: 0,
                    wrong: 0,
                    streak: 0,
                    lives: 3,
                    answered: false,
                    choiceIndex: -1,
                    skipped: false,
                    answerTick: 0,
                    totalResponseMs: 0,
                    responseCount: 0,
                    lifelines: { "5050": 1, "audience": 1, "skip": 1 }
                };
                state.playerOrder.push(bt.id);
            }
            updateRoomDirectory(nk, state);
            broadcastLobby(dispatcher, state);
        } else if (m.opCode === OP_UPDATE_MATCH_SETTINGS && state.phase === "lobby") {
            if (uid !== state.hostId) {
                dispatcher.broadcastMessage(OP_ERROR_NOTICE, JSON.stringify({ message: "Apenas o anfitrião pode alterar as configurações da sala!" }), [m.sender]);
                continue;
            }
            if (data.mode && ["classic", "duo", "survival", "blitz"].indexOf(data.mode) !== -1) {
                state.mode = data.mode;
                var newCfg = modeSettings(state.mode);
                state.minPlayers = newCfg.minPlayers;
                if (state.mode === "duo") {
                    state.maxPlayers = 2;
                }
                if (!data.question_count) state.questionCount = newCfg.questionCount;
                if (!data.time_limit) state.timeLimitSec = newCfg.timeLimitSec;
            }
            if (data.category && typeof data.category === "string") {
                state.category = data.category;
            }
            if (data.question_count) {
                var qc = Number(data.question_count);
                if (qc >= 3 && qc <= 30) state.questionCount = qc;
            }
            if (data.time_limit) {
                var tl = Number(data.time_limit);
                if (tl >= 8 && tl <= 45) state.timeLimitSec = tl;
            }
            if (data.max_players) {
                var mp = Number(data.max_players);
                if (mp >= state.minPlayers && mp <= 8) state.maxPlayers = mp;
            }
            if (typeof data.is_private === "boolean") {
                state.isPrivate = data.is_private;
            }
            updateRoomDirectory(nk, state);
            broadcastLobby(dispatcher, state);
        } else if (m.opCode === OP_START_MATCH && state.phase === "lobby") {
            if (uid !== state.hostId) {
                dispatcher.broadcastMessage(OP_ERROR_NOTICE, JSON.stringify({ message: "Apenas o anfitrião pode iniciar!" }), [m.sender]);
                continue;
            }
            if (state.playerOrder.length < state.minPlayers) {
                dispatcher.broadcastMessage(OP_ERROR_NOTICE, JSON.stringify({
                    message: "São necessários pelo menos " + state.minPlayers + " jogadores neste modo."
                }), [m.sender]);
                continue;
            }
            state.questions = pickMatchQuestions(nk, state.questionCount, state.mode, state.category, state.hostId);
            state.currentQuestionIdx = 0;
            state.phase = "starting";
            updateRoomDirectory(nk, state);
            dispatcher.broadcastMessage(OP_MATCH_STARTED, JSON.stringify({
                mode: state.mode,
                total_questions: state.questions.length,
                players: serializePlayers(state)
            }));
            startNextQuestion(dispatcher, state, tick);
        } else if (m.opCode === OP_SUBMIT_ANSWER && state.phase === "question") {
            var qIdx = Number(data.question_index);
            var choiceIdx = Number(data.choice_index);
            if (qIdx !== state.currentQuestionIdx || player.answered || player.lives <= 0) continue;
            if ([0, 1, 2, 3].indexOf(choiceIdx) === -1) continue;
            player.answered = true;
            player.choiceIndex = choiceIdx;
            player.answerTick = tick;
            var elapsedMs = Math.max(100, (tick - state.questionStartTick) * 100);
            player.totalResponseMs += elapsedMs;
            player.responseCount += 1;
            dispatcher.broadcastMessage(OP_ANSWER_LOCKED, JSON.stringify({ choice_index: choiceIdx }), [m.sender]);
            dispatcher.broadcastMessage(OP_PLAYER_CONNECTION, JSON.stringify({
                user_id: uid,
                connected: true,
                players: serializePlayers(state)
            }));
        } else if (m.opCode === OP_USE_LIFELINE && state.phase === "question") {
            var lIdx = Number(data.question_index);
            var lType = String(data.lifeline || "");
            if (lIdx !== state.currentQuestionIdx || player.answered || player.lives <= 0) continue;
            if (!player.lifelines[lType] || player.lifelines[lType] <= 0) {
                dispatcher.broadcastMessage(OP_ERROR_NOTICE, JSON.stringify({ message: "Ajuda esgotada!" }), [m.sender]);
                continue;
            }
            player.lifelines[lType] -= 1;
            var curQ = state.questions[state.currentQuestionIdx];
            if (lType === "5050") {
                var wrongs = [];
                for (var optI = 0; optI < 4; optI++) {
                    if (optI !== curQ.correct_index) wrongs.push(optI);
                }
                wrongs.sort(function () { return Math.random() - 0.5; });
                dispatcher.broadcastMessage(OP_LIFELINE_RESULT, JSON.stringify({
                    lifeline: "5050",
                    removed_indices: wrongs.slice(0, 2),
                    lifelines_remaining: player.lifelines
                }), [m.sender]);
            } else if (lType === "audience") {
                var votes = [10, 10, 10, 10];
                votes[curQ.correct_index] = 64;
                votes[(curQ.correct_index + 1) % 4] = 16;
                dispatcher.broadcastMessage(OP_LIFELINE_RESULT, JSON.stringify({
                    lifeline: "audience",
                    votes: votes,
                    lifelines_remaining: player.lifelines
                }), [m.sender]);
            } else if (lType === "skip") {
                player.answered = true;
                player.skipped = true;
                dispatcher.broadcastMessage(OP_LIFELINE_RESULT, JSON.stringify({
                    lifeline: "skip",
                    lifelines_remaining: player.lifelines
                }), [m.sender]);
                dispatcher.broadcastMessage(OP_PLAYER_CONNECTION, JSON.stringify({
                    user_id: uid,
                    connected: true,
                    players: serializePlayers(state)
                }));
            }
        } else if (m.opCode === OP_PLAY_AGAIN && state.phase === "podium") {
            state.phase = "lobby";
            state.currentQuestionIdx = 0;
            for (var r = 0; r < state.playerOrder.length; r++) {
                var rp = state.players[state.playerOrder[r]];
                rp.score = 0;
                rp.correct = 0;
                rp.wrong = 0;
                rp.streak = 0;
                rp.lives = 3;
                rp.answered = false;
                rp.totalResponseMs = 0;
                rp.responseCount = 0;
                rp.lifelines = { "5050": 1, "audience": 1, "skip": 1 };
            }
            updateRoomDirectory(nk, state);
            broadcastLobby(dispatcher, state);
        }
    }

    if (state.phase === "question") {
        var aliveHumans = 0;
        var answeredHumans = 0;
        for (var h = 0; h < state.playerOrder.length; h++) {
            var hp = state.players[state.playerOrder[h]];
            if (!hp.isBot && hp.connected && hp.lives > 0) {
                aliveHumans++;
                if (hp.answered) answeredHumans++;
            }
        }
        var allHumansAnswered = (aliveHumans > 0 && answeredHumans >= aliveHumans);
        var botJustAnswered = false;
        for (var bIdx = 0; bIdx < state.playerOrder.length; bIdx++) {
            var bp = state.players[state.playerOrder[bIdx]];
            if (bp.isBot && bp.lives > 0 && !bp.answered && (tick >= bp.botAnswerTick || allHumansAnswered)) {
                bp.answered = true;
                bp.choiceIndex = bp.botPlannedChoice;
                bp.answerTick = tick;
                var bElapsedMs = Math.max(100, (tick - state.questionStartTick) * 100);
                bp.totalResponseMs += bElapsedMs;
                bp.responseCount += 1;
                botJustAnswered = true;
            }
        }
        if (botJustAnswered) {
            dispatcher.broadcastMessage(OP_PLAYER_CONNECTION, JSON.stringify({
                user_id: "",
                connected: true,
                players: serializePlayers(state)
            }));
        }
        var aliveConnected = 0;
        var answeredAlive = 0;
        for (var k = 0; k < state.playerOrder.length; k++) {
            var qp = state.players[state.playerOrder[k]];
            if (qp.connected && qp.lives > 0) {
                aliveConnected++;
                if (qp.answered) answeredAlive++;
            }
        }
        if (tick - state.lastTimerSyncTick >= 5) {
            state.lastTimerSyncTick = tick;
            var leftSec = Math.max(0, (state.questionEndTick - tick) / 10.0);
            dispatcher.broadcastMessage(OP_TIMER_SYNC, JSON.stringify({
                time_left: leftSec,
                max_time: state.timeLimitTicks / 10.0,
                answered_count: answeredAlive,
                total_players: Math.max(aliveConnected, 1)
            }));
        }
        if ((aliveConnected > 0 && answeredAlive >= aliveConnected) || tick >= state.questionEndTick) {
            finalizeQuestion(dispatcher, state, tick);
        }
    } else if (state.phase === "reveal" && tick >= state.phaseEndTick) {
        state.phase = "scoreboard";
        state.phaseEndTick = tick + 26; // 2.6s fast scoreboard
        dispatcher.broadcastMessage(OP_ROUND_SCOREBOARD, JSON.stringify({
            question_index: state.currentQuestionIdx,
            total_questions: state.mode === "survival" ? 0 : state.questions.length,
            standings: getSortedStandings(state)
        }));
    } else if (state.phase === "scoreboard" && tick >= state.phaseEndTick) {
        var alivePlayers = 0;
        for (var s = 0; s < state.playerOrder.length; s++) {
            if (state.players[state.playerOrder[s]].lives > 0) alivePlayers++;
        }
        var endBySurvival = (state.mode === "survival" && state.playerOrder.length > 1 && alivePlayers <= 1);
        var endByQuestions = (state.currentQuestionIdx + 1 >= state.questions.length);
        if (endBySurvival || endByQuestions || alivePlayers === 0) {
            finishMatch(nk, logger, dispatcher, state);
        } else {
            state.currentQuestionIdx += 1;
            startNextQuestion(dispatcher, state, tick);
        }
    }

    return { state: state };
};

var matchTerminate = function (ctx, logger, nk, dispatcher, tick, state, graceSeconds) {
    deleteRoomCodeRecord(nk, state.code);
    return { state: state };
};

var matchSignal = function (ctx, logger, nk, dispatcher, tick, state, data) {
    return { state: state, data: "" };
};

function InitModule(ctx, logger, nk, initializer) {
    var qs = getQuestions(nk);
    logger.info("Verified %d questions for SUPER QUIZ.", qs.length);
    try {
        nk.leaderboardCreate(LEADERBOARD_SCORE, true, "descending", "increment", "", {});
    } catch (e) {
        logger.info("Leaderboard init note: " + e);
    }

    initializer.registerRpc("get_player_profile", rpcGetPlayerProfile);
    initializer.registerRpc("update_loadout", rpcUpdateLoadout);
    initializer.registerRpc("buy_shop_item", rpcBuyShopItem);
    initializer.registerRpc("create_room", rpcCreateRoom);
    initializer.registerRpc("join_room_by_code", rpcJoinRoomByCode);
    initializer.registerRpc("list_public_rooms", rpcListPublicRooms);
    initializer.registerRpc("quick_match", rpcQuickMatch);
    initializer.registerRpc("get_match_history", rpcGetMatchHistory);
    initializer.registerRpc("get_rankings", rpcGetRankings);

    initializer.registerMatch(MATCH_MODULE, {
        matchInit: matchInit,
        matchJoinAttempt: matchJoinAttempt,
        matchJoin: matchJoin,
        matchLeave: matchLeave,
        matchLoop: matchLoop,
        matchTerminate: matchTerminate,
        matchSignal: matchSignal
    });

    logger.info("SUPER QUIZ Nakama authoritative module initialized!");
}
