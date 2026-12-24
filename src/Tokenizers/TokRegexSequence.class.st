"
I match my nodes one after the other. Without nodes I match the empty string.
"
Class {
	#name : 'TokRegexSequence',
	#superclass : 'TokRegexNode',
	#instVars : [
		'nodes'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexSequence class >> withAll: aCollection [

	^ aCollection size = 1
		  ifTrue: [ aCollection first ]
		  ifFalse: [ self new setNodes: aCollection asArray ]
]

{ #category : 'matching' }
TokRegexSequence >> matchAt: anIndex in: aSubject then: aBlock [

	^ self
		  matchNode: 1
		  at: anIndex
		  in: aSubject
		  then: aBlock
]

{ #category : 'private' }
TokRegexSequence >> matchNode: position at: anIndex in: aSubject then: aBlock [

	position > nodes size ifTrue: [ ^ aBlock value: anIndex ].
	^ (nodes at: position) matchAt: anIndex in: aSubject then: [ :next |
			  self
				  matchNode: position + 1
				  at: next
				  in: aSubject
				  then: aBlock ]
]

{ #category : 'private' }
TokRegexSequence >> setNodes: anArray [

	nodes := anArray
]
