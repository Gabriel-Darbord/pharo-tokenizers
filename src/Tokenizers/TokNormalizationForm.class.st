"
I put a text in one of the four normalization forms of Unicode 17: NFC, NFD, NFKC and NFKD.

	TokNormalizationForm nfkc normalizeString: 'ﬁ' ""'fi'""

The steps are those of UAX #15: take the characters apart, put the marks in order, and for the two composed forms put the characters together again.
"
Class {
	#name : 'TokNormalizationForm',
	#superclass : 'TokNormalizer',
	#instVars : [
		'compatible',
		'composed'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokNormalizationForm class >> nfc [

	^ self new setCompatible: false composed: true
]

{ #category : 'instance creation' }
TokNormalizationForm class >> nfd [

	^ self new setCompatible: false composed: false
]

{ #category : 'instance creation' }
TokNormalizationForm class >> nfkc [

	^ self new setCompatible: true composed: true
]

{ #category : 'instance creation' }
TokNormalizationForm class >> nfkd [

	^ self new setCompatible: true composed: false
]

{ #category : 'private' }
TokNormalizationForm >> decompose: aCodePoint into: work [

	| parts |
	aCodePoint < 16rA0 ifTrue: [ ^ work add: aCodePoint class: 0 change: 0 ].
	(aCodePoint between: 16rAC00 and: 16rD7A3) ifTrue: [ ^ self decomposeHangul: aCodePoint into: work ].
	parts := compatible ifTrue: [ TokUnicode compatibilityDecompositions at: aCodePoint ].
	parts ifNil: [ parts := TokUnicode canonicalDecompositions at: aCodePoint ].
	parts ifNil: [ ^ work add: aCodePoint class: (TokUnicode combiningClasses at: aCodePoint) change: 0 ].
	parts doWithIndex: [ :each :index |
			work add: each class: (TokUnicode combiningClasses at: each) change: (index = 1
					 ifTrue: [ 0 ]
					 ifFalse: [ 1 ]) ]
]

{ #category : 'private' }
TokNormalizationForm >> decomposeHangul: aCodePoint into: work [

	| index |
	index := aCodePoint - 16rAC00.
	work add: 16r1100 + (index // 588) class: 0 change: 0.
	work add: 16r1161 + (index \\ 588 // 28) class: 0 change: 1.
	index \\ 28 = 0 ifFalse: [ work add: 16r11A7 + (index \\ 28) class: 0 change: 1 ]
]

{ #category : 'writing' }
TokNormalizationForm >> fileNode [

	^ self nodeOfType: (compatible ifTrue: [ 'NFK' ] ifFalse: [ 'NF' ]) , (composed ifTrue: [ 'C' ] ifFalse: [ 'D' ])
]

{ #category : 'normalizing' }
TokNormalizationForm >> normalize: aText [

	| codes limit work builder |
	codes := aText codes.
	limit := compatible
		         ifTrue: [ 16rA0 ]
		         ifFalse: [
				         composed
					         ifTrue: [ 16r300 ]
					         ifFalse: [ 16rC0 ] ].
	(codes allSatisfy: [ :each | each < limit ]) ifTrue: [ ^ aText ].
	work := TokNormalizationWork new.
	1 to: codes size do: [ :i | self decompose: (codes at: i) into: work ].
	work sortMarks.
	composed ifTrue: [ work compose ].
	builder := TokTextBuilder on: aText.
	work writeOn: builder.
	^ builder text
]

{ #category : 'private' }
TokNormalizationForm >> setCompatible: aBoolean composed: anotherBoolean [

	compatible := aBoolean.
	composed := anotherBoolean
]
