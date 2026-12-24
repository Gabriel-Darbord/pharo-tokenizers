"
I decode tokens one at a time, while a model writes them. A token can be half of a character, or change what stands before it, so I give text only when it is sure.

	| tokenizer stream |
	tokenizer := TokTokenizer example.
	stream := tokenizer decodeStream.
	String streamContents: [ :out |
		(tokenizer encode: 'low lower') ids do: [ :id | (stream next: id) ifNotNil: [ :text | out nextPutAll: text ] ] ] ""'low lower'""

I keep the last few tokens only, so that a long text costs no more for each token than a short one.
"
Class {
	#name : 'TokDecodeStream',
	#superclass : 'Object',
	#instVars : [
		'tokenizer',
		'ids',
		'prefix',
		'prefixSize',
		'skipsSpecialTokens'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokDecodeStream class >> on: aTokenizer [

	^ self new setTokenizer: aTokenizer
]

{ #category : 'instance creation' }
TokDecodeStream class >> on: aTokenizer skippingSpecialTokens: aBoolean [

	^ self new setTokenizer: aTokenizer skippingSpecialTokens: aBoolean
]

{ #category : 'initialization' }
TokDecodeStream >> initialize [

	super initialize.
	ids := OrderedCollection new.
	prefix := ''.
	prefixSize := 0
]

{ #category : 'private' }
TokDecodeStream >> isComplete: aString [
	"A text that ends with U+FFFD may have half of a character there."

	^ aString isEmpty or: [ aString last asInteger ~= 16rFFFD ]
]

{ #category : 'decoding' }
TokDecodeStream >> next: anId [
	"Answer the text that this token adds, or nil when it is not complete yet: ask again with the next token."

	| text new |
	(prefix isEmpty and: [ ids isNotEmpty ]) ifTrue: [
			text := self textOfIds.
			(self isComplete: text) ifTrue: [
					prefix := text.
					prefixSize := ids size ] ].
	ids add: anId.
	text := self textOfIds.
	(text size > prefix size and: [ self isComplete: text ]) ifFalse: [ ^ nil ].
	(text beginsWith: prefix) ifFalse: [
		TokError signal: 'The new token changes text that was already given. The decoder of this tokenizer cannot work token by token.' ].
	new := text copyFrom: prefix size + 1 to: text size.
	ids removeFirst: prefixSize.
	prefix := self textOfIds.
	prefixSize := ids size.
	^ new
]

{ #category : 'private' }
TokDecodeStream >> setTokenizer: aTokenizer [

	tokenizer := aTokenizer
]

{ #category : 'private' }
TokDecodeStream >> setTokenizer: aTokenizer skippingSpecialTokens: aBoolean [

	tokenizer := aTokenizer.
	skipsSpecialTokens := aBoolean
]

{ #category : 'private' }
TokDecodeStream >> textOfIds [

	^ tokenizer decode: ids skipSpecialTokens: skipsSpecialTokens
]
