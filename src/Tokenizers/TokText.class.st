"
I am a text on its way through the steps of a tokenizer. I know, for each of my characters, which characters of the original text it comes from.

I hold code points and not a String, so that every step works on the same kind of array whatever the characters are. A code point that no Unicode text can hold, such as half of a surrogate pair, becomes U+FFFD, the replacement character.

A place in the original text counts characters from 0 here, and the end is not included: startAt: and stopAt: are what the Python library calls the offsets. TokEncoding makes intervals from 1 of them.

	| text |
	text := TokNormalizationForm nfc normalize: (TokText on: 'e', (Character value: 16r301) asString).
	text asString. ""'é'""
	{ text startAt: 1. text stopAt: 1 } ""#(0 1)""

I never change. A step that changes the text makes another one with a TokTextBuilder.
"
Class {
	#name : 'TokText',
	#superclass : 'Object',
	#instVars : [
		'codes',
		'starts',
		'stops',
		'base',
		'tracked'
	],
	#category : 'Tokenizers-Text',
	#package : 'Tokenizers',
	#tag : 'Text'
}

{ #category : 'instance creation' }
TokText class >> codes: aWordArray [

	^ self new setCodes: aWordArray base: 0 tracked: false
]

{ #category : 'private' }
TokText class >> codesOf: aString [

	| result code |
	result := WordArray new: aString size.
	aString isWideString ifFalse: [
			1 to: aString size do: [ :i | result at: i put: (aString basicAt: i) ].
			^ result ].
	1 to: aString size do: [ :i |
			code := aString basicAt: i.
			(code > 16r10FFFF or: [ code between: 16rD800 and: 16rDFFF ]) ifTrue: [ code := 16rFFFD ].
			result at: i put: code ].
	^ result
]

{ #category : 'instance creation' }
TokText class >> on: aString [

	^ self on: aString tracked: true
]

{ #category : 'instance creation' }
TokText class >> on: aString tracked: aBoolean [
	"A text that is not tracked does not know where its characters come from. It is enough to get the numbers."

	^ self new setCodes: (self codesOf: aString) base: 0 tracked: aBoolean
]

{ #category : 'converting' }
TokText >> asString [

	^ self stringFrom: 1 to: codes size
]

{ #category : 'accessing' }
TokText >> at: anIndex [

	^ codes at: anIndex
]

{ #category : 'accessing' }
TokText >> codes [

	^ codes
]

{ #category : 'copying' }
TokText >> copyFrom: start to: stop [
	"The characters of the copy keep their places in the original text."

	(start = 1 and: [ stop = codes size ]) ifTrue: [ ^ self ].
	^ self class new
		  setCodes: (codes copyFrom: start to: stop) base: base + start - 1 tracked: tracked;
		  setStarts: (starts ifNotNil: [ starts copyFrom: start to: stop ]) stops: (stops ifNotNil: [ stops copyFrom: start to: stop ])
]

{ #category : 'testing' }
TokText >> isEmpty [

	^ codes size = 0
]

{ #category : 'testing' }
TokText >> isTracked [

	^ tracked
]

{ #category : 'printing' }
TokText >> printOn: aStream [

	super printOn: aStream.
	aStream << '('.
	self asString printOn: aStream.
	aStream << ')'
]

{ #category : 'private' }
TokText >> setCodes: aWordArray base: anInteger tracked: aBoolean [

	codes := aWordArray.
	base := anInteger.
	tracked := aBoolean
]

{ #category : 'private' }
TokText >> setStarts: startArray stops: stopArray [

	starts := startArray.
	stops := stopArray
]

{ #category : 'accessing' }
TokText >> size [

	^ codes size
]

{ #category : 'places' }
TokText >> startAt: anIndex [
	"The number of characters of the original text before the ones that the character at anIndex comes from."

	^ starts ifNil: [ base + anIndex - 1 ] ifNotNil: [ starts at: anIndex ]
]

{ #category : 'places' }
TokText >> stopAt: anIndex [

	^ stops ifNil: [ base + anIndex ] ifNotNil: [ stops at: anIndex ]
]

{ #category : 'converting' }
TokText >> stringFrom: start to: stop [

	| wide string |
	wide := false.
	start to: stop do: [ :i | (codes at: i) > 255 ifTrue: [ wide := true ] ].
	string := (wide
		           ifTrue: [ WideString ]
		           ifFalse: [ ByteString ]) new: stop - start + 1.
	start to: stop do: [ :i | string basicAt: i - start + 1 put: (codes at: i) ].
	^ string
]
