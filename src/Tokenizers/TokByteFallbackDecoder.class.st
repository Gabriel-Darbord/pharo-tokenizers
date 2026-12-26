"
I put the tokens of single bytes, <0x00> to <0xFF>, together to characters. When the bytes that follow each other are not UTF-8, each of them becomes U+FFFD.

	TokByteFallbackDecoder new decode: #( 'caf' '<0xC3>' '<0xA9>' ) ""'café'""
"
Class {
	#name : 'TokByteFallbackDecoder',
	#superclass : 'TokDecoder',
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'private' }
TokByteFallbackDecoder >> byteOf: aString [
	"The byte that a token writes, or nil."

	| high low |
	(aString size = 6 and: [ (aString beginsWith: '<0x') and: [ aString last = $> ] ]) ifFalse: [ ^ nil ].
	high := (aString at: 4) asUppercase digitValue.
	low := (aString at: 5) asUppercase digitValue.
	^ ((high between: 0 and: 15) and: [ low between: 0 and: 15 ]) ifTrue: [ high * 16 + low ]
]

{ #category : 'decoding' }
TokByteFallbackDecoder >> decodeTokens: anArray [

	| result bytes |
	result := OrderedCollection new: anArray size.
	bytes := OrderedCollection new.
	anArray do: [ :each |
			(self byteOf: each) ifNotNil: [ :byte | bytes add: byte ] ifNil: [
					self write: bytes on: result.
					result add: each ] ].
	self write: bytes on: result.
	^ result asArray
]

{ #category : 'writing' }
TokByteFallbackDecoder >> fileNode [

	^ self nodeOfType: 'ByteFallback'
]

{ #category : 'private' }
TokByteFallbackDecoder >> write: bytes on: aCollection [
	"Leave bytes empty."

	| all |
	bytes ifEmpty: [ ^ self ].
	all := bytes asByteArray.
	(TokUTF8 isValid: all from: 1 to: all size)
		ifTrue: [ aCollection add: (TokUTF8 stringFrom: all) ]
		ifFalse: [ all size timesRepeat: [ aCollection add: (Character value: 16rFFFD) asString ] ].
	bytes removeAll
]
