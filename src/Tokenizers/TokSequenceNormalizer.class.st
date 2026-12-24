"
I apply normalizers one after the other.
"
Class {
	#name : 'TokSequenceNormalizer',
	#superclass : 'TokNormalizer',
	#instVars : [
		'steps'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokSequenceNormalizer class >> withAll: aCollection [
	"A sequence inside a sequence counts as its steps."

	^ self new setSteps: (Array streamContents: [ :out |
				   aCollection do: [ :each |
						   each isSequence
							   ifTrue: [ out nextPutAll: each steps ]
							   ifFalse: [ out nextPut: each ] ] ])
]

{ #category : 'testing' }
TokSequenceNormalizer >> isSequence [

	^ true
]

{ #category : 'normalizing' }
TokSequenceNormalizer >> normalize: aText [

	^ steps inject: aText into: [ :text :each | each normalize: text ]
]

{ #category : 'private' }
TokSequenceNormalizer >> setSteps: anArray [

	steps := anArray
]

{ #category : 'accessing' }
TokSequenceNormalizer >> steps [

	^ steps
]
