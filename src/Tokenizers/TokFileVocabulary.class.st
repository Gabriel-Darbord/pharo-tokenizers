"
I am the vocabulary of a model, as a tokenizer.json holds it: strings, each with a number. In an object the number is the one of the token. In a list, which a Unigram model has, it is the score, and the number of the token is its place.
"
Class {
	#name : 'TokFileVocabulary',
	#superclass : 'Object',
	#instVars : [
		'strings',
		'numbers',
		'isList'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokFileVocabulary class >> readFrom: aJSONReader [

	^ self new readFrom: aJSONReader
]

{ #category : 'converting' }
TokFileVocabulary >> asVocabulary [

	^ TokVocabulary table: strings ids: numbers
]

{ #category : 'testing' }
TokFileVocabulary >> isList [

	^ isList
]

{ #category : 'accessing' }
TokFileVocabulary >> numbers [

	^ numbers
]

{ #category : 'private' }
TokFileVocabulary >> readFrom: aJSONReader [

	strings := TokStringTable new.
	isList := aJSONReader isAtArray.
	isList
		ifTrue: [ self readListFrom: aJSONReader ]
		ifFalse: [ self readObjectFrom: aJSONReader ]
]

{ #category : 'private' }
TokFileVocabulary >> readListFrom: aJSONReader [

	numbers := Array streamContents: [ :out |
			           aJSONReader elementsDo: [
					           | place |
					           place := 0.
					           aJSONReader elementsDo: [
							           place := place + 1.
							           place = 1 ifTrue: [
								           aJSONReader readStringDo: [ :source :start :stop | strings addBytes: source from: start to: stop ] ].
							           place = 2 ifTrue: [ out nextPut: (self scoreFrom: aJSONReader) ].
							           place > 2 ifTrue: [ self signalPair ] ].
					           place = 2 ifFalse: [ self signalPair ] ] ]
]

{ #category : 'private' }
TokFileVocabulary >> readObjectFrom: aJSONReader [

	| size |
	numbers := WordArray new: 1024.
	size := 0.
	aJSONReader membersDo: [ :source :start :stop |
			| id |
			strings addBytes: source from: start to: stop.
			id := aJSONReader readValue.
			(id isInteger and: [ id between: 0 and: 16rFFFFFFFF ]) ifFalse: [
					TokFileError signal: ('The token {1} of the vocabulary has no usable number: {2}.' format: {
								 (strings stringAt: strings size) printString.
								 id printString }) ].
			size = numbers size ifTrue: [ numbers := numbers , (WordArray new: size) ].
			numbers at: (size := size + 1) put: id ].
	numbers := numbers copyFrom: 1 to: size
]

{ #category : 'private' }
TokFileVocabulary >> scoreFrom: aJSONReader [

	| score |
	score := aJSONReader readValue.
	^ score isNumber
		  ifTrue: [ score asFloat ]
		  ifFalse: [ self signalPair ]
]

{ #category : 'private' }
TokFileVocabulary >> signalPair [

	TokFileError signal: 'The vocabulary of a Unigram model must be a list of pairs of a token and a score.'
]

{ #category : 'accessing' }
TokFileVocabulary >> strings [
	"A TokStringTable."

	^ strings
]
