"
I count the words of texts, as a trainer needs them. A tokenizer cuts each text: its normalizer and its pre-tokenizer run, as they do before the model, but the added tokens are not looked for. Without a tokenizer, each text is one word.

	| counter |
	counter := TokWordCounter on: (TokTokenizer new preTokenizer: TokPreTokenizer whitespaceSplit; yourself).
	counter addTexts: #( 'the cat' 'the hat' ).
	counter counts. ""an OrderedDictionary('the'->2 'cat'->1 'hat'->1)""

I keep the words in the order in which I first see them, so that a training gives the same result each time. addLinesOf: and addFile: read a text line by line, with the end of each line, as the Python library reads a file: a file larger than the memory can be counted.
"
Class {
	#name : 'TokWordCounter',
	#superclass : 'Object',
	#instVars : [
		'tokenizer',
		'counts',
		'texts',
		'progress'
	],
	#category : 'Tokenizers-Training-Core',
	#package : 'Tokenizers-Training',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokWordCounter class >> on: aTokenizer [
	"aTokenizer cuts the texts. Its model is not used, and it can have none."

	^ self new setTokenizer: aTokenizer
]

{ #category : 'adding' }
TokWordCounter >> addFile: aFileReferenceOrString [
	"Read the lines of a file in UTF-8."

	aFileReferenceOrString asFileReference binaryReadStreamDo: [ :in | self addLinesOfUTF8: in ]
]

{ #category : 'adding' }
TokWordCounter >> addFiles: aCollection [

	aCollection do: [ :each | self addFile: each ]
]

{ #category : 'adding' }
TokWordCounter >> addLinesOf: aStream [
	"Each line of a stream of characters is a text, with its end of line. I read the stream in parts, and never all of it at once."

	| rest |
	rest := ''.
	[ aStream atEnd ] whileFalse: [
			| chunk start end |
			chunk := rest , (aStream next: 65536).
			start := 1.
			[ (end := chunk indexOf: Character lf startingAt: start) > 0 ] whileTrue: [
					self addText: (chunk copyFrom: start to: end).
					start := end + 1 ].
			rest := chunk copyFrom: start to: chunk size ].
	rest ifNotEmpty: [ self addText: rest ]
]

{ #category : 'adding' }
TokWordCounter >> addLinesOfUTF8: aStream [
	"Each line of a stream of bytes in UTF-8 is a text, with its end of line. I read the stream in parts, and never all of it at once. I decode the bytes myself: the decoder of the image leaves out the character U+FEFF, which the Python library keeps."

	| rest |
	rest := ByteArray new.
	[ aStream atEnd ] whileFalse: [
			| chunk start end |
			chunk := rest , (aStream next: 65536).
			start := 1.
			[ (end := chunk indexOf: 10 startingAt: start) > 0 ] whileTrue: [
					self addText: (TokUTF8 stringFrom: chunk from: start to: end).
					start := end + 1 ].
			rest := chunk copyFrom: start to: chunk size ].
	rest ifNotEmpty: [ self addText: (TokUTF8 stringFrom: rest) ]
]

{ #category : 'adding' }
TokWordCounter >> addText: aString [

	texts := texts + 1.
	progress ifNotNil: [ progress step: texts ].
	tokenizer ifNil: [ ^ self addWord: aString count: 1 ].
	tokenizer wordsOf: aString do: [ :word | self addWord: word count: 1 ]
]

{ #category : 'adding' }
TokWordCounter >> addTexts: aCollection [

	aCollection do: [ :each | self addText: each ]
]

{ #category : 'adding' }
TokWordCounter >> addWord: aString count: anInteger [
	"Add a word that is already cut."

	counts at: aString put: (counts at: aString ifAbsent: [ 0 ]) + anInteger
]

{ #category : 'accessing' }
TokWordCounter >> countOf: aString [

	^ counts at: aString ifAbsent: [ 0 ]
]

{ #category : 'accessing' }
TokWordCounter >> counts [
	"Each word and the number of times it was seen, in the order in which I first saw them."

	^ counts
]

{ #category : 'initialization' }
TokWordCounter >> initialize [

	super initialize.
	counts := OrderedDictionary new.
	texts := 0
]

{ #category : 'initialization' }
TokWordCounter >> progress: aTrainingProgress [
	"Show the number of texts, and stop when it is asked."

	progress := aTrainingProgress
]

{ #category : 'initialization' }
TokWordCounter >> setTokenizer: aTokenizer [

	tokenizer := aTokenizer
]

{ #category : 'accessing' }
TokWordCounter >> size [
	"The number of different words."

	^ counts size
]

{ #category : 'accessing' }
TokWordCounter >> texts [
	"The number of texts I read."

	^ texts
]

{ #category : 'accessing' }
TokWordCounter >> tokenizer [

	^ tokenizer
]
