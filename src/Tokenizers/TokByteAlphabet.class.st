"
I am the alphabet of GPT-2: one visible character for each of the 256 bytes, so that a vocabulary of bytes can be written as text. The printable characters of Latin-1 stand for themselves, and the others have a character from U+0100 on.

	(TokByteAlphabet codes at: 32 + 1) asCharacter ""$Ġ""
"
Class {
	#name : 'TokByteAlphabet',
	#superclass : 'Object',
	#classInstVars : [
		'codes',
		'bytes'
	],
	#category : 'Tokenizers-Text',
	#package : 'Tokenizers',
	#tag : 'Text'
}

{ #category : 'accessing' }
TokByteAlphabet class >> byteOf: aCodePoint [
	"The byte that a character stands for, or nil when it is not in the alphabet."

	bytes ifNil: [
			| read |
			read := Array new: 324.
			self codes doWithIndex: [ :code :index | read at: code + 1 put: index - 1 ].
			bytes := read ].
	^ aCodePoint < bytes size ifTrue: [ bytes at: aCodePoint + 1 ]
]

{ #category : 'converting' }
TokByteAlphabet class >> bytesOf: aString [
	"Answer nil when a character is not in the alphabet."

	^ aString asArray collect: [ :each | (self byteOf: each asInteger) ifNil: [ ^ nil ] ] as: ByteArray
]

{ #category : 'converting' }
TokByteAlphabet class >> bytesOfCharactersIn: aByteArray from: start to: stop [
	"The strings of a vocabulary come as UTF-8. Answer the bytes that such a string writes. A character that is not in the alphabet stands for its own bytes."

	| result size index |
	result := ByteArray new: stop - start + 1.
	size := 0.
	index := start.
	[ index <= stop ] whileTrue: [
			| byte read |
			byte := aByteArray at: index.
			"The alphabet goes to U+0143: past ASCII, its characters have two bytes."
			read := (byte between: 16rC2 and: 16rC5) ifTrue: [
				        self byteOf: (byte bitAnd: 16r1F) * 64 + ((aByteArray at: index + 1) bitAnd: 16r3F) ].
			result at: (size := size + 1) put: (read ifNil: [ byte ]).
			index := index + (read ifNil: [ 1 ] ifNotNil: [ 2 ]) ].
	^ size = result size
		  ifTrue: [ result ]
		  ifFalse: [ result copyFrom: 1 to: size ]
]

{ #category : 'accessing' }
TokByteAlphabet class >> codes [
	"The code point of each byte, from 0."

	^ codes ifNil: [
			  | next |
			  next := 255.
			  codes := (0 to: 255) collect: [ :byte |
					           ((byte between: 33 and: 126) or: [ (byte between: 161 and: 172) or: [ byte between: 174 and: 255 ] ])
						           ifTrue: [ byte ]
						           ifFalse: [ next := next + 1 ] ] ]
]

{ #category : 'testing' }
TokByteAlphabet class >> isWrittenIn: aByteArray from: start to: stop [
	"Whether the UTF-8 bytes of a string have only characters of the alphabet."

	| index byte |
	index := start.
	[ index <= stop ] whileTrue: [
			byte := aByteArray at: index.
			(byte > 32 and: [ byte < 127 ])
				ifTrue: [ index := index + 1 ]
				ifFalse: [
						((byte between: 16rC2 and: 16rC5) and: [
							 (self byteOf: (byte bitAnd: 16r1F) * 64 + ((aByteArray at: index + 1) bitAnd: 16r3F)) isNotNil ]) ifFalse: [ ^ false ].
						index := index + 2 ] ].
	^ true
]

{ #category : 'converting' }
TokByteAlphabet class >> stringOf: aByteArray [
	"Write bytes as text."

	| alphabet |
	alphabet := self codes.
	^ (TokText codes: (aByteArray collect: [ :byte | alphabet at: byte + 1 ] as: WordArray)) asString
]
