"
I am a case of the training comparison for BPE and WordPiece. I give the words to the trainer in the order in which the reference saw them: this order decides the numbers of the tokens with a prefix or a suffix, and so the order of equal pairs.

With a prefix or a suffix, the reference also has shuffled runs, whose words came in a random order as in the Python library. I give each of them its own order and need its answer. Then I train in the order in which the Pharo library first saw the words, and compare what no order changes with each run that keeps the same characters: the tokens that are not merges, and the merges before the first tie, which such a run must begin with.

	(TokTrainingCase json: aDictionary runs: theRunsOfTheReference) runOn: theTextsOfTheCorpus
"
Class {
	#name : 'TokBPETrainingCase',
	#superclass : 'TokTrainingCase',
	#instVars : [
		'trainingClass'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'testing' }
TokBPETrainingCase class >> isForTrainer: aString [

	^ #( 'bpe' 'wordpiece' ) includes: aString
]

{ #category : 'comparing' }
TokBPETrainingCase >> alphabetOf: aRun [
	"The characters that a run keeps: the tokens of one character after the special tokens."

	| tokens stop |
	tokens := (aRun at: 'vocab') collect: [ :each | each first ].
	tokens := tokens allButFirst: (self trainer specialTokens collect: [ :each | each content ] as: Set) size.
	stop := tokens findFirst: [ :each | each size ~= 1 ].
	stop = 0 ifTrue: [ stop := tokens size + 1 ].
	^ (tokens first: stop - 1) collect: [ :each | each first ]
]

{ #category : 'comparing' }
TokBPETrainingCase >> alphabetOfReference [
	"The characters that the first run keeps."

	^ self alphabetOf: runs first
]

{ #category : 'comparing' }
TokBPETrainingCase >> compare: aResult with: aRun in: aString [
	"Compare the tokens and the merges of a training with those of a run. aString tells the run in a problem."

	self
		compare: (aResult first asArray withIndexCollect: [ :each :i | Array with: each with: i - 1 ])
		with: (aRun at: 'vocab')
		named: 'tokens' , aString.
	self compare: aResult last asArray with: (aRun at: 'merges') named: 'merges' , aString
]

{ #category : 'comparing' }
TokBPETrainingCase >> compareAlphabet: own with: reference counts: characterCounts [
	"The alphabet of the Pharo library must differ from that of the reference only by characters of one same count."

	| mine theirs different |
	mine := own asSet.
	theirs := reference asSet.
	different := (mine difference: theirs) , (theirs difference: mine).
	(mine size = theirs size and: [ (different collect: [ :each | characterCounts at: each ifAbsent: [ nil ] ] as: Set) size <= 1 ])
		ifFalse: [
		problems add: 'the Pharo library keeps other characters than the reference, and not only among characters of equal counts' ]
]

{ #category : 'comparing' }
TokBPETrainingCase >> compareOwnOrderWith: words [
	"Train in the order in which the Pharo library first saw the words, and compare what no order of the words changes, with each run that keeps the same characters: the tokens that are not merges, as a set, and the merges before the first tie. With limit_alphabet, the runs can keep other characters of equal counts, and then other pairs can be the most frequent."

	| training alphabet same own firsts |
	training := TokTieWatchingBPETraining trainer: self trainer counts: words.
	alphabet := training alphabet asArray.
	same := runs , self shuffled select: [ :each | (self alphabetOf: each) asArray = alphabet ].
	same ifEmpty: [
			notes add: 'no run of the reference keeps the characters of the Pharo library: not trained in its order'.
			^ self ].
	own := training run.
	firsts := (same first at: 'vocab') allButLast: (same first at: 'merges') size.
	(own first allButLast: own last size) asSet = (firsts collect: [ :each | each first ] as: Set) ifFalse: [
		problems add: 'in its own order, the Pharo library gives other tokens than the merges' ].
	self compareUntiedMerges: (own last asArray first: training untied) with: same
]

{ #category : 'comparing' }
TokBPETrainingCase >> compareShuffledWith: words [
	"In the order of the words of each shuffled run, the Pharo library must give the answer of that run: the order is all that changes between them."

	| answers |
	self shuffled withIndexDo: [ :run :i |
		self compare: (self train: words inOrderOf: run) with: run in: (' of shuffled run {1}' format: { i }) ].
	answers := (self shuffled collect: [ :each | Array with: (each at: 'vocab') with: (each at: 'merges') ] as: Set) size.
	answers > 1 ifTrue: [
			notes add:
				('with random seeds, as in the Python library, the {1} shuffled runs of the reference give {2} answers: the Pharo library gives each in the order of its run'
					 format: {
							 self shuffled size.
							 answers }) ]
]

{ #category : 'comparing' }
TokBPETrainingCase >> compareUntiedMerges: merges with: someRuns [
	"Each of someRuns, which keep the characters of the Pharo library, must begin with the merges that come before the first tie."

	someRuns do: [ :each |
			self
				compare: merges
				with: ((each at: 'merges') first: (merges size min: (each at: 'merges') size))
				named: 'merges before the first tie, in the order of the Pharo library' ].
	notes add:
		('in its own order, the Pharo library gives the first {1} merges of {2}, before two pairs have the same count, as the {3} runs of the reference of {4} that keep the same characters'
			 format: {
					 merges size.
					 (someRuns first at: 'merges') size.
					 someRuns size.
					 (runs size + self shuffled size) })
]

{ #category : 'comparing' }
TokBPETrainingCase >> compareWith: words [
	"Train on the words in the order of the first run of the reference, and compare with it. With a prefix or a suffix, this order decides the numbers of the tokens that carry them: train also in the order of each shuffled run, and in the order of the Pharo library."

	result := self train: words inOrderOf: runs first.
	self isStable ifFalse: [
		notes add: ('the {1} runs of the reference give other answers: compared with the first one' format: { runs size }) ].
	self compare: result with: runs first in: ''.
	self shuffled ifNotEmpty: [
			self compareShuffledWith: words.
			self compareOwnOrderWith: words ]
]

{ #category : 'private' }
TokBPETrainingCase >> configure: aTrainer [

	super configure: aTrainer.
	self options at: 'initial_alphabet' ifPresent: [ :characters | aTrainer initialAlphabet: characters ].
	self options at: 'limit_alphabet' ifPresent: [ :limit | aTrainer limitAlphabet: limit ].
	self options at: 'continuing_subword_prefix' ifPresent: [ :prefix | aTrainer prefix: prefix ].
	self options at: 'end_of_word_suffix' ifPresent: [ :suffix | aTrainer suffix: suffix ].
	self options at: 'max_token_length' ifPresent: [ :length | aTrainer maxTokenLength: length ].
	(json at: 'pipeline') = 'bytes' ifTrue: [ aTrainer beByteLevel ]
]

{ #category : 'private' }
TokBPETrainingCase >> model [

	^ result ifNotNil: [ self trainer modelOf: result first merges: result last ]
]

{ #category : 'private' }
TokBPETrainingCase >> newTrainer [

	^ (json at: 'trainer') = 'wordpiece'
		  ifTrue: [ TokWordPieceTrainer new ]
		  ifFalse: [ TokBPETrainer new ]
]

{ #category : 'comparing' }
TokBPETrainingCase >> train: words inOrderOf: aRun [
	"Train on the words in the order in which a run of the reference saw them. When the alphabets differ by characters of equal counts, which the reference keeps in the order of a hash map, train with the alphabet of the run."

	| ordered training own reference |
	ordered := OrderedDictionary new: words size.
	(aRun at: 'order') do: [ :each | ordered at: each put: (words at: each) ].
	training := self trainingClass trainer: self trainer counts: ordered.
	own := training alphabet asArray.
	reference := (self alphabetOf: aRun) asArray.
	own = reference ifFalse: [
			self compareAlphabet: own with: reference counts: training alphabetCounts.
			notes addIfNotPresent: 'the reference keeps other characters of equal counts: trained with its alphabet'.
			training := (TokReplayedBPETraining trainer: self trainer counts: ordered)
				            alphabet: reference;
				            yourself ].
	^ training run
]

{ #category : 'accessing' }
TokBPETrainingCase >> trainingClass [
	"The class of the training, which a test can change to plant a fault."

	^ trainingClass ifNil: [ TokBPETraining ]
]

{ #category : 'accessing' }
TokBPETrainingCase >> trainingClass: aClass [

	trainingClass := aClass
]
