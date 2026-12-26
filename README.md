# Tokenizers for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-tokenizers/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-tokenizers/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Turn text into the numbers that a language model reads, and back.

A language model does not read letters. It reads numbers, and each number stands
for a small piece of text, a *token*. Each model has its own list of tokens, in a
file named `tokenizer.json`. This library reads this file and gives the same
numbers as the Python library
[`tokenizers`](https://github.com/huggingface/tokenizers) of Hugging Face. It also
reads the `.tiktoken` files of OpenAI.

It is written in Pharo only, and needs no other library.

## Install

Load the project in Pharo 13, 14 or 15:

```smalltalk
Metacello new
	baseline: 'Tokenizers';
	repository: 'github://Gabriel-Darbord/pharo-tokenizers:main/src';
	load.
```

## Example

This small tokenizer comes with the library, so the example runs without a file:

```smalltalk
tokenizer := TokTokenizer example.
encoding := tokenizer encode: 'low lower'.
encoding ids.        "#(0 13 13 14 1)"
encoding tokens.     "#('<s>' '▁low' '▁low' 'er' '</s>')"
encoding placeAt: 4. "(8 to: 9)"
tokenizer decode: encoding ids. "'low lower'"
```

For a real model, get its file `tokenizer.json`. Most models on
[Hugging Face](https://huggingface.co/models) have one, under "Files". Then:

```smalltalk
tokenizer := TokTokenizer fromFile: 'tokenizer.json'.
tokenizer countTokensIn: 'How many tokens does this text cost?'.
```

**The place of a token counts the characters of the Pharo string, from 1.** So
`text copyFrom: 8 to: 9` is the text of the token above. The Python library counts
from 0, and says `(7, 9)` for the same place.

Inspect an encoding to see the text with its tokens in colours.

## What it does

- Reads every type of step that `tokenizers` 1.0.1 knows. A type that it does not
  know is an error that names it, never a wrong number.
- Encodes one text, a pair, or many texts, with special tokens, a maximum length,
  windows that overlap, and padding.
- Says for each token its place in the original text, its word, and whether a
  model must look at it.
- Counts tokens without building the rest.
- Decodes numbers into text, all together or one by one while a model writes.
- Writes a tokenizer as a `tokenizer.json` of version 1.0 or 2.0, which the Python
  library reads.
- Builds a tokenizer in Pharo from its steps, and adds tokens to any tokenizer.
- Trains a vocabulary on your own texts, with the four trainers of `tokenizers`
  1.0.1: WordLevel, BPE, WordPiece and Unigram. They give the same tokens, and read
  files larger than the memory.

## What it does not do

- It does not fetch files. You give it the file of your model.
- It does not know chat templates, which put the messages of a conversation in one
  text.
- It does not run models. For that, see
  [pharo-onnxruntime](https://github.com/Gabriel-Darbord/pharo-onnxruntime).

## Documentation

- [Encode and decode](docs/encoding.md): everything that a tokenizer and an
  encoding answer, with places, pairs, lengths and padding.
- [The files](docs/files.md): the steps that a `tokenizer.json` can have, and what
  is refused.
- [Building a tokenizer](docs/building.md): the steps of a tokenizer, its model
  and its template, built in Pharo, and tokens added to it.
- [Writing files](docs/writing.md): write a tokenizer as a `tokenizer.json`, in
  the version that the Python library of your choice reads.
- [Training](docs/training.md): count the words of your texts, and train a
  vocabulary on them.
- [OpenAI's files](docs/tiktoken.md): `.tiktoken` vocabularies and their patterns.
- [Run a model from end to end](docs/embeddings.md): find sentences that mean the
  same, with pharo-onnxruntime.
- [Regular expressions](docs/patterns.md): why the library has its own engine.
- [Comparison with Python](docs/comparison.md): how the results are checked, and
  where the Python libraries are wrong.
- [Speed and memory](docs/speed.md): what costs time, and how to measure it.
- [Development](docs/development.md): the packages, the tests and the scripts.
- [Changelog](CHANGELOG.md)

## Related projects

- [BytePairEncoder](https://github.com/Ducasse/BytePairEncoder) shows how byte pair
  encoding works, step by step. Read it if you want to learn the algorithm.
- [pharo-huggingface](https://github.com/pharo-llm/pharo-huggingface),
  [pharo-infer](https://github.com/pharo-llm/pharo-infer) and
  [pharo-rag](https://github.com/pharo-llm/pharo-rag) work with models and texts,
  and could use this library to count and cut tokens.
- [pharo-ai/nlp](https://github.com/pharo-ai/nlp) and
  [CodeTokenizer](https://github.com/olekscode/CodeTokenizer) cut text and code into
  words. Words are not the tokens of a language model.

## Licence

This project has the [MIT](LICENSE) licence. What comes from somewhere else:

- The tables of characters in `TokUnicodeData` are made from the Unicode Character
  Database, under the [Unicode licence](unicode/LICENSE).
- The regular expressions of GPT-2 and of OpenAI's encodings, and the behaviour of
  every step, follow [`tokenizers`](https://github.com/huggingface/tokenizers)
  (Apache-2.0) and [`tiktoken`](https://github.com/openai/tiktoken) (MIT). No
  vocabulary of them is in this repository.
- The trainers translate those of `tokenizers` 1.0.1 and of two libraries it uses,
  under the Apache License 2.0 and the MIT licence. [`licenses`](licenses/README.md)
  names them, with their licences.
