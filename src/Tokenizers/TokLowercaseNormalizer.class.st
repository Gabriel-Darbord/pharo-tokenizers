"
I put each character in lower case, without a look at its neighbours: a final sigma gets no form of its own.

	TokLowercaseNormalizer new normalizeString: 'ÉTÉ' ""'été'""
"
Class {
	#name : 'TokLowercaseNormalizer',
	#superclass : 'TokNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'private' }
TokLowercaseNormalizer >> change: aText from: first with: lowercase [

	| builder codes |
	codes := aText codes.
	builder := TokTextBuilder on: aText.
	builder keepTo: first - 1.
	first to: codes size do: [ :i |
			(lowercase at: (codes at: i)) ifNil: [ builder keep ] ifNotNil: [ :small |
					builder add: small first change: 0.
					2 to: small size do: [ :each | builder add: (small at: each) change: 1 ] ] ].
	^ builder text
]

{ #category : 'writing' }
TokLowercaseNormalizer >> fileNode [

	^ self nodeOfType: 'Lowercase'
]

{ #category : 'normalizing' }
TokLowercaseNormalizer >> normalize: aText [

	| codes lowercase first |
	codes := aText codes.
	lowercase := TokUnicode lowercase.
	first := (1 to: codes size) detect: [ :i | (lowercase at: (codes at: i)) isNotNil ] ifNone: [ ^ aText ].
	^ self change: aText from: first with: lowercase
]
