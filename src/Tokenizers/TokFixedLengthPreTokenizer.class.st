"
My pieces have a fixed number of characters. The last one has what is left. With a length of 0 I do not cut.
"
Class {
	#name : 'TokFixedLengthPreTokenizer',
	#superclass : 'TokPreTokenizer',
	#instVars : [
		'length'
	],
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'instance creation' }
TokFixedLengthPreTokenizer class >> length: anInteger [

	^ self new setLength: anInteger
]

{ #category : 'writing' }
TokFixedLengthPreTokenizer >> fileNode [

	^ self nodeOfType: 'FixedLength' with: { 'length' -> length }
]

{ #category : 'private' }
TokFixedLengthPreTokenizer >> setLength: anInteger [

	length := anInteger
]

{ #category : 'splitting' }
TokFixedLengthPreTokenizer >> split: aText from: start to: stop do: aBlock [

	start > stop ifTrue: [ ^ self ].
	length = 0 ifTrue: [ ^ aBlock value: start value: stop ].
	start to: stop by: length do: [ :first | aBlock value: first value: (first + length - 1 min: stop) ]
]
