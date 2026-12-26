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

{ #category : 'writing' }
TokStep >> fileNode [
	"What a tokenizer.json of version 2.0 writes for me, as a dictionary whose key type comes first."

	^ TokFileError signal: ('{1} has no form in a tokenizer.json.' format: { self class name })
]

{ #category : 'testing' }
TokStep >> isSequence [

	^ false
]

{ #category : 'writing' }
TokStep >> nodeOfType: aString [

	^ self nodeOfType: aString with: #(  )
]

{ #category : 'writing' }
TokStep >> nodeOfType: aString with: associations [

	^ OrderedDictionary newFrom: { ('type' -> aString) } , associations
]
