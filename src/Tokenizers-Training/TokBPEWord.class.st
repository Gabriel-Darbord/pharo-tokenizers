"
I am a word of a BPE training: the numbers of its symbols, and the number of characters of each. merge:with:into:maxLength:do: joins a pair wherever it is, and says which pairs of neighbours change.

	| word |
	word := TokBPEWord ids: #( 0 1 2 2 3 ).
	word merge: 2 with: 2 into: 4 maxLength: SmallInteger maxVal do: [ :pair :change | ].
	word ids asArray ""#(0 1 4 3)""

This is a translation of tk-train/src/trainers/bpe/word.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokBPEWord',
	#superclass : 'Object',
	#instVars : [
		'ids',
		'lengths'
	],
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'instance creation' }
TokBPEWord class >> firstOf: aPair [

	^ aPair bitShift: -32
]

{ #category : 'instance creation' }
TokBPEWord class >> ids: aCollection [
	"Each symbol has one character."

	^ self new setIds: aCollection
]

{ #category : 'instance creation' }
TokBPEWord class >> pairOf: anId and: anotherId [
	"A pair of numbers as one integer, whose order is the order of the pairs."

	^ (anId bitShift: 32) bitOr: anotherId
]

{ #category : 'instance creation' }
TokBPEWord class >> secondOf: aPair [

	^ aPair bitAnd: 16rFFFFFFFF
]

{ #category : 'merging' }
TokBPEWord >> ids [

	^ ids
]

{ #category : 'merging' }
TokBPEWord >> merge: first with: second into: replacement maxLength: maxLength do: aBlock [
	"Join each pair of first and second, from the left, into replacement. aBlock gets each pair of neighbours that changes, and -1 or 1. A new pair is given only when its characters are fewer than maxLength."

	| i |
	i := 1.
	[ i <= ids size ] whileTrue: [
			((ids at: i) = first and: [ i < ids size and: [ (ids at: i + 1) = second ] ]) ifTrue: [
					| length |
					length := (lengths at: i) + (lengths at: i + 1).
					i > 1 ifTrue: [
							aBlock value: (self class pairOf: (ids at: i - 1) and: first) value: -1.
							(lengths at: i - 1) + length < maxLength ifTrue: [
								aBlock value: (self class pairOf: (ids at: i - 1) and: replacement) value: 1 ] ].
					ids
						at: i put: replacement;
						removeIndex: i + 1.
					lengths
						at: i put: length;
						removeIndex: i + 1.
					i < ids size ifTrue: [
							aBlock value: (self class pairOf: second and: (ids at: i + 1)) value: -1.
							(lengths at: i + 1) + length < maxLength ifTrue: [
								aBlock value: (self class pairOf: replacement and: (ids at: i + 1)) value: 1 ] ] ].
			i := i + 1 ]
]

{ #category : 'merging' }
TokBPEWord >> pairsDo: aBlock [
	"Each pair of neighbours, from the left."

	1 to: ids size - 1 do: [ :i | aBlock value: (self class pairOf: (ids at: i) and: (ids at: i + 1)) ]
]

{ #category : 'merging' }
TokBPEWord >> setIds: aCollection [

	ids := aCollection asOrderedCollection.
	lengths := OrderedCollection new: ids size withAll: 1
]
