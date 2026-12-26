"
I put a space in front of a text that does not start with one, so that its first word is a word like the others.
"
Class {
	#name : 'TokPrefixSpace',
	#superclass : 'TokPieceNormalizer',
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'writing' }
TokPrefixSpace >> fileNode [

	^ self nodeOfType: 'PrefixSpace'
]

{ #category : 'normalizing' }
TokPrefixSpace >> normalize: aText opening: aBoolean [

	(aText isEmpty or: [ (aText at: 1) = 32 ]) ifTrue: [ ^ aText ].
	^ (TokPrependNormalizer prefix: ' ') normalize: aText
]
