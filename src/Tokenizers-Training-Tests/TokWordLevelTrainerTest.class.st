"
I test TokWordLevelTrainer. The tests named after a test of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a) port it, with its inputs and expected answers, from tk-train/src/trainers/wordlevel.rs, Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokWordLevelTrainerTest',
	#superclass : 'TokTrainingTestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'helpers' }
TokWordLevelTrainerTest >> roses [

	^ self countsOf: #( #( 'the' 25 ) #( 'roses' 22 ) #( 'are' 24 ) #( 'red' 12 ) #( 'voilets' 10 ) #( 'blue' 16 ) )
]

{ #category : 'tests' }
TokWordLevelTrainerTest >> testEqualCounts [
	"Words of equal counts come in the order of their code points."

	self
		assert: (TokWordLevelTrainer new tokensOf: (self countsOf: #( #( 'b' 1 ) #( 'B' 1 ) #( 'a' 1 ) #( 'ab' 1 ) ))) asArray
		equals: #( 'B' 'a' 'ab' 'b' )
]

{ #category : 'tests' }
TokWordLevelTrainerTest >> testSpecialTokensInCorpus [
	"test_train_special_tokens_in_corpus of wordlevel.rs."

	| trainer |
	trainer := TokWordLevelTrainer new
		           specialTokens: #( '[UNK]' '[PAD]' '[UNK]' );
		           yourself.
	self
		assert: (trainer tokensOf: (self countsOf: #( #( 'the' 25 ) #( '[UNK]' 3 ) #( 'roses' 22 ) ))) asArray
		equals: #( '[UNK]' '[PAD]' 'the' 'roses' )
]

{ #category : 'tests' }
TokWordLevelTrainerTest >> testTrain [
	"test_train of wordlevel.rs."

	| trainer |
	trainer := TokWordLevelTrainer new
		           vocabularySize: 5;
		           yourself.
	self assert: (trainer tokensOf: self roses) asArray equals: #( 'the' 'are' 'roses' 'blue' 'red' ).
	trainer minimumFrequency: 15.
	self assert: (trainer tokensOf: self roses) asArray equals: #( 'the' 'are' 'roses' 'blue' )
]

{ #category : 'tests' }
TokWordLevelTrainerTest >> testTrainATokenizer [

	| tokenizer |
	tokenizer := self whitespaceTokenizer.
	(TokWordLevelTrainer new
		 specialTokens: #( '<unk>' );
		 yourself) train: tokenizer on: #( 'the cat' 'the hat' ).
	self assert: (tokenizer encode: 'the hat dog') ids asArray equals: #( 1 3 0 ).
	self assert: (tokenizer encode: 'the hat dog') tokens asArray equals: #( 'the' 'hat' '<unk>' )
]

{ #category : 'tests' }
TokWordLevelTrainerTest >> testTrainingKeepsTheUnknownToken [
	"training_keeps_the_models_unk_token of wordlevel.rs."

	| model |
	model := (TokWordLevelTrainer new
		          unknown: '[UNK]';
		          yourself) trainOn: (self countsOf: #( #( 'roses' 1 ) )).
	self assert: model unknown equals: '[UNK]'
]
