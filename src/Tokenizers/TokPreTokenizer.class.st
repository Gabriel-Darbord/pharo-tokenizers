"
I cut a text into the pieces that the model sees one by one. No token goes over the border of a piece. My subclasses are the types of pre-tokenizers that a tokenizer.json names.

	(TokPreTokenizer whitespaceSplit piecesOf: 'a small text') ""#('a' 'small' 'text')""
"
Class {
	#name : 'TokPreTokenizer',
	#superclass : 'TokStep',
	#instVars : [
		'spelling'
	],
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'instance creation' }
TokPreTokenizer class >> bert [
	"White space separates, and each sign is a piece."

	^ (TokSequencePreTokenizer withAll: {
				   self whitespaceSplit.
				   (self punctuationWith: #Isolated) })
		  spelling: (OrderedDictionary newFrom: { ('type' -> 'BertPreTokenizer') });
		  yourself
]

{ #category : 'instance creation' }
TokPreTokenizer class >> delimiter: aCharacter [
	"Cut at each delimiter, and leave it out."

	^ (TokSplitPreTokenizer pattern: (TokPattern string: aCharacter asString) behavior: #Removed)
		  spelling: (OrderedDictionary newFrom: {
						   ('type' -> 'CharDelimiterSplit').
						   ('delimiter' -> aCharacter asString) });
		  yourself
]

{ #category : 'instance creation' }
TokPreTokenizer class >> digitsOneByOne: aBoolean [

	^ (TokSplitPreTokenizer
		   pattern: (TokSetPattern set: (TokCharacterSet condition: [ :code | TokUnicode isNumber: code ]))
		   behavior: (aBoolean
				    ifTrue: [ #Isolated ]
				    ifFalse: [ #Contiguous ]))
		  spelling: (OrderedDictionary newFrom: {
						   ('type' -> 'Digits').
						   ('individual_digits' -> aBoolean) });
		  yourself
]

{ #category : 'instance creation' }
TokPreTokenizer class >> gpt2 [
	"The pieces of GPT-2: a word, a number or a run of signs, each with the space before it, and the white space between them. A BPE model of bytes goes with it."

	^ TokSplitPreTokenizer pattern: (TokPattern regex: TokGPT2Pattern expression) behavior: #Isolated
]

{ #category : 'testing' }
TokPreTokenizer class >> isAbstract [

	^ self == TokPreTokenizer
]

{ #category : 'instance creation' }
TokPreTokenizer class >> metaspace: aCharacter [
	"A piece starts at each aCharacter, which a TokMetaspace writes in place of the spaces."

	^ TokSplitPreTokenizer pattern: (TokPattern string: aCharacter asString) behavior: #MergedWithNext
]

{ #category : 'instance creation' }
TokPreTokenizer class >> punctuationWith: aBehavior [
	"The Python library has two ways to do this, with two versions of Unicode: a sign that is newer than Unicode 8 is one for Isolated and Removed, and not for the others."

	^ (TokSplitPreTokenizer
		   pattern: (TokSetPattern set: (TokCharacterSet condition: ((#( Isolated Removed ) includes: aBehavior)
								      ifTrue: [ [ :code | TokUnicode isPunctuation: code ] ]
								      ifFalse: [ [ :code | TokUnicode isOldPunctuation: code ] ])))
		   behavior: aBehavior)
		  spelling: (OrderedDictionary newFrom: {
						   ('type' -> 'Punctuation').
						   ('behavior' -> aBehavior asString) });
		  yourself
]

{ #category : 'instance creation' }
TokPreTokenizer class >> whitespaceSplit [
	"The pieces are what white space separates."

	^ (TokSplitPreTokenizer pattern: (TokSetPattern set: TokCharacterSet whitespace) behavior: #Removed)
		  spelling: (OrderedDictionary newFrom: { ('type' -> 'WhitespaceSplit') });
		  yourself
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

{ #category : 'initialization' }
TokPreTokenizer >> spelling: aDictionary [
	"How a tokenizer.json names me, when I do the work of another type of step."

	spelling := aDictionary
]

{ #category : 'splitting' }
TokPreTokenizer >> split: aText from: start to: stop do: aBlock [
	"Give the first and the last index of each piece that is not empty, in order."

	self subclassResponsibility
]
