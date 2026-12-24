"""Make the character tables of Tokenizers from the Unicode Character Database.

    python3 unicode/generate.py CACHE OUTPUT

The files of the database are fetched from unicode.org into CACHE, each from one
fixed version. OUTPUT is a JSON file of base64 strings. In Pharo,

    TokUnicodeData installFrom: 'OUTPUT' asFileReference

writes them as methods of TokUnicodeData. Only the standard library is needed.

Each step of the `tokenizers` library follows its own version of Unicode, and a
newer version gives other tokens. The versions below were found by asking
tokenizers 1.0.0 about every character.
"""
import base64
import json
import pathlib
import sys
import urllib.request

ALL = range(0x110000)
CATEGORIES = "Cn Cc Cf Co Cs Ll Lm Lo Lt Lu Mc Me Mn Nd Nl No Pc Pd Pe Pf Pi Po Ps Sc Sk Sm So Zl Zp Zs".split()
GRAPHEME = "Other CR LF Control Extend ZWJ Regional_Indicator Prepend SpacingMark L V T LV LVT Extended_Pictographic".split()
ASCII_PUNCTUATION = set(map(ord, "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"))


class Database:
    def __init__(self, cache, version):
        self.cache, self.version = cache, version

    def lines(self, name):
        target = self.cache / (self.version + "-" + name.replace("/", "-"))
        if not target.exists():
            url = "https://www.unicode.org/Public/%s/ucd/%s" % (self.version, name)
            request = urllib.request.Request(url, headers={"User-Agent": "python-urllib"})
            with urllib.request.urlopen(request, timeout=120) as answer:
                target.write_bytes(answer.read())
        for line in target.read_text(encoding="utf-8").splitlines():
            line = line.split("#")[0].strip()
            if line:
                yield [field.strip() for field in line.split(";")]

    def characters(self):
        """Give (code point, fields) for each assigned character, the ranges unrolled."""
        first = None
        for fields in self.lines("UnicodeData.txt"):
            code = int(fields[0], 16)
            if fields[1].endswith("First>"):
                first = code
                continue
            start = first if fields[1].endswith("Last>") else code
            for each in range(start, code + 1):
                yield each, fields

    def categories(self):
        table = ["Cn"] * 0x110000
        for code, fields in self.characters():
            table[code] = fields[2]
        return table

    def ranges(self, name):
        for fields in self.lines(name):
            start, _, stop = fields[0].partition("..")
            yield range(int(start, 16), int(stop or start, 16) + 1), fields[1:]

    def having(self, name, *wanted):
        return {code for codes, value in self.ranges(name) if tuple(value) == wanted for code in codes}


def varint(number):
    out = bytearray()
    while number > 127:
        out.append(number & 127 | 128)
        number >>= 7
    out.append(number)
    return bytes(out)


def runs(values):
    """A byte for each character, written as (length of the run, value) pairs."""
    out, start = bytearray(), 0
    for index in range(1, len(values) + 1):
        if index == len(values) or values[index] != values[start]:
            out += varint(index - start) + bytes([values[start]])
            start = index
    return bytes(out)


def mappings(table):
    """Characters to sequences: distance from the last key, length, the sequence."""
    out, last = bytearray(), 0
    for code in sorted(table):
        out += varint(code - last) + varint(len(table[code]))
        for each in table[code]:
            out += varint(each)
        last = code
    return bytes(out)


def flags(cache):
    """One bit for each question the steps ask about a character."""
    old, nine, sixteen, new = (Database(cache, v).categories() for v in ("8.0.0", "9.0.0", "16.0.0", "18.0.0"))
    space = Database(cache, "17.0.0").having("PropList.txt", "White_Space")
    alphabetic = Database(cache, "16.0.0").having("DerivedCoreProperties.txt", "Alphabetic")
    out = []
    for code in ALL:
        category = sixteen[code]
        word = code in alphabetic or category in ("Nd", "Pc", "Mn", "Mc", "Me") or code in (0x200C, 0x200D)
        dropped = old[code] in ("Cc", "Cf", "Co") and code not in (9, 10, 13) or code in (0, 0xFFFD)
        out.append(
            (code in space)
            | word << 1
            | (new[code][0] == "N") << 2
            | (category[0] == "P" or code in ASCII_PUNCTUATION) << 3
            | dropped << 4
            | (old[code] == "Mn") << 5
            | (nine[code][0] == "M") << 6
            | (code in alphabetic) << 7
        )
    return out


def old_punctuation(cache):
    """1 for the signs of Unicode 8. The step Punctuation asks this table when it does more than isolate a sign."""
    old = Database(cache, "8.0.0").categories()
    return [int(old[code][0] == "P" or code in ASCII_PUNCTUATION) for code in ALL]


def lowercase(cache):
    table = {code: [int(f[13], 16)] for code, f in Database(cache, "18.0.0").characters() if f[13]}
    table[0x130] = [0x69, 0x307]
    return table


def normalization(cache):
    database = Database(cache, "17.0.0")
    single, compatible, classes = {}, {}, [0] * 0x110000
    for code, fields in database.characters():
        classes[code] = int(fields[3])
        if fields[5]:
            parts = fields[5].split()
            target = compatible if parts[0].startswith("<") else single
            target[code] = [int(p, 16) for p in parts if not p.startswith("<")]
    excluded = database.having("DerivedNormalizationProps.txt", "Full_Composition_Exclusion")

    def expand(code, tables):
        for table in tables:
            if code in table:
                return [x for part in table[code] for x in expand(part, tables)]
        return [code]

    def ordered(codes):
        out = []
        for code in codes:
            place = len(out)
            while classes[code] and place and classes[out[place - 1]] > classes[code]:
                place -= 1
            out.insert(place, code)
        return out

    canonical = {c: ordered(expand(c, [single])) for c in single}
    full = {c: ordered(expand(c, [single, compatible])) for c in {**single, **compatible}}
    return {
        "combiningClasses": runs(classes),
        "canonicalDecompositions": mappings(canonical),
        "compatibilityDecompositions": mappings({c: v for c, v in full.items() if canonical.get(c) != v}),
        "compositions": mappings({c: v for c, v in single.items() if len(v) == 2 and c not in excluded}),
    }


def graphemes(cache):
    """The low four bits are the break class, the next two the Indic conjunct class."""
    database = Database(cache, "17.0.0")
    table = [0] * 0x110000
    for code in database.having("emoji/emoji-data.txt", "Extended_Pictographic"):
        table[code] = GRAPHEME.index("Extended_Pictographic")
    for codes, value in database.ranges("auxiliary/GraphemeBreakProperty.txt"):
        for code in codes:
            table[code] = GRAPHEME.index(value[0])
    for bits, name in enumerate(("Linker", "Consonant", "Extend"), 1):
        for code in database.having("DerivedCoreProperties.txt", "InCB", name):
            table[code] |= bits << 4
    return table


def scripts(cache):
    """Numbers for the scripts of Unicode 9, as SentencePiece groups them. 0 joins its neighbours."""
    names, table = ["Any"], [0] * 0x110000
    for codes, value in Database(cache, "9.0.0").ranges("Scripts.txt"):
        name = "Han" if value[0] in ("Hiragana", "Katakana") else value[0]
        if name not in names:
            names.append(name)
        for code in codes:
            table[code] = names.index(name)
    table[0x30FC], table[0x20] = names.index("Han"), 0
    return table


def patternscripts(cache):
    """Every script of Unicode 16, for the patterns that name one."""
    names, table = ["Unknown"], [0] * 0x110000
    for codes, value in Database(cache, "16.0.0").ranges("Scripts.txt"):
        if value[0] not in names:
            names.append(value[0])
        for code in codes:
            table[code] = names.index(value[0])
    return names, table


def main():
    cache, output = map(pathlib.Path, sys.argv[1:3])
    cache.mkdir(parents=True, exist_ok=True)
    categories = Database(cache, "16.0.0").categories()
    names, table = patternscripts(cache)
    tables = {
        "categories": runs([CATEGORIES.index(c) for c in categories]),
        "flags": runs(flags(cache)),
        "oldPunctuation": runs(old_punctuation(cache)),
        "lowercase": mappings(lowercase(cache)),
        **normalization(cache),
        "graphemes": runs(graphemes(cache)),
        "scripts": runs(scripts(cache)),
        "patternScripts": runs(table),
        "patternScriptNames": " ".join(names).encode(),
    }
    for name, data in tables.items():
        print(name, len(data), "bytes")
    output.write_text(json.dumps({k: base64.b64encode(v).decode() for k, v in tables.items()}, indent=1) + "\n")


if __name__ == "__main__":
    main()
