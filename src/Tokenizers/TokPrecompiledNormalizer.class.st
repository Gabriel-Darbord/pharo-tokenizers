"
I apply the rules that a SentencePiece model carries in its file, as a table from sequences of bytes to their replacements. Most of them come from NFKC.

The table is a trie stored as a double array, then the replacements, each ended by a zero byte. The rules are tried on a whole grapheme cluster when it takes less than six bytes, then on each of its characters. Of several rules that match, the shortest wins. All of this is what the Python library does.
"
Class {
	#name : 'TokPrecompiledNormalizer',
	#superclass : 'TokNormalizer',
	#instVars : [
		'trie',
		'content',
		'characters',
		'charsmap'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokPrecompiledNormalizer class >> charsmap: aByteArray [

	^ self new setCharsmap: aByteArray
]

{ #category : 'private' }
TokPrecompiledNormalizer >> contentAt: anOffset [

	| stop codes |
	stop := anOffset.
	[ stop < content size and: [ (content at: stop + 1) ~= 0 ] ] whileTrue: [ stop := stop + 1 ].
	codes := OrderedCollection new.
	TokUTF8
		codesIn: content
		from: anOffset + 1
		to: stop
		do: [ :code | codes add: code ].
	^ codes asArray
]

{ #category : 'writing' }
TokPrecompiledNormalizer >> fileNode [

	^ self nodeOfType: 'Precompiled' with: { 'precompiled_charsmap' -> charsmap base64Encoded }
]

{ #category : 'normalizing' }
TokPrecompiledNormalizer >> normalize: aText [

	| codes builder table index size |
	codes := aText codes.
	size := codes size.
	table := TokUnicode graphemes.
	builder := TokTextBuilder on: aText.
	index := 1.
	[ index <= size ] whileTrue: [
			| stop |
			stop := (index = size or: [ (table at: (codes at: index)) = 0 and: [ (table at: (codes at: index + 1)) = 0 ] ])
				        ifTrue: [ index ]
				        ifFalse: [ TokGraphemes endFrom: index in: codes ].
			(stop > index and: [
					 stop - index < 5 and: [
							 self
								 replaceCluster: codes
								 from: index
								 to: stop
								 on: builder ] ]) ifFalse: [
				index to: stop do: [ :each | self replace: 1 with: (self replacementOf: (codes at: each)) on: builder ] ].
			index := stop + 1 ].
	^ builder text
]

{ #category : 'private' }
TokPrecompiledNormalizer >> offsetOf: aUnit [

	^ (aUnit bitShift: -10) bitShift: ((aUnit bitAnd: 512) bitShift: -6)
]

{ #category : 'private' }
TokPrecompiledNormalizer >> replace: count with: replacement on: aTextBuilder [
	"replacement is nil when the characters stay. When it is shorter than what it replaces, its last character stands for the rest too."

	| size |
	replacement ifNil: [ ^ aTextBuilder keep ].
	size := replacement size.
	1 to: size do: [ :i |
			aTextBuilder add: (replacement at: i) change: (i > count
					 ifTrue: [ 1 ]
					 ifFalse: [ 0 ]) ].
	count > size ifTrue: [ aTextBuilder skip: count - size ]
]

{ #category : 'private' }
TokPrecompiledNormalizer >> replaceCluster: codes from: start to: stop on: aTextBuilder [
	"Answer whether a rule matched."

	| bytes |
	bytes := TokUTF8 bytesOf: codes from: start to: stop.
	bytes size < 6 ifFalse: [ ^ false ].
	^ (self transform: bytes) ifNil: [ false ] ifNotNil: [ :replacement |
			  self replace: stop - start + 1 with: replacement on: aTextBuilder.
			  true ]
]

{ #category : 'private' }
TokPrecompiledNormalizer >> replacementOf: aCodePoint [
	"The answers are kept in blocks of 256 characters. A block is stored when it is complete, so that two processes can use me."

	| index |
	index := (aCodePoint bitShift: -8) + 1.
	^ ((characters at: index) ifNil: [
			   characters at: index put: ((0 to: 255) collect: [ :each |
						    | code |
						    code := (index - 1 bitShift: 8) + each.
						    self transform: (TokUTF8 bytesOf: { code } from: 1 to: 1) ]) ]) at: (aCodePoint bitAnd: 255) + 1
]

{ #category : 'private' }
TokPrecompiledNormalizer >> setCharsmap: bytes [
	"The bytes are: the size of the trie in bytes, the trie in words of 32 bits, and the texts that the trie points to. I keep them to write them again."

	| length start |
	bytes size < 4 ifTrue: [ TokFileError signal: 'Precompiled: the charsmap is too short' ].
	length := (bytes unsignedLongAt: 1 bigEndian: false) // 4.
	start := length + 1 * 4 + 1.
	bytes size + 1 < start ifTrue: [ TokFileError signal: 'Precompiled: the charsmap is too short' ].
	charsmap := bytes.
	trie := (1 to: length) collect: [ :i | bytes unsignedLongAt: i * 4 + 1 bigEndian: false ] as: WordArray.
	content := bytes copyFrom: start to: bytes size.
	(TokUTF8 isValid: content from: 1 to: content size) ifFalse: [
		TokFileError signal: 'Precompiled: the charsmap is not valid UTF-8' ].
	characters := Array new: 4352
]

{ #category : 'private' }
TokPrecompiledNormalizer >> transform: bytes [
	"Answer the code points of the first rule whose bytes start the given ones, or nil."

	| position unit |
	trie isEmpty ifTrue: [ ^ nil ].
	position := self offsetOf: (trie at: 1).
	bytes do: [ :byte |
			byte = 0 ifTrue: [ ^ nil ].
			position := position bitXor: byte.
			unit := trie at: position + 1 ifAbsent: [ ^ nil ].
			(unit bitAnd: 16r800000FF) = byte ifFalse: [ ^ nil ].
			position := position bitXor: (self offsetOf: unit).
			(unit bitAnd: 256) = 0 ifFalse: [ ^ self contentAt: ((trie at: position + 1 ifAbsent: [ ^ nil ]) bitAnd: 16r7FFFFFFF) ] ].
	^ nil
]
