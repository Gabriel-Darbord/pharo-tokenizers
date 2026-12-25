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

## Training

A BPE training of 32,000 tokens on 100 MB of text runs in one image. The text is
enwik8, the first 100 MB of an English Wikipedia, cut into words as GPT-2 does: it has
546,173 different words. These numbers are from the same laptop. The memory is the
largest memory of the whole process, as the system measures it, image included.

| Step | Pharo | `tokenizers` 1.0.1, one thread |
| --- | ---: | ---: |
| Count the words | 13 s, 204 MB | not measured |
| Train BPE on the counts | 10 s, 477 MB | 2.6 s, 547 MB |

Both trainings give the same 32,000 tokens and the same 31,744 merges, in the same order.
The reference counts its words in its own way, so only the training is compared.

### Two designs

A BPE training joins the most frequent pair of tokens, again and again. Each join
changes the pairs around it, in the words that have it. Two designs were measured:

- **A queue of pairs, each with its places.** This is the design of the reference, in
  `TokBPETraining`. Each join puts into the queue the pairs that it made more frequent,
  each with the list of words where it grew.
- **One list of places for each pair, updated late.** This is `TokBPELoggedTraining`, in
  the group `Comparison`. A pair keeps one list of words, which only grows; an entry of
  the queue knows a part of it. A word where the pair is gone stays in the list, and the
  join finds nothing there.

| Design | Time | Memory |
| --- | ---: | ---: |
| A queue of pairs with places (kept) | 10 s | 477 MB |
| One list of places for each pair | 12 s | 576 MB |

The first design is kept. The second one makes a list for each new pair as well, and
never frees its lists.

Two changes made the first design three times faster, with the same answer:

- **Pairs have their own dictionary.** A pair is one integer: the first token times 2 to
  the 32, plus the second one. The hash of such an integer puts all pairs of one first
  token side by side, and the search of a `Dictionary` then becomes very slow.
  `TokPairDictionary` mixes the two tokens instead.
- **The places are lists, not sets.** The changes of one word come together, so a list
  only has to skip the word that it has just added.

The rest of the difference with the reference is the price of objects: each word is an
object with two collections, and each entry of the queue is an object.

### Measure it yourself

`comparison/speed.sh` fetches the text, and runs each step in its own process. It needs
the virtual machine of Pharo, an image with the group `Comparison` loaded, and `cargo`:

```sh
comparison/speed.sh /tmp/speed path/to/Pharo path/to/image.image
```

A training shows its progress, and stops when it is asked to: see
[Training](training.md).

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
