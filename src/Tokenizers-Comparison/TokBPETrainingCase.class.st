"
I am a case of the training comparison for BPE and WordPiece. I give the words to the trainer in the order in which the reference saw them: this order decides the numbers of the tokens with a prefix or a suffix, and so the order of equal pairs.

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
TokBPETrainingCase >> alphabetOfReference [
	"The characters that the first run keeps: the tokens of one character after the special tokens."

	| tokens stop |
	tokens := (runs first at: 'vocab') collect: [ :each | each first ].
	tokens := tokens allButFirst: (self trainer specialTokens collect: [ :each | each content ] as: Set) size.
	stop := tokens findFirst: [ :each | each size ~= 1 ].
	stop = 0 ifTrue: [ stop := tokens size + 1 ].
	^ (tokens first: stop - 1) collect: [ :each | each first ]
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
TokBPETrainingCase >> compareWith: words [
	"Train on the words in the order of the first run of the reference. When the alphabets differ by characters of equal counts, which the reference keeps in the order of a hash map, train with the alphabet of the first run."

	| ordered training own reference |
	ordered := OrderedDictionary new: words size.
	(runs first at: 'order') do: [ :each | ordered at: each put: (words at: each) ].
	training := self trainingClass trainer: self trainer counts: ordered.
	own := training alphabet asArray.
	reference := self alphabetOfReference asArray.
	own = reference ifFalse: [
			self compareAlphabet: own with: reference counts: training alphabetCounts.
			notes add: 'the reference keeps other characters of equal counts: trained with its alphabet'.
			training := (TokReplayedBPETraining trainer: self trainer counts: ordered)
				            alphabet: reference;
				            yourself ].
	self isStable ifFalse: [
		notes add: ('the {1} runs of the reference give other answers: compared with the first one' format: { runs size }) ].
	result := training run.
	self
		compare: (result first asArray withIndexCollect: [ :each :i | Array with: each with: i - 1 ])
		with: (runs first at: 'vocab')
		named: 'tokens'.
	self compare: result last asArray with: (runs first at: 'merges') named: 'merges'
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

{ #category : 'accessing' }
TokBPETrainingCase >> trainingClass [
	"The class of the training, which a test can change to plant a fault."

	^ trainingClass ifNil: [ TokBPETraining ]
]

{ #category : 'accessing' }
TokBPETrainingCase >> trainingClass: aClass [

	trainingClass := aClass
]
