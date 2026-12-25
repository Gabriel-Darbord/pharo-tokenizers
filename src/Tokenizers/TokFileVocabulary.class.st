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
TokFileVocabulary class >> entries: associations [
	"An object from each token to its number, for a file to write. The associations go from a string to its number. They are sorted by number, and then by string: strings compare by their code points, which is the order of their bytes in UTF-8."

	| sorted table |
	sorted := associations sorted: [ :a :b | a value < b value or: [ a value = b value and: [ a key <= b key ] ] ].
	table := TokStringTable new.
	sorted do: [ :each | table addString: each key ].
	^ self strings: table ids: (sorted collect: [ :each | each value ] as: Array)
]

{ #category : 'instance creation' }
TokFileVocabulary class >> readFrom: aJSONReader [

	^ self new readFrom: aJSONReader
]

{ #category : 'instance creation' }
TokFileVocabulary class >> strings: aStringTable ids: aCollection [
	"An object from each token to its number, for a file to write."

	^ self new setStrings: aStringTable numbers: aCollection isList: false
]

{ #category : 'instance creation' }
TokFileVocabulary class >> strings: aStringTable scores: aCollection [
	"A list of pairs of a token and its score, for a file to write."

	^ self new setStrings: aStringTable numbers: aCollection isList: true
]

{ #category : 'converting' }
TokFileVocabulary >> asVocabulary [

	^ TokVocabulary table: strings ids: numbers
]

{ #category : 'writing' }
TokFileVocabulary >> copyWithEntries: associations [
	"Add these associations from a string to its number. A list has no place for a number."

	isList ifTrue: [ TokFileError signal: 'A vocabulary that is a list cannot give a token another number than its place.' ].
	^ self class entries: ((1 to: strings size) collect: [ :i | (strings stringAt: i) -> (numbers at: i) ]) , associations asArray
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

{ #category : 'initialization' }
TokFileVocabulary >> setStrings: aStringTable numbers: aCollection isList: aBoolean [

	strings := aStringTable.
	numbers := aCollection.
	isList := aBoolean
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

{ #category : 'writing' }
TokFileVocabulary >> writeJSONOn: aWriter [

	isList ifTrue: [
			aWriter beginArray.
			1 to: strings size do: [ :i |
					aWriter
						beginArray;
						writeString: (strings stringAt: i);
						writeNumber: (numbers at: i);
						endArray ].
			^ aWriter endArray ].
	aWriter beginObject.
	1 to: strings size do: [ :i | aWriter key: (strings stringAt: i) value: (numbers at: i) ].
	aWriter endObject
]
