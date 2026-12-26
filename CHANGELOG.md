# Changelog

## Unreleased

- Read a `tokenizer.json` of version 1.0 or 2.0, with every type of step that
  `tokenizers` 1.0.1 knows. What is unknown or not supported is a `TokFileError`
  that names it.
- Encode a text, a pair or many texts, with special tokens, truncation, stride and
  padding. An encoding has the numbers, the tokens, the types, the masks, and for
  each token its place in the original text and its word.
- Write a tokenizer as a `tokenizer.json` of version 1.0 or 2.0. Reading it again
  gives the same tokenizer, and `tokenizers` 1.0.1 and 0.23.2 give the same numbers
  with it.
- Build a tokenizer in Pharo from its steps: a BPE model from its tokens and
  merges, the pre-tokenizers of GPT-2 and of SentencePiece, and a template in the
  form of the Python library. Add tokens to any tokenizer.
- Train a vocabulary with the four trainers of `tokenizers` 1.0.1: WordLevel, BPE
  (with bytes, prefixes and suffixes), WordPiece and Unigram, with all their options.
  They give the same tokens, numbers, merges and scores as the reference.
- Count the words of texts, streams and files larger than the memory, through the
  normalizer and the pre-tokenizer of a tokenizer.
- Show the progress of a training, and stop it from another process.
- Train BPE on 100 MB of text in one image, and measure two designs of it next to the
  reference.
- Write the floats of a training that no spelling of 17 digits gives back with 18 or
  19 digits, so that both versions of the Python library read them exactly.
- Compare 89 trainings with the trainers of `tokenizers` 1.0.1, and read the trained
  files with both versions of the Python library. With a prefix or a suffix, compare
  also with runs whose words come in a random order, as in the Python library.
- Decode numbers into text, all at once or one by one with a stream.
- Count the tokens of a text without building an encoding.
- Read `.tiktoken` vocabularies with the patterns of OpenAI or another one.
- Show the text of an encoding with its tokens in colours in the inspector.
- Compare the results with `tokenizers` 1.0.1 and 0.23.2 and with `tiktoken` 0.14.0
  on 17 models and on small files for each type of step.
