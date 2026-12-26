"
I say how encodings get the same length, so that a model can read several of them at once.

	(TokPadding id: 0 token: '[PAD]')
		length: 128;
		direction: #Left

- length: a number of tokens, or nil for the longest encoding of the batch;
- multiple: the length is rounded up to a multiple of this number, or nil;
- direction: #Right or #Left, the side where the padding goes.
"
Class {
	#name : 'TokPadding',
	#superclass : 'Object',
	#instVars : [
		'length',
		'direction',
		'multiple',
		'id',
		'typeId',
		'token'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokPadding class >> id: anInteger token: aString [

	^ self new setId: anInteger token: aString
]

{ #category : 'accessing' }
TokPadding >> direction [

	^ direction
]

{ #category : 'accessing' }
TokPadding >> direction: aSymbol [

	(#( Left Right ) includes: aSymbol) ifFalse: [ TokFileError signal: ('Unknown direction of a padding: {1}.' format: { aSymbol }) ].
	direction := aSymbol asSymbol
]

{ #category : 'writing' }
TokPadding >> fileNode [

	^ OrderedDictionary newFrom: {
			  ('strategy' -> (length ifNil: [ 'BatchLongest' ] ifNotNil: [ OrderedDictionary newFrom: { ('Fixed' -> length) } ])).
			  ('direction' -> direction asString).
			  ('pad_to_multiple_of' -> multiple).
			  ('pad_id' -> id).
			  ('pad_type_id' -> typeId).
			  ('pad_token' -> token) }
]

{ #category : 'accessing' }
TokPadding >> id [

	^ id
]

{ #category : 'initialization' }
TokPadding >> initialize [

	super initialize.
	direction := #Right.
	id := 0.
	typeId := 0.
	token := '[PAD]'
]

{ #category : 'accessing' }
TokPadding >> length [

	^ length
]

{ #category : 'accessing' }
TokPadding >> length: anIntegerOrNil [

	length := anIntegerOrNil
]

{ #category : 'accessing' }
TokPadding >> multiple [

	^ multiple
]

{ #category : 'accessing' }
TokPadding >> multiple: anIntegerOrNil [

	multiple := anIntegerOrNil
]

{ #category : 'padding' }
TokPadding >> pad: aCollection [
	"Give all these encodings the same length. A longer one stays as it is."

	| target |
	target := length ifNil: [ aCollection inject: 0 into: [ :longest :each | longest max: each size ] ].
	(multiple isNotNil and: [ multiple > 0 ]) ifTrue: [ target := target roundUpTo: multiple ].
	aCollection do: [ :each | each padTo: target with: self ]
]

{ #category : 'private' }
TokPadding >> setId: anInteger token: aString [

	id := anInteger.
	token := aString
]

{ #category : 'accessing' }
TokPadding >> token [

	^ token
]

{ #category : 'accessing' }
TokPadding >> typeId [

	^ typeId
]

{ #category : 'accessing' }
TokPadding >> typeId: anInteger [

	typeId := anInteger
]
