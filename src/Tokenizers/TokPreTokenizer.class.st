"
I cut a text into the pieces that the model sees one by one. No token goes over the border of a piece. My subclasses are the types of pre-tokenizers that a tokenizer.json names.

	(TokPreTokenizer whitespaceSplit piecesOf: 'a small text') ""#('a' 'small' 'text')""
"
Class {
	#name : 'TokPreTokenizer',
	#superclass : 'TokStep',
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'instance creation' }
TokPreTokenizer class >> bert [
	"White space separates, and each sign is a piece."

	^ TokSequencePreTokenizer withAll: {
			  self whitespaceSplit.
			  (self punctuationWith: #Isolated) }
]

{ #category : 'instance creation' }
TokPreTokenizer class >> digitsOneByOne: aBoolean [

	^ TokSplitPreTokenizer
		  pattern: (TokSetPattern set: (TokCharacterSet condition: [ :code | TokUnicode isNumber: code ]))
		  behavior: (aBoolean
				   ifTrue: [ #Isolated ]
				   ifFalse: [ #Contiguous ])
]

{ #category : 'testing' }
TokPreTokenizer class >> isAbstract [

	^ self == TokPreTokenizer
]

{ #category : 'instance creation' }
TokPreTokenizer class >> punctuationWith: aBehavior [
	"The Python library has two ways to do this, with two versions of Unicode: a sign that is newer than Unicode 8 is one for Isolated and Removed, and not for the others."

	^ TokSplitPreTokenizer
		  pattern: (TokSetPattern set: (TokCharacterSet condition: ((#( Isolated Removed ) includes: aBehavior)
						     ifTrue: [ [ :code | TokUnicode isPunctuation: code ] ]
						     ifFalse: [ [ :code | TokUnicode isOldPunctuation: code ] ])))
		  behavior: aBehavior
]

{ #category : 'instance creation' }
TokPreTokenizer class >> whitespaceSplit [
	"The pieces are what white space separates."

	^ TokSplitPreTokenizer pattern: (TokSetPattern set: TokCharacterSet whitespace) behavior: #Removed
]

{ #category : 'splitting' }
TokPreTokenizer >> piecesOf: aString [

	| text |
	text := TokText on: aString tracked: false.
	^ Array streamContents: [ :out |
			  self
				  split: text
				  from: 1
				  to: text size
				  do: [ :start :stop | out nextPut: (text stringFrom: start to: stop) ] ]
]

{ #category : 'splitting' }
TokPreTokenizer >> split: aText from: start to: stop do: aBlock [
	"Give the first and the last index of each piece that is not empty, in order."

	self subclassResponsibility
]
