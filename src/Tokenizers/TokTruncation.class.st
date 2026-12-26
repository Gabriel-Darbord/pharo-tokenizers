"
I say how a text is cut to a number of tokens.

	(TokTruncation length: 128) stride: 16

- length: the most tokens that an encoding can have, the added ones among them;
- stride: how many tokens of one part the next part has again;
- direction: #Right cuts at the end of the text, #Left at its start;
- strategy: for a pair of texts, #LongestFirst cuts the longer one first, #OnlyFirst and #OnlySecond cut one of them.
"
Class {
	#name : 'TokTruncation',
	#superclass : 'Object',
	#instVars : [
		'length',
		'stride',
		'strategy',
		'direction'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokTruncation class >> length: anInteger [

	^ self new length: anInteger
]

{ #category : 'private' }
TokTruncation >> checkPositive: anInteger named: aString [
	"A negative stride would leave out the tokens between two parts."

	(anInteger isInteger and: [ anInteger >= 0 ]) ifFalse: [
			TokError signal: ('The {1} of a truncation must be zero or more, and not {2}.' format: {
						 aString.
						 anInteger printString }) ].
	^ anInteger
]

{ #category : 'accessing' }
TokTruncation >> direction [

	^ direction
]

{ #category : 'accessing' }
TokTruncation >> direction: aSymbol [

	(#( Left Right ) includes: aSymbol) ifFalse: [
		TokFileError signal: ('Unknown direction of a truncation: {1}.' format: { aSymbol }) ].
	direction := aSymbol asSymbol
]

{ #category : 'writing' }
TokTruncation >> fileNode [

	^ OrderedDictionary newFrom: {
			  ('direction' -> direction asString).
			  ('max_length' -> length).
			  ('strategy' -> strategy asString).
			  ('stride' -> stride) }
]

{ #category : 'initialization' }
TokTruncation >> initialize [

	super initialize.
	stride := 0.
	strategy := #LongestFirst.
	direction := #Right
]

{ #category : 'accessing' }
TokTruncation >> length [

	^ length
]

{ #category : 'accessing' }
TokTruncation >> length: anInteger [

	length := self checkPositive: anInteger named: 'length'
]

{ #category : 'private' }
TokTruncation >> lengthsOf: sizes keeping: anInteger [

	| excess index |
	excess := sizes sum - anInteger.
	excess > 0 ifFalse: [ ^ sizes ].
	anInteger <= 0 ifTrue: [ ^ sizes collect: [ :each | 0 ] ].
	strategy == #LongestFirst ifTrue: [
			^ sizes size = 1
				  ifTrue: [ { anInteger } ]
				  ifFalse: [ self lengthsOfPair: sizes keeping: anInteger ] ].
	index := strategy == #OnlyFirst
		         ifTrue: [ 1 ]
		         ifFalse: [ 2 ].
	index > sizes size ifTrue: [ TokError signal: 'The truncation cuts only the second text, and there is one text.' ].
	(sizes at: index) > excess ifFalse: [ TokError signal: 'The text that can be cut is too short for the length of the truncation.' ].
	^ sizes copy
		  at: index put: (sizes at: index) - excess;
		  yourself
]

{ #category : 'private' }
TokTruncation >> lengthsOfPair: sizes keeping: anInteger [
	"The shorter text stays whole when it takes up to half of the length."

	| shorter longer |
	shorter := sizes min.
	longer := shorter > anInteger
		          ifTrue: [ shorter ]
		          ifFalse: [ shorter max: anInteger - shorter ].
	shorter + longer > anInteger ifTrue: [
			shorter := anInteger // 2.
			longer := shorter + (anInteger \\ 2) ].
	^ sizes first > sizes second
		  ifTrue: [
				  {
					  longer.
					  shorter } ]
		  ifFalse: [
				  {
					  shorter.
					  longer } ]
]

{ #category : 'truncating' }
TokTruncation >> partsOf: sizes keeping: anInteger [
	"sizes has the number of tokens of one or two texts, and the parts must not have more than anInteger tokens together. Answer an array of intervals for each text: the first one is what is kept."

	| lengths |
	lengths := self lengthsOf: sizes keeping: anInteger.
	^ sizes with: lengths collect: [ :size :each | self partsOf: size length: each ]
]

{ #category : 'private' }
TokTruncation >> partsOf: size length: part [

	| step |
	part >= size ifTrue: [ ^ { (1 to: size) } ].
	part = 0 ifTrue: [
			^ {
				  (1 to: 0).
				  (1 to: size) } ].
	stride < part ifFalse: [
			TokError signal:
				('The stride of the truncation, {1}, must be smaller than the {2} tokens that are left for the text.' format: {
						 stride.
						 part }) ].
	step := part - stride.
	^ Array streamContents: [ :out |
			  direction == #Right
				  ifTrue: [
						  | first |
						  first := 1.
						  [
							  out nextPut: (first to: (first + part - 1 min: size)).
							  first + part - 1 < size ] whileTrue: [ first := first + step ] ]
				  ifFalse: [
						  | last |
						  last := size.
						  [
							  out nextPut: ((last - part + 1 max: 1) to: last).
							  last > part ] whileTrue: [ last := last - step ] ] ]
]

{ #category : 'accessing' }
TokTruncation >> strategy [

	^ strategy
]

{ #category : 'accessing' }
TokTruncation >> strategy: aSymbol [

	(#( LongestFirst OnlyFirst OnlySecond ) includes: aSymbol) ifFalse: [
		TokFileError signal: ('Unknown strategy of a truncation: {1}.' format: { aSymbol }) ].
	strategy := aSymbol asSymbol
]

{ #category : 'accessing' }
TokTruncation >> stride [

	^ stride
]

{ #category : 'accessing' }
TokTruncation >> stride: anInteger [

	stride := self checkPositive: anInteger named: 'stride'
]
