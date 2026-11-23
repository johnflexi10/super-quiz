class_name HostLines
extends RefCounted

## Repertório variado de falas do apresentador Léo (engraçadas, empolgação, tensão e provocações).

static var _last_idx: Dictionary = {}

static func _pick(key: String, pool: Array) -> Variant:
	if pool.is_empty():
		return ""
	if pool.size() == 1:
		return pool[0]
	var prev := int(_last_idx.get(key, -1))
	var idx := randi() % pool.size()
	if idx == prev:
		idx = (idx + 1 + (randi() % (pool.size() - 1))) % pool.size()
	_last_idx[key] = idx
	return pool[idx]

static func welcome(uname: String) -> String:
	var n := uname if not uname.strip_edges().is_empty() else "jogador"
	var pool := [
		"Bem-vindo ao Super Quiz, %s! Perguntas fáceis com respostas bem enroladas!",
		"Olha quem pisou no palco! Fala, %s! Quero ver escapar das pegadinhas hoje!",
		"Luzes, câmera e... %s no comando! Bora ver se o cérebro acordou afiado!",
		"Aê, %s! Chegou a hora de brilhar no palco — ou cair numa pegadinha épica!",
		"Segura a emoção, %s! O palco do Super Quiz tá pronto pra testar seu reflexo!",
		"Salve, %s! Hoje tem pergunta moleza, resposta malandra e muita disputa!",
	]
	return String(_pick("welcome", pool)) % n

static func hero_tap() -> Array:
	# [texto, animação]
	var pool := [
		["Opa, sem cócegas! Guarda esse reflexo pro botão da resposta!", "Surprise"],
		["Vai ficar só me cutucando ou vai subir no palco pra jogar logo?", "Confused"],
		["Aqui a pergunta é fácil, difícil é não se enrolar na resposta!", "Present"],
		["Confiança tá em dia, mas será que o cérebro já tomou café?", "Confused"],
		["Capricha no dedo rápido porque o relógio aqui não perdoa ninguém!", "Celebrate"],
		["Tô de olho em você, hein! Hoje eu caprichei nas pegadinhas!", "Present"],
		["Toca em JOGAR logo! A plateia já tá gritando seu nome!", "Excited"],
		["Se errar pergunta fácil hoje, eu vou zoar no microfone, aviso logo!", "Surprise"],
	]
	return _pick("hero_tap", pool) as Array

static func daily_bonus() -> Array:
	# [balão, tts]
	var pool := [
		["Bônus diário de 100 moedas garantido! Vai lá ostentar na Loja!", "Bônus diário de cem moedas garantido! Vai lá ostentar na Loja!"],
		["Caiu 100 moedas na conta! Já dá pra dar um trato nesse visual!", "Caiu cem moedas na conta! Já dá pra dar um trato nesse visual!"],
		["Mais 100 moedas no bolso! Quem chega cedo sempre sai na frente!", "Mais cem moedas no bolso! Quem chega cedo sempre sai na frente!"],
		["100 moedas fresquinhas! Aproveita pra equipar um óculos ou chapéu VIP!", "Cem moedas fresquinhas! Aproveita pra equipar um óculos ou chapéu VIP!"],
	]
	return _pick("daily", pool) as Array

static func lobby_open() -> String:
	var pool := [
		"Sala aberta! Escolham o visual e preparem os dedos!",
		"Atenção, competidores! Aqueçam os neurônios que o show já vai começar!",
		"Palco liberado! Quero ver quem vai mandar bem e quem vai cair na pegadinha!",
		"Todo mundo bonito nos pedestais! Agora é só apertar INICIAR e segurar o coração!",
		"Plateia animada, holofotes acesos! Quem tá com medo pode fingir que não!",
		"Bora lá! Quem errar a primeira pergunta já começa tomando pressão!",
	]
	return String(_pick("lobby", pool))

static func question_intro(q_num: int, total_q: int, cat: String, mode: String) -> Array:
	# [balão, animação]
	if q_num == 1:
		var first_pool := [
			["VALENDO! Primeira rodada em %s! Quero ver quem larga na frente!" % cat, "Excited"],
			["Começou o Super Quiz! Abrindo com %s — sem tremer no primeiro clique!" % cat, "Celebrate"],
			["Luzes no telão! Primeira pergunta de %s — mostra pra que veio!" % cat, "Present"],
			["Abriu a porteira em %s! Calma que a primeira é só pra aquecer... será?" % cat, "Surprise"],
		]
		return _pick("q_first", first_pool) as Array

	if total_q > 1 and q_num >= total_q:
		var last_pool := [
			["ÚLTIMA PERGUNTA! %s valendo o tudo ou nada no palco!" % cat, "Surprise"],
			["RETA FINAL! Última chance em %s — quem vacilar agora perde o pódio!" % cat, "Excited"],
			["MOMENTO DECISIVO! Última rodada de %s — segura o coração!" % cat, "Surprise"],
			["A SAIDEIRA! Última pergunta em %s — agora é glória ou drama!" % cat, "Celebrate"],
		]
		return _pick("q_last", last_pool) as Array

	if mode == "duo":
		var duo_pool := [
			["DUELO 1 CONTRA 1 em %s! Olho no olho no palco!" % cat, "Excited"],
			["MODO DUO em %s! Só um sai rindo dessa rodada!" % cat, "Surprise"],
			["Frente a frente em %s! Quem piscar primeiro perde!" % cat, "Present"],
			["Clima de revanche no DUO de %s! Quero ver quem crava mais rápido!" % cat, "Celebrate"],
		]
		return _pick("q_duo", duo_pool) as Array

	if mode == "blitz":
		var blitz_pool := [
			["MODO BLITZ em %s! Piscou, perdeu o tempo!" % cat, "Excited"],
			["VELOCIDADE MÁXIMA em %s! Dedo no gatilho!" % cat, "Surprise"],
			["Corre que o relógio tá voando! %s no telão!" % cat, "Excited"],
			["Ritmo frenético em %s! Quem pensar demais fica pra trás!" % cat, "Present"],
		]
		return _pick("q_blitz", blitz_pool) as Array

	if mode == "survival":
		var surv_pool := [
			["SOBREVIVÊNCIA em %s! Um erro aqui custa uma vida!" % cat, "Surprise"],
			["Clima tenso em %s! Protejam essas vidas no palco!" % cat, "Confused"],
			["Arena em chamas com %s! Quem vai sobreviver a essa?" % cat, "Present"],
			["Sem margem pra vacilo em %s! Lê com calma antes de clicar!" % cat, "Surprise"],
		]
		return _pick("q_surv", surv_pool) as Array

	var normal_pool := [
		["Valendo em %s! Atenção total no telão!" % cat, "Present"],
		["Lá vem %s! Parece fácil, mas lê as opções direitinho, hein!" % cat, "Confused"],
		["Olha essa de %s! Quero ver quem não cai na pegadinha!" % cat, "Present"],
		["Rodada %d em %s! Quem confia no taco já prepara o clique!" % [q_num, cat], "Celebrate"],
		["Chegou %s! O relógio tá rodando e a plateia tá de olho!" % cat, "Excited"],
		["Presta atenção em %s! Essa tem cara de fácil, mas engana muita gente!" % cat, "Surprise"],
		["Bora de %s! Mostra quem manda nessa categoria!" % cat, "Present"],
		["Tela acesa com %s! Não deixa a pressão subir à cabeça!" % cat, "Celebrate"],
	]
	return _pick("q_norm", normal_pool) as Array

static func countdown_tension() -> Array:
	# Disparado nos últimos 5s quando o jogador ainda não respondeu: [balão, tts]
	var pool := [
		["CINCO SEGUNDOS! Vai clicar ou vai congelar no palco?!", "Cinco segundos! Vai clicar ou vai congelar no palco?"],
		["O relógio tá gritando! Escolhe logo antes que zere!", "O relógio tá gritando! Escolhe logo antes que zere!"],
		["Tic-tac! A pressão bateu forte agora, hein?!", "Tic tac! A pressão bateu forte agora, hein?"],
		["Últimos segundos! Respira fundo e aperta esse botão!", "Últimos segundos! Respira fundo e aperta esse botão!"],
		["TEMPO ACABANDO! Se não clicar, é zero redondo!", "Tempo acabando! Se não clicar, é zero redondo!"],
	]
	return _pick("tension", pool) as Array

static func lifeline_5050() -> Array:
	var pool := [
		["Pediu socorro pro 50:50! Cortei duas erradas pra dar uma moral!", "Pediu socorro pro cinquenta a cinquenta! Cortei duas erradas pra dar uma moral!"],
		["50:50 na área! Agora ficou metade mais fácil — sem desculpa, hein!", "Cinquenta a cinquenta na área! Agora ficou metade mais fácil — sem desculpa, hein!"],
		["Cortei duas furadas! Se errar agora eu vou rir, combinado?", "Cortei duas furadas! Se errar agora eu vou rir, combinado?"],
		["Zás! Duas erradas eliminadas! Agora é cara ou coroa com estilo!", "Duas erradas eliminadas! Agora é cara ou coroa com estilo!"],
	]
	return _pick("l5050", pool) as Array

static func lifeline_audience() -> Array:
	var pool := [
		["Bateu a dúvida, né? Vamos ver se a plateia salva ou afunda!", "Bateu a dúvida, né? Vamos ver se a plateia salva ou afunda!"],
		["Alô, plateia! Mostrem nos gráficos se vocês sabem mesmo!", "Alô, plateia! Mostrem nos gráficos se vocês sabem mesmo!"],
		["Hora do palpite da galera! Mas ó: a plateia às vezes trola, hein!", "Hora do palpite da galera! Mas olha: a plateia às vezes trola, hein!"],
		["Vamos ouvir a voz do povo! Confia na maioria ou vai contra tudo?", "Vamos ouvir a voz do povo! Confia na maioria ou vai contra tudo?"],
	]
	return _pick("laud", pool) as Array

static func lifeline_skip() -> Array:
	var pool := [
		["Fugiu dessa de fininho! Bora pra próxima antes que eu conte pra plateia!", "Fugiu dessa de fininho! Bora pra próxima antes que eu conte pra plateia!"],
		["Pulou fora! Estratégia de mestre ou medinho da pegadinha?", "Pulou fora! Estratégia de mestre ou medinho da pegadinha?"],
		["Passou a vez! Vamos ver se a próxima vem mais amiga!", "Passou a vez! Vamos ver se a próxima vem mais amiga!"],
		["Deu aquele olé na pergunta! Próxima na tela!", "Deu aquele olé na pergunta! Próxima na tela!"],
	]
	return _pick("lskip", pool) as Array

static func reveal_line(correct: bool, skipped: bool, c_text: String, streak: int, lives: int, mode: String, combo_mult: int = 1, is_all_in: bool = false, zeroed: bool = false) -> Array:
	# [texto, animação] — frases de efeito curtas e rápidas (sem ler explicação longa)
	var _unused_c := c_text
	if is_all_in and correct:
		var allin_win := [
			["VALENDO TUDO! Acertou e dobrou a banca!", "Celebrate"],
			["TUDO OU NADA! Cravou e dobrou o placar!", "Excited"],
			["MANDOU DEMAIS no Valendo Tudo!", "Celebrate"],
		]
		return _pick("rev_allin_win", allin_win) as Array

	if is_all_in and zeroed:
		var allin_zero := [
			["VALENDO TUDO! E zerou a pontuação!", "Defeat"],
			["TUDO OU NADA! Ai, zerou o placar!", "Sad"],
			["Que drama! Errou no Valendo Tudo e zerou!", "Surprise"],
		]
		return _pick("rev_allin_zero", allin_zero) as Array

	if correct:
		if combo_mult >= 10:
			var c10_pool := [
				["COMBO DEZ VEZES! Lenda no palco!", "Excited"],
				["DEZ VEZES! Ninguém segura esse gênio!", "Celebrate"],
				["COMBO MÁXIMO! Espetacular!", "Excited"],
			]
			return _pick("rev_c10", c10_pool) as Array
		if combo_mult >= 5:
			var c5_pool := [
				["COMBO CINCO VEZES! Pegando fogo!", "Excited"],
				["CINCO VEZES! Tá imparável!", "Celebrate"],
				["COMBO 5X! Sequência absurda!", "Excited"],
			]
			return _pick("rev_c5", c5_pool) as Array
		if combo_mult >= 2:
			var c2_pool := [
				["COMBO DOIS VEZES! Boa sequência!", "Celebrate"],
				["DOBROU! Combo dois vezes no placar!", "Excited"],
				["COMBO 2X! Pegando o ritmo!", "Celebrate"],
			]
			return _pick("rev_c2", c2_pool) as Array
		var win_pool := [
			["Acertou!", "Celebrate"],
			["Na mosca!", "Celebrate"],
			["Acertou em cheio!", "Excited"],
			["Mandou bem demais!", "Present"],
			["Boa demais!", "Celebrate"],
			["Cravou!", "Excited"],
			["Show de bola!", "Present"],
		]
		return _pick("rev_win", win_pool) as Array

	if skipped:
		var skip_pool := [
			["Pulou essa!", "Surprise"],
			["Passou a vez!", "Present"],
			["Fugiu da raia!", "Confused"],
			["Migué estratégico!", "Surprise"],
		]
		return _pick("rev_skip", skip_pool) as Array

	if mode == "survival" and lives <= 0:
		var elim_pool := [
			["Fim da linha! Eliminado!", "Defeat"],
			["Zerou as vidas! Caiu lutando!", "Sad"],
		]
		return _pick("rev_elim", elim_pool) as Array

	if mode == "survival" and lives == 1:
		var danger_pool := [
			["Cuidado! Última vida!", "Surprise"],
			["Por um fio! Só resta uma vida!", "Confused"],
		]
		return _pick("rev_danger", danger_pool) as Array

	var miss_pool := [
		["Você errou!", "Sad"],
		["Foi quase lá!", "Surprise"],
		["Passou raspando!", "Confused"],
		["Na trave!", "Sad"],
		["Caiu na pegadinha!", "Surprise"],
		["Essa passou raspando!", "Confused"],
		["Ih, não foi dessa vez!", "Sad"],
		["Quase, hein?!", "Present"],
		["Escorregou nessa!", "Confused"],
	]
	return _pick("rev_miss", miss_pool) as Array

static func scoreboard_line(standings: Array, q_done: int, total_q: int) -> String:
	if standings.is_empty():
		return ""
	var leader_name := PlayerNameplateCard.clean_player_name(String(standings[0].get("username", "Líder")))
	var leader_pts := int(standings[0].get("score", 0))
	var gap := 999
	if standings.size() >= 2:
		gap = leader_pts - int(standings[1].get("score", 0))

	if total_q > 0 and q_done >= total_q - 1:
		var pre_final := [
			"Última chance! %s lidera a disputa!" % leader_name,
			"Clima de final! %s está na ponta!" % leader_name,
		]
		return String(_pick("sb_final", pre_final))

	if standings.size() >= 2 and gap <= 25 and leader_pts > 0:
		var tight := [
			"Disputa colada! Só %d pontos de vantagem!" % gap,
			"Pescoço com pescoço! %s lidera por pouco!" % leader_name,
			"Placar apertadíssimo no palco!",
		]
		return String(_pick("sb_tight", tight))

	if gap >= 120 and leader_pts > 0:
		var runaway := [
			"%s disparou na frente com %d pontos!" % [leader_name, leader_pts],
			"%s abriu boa vantagem no placar!" % leader_name,
		]
		return String(_pick("sb_run", runaway))

	var mid := [
		"%s lidera o placar com %d pontos!" % [leader_name, leader_pts],
		"Placar atualizado! Jogo ainda aberto!",
		"Muita coisa pode mudar na próxima!",
	]
	return String(_pick("sb_mid", mid))

static func podium_line(standings: Array, is_training: bool) -> String:
	if standings.is_empty():
		return "Fim de jogo no Super Quiz! Que espetáculo!"
	var winner_name := PlayerNameplateCard.clean_player_name(String(standings[0].get("username", "Campeão")))
	var winner_pts := int(standings[0].get("score", 0))
	var gap := 999
	if standings.size() >= 2:
		gap = winner_pts - int(standings[1].get("score", 0))

	if is_training:
		var tr_pool := [
			"Treino encerrado, %s! %d pontos no bolso — já tá pronto pra encarar o multiplayer!" % [winner_name, winner_pts],
			"Fim do aquecimento! %s mandou %d pontos e deu show contra os bots!" % [winner_name, winner_pts],
			"Treino concluído! %s liderou com %d pontos — quero ver repetir isso ao vivo!" % [winner_name, winner_pts],
		]
		return String(_pick("pod_tr", tr_pool))

	if standings.size() >= 2 and gap <= 20 and winner_pts > 0:
		var photo_pool := [
			"QUE FINAL DE ARREPIAR! %s vence no detalhe com %d pontos! Aplausos de pé!" % [winner_name, winner_pts],
			"VITÓRIA NO PHOTO-FINISH! %s leva o troféu com %d pontos por uma diferença mínima!" % [winner_name, winner_pts],
		]
		return String(_pick("pod_photo", photo_pool))

	var champ_pool := [
		"E o grande campeão do Super Quiz é %s com %d pontos! Solta os confetes!" % [winner_name, winner_pts],
		"LENDÁRIO! %s dominou o palco, escapou das pegadinhas e levou o troféu com %d pontos!" % [winner_name, winner_pts],
		"APLAUSOS DE PÉ! %s é o campeão absoluto com %d pontos! Que espetáculo!" % [winner_name, winner_pts],
		"TROFÉU NA MÃO! %s deu aula no palco com %d pontos! Quem vai tentar a revanche?!" % [winner_name, winner_pts],
	]
	return String(_pick("pod_champ", champ_pool))
