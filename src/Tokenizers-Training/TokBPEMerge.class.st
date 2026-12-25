"
I am an entry of the queue of a BPE training: a pair, its count, and the words where it can be. When my count is not the count of the pair any more, the training gives me the new count and puts me back. Of two entries, the one with the larger count comes first, and of equal counts the one with the smaller pair.

	(TokBPEMerge pair: 3 count: 5 places: #( 1 4 )) count ""5""

This follows tk-train/src/trainers/bpe/mod.rs of tokenizers 1.0.1, under the Apache License 2.0.
"
Class {
	#name : 'TokBPEMerge',
	#superclass : 'Object',
	#instVars : [
		'pair',
		'count',
		'places'
	],
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'instance creation' }
TokBPEMerge class >> pair: anInteger count: aCount places: aSet [

	^ self new setPair: anInteger count: aCount places: aSet
]

{ #category : 'accessing' }
TokBPEMerge >> count [

	^ count
]

{ #category : 'accessing' }
TokBPEMerge >> count: anInteger [

	count := anInteger
]

{ #category : 'accessing' }
TokBPEMerge >> isBefore: aMerge [
	"The order of the queue."

	^ count > aMerge count or: [ count = aMerge count and: [ pair <= aMerge pair ] ]
]

{ #category : 'accessing' }
TokBPEMerge >> pair [

	^ pair
]

{ #category : 'accessing' }
TokBPEMerge >> places [

	^ places
]

{ #category : 'accessing' }
TokBPEMerge >> placesDo: aBlock [
	"Each word where the pair can be."

	places do: aBlock
]

{ #category : 'accessing' }
TokBPEMerge >> setPair: anInteger count: aCount places: aSet [

	pair := anInteger.
	count := aCount.
	places := aSet
]
