"
I clean a text as Google's translation models do: I leave out control characters, and change other invisible characters into spaces.
"
Class {
	#name : 'TokNmtNormalizer',
	#superclass : 'TokFilterNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'writing' }
TokNmtNormalizer >> fileNode [

	^ self nodeOfType: 'Nmt'
]

{ #category : 'private' }
TokNmtNormalizer >> replacementOf: aCodePoint [

	aCodePoint > 16r9F ifTrue: [
			^ (aCodePoint = 16r1680 or: [
					   (aCodePoint between: 16r200B and: 16r200F) or: [
							   aCodePoint = 16r2028 or: [
								   aCodePoint = 16r2029 or: [ aCodePoint = 16r2581 or: [ aCodePoint = 16rFEFF or: [ aCodePoint = 16rFFFD ] ] ] ] ] ])
				  ifTrue: [ 32 ]
				  ifFalse: [ aCodePoint ] ].
	(aCodePoint between: 32 and: 16r7E) ifTrue: [ ^ aCodePoint ].
	(aCodePoint = 0 or: [ aCodePoint > 16r7F and: [ aCodePoint ~= 16r8F and: [ aCodePoint ~= 16r9F ] ] ]) ifTrue: [ ^ aCodePoint ].
	(aCodePoint = 9 or: [ aCodePoint = 10 or: [ aCodePoint = 12 or: [ aCodePoint = 13 ] ] ]) ifTrue: [ ^ 32 ].
	^ nil
]
