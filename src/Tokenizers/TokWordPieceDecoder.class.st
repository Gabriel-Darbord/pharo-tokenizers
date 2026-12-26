"
I put a space before each token but the first one and the ones that go on with a word, which start with a prefix. When I clean up, I remove the space again before the signs and the short forms of English.
"
Class {
	#name : 'TokWordPieceDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'prefix',
		'cleans'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'cleaning' }
TokWordPieceDecoder class >> cleanup: aString [

	| result |
	(aString includesAnyOf: '.?!,''nd') ifFalse: [ ^ aString ].
	result := aString.
	{
		(' .' -> '.').
		(' ?' -> '?').
		(' !' -> '!').
		(' ,' -> ',').
		(' '' ' -> '''').
		(' n''t' -> 'n''t').
		(' ''m' -> '''m').
		(' do not' -> ' don''t').
		(' ''s' -> '''s').
		(' ''ve' -> '''ve').
		(' ''re' -> '''re') } do: [ :each |
		(result includesSubstring: each key) ifTrue: [ result := result copyReplaceAll: each key with: each value ] ].
	^ result
]

{ #category : 'instance creation' }
TokWordPieceDecoder class >> prefix: aString cleanup: aBoolean [

	^ self new setPrefix: aString cleanup: aBoolean
]

{ #category : 'decoding' }
TokWordPieceDecoder >> decodeTokens: anArray [

	^ anArray withIndexCollect: [ :each :index |
			  | token |
			  token := index = 1
				           ifTrue: [ each ]
				           ifFalse: [
						           (each beginsWith: prefix)
							           ifTrue: [ each allButFirst: prefix size ]
							           ifFalse: [ ' ' , each ] ].
			  cleans
				  ifTrue: [ self class cleanup: token ]
				  ifFalse: [ token ] ]
]

{ #category : 'writing' }
TokWordPieceDecoder >> fileNode [

	^ self nodeOfType: 'WordPiece' with: { 'prefix' -> prefix. 'cleanup' -> cleans }
]

{ #category : 'private' }
TokWordPieceDecoder >> setPrefix: aString cleanup: aBoolean [

	prefix := aString.
	cleans := aBoolean
]
