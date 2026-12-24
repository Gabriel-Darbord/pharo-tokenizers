"
I make text of tokens again. I change the list of the tokens, and the text is what is left, put together. My subclasses are the types of decoders that a tokenizer.json names.

	(TokWordPieceDecoder prefix: '##' cleanup: true) decode: #( 'token' '##izers' '!' ) ""'tokenizers!'""

A model of bytes needs no decoder: the bytes of its tokens are the text.
"
Class {
	#name : 'TokDecoder',
	#superclass : 'TokStep',
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'testing' }
TokDecoder class >> isAbstract [

	^ self == TokDecoder
]

{ #category : 'decoding' }
TokDecoder >> decode: anArray [
	"Answer the text of an array of tokens."

	^ self join: (self decodeTokens: anArray)
]

{ #category : 'decoding' }
TokDecoder >> decodeTokens: anArray [
	"Answer the changed array."

	self subclassResponsibility
]

{ #category : 'private' }
TokDecoder >> join: anArray [

	^ String streamContents: [ :out | anArray do: [ :each | out nextPutAll: each ] ]
]

{ #category : 'private' }
TokDecoder >> replace: aString in: aToken with: anotherString [

	^ aString ifEmpty: [ aToken ] ifNotEmpty: [ aToken copyReplaceAll: aString with: anotherString ]
]
