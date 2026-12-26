"
I map pairs of tokens to a number, with open addressing in two arrays of 64-bit words. A dictionary of the 446,000 merges of a large model would make as many objects; I make two.
"
Class {
	#name : 'TokPairTable',
	#superclass : 'Object',
	#instVars : [
		'keys',
		'values',
		'size',
		'mask'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokPairTable class >> new: anInteger [
	"Room for at least so many pairs."

	^ self new setCapacity: anInteger
]

{ #category : 'accessing' }
TokPairTable >> at: left with: right [
	"Answer nil when the pair is absent."

	| key slot found |
	key := (left bitShift: 30) + right + 1.
	slot := self slotOf: left with: right.
	[ (found := keys at: slot) = key ] whileFalse: [
			found = 0 ifTrue: [ ^ nil ].
			slot := (slot bitAnd: mask) + 1 ].
	^ values at: slot
]

{ #category : 'accessing' }
TokPairTable >> at: left with: right put: anInteger [

	| key slot found |
	size * 2 > mask ifTrue: [ self grow ].
	key := (left bitShift: 30) + right + 1.
	slot := self slotOf: left with: right.
	[ (found := keys at: slot) = key or: [ found = 0 ] ] whileFalse: [ slot := (slot bitAnd: mask) + 1 ].
	found = 0 ifTrue: [
			size := size + 1.
			keys at: slot put: key ].
	^ values at: slot put: anInteger
]

{ #category : 'private' }
TokPairTable >> grow [

	| oldKeys oldValues |
	oldKeys := keys.
	oldValues := values.
	self setCapacity: size * 2.
	1 to: oldKeys size do: [ :i |
			| key |
			key := (oldKeys at: i) - 1.
			key < 0 ifFalse: [ self at: (key bitShift: -30) with: (key bitAnd: 16r3FFFFFFF) put: (oldValues at: i) ] ]
]

{ #category : 'enumerating' }
TokPairTable >> keysAndValuesDo: aBlock [
	"Give the left number, the right number and the value of each pair, in no order."

	1 to: keys size do: [ :i |
			| key |
			key := (keys at: i) - 1.
			key < 0 ifFalse: [ aBlock value: (key bitShift: -30) value: (key bitAnd: 16r3FFFFFFF) value: (values at: i) ] ]
]

{ #category : 'private' }
TokPairTable >> setCapacity: anInteger [

	| capacity |
	capacity := 16.
	[ capacity < (anInteger * 2) ] whileTrue: [ capacity := capacity * 2 ].
	mask := capacity - 1.
	size := 0.
	keys := DoubleWordArray new: capacity.
	values := DoubleWordArray new: capacity
]

{ #category : 'accessing' }
TokPairTable >> size [

	^ size
]

{ #category : 'private' }
TokPairTable >> slotOf: left with: right [

	| hash |
	hash := (left bitAnd: 16rFFFFFF) * 16r9E3779B1 + ((right bitAnd: 16rFFFFFF) * 16r85EBCA77).
	^ ((hash bitXor: (hash bitShift: -21)) bitAnd: mask) + 1
]
