# Regular expressions

Many files hold a regular expression that cuts a text into words, for example the one
of GPT-2:

```
's|'t|'re|'ve|'m|'ll|'d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+
```

Pharo's own regular expressions have no `\p{L}` and no `(?!…)`. The library has an
engine of its own for them, in the class `TokRegexPattern`:

```smalltalk
pattern := TokPattern regex: '\p{N}{1,3}'.
pattern matchesInString: 'in 2026'. "{ 4 to: 6. 7 to: 7 }"
```

## Why not pharo-pcre2

[pharo-pcre2](https://github.com/Gabriel-Darbord/pharo-pcre2) is a complete engine in
Pharo, and it reads `\p{L}` and `(?!…)`. It was the first choice. Three reasons are
against it here, checked with its version 2.4.0:

- **Time.** It reads the whole text again for each match. A tokenizer looks for one
  match after the other in a long text, so the time grows with the square of the
  length. A text of 82,000 characters took more than ten seconds with the expression of
  `cl100k_base`.
- **The version of Unicode.** The characters in `\p{L}` or `\p{N}` depend on it. The
  engine must know the same characters as the Python library, or the numbers differ.
- **The syntax.** The files are written for the engine Oniguruma. Some of them, for
  example the file of BLOOM, have a class inside of a class, as in `[^(\s|[.,!?])]`.
  PCRE2 reads this in another way.

It was still useful: on 3,000 random texts, both engines find the same places for the
seven expressions of the usual files.

## What the engine reads

- characters, `.`, classes with ranges, classes inside of classes, and `&&` for what
  two classes have in common;
- `\s \d \w \h` and their opposites, `\p{…}` and `\P{…}` with categories and scripts,
  and `[[:alpha:]]` and its relatives;
- groups, with or without a name, `|`, `* + ? {n,m}`, also lazy (`+?`) and without going
  back (`++`, `(?>…)`);
- `(?=…) (?!…) (?<=…) (?<!…)`, `^ $ \A \z \Z \b \B`;
- the flags `i`, `m` and `s`.

Everything else, such as `\1`, is a `TokFileError` that names it.

The meaning is the one of the Python library, and not always the one of Oniguruma
itself. `tokenizers` 1.0.0 runs the expressions with another engine, and changes some of
them first. For example, `[[:alpha:]]` holds only the letters of ASCII, and `\w` also
holds `²` outside of a class, but not inside of one. `\Z` matches before all the line
ends at the end of the text, and not only before the last one.

`^` does not match at the end of the text, also when the text ends with a line end. In a
lookaround it does match there, as in `(?<=^)`. A lookahead `(?=…)` that is the last
thing in the whole expression is not a lookaround for this rule: `\n(?=^)` does not match
the last line end, as `\n^` does not. These rules are for the syntax `oniguruma`, which is
the usual one. In the syntax `fancy_regex`, `^` with the flag `m` always matches there.

A few expressions, such as `(a*)*b`, try the same characters in more and more ways on some
texts, and would run for hours. The engine counts the ways that it tries for one match, and
stops with a `TokError` after some millions.

## The usual expressions

Most files repeat a few expressions: those of GPT-2, of `cl100k_base` and of
`o200k_base`. For these the library does not use the engine. `TokGPT2Pattern`,
`TokCl100kPattern` and `TokO200kPattern` do the same work with hand-written code, many
times faster. A test compares them with the engine.
