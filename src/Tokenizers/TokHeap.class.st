"
I am a heap of small integers: removeFirst answers the smallest one. The Heap of the image sends a block or a message for each comparison, and I compare in place.
"
Class {
	#name : 'TokHeap',
	#superclass : 'Object',
	#instVars : [
		'items',
		'size'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokHeap class >> new: anInteger [
	"Room for so many integers before I grow."

	^ self basicNew setCapacity: (anInteger max: 1)
]

{ #category : 'adding' }
TokHeap >> add: anInteger [

	| index |
	size = items size ifTrue: [ items := items , (Array new: size) ].
	size := size + 1.
	index := size.
	[ index > 1 and: [ (items at: index // 2) > anInteger ] ] whileTrue: [
			items at: index put: (items at: index // 2).
			index := index // 2 ].
	^ items at: index put: anInteger
]

{ #category : 'testing' }
TokHeap >> isEmpty [

	^ size = 0
]

{ #category : 'removing' }
TokHeap >> removeFirst [

	| first last index child |
	first := items at: 1.
	last := items at: size.
	size := size - 1.
	index := 1.
	[ (child := index * 2) <= size ] whileTrue: [
			(child < size and: [ (items at: child + 1) < (items at: child) ]) ifTrue: [ child := child + 1 ].
			(items at: child) < last ifFalse: [
					items at: index put: last.
					^ first ].
			items at: index put: (items at: child).
			index := child ].
	items at: index put: last.
	^ first
]

{ #category : 'private' }
TokHeap >> setCapacity: anInteger [

	size := 0.
	items := Array new: anInteger
]
