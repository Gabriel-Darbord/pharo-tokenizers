"
I am the decoder of models that read speech and say one token for each moment. The same token again is the same sound, a token of padding is silence, and a delimiter is the space between two words.
"
Class {
	#name : 'TokCTCDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'padding',
		'delimiter',
		'cleans'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokCTCDecoder class >> padding: aString delimiter: anotherString cleanup: aBoolean [

	^ self new setPadding: aString delimiter: anotherString cleanup: aBoolean
]

{ #category : 'decoding' }
TokCTCDecoder >> decodeTokens: anArray [

	| previous |
	^ Array streamContents: [ :out |
			  anArray do: [ :each |
					  each = previous ifFalse: [
							  | token |
							  token := self replace: padding in: each with: ''.
							  cleans ifTrue: [ token := self replace: delimiter in: (TokWordPieceDecoder cleanup: token) with: ' ' ].
							  token ifNotEmpty: [ out nextPut: token ] ].
					  previous := each ] ]
]

{ #category : 'writing' }
TokCTCDecoder >> fileNode [

	^ self nodeOfType: 'CTC' with: { 'pad_token' -> padding. 'word_delimiter_token' -> delimiter. 'cleanup' -> cleans }
]

{ #category : 'private' }
TokCTCDecoder >> setPadding: aString delimiter: anotherString cleanup: aBoolean [

	padding := aString.
	delimiter := anotherString.
	cleans := aBoolean
]
