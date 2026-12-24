"
I test each kind of step alone.
"
Class {
	#name : 'TokStepTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Steps',
	#package : 'Tokenizers-Tests',
	#tag : 'Steps'
}

{ #category : 'tests-normalizers' }
TokStepTest >> testBert [

	| normalizer |
	normalizer := TokBertNormalizer
		              cleanText: true
		              spaceIdeographs: true
		              stripAccents: nil
		              lowercase: true.
	self assert: (normalizer normalizeString: 'Été') equals: 'ete'.
	self assert: (normalizer normalizeString: 'a' , (Character value: 0) asString , 'b') equals: 'ab'.
	self assert: (normalizer normalizeString: 'a' , String tab , 'b') equals: 'a b'.
	normalizer := TokBertNormalizer
		              cleanText: false
		              spaceIdeographs: false
		              stripAccents: false
		              lowercase: true.
	self assert: (normalizer normalizeString: 'Été') equals: 'été'
]

{ #category : 'tests-decoders' }
TokStepTest >> testDecoders [

	self assert: ((TokWordPieceDecoder prefix: '##' cleanup: true) decode: #( 'do' 'n' '##''' '##t' '!' )) equals: 'do n''t!'.
	self assert: ((TokBPEDecoder suffix: '</w>') decode: #( 'low' 'er</w>' 'low</w>' )) equals: 'lower low'.
	self assert: (TokByteFallbackDecoder new decode: #( 'a' '<0xC3>' '<0xA9>' )) equals: 'aé'.
	self
		assert: ((TokCTCDecoder padding: '<pad>' delimiter: '|' cleanup: true) decode: #( '<pad>' 'h' 'h' 'i' '|' 'l' '<pad>' 'l' ))
		equals: 'hi ll'
]

{ #category : 'tests-normalizers' }
TokStepTest >> testHangul [

	| syllable letters |
	syllable := (Character value: 16rAC01) asString.
	letters := #( 16r1100 16r1161 16r11A8 ) collect: [ :each | Character value: each ] as: String.
	self assert: (TokNormalizationForm nfd normalizeString: syllable) equals: letters.
	self assert: (TokNormalizationForm nfc normalizeString: letters) equals: syllable
]

{ #category : 'tests-models' }
TokStepTest >> testLongWord [
	"A long piece goes through another algorithm, which gives the same tokens."

	| tokenizer |
	tokenizer := TokTokenizer fromString: TokTestFiles byteLevel.
	self
		assert: (tokenizer encode: (String new: 5000 withAll: $l)) ids asArray
		equals: (Array new: 2500 withAll: (tokenizer idOf: 'll')).
	self
		assert: (tokenizer encode: (String new: 5000 streamContents: [ :out | 1000 timesRepeat: [ out nextPutAll: 'hello' ] ])) ids asArray
		equals: (Array new: 1000 withAll: 105)
]

{ #category : 'tests' }
TokStepTest >> testManyMarks [
	"The marks of one letter are put in order in a time that grows with their number, and not with its square."

	| marks text |
	marks := String new: 40000 streamContents: [ :out |
			         20000 timesRepeat: [
					         out
						         nextPut: (Character value: 16r301);
						         nextPut: (Character value: 16r323) ] ].
	text := [ TokNormalizationForm nfd normalizeString: 'e' , marks ] valueWithin: 10 seconds onTimeout: [ '' ].
	self
		assert: text
		equals: 'e' , (String new: 20000 withAll: (Character value: 16r323)) , (String new: 20000 withAll: (Character value: 16r301))
]

{ #category : 'tests-normalizers' }
TokStepTest >> testNormalizationForms [

	| ligature composed decomposed |
	ligature := (Character value: 16rFB01) asString.
	composed := (Character value: 16rE9) asString.
	decomposed := 'e' , (Character value: 16r301) asString.
	self assert: (TokNormalizationForm nfc normalizeString: decomposed) equals: composed.
	self assert: (TokNormalizationForm nfd normalizeString: composed) equals: decomposed.
	self assert: (TokNormalizationForm nfc normalizeString: ligature) equals: ligature.
	self assert: (TokNormalizationForm nfkc normalizeString: ligature) equals: 'fi'.
	self assert: (TokNormalizationForm nfkd normalizeString: composed , ligature) equals: decomposed , 'fi'
]

{ #category : 'tests-pre-tokenizers' }
TokStepTest >> testOtherPreTokenizers [

	self assert: (TokPreTokenizer whitespaceSplit piecesOf: ' a  b.c ') asArray equals: #( 'a' 'b.c' ).
	self assert: (TokWhitespacePreTokenizer new piecesOf: 'a b..c_d') asArray equals: #( 'a' 'b' '..' 'c_d' ).
	self assert: (TokPreTokenizer bert piecesOf: 'a b..c_d') asArray equals: #( 'a' 'b' '.' '.' 'c' '_' 'd' ).
	self assert: ((TokPreTokenizer digitsOneByOne: true) piecesOf: 'a12b') asArray equals: #( 'a' '1' '2' 'b' ).
	self assert: ((TokPreTokenizer digitsOneByOne: false) piecesOf: 'a12b') asArray equals: #( 'a' '12' 'b' ).
	self assert: ((TokFixedLengthPreTokenizer length: 2) piecesOf: 'abcde') asArray equals: #( 'ab' 'cd' 'e' )
]

{ #category : 'tests-normalizers' }
TokStepTest >> testPlacesAfterNormalization [
	"What a normalizer adds or takes away does not move the rest."

	| text |
	text := TokNormalizationForm nfkc normalize: (TokText on: 'a' , (Character value: 16rFB01) asString , 'b').
	self assert: text asString equals: 'afib'.
	self assert: ((1 to: 4) collect: [ :i | text startAt: i ]) equals: #( 0 1 1 2 ).
	self assert: ((1 to: 4) collect: [ :i | text stopAt: i ]) equals: #( 1 2 2 3 )
]

{ #category : 'tests-normalizers' }
TokStepTest >> testReplacePrependAndStrip [

	self
		assert: ((TokReplaceNormalizer pattern: (TokPattern regex: ' {2,}') content: ' ') normalizeString: 'a   b  c')
		equals: 'a b c'.
	self assert: ((TokPrependNormalizer prefix: '_') normalizeString: 'a') equals: '_a'.
	self assert: ((TokPrependNormalizer prefix: '_') normalizeString: '') equals: ''.
	self assert: ((TokStripNormalizer left: true right: false) normalizeString: ' a ') equals: 'a '.
	self assert: ((TokStripNormalizer left: true right: true) normalizeString: ' a ') equals: 'a'
]

{ #category : 'tests-pre-tokenizers' }
TokStepTest >> testSplitBehaviors [

	| split |
	split := [ :behavior |
	         (TokSplitPreTokenizer pattern: (TokPattern string: '-') behavior: behavior) piecesOf: 'the-final--countdown' ].
	self assert: (split value: #Removed) asArray equals: #( 'the' 'final' 'countdown' ).
	self assert: (split value: #Isolated) asArray equals: #( 'the' '-' 'final' '-' '-' 'countdown' ).
	self assert: (split value: #MergedWithPrevious) asArray equals: #( 'the-' 'final-' '-' 'countdown' ).
	self assert: (split value: #MergedWithNext) asArray equals: #( 'the' '-final' '-' '-countdown' ).
	self assert: (split value: #Contiguous) asArray equals: #( 'the' '-' 'final' '--' 'countdown' )
]

{ #category : 'tests-models' }
TokStepTest >> testTokensWithSameNumber [

	| tokenizer |
	tokenizer := TokTokenizer fromString: '{"added_tokens":[],"model":{"type":"BPE","vocab":{"a":0,"b":0,"c":1},"merges":[]}}'.
	self assert: (tokenizer encode: 'abc') ids asArray equals: #( 0 0 1 )
]

{ #category : 'tests-models' }
TokStepTest >> testUnigram [
	"Unknown characters side by side are one token."

	| tokenizer |
	tokenizer := TokTokenizer fromString: TokTestFiles unigram.
	self assert: (tokenizer encode: 'the he</s>  the') ids asArray equals: #( 2 6 8 1 2 ).
	self assert: (tokenizer encode: 'théé') ids asArray equals: #( 1 5 3 0 ).
	self assert: (tokenizer decode: #( 2 6 8 1 2 )) equals: 'the he  the'
]

{ #category : 'tests-models' }
TokStepTest >> testWordPieceUnknownWord [
	"One part without a token makes the whole word unknown."

	| model |
	model := TokWordPiece
		         vocabulary: (TokVocabulary fromStrings: #( '?' 'un' '##able' ))
		         unknown: '?'
		         prefix: '##'
		         longestWord: 8.
	self assert: (model tokensOf: 'unable') asArray equals: #( 'un' '##able' ).
	self assert: (model tokensOf: 'unables') asArray equals: #( '?' ).
	self assert: (model tokensOf: 'ununununun') asArray equals: #( '?' )
]
