"
I test TokUnigramTrainer and the parts it is made of. The tests named after a test of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a) port it, with its inputs and expected answers, from tk-train/src/trainers/unigram.rs, Copyright 2018-2026 Hugging Face, under the Apache License 2.0. The test trainer_wrapper_train_model_wrapper of trainers/mod.rs gives a trainer a model of another kind: it has no place here, because each trainer makes its own model.
"
Class {
	#name : 'TokUnigramTrainerTest',
	#superclass : 'TokTrainingTestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'tests' }
TokUnigramTrainerTest >> testDigamma [

	self assert: ((TokUnigramTraining digamma: 1.0) closeTo: -0.5772156649015329 precision: 1.0e-9).
	self assert: (TokUnigramTraining digamma: 0.0) equals: Float negativeInfinity
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testInitialAlphabet [
	"test_initial_alphabet of unigram.rs."

	| training |
	training := self
		            trainingOn: { {
				            (self stringOf: #( 16r3053 16r3093 16r306B 16r3061 16r306F 16r53CB 16r9054 )).
				            1 } }
		            with: (TokUnigramTrainer new
				             initialAlphabet: 'abcdef';
				             yourself).
	self assert: (training requiredCharacters collect: [ :each | String with: (Character value: each) ] as: Set) equals: {
			(self stringOf: #( 16r3053 )).
			(self stringOf: #( 16r3093 )).
			(self stringOf: #( 16r306B )).
			(self stringOf: #( 16r3061 )).
			(self stringOf: #( 16r306F )).
			(self stringOf: #( 16r53CB )).
			(self stringOf: #( 16r9054 )).
			'a'.
			'b'.
			'c'.
			'd'.
			'e'.
			'f' } asSet
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testLattice [

	| pieces lattice |
	pieces := TokUnigramPieces
		          pieces: {
				          {
					          '<unk>'.
					          Float nan }.
				          { 'a'. -1.0 }.
				          { 'b'. -1.0 }.
				          { 'ab'. -1.5 } }
		          unknownId: 0.
	lattice := pieces latticeOf: 'abc'.
	self assert: (lattice viterbi collect: [ :each | each id ] as: Array) equals: #( 3 0 ).
	self
		assert: ((lattice nbest: 2) collect: [ :each | each collect: [ :node | node id ] as: Array ] as: Array)
		equals: #( #( 3 0 ) #( 1 2 0 ) )
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testSpecialTokens [
	"test_special_tokens of unigram.rs."

	| pieces |
	pieces := (self trainingOn: self theAre with: (TokUnigramTrainer new
			            specialTokens: #( '[SEP]' '[CLS]' );
			            yourself)) run first.
	self assert: (pieces first: 2) asArray equals: #( #( '[SEP]' 0.0 ) #( '[CLS]' 0.0 ) )
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testSuffixArray [
	"The inner nodes of the suffix tree of abracadabra, as esaxx gives them."

	| nodes codes |
	codes := 'abracadabra' asArray collect: [ :each | each asInteger ].
	self assert: (TokSuffixArray suffixArrayOf: (codes first: 6)) asArray equals: #( 5 0 3 1 4 2 ).
	nodes := OrderedCollection new.
	TokSuffixArray
		nodesOf: codes
		do: [ :start :length :count | nodes add: ('abracadabra' copyFrom: start + 1 to: start + length) -> count ].
	self assert: nodes asArray equals: {
			('abra' -> 2).
			('a' -> 5).
			('bra' -> 2).
			('ra' -> 2).
			('' -> 11) }
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testToLogProb [
	"test_to_log_prob of unigram.rs."

	| pieces |
	pieces := TokUnigramTraining logProbabilitiesOf: {
			          { ''. 1.0 }.
			          { ''. 2.0 } }.
	self assert: (pieces first last closeTo: -1.098 precision: 0.01).
	self assert: (pieces last last closeTo: -0.405 precision: 0.01)
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testTrainATokenizer [

	| tokenizer |
	tokenizer := TokTokenizer new.
	tokenizer metaspace: (Character value: 16r2581) prepend: 'always'.
	(TokUnigramTrainer new
		 vocabularySize: 30;
		 unknown: '<unk>';
		 yourself) train: tokenizer on: #( 'low lower lowest' 'new newer newest' ).
	self assert: (tokenizer tokenOf: 0) equals: '<unk>'.
	self assert: (tokenizer decode: (tokenizer encode: 'newest low') ids) equals: 'newest low'.
	self assert: (tokenizer encode: 'x') tokens asArray equals: {
			(self stringOf: #( 16r2581 )).
			'<unk>' }
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testUnigramChars [
	"test_unigram_chars of unigram.rs."

	| training seeds |
	training := self
		            trainingOn: {
				            { 'This is a'. 1 }.
				            {
					            (self stringOf: #( 16r3053 16r3093 16r306B 16r3061 16r306F 16r53CB 16r9054 )).
					            1 } }
		            with: TokUnigramTrainer new.
	self assert: training requiredCharacters size equals: 13.
	seeds := training seeds.
	self assert: (seeds collect: [ :each | each first ] as: Array) equals: {
			's'.
			'i'.
			' '.
			(self stringOf: #( 16r9054 )).
			(self stringOf: #( 16r53CB )).
			(self stringOf: #( 16r3093 )).
			(self stringOf: #( 16r306F )).
			(self stringOf: #( 16r306B )).
			(self stringOf: #( 16r3061 )).
			(self stringOf: #( 16r3053 )).
			'h'.
			'a'.
			'T'.
			'is '.
			's ' }.
	(seeds collect: [ :each | each last ] as: Array)
		with: #( -2.5649493574615367 -2.5649493574615367 -2.5649493574615367 -3.258096538021482 -3.258096538021482 -3.258096538021482
			   -3.258096538021482 -3.258096538021482 -3.258096538021482 -3.258096538021482 -3.258096538021482 -3.258096538021482
			   -3.258096538021482 -1.4663370687934272 -1.8718021769015916 )
		do: [ :score :expected | self assert: (score closeTo: expected precision: 0.01) ]
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testUnknownToken [
	"test_unk_token of unigram.rs."

	| trainer pieces |
	trainer := TokUnigramTrainer new
		           specialTokens: #( '[SEP]' '[CLS]' );
		           unknown: '[UNK]';
		           yourself.
	pieces := (self trainingOn: self theAre with: trainer) run first.
	self assert: (pieces first: 3) asArray equals: #( #( '[UNK]' 0.0 ) #( '[SEP]' 0.0 ) #( '[CLS]' 0.0 ) ).
	trainer := TokUnigramTrainer new
		           specialTokens: #( '[SEP]' '[CLS]' '[UNK]' );
		           unknown: '[UNK]';
		           yourself.
	pieces := (self trainingOn: self theAre with: trainer) run first.
	self assert: (pieces first: 3) asArray equals: #( #( '[SEP]' 0.0 ) #( '[CLS]' 0.0 ) #( '[UNK]' 0.0 ) ).
	pieces := (self trainingOn: self theAre with: TokUnigramTrainer new) run first.
	self assert: pieces first first equals: 'e'
]

{ #category : 'tests' }
TokUnigramTrainerTest >> testVocabularyTooSmall [

	self
		should: [
				(self trainingOn: #( #( 'abcdef' 1 ) ) with: (TokUnigramTrainer new
						  vocabularySize: 5;
						  yourself)) run ]
		raise: TokError
]

{ #category : 'helpers' }
TokUnigramTrainerTest >> theAre [

	^ #( #( 'The' 12 ) #( 'are' 11 ) )
]

{ #category : 'helpers' }
TokUnigramTrainerTest >> trainingOn: pairs with: aTrainer [

	^ TokUnigramTraining trainer: aTrainer counts: (self countsOf: pairs)
]
