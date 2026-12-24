"""Make small tokenizer files for the steps and options that no model of the comparison uses.

    python3 comparison/steps.py FOLDER

Run it with tokenizers 0.23.2, which writes files of version 1.0, and then with
tokenizers 1.0.0, which writes files of version 2.0. Each file is
FOLDER/models/step-NAME/tokenizer.json, and is compared like the file of a model.

Most files have a model with one token for each byte, so that the numbers show
exactly what the steps before the model did to a text. In the files of 1.0.0, which
says nothing about words, the end of a word is a character of its own. In the files
of 0.23.2 it is not: that version then gives places after the end of the text.

The files broken-NAME are files that nobody should load. Python says which ones
it refuses, and the library must refuse them too.
"""
import copy
import json
import pathlib
import sys

import tokenizers
from tokenizers import AddedToken, Regex, Tokenizer, decoders, models, normalizers, pre_tokenizers, processors

IS_NEW = tokenizers.__version__.startswith("1.")
BYTES = {"<0x%02X>" % byte: byte for byte in range(256)}
BEHAVIORS = ["removed", "isolated", "merged_with_previous", "merged_with_next", "contiguous"]
EXPRESSIONS = {
    "word": r"\w+|[^\w\s]+",
    "boundary": r"\b",
    "lookaround": r"(?<=[a-z])(?=[A-Z])|(?<!\d)\d(?!\d)",
    "case": r"(?i)the|straße|σ|k",
    "scripts": r"\p{Han}+|\p{Hiragana}+|\p{Katakana}+|\p{Greek}|\p{Cyrillic}+",
    "categories": r"\p{Lu}\p{Ll}*|\p{Nd}+|\P{L}",
    "posix": r"[[:alpha:]]+|[[:digit:]]{2,3}|[^[:space:][:alnum:]]",
    "nested": r"[a-z&&[^aeiou]]+|[\p{L}&&[^\p{Lu}]]",
    "lazy": r"a+?b|<.*?>|\(.*\)",
    "atomic": r"(?>a|ab)c|[0-9]++|x*+y",
    "anchors": r"^.|.$|\A\s|\s\z",
    "line-start": r"\n(?=^)",
    "groups": r"(a|b)(?:c|d)?|(?<name>e)f|((g)h)*i",
    "dot": r".{1,7}",
    "empty": r"x*",
    "escapes": r"\t|\n|\r|\x41|\u00e9|\x{1F642}|\.|\-|\\",
    "spaces": r"\s+(?!\S)|\s+$|\h+|\S",
    "counted": r"\p{L}{2}|\p{L}{3,}|\p{N}{,2}",
}


def character_vocabulary(extra=()):
    letters = [chr(code) for code in range(33, 127)] + list("éèàçñöüßéλабвгде你好世界の▁ĠĊ ")
    return {token: index for index, token in enumerate(dict.fromkeys(list(extra) + letters))}


def bytes_model(**options):
    return models.BPE(vocab=dict(BYTES), merges=[], byte_fallback=True, **options)


def with_steps(model=None, **steps):
    tokenizer = Tokenizer(model or (bytes_model(end_of_word_suffix="|") if IS_NEW else bytes_model()))
    for name, step in steps.items():
        if step is not None:
            setattr(tokenizer, name, step)
    return tokenizer


def normalizer_steps():
    yield "nfd", normalizers.NFD()
    yield "nfkc", normalizers.NFKC()
    yield "nfkd", normalizers.NFKD()
    yield "nfc", normalizers.NFC()
    yield "nmt", normalizers.Nmt()
    yield "lowercase", normalizers.Lowercase()
    yield "strip-accents", normalizers.StripAccents()
    yield "nfd-strip-accents", normalizers.Sequence([normalizers.NFD(), normalizers.StripAccents(), normalizers.Lowercase()])
    yield "strip", normalizers.Strip()
    yield "strip-left", normalizers.Strip(True, False)
    yield "strip-right", normalizers.Strip(False, True)
    yield "prepend", normalizers.Prepend("▁▁")
    yield "replace-string", normalizers.Replace("e", "é!")
    yield "replace-removes", normalizers.Replace("a", "")
    yield "replace-regex", normalizers.Replace(Regex(r"\s+"), " ")
    yield "replace-digits", normalizers.Replace(Regex(r"\p{Nd}(?=\p{Nd})"), "0")
    yield "byte-level", normalizers.ByteLevel()
    for index in range(16):
        clean, chinese, lowercase = bool(index & 1), bool(index & 2), bool(index & 4)
        accents = None if index & 8 else bool(index & 1) != lowercase
        yield "bert-%d" % index, normalizers.BertNormalizer(clean, chinese, accents, lowercase)


def splitter_steps():
    yield "whitespace", pre_tokenizers.Whitespace()
    yield "whitespace-split", pre_tokenizers.WhitespaceSplit()
    yield "bert", pre_tokenizers.BertPreTokenizer()
    yield "digits", pre_tokenizers.Digits(False)
    yield "digits-individual", pre_tokenizers.Digits(True)
    yield "scripts", pre_tokenizers.UnicodeScripts()
    yield "delimiter", pre_tokenizers.CharDelimiterSplit("e")
    yield "fixed-1", pre_tokenizers.FixedLength(1)
    yield "fixed-5", pre_tokenizers.FixedLength(5)
    for behavior in BEHAVIORS:
        yield "punctuation-" + behavior, pre_tokenizers.Punctuation(behavior)
        yield "split-string-" + behavior, pre_tokenizers.Split("  ", behavior)
        yield "split-regex-" + behavior, pre_tokenizers.Split(Regex(r"\s|[aeiou]+"), behavior)
        yield "split-inverted-" + behavior, pre_tokenizers.Split(Regex(r"\w+"), behavior, True)
    for name, expression in EXPRESSIONS.items():
        yield "regex-" + name, pre_tokenizers.Split(Regex(expression), "isolated")
    yield "sequence", pre_tokenizers.Sequence(
        [pre_tokenizers.WhitespaceSplit(), pre_tokenizers.Punctuation("isolated"), pre_tokenizers.Digits(True)]
    )


def decoder_steps():
    yield "none", None
    yield "bpe", decoders.BPEDecoder("e")
    yield "fallback", decoders.ByteFallback()
    yield "fuse", decoders.Fuse()
    yield "wordpiece", decoders.WordPiece("#", True)
    yield "wordpiece-plain", decoders.WordPiece("#", False)
    yield "ctc", decoders.CTC("-", "_", True)
    yield "ctc-plain", decoders.CTC("e", "o", False)
    yield "replace", decoders.Replace("e", "é!")
    yield "replace-regex", decoders.Replace(Regex("[a-m]"), "")
    yield "strip", decoders.Sequence([decoders.Fuse(), decoders.Strip("a", 2, 1)])
    yield "strip-each", decoders.Strip("e", 1, 0)
    for scheme in "always", "never", "first":
        yield "metaspace-" + scheme, decoders.Metaspace("▁", scheme)
    yield "sequence", decoders.Sequence([decoders.Replace("▁", " "), decoders.Fuse(), decoders.Strip(" ", 1, 0)])


def both():
    """What the two versions can write."""
    for name, step in normalizer_steps():
        yield "normalizer-" + name, with_steps(normalizer=step)
    for name, step in splitter_steps():
        yield "splitter-" + name, with_steps(pre_tokenizer=step)
    for name, step in decoder_steps():
        yield "decoder-" + name, with_steps(models.WordLevel(character_vocabulary(["<unk>"]), "<unk>"), pre_tokenizer=pre_tokenizers.FixedLength(1), decoder=step)
    tokenizer = with_steps(normalizer=normalizers.Sequence([normalizers.NFKC(), normalizers.Lowercase()]))
    tokenizer.add_tokens(
        [
            AddedToken("Low", normalized=True),
            AddedToken("ing", single_word=True, normalized=False),
            AddedToken("THE", lstrip=True, normalized=True),
            AddedToken("er", rstrip=True, normalized=False),
            AddedToken("don", lstrip=True, rstrip=True, single_word=True, normalized=True),
            AddedToken("ª!", normalized=True),
        ]
    )
    tokenizer.add_special_tokens([AddedToken("<S P>", normalized=False), AddedToken("[mask]", lstrip=True, special=True)])
    yield "added", tokenizer


def old():
    from tokenizers import trainers

    texts = json.loads((FOLDER / "texts" / "texts.json").read_text())[::3]

    latin = [text for text in texts if max(map(ord, text), default=0) < 0x250]

    def trained(model, trainer, texts=texts, **steps):
        tokenizer = with_steps(model, **steps)
        tokenizer.train_from_iterator(texts, trainer)
        return tokenizer

    def bpe(alphabet=300, **options):
        given = {key: options.pop(key) for key in ("unk_token", "fuse_unk", "byte_fallback", "ignore_merges") if key in options}
        special = ["<unk>"] if "unk_token" in given else []
        if given.get("byte_fallback"):
            special += list(BYTES)
        trainer = trainers.BpeTrainer(vocab_size=1500, limit_alphabet=alphabet, special_tokens=special, show_progress=False, **options)
        return trained(models.BPE(**given, **options), trainer, pre_tokenizer=pre_tokenizers.Whitespace())

    yield "bpe-unknown", bpe(unk_token="<unk>")
    yield "bpe-fused", bpe(alphabet=60, unk_token="<unk>", fuse_unk=True)
    yield "bpe-none", bpe(alphabet=60)
    yield "bpe-fallback", bpe(alphabet=60, unk_token="<unk>", byte_fallback=True)
    yield "bpe-ignores", bpe(unk_token="<unk>", ignore_merges=True)
    yield "bpe-prefix", bpe(unk_token="<unk>", continuing_subword_prefix="##")
    yield "bpe-suffix", bpe(unk_token="<unk>", end_of_word_suffix="</w>")
    yield "bpe-affixes", bpe(unk_token="<unk>", continuing_subword_prefix="@", end_of_word_suffix="</w>")
    yield "bpe-affixes-fused", bpe(alphabet=60, unk_token="<unk>", fuse_unk=True, continuing_subword_prefix="@", end_of_word_suffix="</w>")
    suffixed = bpe(unk_token="<unk>", end_of_word_suffix="</w>")
    suffixed.decoder = decoders.BPEDecoder("</w>")
    yield "bpe-suffix-decoder", suffixed

    trainer = trainers.WordPieceTrainer(vocab_size=1500, limit_alphabet=200, special_tokens=["[UNK]"], show_progress=False)
    wordpiece = trained(models.WordPiece(unk_token="[UNK]", max_input_chars_per_word=8), trainer, pre_tokenizer=pre_tokenizers.Whitespace())
    wordpiece.decoder = decoders.WordPiece("##", True)
    yield "wordpiece-short", wordpiece

    trainer = trainers.WordLevelTrainer(vocab_size=2000, special_tokens=["?"], show_progress=False)
    yield "wordlevel", trained(models.WordLevel(unk_token="?"), trainer, pre_tokenizer=pre_tokenizers.Whitespace())

    def unigram(special, **steps):
        trainer = trainers.UnigramTrainer(vocab_size=1200, unk_token="<unk>", special_tokens=special, show_progress=False)
        return trained(models.Unigram(), trainer, latin, **steps)

    yield "unigram", unigram(["<unk>"], pre_tokenizer=pre_tokenizers.Metaspace())
    whole = unigram(["<unk>"])
    yield "unigram-whole", whole
    data = json.loads(unigram(["<unk>"] + list(BYTES), pre_tokenizer=pre_tokenizers.Metaspace()).to_str())
    data["model"]["byte_fallback"] = True
    data["decoder"] = {"type": "Sequence", "decoders": [{"type": "ByteFallback"}, {"type": "Metaspace", "replacement": "▁", "prepend_scheme": "always", "split": True}]}
    yield "unigram-fallback", Tokenizer.from_str(json.dumps(data))

    gpt2 = Tokenizer.from_file(str(FOLDER / "models" / "gpt2" / "tokenizer.json")).to_str()
    bert = Tokenizer.from_file(str(FOLDER / "models" / "bert-base-uncased" / "tokenizer.json")).to_str()
    ends = ("<|endoftext|>", 50256), ("the", 1169)
    for prefix in False, True:
        for regex in False, True:
            tokenizer = Tokenizer.from_str(gpt2)
            tokenizer.pre_tokenizer = pre_tokenizers.ByteLevel(prefix, True, regex)
            tokenizer.post_processor = processors.ByteLevel(trim_offsets=regex)
            yield "byte-level-%d%d" % (prefix, regex), tokenizer
        for trim in False, True:
            tokenizer = Tokenizer.from_str(gpt2)
            tokenizer.pre_tokenizer = pre_tokenizers.ByteLevel(prefix)
            tokenizer.post_processor = processors.RobertaProcessing(*ends, trim, prefix)
            yield "roberta-%d%d" % (prefix, trim), tokenizer
    tokenizer = Tokenizer.from_str(gpt2)
    tokenizer.post_processor = processors.Sequence(
        [processors.ByteLevel(trim_offsets=True), processors.TemplateProcessing("$A:0 the:1", "$A:1 the $B:0 the:2", [("the", 1169)])]
    )
    yield "processors", tokenizer
    tokenizer = Tokenizer.from_str(bert)
    tokenizer.post_processor = processors.BertProcessing(("[SEP]", 102), ("[CLS]", 101))
    yield "bert-processing", tokenizer
    for scheme in "always", "never", "first":
        for split in False, True:
            step = pre_tokenizers.Metaspace("▁", scheme, split)
            yield "metaspace-%s-%d" % (scheme, split), with_steps(pre_tokenizer=step, decoder=decoders.Metaspace("▁", scheme, split))
    tokenizer = Tokenizer.from_str(bert)
    tokenizer.enable_truncation(9, stride=2, direction="left")
    tokenizer.enable_padding(direction="left", pad_id=5, pad_type_id=1, pad_token="[unused4]", pad_to_multiple_of=4)
    yield "options", tokenizer
    tokenizer = Tokenizer.from_str(bert)
    tokenizer.enable_truncation(12)
    tokenizer.enable_padding(length=16)
    yield "options-fixed", tokenizer


def new():
    from tokenizers import piece_normalizers

    for prepend in "always", "never", "first":
        for match in "only_space", "any_unicode":
            step = piece_normalizers.Metaspace("_", prepend, match)
            yield "piece-metaspace-%s-%s" % (prepend, match), with_steps(piece_normalizer=step, pre_tokenizer=pre_tokenizers.Split("_", "merged_with_next"))
    # 0.23.2 gives other words here: for Oniguruma, \Z is only before the last line end.
    yield "splitter-last-lines", with_steps(pre_tokenizer=pre_tokenizers.Split(Regex(r"\Z\n|\w\Z"), "isolated"))
    yield "piece-prefix", with_steps(piece_normalizer=piece_normalizers.PrefixSpace())


def broken():
    """Changes of a good file, each with its name."""
    good = json.loads(with_steps(normalizer=normalizers.NFC(), pre_tokenizer=pre_tokenizers.Digits(True), decoder=decoders.Fuse()).to_str())
    good["post_processor"] = {"type": "TemplateProcessing", "single": [{"Sequence": {"id": "A", "type_id": 0}}], "pair": [{"Sequence": {"id": "A", "type_id": 0}}, {"Sequence": {"id": "B", "type_id": 1}}], "special_tokens": {}}

    def change(path, value):
        data = copy.deepcopy(good)
        place = data
        for key in path[:-1]:
            place = place[key]
        if value is None:
            del place[path[-1]]
        else:
            place[path[-1]] = value
        return data

    for step in "normalizer", "pre_tokenizer", "post_processor", "decoder", "model":
        yield "unknown-" + step, change([step, "type"], "Surprise")
        yield "typeless-" + step, change([step, "type"], None)
    yield "version", change(["version"], "3.0")
    yield "no-version", change(["version"], None)
    yield "no-model", change(["model"], None)
    yield "key", change(["surprise"], 1)
    yield "merges", change(["model", "merges"], ["a b"])
    yield "merge-form", change(["model", "merges"], ["ab"])
    yield "unknown-token", change(["model", "unk_token"], "nowhere")
    yield "fallback", change(["model", "vocab"], {"a": 0})
    yield "dropout", change(["model", "dropout"], 0.1)
    yield "vocabulary", change(["model", "vocab"], None)
    yield "number", change(["model", "vocab"], {"a": -1})
    yield "string-number", change(["model", "vocab"], {"a": "1"})
    yield "split-regex", change(["pre_tokenizer"], {"type": "Split", "pattern": {"Regex": "(a"}, "behavior": "Isolated", "invert": False})
    yield "split-behavior", change(["pre_tokenizer"], {"type": "Split", "pattern": {"String": "a"}, "behavior": "Sideways", "invert": False})
    yield "fixed-length", change(["pre_tokenizer"], {"type": "FixedLength", "length": 0})
    yield "delimiter", change(["pre_tokenizer"], {"type": "CharDelimiterSplit", "delimiter": ""})
    yield "charsmap", change(["normalizer"], {"type": "Precompiled", "precompiled_charsmap": "AAAA"})
    yield "template-single", change(["post_processor", "single"], [])
    yield "template-pair", change(["post_processor", "pair"], [{"Sequence": {"id": "B", "type_id": 1}}, {"Sequence": {"id": "A", "type_id": 0}}])
    yield "template-token", change(["post_processor", "single"], [{"SpecialToken": {"id": "x", "type_id": 0}}, {"Sequence": {"id": "A", "type_id": 0}}])
    yield "unigram-unknown", change(["model"], {"type": "Unigram", "unk_id": 7, "vocab": [["a", -1.0]], "byte_fallback": False})
    yield "unigram-none", change(["model"], {"type": "Unigram", "unk_id": None, "vocab": [["a", -1.0]], "byte_fallback": False})
    yield "wordpiece-unknown", change(["model"], {"type": "WordPiece", "unk_token": "[UNK]", "continuing_subword_prefix": "##", "max_input_chars_per_word": 100, "vocab": {"a": 0}})
    yield "wordlevel-unknown", change(["model"], {"type": "WordLevel", "unk_token": "[UNK]", "vocab": {"a": 0}})


def write(name, content):
    target = FOLDER / "models" / name / "tokenizer.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(content)


def main():
    count = 0
    for steps in (both, new) if IS_NEW else (both, old):
        for name, tokenizer in steps():
            kind = "v2-" if IS_NEW and steps is both else ""
            write("step-" + kind + name, tokenizer.to_str())
            count += 1
    if not IS_NEW:
        for name, data in broken():
            write("broken-" + name, json.dumps(data))
            count += 1
    print("wrote", count, "files with", tokenizers.__version__)


if __name__ == "__main__":
    FOLDER = pathlib.Path(sys.argv[1])
    main()
