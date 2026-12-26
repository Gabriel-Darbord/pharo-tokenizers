"
I give the pieces that one pre-tokenizer makes to the next one, which cuts them again.
"
Class {
	#name : 'TokSequencePreTokenizer',
	#superclass : 'TokPreTokenizer',
	#instVars : [
		'steps'
	],
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'instance creation' }
TokSequencePreTokenizer class >> withAll: aCollection [

	^ self new setSteps: aCollection asArray
]

{ #category : 'writing' }
TokSequencePreTokenizer >> fileNode [

	^ spelling ifNil: [
		  self nodeOfType: 'Sequence' with: { ('pretokenizers' -> (steps collect: [ :each | each fileNode ] as: Array)) } ]
]

{ #category : 'testing' }
TokSequencePreTokenizer >> isSequence [

	^ true
]

{ #category : 'private' }
TokSequencePreTokenizer >> setSteps: anArray [

	steps := anArray
]

{ #category : 'splitting' }
TokSequencePreTokenizer >> split: aText from: start to: stop do: aBlock [

	self
		split: aText
		from: start
		to: stop
		step: 1
		do: aBlock
]

{ #category : 'private' }
TokSequencePreTokenizer >> split: aText from: start to: stop step: anIndex do: aBlock [

	anIndex > steps size ifTrue: [ ^ start <= stop ifTrue: [ aBlock value: start value: stop ] ].
	anIndex = steps size ifTrue: [
			^ (steps at: anIndex)
				  split: aText
				  from: start
				  to: stop
				  do: aBlock ].
	(steps at: anIndex)
		split: aText
		from: start
		to: stop
		do: [ :first :last |
				self
					split: aText
					from: first
					to: last
					step: anIndex + 1
					do: aBlock ]
]

{ #category : 'accessing' }
TokSequencePreTokenizer >> steps [

	^ steps
]
