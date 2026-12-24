"""Write what tiktoken answers for the texts of the comparison.

    python3 comparison/reference_tiktoken.py FOLDER [NAME ...]

Run it with tiktoken 0.14.0. Reads FOLDER/encodings/NAME.tiktoken, takes the
pattern and the special tokens from the code of tiktoken, and writes
FOLDER/reference/tiktoken/NAME.jsonl: first the pattern and the special tokens,
then one line for each text.
"""
import json
import pathlib
import sys

import tiktoken
import tiktoken.load
import tiktoken_ext.openai_public as openai_public

import texts as generator


def load(folder, name):
    """The encoding of tiktoken, with the file of the folder in place of a download."""
    openai_public.load_tiktoken_bpe = lambda url, expected_hash: tiktoken.load.load_tiktoken_bpe(
        str(folder / "encodings" / url.rsplit("/", 1)[1]), expected_hash
    )
    return openai_public.ENCODING_CONSTRUCTORS[name]()


def answer(encoding, text):
    ids = encoding.encode(text, allowed_special="all")
    decoded, starts = encoding.decode_with_offsets(ids)
    assert decoded == text
    return {
        "text": text,
        "ids": ids,
        "ordinary": encoding.encode_ordinary(text),
        "starts": starts,
        # What half of the tokens stand for: a character can miss a part.
        "half": encoding.decode(ids[1::2]),
    }


def main():
    folder = pathlib.Path(sys.argv[1])
    texts = json.loads((folder / "texts" / "texts.json").read_text())
    for name in sys.argv[2:] or sorted(path.stem for path in folder.glob("encodings/*.tiktoken")):
        options = load(folder, name)
        encoding = tiktoken.Encoding(**options)
        target = folder / "reference" / "tiktoken" / (name + ".jsonl")
        target.parent.mkdir(parents=True, exist_ok=True)
        cases = texts + generator.with_tokens(sorted(options["special_tokens"]), 600, name)
        with open(target, "w") as out:
            out.write(json.dumps({"pattern": options["pat_str"], "special": options["special_tokens"]}) + "\n")
            for text in cases:
                out.write(json.dumps(answer(encoding, text), ensure_ascii=False) + "\n")
        print("tiktoken", tiktoken.__version__, name, len(cases), "cases", flush=True)


if __name__ == "__main__":
    main()
