"
I put all tokens together into one, so that the decoder after me sees the whole text.
"
Class {
	#name : 'TokFuseDecoder',
	#superclass : 'TokDecoder',
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'decoding' }
TokFuseDecoder >> decodeTokens: anArray [

	^ { (self join: anArray) }
]

{ #category : 'writing' }
TokFuseDecoder >> fileNode [

	^ self nodeOfType: 'Fuse'
]
