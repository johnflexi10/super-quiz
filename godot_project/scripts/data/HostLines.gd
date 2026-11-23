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

static func reveal_line(correct: bool, skipped: bool, c_text: String, streak: int, lives: int, mode: String) -> Array:
	# [texto, animação]
	if correct:
		if streak >= 3:
			var hot_pool := [
				["PEGANDO FOGO! %dx seguidas! Era %s — alguém chama os bombeiros pro palco!" % [streak, c_text], "Excited"],
				["IMPARÁVEL! %d acertos seguidos! Tá lendo a mente do apresentador?! Era %s!" % [streak, c_text], "Celebrate"],
				["SEQUÊNCIA ABSURDA de %dx! Acertou %s com classe total!" % [streak, c_text], "Excited"],
				["NINGUÉM SEGURA! %dx seguidas! %s na conta e a plateia vai à loucura!" % [streak, c_text], "Celebrate"],
			]
			return _pick("rev_hot", hot_pool) as Array
		var win_pool := [
			["NA MOSCA! %s! Mandou muito bem!" % c_text, "Celebrate"],
			["Show de bola! Era %s — nem piscou pra pegadinha!" % c_text, "Present"],
			["GÊNIO DO PALCO! Acertou %s em cheio!" % c_text, "Excited"],
			["Boa demais! %s! Assim você deixa os rivais suando frio!" % c_text, "Celebrate"],
			["Acertou bonito! A resposta certa é %s!" % c_text, "Present"],
			["CRAVOU! %s! Esse reflexo tá afiado demais!" % c_text, "Excited"],
			["Mandou bem! %s — zero chance pras pegadinhas hoje!" % c_text, "Present"],
		]
		return _pick("rev_win", win_pool) as Array

	if skipped:
		var skip_pool := [
			["Pulou de fininho! A resposta certa era %s — teria acertado, vai!" % c_text, "Surprise"],
			["Fugiu da raia! Era %s — guardou a sorte pra próxima!" % c_text, "Confused"],
			["Saiu pela tangente! A certa era %s!" % c_text, "Present"],
			["Deu aquele migué estratégico! A resposta era %s." % c_text, "Surprise"],
		]
		return _pick("rev_skip", skip_pool) as Array

	if mode == "survival" and lives <= 0:
		var elim_pool := [
			["FIM DA LINHA na Sobrevivência! A certa era %s — caiu lutando!" % c_text, "Defeat"],
			["ZEROU AS VIDAS! Era %s — a arena não perdoou dessa vez!" % c_text, "Sad"],
			["ELIMINADO com drama! A resposta era %s — volta mais forte na próxima!" % c_text, "Sad"],
		]
		return _pick("rev_elim", elim_pool) as Array

	if mode == "survival" and lives == 1:
		var danger_pool := [
			["CUIDADO! Só sobrou UMA vida! A certa era %s — agora é tensão máxima!" % c_text, "Surprise"],
			["POR UM FIO! Última vida na Sobrevivência! A resposta era %s!" % c_text, "Surprise"],
			["PERIGO TOTAL! Só resta 1 coração — era %s, não pode mais piscar!" % c_text, "Confused"],
		]
		return _pick("rev_danger", danger_pool) as Array

	var miss_pool := [
		["Caiu direitinho na pegadinha! A certa era %s!" % c_text, "Surprise"],
		["Ih, deu tela azul no cérebro! A resposta era %s!" % c_text, "Confused"],
		["Enrolou bonito nessa, hein?! Era %s!" % c_text, "Sad"],
		["AI, DOEU ATÉ EM MIM! A resposta correta era %s!" % c_text, "Surprise"],
		["Essa tinha cara de fácil e passou a rasteira! Era %s!" % c_text, "Confused"],
		["Quase lá... só que não! A certa era %s!" % c_text, "Present"],
		["A plateia fez 'ahhh'! A resposta certa era %s — bora virar na próxima!" % c_text, "Sad"],
		["O dedo escorregou ou a pegadinha venceu?! Era %s!" % c_text, "Confused"],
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
			"Segura o coração! %s lidera, mas a próxima rodada decide tudo!" % leader_name,
			"Clima de final de campeonato! %s tá na ponta, mas ninguém tá salvo!" % leader_name,
		]
		return String(_pick("sb_final", pre_final))

	if standings.size() >= 2 and gap <= 25 and leader_pts > 0:
		var tight := [
			"DISPUTA COLADA! Só %d pontos separando a liderança! Qualquer erro vira o jogo!" % gap,
			"Pescoço com pescoço no placar! %s tá na frente por um triz!" % leader_name,
			"Ninguém larga o osso! Placar apertadíssimo — emoção pura no palco!",
		]
		return String(_pick("sb_tight", tight))

	if gap >= 120 and leader_pts > 0:
		var runaway := [
			"%s disparou na liderança com %d pontos! Alguém vai reagir ou vão deixar?!" % [leader_name, leader_pts],
			"Olha o %s passeando no placar! Bora acordar, galera!" % leader_name,
		]
		return String(_pick("sb_run", runaway))

	var mid := [
		"Placar atualizado! %s tá comandando o show com %d pontos!" % [leader_name, leader_pts],
		"Dá uma olhada nessa tabela! Ainda tem muita lenha pra queimar!",
		"Jogo aberto! Quem tá atrás ainda pode dar aquela virada histórica!",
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
