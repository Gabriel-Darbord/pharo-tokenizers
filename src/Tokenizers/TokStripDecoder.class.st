"
I remove a character from the start and the end of each token, as often as it is there, but not more often than I am told.
"
Class {
	#name : 'TokStripDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'character',
		'start',
		'stop'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokStripDecoder class >> character: aCharacter start: startCount stop: stopCount [

	^ self new setCharacter: aCharacter start: startCount stop: stopCount
]

{ #category : 'decoding' }
TokStripDecoder >> decodeTokens: anArray [

	^ anArray collect: [ :each |
			  | first last |
			  first := 1.
			  [ first <= (start min: each size) and: [ (each at: first) = character ] ] whileTrue: [ first := first + 1 ].
			  last := each size.
			  [ last >= first and: [ last > (each size - stop) and: [ (each at: last) = character ] ] ] whileTrue: [ last := last - 1 ].
			  each copyFrom: first to: last ]
]

{ #category : 'writing' }
TokStripDecoder >> fileNode [

	^ self nodeOfType: 'Strip' with: { 'content' -> character asString. 'start' -> start. 'stop' -> stop }
]

{ #category : 'private' }
TokStripDecoder >> setCharacter: aCharacter start: startCount stop: stopCount [

	character := aCharacter.
	start := startCount.
	stop := stopCount
]
