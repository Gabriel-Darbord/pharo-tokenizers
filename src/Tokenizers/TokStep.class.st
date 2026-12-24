"
I am one step of a tokenizer, read from its file. I never change once I am made, so that several processes can use one tokenizer.
"
Class {
	#name : 'TokStep',
	#superclass : 'Object',
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'testing' }
TokStep class >> isAbstract [

	^ self == TokStep
]

{ #category : 'testing' }
TokStep >> isSequence [

	^ false
]
