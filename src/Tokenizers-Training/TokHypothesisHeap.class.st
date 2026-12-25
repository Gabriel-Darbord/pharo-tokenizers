"
I am the queue of the search of the best ways in a TokLattice: a heap of four children per node, whose largest fx comes out first. Two ways with the same fx come out in the order that the QuaternaryHeap of dary_heap 0.3.9 gives them, so that the search finds the same ways as the Python library.

	| heap |
	heap := TokHypothesisHeap new.
	#( 1.0 3.0 2.0 ) do: [ :each | heap push: (TokHypothesis node: nil next: nil fx: each gx: 0.0) ].
	heap pop fx ""3.0""

This is a translation of the push and pop of dary_heap 0.3.9, Copyright 2016-2024 Mikail Bagishov and the Rust Project Developers, under the MIT licence or the Apache License 2.0.
"
Class {
	#name : 'TokHypothesisHeap',
	#superclass : 'Object',
	#instVars : [
		'items'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'accessing' }
TokHypothesisHeap >> at: anIndex [
	"From 0."

	^ items at: anIndex + 1
]

{ #category : 'initialization' }
TokHypothesisHeap >> initialize [

	super initialize.
	items := OrderedCollection new
]

{ #category : 'private' }
TokHypothesisHeap >> is: aHypothesis below: anotherHypothesis [
	"The order of the Python library, which never finds two hypotheses equal."

	^ aHypothesis fx < anotherHypothesis fx
]

{ #category : 'accessing' }
TokHypothesisHeap >> isEmpty [

	^ items isEmpty
]

{ #category : 'accessing' }
TokHypothesisHeap >> keep: anInteger [
	"A new heap with the anInteger largest hypotheses, as the Python library makes it when the queue grows too much."

	| heap |
	heap := self class new.
	anInteger timesRepeat: [ heap push: self pop ].
	^ heap
]

{ #category : 'private' }
TokHypothesisHeap >> largestFrom: anIndex to: end [

	| sibling |
	sibling := anIndex.
	anIndex + 1 to: end - 1 do: [ :other | (self is: (self at: sibling) below: (self at: other)) ifTrue: [ sibling := other ] ].
	^ sibling
]

{ #category : 'private' }
TokHypothesisHeap >> largestOfFourFrom: anIndex [

	| a b |
	a := self largestOfTwoFrom: anIndex.
	b := self largestOfTwoFrom: anIndex + 2.
	^ (self is: (self at: a) below: (self at: b))
		  ifTrue: [ b ]
		  ifFalse: [ a ]
]

{ #category : 'private' }
TokHypothesisHeap >> largestOfTwoFrom: anIndex [

	^ (self is: (self at: anIndex) below: (self at: anIndex + 1))
		  ifTrue: [ anIndex + 1 ]
		  ifFalse: [ anIndex ]
]

{ #category : 'accessing' }
TokHypothesisHeap >> pop [
	"Answer the hypothesis with the largest fx."

	| last root |
	last := items removeLast.
	items ifEmpty: [ ^ last ].
	root := items first.
	items at: 1 put: last.
	self siftDownToBottom.
	^ root
]

{ #category : 'accessing' }
TokHypothesisHeap >> push: aHypothesis [

	items addLast: aHypothesis.
	self siftUpFrom: 0 at: items size - 1
]

{ #category : 'private' }
TokHypothesisHeap >> siftDownToBottom [

	| end place element child |
	end := items size.
	place := 0.
	element := self at: 0.
	child := 1.
	[ child <= (end - 4 max: 0) ] whileTrue: [
			child := self largestOfFourFrom: child.
			items at: place + 1 put: (self at: child).
			place := child.
			child := 4 * place + 1 ].
	child := self largestFrom: child to: end.
	child < end ifTrue: [
			items at: place + 1 put: (self at: child).
			place := child ].
	items at: place + 1 put: element.
	self siftUpFrom: 0 at: place
]

{ #category : 'private' }
TokHypothesisHeap >> siftUpFrom: start at: aPlace [

	| place element |
	place := aPlace.
	element := self at: place.
	[ place > start ] whileTrue: [
			| parent |
			parent := place - 1 // 4.
			(self is: element below: (self at: parent)) ifTrue: [ ^ items at: place + 1 put: element ].
			items at: place + 1 put: (self at: parent).
			place := parent ].
	items at: place + 1 put: element
]

{ #category : 'accessing' }
TokHypothesisHeap >> size [

	^ items size
]
