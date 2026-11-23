# -*- coding: utf-8 -*-
import json
import os
import random
import sys

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

from q_part1 import QUESTIONS_PART1
from q_part2 import QUESTIONS_PART2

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

def main():
    raw_all = QUESTIONS_PART1 + QUESTIONS_PART2
    rng = random.Random(20261118)

    seen_prompts = set()
    output = []
    cat_counts = {c: 0 for c in VALID_CATEGORIES}
    choice_counts = {0: 0, 1: 0, 2: 0, 3: 0}

    for idx, item in enumerate(raw_all, start=1):
        prompt, options, correct_idx, explanation, category, confusion_level = item
        assert category in VALID_CATEGORIES, f"Categoria inválida: {category}"
        assert prompt not in seen_prompts, f"Prompt duplicado: {prompt}"
        seen_prompts.add(prompt)
        assert len(options) == 4, f"Pergunta {idx} não tem 4 alternativas"
        assert len(set(options)) == 4, f"Pergunta {idx} tem alternativas repetidas"
        assert 0 <= correct_idx < 4, f"correct_index inválido em {idx}"
        assert confusion_level in (1, 2, 3), f"confusion_level inválido em {idx}"
        assert len(explanation.strip()) >= 5, f"Explicação vazia em {idx}"

        # Deterministically permute options so correct_index is evenly distributed across A/B/C/D
        correct_text = options[correct_idx]
        shuffled = list(options)
        rng.shuffle(shuffled)
        new_correct_idx = shuffled.index(correct_text)

        q_obj = {
            "id": f"q_{idx:03d}",
            "prompt": prompt,
            "options": shuffled,
            "correct_index": new_correct_idx,
            "explanation": explanation,
            "category": category,
            "confusion_level": confusion_level,
            "time_limit": 15,
        }
        output.append(q_obj)
        cat_counts[category] += 1
        choice_counts[new_correct_idx] += 1

    assert len(output) >= 300, f"Total de perguntas insuficiente: {len(output)}"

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

if __name__ == "__main__":
    main()
