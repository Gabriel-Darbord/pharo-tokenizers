"
I replace what a pattern matches in each token, as TokReplaceNormalizer does in a text.
"
Class {
	#name : 'TokReplaceDecoder',
	#superclass : 'TokDecoder',
	#instVars : [
		'normalizer'
	],
	#category : 'Tokenizers-Decoders',
	#package : 'Tokenizers',
	#tag : 'Decoders'
}

{ #category : 'instance creation' }
TokReplaceDecoder class >> pattern: aPattern content: aString [

	^ self new setNormalizer: (TokReplaceNormalizer pattern: aPattern content: aString)
]

{ #category : 'decoding' }
TokReplaceDecoder >> decodeTokens: anArray [

	^ anArray collect: [ :each | normalizer normalizeString: each ]
]

{ #category : 'writing' }
TokReplaceDecoder >> fileNode [

	^ normalizer fileNode
]

{ #category : 'private' }
TokReplaceDecoder >> setNormalizer: aNormalizer [

	normalizer := aNormalizer
]
