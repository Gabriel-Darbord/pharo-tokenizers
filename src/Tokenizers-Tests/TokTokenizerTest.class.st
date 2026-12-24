"
I test what a user of a tokenizer sees.
"
Class {
	#name : 'TokTokenizerTest',
	#superclass : 'TestCase',
	#instVars : [
		'bert',
		'gpt'
	],
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'running' }
TokTokenizerTest >> setUp [

	super setUp.
	bert := TokTokenizer fromString: TokTestFiles bert.
	gpt := TokTokenizer fromString: TokTestFiles byteLevel
]

{ #category : 'tests-vocabulary' }
TokTokenizerTest >> testAddSpecialTokens [

	gpt addSpecialTokens: { ('<|user|>' -> 200) }.
	self assert: (gpt encode: 'hello<|user|>') ids asArray equals: #( 105 200 ).
	self assert: (gpt tokenOf: 200) equals: '<|user|>'.
	self assert: (gpt decode: #( 105 200 )) equals: 'hello'
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testBrokenCharacter [
	"A Pharo string can hold code points that no text has: the halves of UTF-16. Each counts as U+FFFD."

	| half replacement |
	half := (Character value: 16rD83D) asString.
	replacement := (Character value: 16rFFFD) asString.
	self assert: (gpt encode: 'a' , half) ids equals: (gpt encode: 'a' , replacement) ids
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testCount [

	#( '' 'the cat' 'hello world' 'The cats, sitting on 日本.' ) do: [ :each |
			self assert: (bert countTokensIn: each) equals: (bert encode: each) size.
			self assert: (bert countTextTokensIn: each) equals: (bert encodeWithoutSpecialTokens: each) size ]
]

{ #category : 'tests-decoding' }
TokTokenizerTest >> testDecode [

	self assert: (bert decode: #( 2 5 6 8 12 3 )) equals: 'the cats.'.
	self assert: (bert decode: #( 2 5 6 8 12 3 ) skipSpecialTokens: false) equals: '[CLS] the cats. [SEP]'.
	self assert: (gpt decode: #( 105 110 112 )) equals: 'hello world'
]

{ #category : 'tests-decoding' }
TokTokenizerTest >> testDecodeStream [
	"A character of several bytes comes when its last byte is there."

	| stream ids |
	ids := (gpt encode: 'é 🙂') ids.
	stream := gpt decodeStream.
	self assert: (ids collect: [ :id | stream next: id ] as: Array) equals: #( 'é' ' ' nil nil nil '🙂' )
]

{ #category : 'tests-decoding' }
TokTokenizerTest >> testDecodeStreamOfHalfACharacter [

	| stream |
	stream := gpt decodeStream.
	self assert: (stream next: (gpt idOf: 'ð')) isNil.
	self assert: (gpt decode: { (gpt idOf: 'ð') }) equals: (Character value: 16rFFFD) asString
]

{ #category : 'tests-decoding' }
TokTokenizerTest >> testDecodeStreamOnATokenizer [
	"A stream leaves out the special tokens, unless it is told not to."

	| ids textOf |
	ids := #( 2 5 6 3 ).
	textOf := [ :stream | String streamContents: [ :out | ids do: [ :id | (stream next: id) ifNotNil: [ :text | out << text ] ] ] ].
	self assert: (textOf value: (TokDecodeStream on: bert)) equals: (bert decode: ids).
	self
		assert: (textOf value: (TokDecodeStream on: bert skippingSpecialTokens: false))
		equals: (bert decode: ids skipSpecialTokens: false)
]

{ #category : 'tests-decoding' }
TokTokenizerTest >> testDecodeUnknownNumber [

	self assert: (bert decode: #( 5 99999 6 )) equals: 'the cat'
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncode [

	| encoding |
	encoding := bert encode: 'The cats, sitting on 日本.'.
	self assert: encoding ids asArray equals: #( 2 5 6 8 13 1 10 15 1 12 3 ).
	self assert: encoding tokens equals: #( '[CLS]' 'the' 'cat' '##s' ',' '[UNK]' 'on' '日' '[UNK]' '.' '[SEP]' ).
	self assert: (encoding places collect: [ :each | each first -> each last ]) equals: {
			(1 -> 0).
			(1 -> 3).
			(5 -> 7).
			(8 -> 8).
			(9 -> 9).
			(11 -> 17).
			(19 -> 20).
			(22 -> 22).
			(23 -> 23).
			(24 -> 24).
			(1 -> 0) }.
	self assert: encoding wordIds equals: #( nil 0 1 1 2 3 4 5 6 7 nil ).
	self assert: encoding sequenceIds equals: #( nil 0 0 0 0 0 0 0 0 0 nil ).
	self assert: encoding specialTokensMask asArray equals: #( 1 0 0 0 0 0 0 0 0 0 1 ).
	self assert: encoding attentionMask asArray equals: (Array new: 11 withAll: 1).
	self assert: encoding typeIds asArray equals: (Array new: 11 withAll: 0)
]

{ #category : 'tests' }
TokTokenizerTest >> testEncodeAll [

	self
		assert: ((bert encodeAll: #( 'the' 'the cat' )) collect: [ :each | each ids asArray ] as: Array)
		equals: #( #( 2 5 3 ) #( 2 5 6 3 ) )
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncodeAllPadsToTheLongest [

	bert padding: (TokPadding id: 0 token: '[PAD]').
	self
		assert: ((bert encodeAll: #( 'the' 'the cat' )) collect: [ :each | each ids asArray ] as: Array)
		equals: #( #( 2 5 3 0 ) #( 2 5 6 3 ) )
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncodeAllTakesStringsAndPairs [

	self assert: (bert encodeAll: #( #( 'the' 'cat' ) )) first ids asArray equals: (bert encode: 'the' with: 'cat') ids asArray.
	#( #(  ) #( 'the' ) #( 'the' 'the' 'the' ) #( 'the' nil ) nil ) do: [ :wrong |
			self
				should: [
						bert encodeAll: {
								'the'.
								wrong } ]
				raise: TokError ]
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncodeEmptyText [

	self assert: (bert encode: '') ids asArray equals: #( 2 3 ).
	self assertEmpty: (gpt encode: '')
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncodePair [

	| encoding |
	encoding := bert encode: 'the cat' with: 'sat'.
	self assert: encoding ids asArray equals: #( 2 5 6 3 7 3 ).
	self assert: encoding typeIds asArray equals: #( 0 0 0 0 1 1 ).
	self assert: encoding sequenceIds equals: #( nil 0 0 nil 1 nil ).
	self assert: (encoding textAt: 5) equals: 'sat'.
	self assert: encoding texts asArray equals: #( 'the cat' 'sat' )
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testEncodeWithoutSpecialTokens [

	self assert: (bert encodeWithoutSpecialTokens: 'the cat') ids asArray equals: #( 5 6 )
]

{ #category : 'tests-padding' }
TokTokenizerTest >> testPadding [

	| encoding |
	bert padding: ((TokPadding id: 0 token: '[PAD]') length: 6).
	encoding := bert encode: 'the cat'.
	self assert: encoding ids asArray equals: #( 2 5 6 3 0 0 ).
	self assert: encoding attentionMask asArray equals: #( 1 1 1 1 0 0 ).
	self assert: encoding specialTokensMask asArray equals: #( 1 0 0 1 1 1 ).
	self assert: encoding tokens last equals: '[PAD]'.
	bert padding: ((TokPadding id: 0 token: '[PAD]')
			 multiple: 5;
			 direction: #Left).
	self assert: (bert encode: 'the cat') ids asArray equals: #( 0 2 5 6 3 )
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testPlaceIsInTheOriginalText [
	"The normalizer makes one character of two, and the text of the token still has both."

	| encoding text |
	text := 'E' , (Character value: 16r301) asString , 'te'.
	encoding := bert encodeWithoutSpecialTokens: text.
	self assert: encoding tokens equals: #( 'ete' ).
	self assert: (encoding textAt: 1) equals: text
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testPlacesOfTheBytesOfACharacter [
	"A character with four tokens is the place of each of them."

	| encoding |
	encoding := gpt encode: 'a' , (Character value: 16r1F642) asString.
	self assert: encoding tokens equals: #( 'a' 'ð' 'Ł' 'Ļ' 'Ĥ' ).
	self assert: ((2 to: 5) collect: [ :i | (encoding placeAt: i) asArray ]) equals: (Array new: 4 withAll: #( 2 ))
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testSeveralProcesses [

	| text expected answers done |
	text := String cr join: (Array new: 50 withAll: 'The cats, sitting on 日本.').
	expected := (bert encode: text) ids.
	answers := OrderedCollection new.
	done := Semaphore new.
	4 timesRepeat: [
			[
				[
					5 timesRepeat: [
							answers add: (bert encode: text) ids.
							Processor yield ] ] ensure: [ done signal ] ] forkAt: Processor userBackgroundPriority ].
	4 timesRepeat: [ done wait ].
	self assert: answers size equals: 20.
	answers do: [ :each | self assert: each equals: expected ]
]

{ #category : 'tests-encoding' }
TokTokenizerTest >> testSpecialTokenInAText [

	self assert: (gpt encode: 'hello<|end|> world') ids asArray equals: #( 105 112 110 ).
	gpt encodesSpecialTokens: true.
	self assert: (gpt encode: '<|end|>') size equals: 7
]

{ #category : 'tests-truncation' }
TokTokenizerTest >> testTruncation [

	bert truncation: (TokTruncation length: 4).
	self assert: (bert encode: 'the cat sat on the mat') ids asArray equals: #( 2 5 6 3 ).
	bert truncation: ((TokTruncation length: 4) direction: #Left).
	self assert: (bert encode: 'the cat sat on the mat') ids asArray equals: #( 2 5 11 3 )
]

{ #category : 'tests-truncation' }
TokTokenizerTest >> testTruncationOfAPair [

	bert truncation: ((TokTruncation length: 6) strategy: 'OnlySecond').
	self assert: (bert encode: 'the cat' with: 'sat on the mat') ids asArray equals: #( 2 5 6 3 7 3 ).
	bert truncation: ((TokTruncation length: 6) strategy: 'LongestFirst').
	self assert: (bert encode: 'the cat sat' with: 'on') ids asArray equals: #( 2 5 6 3 10 3 )
]

{ #category : 'tests-truncation' }
TokTokenizerTest >> testTruncationOfNegativeSize [
	"With a stride below zero, the tokens between two parts were lost."

	self should: [ (TokTruncation length: 4) stride: -1 ] raise: TokError.
	self should: [ TokTruncation length: -1 ] raise: TokError
]

{ #category : 'tests-truncation' }
TokTokenizerTest >> testTruncationWithStride [

	| encoding |
	bert truncation: ((TokTruncation length: 5) stride: 1).
	encoding := bert encode: 'the cat sat on the mat'.
	self
		assert: ({ encoding } , encoding overflowing collect: [ :each | each ids asArray ])
		equals: #( #( 2 5 6 7 3 ) #( 2 7 10 5 3 ) #( 2 5 11 3 ) ).
	self assert: (encoding overflowing last placeAt: 3) asArray equals: (20 to: 22) asArray
]

{ #category : 'tests-truncation' }
TokTokenizerTest >> testTruncationWithoutRoom [

	bert truncation: ((TokTruncation length: 4) strategy: 'OnlySecond').
	self should: [ bert encode: 'the cat sat on' with: 'the' ] raise: TokError
]

{ #category : 'tests-vocabulary' }
TokTokenizerTest >> testVocabulary [

	self assert: (bert idOf: 'cat') equals: 6.
	self assert: (bert tokenOf: 6) equals: 'cat'.
	self assert: (bert idOf: 'dog') isNil.
	self assert: (bert tokenOf: 1000) isNil.
	self assert: bert vocabularySize equals: 18.
	self assert: (bert isSpecial: 2).
	self deny: (bert isSpecial: 6)
]
