"
I train a Unigram model. I begin with the characters and the frequent substrings of the words, then I make each piece as likely as the words need, and drop the pieces that matter least, until the vocabulary has its size.

	| trainer model |
	trainer := TokUnigramTrainer new.
	trainer vocabularySize: 20.
	model := trainer train: (TokWordCounter new addTexts: #('low lower lowest' 'new newer newest'); yourself).
	model tokenOf: 0 ""s""

The options are those of the Python library: the size of the vocabulary, the special tokens, the unknown token (none by default), the initial alphabet, the longest piece, the number of seeds, the shrinking factor and the number of sub-iterations.

This is a translation of tk-train/src/trainers/unigram.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokUnigramTrainer',
	#superclass : 'TokTrainer',
	#instVars : [
		'initialAlphabet',
		'unknown',
		'maxPieceLength',
		'seedSize',
		'shrinkingFactor',
		'subIterations'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'accessing' }
TokUnigramTrainer >> initialAlphabet [

	^ initialAlphabet
]

{ #category : 'accessing' }
TokUnigramTrainer >> initialAlphabet: aCollection [
	"Characters, or strings of one character, that the vocabulary has even when no word has them."

	initialAlphabet := aCollection collect: [ :each | each asString first ] as: Set
]

{ #category : 'initialization' }
TokUnigramTrainer >> initialize [

	super initialize.
	vocabularySize := 8000.
	initialAlphabet := Set new.
	maxPieceLength := 16.
	seedSize := 1000000.
	shrinkingFactor := 0.75.
	subIterations := 2
]

{ #category : 'accessing' }
TokUnigramTrainer >> maxPieceLength [

	^ maxPieceLength
]

{ #category : 'accessing' }
TokUnigramTrainer >> maxPieceLength: anInteger [
	"The most characters a piece has."

	maxPieceLength := anInteger
]

{ #category : 'private' }
TokUnigramTrainer >> modelOf: tokens unknownId: anIntegerOrNil [

	^ TokUnigram
		  tokens: (tokens collect: [ :each | each first ])
		  scores: (tokens collect: [ :each | each last ])
		  unknownId: anIntegerOrNil
]

{ #category : 'accessing' }
TokUnigramTrainer >> seedSize [

	^ seedSize
]

{ #category : 'accessing' }
TokUnigramTrainer >> seedSize: anInteger [
	"The most pieces the training begins with."

	seedSize := anInteger
]

{ #category : 'accessing' }
TokUnigramTrainer >> shrinkingFactor [

	^ shrinkingFactor
]

{ #category : 'accessing' }
TokUnigramTrainer >> shrinkingFactor: aFloat [
	"The share of the pieces that each step keeps."

	shrinkingFactor := aFloat
]

{ #category : 'accessing' }
TokUnigramTrainer >> subIterations [

	^ subIterations
]

{ #category : 'accessing' }
TokUnigramTrainer >> subIterations: anInteger [
	"How many times the scores are made better before each step drops pieces."

	subIterations := anInteger
]

{ #category : 'private' }
TokUnigramTrainer >> trainOn: counts [

	| result |
	result := (TokUnigramTraining trainer: self counts: counts) run.
	^ self modelOf: result first unknownId: result last
]

{ #category : 'accessing' }
TokUnigramTrainer >> unknown [

	^ unknown
]

{ #category : 'accessing' }
TokUnigramTrainer >> unknown: aStringOrNil [
	"The token of unknown characters. It comes first in the vocabulary, unless it is a special token."

	unknown := aStringOrNil
]
