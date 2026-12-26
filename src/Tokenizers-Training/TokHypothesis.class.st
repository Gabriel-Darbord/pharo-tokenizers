"
I am a way from a node of a TokLattice to its end, in the search of the best ways: fx is the score of the best whole way through me, and gx the score from me to the end.

	(TokHypothesis node: nil next: nil fx: -1.0 gx: -2.0) fx ""-1.0""
"
Class {
	#name : 'TokHypothesis',
	#superclass : 'Object',
	#instVars : [
		'node',
		'next',
		'fx',
		'gx'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'instance creation' }
TokHypothesis class >> node: aNode next: aHypothesisOrNil fx: aFloat gx: anotherFloat [

	^ self new
		  setNode: aNode
		  next: aHypothesisOrNil
		  fx: aFloat
		  gx: anotherFloat
]

{ #category : 'accessing' }
TokHypothesis >> fx [

	^ fx
]

{ #category : 'accessing' }
TokHypothesis >> gx [

	^ gx
]

{ #category : 'accessing' }
TokHypothesis >> next [

	^ next
]

{ #category : 'accessing' }
TokHypothesis >> node [

	^ node
]

{ #category : 'accessing' }
TokHypothesis >> setNode: aNode next: aHypothesisOrNil fx: aFloat gx: anotherFloat [

	node := aNode.
	next := aHypothesisOrNil.
	fx := aFloat.
	gx := anotherFloat
]
