# The files

A `tokenizer.json` describes the steps from a text to its numbers. The library reads
the versions 1.0 and 2.0 of this format, as `tokenizers` 1.0.1 does.

```smalltalk
TokTokenizer fromFile: 'tokenizer.json'.
TokTokenizer fromString: aString.
TokTokenizer fromBytes: aByteArray.
```

To write a tokenizer as a file, see [Writing files](writing.md).

## The steps

A text goes through them in this order:

1. **Added tokens.** Tokens such as `[MASK]` or `<|im_start|>` are found in the text
   and taken out of it. They have options: only as a whole word, with the spaces on
   their left or right, before or after the normalizer.
2. **Normalizer.** Changes the characters, for example to lower case.
3. **Pre-tokenizer.** Cuts the text into pieces, mostly words.
4. **Model.** Finds the tokens of each piece in the vocabulary.
5. **Post-processor.** Puts special tokens around the text. The text is cut to its
   maximum length before this, and padded after it.
6. **Decoder.** For the way back, from tokens to text.

| Step | Types |
| --- | --- |
| Normalizer | `Sequence`, `BertNormalizer`, `ByteLevel`, `Lowercase`, `NFC`, `NFD`, `NFKC`, `NFKD`, `Nmt`, `Precompiled`, `Prepend`, `Replace`, `Strip`, `StripAccents` |
| Pre-tokenizer | `Sequence`, `BertPreTokenizer`, `ByteLevel`, `CharDelimiterSplit`, `Digits`, `FixedLength`, `Metaspace`, `Punctuation`, `Split`, `UnicodeScripts`, `Whitespace`, `WhitespaceSplit` |
| Model | `BPE`, `Unigram`, `WordLevel`, `WordPiece` |
| Post-processor | `Sequence`, `BertProcessing`, `ByteLevel`, `RobertaProcessing`, `TemplateProcessing` |
| Decoder | `Sequence`, `BPEDecoder`, `ByteFallback`, `ByteLevel`, `CTC`, `Fuse`, `Metaspace`, `Replace`, `Strip`, `WordPiece` |

The options of each type work too. For `BPE` these are the unknown token, one or
several of them in a row, the bytes in place of an unknown character, the marks inside
and at the end of a word, and words that are tokens already.

## What is refused

A wrong number gives a bad answer of the model and no error, so it is hard to find.
For this reason the library refuses a file that it does not understand. Each of these
is a `TokFileError` when you load the file, and its text says where the problem is:

- a type or a version that is unknown;
- an unknown key at the top of the file;
- a value that is missing or of the wrong kind;
- a vocabulary and merges that do not fit together;
- a regular expression that the library [cannot read](patterns.md);
- a dropout. It cuts words at random, which helps to train a model, but gives other
  tokens each time.

An unknown key inside a step, the model, an added token, the truncation or the padding
is not an error. `tokenizers` 1.0.1 loads such a file and ignores the key, and this
library does the same.

An error while a text is encoded is a `TokError`: for example, a character that has no
token when the file names no unknown token.

## What surprises

These things are so in the Python library too, and the numbers of a model depend on
them:

- `UnicodeScripts` loses a text that has no letter of any script, such as one emoji.
- A `BPE` without an unknown token loses the characters that have no token.
- Different steps know different versions of Unicode. A character that is new in
  Unicode can be punctuation for one step and nothing for another. The class
  `TokUnicode` says which step follows which version.
