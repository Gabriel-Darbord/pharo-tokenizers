"
I change a text before it is cut into pieces. My subclasses are the types of normalizers that a tokenizer.json names.

	(TokLowercaseNormalizer new normalize: (TokText on: 'Pharo')) asString ""'pharo'""
"
Class {
	#name : 'TokNormalizer',
	#superclass : 'TokStep',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'testing' }
TokNormalizer class >> isAbstract [

	^ self == TokNormalizer
]

{ #category : 'normalizing' }
TokNormalizer >> normalize: aText [
	"Answer the changed text, or aText itself when there is nothing to change."

	self subclassResponsibility
]

{ #category : 'normalizing' }
TokNormalizer >> normalizeString: aString [

	^ (self normalize: (TokText on: aString tracked: false)) asString
]
