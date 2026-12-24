"
I match a node and keep the first way in which it matches, even when the rest of the expression then fails.
"
Class {
	#name : 'TokRegexAtomic',
	#superclass : 'TokRegexNode',
	#instVars : [
		'node'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexAtomic class >> node: aNode [

	^ self new setNode: aNode
]

{ #category : 'matching' }
TokRegexAtomic >> matchAt: anIndex in: aSubject then: aBlock [

	^ (node matchAt: anIndex in: aSubject then: [ :next | next ]) ifNotNil: aBlock
]

{ #category : 'private' }
TokRegexAtomic >> setNode: aNode [

	node := aNode
]
