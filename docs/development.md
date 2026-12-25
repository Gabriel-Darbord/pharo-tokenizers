# Development

## Packages

| Package | What it holds |
| --- | --- |
| `Tokenizers` | the library, without any dependency |
| `Tokenizers-Inspector` | the pane that shows an encoding in the inspector |
| `Tokenizers-Training` | the word counter and the trainers, which encoding does not need |
| `Tokenizers-Tests` | the unit tests, and a test that runs the examples in the class comments |
| `Tokenizers-Training-Tests` | the tests of the trainers, with those ported from `tokenizers` 1.0.1 |
| `Tokenizers-Comparison` | reads what the Python libraries and the reference trainers answer, and compares |

The baseline has the groups `Core`, `Training` (`Core` and the trainers), `default`
(`Core`, the inspector and the trainers), `Tests` and `Comparison`. The tests and the
comparison do not load by default.

The trainers are a package of their own: with their helpers, such as the lattice and
the suffix array of Unigram, they are many classes, and an application that only
encodes does not need them. They change
nothing in `Tokenizers` but two small methods: `TokTokenizer>>model:`, and longer
spellings of some floats in `TokJSONWriter`.

A good place to start reading is the comment of `TokTokenizer`. The packages are
sorted by step: `Normalizers`, `PreTokenizers`, `Models`, `Decoders`. `Files` reads a
`tokenizer.json`, and first turns a file of version 1.0 into one of version 2.0.

## Tests

```smalltalk
Metacello new
	baseline: 'Tokenizers';
	repository: 'tonel:///path/to/pharo-tokenizers/src';
	load: 'Tests'.
```

Then run the packages `Tokenizers-Tests` and `Tokenizers-Training-Tests`. They need no
file and no network.

[Comparison with Python](comparison.md) says how to run the comparison, and
[Speed and memory](speed.md) how to measure a training.

## Continuous integration

`ci.yml` runs the tests and the comparison on the Pharo versions that are released.
`optional.yml` runs both on the development version of Pharo, which can break for
reasons outside of this repository, so a failure there does not stop a merge.

In CI the comparison takes one text of several, to be quick. Run it with all texts
before a change of a step.

## The tables of Unicode

`TokUnicodeData` holds the properties of the characters as strings in base 64. To make
them again:

```bash
python3 unicode/generate.py CACHE tables.json
```

```smalltalk
TokUnicodeData installFrom: 'tables.json' asFileReference.
```

The second line needs the package `Tokenizers-Comparison`. The script fetches the
files of Unicode, each of a fixed version. Do not take a newer version for a step
unless the Python library does: other tables give other numbers.
