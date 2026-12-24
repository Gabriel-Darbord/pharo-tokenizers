"
I test that a file is read as it is, or refused with an error that says what is wrong and where.
"
Class {
	#name : 'TokFileReaderTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokFileReaderTest >> assertRefused: aString naming: aText [

	[ TokTokenizer fromString: aString ]
		on: TokFileError
		do: [ :error |
				self assert: (error messageText includesSubstring: aText) description: [ error messageText ].
				^ self ].
	self fail: 'the file was read'
]

{ #category : 'tests' }
TokFileReaderTest >> testAddedTokens [
	"The options of an added token: a whole word, and the spaces around it."

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTestFiles file: self words with: { ('added_tokens' -> {
				               (TokTestFiles addedToken: 'one' id: 3 with: { ('single_word' -> true) }).
				               (TokTestFiles addedToken: '<m>' id: 4 with: {
						                ('lstrip' -> true).
						                ('rstrip' -> true) }) }) }).
	self assert: (tokenizer encode: 'oneone') ids asArray equals: #( 0 ).
	self assert: (tokenizer encode: 'one.one') ids asArray equals: #( 3 0 3 ).
	self assert: (tokenizer encode: 'a  <m> b') ids asArray equals: #( 1 4 2 ).
	self assert: ((tokenizer encode: 'a  <m> b') textAt: 2) equals: '  <m> '
]

{ #category : 'tests' }
TokFileReaderTest >> testDropout [
	"It is used to train a model, and gives other tokens each time."

	| model |
	model := TokTestFiles byteLevelModel.
	model at: 'dropout' put: 0.1.
	self assertRefused: (TokTestFiles file: model with: #(  )) naming: 'dropout'
]

{ #category : 'tests' }
TokFileReaderTest >> testFromFile [

	| file |
	file := FileSystem memory / 'tokenizer.json'.
	file binaryWriteStreamDo: [ :out | out nextPutAll: TokTestFiles bert utf8Encoded ].
	self assert: ((TokTokenizer fromFile: file) encode: 'the 日') ids asArray equals: #( 2 5 15 3 )
]

{ #category : 'tests' }
TokFileReaderTest >> testMergeOfUnknownTokens [

	| model |
	model := TokTestFiles byteLevelModel.
	model at: 'merges' put: #( 'h surprise' ).
	self assertRefused: (TokTestFiles file: model with: #(  )) naming: 'surprise'
]

{ #category : 'tests' }
TokFileReaderTest >> testMergesAsPairs [
	"The newer way to write them, which allows spaces."

	| model |
	model := TokTestFiles byteLevelModel.
	model at: 'merges' put: ((model at: 'merges') collect: [ :each | each substrings ]).
	self assert: ((TokTokenizer fromString: (TokTestFiles file: model with: #(  ))) encode: 'hello') ids asArray equals: #( 105 )
]

{ #category : 'tests' }
TokFileReaderTest >> testNotJSON [

	self should: [ TokTokenizer fromString: 'not json' ] raise: TokFileError.
	self should: [ TokTokenizer fromString: '{"version": "1.0"' ] raise: TokFileError.
	self should: [ TokTokenizer fromString: '[]' ] raise: TokFileError
]

{ #category : 'tests' }
TokFileReaderTest >> testSmallestFile [

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTestFiles file: self words with: #(  )).
	self assert: (tokenizer encode: 'a') ids asArray equals: #( 1 ).
	self assert: (tokenizer encode: 'a b') ids asArray equals: #( 0 )
]

{ #category : 'tests' }
TokFileReaderTest >> testTruncationAndPaddingOfTheFile [

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTestFiles file: self words with: {
				              ('pre_tokenizer' -> (TokTestFiles step: 'WhitespaceSplit')).
				              ('truncation' -> {
					               ('max_length' -> 2).
					               ('stride' -> 0).
					               ('strategy' -> 'LongestFirst').
					               ('direction' -> 'Right') } asDictionary).
				              ('padding' -> {
					               ('strategy' -> { ('Fixed' -> 4) } asDictionary).
					               ('direction' -> 'Right').
					               ('pad_to_multiple_of' -> nil).
					               ('pad_id' -> 0).
					               ('pad_type_id' -> 0).
					               ('pad_token' -> '?') } asDictionary) }).
	self assert: (tokenizer encode: 'a b a b') ids asArray equals: #( 1 2 0 0 )
]

{ #category : 'tests' }
TokFileReaderTest >> testUnknownKey [

	self assertRefused: (TokTestFiles file: self words with: { ('surprise' -> 1) }) naming: 'surprise'
]

{ #category : 'tests' }
TokFileReaderTest >> testUnknownTypeInsideASequence [

	self
		assertRefused:
			(TokTestFiles file: self words with: { ('normalizer' -> (TokTestFiles step: 'Sequence' with: { ('normalizers' -> {
						    (TokTestFiles step: 'NFC').
						    (TokTestFiles step: 'Surprise') }) })) })
		naming: 'Surprise'
]

{ #category : 'tests' }
TokFileReaderTest >> testUnknownTypes [
	"Each error names the type, and the place where it stands."

	#( 'normalizer' 'pre_tokenizer' 'post_processor' 'decoder' ) do: [ :key |
			| file |
			file := TokTestFiles file: self words with: { (key -> (TokTestFiles step: 'Surprise')) }.
			self assertRefused: file naming: 'Surprise'.
			self assertRefused: file naming: key ].
	self assertRefused: (TokTestFiles file: (TokTestFiles step: 'Surprise') with: #(  )) naming: 'Surprise'
]

{ #category : 'tests' }
TokFileReaderTest >> testUnknownVersion [

	self assertRefused: (TokTestFiles file: self words with: { ('version' -> '9.0') }) naming: '9.0'
]

{ #category : 'private' }
TokFileReaderTest >> words [

	^ TokTestFiles wordLevelOf: #( '?' 'a' 'b' )
]
