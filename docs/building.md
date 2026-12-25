# Building a tokenizer

A tokenizer can come from a file, or be built in Pharo from its steps. A tokenizer
built so encodes, decodes and [writes its file](writing.md) as one that is read.

## The steps

A text goes through these steps, in this order. Only the model is needed.

| Step | Message | Examples |
| --- | --- | --- |
| Normalizer | `normalizer:` | `TokBertNormalizer`, `TokNormalizationForm nfkc`, `TokSequenceNormalizer` |
| Piece normalizer | `pieceNormalizer:` | `TokMetaspace` |
| Pre-tokenizer | `preTokenizer:` | `TokPreTokenizer bert`, `TokPreTokenizer gpt2`, `TokSplitPreTokenizer` |
| Model | `TokTokenizer model:` | `TokBPE`, `TokWordPiece`, `TokWordLevel`, `TokUnigram` |
| Template | `template:` or `templateSingle:pair:` | `[CLS] $A [SEP]` |
| Decoder | `decoder:` | `TokByteLevelDecoder`, `TokWordPieceDecoder`, `TokMetaspaceDecoder` |

The class comment of each step says what it does, with an example.

## A model

Each model takes its vocabulary. The tokens have the numbers from 0, in order.

```smalltalk
| bpe |
bpe := TokBPE tokens: #( 'l' 'o' 'w' 'lo' 'low' ) merges: #( #( 'l' 'o' ) #( 'lo' 'w' ) ).
bpe prepare.
(TokTokenizer model: bpe) encode: 'low'.

TokWordLevel vocabulary: (TokVocabulary fromStrings: #( '[UNK]' 'the' 'cat' )) unknown: '[UNK]'.
TokUnigram tokens: #( '<unk>' 'a' 'b' 'ab' ) scores: #( 0.0 -2.0 -2.0 -1.5 ) unknownId: 0.
```

A `TokBPE` takes its options, such as `unknown:`, `prefix:` or `beByteLevel`, before
`prepare`. A model of bytes, as the one of GPT-2, writes its tokens with the alphabet
of `ByteLevel`: `Ġ` for the space, and so on.

## A whole tokenizer

This is a small BERT:

```smalltalk
| tokenizer |
tokenizer := TokTokenizer model: (TokWordPiece
		vocabulary: (TokVocabulary fromStrings: #( '[UNK]' '[CLS]' '[SEP]' 'the' 'cat' '##s' ))
		unknown: '[UNK]'
		prefix: '##'
		longestWord: 100).
tokenizer
	normalizer: (TokBertNormalizer cleanText: true spaceIdeographs: true stripAccents: nil lowercase: true);
	preTokenizer: TokPreTokenizer bert;
	decoder: (TokWordPieceDecoder prefix: '##' cleanup: true).
#( '[UNK]' '[CLS]' '[SEP]' ) do: [ :each | tokenizer addSpecialToken: each ].
tokenizer templateSingle: '[CLS] $A [SEP]' pair: '[CLS] $A [SEP] $B:1 [SEP]:1'.
(tokenizer encode: 'The cats') ids. "#(1 3 4 5 2)"
```

`templateSingle:pair:` reads the form of the Python library. `$A`, or `$`, is the first
text, and `$B` the second one. A number after a colon is the type of the token. The
tokens of the template must be in the tokenizer before.

`metaspace:prepend:` sets the three steps of SentencePiece at once: the piece
normalizer, the pre-tokenizer and the decoder.

## Add tokens

Tokens can be added to any tokenizer, also one that was read from a file.

```smalltalk
| tokenizer |
tokenizer := TokTokenizer example.
tokenizer addToken: 'hello'.
tokenizer addSpecialToken: '<extra>'.
tokenizer addTokens: { (TokAddedToken content: '<sep>') beSpecial; isSingleWord: true; yourself }.
```

A token that the model has keeps its number. Another one gets the next free number.
`addToken:` looks for the token in the normalized text, as `add_tokens` of the Python
library does. `addSpecialToken:` looks for it in the text itself, and decoding can
leave it out. `TokAddedToken` has the other options.
