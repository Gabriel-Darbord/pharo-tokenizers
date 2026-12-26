"
I train a TokWordLevel model: each word is a token. The words seen most often come first, and words seen as often come in the order of their code points. The special tokens come before them.

	| tokenizer |
	tokenizer := TokTokenizer new preTokenizer: TokPreTokenizer whitespaceSplit; yourself.
	(TokWordLevelTrainer new specialTokens: #( '<unk>' ); yourself) train: tokenizer on: #( 'b a' 'a c' ).
	tokenizer model tokenOf: 1 ""'a'""

unknown names the token for a word that the vocabulary does not have. A token of this name must be in the vocabulary to encode such a word: give it as a special token.

This is a translation of tk-train/src/trainers/wordlevel.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokWordLevelTrainer',
	#superclass : 'TokTrainer',
	#instVars : [
		'unknown'
	],
	#category : 'Tokenizers-Training-Core',
	#package : 'Tokenizers-Training',
	#tag : 'Core'
}

{ #category : 'initialization' }
TokWordLevelTrainer >> initialize [

	super initialize.
	unknown := '<unk>'
]

{ #category : 'training' }
TokWordLevelTrainer >> modelOf: tokens [

	^ TokWordLevel vocabulary: (TokVocabulary fromStrings: tokens) unknown: unknown
]

{ #category : 'training' }
TokWordLevelTrainer >> tokensOf: counts [
	"The tokens in the order of their numbers: the special tokens, then the words by count, the first in the order of code points when two counts are equal."

	| ordered seen tokens |
	ordered := progress stage: 'Sort words' total: nil do: [
			           counts associations sort: [ :a :b |
					           a value = b value
						           ifTrue: [ TokTrainer is: a key before: b key ]
						           ifFalse: [ a value > b value ] ] ].
	seen := Set new.
	tokens := OrderedCollection new.
	(specialTokens collect: [ :each | each content ])
	, (ordered select: [ :each | each value >= minimumFrequency ] thenCollect: [ :each | each key ]) do: [ :each |
			tokens size < vocabularySize ifFalse: [ ^ tokens ].
			(seen includes: each) ifFalse: [
					seen add: each.
					tokens add: each ] ].
	^ tokens
]

{ #category : 'private' }
TokWordLevelTrainer >> trainOn: counts [

	^ self modelOf: (self tokensOf: counts)
]

{ #category : 'accessing' }
TokWordLevelTrainer >> unknown [

	^ unknown
]

{ #category : 'initialization' }
TokWordLevelTrainer >> unknown: aString [

	unknown := aString
]
