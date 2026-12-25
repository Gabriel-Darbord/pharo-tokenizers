# Comparison with Python

A wrong token gives no error, only a worse answer of the model. So the library is
compared with the Python libraries, on the files of public models and on small files
made for this purpose. A difference is a fault of this library, until somebody shows
that it is a fault of the other one.

## What is compared

| | Texts | Files |
| --- | --- | --- |
| Models | all | the `tokenizer.json` of each model in [`models.json`](../comparison/models.json) |
| Steps | one of several | a small file for each type of step and each of its options, made by [`steps.py`](../comparison/steps.py) with the Python library |
| Refused files | none | files that the Python library does not load |
| Encodings | all | the `.tiktoken` files of OpenAI |
| Written files | 5,000 | each file and encoding above that the library reads, written again in the versions 1.0 and 2.0 |

The texts are more than ten thousand, from [`texts.py`](../comparison/texts.py): the
Universal Declaration of Human Rights in all its languages, source code in Pharo and
other languages, emoji, and random strings with spaces, control characters and broken
forms. The spellings of the added tokens of each model come on top.

For each text the comparison looks at the numbers, the types, the masks, the places,
the words, the decoded text, and the parts that a decode stream gives. It also cuts and
pads texts and pairs with different options, and reads the whole vocabulary.

## Two versions of the Python library

`tokenizers` 1.0.1 is the reference for the numbers, the types, the attention mask, the
decoded text, and for which files are refused. But an encoding of 1.0.1 has nothing
else: this version gives no places, no words, no other masks and no windows.

For these, the reference is 0.23.2, the last version that has them. The two versions
do not always give the same numbers. When they differ, this library follows 1.0.1, and
the places of 0.23.2 for this text say nothing.

The comparison used 1.0.0 before 1.0.1. Before the change, both versions answered
every case of the comparison, and gave the same answers.

`tiktoken` 0.14.0 is the reference for the `.tiktoken` files.

## Run it

The script fetches the files, each at a fixed revision, and writes what Python
answers. It needs Python 3.10 or later. The answers for all texts take about 10 GB in the
folder:

```bash
comparison/references.sh /tmp/comparison
```

Then, in an image with the group `Comparison` of the baseline:

```smalltalk
(TokComparison folder: '/tmp/comparison' name: 'gpt2') run; report.
TokComparison runFolder: '/tmp/comparison'.
```

The first line answers a report for one file. The second one compares everything and
writes the reports on the standard output. After a comparison, `examples` answers the
texts that differ.

With `--every 10` the script takes one text of ten for the models, and the answers take
much less room. CI does this.

To check the [files that the library writes](writing.md), write them, and then let each
version of the Python library read them:

```smalltalk
TokWrittenComparison runFolder: '/tmp/comparison' names: (TokWrittenComparison namesIn: '/tmp/comparison').
```

```bash
/tmp/comparison/python/1.0.1/bin/python comparison/written.py /tmp/comparison
/tmp/comparison/python/0.23.2/bin/python comparison/written.py /tmp/comparison
```

## Known differences

Here Python is wrong, or older. The report counts each of these cases under its
reason, and every other difference as `DIFFERENT`. Python counts places from 0, and the
second number is the place after the last character. The examples below use this form
for both.

### Older tables of characters in 0.23.2

A character that is new in Unicode is a letter, a mark or a punctuation sign for 1.0.1,
and nothing for 0.23.2. The names of these reasons in the report:

- `other numbers in 0.23.2`. The file of `bert-base-uncased` cuts at punctuation. For
  `a᭽b`, with the punctuation sign U+1B7D of Unicode 14, 1.0.1 gives
  `a`, `[UNK]` and `b`, and 0.23.2 gives one `[UNK]`.
- `words not cut by 0.23.2 at punctuation that is too new for it`. The same text with the
  model of the file `step-splitter-bert`, which has a token for each byte. The numbers
  are the same, but the words are `0 1 1 1 2` here and `0 0 0 0 0` there.
- `words not cut by 0.23.2 at numbers that are too new for it`. The same for the
  pre-tokenizer `Digits` and the number U+12550 of Unicode 18.
- `places among marks that are too new for 0.23.2`. The normal form NFD puts the marks of a
  letter in a fixed order. 0.23.2 does not know the mark U+1DFA, and leaves it behind
  U+0301. The token of the text U+0301 U+1DFA with `bert-base-uncased` is at `(0, 1)` here
  and at `(0, 2)` there.

### Places in 0.23.2

- `places moved by 0.23.2 after a character without a token`. A `BPE` without an unknown
  token loses a character that has no token, and 0.23.2 forgets that it was there. For the
  character U+000B and `!`, the file of `bloomz-560m` gives one token, `!`. It is
  at `(1, 2)`, and 0.23.2 says `(0, 1)`.
- `places moved by 0.23.2 after a character that Precompiled removes`. The same for a
  control character that the normalizer `Precompiled` takes away. The file of
  `t5-small` gives one token `▁ab` for U+0005 and `ab`. It is at `(1, 3)`, and 0.23.2
  says `(0, 2)`.
- `words cut inside of a character by 0.23.2`. The file of `falcon-7b` has the
  pre-tokenizer `ByteLevel` before `Digits`. The first one writes the two bytes of `½` as
  the characters `Â` and `½`, and 0.23.2 then takes the second one for a number. So the
  two tokens of `½` are in the words 0 and 1, and here both are in the word 0.

### Classes such as `[[:alpha:]]` in 0.23.2

- `words of 0.23.2, where a class as [:alpha:] has all characters of Unicode`. In 1.0.1
  and here, such a class holds only characters of ASCII. The file
  `step-splitter-regex-posix` cuts `你好` into two words here, and 0.23.2 keeps one word.
  The numbers do not show it, because each byte is a token. The file
  `step-v2-splitter-regex-posix` has the same expression, and its numbers show where a
  word ends. They are the same here and in 1.0.1.

### A crash in 1.0.1

- `crash of the decoder Strip in 1.0.1`. The decoder `Strip` takes away a character at the
  start and at the end of a text, some number of times. When the text has fewer characters
  than that, 1.0.1 stops with `slice index starts at 1 but ends at 0`. The file
  `step-decoder-strip` takes up to two `a` at the start and one at the end, and crashes for
  the text `a`. This library answers what is left, here nothing.

### Not in the report

The comparison goes around these:

- With a maximum length, 0.23.2 stops to read a text as soon as it has enough tokens. The
  windows then miss the rest of the text. This library gives all of the windows. The
  scripts ask 0.23.2 for the whole text first, and cut it after that.
- When 0.23.2 cuts an encoding, it forgets from which text a token is.
- `get_vocab()` of 1.0.1 lists some added tokens under a second spelling, which
  `token_to_id()` does not know.
- In 0.23.2, `\Z` matches before the last line end of a text only. In 1.0.1 and here it
  matches before all the line ends at the end. The file `step-splitter-last-lines`
  compares this with 1.0.1.
- An expression with a repetition of something that can be empty, such as `(a*|b)+`, can
  match in two ways in 1.0.1, because it has two engines, and the rest of the expression
  decides which one runs. No file of the comparison has such an expression.
- In a lookaround, `^` matches at the end of a text that ends with a line end. In 1.0.1 it
  does not when it stands between two parts such as `\B`, `\Z` or another lookaround. For the
  text `a` and a line end, `\n(?!\B^)` finds nothing, and `\n(?!\B^\B)` finds the line end,
  although `\B` is true there. Here both find nothing.
- A lookbehind that can have several lengths, and that has a part such as `\b` in it, tries
  only one length in 1.0.1, or is refused. In ` ab`, `(?<=\b.|\b..)` finds the places after
  `a` and after `b`, and `(?<=\b.{1,2})` finds only the second one, although it means the
  same. Here both find both.
- 1.0.1 refuses a `BPE` whose prefix and suffix have more than 60 bytes together. 0.23.2
  and this library read it.
- With a stride that is not smaller than the number of tokens that are left for the text,
  1.0.1 cuts and says nothing, because it gives only the first window. 0.23.2 and this
  library signal an error, because the windows would never reach the end of the text.
