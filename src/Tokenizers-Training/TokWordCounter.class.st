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

	self
		addLinesOf: aStream
		ending: Character lf
		gatheredIn: (String new: 256)
		as: [ :characters :start :end | characters copyFrom: start to: end ]
]

{ #category : 'private' }
TokWordCounter >> addLinesOf: aStream ending: anElement gatheredIn: aCollection as: aBlock [
	"Read aStream in parts of 64 KB, and add each line that ends with anElement, and the last one. A line that crosses parts is gathered in a stream on aCollection, and the end is searched only in the new part: each element is looked at once, and a long line takes a time in proportion to its length. aBlock answers the text of the elements of a collection from start to end."

	| line |
	line := WriteStream on: aCollection.
	[ aStream atEnd ] whileFalse: [
			| part start end |
			part := aStream next: 65536.
			start := 1.
			[ (end := part indexOf: anElement startingAt: start) > 0 ] whileTrue: [
					line position = 0
						ifTrue: [ self addText: (aBlock value: part value: start value: end) ]
						ifFalse: [
								line next: end - start + 1 putAll: part startingAt: start.
								self addText: (aBlock value: line originalContents value: 1 value: line position).
								line resetContents ].
					start := end + 1 ].
			line next: part size - start + 1 putAll: part startingAt: start ].
	line position > 0 ifTrue: [ self addText: (aBlock value: line originalContents value: 1 value: line position) ]
]

{ #category : 'adding' }
TokWordCounter >> addLinesOfUTF8: aStream [
	"Each line of a stream of bytes in UTF-8 is a text, with its end of line. I read the stream in parts, and never all of it at once. I decode the bytes myself: the decoder of the image leaves out the character U+FEFF, which the Python library keeps."

	self
		addLinesOf: aStream
		ending: 10
		gatheredIn: (ByteArray new: 256)
		as: [ :bytes :start :end | TokUTF8 stringFrom: bytes from: start to: end ]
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
