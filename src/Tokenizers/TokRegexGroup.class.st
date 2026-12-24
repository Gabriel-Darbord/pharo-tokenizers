"
I match what my node matches. I stand for parentheses in an expression, so that a place in them can be repeated, and so that what they hold is not taken for a part of the sequence around them.
"
Class {
	#name : 'TokRegexGroup',
	#superclass : 'TokRegexNode',
	#instVars : [
		'node'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexGroup class >> node: aNode [

	^ self new setNode: aNode
]

{ #category : 'matching' }
TokRegexGroup >> matchAt: anIndex in: aSubject then: aBlock [

	^ node matchAt: anIndex in: aSubject then: aBlock
]

{ #category : 'private' }
TokRegexGroup >> setNode: aNode [

	node := aNode
]
