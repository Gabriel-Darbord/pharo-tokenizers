"
I hold many strings as one array of UTF-8 bytes, and the place where each one starts. A vocabulary of 250,000 tokens takes a few megabytes in me, and would take ten times more as strings.

	| table |
	table := TokStringTable new.
	table addString: 'low'; addString: 'er'.
	table stringAt: 2 ""'er'""
"
Class {
	#name : 'TokStringTable',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'offsets',
		'size'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'adding' }
TokStringTable >> addBytes: aByteArray [

	self addBytes: aByteArray from: 1 to: aByteArray size
]

{ #category : 'adding' }
TokStringTable >> addBytes: aByteArray from: start to: stop [

	| used next |
	used := offsets at: size + 1.
	next := used + stop - start + 1.
	next > bytes size ifTrue: [ bytes := bytes , (ByteArray new: bytes size + next - used) ].
	bytes
		replaceFrom: used + 1
		to: next
		with: aByteArray
		startingAt: start.
	size := size + 1.
	size = offsets size ifTrue: [ offsets := offsets , (WordArray new: size) ].
	offsets at: size + 1 put: next
]

{ #category : 'adding' }
TokStringTable >> addString: aString [

	| encoded |
	encoded := TokUTF8 bytesOfString: aString.
	self addBytes: encoded from: 1 to: encoded size
]

{ #category : 'accessing' }
TokStringTable >> bytes [
	"The bytes of all the strings, and some room after them."

	^ bytes
]

{ #category : 'accessing' }
TokStringTable >> bytesAt: anIndex [

	^ bytes copyFrom: (self startAt: anIndex) to: (self stopAt: anIndex)
]

{ #category : 'enumerating' }
TokStringTable >> do: aBlock [
	"The strings, in order."

	1 to: self size do: [ :i | aBlock value: (self stringAt: i) ]
]

{ #category : 'initialization' }
TokStringTable >> initialize [

	super initialize.
	bytes := ByteArray new: 64.
	offsets := WordArray new: 16.
	size := 0
]

{ #category : 'accessing' }
TokStringTable >> size [

	^ size
]

{ #category : 'accessing' }
TokStringTable >> sizeAt: anIndex [

	^ (offsets at: anIndex + 1) - (offsets at: anIndex)
]

{ #category : 'accessing' }
TokStringTable >> startAt: anIndex [
	"The index in bytes of the first byte of a string."

	^ (offsets at: anIndex) + 1
]

{ #category : 'accessing' }
TokStringTable >> stopAt: anIndex [

	^ offsets at: anIndex + 1
]

{ #category : 'accessing' }
TokStringTable >> stringAt: anIndex [

	^ TokUTF8 stringFrom: bytes from: (self startAt: anIndex) to: (self stopAt: anIndex)
]

{ #category : 'adding' }
TokStringTable >> trim [
	"Give back the room that is not used."

	bytes := bytes copyFrom: 1 to: (offsets at: size + 1).
	offsets := offsets copyFrom: 1 to: size + 1
]

{ #category : 'converting' }
TokStringTable >> withBytesOfAlphabet [
	"Answer a table of the bytes that my strings write in the TokByteAlphabet."

	| result |
	result := TokStringTable new.
	1 to: size do: [ :entry |
	result addBytes: (TokByteAlphabet bytesOfCharactersIn: bytes from: (self startAt: entry) to: (self stopAt: entry)) ].
	^ result
]
