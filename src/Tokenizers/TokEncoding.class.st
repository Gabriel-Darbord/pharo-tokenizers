"
I am what a tokenizer makes of a text: the numbers that a model reads, and what each of them stands for.

	| encoding |
	encoding := TokTokenizer example encode: 'low lower'.
	encoding ids. ""#(0 13 13 14 1)""
	encoding tokens. ""#('<s>' '▁low' '▁low' 'er' '</s>')""
	encoding placeAt: 2. ""(1 to: 3)""
	encoding textAt: 4 ""'er'""

A place is an interval of characters of the string that was encoded. It counts from 1, so that string copyFrom: place first to: place last is the text of the token. The Python library counts from 0 and gives the place after the last character: its (0, 3) is my 1 to: 3.
A token that a tokenizer adds, such as [CLS], has no place in the text: its interval is empty, 1 to: 0.

All my arrays have one element for each token:

- ids: the numbers;
- tokens: the strings, as the vocabulary writes them;
- places: where they are in the text;
- typeIds: 0 or 1, the text that the model must take the token for;
- attentionMask: 0 for padding, 1 for all others;
- specialTokensMask: 1 for the tokens that the tokenizer added, 0 for those of the text;
- wordIds: the word that the token is a part of, from 0, or nil;
- sequenceIds: 0 for the first text, 1 for the second, or nil.

When the text was cut to a length, overflowing has an encoding for each of the other parts.
"
Class {
	#name : 'TokEncoding',
	#superclass : 'Object',
	#instVars : [
		'tokenizer',
		'texts',
		'ids',
		'typeIds',
		'starts',
		'stops',
		'words',
		'sequences',
		'special',
		'attention',
		'size',
		'overflowing',
		'paddingToken'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokEncoding class >> new: anInteger [
	"Room for so many tokens."

	^ self basicNew setCapacity: anInteger
]

{ #category : 'building' }
TokEncoding >> addId: anId typeId: aTypeId [
	"A token that is not in the text."

	self
		addId: anId
		typeId: aTypeId
		from: 0
		to: 0
		word: nil
		sequence: nil.
	special at: size put: 1
]

{ #category : 'building' }
TokEncoding >> addId: anId typeId: aTypeId from: start to: stop word: aWord sequence: aSequence [

	size := size + 1.
	ids at: size put: anId.
	typeIds at: size put: aTypeId.
	starts at: size put: start.
	stops at: size put: stop.
	words at: size put: aWord.
	sequences at: size put: aSequence.
	special at: size put: 0.
	attention at: size put: 1
]

{ #category : 'accessing' }
TokEncoding >> attentionMask [

	^ attention
]

{ #category : 'building' }
TokEncoding >> filledSize [

	^ size
]

{ #category : 'accessing' }
TokEncoding >> ids [
	"The numbers, for a model."

	^ ids
]

{ #category : 'testing' }
TokEncoding >> isEmpty [

	^ size = 0
]

{ #category : 'accessing' }
TokEncoding >> overflowing [
	"The encodings of the parts of the text that did not fit, when it was cut to a length."

	^ overflowing
]

{ #category : 'building' }
TokEncoding >> overflowing: anArray [

	overflowing := anArray
]

{ #category : 'building' }
TokEncoding >> padTo: anInteger with: aPadding [
	"Put tokens of padding before or after mine, up to this size."

	| missing padded |
	overflowing := overflowing collect: [ :each | each padTo: anInteger with: aPadding ].
	paddingToken := aPadding token.
	missing := anInteger - size.
	missing > 0 ifFalse: [ ^ self ].
	padded := aPadding direction == #Left
		          ifTrue: [ [ :array :value | (Array new: missing withAll: value) , array ] ]
		          ifFalse: [ [ :array :value | array , (Array new: missing withAll: value) ] ].
	ids := padded value: ids value: aPadding id.
	typeIds := padded value: typeIds value: aPadding typeId.
	starts := padded value: starts value: 0.
	stops := padded value: stops value: 0.
	words := padded value: words value: nil.
	sequences := padded value: sequences value: nil.
	special := padded value: special value: 1.
	attention := padded value: attention value: 0.
	size := anInteger
]

{ #category : 'accessing' }
TokEncoding >> placeAt: anIndex [

	^ (starts at: anIndex) + 1 to: (stops at: anIndex)
]

{ #category : 'building' }
TokEncoding >> placeAt: anIndex from: start to: stop [

	starts at: anIndex put: start.
	stops at: anIndex put: stop
]

{ #category : 'accessing' }
TokEncoding >> places [
	"The interval of characters of each token in its text, from 1."

	^ (1 to: size) collect: [ :i | self placeAt: i ]
]

{ #category : 'printing' }
TokEncoding >> printOn: aStream [

	super printOn: aStream.
	aStream << '('.
	self tokens do: [ :each | each printOn: aStream ] separatedBy: [ aStream space ].
	aStream << ')'
]

{ #category : 'accessing' }
TokEncoding >> sequenceIds [

	^ sequences
]

{ #category : 'private' }
TokEncoding >> setCapacity: anInteger [

	size := 0.
	overflowing := #(  ).
	ids := Array new: anInteger.
	typeIds := Array new: anInteger.
	starts := Array new: anInteger.
	stops := Array new: anInteger.
	words := Array new: anInteger.
	sequences := Array new: anInteger.
	special := Array new: anInteger.
	attention := Array new: anInteger
]

{ #category : 'accessing' }
TokEncoding >> size [

	^ size
]

{ #category : 'accessing' }
TokEncoding >> specialTokensMask [

	^ special
]

{ #category : 'accessing' }
TokEncoding >> textAt: anIndex [
	"The characters of the text that a token stands for. Two tokens can have the same ones, when a character has several tokens."

	| place |
	place := self placeAt: anIndex.
	^ (sequences at: anIndex) ifNil: [ '' ] ifNotNil: [ :sequence | (texts at: sequence + 1) copyFrom: place first to: place last ]
]

{ #category : 'accessing' }
TokEncoding >> texts [
	"The one or two strings that were encoded."

	^ texts
]

{ #category : 'accessing' }
TokEncoding >> tokenAt: anIndex [

	^ (paddingToken isNotNil and: [ (attention at: anIndex) = 0 ])
		  ifTrue: [ paddingToken ]
		  ifFalse: [ tokenizer tokenOf: (ids at: anIndex) ]
]

{ #category : 'searching' }
TokEncoding >> tokenIndexAt: aPosition [
	"The index of the first token of the first text that has the character at aPosition, or nil."

	^ self tokenIndexAt: aPosition inSequence: 0
]

{ #category : 'searching' }
TokEncoding >> tokenIndexAt: aPosition inSequence: anInteger [

	1 to: size do: [ :i |
	((sequences at: i) = anInteger and: [ aPosition > (starts at: i) and: [ aPosition <= (stops at: i) ] ]) ifTrue: [ ^ i ] ].
	^ nil
]

{ #category : 'building' }
TokEncoding >> tokenizer: aTokenizer texts: anArray [

	tokenizer := aTokenizer.
	texts := anArray
]

{ #category : 'accessing' }
TokEncoding >> tokens [

	^ (1 to: size) collect: [ :i | self tokenAt: i ]
]

{ #category : 'accessing' }
TokEncoding >> typeIds [

	^ typeIds
]

{ #category : 'accessing' }
TokEncoding >> wordIds [

	^ words
]
