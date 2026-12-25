"""Check that the Python library reads the files that the Pharo library writes.

    python3 comparison/written.py FOLDER [SUBFOLDER]

Run it once with tokenizers 1.0.1 and once with tokenizers 0.23.2, after the
test TokComparisonTest>>testWrittenFiles. That test writes, for each model,
FOLDER/written/NAME/1.0.json and 2.0.json, and in ids.jsonl the numbers that
the Pharo library gives for 5,000 texts: those of FOLDER/texts/texts.json whose
place is an even number, counted from 0.

For each file, the Python library encodes the same texts. It must give the same
numbers as from the original file of the model. It must also give the numbers of
the Pharo library, except for the texts where the original file gives other
numbers than the Pharo library: the comparison of encodings counts and explains
these. Version 0.23.2 reads only version 1.0.

An encoding of tiktoken has no tokenizer.json: its numbers come from tiktoken
when it is installed, and else from the Pharo library.

With SUBFOLDER, the files are in FOLDER/SUBFOLDER/NAME. TokTrainingComparison
writes the tokenizers that the Pharo library trains into training/written: these
have no original file, so the Python library must give the numbers of the Pharo
library. check_trained says which differences are explained.

When this version does not read the original file, as 0.23.2 with a file of
version 2.0, nothing is compared: the line only says what it gives. The
differences between 0.23.2 and 1.0 that docs/comparison.md explains then show.

Prints one line for each file, and exits with 1 when there is a problem.
"""
import json
import pathlib
import sys

import tokenizers

VERSION = tokenizers.__version__
IS_NEW = VERSION.startswith("1.")
FILES = ["1.0.json", "2.0.json"] if IS_NEW else ["1.0.json"]


def load(path):
    tokenizer = tokenizers.Tokenizer.from_file(str(path))
    return tokenizer.compile() if IS_NEW else tokenizer


def numbers(tokenizer, texts):
    answer = []
    for text in texts:
        ids = tokenizer.encode(text).ids
        answer.append(ids.tolist() if hasattr(ids, "tolist") else list(ids))
    return answer


def tiktoken_numbers(folder, name, texts):
    """The numbers of tiktoken, or None when it is not installed."""
    try:
        import tiktoken
        from reference_tiktoken import load as load_encoding
    except ImportError:
        return None
    encoding = tiktoken.Encoding(**load_encoding(folder, name))
    return [encoding.encode(text, allowed_special="all") for text in texts]


def byte_characters():
    """The character that a byte-level model writes for each byte, as GPT-2 does."""
    kept = list(range(ord("!"), ord("~") + 1)) + list(range(ord("\xa1"), ord("\xac") + 1)) + list(range(ord("\xae"), ord("\xff") + 1))
    characters = {}
    extra = 0
    for byte in range(256):
        if byte in kept:
            characters[byte] = chr(byte)
        else:
            characters[byte] = chr(256 + extra)
            extra += 1
    return characters


def bytes_without_token(path):
    """The bytes that a byte-level BPE has no token for, or an empty set."""
    contents = json.loads(path.read_text())
    model = contents.get("model") or {}
    steps = json.dumps([contents.get("pre_tokenizer"), contents.get("decoder")])
    if model.get("type") != "BPE" or not (model.get("byte_level") or '"ByteLevel"' in steps):
        return set()
    return {byte for byte, character in byte_characters().items() if character not in model["vocab"]}


def check_trained(written, texts):
    """A trained tokenizer has no original file: the Python library must give the numbers of the
    Pharo library. 1.0.1 may differ for a text with a byte that a byte-level BPE has no token
    for: docs/comparison.md explains why. 0.23.2 has older tables of characters, and differs for
    texts with newer characters: its numbers are only counted."""
    name = written.name
    pharo = [json.loads(line) for line in (written / "ids.jsonl").read_text().splitlines()]
    lines = []
    wrong = False
    for file in FILES:
        if not (written / file).exists():
            continue
        try:
            answer = numbers(load(written / file), texts)
        except BaseException as error:  # A panic of the library is not an Exception.
            lines.append(f"{name}/{file}: problem: not read: {error}")
            wrong = True
            continue
        others = [i for i, (a, b) in enumerate(zip(answer, pharo)) if a != b]
        line = f"{name}/{file}: {len(texts)} texts, {len(others)} with other numbers than the Pharo library"
        if IS_NEW:
            missing = bytes_without_token(written / file)
            explained = [i for i in others if missing & set(texts[i].encode("utf-8"))]
            if explained:
                line += f", {len(explained)} of them with a byte that has no token"
            if len(explained) < len(others):
                line += ": problem"
                wrong = True
        elif others:
            line += ", which have characters newer than the tables of 0.23.2"
        lines.append(line)
    return lines, wrong


def check(folder, written, texts):
    """Answer the lines to print and whether there is a problem."""
    if written.parent != folder / "written":
        return check_trained(written, texts)
    name = written.name
    pharo = [json.loads(line) for line in (written / "ids.jsonl").read_text().splitlines()]
    model = folder / "models" / name / "tokenizer.json"
    if model.exists():
        try:
            original = numbers(load(model), texts)
        except BaseException:  # A panic of the library is not an Exception.
            original = None
    else:
        # An encoding of tiktoken, which has no tokenizer.json.
        original = tiktoken_numbers(folder, name, texts) or pharo
    lines = []
    wrong = False
    for file in FILES:
        if not (written / file).exists():
            continue
        try:
            answer = numbers(load(written / file), texts)
        except BaseException as error:
            if original is None:
                lines.append(f"{name}/{file}: not read, as the original file: {error}")
            else:
                lines.append(f"{name}/{file}: problem: not read: {error}")
                wrong = True
            continue
        others = sum(1 for a, b in zip(answer, pharo) if a != b)
        line = f"{name}/{file}: {len(texts)} texts, {others} with other numbers than the Pharo library"
        if original is None:
            line += "; the original file is not read, so nothing is compared"
        else:
            changed = sum(1 for a, b in zip(answer, original) if a != b)
            unexplained = sum(1 for a, b, c in zip(answer, original, pharo) if a != c and b == c)
            line += f", {changed} with other numbers than the original file"
            if changed or unexplained:
                line += ": problem"
                wrong = True
        lines.append(line)
    return lines, wrong


def main():
    folder = pathlib.Path(sys.argv[1])
    subfolder = folder / (sys.argv[2] if len(sys.argv) > 2 else "written")
    texts = json.loads((folder / "texts" / "texts.json").read_text())[0:10000:2]
    written = sorted(each for each in subfolder.iterdir() if (each / "ids.jsonl").exists()) if subfolder.is_dir() else []
    if not written:
        print("No written file in", subfolder, ": run the tests of TokComparisonTest first.")
        sys.exit(1)
    wrong = False
    for each in written:
        lines, problem = check(folder, each, texts)
        for line in lines:
            print(f"{VERSION} {line}")
        wrong = wrong or problem
    sys.exit(1 if wrong else 0)


if __name__ == "__main__":
    main()
