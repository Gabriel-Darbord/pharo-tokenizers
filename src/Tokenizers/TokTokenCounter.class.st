"
I count tokens and keep nothing else. A tokenizer gives me what it would give a TokTokenCollector.
"
Class {
	#name : 'TokTokenCounter',
	#superclass : 'Object',
	#instVars : [
		'size'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'adding' }
TokTokenCounter >> addToken: anId of: aText from: start to: stop [

	size := size + 1
]

{ #category : 'adding' }
TokTokenCounter >> addTokens: aTokenList of: aText from: anIndex [

	size := size + aTokenList size
]

{ #category : 'initialization' }
TokTokenCounter >> initialize [

	super initialize.
	size := 0
]

{ #category : 'testing' }
TokTokenCounter >> needsPlaces [

	^ false
]

{ #category : 'accessing' }
TokTokenCounter >> size [

	^ size
]

{ #category : 'adding' }
TokTokenCounter >> startWord [
	"The next tokens are of the next piece of the text."

	
]
