"""Fetch the files of the comparison, each at its pinned revision.

    python3 comparison/fetch.py FOLDER [NAME ...]

- FOLDER/models/NAME/tokenizer.json: the files of the models in models.json.
- FOLDER/encodings/NAME.tiktoken: the vocabularies of OpenAI. Their address has no
  revision, so models.json has the SHA-256 of each.
- FOLDER/texts/udhr.json: the paragraphs of the Universal Declaration of Human
  Rights in more than 400 languages.
- FOLDER/texts/code.json: source code in several programming languages, from
  the repository of the Python library.
- FOLDER/texts/pharo.json: methods in Pharo, from the repository of pharo-pcre2.

With names, only the files of these models and encodings are fetched, and the texts. A file
that is already there is not fetched again. Only the standard library is needed.
"""
import hashlib
import io
import json
import pathlib
import re
import sys
import tarfile
import urllib.request
import xml.etree.ElementTree as ElementTree

HERE = pathlib.Path(__file__).resolve().parent
CODE = (".rs", ".py", ".js", ".ts", ".toml", ".yml", ".sh", ".md", ".html", ".css")


def bytes_of(url):
    request = urllib.request.Request(url, headers={"User-Agent": "python-urllib"})
    with urllib.request.urlopen(request, timeout=300) as answer:
        return answer.read()


def write(target, content):
    target.parent.mkdir(parents=True, exist_ok=True)
    partial = target.with_suffix(".partial")
    partial.write_bytes(content)
    partial.rename(target)
    print("fetched", target)


def archive(source):
    """The name and the content of each file, read without unpacking on disk."""
    url = "https://github.com/%(repository)s/archive/%(revision)s.tar.gz" % source
    with tarfile.open(fileobj=io.BytesIO(bytes_of(url)), mode="r:gz") as files:
        for member in files:
            if member.isfile():
                yield member.name, files.extractfile(member).read()


def paragraphs(source):
    found = {}
    for name, content in archive(source):
        match = re.search(r"/data/udhr/udhr_(\w+)\.xml$", name)
        if match:
            texts = [" ".join((e.text or "").split()) for e in ElementTree.fromstring(content).iter() if e.tag.endswith("}para")]
            found[match.group(1)] = [text for text in texts if text]
    return dict(sorted(found.items()))


def code(source):
    found = {}
    for name, content in archive(source):
        if name.endswith(CODE) and len(content) < 60000:
            found[name.split("/", 1)[1]] = content.decode("utf-8", "replace")
    return dict(sorted(found.items()))


def pharo(source):
    """Each class and method of the Tonel files."""
    found = []
    for name, content in sorted(archive(source)):
        if name.endswith(".class.st"):
            text = content.decode("utf-8", "replace")
            found += [part.strip()[:3000] for part in re.split(r"\n\{ #category", text) if part.strip()]
    return found


def main():
    folder = pathlib.Path(sys.argv[1])
    wanted = set(sys.argv[2:])
    pinned = json.loads((HERE / "models.json").read_text())
    for model in pinned["models"]:
        target = folder / "models" / model["name"] / "tokenizer.json"
        if (not wanted or model["name"] in wanted) and not target.exists():
            write(target, bytes_of("https://huggingface.co/%(repository)s/resolve/%(revision)s/tokenizer.json" % model))
    for encoding in pinned["encodings"]:
        target = folder / "encodings" / (encoding["name"] + ".tiktoken")
        if (not wanted or encoding["name"] in wanted) and not target.exists():
            content = bytes_of("https://openaipublic.blob.core.windows.net/encodings/" + target.name)
            if hashlib.sha256(content).hexdigest() != encoding["sha256"]:
                sys.exit("not the file that is expected: " + target.name)
            write(target, content)
    for name, read in ("udhr", paragraphs), ("code", code), ("pharo", pharo):
        target = folder / "texts" / (name + ".json")
        if not target.exists():
            write(target, json.dumps(read(pinned[name]), ensure_ascii=False).encode())


if __name__ == "__main__":
    main()
