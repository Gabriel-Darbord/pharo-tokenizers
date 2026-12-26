# Training

A trainer makes the vocabulary of a tokenizer from your own texts. The four trainers
of `tokenizers` 1.0.1 are here: WordLevel, BPE, WordPiece and Unigram. Given the same
words in the same order, they give the same tokens and merges as the Python library; see
[Comparison with Python](comparison.md) for how this is checked, and
[below](#what-is-different-from-the-python-library) for what changes with the order.

The trainers are in the package `Tokenizers-Training`, in the groups `default` and
`Training` of the baseline. Encoding does not need them, so the group `Core` loads
without them.

## Train a tokenizer

Make a tokenizer with the steps that cut the text, train its model, then use it or
write it:

```smalltalk
tokenizer := TokTokenizer new
	preTokenizer: TokPreTokenizer whitespaceSplit;
	yourself.
trainer := TokBPETrainer new
	vocabularySize: 16;
	specialTokens: #( '<unk>' );
	yourself.
trainer train: tokenizer on: #( 'low lower lowest' 'new newer newest' ).
(tokenizer encode: 'lowest') tokens. "#('lo' 'west')"
tokenizer writeFile: 'tokenizer.json'.
```

`train:on:` puts the trained model in the tokenizer, and the special tokens become its
added tokens. Set the normalizer, the pre-tokenizer and the decoder before the
training: the words are cut by them. [Building a tokenizer](building.md) shows these
steps, and [Writing files](writing.md) the file.

The texts can come from:

- a collection of strings: `train: tokenizer on: texts`;
- a stream of characters, read line by line: `train: tokenizer onLinesOf: aStream`;
- files in UTF-8, read line by line: `train: tokenizer onFiles: #( 'a.txt' 'b.txt' )`.

A file is read by pieces, so a file larger than the memory can be used. Only the
counts of the words stay in memory.

## Count the words first

A training begins with the words of the texts and how many times each one is seen.
`TokWordCounter` counts them. Its tokenizer runs the normalizer and the pre-tokenizer,
as before the model:

```smalltalk
counter := TokWordCounter on: tokenizer.
counter addTexts: #( 'the cat' 'the hat' ).
counter addFile: 'more.txt'.
counter counts. "an OrderedDictionary('the'->2 'cat'->1 'hat'->1 ...)"
```

The words keep the order in which they are first seen, so two trainings on the same
texts give the same result. Give the counter to a trainer with `train:`. It answers the
model, and changes no tokenizer:

```smalltalk
model := (TokWordLevelTrainer new vocabularySize: 100; yourself) train: counter.
```

## The trainers

All trainers have these options:

| Option | Meaning | Default |
| --- | --- | --- |
| `vocabularySize:` | The most tokens, special tokens included. | 30,000 (Unigram: 8,000) |
| `minimumFrequency:` | How many times a word or a pair must be seen to become a token. | 0 |
| `specialTokens:` | Strings or `TokAddedToken`s. They get the first numbers. | none |

### WordLevel

`TokWordLevelTrainer` makes each word a token. The words seen most often come first.
Words seen as often come in the order of the code points of their characters. `unknown:` names the token
for a word that is not in the vocabulary; give it as a special token too.

### BPE

`TokBPETrainer` starts with the characters, then joins the most frequent pair of
neighbours again and again, until the vocabulary is full. Of pairs seen as often, the
pair of the smallest numbers is joined first.

| Option | Meaning |
| --- | --- |
| `limitAlphabet:` | The most characters to keep: the most frequent ones. |
| `initialAlphabet:` | Characters to keep even when the texts do not have them. |
| `prefix:` | What a token inside a word has in front, such as `##`. |
| `suffix:` | What a token at the end of a word has at its end, such as `</w>`. |
| `maxTokenLength:` | The most characters of a token that a join makes. |
| `beByteLevel` | Train on the bytes of the words, as GPT-2 does. All 256 bytes are tokens. |

For a tokenizer like the one of GPT-2:

```smalltalk
tokenizer := TokTokenizer new
	preTokenizer: TokPreTokenizer gpt2;
	decoder: TokByteLevelDecoder new;
	yourself.
(TokBPETrainer new beByteLevel; vocabularySize: 1000; yourself)
	train: tokenizer onFiles: #( 'corpus.txt' ).
```

As in the Python library, a pair can be joined twice when a join makes it again in
other words. The list of merges then has it twice.

### WordPiece

`TokWordPieceTrainer` trains a BPE whose tokens inside a word start with `##`, and keeps
its vocabulary for a `TokWordPiece` model. It has the options of BPE. `unknown:` names
the token for a word that the vocabulary cannot write, `[UNK]` at first; give it as a
special token. `longestWord:` is the most characters of a word that the model cuts.

### Unigram

`TokUnigramTrainer` starts with the characters and the frequent substrings of the
words. It then gives each piece the probability that the words need, and drops the
pieces that matter least, until the vocabulary has its size.

| Option | Meaning | Default |
| --- | --- | --- |
| `unknown:` | The token for what the pieces cannot write. | none |
| `initialAlphabet:` | Characters to keep even when the texts do not have them. | none |
| `maxPieceLength:` | The most characters of a piece. | 16 |
| `seedSize:` | How many substrings to start with. | 1,000,000 |
| `shrinkingFactor:` | The part of the pieces kept at each step. | 0.75 |
| `subIterations:` | How many times the probabilities are computed at each step. | 2 |

The vocabulary must have room for every character of the texts. When it has not, the
training signals a `TokError`.

## Progress, and how to stop

Each trainer has a `TokTrainingProgress`. Each stage of the work, such as counting the
words or computing the merges, shows as a bar in the Pharo window. A block can also
get each step:

```smalltalk
trainer progress whenStepDo: [ :stage :current :total |
	Transcript show: stage; show: ' '; show: current printString; cr ].
```

`trainer progress stop`, sent from any process, stops the training at its next step
with `TokTrainingStopped`. The tokenizer keeps the model that it had, and the trainer
can train again:

```smalltalk
process := [ trainer train: tokenizer onFiles: files ] fork.
"later, from another process"
trainer progress stop.
```

## What is different from the Python library

- The texts of a training are read in the order given, by one process. The Python
  library reads them with several threads; its result does not depend on them.
- With a prefix or a suffix, which WordPiece always adds, BPE and WordPiece number the
  tokens that carry them in the order of the words, and so decide between pairs seen as
  often. The Python library takes the words in the order of a hash map with random seeds,
  so its tokens, their numbers and the order of the merges change from one run to the
  next: on 23 such trainings of the comparison, six runs gave six answers for 21 of them.
  This library takes the words in the order in which it first saw them, and gives each
  time the answer that the Python library gives for that order.
- When `limitAlphabet:` drops characters seen as often as characters it keeps, the
  Python library chooses among them in the order of a hash map, which changes from one
  run to the next. This library drops those of the lowest code points first.
- Unigram gives the characters that the texts lack, but that `initialAlphabet:` asks
  for, scores that differ by a small step from one to the next. The Python library
  gives them in the order of a hash set, which changes from one run to the next. This
  library gives them in the order of their code points.
- On a corpus without words, the Unigram trainer of the Python library stops with a
  panic. This library answers a model without pieces.

The trainers of `tokenizers` 1.0.1 are about 4,900 lines of Rust with their tests.
About 2,200 of them are a parity-aware BPE trainer, behind the optional feature
`parity-aware-bpe`: it trains on one corpus for each language and chooses at each merge
the language to improve. It is not ported, and Python cannot reach it. This library
translates the other trainers, about 2,650 lines, and keeps their notice: they come from
`tokenizers` 1.0.1 (commit 45b5067c), under the Apache License 2.0. The tests of the
reference trainers are ported, with their inputs and expected answers, in
`Tokenizers-Training-Tests`.

## A real use: a tokenizer for Pharo code

GPT-2 learned its tokens on English web pages. A tokenizer trained on Pharo code
writes Pharo code with fewer tokens, so a model that uses it sees more code at once.

`TokCodeTraining`, in the group `Comparison`, shows it. It sorts the packages of the
image by name, without those of this library, and leaves one package in ten out of the
training. The methods of the other packages train a tokenizer built as the one of
GPT-2: the same pre-tokenizer, bytes, and 50,257 tokens with `<|endoftext|>`. Then each
method of the packages left out is encoded by both tokenizers. The file of GPT-2 is one
of those that `comparison/references.sh` fetches, in `models/gpt2`:

```smalltalk
gpt2 := TokTokenizer fromFile: 'gpt2/tokenizer.json'.
TokCodeTraining new reportWith: gpt2.
```

In a Pharo 14 image with the tools of this project, this gave:

| | Trained on Pharo | GPT-2 |
| --- | ---: | ---: |
| Tokens of the 12,972 methods left out | 576,834 | 784,049 |
| Tokens per method, on average | 44.5 | 60.4 |
| Tokens per method, in the middle | 21 | 29 |

The trained tokenizer needs fewer tokens than GPT-2 for 12,393 of the 12,972
methods. The training on 124,663 methods took 11 seconds. `tokenizers` 1.0.1 reads the
trained file, and gives the same numbers. Another image has other packages, and gives
other numbers.

## Speed

A BPE training of 32,000 tokens on 100 MB of text takes about 10 seconds in one image,
after the words are counted. [Speed and memory](speed.md) gives the numbers next to
the reference, and the two designs that were measured.
