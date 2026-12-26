"
I am the model of a .tiktoken file. The file has no list of merges: the number of a token is also its rank, and two neighbours can be joined when their bytes together are a token. A piece that is a token of the vocabulary is that token.
"
Class {
	#name : 'TokTiktokenModel',
	#superclass : 'TokBPE',
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokTiktokenModel class >> vocabulary: aVocabulary [
	"The tokens of the vocabulary are bytes."

	^ self new setVocabulary: aVocabulary
]

{ #category : 'writing' }
TokTiktokenModel >> fileMerges [
	"The file has no merges, so I make them as tokenizers does when it converts such a file: the two tokens that each token is joined from, when the tokens before it are all that can be joined."

	| table entries |
	entries := OrderedCollection new.
	vocabulary bytesAndIdsDo: [ :bytes :start :stop :id |
		stop > start ifTrue: [ entries add: id -> (bytes copyFrom: start to: stop) ] ].
	entries sort: [ :a :b | a key <= b key ].
	table := TokStringTable new.
	entries do: [ :each |
			(self partsOf: each value before: each key) ifNotNil: [ :parts |
					table
						addString: (self tokenOf: parts first);
						addString: (self tokenOf: parts second) ] ].
	^ table
]

{ #category : 'private' }
TokTiktokenModel >> mergeOf: left with: right [

	^ (vocabulary idOfPair: left with: right) ifNil: [ SmallInteger maxVal ] ifNotNil: [ :id | (id bitShift: 30) + id ]
]

{ #category : 'writing' }
TokTiktokenModel >> partsOf: aByteArray before: anId [
	"Join the bytes with the tokens whose numbers are lower than anId only, the lowest first, as tiktoken does. Answer the numbers of the two tokens that are left, or nil."

	| ids best place |
	ids := aByteArray asArray collect: [ :byte | byteIds at: byte + 1 ].
	[
		best := anId.
		place := nil.
		1 to: ids size - 1 do: [ :i |
				(vocabulary idOfPair: (ids at: i) with: (ids at: i + 1)) ifNotNil: [ :id |
						id < best ifTrue: [
								best := id.
								place := i ] ] ].
		place isNil ] whileFalse: [ ids := (ids first: place - 1) , { best } , (ids allButFirst: place + 1) ].
	ids size = 2 ifFalse: [ ^ nil ].
	^ ids
]

{ #category : 'private' }
TokTiktokenModel >> setVocabulary: aVocabulary [

	vocabulary := aVocabulary.
	size := vocabulary size.
	isByteLevel := true.
	ignoresMerges := true.
	byteIds := (0 to: 255) collect: [ :byte |
			           (vocabulary idOfBytes: (ByteArray with: byte)) ifNil: [
				           TokFileError signal:
					           ('The vocabulary has no token for the byte {1}, so some texts have no tokens.' format: { byte }) ] ]
]
