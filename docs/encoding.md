# Encode and decode

Every example on this page runs. It uses the small tokenizer of the library:

```smalltalk
tokenizer := TokTokenizer example.
```

For your own model, use `TokTokenizer fromFile: 'tokenizer.json'`, or `fromString:`
and `fromBytes:` when the file is not on disk.

## Encode a text

```smalltalk
encoding := tokenizer encode: 'low lower'.
encoding ids. "#(0 13 13 14 1)"
```

`ids` are the numbers for the model. The other arrays have one element for each
number:

| Message | Answers |
| --- | --- |
| `tokens` | the strings, as the vocabulary writes them |
| `places` | where the tokens are in the text |
| `wordIds` | the word that the token is a part of, from 0, or `nil` |
| `sequenceIds` | 0 for the first text, 1 for the second, or `nil` |
| `typeIds` | the text that the model must take the token for, 0 or 1 |
| `attentionMask` | 0 for padding, 1 for all other tokens |
| `specialTokensMask` | 1 for a token that is not from the text, 0 for the others |

`ids`, `typeIds` and the masks are what models ask for, often with the names
`input_ids`, `token_type_ids` and `attention_mask`.

## Places in the text

**A place counts the characters of the Pharo string, from 1.** It is an interval,
with the first and the last character of the token:

```smalltalk
encoding placeAt: 3. "(4 to: 7)"
encoding textAt: 3.  "' low'"
```

- The Python library counts from 0, and its second number is the place after the
  last character. Its `(3, 7)` is `4 to: 7` here.
- A place is always in the text that you gave, also when a step has changed the
  text for the model. The accents that a model does not read are still in the
  place of their word.
- A token that is not from the text, such as `<s>`, has the empty interval `1 to: 0`.
- Two tokens can have the same place. Many models write an emoji with three or four
  tokens, and each of them is one part of the same character.

## Two texts

Some models compare two texts, for example a question and an answer:

```smalltalk
pair := tokenizer encode: 'low' with: 'lower'.
pair sequenceIds. "#(0 1 1)"
pair textAt: 3.   "'er'"
```

`encodeAll:` encodes a collection of texts, and gives an array of encodings. For a pair,
put an array of two strings in the collection.

## Special tokens

The file of a model says which tokens go around a text. `encodeWithoutSpecialTokens:`
leaves them out.

A text can also hold the spelling of a special token. The tokenizer then takes it as
this token, as the Python library does. When the text comes from somebody that you do
not trust, ask for normal tokens instead:

```smalltalk
(tokenizer encodeWithoutSpecialTokens: '<s>') ids. "#(0)"
tokenizer encodesSpecialTokens: true.
(tokenizer encodeWithoutSpecialTokens: '<s>') size > 1. "true"
tokenizer encodesSpecialTokens: false.
```

## Cut to a length

A model reads a limited number of tokens. A `TokTruncation` cuts what is too long:

```smalltalk
tokenizer truncation: ((TokTruncation length: 4) stride: 1).
encoding := tokenizer encode: 'low lower low'.
encoding ids.         "#(0 13 13 1)"
encoding overflowing. "the other parts, each an encoding"
tokenizer truncation: nil.
```

- The length counts the special tokens too.
- The other parts are in `overflowing`. Each part begins with the last tokens of the
  part before it, as many as `stride:` says. So a sentence that is cut in two is whole
  in one of the parts.
- `direction: #Left` keeps the end of the text.
- For a pair, `strategy:` says which text gets shorter: `'LongestFirst'`,
  `'OnlyFirst'` or `'OnlySecond'`. When there is no room for what must stay, you get a
  `TokError`.
- The file of a model can have a truncation of its own. It is then already set.

## Padding

A model that runs on many texts at the same time needs them all of one length. A
`TokPadding` adds a token until they are:

```smalltalk
tokenizer padding: (TokPadding id: 1 token: '</s>').
batch := tokenizer encodeAll: #( 'low' 'low lower' ).
batch collect: [ :each | each ids ]. "two arrays of 5 numbers"
batch first attentionMask.           "#(1 1 1 0 0)"
tokenizer padding: nil.
```

Without another option, the longest text gives the length. `length:` sets a fixed
one, `multiple:` makes the length a multiple of a number, and `direction: #Left` puts
the padding first.

## Count

`countTokensIn:` gives the size of the encoding, special tokens included, without the
places and the words. `countTextTokensIn:` leaves the special tokens out.

```smalltalk
tokenizer countTokensIn: 'low lower'.     "5"
tokenizer countTextTokensIn: 'low lower'. "3"
```

## Back to text

```smalltalk
tokenizer decode: #( 0 13 13 14 1 ). "'low lower'"
tokenizer decode: #( 0 13 13 14 1 ) skipSpecialTokens: false. "'<s> low lower</s>'"
```

The text can differ from the one that was encoded, because many tokenizers change the
text first: they make it lower case, for example.

A model writes one token after the other. A decode stream gives the text of each as
soon as it is known:

```smalltalk
stream := tokenizer decodeStream.
#( 0 13 13 14 1 ) collect: [ :id | stream next: id ]. "#(nil 'low' ' low' 'er' nil)"
```

It answers `nil` when there is nothing to show yet. When a token holds only a part of
a character, the stream waits for the tokens with the rest.

## The vocabulary

```smalltalk
tokenizer idOf: 'er'.       "14"
tokenizer tokenOf: 14.      "'er'"
tokenizer vocabularySize.
```

`idOf:` and `tokenOf:` answer `nil` for what does not exist.

## Broken characters

A Pharo string can hold numbers that are no Unicode character, such as one half of a
pair of UTF-16. Each of them counts as the replacement character U+FFFD.

## Several processes

Several Pharo processes can use one tokenizer at the same time. Do not change its
options while another process uses it.
