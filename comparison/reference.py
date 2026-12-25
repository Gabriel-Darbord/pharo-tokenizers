"""Write what the Python library answers for the texts of the comparison.

    python3 comparison/reference.py FOLDER [--every N] [NAME ...]

Run it once with tokenizers 1.0.1 and once with tokenizers 0.23.2, in two
virtual environments. The first one gives the numbers, the types, the masks and
the decoded text. Version 1 no longer gives the place of a token, its word and
the cutting with a stride: these come from the second one.

Reads FOLDER/models/NAME/tokenizer.json and FOLDER/texts/texts.json, and writes
FOLDER/reference/VERSION/NAME.jsonl, with one line for each case. For a model
that the version cannot load, the only line is {"error": MESSAGE}. The first line
of a model has its vocabulary. With --every, takes only one text of each N.
"""
import json
import pathlib
import sys

import tokenizers

import texts as generator

VERSION = tokenizers.__version__
IS_NEW = VERSION.startswith("1.")

# What each eighth text is compared with, in turn. "length" cuts and "to" pads.
OPTIONS = [
    {"plain": True},
    {"raw": True},
    {"length": 6, "cut": "Right"},
    {"length": 7, "cut": "Left"},
    {"to": 12, "pad": "Right"},
    {"multiple": 8, "pad": "Left"},
    {"length": 9, "cut": "Right", "to": 12, "pad": "Left"},
    {"length": 5, "cut": "Right", "plain": True},
]
WINDOWS = [
    {"length": 8, "stride": 0, "cut": "Right"},
    {"length": 8, "stride": 2, "cut": "Right"},
    {"length": 10, "stride": 3, "cut": "Left"},
    {"length": 20, "stride": 5, "cut": "Right", "strategy": "OnlySecond"},
    {"length": 20, "stride": 5, "cut": "Right", "strategy": "OnlyFirst"},
]


def cases(texts):
    for index, text in enumerate(texts):
        yield {"text": text}
        if index % 4 == 0:
            pair = texts[(index * 7 + 1) % len(texts)]
            if len(text) + len(pair) < 3000:
                yield {"text": text, "pair": pair}
        if index % 8 == 0 and len(text) < 3000:
            option = dict(OPTIONS[index // 8 % len(OPTIONS)], text=text)
            if index % 16 == 0:
                option["pair"] = texts[(index * 5 + 3) % len(texts)][:400]
            yield option
        if index % 10 == 0 and len(text) < 1500:
            option = dict(WINDOWS[index // 10 % len(WINDOWS)], text=text)
            if index % 20 == 0 or option.get("strategy"):
                option["pair"] = texts[(index * 3 + 2) % len(texts)][:400]
            yield option


class New:
    """Version 1."""

    def __init__(self, path):
        self.tokenizer = tokenizers.Tokenizer.from_file(path).compile()

    def vocabulary(self):
        return self.tokenizer.get_vocab()

    def answer(self, case):
        if "stride" in case:
            return None
        text = (case["text"], case["pair"]) if "pair" in case else case["text"]
        options = {}
        if "length" in case:
            options["truncation"] = tokenizers.Truncation(max_length=case["length"], direction=case["cut"].lower())
        if "pad" in case:
            options["padding"] = tokenizers.Padding(
                direction=case["pad"].lower(), pad_id=3, pad_type_id=1, pad_token="x", length=case.get("to"), pad_to_multiple_of=case.get("multiple")
            )
        encoding = self.tokenizer.encode(
            text, add_special_tokens="plain" not in case, encode_special_tokens="raw" in case, **options
        )
        ids = encoding.ids.tolist() if hasattr(encoding.ids, "tolist") else list(encoding.ids)
        answer = {
            "ids": ids,
            "types": list(map(int, encoding.type_ids)),
            "mask": list(map(int, encoding.attention_mask)),
        }
        if len(case) == 1:
            answer.update(self.decoded(ids))
        return answer

    def decoded(self, ids):
        try:
            return {
                "decoded": self.tokenizer.decode(ids),
                "all": self.tokenizer.decode(ids, skip_special_tokens=False),
                "steps": self.steps(ids, True),
                "all steps": self.steps(ids, False),
            }
        except BaseException as error:  # A panic of the library is not an Exception.
            return {"crash": str(error)}

    def steps(self, ids, skip):
        """The parts that a stream gives, or the message of an error."""
        stream = self.tokenizer.decode_stream(skip_special_tokens=skip)
        parts = []
        try:
            for each in ids:
                parts.append(stream.step(each))
        except Exception as error:
            parts.append({"error": str(error)})
        return parts


class Old:
    """Version 0.23."""

    def __init__(self, path):
        self.path = path
        self.tokenizer = tokenizers.Tokenizer.from_file(path)
        # What cuts a text into all of its windows: see whole.
        self.bare = tokenizers.Tokenizer.from_file(path)
        self.bare.no_truncation()
        self.bare.no_padding()
        self.processor = self.bare.post_processor

    def vocabulary(self):
        return self.tokenizer.get_vocab()

    def answer(self, case):
        if "stride" in case:
            return self.windows(case)
        if len(case) > (2 if "pair" in case else 1):
            return None
        encoding = self.tokenizer.encode(case["text"], case.get("pair"))
        if not encoding.overflowing:
            return self.places(encoding)
        first, second = self.whole(case)
        self.bare.enable_truncation(**self.tokenizer.truncation)
        if self.tokenizer.padding is not None:
            self.bare.enable_padding(**self.tokenizer.padding)
        return self.cut(self.bare.post_process(first, second, True))

    def whole(self, case):
        """The tokens of each text. encode() stops when it has enough of them, and loses the end of the text or
        numbers the words from another place. So encode without a length first, and cut after."""
        plain = dict(add_special_tokens=False)
        self.bare.no_padding()
        self.bare.no_truncation()
        self.bare.post_processor = tokenizers.processors.Sequence([])
        first = self.bare.encode(case["text"], **plain)
        second = self.bare.encode(case["pair"], **plain) if "pair" in case else None
        if self.processor is not None:
            self.bare.post_processor = self.processor
        return first, second

    def windows(self, case):
        first, second = self.whole(case)
        strategy = {"OnlyFirst": "only_first", "OnlySecond": "only_second"}.get(case.get("strategy"), "longest_first")
        try:
            self.bare.enable_truncation(case["length"], stride=case["stride"], strategy=strategy, direction=case["cut"].lower())
            encoding = self.bare.post_process(first, second, True)
        except BaseException as error:
            return {"error": str(error)}
        whole = [each.ids for each in (first, second) if each is not None]
        return {"whole": whole, "windows": [self.cut(each) for each in [encoding] + encoding.overflowing]}

    def cut(self, encoding):
        """What is left of an encoding does not know any more which text a token is from."""
        answer = self.places(encoding)
        del answer["sequences"]
        return answer

    def places(self, encoding):
        return {
            "ids": encoding.ids,
            "types": encoding.type_ids,
            "starts": [start for start, _ in encoding.offsets],
            "stops": [stop for _, stop in encoding.offsets],
            "words": encoding.word_ids,
            "sequences": encoding.sequence_ids,
            "special": encoding.special_tokens_mask,
        }


def write(folder, name, texts, every):
    target = folder / "reference" / VERSION / (name + ".jsonl")
    target.parent.mkdir(parents=True, exist_ok=True)
    path = folder / "models" / name / "tokenizer.json"
    with open(target, "w") as out:
        try:
            library = (New if IS_NEW else Old)(str(path))
        except BaseException as error:
            out.write(json.dumps({"error": str(error)}) + "\n")
            return "cannot load: " + str(error)
        out.write(json.dumps({"vocabulary": library.vocabulary()}, ensure_ascii=False) + "\n")
        added = [token["content"] for token in json.loads(path.read_text()).get("added_tokens") or []]
        count = 0
        if name.startswith(("step-", "broken-")):
            every *= 7  # there are many of these files, and what they do is small
        texts = texts[len(name) % every :: every]
        for case in cases(texts + generator.with_tokens(added, 600, name)):
            try:
                answer = library.answer(case)
            except BaseException as error:
                answer = {"error": str(error)}
            if answer is not None:
                out.write(json.dumps(dict(case, **answer), ensure_ascii=False) + "\n")
                count += 1
    return "%d cases" % count


def main():
    folder = pathlib.Path(sys.argv[1])
    texts = json.loads((folder / "texts" / "texts.json").read_text())
    names, every = sys.argv[2:], 1
    if names[:1] == ["--every"]:
        names, every = names[2:], int(names[1])
    names = names or sorted(path.parent.name for path in folder.glob("models/*/tokenizer.json"))
    for name in names:
        if name.startswith("broken-") and not IS_NEW:
            continue
        print(VERSION, name, write(folder, name, texts, every), flush=True)


if __name__ == "__main__":
    main()
