"
I look at each character on its own, to keep it, to change it or to leave it out.
"
Class {
	#name : 'TokFilterNormalizer',
	#superclass : 'TokNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'testing' }
TokFilterNormalizer class >> isAbstract [

	^ self == TokFilterNormalizer
]

{ #category : 'private' }
TokFilterNormalizer >> change: aText from: first [

	| builder codes |
	codes := aText codes.
	builder := TokTextBuilder on: aText.
	builder keepTo: first - 1.
	first to: codes size do: [ :i |
	(self replacementOf: (codes at: i)) ifNil: [ builder skip: 1 ] ifNotNil: [ :code | builder add: code change: 0 ] ].
	^ builder text
]

{ #category : 'normalizing' }
TokFilterNormalizer >> normalize: aText [

	| codes |
	codes := aText codes.
	1 to: codes size do: [ :i | (self replacementOf: (codes at: i)) = (codes at: i) ifFalse: [ ^ self change: aText from: i ] ].
	^ aText
]

{ #category : 'private' }
TokFilterNormalizer >> replacementOf: aCodePoint [
	"Answer nil to leave the character out."

	self subclassResponsibility
]
