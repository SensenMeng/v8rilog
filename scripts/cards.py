"""Rebuild the 64-card ROM for the limited vocabulary used on the board."""
from pathlib import Path
from random import Random

root = Path(__file__).resolve().parents[1]


def should_answer(word):
    """Scan the rightmost unit in the board's numeric and two-token vocabulary."""
    units = word.replace("曼巴", "r").replace("几把", "r")
    if not set(units) <= set("0123456789rR"):
        raise ValueError(word)
    return next((c == "8" for c in reversed(units) if c in "82rR"), False)


rng = Random(823)
words = "8 2 r 18 82 8r r8 28 808 802 8r8 88r 820 888 228 1970 1234 8821 2r80 r028 8r02 2800 808r 1828 曼巴 曼巴8 8曼巴 几把 几把8 8几把".split()
while len(words) < 64:
    w = ''.join(rng.choices("8822r01357", k=4))
    if w not in words:
        words.append(w)
rng.shuffle(words)
rows = []
for i, word in enumerate(words):
    label = word.replace("曼巴", "nb").replace("几把", "Jb")
    rows.append(f'            {i}: {{answer,title}} = {{1\'b{int(should_answer(word))}, "{label:^4}"}};')
path = root / 'rtl/game8r.sv'
data = path.read_text(encoding="ascii")
a = data.index('        case(card)') + len('        case(card)')
b = data.index('        endcase', a)
path.write_text(data[:a] + '\n' + '\n'.join(rows) + '\n' + data[b:], encoding="ascii")
