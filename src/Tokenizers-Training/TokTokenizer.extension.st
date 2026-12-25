Extension { #name : 'TokTokenizer' }

{ #category : '*Tokenizers-Training' }
TokTokenizer >> wordsOf: aString do: aBlock [
	"Give aBlock the pieces that the model would get: the text after the normalizer, the piece normalizer and the pre-tokenizer. Unlike encoding, I do not look for the added tokens, as training in the Python library does not."

	| text |
	text := TokText on: aString tracked: false.
	normalizer ifNotNil: [ text := normalizer normalize: text ].
	pieceNormalizer ifNotNil: [ text := pieceNormalizer normalize: text opening: true ].
	text isEmpty ifTrue: [ ^ self ].
	preTokenizer ifNil: [ ^ aBlock value: text asString ].
	preTokenizer
		split: text
		from: 1
		to: text size
		do: [ :start :stop | aBlock value: (text stringFrom: start to: stop) ]
]
