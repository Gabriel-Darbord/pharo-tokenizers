"
I am the tokens that a model finds in one piece of text: for each, its number and the first and last character of the piece that it comes from, counted from 1.
"
Class {
	#name : 'TokTokenList',
	#superclass : 'Object',
	#instVars : [
		'ids',
		'firsts',
		'lasts',
		'size',
		'codes'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokTokenList class >> new: anInteger [
	"Room for so many tokens before I grow."

	^ self basicNew setCapacity: (anInteger max: 1)
]

{ #category : 'adding' }
TokTokenList >> add: anId from: first to: last [

	size = ids size ifTrue: [ self grow ].
	size := size + 1.
	ids at: size put: anId.
	firsts at: size put: first.
	lasts at: size put: last
]

{ #category : 'adding' }
TokTokenList >> extendTo: last [
	"The last token goes on to this character."

	lasts at: size put: last
]

{ #category : 'accessing' }
TokTokenList >> firsts [

	^ firsts
]

{ #category : 'private' }
TokTokenList >> grow [

	ids := ids , (WordArray new: size).
	firsts := firsts , (WordArray new: size).
	lasts := lasts , (WordArray new: size)
]

{ #category : 'accessing' }
TokTokenList >> ids [
	"The numbers, and some room after them. The same is true of firsts and lasts."

	^ ids
]

{ #category : 'initialization' }
TokTokenList >> initialize [

	super initialize.
	self setCapacity: 8
]

{ #category : 'caching' }
TokTokenList >> isOf: aWordArray from: start to: stop [

	codes size = (stop - start + 1) ifFalse: [ ^ false ].
	1 to: codes size do: [ :i | (codes at: i) = (aWordArray at: start + i - 1) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'accessing' }
TokTokenList >> lasts [

	^ lasts
]

{ #category : 'caching' }
TokTokenList >> rememberPiece: aWordArray from: start to: stop [
	"Keep the piece that I am the tokens of, to be found again in a TokPieceCache."

	codes := aWordArray copyFrom: start to: stop.
	ids := ids copyFrom: 1 to: size.
	firsts := firsts copyFrom: 1 to: size.
	lasts := lasts copyFrom: 1 to: size
]

{ #category : 'converting' }
TokTokenList >> reversed [

	| result |
	result := self class new: size.
	size to: 1 by: -1 do: [ :i | result add: (ids at: i) from: (firsts at: i) to: (lasts at: i) ].
	^ result
]

{ #category : 'private' }
TokTokenList >> setCapacity: anInteger [

	size := 0.
	ids := WordArray new: anInteger.
	firsts := WordArray new: anInteger.
	lasts := WordArray new: anInteger
]

{ #category : 'accessing' }
TokTokenList >> size [

	^ size
]

{ #category : 'accessing' }
TokTokenList >> size: anInteger [
	"Keep the first tokens only."

	size := anInteger
]
