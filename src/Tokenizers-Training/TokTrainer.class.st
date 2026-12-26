"
I train the model of a tokenizer on texts. My subclasses are the trainers of the Python library tokenizers 1.0.1, and give the same vocabularies.

	| tokenizer |
	tokenizer := TokTokenizer new preTokenizer: TokPreTokenizer whitespaceSplit; yourself.
	(TokWordLevelTrainer new vocabularySize: 100) train: tokenizer on: #( 'the cat' 'the hat' ).
	(tokenizer encode: 'the hat') ids ""#(0 2)""

The options that all trainers have:
- vocabularySize: the most tokens, special tokens included;
- minimumFrequency: how many times a word or a pair must be seen to become a token;
- specialTokens: strings or TokAddedToken, which get the first numbers, and which the tokenizer gets as special tokens.

A TokWordCounter counts the words first: train: takes one, and train:on: and train:onFiles: make one with the tokenizer. progress shows how far the work is, and stops it.
"
Class {
	#name : 'TokTrainer',
	#superclass : 'Object',
	#instVars : [
		'vocabularySize',
		'minimumFrequency',
		'specialTokens',
		'progress'
	],
	#category : 'Tokenizers-Training-Core',
	#package : 'Tokenizers-Training',
	#tag : 'Core'
}

{ #category : 'sorting' }
TokTrainer class >> is: aString before: anotherString [
	"Whether aString comes first in the order of their code points, which is also the order of their bytes in UTF-8. The Python library sorts so."

	1 to: (aString size min: anotherString size) do: [ :i |
			| left right |
			left := (aString at: i) asInteger.
			right := (anotherString at: i) asInteger.
			left = right ifFalse: [ ^ left < right ] ].
	^ aString size < anotherString size
]

{ #category : 'private' }
TokTrainer >> counterFor: aTokenizer [

	^ (TokWordCounter on: aTokenizer)
		  progress: progress;
		  yourself
]

{ #category : 'private' }
TokTrainer >> give: aTokenizer modelOf: aWordCounter [

	aTokenizer model: (self trainOn: aWordCounter counts).
	aTokenizer addTokens: specialTokens.
	^ aTokenizer
]

{ #category : 'initialization' }
TokTrainer >> initialize [

	super initialize.
	vocabularySize := 30000.
	minimumFrequency := 0.
	specialTokens := #(  ).
	progress := TokTrainingProgress new
]

{ #category : 'accessing' }
TokTrainer >> minimumFrequency [

	^ minimumFrequency
]

{ #category : 'initialization' }
TokTrainer >> minimumFrequency: anInteger [

	minimumFrequency := anInteger
]

{ #category : 'accessing' }
TokTrainer >> progress [
	"Send it stop to stop the training."

	^ progress
]

{ #category : 'initialization' }
TokTrainer >> progress: aTrainingProgress [

	progress := aTrainingProgress
]

{ #category : 'accessing' }
TokTrainer >> specialTokens [
	"TokAddedToken."

	^ specialTokens
]

{ #category : 'initialization' }
TokTrainer >> specialTokens: aCollection [
	"Strings, or TokAddedToken."

	specialTokens := aCollection collect: [ :each |
			                 each isString
				                 ifTrue: [ (TokAddedToken content: each) beSpecial ]
				                 ifFalse: [ each ] ]
]

{ #category : 'training' }
TokTrainer >> train: aWordCounter [
	"Answer a model trained on the words of aWordCounter, ready to encode."

	progress start.
	^ self trainOn: aWordCounter counts
]

{ #category : 'training' }
TokTrainer >> train: aTokenizer on: aCollection [
	"Count the words of the texts with aTokenizer, and give it the trained model and the special tokens. Answer aTokenizer."

	| counter |
	progress start.
	counter := self counterFor: aTokenizer.
	progress stage: 'Count words' total: aCollection size do: [ counter addTexts: aCollection ].
	^ self give: aTokenizer modelOf: counter
]

{ #category : 'training' }
TokTrainer >> train: aTokenizer onFiles: aCollection [
	"Each line of each file is a text, with its end of line. The files can be larger than the memory."

	| counter |
	progress start.
	counter := self counterFor: aTokenizer.
	progress stage: 'Count words' total: nil do: [ counter addFiles: aCollection ].
	^ self give: aTokenizer modelOf: counter
]

{ #category : 'training' }
TokTrainer >> train: aTokenizer onLinesOf: aStream [
	"Each line of a stream of characters is a text, with its end of line."

	| counter |
	progress start.
	counter := self counterFor: aTokenizer.
	progress stage: 'Count words' total: nil do: [ counter addLinesOf: aStream ].
	^ self give: aTokenizer modelOf: counter
]

{ #category : 'private' }
TokTrainer >> trainOn: counts [
	"counts is a dictionary from each word to its count, whose order decides between equal words where the Python library takes its own order."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
TokTrainer >> vocabularySize [

	^ vocabularySize
]

{ #category : 'initialization' }
TokTrainer >> vocabularySize: anInteger [

	vocabularySize := anInteger
]

{ #category : 'training' }
TokTrainer >> wordsOf: counts [
	"The words as the model sees them, with their counts."

	^ counts
]
