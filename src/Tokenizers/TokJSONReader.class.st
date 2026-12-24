"
I read JSON from the bytes of a file.

	(TokJSONReader on: '{""a"": [1, 2.5, null]}' utf8Encoded) read at: 'a' ""#(1 2.5 nil)""

The image has other readers. I am here for two reasons. A tokenizer.json of 20 megabytes is mostly one vocabulary, and a reader that makes a string of each token takes most of the time of loading: I let another object read the value of a key, with at:do:. And I read a number with a fraction as the reference does, which is not always the nearest one: the scores of a Unigram model must be the same to the last bit, for the same way to win among nearly equal ones.

I am strict: what is not JSON is a TokFileError with the place of the error.
"
Class {
	#name : 'TokJSONReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'path',
		'handlers'
	],
	#classVars : [
		'PowersOfTen'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokJSONReader class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'accessing' }
TokJSONReader class >> powersOfTen [
	"From 0 to 308."

	^ PowersOfTen ifNil: [ PowersOfTen := (0 to: 308) collect: [ :power | (10 raisedTo: power) asFloat ] ]
]

{ #category : 'configuring' }
TokJSONReader >> at: aPath do: aBlock [
	"The value of a key is what the block answers. aPath has the keys from the outside, with points between them. The block gets me, before the first byte of the value, and reads it."

	handlers at: aPath put: aBlock
]

{ #category : 'private' }
TokJSONReader >> byteAt: anIndex [

	^ anIndex <= bytes size
		  ifTrue: [ bytes at: anIndex ]
		  ifFalse: [ self signal: 'the text ends too early' ]
]

{ #category : 'enumerating' }
TokJSONReader >> elementsDo: aBlock [
	"Go through an array. The block must read one element."

	self isAt: 91 orSignal: 'expected an array'.
	position := position + 1.
	self nextNonSpace = 93 ifTrue: [
			position := position + 1.
			^ self ].
	[
		aBlock value.
		self goesOnUntil: 93 ] whileTrue
]

{ #category : 'private' }
TokJSONReader >> goesOnUntil: aByte [
	"Read the comma or the closing sign after an element."

	| byte |
	byte := self nextNonSpace.
	position := position + 1.
	byte = 44 ifTrue: [ ^ true ].
	byte = aByte ifTrue: [ ^ false ].
	position := position - 1.
	self signal: 'expected a comma or the end of the list'
]

{ #category : 'private' }
TokJSONReader >> isAt: aByte orSignal: aString [

	self nextNonSpace = aByte ifFalse: [ self signal: aString ]
]

{ #category : 'testing' }
TokJSONReader >> isAtArray [

	^ self nextNonSpace = 91
]

{ #category : 'testing' }
TokJSONReader >> isAtObject [

	^ self nextNonSpace = 123
]

{ #category : 'testing' }
TokJSONReader >> isAtString [

	^ self nextNonSpace = 34
]

{ #category : 'numbers' }
TokJSONReader >> isDigitAt: anIndex [

	^ anIndex <= bytes size and: [ (bytes at: anIndex) between: 48 and: 57 ]
]

{ #category : 'enumerating' }
TokJSONReader >> membersDo: aBlock [
	"Go through an object. The block gets the bytes of a key as readStringDo: gives them, and must read the value."

	self isAt: 123 orSignal: 'expected an object'.
	position := position + 1.
	self nextNonSpace = 125 ifTrue: [
			position := position + 1.
			^ self ].
	[
		self readStringDo: aBlock before: 58.
		self goesOnUntil: 125 ] whileTrue
]

{ #category : 'private' }
TokJSONReader >> nextNonSpace [
	"The next byte that is not white space. I stay before it."

	self skipSpaces.
	^ self byteAt: position
]

{ #category : 'reading' }
TokJSONReader >> read [
	"Answer the value that the whole text holds."

	| value |
	value := self readValue.
	self skipSpaces.
	position <= bytes size ifTrue: [ self signal: 'text after the end of the value' ].
	^ value
]

{ #category : 'reading' }
TokJSONReader >> readArray [

	^ Array streamContents: [ :out | self elementsDo: [ out nextPut: self readValue ] ]
]

{ #category : 'private' }
TokJSONReader >> readEscape [
	"I am after a backslash. Answer a code point."

	| byte code low |
	byte := self byteAt: position.
	position := position + 1.
	byte = 117 ifFalse: [
			| index |
			index := #[ 34 92 47 98 102 110 114 116 ] indexOf: byte.
			index = 0 ifTrue: [ self signal: 'an unknown escape' ].
			^ #[ 34 92 47 8 12 10 13 9 ] at: index ].
	code := self readHexadecimal.
	(code between: 16rD800 and: 16rDFFF) ifFalse: [ ^ code ].
	(code < 16rDC00 and: [ (self byteAt: position) = 92 and: [ (self byteAt: position + 1) = 117 ] ]) ifFalse: [
		self signal: 'half of a surrogate pair' ].
	position := position + 2.
	low := self readHexadecimal.
	(low between: 16rDC00 and: 16rDFFF) ifFalse: [ self signal: 'half of a surrogate pair' ].
	^ (code - 16rD800 bitShift: 10) + (low - 16rDC00) + 16r10000
]

{ #category : 'numbers' }
TokJSONReader >> readExponent [
	"I am at the letter e."

	| isNegative value byte |
	position := position + 1.
	byte := self byteAt: position.
	isNegative := byte = 45.
	(isNegative or: [ byte = 43 ]) ifTrue: [ position := position + 1 ].
	(self isDigitAt: position) ifFalse: [ self signal: 'expected a digit' ].
	value := 0.
	[ self isDigitAt: position ] whileTrue: [
			value := value * 10 + (bytes at: position) - 48 min: 100000.
			position := position + 1 ].
	^ isNegative
		  ifTrue: [ value negated ]
		  ifFalse: [ value ]
]

{ #category : 'private' }
TokJSONReader >> readHexadecimal [

	| value |
	value := 0.
	4 timesRepeat: [
			| digit |
			digit := (self byteAt: position) asCharacter digitValue.
			(digit between: 0 and: 15) ifFalse: [ self signal: 'expected four hexadecimal digits' ].
			value := value * 16 + digit.
			position := position + 1 ].
	^ value
]

{ #category : 'numbers' }
TokJSONReader >> readNumber [
	"Answer an integer when there is no fraction and no exponent, and 64 bits can hold it, else a float.

	The reference keeps the digits that fit in 64 bits, and then multiplies or divides once by a power of ten. The result can be one step away from the nearest float. I do the same."

	| isNegative significand exponent isExact byte limit |
	limit := 16rFFFFFFFFFFFFFFFF.
	isExact := true.
	exponent := 0.
	significand := 0.
	(isNegative := self nextNonSpace = 45) ifTrue: [ position := position + 1 ].
	((self byteAt: position) between: 48 and: 57) ifFalse: [ self signal: 'expected a value' ].
	((bytes at: position) = 48 and: [ self isDigitAt: position + 1 ]) ifTrue: [ self signal: 'a number that starts with 0' ].
	[ self isDigitAt: position ] whileTrue: [
			| next |
			next := significand * 10 + (bytes at: position) - 48.
			(exponent = 0 and: [ next <= limit ])
				ifTrue: [ significand := next ]
				ifFalse: [
						exponent := exponent + 1.
						isExact := false ].
			position := position + 1 ].
	byte := bytes at: position ifAbsent: [ 0 ].
	byte = 46 ifTrue: [
			| isFull |
			isExact := false.
			isFull := false.
			position := position + 1.
			(self isDigitAt: position) ifFalse: [ self signal: 'expected a digit' ].
			[ self isDigitAt: position ] whileTrue: [
					| next |
					next := significand * 10 + (bytes at: position) - 48.
					(isFull or: [ next > limit ])
						ifTrue: [ isFull := true ]
						ifFalse: [
								significand := next.
								exponent := exponent - 1 ].
					position := position + 1 ].
			byte := bytes at: position ifAbsent: [ 0 ] ].
	(byte = 101 or: [ byte = 69 ]) ifTrue: [
			isExact := false.
			exponent := exponent + self readExponent ].
	(isExact and: [ isNegative not or: [ significand between: 1 and: 16r8000000000000000 ] ]) ifTrue: [
			^ isNegative
				  ifTrue: [ significand negated ]
				  ifFalse: [ significand ] ].
	^ (self scale: significand by: exponent) * (isNegative
		   ifTrue: [ -1.0 ]
		   ifFalse: [ 1.0 ])
]

{ #category : 'reading' }
TokJSONReader >> readObject [

	| result |
	result := OrderedDictionary new.
	self membersDo: [ :source :start :stop |
			| key outside |
			key := TokUTF8 stringFrom: source from: start to: stop.
			outside := path.
			path := outside ifEmpty: [ key ] ifNotEmpty: [ outside , '.' , key ].
			result at: key put: (handlers at: path ifPresent: [ :block | block value: self ] ifAbsent: [ self readValue ]).
			path := outside ].
	^ result
]

{ #category : 'reading' }
TokJSONReader >> readString [

	^ self readStringDo: [ :source :start :stop | TokUTF8 stringFrom: source from: start to: stop ]
]

{ #category : 'reading' }
TokJSONReader >> readStringDo: aBlock [
	"Answer the value of the block for the bytes of the next string: an array, and the first and the last index in it."

	| start byte ascii |
	self nextNonSpace = 34 ifFalse: [ self signal: 'expected a string' ].
	start := position + 1.
	ascii := true.
	position := start.
	[ (byte := self byteAt: position) = 34 or: [ byte = 92 ] ] whileFalse: [
			byte < 32 ifTrue: [ self signal: 'a control character in a string' ].
			byte > 127 ifTrue: [ ascii := false ].
			position := position + 1 ].
	byte = 92 ifTrue: [
			| unescaped |
			unescaped := self unescapedFrom: start.
			^ aBlock value: unescaped value: 1 value: unescaped size ].
	(ascii or: [ TokUTF8 isValid: bytes from: start to: position - 1 ]) ifFalse: [ self signal: 'bytes that are not UTF-8' ].
	position := position + 1.
	^ aBlock value: bytes value: start value: position - 2
]

{ #category : 'private' }
TokJSONReader >> readStringDo: aBlock before: aByte [

	self readStringDo: [ :source :start :stop |
			self isAt: aByte orSignal: 'expected a colon'.
			position := position + 1.
			aBlock value: source value: start value: stop ]
]

{ #category : 'reading' }
TokJSONReader >> readValue [

	| byte |
	byte := self nextNonSpace.
	byte = 123 ifTrue: [ ^ self readObject ].
	byte = 91 ifTrue: [ ^ self readArray ].
	byte = 34 ifTrue: [ ^ self readString ].
	byte = 116 ifTrue: [ ^ self readWord: 'true' as: true ].
	byte = 102 ifTrue: [ ^ self readWord: 'false' as: false ].
	byte = 110 ifTrue: [ ^ self readWord: 'null' as: nil ].
	^ self readNumber
]

{ #category : 'private' }
TokJSONReader >> readWord: aString as: anObject [

	aString do: [ :each |
			(self byteAt: position) = each asInteger ifFalse: [ self signal: 'expected ' , aString ].
			position := position + 1 ].
	^ anObject
]

{ #category : 'numbers' }
TokJSONReader >> scale: anInteger by: exponent [

	| powers value rest |
	powers := self class powersOfTen.
	value := anInteger asFloat.
	value = 0.0 ifTrue: [ ^ value ].
	exponent > 0 ifTrue: [
			exponent <= 308 ifTrue: [ value := value * (powers at: exponent + 1) ].
			(exponent > 308 or: [ value isInfinite ]) ifTrue: [ self signal: 'a number that is too large' ].
			^ value ].
	rest := exponent negated.
	[ rest > 308 and: [ value > 0.0 ] ] whileTrue: [
			value := value / (powers at: 309).
			rest := rest - 308 ].
	^ value = 0.0
		  ifTrue: [ value ]
		  ifFalse: [ value / (powers at: rest + 1) ]
]

{ #category : 'private' }
TokJSONReader >> setBytes: aByteArray [

	bytes := aByteArray.
	position := 1.
	path := ''.
	handlers := Dictionary new
]

{ #category : 'error handling' }
TokJSONReader >> signal: aString [

	^ TokFileError signal: ('Not a JSON file that I can read: {1}, at byte {2}.' format: {
				   aString.
				   position })
]

{ #category : 'private' }
TokJSONReader >> skipSpaces [

	| byte |
	[
		position <= bytes size and: [
				byte := bytes at: position.
				byte = 32 or: [ byte = 10 or: [ byte = 13 or: [ byte = 9 ] ] ] ] ] whileTrue: [ position := position + 1 ]
]

{ #category : 'private' }
TokJSONReader >> unescapedFrom: start [
	"position is at the first backslash of a string that starts at start. Answer the bytes of the whole string."

	| out byte |
	out := WriteStream on: (ByteArray new: 32).
	out next: position - start putAll: bytes startingAt: start.
	[ (byte := self byteAt: position) = 34 ] whileFalse: [
			byte < 32 ifTrue: [ self signal: 'a control character in a string' ].
			position := position + 1.
			byte = 92
				ifTrue: [ TokUTF8 bytesOf: self readEscape do: [ :each | out nextPut: each ] ]
				ifFalse: [ out nextPut: byte ] ].
	position := position + 1.
	^ (TokUTF8 isValid: out contents from: 1 to: out position)
		  ifTrue: [ out contents ]
		  ifFalse: [ self signal: 'bytes that are not UTF-8' ]
]
