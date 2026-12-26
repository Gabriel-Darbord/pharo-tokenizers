"
I leave out the combining marks. A letter that is one character with its accent keeps it: NFD or NFKD comes before me to take them apart.
"
Class {
	#name : 'TokStripAccentsNormalizer',
	#superclass : 'TokFilterNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'writing' }
TokStripAccentsNormalizer >> fileNode [

	^ self nodeOfType: 'StripAccents'
]

{ #category : 'private' }
TokStripAccentsNormalizer >> replacementOf: aCodePoint [

	aCodePoint < 16r300 ifTrue: [ ^ aCodePoint ].
	^ (TokUnicode isMark: aCodePoint) ifFalse: [ aCodePoint ]
]
