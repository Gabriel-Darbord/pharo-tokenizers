"
I remember the tokens of the last pieces that a model has seen: most words of a text come again.

I have a fixed number of places, and a new piece takes the place of an old one, so I do not grow. An entry is complete before it is stored and never changes, so several processes can use me at the same time.
"
Class {
	#name : 'TokPieceCache',
	#superclass : 'Object',
	#instVars : [
		'entries'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'accessing' }
TokPieceCache class >> longestPiece [
	"A longer piece is not kept: it is rarely seen again."

	^ 64
]

{ #category : 'accessing' }
TokPieceCache >> at: slot ifHolds: codes from: start to: stop [
	"Answer the tokens of a piece, or nil."

	| entry |
	entry := entries at: slot.
	^ (entry isNotNil and: [ entry isOf: codes from: start to: stop ]) ifTrue: [ entry ]
]

{ #category : 'accessing' }
TokPieceCache >> at: slot put: aTokenList [

	^ entries at: slot put: aTokenList
]

{ #category : 'initialization' }
TokPieceCache >> initialize [

	super initialize.
	entries := Array new: 16384
]

{ #category : 'accessing' }
TokPieceCache >> size [
	"The number of pieces that I hold now."

	^ entries count: [ :each | each isNotNil ]
]

{ #category : 'accessing' }
TokPieceCache >> slotOf: codes from: start to: stop [

	| hash |
	hash := 5381.
	start to: stop do: [ :i | hash := (hash bitXor: (codes at: i)) * 16777619 bitAnd: 16rFFFFFFFF ].
	^ ((hash bitXor: (hash bitShift: -15)) bitAnd: 16383) + 1
]
