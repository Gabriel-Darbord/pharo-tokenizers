"
I turn code points into the bytes of UTF-8 and back.

	TokUTF8 stringFrom: #[ 226 130 172 ] ""'€'""

I work on arrays of integers, one character at a time, where the encoder of the image wants a whole string. A broken sequence gives U+FFFD, once for each longest part that could start a character, as Unicode recommends and as Python and Rust do.
"
Class {
	#name : 'TokUTF8',
	#superclass : 'Object',
	#category : 'Tokenizers-Text',
	#package : 'Tokenizers',
	#tag : 'Text'
}

{ #category : 'encoding' }
TokUTF8 class >> bytesOf: aCodePoint do: aBlock [

	aCodePoint < 16r80 ifTrue: [ ^ aBlock value: aCodePoint ].
	aCodePoint < 16r800
		ifTrue: [ aBlock value: 16rC0 + (aCodePoint bitShift: -6) ]
		ifFalse: [
				aCodePoint < 16r10000
					ifTrue: [ aBlock value: 16rE0 + (aCodePoint bitShift: -12) ]
					ifFalse: [
							aBlock value: 16rF0 + (aCodePoint bitShift: -18).
							aBlock value: 16r80 + ((aCodePoint bitShift: -12) bitAnd: 16r3F) ].
				aBlock value: 16r80 + ((aCodePoint bitShift: -6) bitAnd: 16r3F) ].
	aBlock value: 16r80 + (aCodePoint bitAnd: 16r3F)
]

{ #category : 'encoding' }
TokUTF8 class >> bytesOf: codes from: start to: stop [

	| size bytes index |
	size := 0.
	start to: stop do: [ :i |
			| code |
			code := codes at: i.
			size := size + (code < 16r80
				         ifTrue: [ 1 ]
				         ifFalse: [ self sizeOf: code ]) ].
	bytes := ByteArray new: size.
	index := 0.
	start to: stop do: [ :i |
			| code |
			code := codes at: i.
			code < 16r80
				ifTrue: [ bytes at: (index := index + 1) put: code ]
				ifFalse: [ self bytesOf: code do: [ :byte | bytes at: (index := index + 1) put: byte ] ] ].
	^ bytes
]

{ #category : 'encoding' }
TokUTF8 class >> bytesOfString: aString [

	| codes |
	codes := (TokText on: aString) codes.
	^ self bytesOf: codes from: 1 to: codes size
]

{ #category : 'decoding' }
TokUTF8 class >> codesIn: bytes from: start to: stop do: aBlock [

	| index |
	index := start.
	[ index <= stop ] whileTrue: [
			| byte length code least |
			byte := bytes at: index.
			byte < 16r80
				ifTrue: [
						aBlock value: byte.
						index := index + 1 ]
				ifFalse: [
						length := 0.
						least := 16r80.
						(byte between: 16rC2 and: 16rDF) ifTrue: [
								length := 1.
								code := byte - 16rC0 ].
						(byte between: 16rE0 and: 16rEF) ifTrue: [
								length := 2.
								code := byte - 16rE0 ].
						(byte between: 16rF0 and: 16rF4) ifTrue: [
								length := 3.
								code := byte - 16rF0 ].
						index := index + 1.
						length = 0
							ifTrue: [ aBlock value: 16rFFFD ]
							ifFalse: [
									[ length > 0 and: [ index <= stop and: [ self is: (bytes at: index) after: byte continuing: code ] ] ] whileTrue: [
											code := (code bitShift: 6) + ((bytes at: index) bitAnd: 16r3F).
											byte := 0.
											length := length - 1.
											index := index + 1 ].
									aBlock value: (length = 0
											 ifTrue: [ code ]
											 ifFalse: [ 16rFFFD ]) ] ] ]
]

{ #category : 'private' }
TokUTF8 class >> is: next after: lead continuing: code [
	"Only the byte after the first one has narrower limits: they leave out long forms, surrogates and what is above U+10FFFF. lead is 0 for the bytes after it."

	(next bitAnd: 16rC0) = 16r80 ifFalse: [ ^ false ].
	lead = 16rE0 ifTrue: [ ^ next >= 16rA0 ].
	lead = 16rED ifTrue: [ ^ next < 16rA0 ].
	lead = 16rF0 ifTrue: [ ^ next >= 16r90 ].
	lead = 16rF4 ifTrue: [ ^ next < 16r90 ].
	^ true
]

{ #category : 'decoding' }
TokUTF8 class >> isValid: bytes from: start to: stop [
	"True when the bytes are the UTF-8 form of a text."

	| index |
	index := start.
	[ index <= stop and: [ (bytes at: index) < 16r80 ] ] whileTrue: [ index := index + 1 ].
	index > stop ifTrue: [ ^ true ].
	self
		codesIn: bytes
		from: index
		to: stop
		do: [ :code |
				(code = 16rFFFD and: [
						 (index + 2 <= stop and: [
							  (bytes at: index) = 16rEF and: [ (bytes at: index + 1) = 16rBF and: [ (bytes at: index + 2) = 16rBD ] ] ]) not ])
					ifTrue: [ ^ false ].
				index := index + (self sizeOf: code) ].
	^ true
]

{ #category : 'encoding' }
TokUTF8 class >> sizeOf: aCodePoint [

	aCodePoint < 16r80 ifTrue: [ ^ 1 ].
	aCodePoint < 16r800 ifTrue: [ ^ 2 ].
	^ aCodePoint < 16r10000
		  ifTrue: [ 3 ]
		  ifFalse: [ 4 ]
]

{ #category : 'decoding' }
TokUTF8 class >> stringFrom: aByteArray [

	^ self stringFrom: aByteArray from: 1 to: aByteArray size
]

{ #category : 'decoding' }
TokUTF8 class >> stringFrom: aByteArray from: start to: stop [

	| ascii codes size |
	ascii := true.
	start to: stop do: [ :i | (aByteArray at: i) > 127 ifTrue: [ ascii := false ] ].
	ascii ifTrue: [
			^ (ByteString new: stop - start + 1)
				  replaceFrom: 1
				  to: stop - start + 1
				  with: aByteArray
				  startingAt: start ].
	codes := WordArray new: stop - start + 1.
	size := 0.
	self
		codesIn: aByteArray
		from: start
		to: stop
		do: [ :code | codes at: (size := size + 1) put: code ].
	^ (TokText codes: codes) stringFrom: 1 to: size
]
