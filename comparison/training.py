"""Write the cases of the training comparison, with the words that tokenizers counts.

    python comparison/training.py FOLDER

Run it with tokenizers 0.23.2, the last version that trains, after fetch.py and
texts.py. It writes:

- FOLDER/training/corpora/NAME.json: the texts of each corpus, a list of strings.
- FOLDER/training/cases.jsonl: one case on each line, {"name", "trainer",
  "options", "corpus", "pipeline", "words"}. The words are those that the trainer
  gets: each text of the corpus goes through the normalizer and the pre-tokenizer
  of the pipeline, as Tokenizer.train does. They come with their counts, in the
  order in which they are first seen.

Then comparison/train/ runs the trainers of tokenizers 1.0.1 on these words, and
the Pharo library counts the words itself, trains on them, and compares.
"""
import collections
import json
import pathlib
import sys

from tokenizers import normalizers, pre_tokenizers

# Ten languages with ten scripts.
LANGUAGES = ["eng", "fra", "deu_1996", "rus", "ell_monotonic", "arb", "hin", "cmn_hans", "jpn", "kor"]
BYTES = pre_tokenizers.ByteLevel.alphabet()

PIPELINES = {
    "none": (None, None),
    "whitespace": (None, pre_tokenizers.WhitespaceSplit()),
    "bert": (normalizers.BertNormalizer(lowercase=True), pre_tokenizers.BertPreTokenizer()),
    "bytes": (None, pre_tokenizers.ByteLevel(add_prefix_space=False, use_regex=True)),
    "metaspace": (None, pre_tokenizers.Metaspace(replacement="\u2581", prepend_scheme="always", split=True)),
    "nfkc-digits": (normalizers.NFKC(), pre_tokenizers.Sequence([pre_tokenizers.WhitespaceSplit(), pre_tokenizers.Digits(individual_digits=True)])),
}

# The options of each trainer, as the Python library names them. The cases take them in turn.
OPTIONS = {
    "bpe": [
        {},
        {"vocab_size": 500, "min_frequency": 2},
        {"vocab_size": 300, "limit_alphabet": 60, "special_tokens": ["<s>", "</s>", "<unk>"]},
        {"vocab_size": 1000, "continuing_subword_prefix": "##", "end_of_word_suffix": "</w>"},
        {"vocab_size": 800, "max_token_length": 4, "initial_alphabet": ["a", "b", "z", "\u00e9", "\u4e2d"]},
        {"vocab_size": 40},
        {"min_frequency": 10, "special_tokens": ["the", "<pad>"]},
    ],
    "wordpiece": [
        {"vocab_size": 1000, "special_tokens": ["[PAD]", "[UNK]", "[CLS]", "[SEP]", "[MASK]"]},
        {"vocab_size": 400, "limit_alphabet": 100, "min_frequency": 3},
        {"vocab_size": 2000, "continuing_subword_prefix": "@@"},
    ],
    "wordlevel": [
        {},
        {"vocab_size": 100, "min_frequency": 2, "special_tokens": ["<unk>", "the", "<unk>"]},
        {"min_frequency": 5},
    ],
    # For Unigram, "above_alphabet" is not an option: the vocabulary gets as many more
    # pieces as the words have characters, else it is too small for many corpora.
    "unigram": [
        {"vocab_size": 300, "above_alphabet": True},
        {"vocab_size": 500, "above_alphabet": True, "unk_token": "<unk>", "special_tokens": ["<s>", "</s>"], "max_piece_length": 6},
        {"vocab_size": 200, "above_alphabet": True, "shrinking_factor": 0.5, "n_sub_iterations": 1, "seed_size": 2000,
         "initial_alphabet": ["a", "b", "\u00e9"]},
        {"vocab_size": 120, "unk_token": "<s>", "special_tokens": ["<pad>", "<s>"]},
    ],
}

# For each corpus, its pipelines, and how many cases of each trainer.
PLAN = [
    ("udhr-ten", ["whitespace", "bert", "bytes", "metaspace"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("udhr-asian", ["whitespace", "metaspace", "bytes"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("udhr-eng", ["bert", "bytes", "whitespace"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("code", ["bytes", "whitespace", "nfkc-digits"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("pharo", ["whitespace", "bytes", "metaspace"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("emoji", ["bytes", "whitespace", "metaspace"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    # Random characters, many of them newer than the tables of 0.23.2: only pipelines
    # without such tables, so that the words do not differ for this reason.
    ("mixed", ["whitespace", "bytes", "metaspace"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("equal", ["whitespace", "bytes"], {"bpe": 4, "wordpiece": 2, "wordlevel": 2, "unigram": 2}),
    ("one-word", ["none", "bytes"], {"bpe": 2, "wordpiece": 1, "wordlevel": 1, "unigram": 1}),
    ("empty", ["none", "whitespace"], {"bpe": 1, "wordpiece": 1, "wordlevel": 1, "unigram": 1}),
]


def corpora(folder):
    udhr = json.loads((folder / "texts" / "udhr.json").read_text())
    code = json.loads((folder / "texts" / "code.json").read_text())
    texts = json.loads((folder / "texts" / "texts.json").read_text())
    pharo = json.loads((folder / "texts" / "pharo.json").read_text())
    english = sorted({word for text in udhr["eng"] for word in text.split()})
    lines = [line for name, text in code.items() if name.endswith((".rs", ".py")) for line in text.splitlines(keepends=True)]
    return {
        "udhr-ten": [text for language in LANGUAGES for text in udhr[language]],
        "udhr-asian": [text for language in ["cmn_hant", "jpn", "kor", "tha", "vie"] for text in udhr[language]],
        "udhr-eng": udhr["eng"],
        # Each line with its end, as training on files reads them.
        "code": lines[:6000],
        "pharo": pharo[:800],
        "emoji": [text for text in texts if any(0x1F000 <= ord(c) < 0x20000 or 0x2600 <= ord(c) < 0x2800 for c in text)],
        "mixed": texts[::5],
        # Each word of the English declaration once: all the counts are equal.
        "equal": [" ".join(english[i : i + 7]) for i in range(0, len(english), 7)],
        "one-word": ["tokenization"],
        "empty": [""],
    }


def words_of(texts, pipeline):
    normalizer, pre_tokenizer = PIPELINES[pipeline]
    counts = collections.Counter()
    for text in texts:
        if normalizer is not None:
            text = normalizer.normalize_str(text)
        pieces = [piece for piece, _ in pre_tokenizer.pre_tokenize_str(text)] if pre_tokenizer is not None else [text]
        counts.update(piece for piece in pieces if piece)
    return [[word, count] for word, count in counts.items()]


def cases(texts):
    turns = collections.Counter()
    for corpus, pipelines, trainers in PLAN:
        number = 0
        for trainer, count in trainers.items():
            for _ in range(count):
                options = dict(OPTIONS[trainer][turns[trainer] % len(OPTIONS[trainer])])
                turns[trainer] += 1
                pipeline = pipelines[number % len(pipelines)]
                number += 1
                if pipeline == "bytes" and trainer != "bpe":
                    pipeline = pipelines[number % len(pipelines)]
                    number += 1
                if pipeline == "bytes":
                    options["initial_alphabet"] = sorted(set(options.get("initial_alphabet", [])) | set(BYTES))
                name = f"{corpus}-{trainer}-{turns[trainer]}"
                words = words_of(texts[corpus], pipeline)
                if options.pop("above_alphabet", False):
                    options["vocab_size"] += len({character for word, _ in words for character in word})
                yield {"name": name, "trainer": trainer, "options": options, "corpus": corpus, "pipeline": pipeline, "words": words}


def main():
    folder = pathlib.Path(sys.argv[1])
    target = folder / "training"
    (target / "corpora").mkdir(parents=True, exist_ok=True)
    texts = corpora(folder)
    for name, contents in texts.items():
        (target / "corpora" / (name + ".json")).write_text(json.dumps(contents, ensure_ascii=False))
    written = 0
    with open(target / "cases.jsonl", "w") as out:
        for case in cases(texts):
            out.write(json.dumps(case, ensure_ascii=False) + "\n")
            written += 1
    print(written, "cases of training")


if __name__ == "__main__":
    main()
