# Development

## Packages

| Package | What it holds |
| --- | --- |
| `Tokenizers` | the library, without any dependency |
| `Tokenizers-Inspector` | the pane that shows an encoding in the inspector |
| `Tokenizers-Tests` | the unit tests, and a test that runs the examples in the class comments |
| `Tokenizers-Comparison` | reads what the Python libraries answer, and compares |

The baseline has the groups `Core`, `default` (`Core` and the inspector), `Tests` and
`Comparison`. The tests and the comparison do not load by default.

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

Then run the package `Tokenizers-Tests`. It needs no file and no network.

[Comparison with Python](comparison.md) says how to run the comparison.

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
