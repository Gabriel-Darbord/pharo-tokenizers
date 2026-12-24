# OpenAI's files

OpenAI publishes its vocabularies as `.tiktoken` files, for its library
[`tiktoken`](https://github.com/openai/tiktoken). Such a file holds the tokens and
their numbers, and nothing else. The pattern that cuts a text into words and the
special tokens are in the code of `tiktoken`, so you must name them:

```smalltalk
tokenizer := TokTokenizer
	fromTiktokenFile: 'o200k_base.tiktoken'
	pattern: #o200k
	specialTokens: { '<|endoftext|>' -> 199999. '<|endofprompt|>' -> 200018 }.
tokenizer countTokensIn: 'How many tokens does this text cost?'.
```

| Pattern | Files |
| --- | --- |
| `#r50k`, `#gpt2` | `r50k_base` |
| `#p50k` | `p50k_base` |
| `#cl100k` | `cl100k_base` |
| `#o200k` | `o200k_base` |

A string in place of the symbol is a regular expression of your own. What it does not
match is dropped, as in `tiktoken`.

This library does not download the files. `tiktoken` says in
[`openai_public.py`](https://github.com/openai/tiktoken/blob/0.14.0/tiktoken_ext/openai_public.py)
where they are, and which special tokens each encoding has.

## What to know

- `encode:` takes the spelling of a special token in a text as this token. In
  `tiktoken`, this is `encode(text, allowed_special="all")`. For `encode_ordinary`, send
  `encodesSpecialTokens: true` first.
- The pattern `#cl100k` is the one of `tiktoken` 0.14.0. It takes all white space at the
  end of a text as one piece. The files `tokenizer.json` of other projects have an older
  expression, which cuts after an end of line. The last tokens of such a text can differ.
- A chat costs more tokens than its texts: the service adds some around each message.
- A file must have a token for each of the 256 bytes. Otherwise a text could have no
  tokens, and you get a `TokFileError`.
