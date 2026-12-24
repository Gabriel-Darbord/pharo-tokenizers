"
I am the first part of TokBertNormalizer: I leave out control characters, and change all white space into spaces.
"
Class {
	#name : 'TokBertCleaner',
	#superclass : 'TokFilterNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'private' }
TokBertCleaner >> replacementOf: aCodePoint [

	(aCodePoint between: 32 and: 126) ifTrue: [ ^ aCodePoint ].
	(TokUnicode isBertControl: aCodePoint) ifTrue: [ ^ nil ].
	^ (TokUnicode isWhitespace: aCodePoint)
		  ifTrue: [ 32 ]
		  ifFalse: [ aCodePoint ]
]
