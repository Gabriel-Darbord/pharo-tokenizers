"""The texts of the comparison. The same call gives the same texts, on every machine.

    python3 comparison/texts.py FOLDER

writes FOLDER/texts/texts.json, a list of strings. fetch.py must have run.
"""
import json
import pathlib
import random
import sys
import unicodedata

SPACES = [" ", "  ", "   ", "\t", "\n", "\n\n", "\r\n", "\r", "\x0b", "\x0c", "\x85", "\xa0", "\u1680", "\u2003", "\u2009",
          "\u200a", "\u2028", "\u2029", "\u202f", "\u205f", "\u3000", "\u200b", "\ufeff", "\u180e", "\u2060", "\x1c", "\x1f"]
EMOJI = ["🙂", "😀", "👍🏽", "👩‍💻", "👨‍👩‍👧‍👦", "🏳️‍🌈", "🇫🇷", "🇯🇵", "🇫", "1️⃣", "#️⃣", "❤️", "❤", "☕", "🧑🏿‍🚀", "🫠", "✨", "🏴󠁧󠁢󠁥󠁮󠁧󠁿", "™️", "‼️"]
BROKEN = ["\ufffd", "\u0301", "\u200d", "\ufe0f", "\u0300\u0301", "🏽", "\ud7a4", "\uffff", "\ufdd0", "\U0010ffff", "\U000e0001", "\x00",
          "\x7f", "\x80", "\x9f", "\xad", "\u202e", "\u2066", "e\u0301", "\u1100", "\u1161", "\u11a8", "\uac00\u11a8", "\u0b95\u0bcd\u0bb7",
          "\u0dca\u200d", "\u0e33", "\u0eb3", "\u0f71\u0f72", "ﬁ", "ﷺ", "①", "½", "²", "Ⅷ", "ß", "ẞ", "İ", "ı", "ſ", "Σ", "ς", "ǅ", "\u0345",
          "\u2126", "\u212b", "\u1e9b\u0323", "\uff21", "\uff76\uff9e", "\u3099", "Å", "ñ", "n\u0303", "\ue000", "\u0378", "\u2fa1d"]
WORDS = ["the", "The", "THE", "low", "lower", "newest", "I'll", "I'M", "don’t", "it's", "'s", "'S", "'ſ", "can't've", "naïve", "Straße", "2026",
         "3.14", "1,000,000", "007", "0x1F", "1e-9", "12345678901234567890", "a", "A", "snake_case_name", "camelCaseName", "HTTPServer",
         "https://example.org/a?b=c&d=%20", "user@example.org", "C:\\temp\\x", "...", "…", "--", "—", "!!!", "?!", "$5.00", "€", "#tag", "@name",
         "[UNK]", "[MASK]", "<s>", "</s>", "<unk>", "<pad>", "<|endoftext|>", "<mask>", "<|im_start|>", "<extra_id_0>", "▁", "▁▁", "Ġ", "Ċ",
         "##ing", "</w>", "<0x0A>", "你好", "世界", "東京都", "こんにちは", "カタカナ", "안녕하세요", "สวัสดี", "नमस्ते", "привет", "ΟΔΥΣΣΕΥΣ", "שלום", "مرحبا", "٣٤٥", "१२३"]
SNIPPETS = [
    "#include <stdio.h>\nint main(void) {\n\tprintf(\"%d\\n\", 42);\n\treturn 0;\n}\n",
    "SELECT name, COUNT(*) FROM users WHERE age >= 18 GROUP BY name HAVING COUNT(*) > 1;",
    "public static void main(String[] args) {\n    System.out.println(\"Hello, \" + args[0]);\n}",
    "func add(a int, b int) (int, error) {\n\treturn a + b, nil\n}",
    "<?php echo htmlspecialchars($_GET['q'] ?? ''); ?>",
    "main :: IO ()\nmain = mapM_ (putStrLn . show) [x * 2 | x <- [1..10], even x]",
    "(defun fact (n) (if (<= n 1) 1 (* n (fact (- n 1)))))",
    "Object subclass: #Counter\n\tinstanceVariableNames: 'count'\n\tpackage: 'Demo'",
    "count := count + 1. ^ #(1 $a 'it''s' #sym) collect: [ :each | each printString ]",
]


def chunks(text, rng, count):
    """Some runs of lines of a file."""
    lines = text.splitlines(keepends=True)
    for _ in range(count):
        start = rng.randrange(max(1, len(lines)))
        yield "".join(lines[start : start + rng.choice([1, 1, 2, 3, 5, 10])])


def random_character(rng):
    kind = rng.random()
    if kind < 0.35:
        return chr(rng.randrange(32, 127))
    if kind < 0.5:
        return rng.choice(SPACES)
    if kind < 0.55:
        return chr(rng.randrange(0, 32))
    if kind < 0.7:
        return chr(rng.randrange(0xA0, 0x3000))
    if kind < 0.8:
        return chr(rng.choice([rng.randrange(0x3000, 0xD7FF), rng.randrange(0xF900, 0x10000)]))
    if kind < 0.9:
        return rng.choice(BROKEN)
    if kind < 0.95:
        return rng.choice(EMOJI)
    code = rng.randrange(0x10000, 0x20000) if rng.random() < 0.8 else rng.randrange(0x20000, 0x110000)
    return chr(code)


def assigned_words(rng, count):
    """Words of the characters of one block of 128, so that a script stays together."""
    found = 0
    while found < count:
        block = rng.choice([rng.randrange(1, 0x1A0), rng.randrange(0x1A0, 0x600)]) * 128
        letters = [chr(code) for code in range(block, block + 128) if unicodedata.category(chr(code)) not in ("Cn", "Cs", "Co")]
        if letters:
            found += 1
            yield " ".join("".join(rng.choices(letters, k=rng.randrange(1, 9))) for _ in range(rng.randrange(1, 8)))


def common(folder):
    rng = random.Random(37)
    udhr = json.loads((folder / "texts" / "udhr.json").read_text())
    code = json.loads((folder / "texts" / "code.json").read_text())
    texts = ["", " ", "  ", "a", "\n", "\x00", "é", "e\u0301", "🙂", "\ufffd"] + WORDS + SPACES + EMOJI + BROKEN + SNIPPETS
    for paragraphs in udhr.values():
        texts += [text[:600] for text in rng.sample(paragraphs, min(6, len(paragraphs)))]
    for text in code.values():
        texts += chunks(text, rng, 5)
    texts += rng.sample(json.loads((folder / "texts" / "pharo.json").read_text()), 700)
    texts += assigned_words(rng, 1200)
    for _ in range(1500):
        texts.append("".join(rng.choice(WORDS) + rng.choice(["", " ", " ", " ", rng.choice(SPACES)]) for _ in range(rng.randrange(1, 15))))
    for _ in range(700):
        texts.append("".join(rng.choice([rng.choice(EMOJI), " ", rng.choice(WORDS)]) for _ in range(rng.randrange(1, 12))))
    for _ in range(3000):
        texts.append("".join(random_character(rng) for _ in range(rng.choice([1, 2, 3, 5, 8, 13, 21, 60]))))
    for _ in range(400):
        texts.append("".join(rng.choice(SPACES + ["x", "1", "."]) for _ in range(rng.randrange(1, 20))))
    texts += [
        "a" * 3000,
        "ab" * 2000,
        "".join(rng.choice("acgt") for _ in range(5000)),
        " " * 1000,
        "你好世界" * 500,
        "\n".join(udhr["eng"])[:12000],
        "\n".join(udhr["fra"])[:12000],
        "🙂" * 300,
        "=" * 700 + "\n" + "-" * 700,
    ]
    return list(dict.fromkeys(texts))


def with_tokens(contents, count, seed):
    """Texts with the added tokens of one model in them, in every kind of place."""
    rng = random.Random(seed)
    around = ["", "", " ", "  ", "\n", "a", "é", ".", "1", "_", "▁", "\u0301", "\u3000"]
    texts = []
    for _ in range(count if contents else 0):
        parts = []
        for _ in range(rng.randrange(1, 6)):
            token = rng.choice(contents)
            change = rng.random()
            if change < 0.05:
                token = token.upper()
            elif change < 0.1:
                token = token.lower()
            elif change < 0.15:
                token = token[: rng.randrange(1, len(token) + 1)]
            parts += [rng.choice(around), token, rng.choice(around), rng.choice(WORDS)]
        texts.append("".join(parts))
    return texts


if __name__ == "__main__":
    folder = pathlib.Path(sys.argv[1])
    texts = common(folder)
    (folder / "texts" / "texts.json").write_text(json.dumps(texts, ensure_ascii=False))
    print(len(texts), "texts,", sum(map(len, texts)), "characters")
