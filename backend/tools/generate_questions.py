# -*- coding: utf-8 -*-
import json
import os
import random
import re
import sys
import unicodedata

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

from q_part1 import QUESTIONS_PART1
from q_part2 import QUESTIONS_PART2
from q_part3 import QUESTIONS_PART3
from q_part4 import QUESTIONS_PART4

VALID_CATEGORIES = {
    "Conhecimentos básicos",
    "Animais",
    "Comida",
    "Geografia",
    "Matemática",
    "Objetos",
    "Corpo humano",
    "Cotidiano",
    "Pegadinhas",
    "Perguntas absurdas",
}

def _norm_prompt(text: str) -> str:
    nfkd = unicodedata.normalize("NFKD", text)
    ascii_ish = "".join(ch for ch in nfkd if not unicodedata.combining(ch))
    cleaned = re.sub(r"[^a-z0-9\s]", "", ascii_ish.lower())
    return re.sub(r"\s+", " ", cleaned).strip()

def main():
    raw_all = QUESTIONS_PART1 + QUESTIONS_PART2 + QUESTIONS_PART3 + QUESTIONS_PART4
    rng = random.Random(20261118)

    seen_prompts = set()
    output = []
    cat_counts = {c: 0 for c in VALID_CATEGORIES}
    choice_counts = {0: 0, 1: 0, 2: 0, 3: 0}
    level_counts = {1: 0, 2: 0, 3: 0}
    opt_lengths = []

    for idx, item in enumerate(raw_all, start=1):
        prompt, options, correct_idx, explanation, category, confusion_level = item
        assert category in VALID_CATEGORIES, f"Categoria inválida: {category}"
        norm_p = _norm_prompt(prompt)
        assert norm_p not in seen_prompts, f"Prompt duplicado ({idx}): {prompt}"
        seen_prompts.add(norm_p)
        assert len(options) == 4, f"Pergunta {idx} não tem 4 alternativas"
        clean_opts = [o.strip() for o in options]
        assert len({o.lower() for o in clean_opts}) == 4, f"Pergunta {idx} tem alternativas repetidas: {clean_opts}"
        assert all(1 <= len(o) <= 32 for o in clean_opts), f"Alternativa fora do limite (1..32) em {idx}: {clean_opts}"
        opt_lengths.extend(len(o) for o in clean_opts)
        assert 0 <= correct_idx < 4, f"correct_index inválido em {idx}"
        assert confusion_level in (1, 2, 3), f"confusion_level inválido em {idx}"
        exp_clean = explanation.strip()
        assert 5 <= len(exp_clean) <= 115, f"Explicação fora do tamanho (5..115) em {idx} ({len(exp_clean)}): {exp_clean}"

        # Deterministically permute options so correct_index is evenly distributed across A/B/C/D
        correct_text = clean_opts[correct_idx]
        shuffled = list(clean_opts)
        rng.shuffle(shuffled)
        new_correct_idx = shuffled.index(correct_text)

        q_obj = {
            "id": f"q_{idx:03d}",
            "prompt": prompt,
            "options": shuffled,
            "correct_index": new_correct_idx,
            "explanation": exp_clean,
            "category": category,
            "confusion_level": confusion_level,
            "time_limit": 15,
        }
        output.append(q_obj)
        cat_counts[category] += 1
        choice_counts[new_correct_idx] += 1
        level_counts[confusion_level] += 1

    assert len(output) >= 640, f"Total de perguntas insuficiente: {len(output)}"
    assert all(v == 64 for v in cat_counts.values()), f"Distribuição por categoria desigual: {cat_counts}"
    avg_opt_len = sum(opt_lengths) / len(opt_lengths)
    max_opt_len = max(opt_lengths)
    assert avg_opt_len <= 16.0, f"Média das alternativas acima de 16.0 chars: {avg_opt_len:.2f}"

    root = os.path.abspath(os.path.join(TOOLS_DIR, "..", ".."))
    godot_path = os.path.join(root, "godot_project", "data", "questions_ptbr.json")
    nakama_path = os.path.join(root, "backend", "nakama", "modules", "questions_data.json")
    os.makedirs(os.path.dirname(godot_path), exist_ok=True)
    os.makedirs(os.path.dirname(nakama_path), exist_ok=True)

    for out_path in (godot_path, nakama_path):
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(output, f, ensure_ascii=False, indent=2)

    print(f"[OK] Geradas e validadas {len(output)} perguntas originais.")
    print("Categorias:", cat_counts)
    print("Distribuição A/B/C/D:", choice_counts)
    print("Confusion levels:", level_counts)
    print(f"Tamanho das opções: média={avg_opt_len:.2f} chars, máximo={max_opt_len} chars")

if __name__ == "__main__":
    main()
