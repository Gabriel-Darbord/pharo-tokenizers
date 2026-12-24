"
I turn text into the numbers that a language model reads, and back. I am read from a file that comes with the model:

	TokTokenizer fromFile: 'tokenizer.json'.
	TokTokenizer fromTiktokenFile: 'cl100k_base.tiktoken' pattern: #cl100k specialTokens: { '<|endoftext|>' -> 100257 }

This example needs no file:

	| tokenizer encoding |
	tokenizer := TokTokenizer example.
	encoding := tokenizer encode: 'low lower'.
	encoding ids. ""#(0 13 13 14 1)""
	encoding tokens. ""#('<s>' '▁low' '▁low' 'er' '</s>')""
	tokenizer decode: encoding ids. ""'low lower'""
	tokenizer countTokensIn: 'low lower' ""5""

I give the same numbers as the Python library tokenizers for the same file.

A text goes through these steps:

1. the added tokens, such as [MASK], are taken out of the text (TokAddedVocabulary);
2. the normalizer changes the rest: lower case, accents (TokNormalizer);
3. the pre-tokenizer cuts it into pieces, mostly words (TokPreTokenizer);
4. the model finds the tokens of each piece (TokModel);
5. the template puts tokens around the text (TokTemplate), after a TokTruncation has cut it and before a TokPadding makes it longer.

The file says which steps there are. Only the last two are options that you can change: truncation: and padding:. Several processes can use me at the same time.
"
Class {
	#name : 'TokTokenizer',
	#superclass : 'Object',
	#instVars : [
		'normalizer',
		'addedTokens',
		'pieceNormalizer',
		'preTokenizer',
		'model',
		'template',
		'trimmer',
		'decoder',
		'truncation',
		'padding',
		'encodesSpecialTokens',
		'spaces'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'examples' }
TokTokenizer class >> example [
	"A small tokenizer for the examples in the comments of classes. It knows a few letters, and joins them to low, er and est."

	<sampleInstance>
	^ self fromString: '{
	"version": "1.0",
	"added_tokens": [
		{ "id": 0, "content": "<s>", "single_word": false, "lstrip": false, "rstrip": false, "normalized": false, "special": true },
		{ "id": 1, "content": "</s>", "single_word": false, "lstrip": false, "rstrip": false, "normalized": false, "special": true }
	],
	"pre_tokenizer": { "type": "Metaspace", "replacement": "▁", "prepend_scheme": "always", "split": true },
	"post_processor": {
		"type": "TemplateProcessing",
		"single": [ { "SpecialToken": { "id": "<s>", "type_id": 0 } }, { "Sequence": { "id": "A", "type_id": 0 } }, { "SpecialToken": { "id": "</s>", "type_id": 0 } } ],
		"pair": [ { "Sequence": { "id": "A", "type_id": 0 } }, { "Sequence": { "id": "B", "type_id": 1 } } ],
		"special_tokens": { "<s>": { "id": "<s>", "ids": [ 0 ], "tokens": [ "<s>" ] }, "</s>": { "id": "</s>", "ids": [ 1 ], "tokens": [ "</s>" ] } }
	},
	"decoder": { "type": "Metaspace", "replacement": "▁", "prepend_scheme": "always", "split": true },
	"model": {
		"type": "BPE",
		"unk_token": "<unk>",
		"vocab": { "<s>": 0, "</s>": 1, "<unk>": 2, "▁": 3, "l": 4, "o": 5, "w": 6, "e": 7, "r": 8, "s": 9, "t": 10, "lo": 11, "low": 12, "▁low": 13, "er": 14, "es": 15, "est": 16 },
		"merges": [ "l o", "lo w", "▁ low", "e r", "e s", "es t" ]
	}
}'
]

{ #category : 'instance creation' }
TokTokenizer class >> fromBytes: aByteArray [

	^ (TokFileReader on: aByteArray) tokenizer
]

{ #category : 'instance creation' }
TokTokenizer class >> fromFile: aFileReferenceOrString [
	"Read a tokenizer.json, of version 1.0 or 2.0."

	^ aFileReferenceOrString asFileReference binaryReadStreamDo: [ :in | self fromBytes: in upToEnd ]
]

{ #category : 'instance creation' }
TokTokenizer class >> fromString: aString [
	"Read the text of a tokenizer.json."

	^ self fromBytes: (TokUTF8 bytesOfString: aString)
]

{ #category : 'instance creation' }
TokTokenizer class >> fromTiktokenBytes: aByteArray pattern: aSymbolOrString specialTokens: aCollection [
	"What the pattern does not match is left out, as in tiktoken."

	| splitter |
	splitter := TokSplitPreTokenizer pattern: (TokTiktokenReader patternFor: aSymbolOrString) behavior: #Removed inverted: true.
	^ (self model: (TokTiktokenReader on: aByteArray) model)
		  preTokenizer: splitter;
		  addSpecialTokens: aCollection;
		  yourself
]

{ #category : 'instance creation' }
TokTokenizer class >> fromTiktokenFile: aFileReferenceOrString pattern: aSymbolOrString specialTokens: aCollection [
	"Read a vocabulary of OpenAI. The pattern is a name, such as #cl100k, or a regular expression, and the special tokens are associations from a text to a number: see TokTiktokenReader."

	^ aFileReferenceOrString asFileReference binaryReadStreamDo: [ :in |
		  self fromTiktokenBytes: in upToEnd pattern: aSymbolOrString specialTokens: aCollection ]
]

{ #category : 'instance creation' }
TokTokenizer class >> model: aModel [
	"A tokenizer without any other step."

	^ self new setModel: aModel
]

{ #category : 'private' }
TokTokenizer >> add: anInterval of: aCollector piece: aPiece to: anEncoding [

	| offset |
	offset := anEncoding filledSize.
	anInterval do: [ :i |
			anEncoding
				addId: (aCollector idAt: i)
				typeId: aPiece typeId
				from: (aCollector startAt: i)
				to: (aCollector stopAt: i)
				word: (aCollector wordAt: i)
				sequence: aPiece sequence ].
	trimmer ifNil: [ ^ self ].
	anInterval doWithIndex: [ :i :index |
			| id |
			id := aCollector idAt: i.
			(self hasSpaceAtEnd: id) ifTrue: [
					trimmer
						start: (aCollector startAt: i)
						stop: (aCollector stopAt: i)
						token: (self textOfToken: id at: offset + index in: anEncoding)
						isFirst: index = 1
						do: [ :start :stop | anEncoding placeAt: offset + index from: start to: stop ] ] ]
]

{ #category : 'initialization' }
TokTokenizer >> addSpecialTokens: aCollection [
	"Associations from the text of each token to its number."

	addedTokens addSpecialTokens: aCollection
]

{ #category : 'initialization' }
TokTokenizer >> addTokens: aCollection [
	"Set the model and the normalizer first: they say which numbers the tokens have, and what is looked for in a text."

	addedTokens addAll: aCollection model: model normalizer: normalizer
]

{ #category : 'accessing' }
TokTokenizer >> addedTokens [
	"A TokAddedVocabulary."

	^ addedTokens
]

{ #category : 'private' }
TokTokenizer >> assemble: texts from: collectors parts: intervals specialTokens: aBoolean [

	| encoding pieces |
	pieces := template piecesFor: collectors size.
	encoding := TokEncoding new: (intervals sumNumbers: [ :each | each size ]) + (aBoolean
			             ifTrue: [ template countAddedTo: collectors size ]
			             ifFalse: [ 0 ]).
	encoding tokenizer: self texts: texts.
	pieces do: [ :piece |
			piece sequence
				ifNil: [ aBoolean ifTrue: [ piece ids do: [ :id | encoding addId: id typeId: piece typeId ] ] ]
				ifNotNil: [ :sequence |
						self
							add: (intervals at: sequence + 1)
							of: (collectors at: sequence + 1)
							piece: piece
							to: encoding ] ].
	^ encoding
]

{ #category : 'private' }
TokTokenizer >> assemble: anArray specialTokens: aBoolean [
	"Cut the texts to the length of the truncation, and put the template around the parts."

	| collectors parts encoding |
	collectors := anArray collect: [ :each | self tokenize: each into: TokTokenCollector new ].
	parts := self partsOf: collectors specialTokens: aBoolean.
	encoding := self
		            assemble: anArray
		            from: collectors
		            parts: (parts collect: [ :each | each first ])
		            specialTokens: aBoolean.
	encoding overflowing: ((self overflowOf: parts) collect: [ :each |
				 self
					 assemble: anArray
					 from: collectors
					 parts: each
					 specialTokens: aBoolean ]).
	^ encoding
]

{ #category : 'private' }
TokTokenizer >> bytesOf: ids skipSpecialTokens: aBoolean [

	^ ByteArray streamContents: [ :out |
			  ids do: [ :id |
					  (aBoolean and: [ self isSpecial: id ]) ifFalse: [
							  (model bytesOf: id)
								  ifNotNil: [ :bytes | out nextPutAll: bytes ]
								  ifNil: [ (addedTokens textOf: id) ifNotNil: [ :text | out nextPutAll: (TokUTF8 bytesOfString: text) ] ] ] ] ]
]

{ #category : 'encoding' }
TokTokenizer >> countTextTokensIn: aString [
	"The number of tokens of the text alone."

	^ (self tokenize: aString into: TokTokenCounter new) size
]

{ #category : 'encoding' }
TokTokenizer >> countTokensIn: aString [
	"The size of the encoding of a text, special tokens and all, without the encoding. A truncation or a padding does not change it."

	^ (self countTextTokensIn: aString) + (template countAddedTo: 1)
]

{ #category : 'decoding' }
TokTokenizer >> decode: ids [
	"The text of a collection of numbers. Special tokens are left out, and so is a number that no token has."

	^ self decode: ids skipSpecialTokens: true
]

{ #category : 'decoding' }
TokTokenizer >> decode: ids skipSpecialTokens: aBoolean [

	| tokens |
	model isByteLevel ifTrue: [ ^ TokUTF8 stringFrom: (self bytesOf: ids skipSpecialTokens: aBoolean) ].
	tokens := Array streamContents: [ :out |
		          ids do: [ :id |
			          (aBoolean and: [ self isSpecial: id ]) ifFalse: [ (self tokenOf: id) ifNotNil: [ :token | out nextPut: token ] ] ] ].
	tokens ifEmpty: [ ^ '' ].
	^ decoder
		  ifNil: [ String streamContents: [ :out | tokens do: [ :each | out nextPutAll: each ] separatedBy: [ out space ] ] ]
		  ifNotNil: [ decoder decode: tokens ]
]

{ #category : 'decoding' }
TokTokenizer >> decodeStream [
	"Answer a TokDecodeStream, to decode numbers one by one while a model writes them. Special tokens are left out."

	^ self decodeStreamSkippingSpecialTokens: true
]

{ #category : 'decoding' }
TokTokenizer >> decodeStreamSkippingSpecialTokens: aBoolean [

	^ TokDecodeStream on: self skippingSpecialTokens: aBoolean
]

{ #category : 'accessing' }
TokTokenizer >> decoder [

	^ decoder
]

{ #category : 'initialization' }
TokTokenizer >> decoder: aDecoderOrNil [

	decoder := aDecoderOrNil
]

{ #category : 'encoding' }
TokTokenizer >> encode: aString [
	"Answer a TokEncoding, with the special tokens that the model asks for."

	^ self encodeTexts: { aString } specialTokens: true
]

{ #category : 'encoding' }
TokTokenizer >> encode: aString with: anotherString [
	"Answer a TokEncoding of two texts, for a model that compares them."

	^ self
		  encodeTexts: {
				  aString.
				  anotherString }
		  specialTokens: true
]

{ #category : 'encoding' }
TokTokenizer >> encodeAll: aCollection [
	"Answer an encoding for each string. For a pair, give an array of two strings. Padding, when there is one, gives all of them the length of the longest."

	| encodings |
	encodings := aCollection asArray collect: [ :each | self assemble: (self textsOf: each) specialTokens: true ].
	padding ifNotNil: [ padding pad: encodings ].
	^ encodings
]

{ #category : 'encoding' }
TokTokenizer >> encodeTexts: anArray specialTokens: aBoolean [
	"anArray has one or two strings."

	| encoding |
	encoding := self assemble: anArray specialTokens: aBoolean.
	padding ifNotNil: [ padding pad: { encoding } ].
	^ encoding
]

{ #category : 'encoding' }
TokTokenizer >> encodeWithoutSpecialTokens: aString [
	"The tokens of the text and no others. When the text itself has the text of a special token, it is still found."

	^ self encodeTexts: { aString } specialTokens: false
]

{ #category : 'options' }
TokTokenizer >> encodesSpecialTokens [

	^ encodesSpecialTokens
]

{ #category : 'options' }
TokTokenizer >> encodesSpecialTokens: aBoolean [
	"With true, the text <|endoftext|> is a text like any other, and not the token that controls the model. Use it for text that comes from somebody else."

	encodesSpecialTokens := aBoolean
]

{ #category : 'private' }
TokTokenizer >> hasSpaceAtEnd: anId [
	"Whether a token can start or end with a space. Each answer is kept: 1 is yes, and 2 is no."

	| known |
	spaces ifNil: [ spaces := ByteArray new: (model highestId max: addedTokens highestId) + 1 ].
	known := spaces at: anId + 1.
	known = 0 ifTrue: [
			| token |
			token := self tokenOf: anId.
			known := (((addedTokens at: anId) isNotNil and: [ (addedTokens at: anId) takesSpace ]) or: [
				          token isNotEmpty and: [ (trimmer isSpace: token first) or: [ trimmer isSpace: token last ] ] ])
				         ifTrue: [ 1 ]
				         ifFalse: [ 2 ].
			spaces at: anId + 1 put: known ].
	^ known = 1
]

{ #category : 'vocabulary' }
TokTokenizer >> idOf: aString [
	"The number of a token, written as in the vocabulary, or nil."

	^ (addedTokens idOf: aString) ifNil: [ (model idOf: aString) ifNil: [ addedTokens idOfText: aString ] ]
]

{ #category : 'initialization' }
TokTokenizer >> initialize [

	super initialize.
	addedTokens := TokAddedVocabulary new.
	template := TokTemplate plain.
	encodesSpecialTokens := false
]

{ #category : 'vocabulary' }
TokTokenizer >> isSpecial: anId [

	^ (addedTokens at: anId) ifNil: [ false ] ifNotNil: [ :token | token isSpecial ]
]

{ #category : 'accessing' }
TokTokenizer >> model [

	^ model
]

{ #category : 'private' }
TokTokenizer >> normalizeAndTokenize: aText opening: aBoolean into: aSink [
	"aText has no added token but the normalized ones. aBoolean says whether it is the start of the whole text."

	| text |
	text := normalizer ifNil: [ aText ] ifNotNil: [ normalizer normalize: aText ].
	addedTokens
		cut: text
		normalized: true
		keepingSpecial: encodesSpecialTokens
		do: [ :start :stop :token |
				token
					ifNil: [ self preTokenize: (text copyFrom: start to: stop) opening: (aBoolean and: [ start = 1 ]) into: aSink ]
					ifNotNil: [
							aSink startWord.
							aSink
								addToken: token id
								of: text
								from: start
								to: stop ] ]
]

{ #category : 'accessing' }
TokTokenizer >> normalizer [

	^ normalizer
]

{ #category : 'initialization' }
TokTokenizer >> normalizer: aNormalizerOrNil [

	normalizer := aNormalizerOrNil
]

{ #category : 'private' }
TokTokenizer >> overflowOf: parts [
	"Every way to choose a part of each text, but for the first parts together. The parts that only the second text has left come last."

	| first second |
	first := parts first.
	parts size = 1 ifTrue: [ ^ first allButFirst collect: [ :each | { each } ] ].
	second := parts second.
	^ Array streamContents: [ :out |
			  first allButFirst do: [ :a |
					  second do: [ :b |
							  out nextPut: {
									  a.
									  b } ] ].
			  second allButFirst do: [ :b |
					  out nextPut: {
							  first first.
							  b } ] ]
]

{ #category : 'options' }
TokTokenizer >> padding [

	^ padding
]

{ #category : 'options' }
TokTokenizer >> padding: aPaddingOrNil [
	"Give encodings the same length, or not, with nil."

	padding := aPaddingOrNil
]

{ #category : 'private' }
TokTokenizer >> partsOf: collectors specialTokens: aBoolean [

	| added |
	truncation ifNil: [ ^ collectors collect: [ :each | { (1 to: each size) } ] ].
	added := aBoolean
		         ifTrue: [ template countAddedTo: collectors size ]
		         ifFalse: [ 0 ].
	^ truncation partsOf: (collectors collect: [ :each | each size ]) keeping: truncation length - added
]

{ #category : 'accessing' }
TokTokenizer >> pieceNormalizer [

	^ pieceNormalizer
]

{ #category : 'initialization' }
TokTokenizer >> pieceNormalizer: aPieceNormalizerOrNil [

	pieceNormalizer := aPieceNormalizerOrNil
]

{ #category : 'private' }
TokTokenizer >> preTokenize: aText opening: aBoolean into: aSink [

	| text |
	text := pieceNormalizer ifNil: [ aText ] ifNotNil: [ pieceNormalizer normalize: aText opening: aBoolean ].
	text isEmpty ifTrue: [ ^ self ].
	preTokenizer ifNil: [
			aSink startWord.
			^ model
				  tokenize: text
				  from: 1
				  to: text size
				  into: aSink ].
	preTokenizer
		split: text
		from: 1
		to: text size
		do: [ :start :stop |
				aSink startWord.
				model
					tokenize: text
					from: start
					to: stop
					into: aSink ]
]

{ #category : 'accessing' }
TokTokenizer >> preTokenizer [

	^ preTokenizer
]

{ #category : 'initialization' }
TokTokenizer >> preTokenizer: aPreTokenizerOrNil [

	preTokenizer := aPreTokenizerOrNil
]

{ #category : 'initialization' }
TokTokenizer >> setModel: aModel [

	model := aModel
]

{ #category : 'accessing' }
TokTokenizer >> template [

	^ template
]

{ #category : 'initialization' }
TokTokenizer >> template: aTemplate [

	template := aTemplate
]

{ #category : 'private' }
TokTokenizer >> textOfToken: anId at: anIndex in: anEncoding [
	"An added token can have taken white space of the text that is not in its own text."

	^ ((addedTokens at: anId) isNotNil and: [ (addedTokens at: anId) takesSpace ])
		  ifTrue: [ anEncoding textAt: anIndex ]
		  ifFalse: [ self tokenOf: anId ]
]

{ #category : 'private' }
TokTokenizer >> textsOf: aStringOrPair [
	"Answer an array of one or two strings."

	aStringOrPair isString ifTrue: [ ^ { aStringOrPair } ].
	(aStringOrPair isArray and: [ aStringOrPair size = 2 and: [ aStringOrPair allSatisfy: [ :each | each isString ] ] ]) ifFalse: [
		TokError signal: ('Expected a string or an array of two strings, and not {1}.' format: { aStringOrPair printString }) ].
	^ aStringOrPair
]

{ #category : 'vocabulary' }
TokTokenizer >> tokenOf: anId [
	"The token with this number, as the vocabulary writes it, or nil."

	^ (addedTokens textOf: anId) ifNil: [ model tokenOf: anId ]
]

{ #category : 'encoding' }
TokTokenizer >> tokenize: aString into: aSink [
	"Give a sink the tokens of a string, in order. The sink answers the messages of TokTokenCollector for adding. Answer the sink."

	| text |
	text := TokText on: aString tracked: aSink needsPlaces.
	addedTokens
		cut: text
		normalized: false
		keepingSpecial: encodesSpecialTokens
		do: [ :start :stop :token |
				token ifNil: [ self normalizeAndTokenize: (text copyFrom: start to: stop) opening: start = 1 into: aSink ] ifNotNil: [
						aSink startWord.
						aSink
							addToken: token id
							of: text
							from: start
							to: stop ] ].
	^ aSink
]

{ #category : 'initialization' }
TokTokenizer >> trimmer: anOffsetTrimmerOrNil [

	trimmer := anOffsetTrimmerOrNil
]

{ #category : 'options' }
TokTokenizer >> truncation [

	^ truncation
]

{ #category : 'options' }
TokTokenizer >> truncation: aTruncationOrNil [
	"Cut texts to a number of tokens. With nil, a text can have any length."

	truncation := aTruncationOrNil
]

{ #category : 'vocabulary' }
TokTokenizer >> vocabularySize [
	"The number of tokens, the added ones among them."

	^ model size + (addedTokens tokens count: [ :each | (model tokenOf: each id) isNil ])
]
