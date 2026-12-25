"
I write each space as a visible character, most often U+2581, a low line that SentencePiece uses for the start of a word. My scheme says whether a text that does not start with a space gets one: #always, #never, or #first, for the start of the whole text only.

When I match any white space, each run of it is one space, and what ends the text is lost.
"
Class {
	#name : 'TokMetaspace',
	#superclass : 'TokPieceNormalizer',
	#instVars : [
		'replacement',
		'scheme',
		'matchesAnyWhitespace'
	],
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'instance creation' }
TokMetaspace class >> replacement: aCharacter scheme: aSymbol matchingAnyWhitespace: aBoolean [

	(#( always never first ) includes: aSymbol) ifFalse: [
		TokFileError signal: 'Metaspace: unknown prepend scheme ' , aSymbol asString ].
	^ self new setReplacement: aCharacter asInteger scheme: aSymbol asSymbol matchingAnyWhitespace: aBoolean
]

{ #category : 'writing' }
TokMetaspace >> fileNode [

	^ self nodeOfType: 'Metaspace' with: { 'replacement' -> (Character value: replacement) asString. 'prepend' -> scheme asString. 'whitespace_match' -> (matchesAnyWhitespace ifTrue: [ 'any_unicode' ] ifFalse: [ 'only_space' ]) }
]

{ #category : 'normalizing' }
TokMetaspace >> normalize: aText opening: aBoolean [

	| prepends |
	aText isEmpty ifTrue: [ ^ aText ].
	prepends := scheme == #always or: [ scheme == #first and: [ aBoolean ] ].
	^ matchesAnyWhitespace
		  ifTrue: [ self normalizeWordsOf: aText prepending: prepends ]
		  ifFalse: [ self normalizeSpacesOf: aText prepending: prepends ]
]

{ #category : 'private' }
TokMetaspace >> normalizeSpacesOf: aText prepending: aBoolean [

	| builder first |
	builder := TokTextBuilder on: aText.
	first := aText at: 1.
	(aBoolean and: [ first ~= 32 and: [ first ~= replacement ] ])
		ifTrue: [
				builder add: replacement change: 0.
				builder add: first change: 1 ]
		ifFalse: [
				builder
					add: (first = 32
							 ifTrue: [ replacement ]
							 ifFalse: [ first ])
					change: 0 ].
	2 to: aText size do: [ :i |
			| code |
			code := aText at: i.
			builder
				add: (code = 32
						 ifTrue: [ replacement ]
						 ifFalse: [ code ])
				change: 0 ].
	^ builder text
]

{ #category : 'private' }
TokMetaspace >> normalizeWordsOf: aText prepending: aBoolean [
	"The mark in front of a word takes the place of the word's first character: the white space is no part of the token."

	| builder count |
	builder := TokTextBuilder on: aText.
	count := 0.
	TokPreTokenizer whitespaceSplit
		split: aText
		from: 1
		to: aText size
		do: [ :start :stop |
				builder skipTo: start.
				((count > 0 or: [ aBoolean ]) and: [ (aText at: start) ~= replacement ])
					ifTrue: [
							builder add: replacement change: 0.
							builder add: (aText at: start) change: 1 ]
					ifFalse: [ builder keep ].
				builder keepTo: stop.
				count := count + 1 ].
	^ builder text
]

{ #category : 'accessing' }
TokMetaspace >> replacement [
	"A code point."

	^ replacement
]

{ #category : 'private' }
TokMetaspace >> setReplacement: aCodePoint scheme: aSymbol matchingAnyWhitespace: aBoolean [

	replacement := aCodePoint.
	scheme := aSymbol.
	matchesAnyWhitespace := aBoolean
]
