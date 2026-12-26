# Writing files

A tokenizer that the library reads, builds or trains can be written as a
`tokenizer.json`. The Python library `tokenizers`, its Rust crate and this library
read the file again, and give the same numbers.

```smalltalk
| tokenizer |
tokenizer := TokTokenizer example.
tokenizer writeFile: 'tokenizer.json'.
tokenizer writeFile: 'tokenizer-old.json' version: '1.0'.
tokenizer fileString.
tokenizer fileStringOfVersion: '1.0' pretty: true.
```

`writeFile:` writes UTF-8, with each value on a line of its own and an indent of two
spaces, as `save` of the Python library does. `fileString` answers the same content
on one line, as `to_str` does.

## Which version

| Version | Read by | Written as |
| --- | --- | --- |
| 2.0, the default | `tokenizers` 1.0 and later | `tk_serialize::to_json` of `tokenizers` 1.0.1 writes it |
| 1.0 | `tokenizers` 0.23 and earlier, and 1.0 | `tokenizers` 0.23.2 writes it |

The keys come in the order of the Python library. A file of version 1.0 has the same
bytes as the file that `tokenizers` 0.23.2 writes for the same tokenizer, except for
the floats below.

A float, such as the score of a `Unigram` token, has the shortest spelling that gives
the same float back when the file is read. The reader of `tokenizers` can land one
step away from the nearest float, and so can this library, which reads as it does.
For such a float, the writer adds digits, as `tokenizers` does. Some floats of a training have
no spelling of 17 digits or fewer that this reader gives back. `tokenizers` then
writes the shortest spelling anyway, and the score changes by one step when the file
is read. This library tries spellings of 18 and 19 digits instead, which both readers
give back exactly.

## Read again, the same

Reading a written file again gives a tokenizer that writes the same file and gives
the same numbers. The [comparison](comparison.md) checks this for each file of the
comparison and each encoding of `tiktoken`, in both versions, with 5,000 texts. Then
[`written.py`](../comparison/written.py) checks that `tokenizers` 1.0.1 and 0.23.2
read the written files, and give the numbers of the original files, or those of
`tiktoken`.

## What a version cannot say

Version 2.0 has no place for `trim_offsets`, an option of the post-processors
`ByteLevel` and `RobertaProcessing` of version 1.0. It changes the places of the tokens
in the text, and nothing else. A file of version 2.0 leaves it out.

Version 1.0 has no place for these:

- The roles of the tokens, such as `bos_token`. They change no number, and the file
  leaves them out.
- A control token. Writing it is a `TokFileError`.
- A regular expression for the engine `fancy_regex` that Oniguruma reads in another
  way. Version 1.0 has Oniguruma only. An expression that both engines read in the same
  way is written: the library compares how it reads the expression in each syntax.
  The expression of `cl100k_base` in `tiktoken` has `\p{N}{1,3}+`, which Oniguruma
  reads as a repeated `\p{N}{1,3}` and not as a possessive one. Version 1.0 has it
  without that `+`, which changes nothing for `fancy_regex`.
- A `Metaspace` that cuts at any space, unless it also cuts the text before each `▁`
  and always puts one in front.
- A space put in front of the text without the bytes of `ByteLevel`.

Except for the roles, each of these is a `TokFileError` that says what version 1.0
cannot say.
