# Speed and memory

A long text costs time in proportion to its length, also when it has no space. A
vocabulary of 250,000 tokens loads in less than a second.

These numbers are from one laptop with an Arm processor and Pharo 14, to give an idea.
The texts have a million characters: the Universal Declaration of Human Rights in all its
languages, and source code.

| File | Tokens | Load | Memory | Encode, languages | Encode, code | Count, code |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `bert-base-uncased` | 30,522 | 36 ms | 3 MB | 0.5 M/s | 0.9 M/s | 1.2 M/s |
| `gpt2` | 50,257 | 78 ms | 4 MB | 2.0 M/s | 2.9 M/s | 5.7 M/s |
| `Qwen3-0.6B` | 151,669 | 386 ms | 13 MB | 0.8 M/s | 1.0 M/s | 1.4 M/s |
| `xlm-roberta-base` | 250,002 | 660 ms | 28 MB | 0.7 M/s | 0.9 M/s | 1.5 M/s |

`M/s` is millions of tokens in one second.

## Measure it yourself

`TokBenchmark`, in the group `Comparison` of the baseline, makes such a table for every
model on your machine. [Comparison with Python](comparison.md) says how to get the files:

```smalltalk
(TokBenchmark folder: '/tmp/comparison') report.
```

## What to do for speed

- **Keep the tokenizer.** Loading the file is the slow part for a short text. One
  tokenizer can serve all of your code, and several processes at the same time.
- **Count when you need only the number.** `countTokensIn:` builds no encoding.
- **Encode long texts whole.** Do not cut a text yourself to make it faster: this is
  not needed, and changes the tokens at the cuts.

## How it is fast

- **The file is read once, as bytes.** `TokJSONReader` puts the vocabulary and the merges
  directly in their tables. It makes no string for each token, and no dictionary of the
  whole file.
- **The tables are arrays of numbers.** `TokStringTable` holds the bytes of all tokens one
  after the other, and `TokPairTable` holds the merges. A vocabulary has few objects, so
  the garbage collector has little to visit.
- **Words come again.** `TokPieceCache` remembers the tokens of the last words. It has a
  fixed size and does not grow.
- **A long word has another way.** For a short word, `TokBPE` looks at all pairs to find
  the next merge. This takes the square of the length, so a long word uses `TokHeap`, which
  gives the best pair at once.
- **The usual expressions are written by hand.** See
  [Regular expressions](patterns.md).
- **Places are followed only when a step changes the text.** A text that no
  normalizer changes needs no table of places.
