"
I write the next form of a TokText, character after character, and keep the places in the original text.

I read the source from its start while I write. Each character I write says how it relates to the source, with the number that the Python library uses:

- 0: it replaces the next character of the source, and takes its place;
- a positive number: it is new, and takes the place of the last character read;
- a negative number, -n: it replaces the next character, and the n after it are left out.

	| builder |
	builder := TokTextBuilder on: (TokText on: 'abc').
	builder add: $A asInteger change: 0; add: $! asInteger change: 1; skip: 1; keep.
	builder text asString. ""'A!c'""
"
Class {
	#name : 'TokTextBuilder',
	#superclass : 'Object',
	#instVars : [
		'source',
		'cursor',
		'codes',
		'starts',
		'stops',
		'size',
		'tracked'
	],
	#category : 'Tokenizers-Text',
	#package : 'Tokenizers',
	#tag : 'Text'
}

{ #category : 'instance creation' }
TokTextBuilder class >> on: aText [

	^ self new setSource: aText
]

{ #category : 'writing' }
TokTextBuilder >> add: aCodePoint change: anInteger [

	| from |
	size = codes size ifTrue: [ self grow ].
	size := size + 1.
	codes at: size put: aCodePoint.
	from := anInteger > 0
		        ifTrue: [ cursor - 1 ]
		        ifFalse: [ cursor ].
	tracked ifTrue: [
			from = 0 ifFalse: [
					starts at: size put: (source startAt: from).
					stops at: size put: (source stopAt: from) ] ].
	anInteger > 0 ifFalse: [ cursor := cursor + 1 - anInteger ]
]

{ #category : 'private' }
TokTextBuilder >> grow [

	| more |
	more := codes size + 16.
	codes := codes , (WordArray new: more).
	tracked ifTrue: [
			starts := starts , (WordArray new: more).
			stops := stops , (WordArray new: more) ]
]

{ #category : 'writing' }
TokTextBuilder >> keep [
	"Write the next character of the source as it is."

	self add: (source at: cursor) change: 0
]

{ #category : 'writing' }
TokTextBuilder >> keepTo: anIndex [
	"Write the characters of the source as they are, up to anIndex."

	[ cursor <= anIndex ] whileTrue: [ self add: (source at: cursor) change: 0 ]
]

{ #category : 'private' }
TokTextBuilder >> setSource: aText [

	| capacity |
	source := aText.
	tracked := aText isTracked.
	cursor := 1.
	size := 0.
	capacity := aText size + (aText size bitShift: -3) + 16.
	codes := WordArray new: capacity.
	tracked ifTrue: [
			starts := WordArray new: capacity.
			stops := WordArray new: capacity ]
]

{ #category : 'accessing' }
TokTextBuilder >> size [

	^ size
]

{ #category : 'writing' }
TokTextBuilder >> skip: count [
	"Leave out the next characters of the source."

	cursor := cursor + count
]

{ #category : 'writing' }
TokTextBuilder >> skipTo: anIndex [
	"Leave out the characters of the source before anIndex."

	cursor := anIndex
]

{ #category : 'accessing' }
TokTextBuilder >> text [

	^ TokText new
		  setCodes: (codes copyFrom: 1 to: size) base: 0 tracked: tracked;
		  setStarts: (tracked ifTrue: [ starts copyFrom: 1 to: size ]) stops: (tracked ifTrue: [ stops copyFrom: 1 to: size ])
]
