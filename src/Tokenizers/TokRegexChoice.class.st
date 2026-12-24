"
I try my nodes in their order, and the first one with which the whole expression matches wins.
"
Class {
	#name : 'TokRegexChoice',
	#superclass : 'TokRegexNode',
	#instVars : [
		'nodes'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexChoice class >> withAll: aCollection [

	^ aCollection size = 1
		  ifTrue: [ aCollection first ]
		  ifFalse: [ self new setNodes: aCollection asArray ]
]

{ #category : 'matching' }
TokRegexChoice >> matchAt: anIndex in: aSubject then: aBlock [

	nodes do: [ :each | (each matchAt: anIndex in: aSubject then: aBlock) ifNotNil: [ :end | ^ end ] ].
	^ nil
]

{ #category : 'private' }
TokRegexChoice >> setNodes: anArray [

	nodes := anArray
]
