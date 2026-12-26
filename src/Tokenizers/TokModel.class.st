"
I turn a piece of text into tokens, with a vocabulary. My subclasses are the four models that a tokenizer.json can hold, and the one of a .tiktoken file.

A subclass says which tokens a piece has in tokensOf:from:to:. I keep the answers in a TokPieceCache.
"
Class {
	#name : 'TokModel',
	#superclass : 'TokStep',
	#instVars : [
		'vocabulary',
		'cache'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'testing' }
TokModel class >> isAbstract [

	^ self == TokModel
]

{ #category : 'accessing' }
TokModel >> bytesOf: anId [
	"The bytes of the text that a token stands for, or nil."

	^ vocabulary bytesOf: anId
]

{ #category : 'private' }
TokModel >> cachedTokensOf: codes from: start to: stop [

	| slot list |
	stop - start >= TokPieceCache longestPiece ifTrue: [ ^ self tokensOf: codes from: start to: stop ].
	slot := cache slotOf: codes from: start to: stop.
	list := cache
		        at: slot
		        ifHolds: codes
		        from: start
		        to: stop.
	list ifNotNil: [ ^ list ].
	list := self tokensOf: codes from: start to: stop.
	list rememberPiece: codes from: start to: stop.
	^ cache at: slot put: list
]

{ #category : 'initialization' }
TokModel >> emptyCache [

	cache := TokPieceCache new
]

{ #category : 'writing' }
TokModel >> entriesSpelledBy: aBlock [
	"An association from the bytes of each token to its number. aBlock spells the bytes as a string."

	^ Array streamContents: [ :out |
		  vocabulary bytesAndIdsDo: [ :bytes :start :stop :id | out nextPut: (aBlock value: (bytes copyFrom: start to: stop)) -> id ] ]
]

{ #category : 'writing' }
TokModel >> fileVocabulary [
	"My tokens as the object vocab of a file: sorted by number, and then by their bytes when two have the same number."

	^ self fileVocabularyOf: (self entriesSpelledBy: [ :bytes | TokUTF8 stringFrom: bytes ])
]

{ #category : 'writing' }
TokModel >> fileVocabularyOf: associations [
	"Associations from a string to its number."

	^ TokFileVocabulary entries: associations
]

{ #category : 'accessing' }
TokModel >> highestId [

	^ vocabulary highestId
]

{ #category : 'accessing' }
TokModel >> idOf: aString [
	"The number of a token, written as in the vocabulary, or nil."

	^ vocabulary idOf: aString
]

{ #category : 'accessing' }
TokModel >> idOfWritten: aString [
	"The number of a token, spelled as in the file, or nil."

	^ self idOf: aString
]

{ #category : 'initialization' }
TokModel >> initialize [

	super initialize.
	self emptyCache
]

{ #category : 'testing' }
TokModel >> isByteLevel [
	"True when my tokens are made of bytes, not of characters. The decoder is then not used: the bytes of the tokens are the text."

	^ false
]

{ #category : 'accessing' }
TokModel >> size [
	"The number of tokens in the vocabulary."

	^ vocabulary size
]

{ #category : 'accessing' }
TokModel >> tokenOf: anId [
	"A token as the vocabulary writes it, or nil."

	^ vocabulary tokenOf: anId
]

{ #category : 'tokenizing' }
TokModel >> tokenize: aText from: start to: stop into: aSink [
	"Give a sink the tokens of a piece of aText."

	aSink addTokens: (self cachedTokensOf: aText codes from: start to: stop) of: aText from: start
]

{ #category : 'tokenizing' }
TokModel >> tokensOf: aString [
	"The tokens of one piece, as the vocabulary writes them."

	| codes list |
	codes := (TokText on: aString) codes.
	list := self tokensOf: codes from: 1 to: codes size.
	^ (1 to: list size) collect: [ :i | self tokenOf: (list ids at: i) ]
]

{ #category : 'tokenizing' }
TokModel >> tokensOf: codes from: start to: stop [
	"Answer a TokTokenList."

	self subclassResponsibility
]

{ #category : 'private' }
TokModel >> unknownWithoutId [

	^ TokError signal: 'The text has a piece that the vocabulary does not know, and the model has no token for what is unknown.'
]

{ #category : 'accessing' }
TokModel >> vocabulary [

	^ vocabulary
]
