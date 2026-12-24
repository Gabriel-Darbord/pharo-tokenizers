"
I match the empty string where a node matches ahead or behind, or where it does not when I am negative.
"
Class {
	#name : 'TokRegexLook',
	#superclass : 'TokRegexNode',
	#instVars : [
		'node',
		'isAhead',
		'isNegative'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexLook class >> node: aNode ahead: aBoolean negative: anotherBoolean [

	^ self new setNode: aNode ahead: aBoolean negative: anotherBoolean
]

{ #category : 'testing' }
TokRegexLook >> endsWithLookAhead [

	^ isAhead and: [ isNegative not ]
]

{ #category : 'testing' }
TokRegexLook >> isLook [

	^ true
]

{ #category : 'testing' }
TokRegexLook >> isPlace [

	^ true
]

{ #category : 'matching' }
TokRegexLook >> matchAt: anIndex in: aSubject then: aBlock [

	^ (self seesAt: anIndex in: aSubject) = isNegative ifFalse: [ aBlock value: anIndex ]
]

{ #category : 'private' }
TokRegexLook >> seesAt: anIndex in: aSubject [

	isAhead ifTrue: [ ^ (node matchAt: anIndex in: aSubject then: [ :next | next ]) isNotNil ].
	anIndex to: aSubject first by: -1 do: [ :start |
	(node matchAt: start in: aSubject then: [ :next | next = anIndex ifTrue: [ next ] ]) ifNotNil: [ ^ true ] ].
	^ false
]

{ #category : 'private' }
TokRegexLook >> setNode: aNode ahead: aBoolean negative: anotherBoolean [

	node := aNode.
	isAhead := aBoolean.
	isNegative := anotherBoolean
]
