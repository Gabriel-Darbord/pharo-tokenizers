"
I am the decoder of a BPE model that marks the end of a word with a suffix. The suffix becomes a space, but for the last token.
"
Class {
	#name : 'TokBPEDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'suffix'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokBPEDecoder class >> suffix: aString [

	^ self new setSuffix: aString
]

{ #category : 'decoding' }
TokBPEDecoder >> decodeTokens: anArray [

	^ anArray withIndexCollect: [ :each :index |
			  self replace: suffix in: each with: (index = anArray size
					   ifTrue: [ '' ]
					   ifFalse: [ ' ' ]) ]
]

{ #category : 'writing' }
TokBPEDecoder >> fileNode [

	^ self nodeOfType: 'BPEDecoder' with: { 'suffix' -> suffix }
]

{ #category : 'private' }
TokBPEDecoder >> setSuffix: aString [

	suffix := aString
]
