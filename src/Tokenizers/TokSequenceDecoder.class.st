"
I give the tokens to several decoders, one after the other.
"
Class {
	#name : 'TokSequenceDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'steps'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokSequenceDecoder class >> withAll: aCollection [

	^ self new setSteps: aCollection asArray
]

{ #category : 'decoding' }
TokSequenceDecoder >> decodeTokens: anArray [

	^ steps inject: anArray into: [ :tokens :each | each decodeTokens: tokens ]
]

{ #category : 'writing' }
TokSequenceDecoder >> fileNode [

	^ self nodeOfType: 'Sequence' with: { 'decoders' -> (steps collect: [ :each | each fileNode ] as: Array) }
]

{ #category : 'testing' }
TokSequenceDecoder >> isSequence [

	^ true
]

{ #category : 'private' }
TokSequenceDecoder >> setSteps: anArray [

	steps := anArray
]

{ #category : 'accessing' }
TokSequenceDecoder >> steps [

	^ steps
]
