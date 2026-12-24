# Run a model from end to end

This page finds sentences that mean the same. It uses a small model,
[`all-MiniLM-L6-v2`](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2),
that turns a sentence into 384 numbers, its *embedding*. Two sentences with a similar
meaning have similar numbers.

[pharo-onnxruntime](https://github.com/Gabriel-Darbord/pharo-onnxruntime) runs the
model. This library makes the numbers that the model reads. The two do not depend on
each other, so load both:

```smalltalk
Metacello new
	baseline: 'Tokenizers';
	repository: 'github://Gabriel-Darbord/pharo-tokenizers:main/src';
	load.
Metacello new
	baseline: 'ONNXRuntime';
	repository: 'github://Gabriel-Darbord/pharo-onnxruntime:main/src';
	load.
ORTDownloader new download.
```

## The files

Download two files of the model, `tokenizer.json` and `onnx/model.onnx`. The second one
has 90 MB:

```bash
model=https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2/resolve/1110a243fdf4706b3f48f1d95db1a4f5529b4d41
curl -L -O $model/tokenizer.json
curl -L -O $model/onnx/model.onnx
```

## From sentences to numbers

```smalltalk
sentences := #(
	'The cat sleeps on the sofa.'
	'It will rain tomorrow morning.'
	'A kitten is napping on the couch.' ).
tokenizer := TokTokenizer fromFile: 'tokenizer.json'.
tokenizer truncation: (TokTruncation length: 256).
tokenizer padding: (TokPadding id: 0 token: '[PAD]').
encodings := tokenizer encodeAll: sentences.
```

The file of this model pads every text to 128 tokens. The padding that is set here
stops at the longest sentence, so the model has less to read.

## Run the model

The model asks for three arrays, with one row for each sentence. It answers 384 numbers
for each token:

```smalltalk
states := ORTSession onFile: 'model.onnx' do: [ :session |
	(session evaluate: {
		'input_ids' -> (encodings collect: [ :each | each ids asArray ]).
		'attention_mask' -> (encodings collect: [ :each | each attentionMask asArray ]).
		'token_type_ids' -> (encodings collect: [ :each | each typeIds asArray ]) })
		at: 'last_hidden_state' ].
```

## One embedding for each sentence

The embedding is the mean of the numbers of the tokens. The mask leaves the padding
out. Then each embedding gets the length 1, so that a simple product compares two of
them:

```smalltalk
embeddings := states with: encodings collect: [ :rows :encoding |
	| sum |
	sum := Array new: 384 withAll: 0.0.
	rows with: encoding attentionMask do: [ :row :mask |
		mask = 1 ifTrue: [ sum := sum + row ] ].
	sum / (sum inject: 0 into: [ :total :each | total + each squared ]) sqrt ].
closeness := [ :one :other | (one * other) sum ].
closeness value: embeddings first value: embeddings third.  "0.74"
closeness value: embeddings first value: embeddings second. "0.02"
```

The first sentence is close to the third one, though they share almost no word.

## The same as in Python

The script `comparison/sentences.py` of this repository asks the same model in Python, with
the library `sentence-transformers`, which of 100 sentences is the closest to each. The
code of this page finds the same one for all of them.
