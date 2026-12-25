"
I train a TokBPE model, as the BpeTrainer of the Python library does. The tokens start with the special tokens and the characters, and then the most frequent pair of neighbours is joined, again and again, until the vocabulary is full. Of pairs seen as often, the one whose two tokens have the smallest numbers is joined first.

	| tokenizer |
	tokenizer := TokTokenizer new preTokenizer: TokPreTokenizer whitespaceSplit; yourself.
	(TokBPETrainer new vocabularySize: 12; yourself) train: tokenizer on: #( 'low lower lowest' ).
	(tokenizer encode: 'lowest') tokens ""#('lowe' 'st')""

My options, besides those of TokTrainer:
- limitAlphabet: the most characters to keep, the most frequent ones;
- initialAlphabet: characters to keep even when the texts do not have them;
- prefix: what every token that does not start a word has in front, such as ##;
- suffix: what every token that ends a word has at its end, such as </w>;
- maxTokenLength: the most characters in a token that a merge makes;
- beByteLevel: train on the bytes of the words, as GPT-2 does. The 256 bytes are all in the vocabulary, and the model gets the option of the same name.

Like the Python library, I can join a pair twice when a merge makes it again in other words: the list of merges then has it twice.

This is a translation of tk-train/src/trainers/bpe/mod.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokBPETrainer',
	#superclass : 'TokTrainer',
	#instVars : [
		'limitAlphabet',
		'initialAlphabet',
		'prefix',
		'suffix',
		'maxTokenLength',
		'isByteLevel'
	],
	#category : 'Tokenizers-Training-BPE',
	#package : 'Tokenizers-Training',
	#tag : 'BPE'
}

{ #category : 'initialization' }
TokBPETrainer >> beByteLevel [
	"Train on the bytes of the words, written with the alphabet of TokByteAlphabet, and keep the 256 bytes."

	isByteLevel := true.
	initialAlphabet addAll: (TokByteAlphabet codes collect: [ :each | Character value: each ])
]

{ #category : 'accessing' }
TokBPETrainer >> initialAlphabet [

	^ initialAlphabet
]

{ #category : 'initialization' }
TokBPETrainer >> initialAlphabet: aCollection [
	"Characters, or strings of one character."

	initialAlphabet := aCollection collect: [ :each | each asString first ] as: Set
]

{ #category : 'initialization' }
TokBPETrainer >> initialize [

	super initialize.
	initialAlphabet := Set new.
	isByteLevel := false
]

{ #category : 'accessing' }
TokBPETrainer >> isByteLevel [

	^ isByteLevel
]

{ #category : 'accessing' }
TokBPETrainer >> limitAlphabet [

	^ limitAlphabet
]

{ #category : 'initialization' }
TokBPETrainer >> limitAlphabet: anIntegerOrNil [

	limitAlphabet := anIntegerOrNil
]

{ #category : 'accessing' }
TokBPETrainer >> maxTokenLength [

	^ maxTokenLength
]

{ #category : 'initialization' }
TokBPETrainer >> maxTokenLength: anIntegerOrNil [

	maxTokenLength := anIntegerOrNil
]

{ #category : 'training' }
TokBPETrainer >> modelOf: tokens merges: merges [

	| model |
	model := TokBPE tokens: tokens merges: merges.
	prefix ifNotNil: [ model prefix: prefix ].
	suffix ifNotNil: [ model suffix: suffix ].
	isByteLevel ifTrue: [ model beByteLevel ].
	^ model
		  prepare;
		  yourself
]

{ #category : 'accessing' }
TokBPETrainer >> prefix [

	^ prefix
]

{ #category : 'initialization' }
TokBPETrainer >> prefix: aStringOrNil [

	prefix := aStringOrNil
]

{ #category : 'accessing' }
TokBPETrainer >> suffix [

	^ suffix
]

{ #category : 'initialization' }
TokBPETrainer >> suffix: aStringOrNil [

	suffix := aStringOrNil
]

{ #category : 'training' }
TokBPETrainer >> tokensAndMergesOf: counts [
	"The tokens in the order of their numbers, and the merges as pairs of tokens, first the first one."

	^ (TokBPETraining trainer: self counts: (self wordsOf: counts)) run
]

{ #category : 'private' }
TokBPETrainer >> trainOn: counts [

	| result |
	result := self tokensAndMergesOf: counts.
	^ self modelOf: result first merges: result last
]

{ #category : 'training' }
TokBPETrainer >> wordsOf: counts [
	"With bytes, each word is written with the alphabet of TokByteAlphabet."

	| words |
	isByteLevel ifFalse: [ ^ counts ].
	words := OrderedDictionary new: counts size.
	counts keysAndValuesDo: [ :word :count | words at: (TokByteAlphabet stringOf: word utf8Encoded) put: count ].
	^ words
]
