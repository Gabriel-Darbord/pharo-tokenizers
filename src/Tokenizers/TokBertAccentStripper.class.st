"
I am a part of TokBertNormalizer: I leave out the marks that take no room of their own. The text I get is in the form NFD.
"
Class {
	#name : 'TokBertAccentStripper',
	#superclass : 'TokFilterNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'private' }
TokBertAccentStripper >> replacementOf: aCodePoint [

	aCodePoint < 16r300 ifTrue: [ ^ aCodePoint ].
	^ (TokUnicode isBertAccent: aCodePoint) ifFalse: [ aCodePoint ]
]
