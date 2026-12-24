"
I know whole words only. Each piece is one token, or the unknown token.

	| model |
	model := TokWordLevel vocabulary: (TokVocabulary fromStrings: #( '?' 'one' 'two' )) unknown: '?'.
	model tokensOf: 'two' ""#('two')""
"
Class {
	#name : 'TokWordLevel',
	#superclass : 'TokModel',
	#instVars : [
		'unknownId'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokWordLevel class >> vocabulary: aVocabulary unknown: aString [

	^ self new setVocabulary: aVocabulary unknown: aString
]

{ #category : 'private' }
TokWordLevel >> setVocabulary: aVocabulary unknown: aString [

	vocabulary := aVocabulary.
	unknownId := vocabulary idOf: aString
]

{ #category : 'tokenizing' }
TokWordLevel >> tokensOf: codes from: start to: stop [

	| bytes list |
	bytes := TokUTF8 bytesOf: codes from: start to: stop.
	list := TokTokenList new: 1.
	list add: ((vocabulary idOfBytes: bytes) ifNil: [ unknownId ifNil: [ self unknownWithoutId ] ]) from: 1 to: stop - start + 1.
	^ list
]
