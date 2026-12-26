"
I am an entry of the queue of a TokBPELoggedTraining: my places are the part of the list of my pair from start to stop.

	| log |
	log := OrderedCollection withAll: #( 4 7 9 ).
	(TokBPELoggedMerge pair: 3 count: 5 log: log from: 2 to: 3) places ""an OrderedCollection(7 9)""
"
Class {
	#name : 'TokBPELoggedMerge',
	#superclass : 'TokBPEMerge',
	#instVars : [
		'log',
		'start',
		'stop'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'instance creation' }
TokBPELoggedMerge class >> pair: anInteger count: aCount log: anOrderedCollection from: aStart to: aStop [

	^ (self pair: anInteger count: aCount places: nil)
		  setLog: anOrderedCollection from: aStart to: aStop;
		  yourself
]

{ #category : 'accessing' }
TokBPELoggedMerge >> places [

	^ log copyFrom: start to: stop
]

{ #category : 'accessing' }
TokBPELoggedMerge >> placesDo: aBlock [

	log from: start to: stop do: aBlock
]

{ #category : 'accessing' }
TokBPELoggedMerge >> setLog: anOrderedCollection from: aStart to: aStop [

	log := anOrderedCollection.
	start := aStart.
	stop := aStop
]
