"
I know the number of each token, and the token of each number. A token is a string, held as UTF-8 bytes in a TokStringTable.

I find a token with a hash table of my own: it looks at a range of an array of bytes, so that a model can try many ranges of a word without making a string of each.

	| vocabulary |
	vocabulary := TokVocabulary fromStrings: #( 'a' 'b' 'ab' ).
	vocabulary idOf: 'ab'. ""2""
	vocabulary tokenOf: 0 ""'a'""
"
Class {
	#name : 'TokVocabulary',
	#superclass : 'Object',
	#instVars : [
		'table',
		'ids',
		'entries',
		'index',
		'mask',
		'size',
		'highestId'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokVocabulary class >> fromStrings: aCollection [
	"The numbers count from 0."

	| table |
	table := TokStringTable new.
	aCollection do: [ :each | table addString: each ].
	^ self table: table ids: ((0 to: aCollection size - 1) as: WordArray)
]

{ #category : 'instance creation' }
TokVocabulary class >> list: aStringTable [
	"The number of a token is its place in the table, from 0. A token can be there twice: both numbers have it, and it has the last one."

	^ (self table: aStringTable ids: ((0 to: aStringTable size - 1) as: WordArray)) nameAll
]

{ #category : 'instance creation' }
TokVocabulary class >> table: aStringTable ids: aWordArray [
	"When a token is there twice, the last one counts."

	^ self new setTable: aStringTable ids: aWordArray
]

{ #category : 'accessing' }
TokVocabulary >> byteTokenIds [
	"The numbers of the 256 tokens <0x00> to <0xFF>, with nil for the ones I do not have."

	^ (0 to: 255) collect: [ :byte | self idOf: ('<0x{1}>' format: { (byte printPaddedWith: $0 to: 2 base: 16) }) ]
]

{ #category : 'enumerating' }
TokVocabulary >> bytesAndIdsDo: aBlock [
	"Give the array of all bytes, the first and the last index of a token in it, and the number of the token. When the file has the same token twice, give the last one only. Two tokens can have the same number."

	1 to: table size do: [ :entry |
			| start stop id |
			start := table startAt: entry.
			stop := table stopAt: entry.
			id := ids at: entry.
			((self entryOf: id) = entry or: [ (self idOfBytes: table bytes from: start to: stop) = id ]) ifTrue: [
					aBlock valueWithArguments: {
							table bytes.
							start.
							stop.
							id } ] ]
]

{ #category : 'private' }
TokVocabulary >> bytesFrom: start equal: other size: length [

	| bytes |
	bytes := table bytes.
	0 to: length - 1 do: [ :i | (bytes at: start + i) = (bytes at: other + i) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'accessing' }
TokVocabulary >> bytesOf: anId [
	"Answer nil when no token has this number."

	^ (self entryOf: anId) ifNotNil: [ :entry | table bytesAt: entry ]
]

{ #category : 'private' }
TokVocabulary >> entry: anEntry matches: aByteArray from: start size: length [

	| bytes offset |
	bytes := table bytes.
	offset := (table startAt: anEntry) - 1.
	1 to: length do: [ :i | (bytes at: offset + i) = (aByteArray at: start + i - 1) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'private' }
TokVocabulary >> entryOf: anId [

	| entry |
	entry := entries at: anId + 1 ifAbsent: [ ^ nil ].
	^ entry = 0 ifFalse: [ entry ]
]

{ #category : 'accessing' }
TokVocabulary >> highestId [

	^ highestId
]

{ #category : 'accessing' }
TokVocabulary >> idOf: aString [
	"Answer nil when there is no such token."

	^ self idOfBytes: (TokUTF8 bytesOfString: aString)
]

{ #category : 'accessing' }
TokVocabulary >> idOfBytes: aByteArray [

	^ self idOfBytes: aByteArray from: 1 to: aByteArray size
]

{ #category : 'accessing' }
TokVocabulary >> idOfBytes: aByteArray from: start to: stop [

	| hash |
	hash := 16r811C9DC5.
	start to: stop do: [ :i | hash := (hash bitXor: (aByteArray at: i)) * 16777619 bitAnd: 16rFFFFFFFF ].
	^ self
		  idOfBytes: aByteArray
		  from: start
		  to: stop
		  hash: hash
]

{ #category : 'private' }
TokVocabulary >> idOfBytes: aByteArray from: start to: stop hash: hash [

	| entry slot length |
	length := stop - start + 1.
	slot := (hash bitXor: (hash bitShift: -15)) bitAnd: mask.
	[ (entry := index at: slot + 1) = 0 ] whileFalse: [
			(length = (table sizeAt: entry) and: [
					 self
						 entry: entry
						 matches: aByteArray
						 from: start
						 size: length ]) ifTrue: [ ^ ids at: entry ].
			slot := slot + 1 bitAnd: mask ].
	^ nil
]

{ #category : 'accessing' }
TokVocabulary >> idOfPair: left with: right [
	"The number of the token that two tokens, given by their numbers, make together."

	| bytes hash leftEntry rightEntry leftStart leftSize rightStart rightSize slot entry |
	bytes := table bytes.
	leftEntry := entries at: left + 1.
	rightEntry := entries at: right + 1.
	leftStart := table startAt: leftEntry.
	leftSize := table sizeAt: leftEntry.
	rightStart := table startAt: rightEntry.
	rightSize := table sizeAt: rightEntry.
	hash := 16r811C9DC5.
	leftStart to: leftStart + leftSize - 1 do: [ :i | hash := (hash bitXor: (bytes at: i)) * 16777619 bitAnd: 16rFFFFFFFF ].
	rightStart to: rightStart + rightSize - 1 do: [ :i | hash := (hash bitXor: (bytes at: i)) * 16777619 bitAnd: 16rFFFFFFFF ].
	slot := (hash bitXor: (hash bitShift: -15)) bitAnd: mask.
	[ (entry := index at: slot + 1) = 0 ] whileFalse: [
			| start |
			((table sizeAt: entry) = (leftSize + rightSize) and: [
					 start := table startAt: entry.
					 (self bytesFrom: start equal: leftStart size: leftSize) and: [
						 self bytesFrom: start + leftSize equal: rightStart size: rightSize ] ]) ifTrue: [ ^ ids at: entry ].
			slot := slot + 1 bitAnd: mask ].
	^ nil
]

{ #category : 'private' }
TokVocabulary >> insert: anEntry [

	| bytes start stop hash slot other |
	bytes := table bytes.
	start := table startAt: anEntry.
	stop := table stopAt: anEntry.
	hash := 16r811C9DC5.
	start to: stop do: [ :i | hash := (hash bitXor: (bytes at: i)) * 16777619 bitAnd: 16rFFFFFFFF ].
	slot := (hash bitXor: (hash bitShift: -15)) bitAnd: mask.
	entries at: (ids at: anEntry) + 1 put: anEntry.
	[ (other := index at: slot + 1) = 0 ] whileFalse: [
			(table sizeAt: other) = (stop - start + 1) ifTrue: [
					(self
						 entry: other
						 matches: bytes
						 from: start
						 size: stop - start + 1) ifTrue: [
							(entries at: (ids at: other) + 1) = other ifTrue: [ entries at: (ids at: other) + 1 put: 0 ].
							entries at: (ids at: anEntry) + 1 put: anEntry.
							^ index at: slot + 1 put: anEntry ] ].
			slot := slot + 1 bitAnd: mask ].
	index at: slot + 1 put: anEntry.
	size := size + 1
]

{ #category : 'private' }
TokVocabulary >> nameAll [

	1 to: table size do: [ :entry | entries at: (ids at: entry) + 1 put: entry ]
]

{ #category : 'private' }
TokVocabulary >> setTable: aStringTable ids: aWordArray [

	| capacity |
	table := aStringTable.
	table trim.
	ids := aWordArray.
	capacity := 16.
	[ capacity < (table size * 2) ] whileTrue: [ capacity := capacity * 2 ].
	mask := capacity - 1.
	index := WordArray new: capacity.
	highestId := ids isEmpty
		             ifTrue: [ -1 ]
		             ifFalse: [ ids max ].
	highestId > 16r3FFFFFF ifTrue: [ TokFileError signal: ('The number of a token is too large: {1}.' format: { highestId }) ].
	entries := WordArray new: highestId + 1.
	size := 0.
	1 to: table size do: [ :entry | self insert: entry ]
]

{ #category : 'accessing' }
TokVocabulary >> singleCharacters [
	"Answer a TokPairTable with the number of each token of one character, at 0 with the code point."

	| result |
	result := TokPairTable new: 256.
	self bytesAndIdsDo: [ :bytes :start :stop :id |
			| count last |
			stop - start < 4 ifTrue: [
					count := 0.
					TokUTF8
						codesIn: bytes
						from: start
						to: stop
						do: [ :code |
								count := count + 1.
								last := code ].
					count = 1 ifTrue: [ result at: 0 with: last put: id ] ] ].
	^ result
]

{ #category : 'accessing' }
TokVocabulary >> size [
	"The number of tokens. The highest number can be larger."

	^ size
]

{ #category : 'enumerating' }
TokVocabulary >> stringsOutsideAlphabetDo: aBlock [
	"Give the tokens that TokByteAlphabet cannot write, with their numbers. Such a token never comes out of the model: a file has it because it is an added token too."

	1 to: table size do: [ :entry |
			(TokByteAlphabet isWrittenIn: table bytes from: (table startAt: entry) to: (table stopAt: entry)) ifFalse: [
				aBlock value: (table stringAt: entry) value: (ids at: entry) ] ]
]

{ #category : 'accessing' }
TokVocabulary >> table [
	"A TokStringTable of my tokens, in the order in which I got them."

	^ table
]

{ #category : 'accessing' }
TokVocabulary >> tokenOf: anId [
	"Answer nil when no token has this number."

	^ (self entryOf: anId) ifNotNil: [ :entry | table stringAt: entry ]
]

{ #category : 'converting' }
TokVocabulary >> withBytesOfAlphabet [
	"Answer a vocabulary of the bytes that my tokens write in the TokByteAlphabet. Two tokens can write the same bytes, one of them outside of the alphabet."

	^ (self class table: table withBytesOfAlphabet ids: ids) nameAll
]
