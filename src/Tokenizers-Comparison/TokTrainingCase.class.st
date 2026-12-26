"
I am one case of the training comparison: a trainer with its options, a corpus, and a pipeline that counts the words. comparison/training.py writes me with the words that tokenizers 0.23.2 counts, and comparison/train/ adds what the trainers of tokenizers 1.0.1 answer, in several runs. A case of BPE or WordPiece with a prefix or a suffix also has shuffled runs, whose words came in a random order, as in the Python library.

I count the words again with the Pharo library, check that they are the same, train on them, and compare the result with the first run of the reference. When the runs of the reference do not agree, I compare only what they agree on. My subclasses know each kind of trainer.

	| case |
	case := TokTrainingCase json: (TokJSONReader on: aLineOfCases utf8Encoded) read runs: theRunsOfTheReference.
	case runOn: theTextsOfTheCorpus.
	case problems
"
Class {
	#name : 'TokTrainingCase',
	#superclass : 'Object',
	#instVars : [
		'json',
		'runs',
		'trainer',
		'counts',
		'result',
		'problems',
		'notes',
		'shuffled'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'testing' }
TokTrainingCase class >> isForTrainer: aString [
	"Whether I am the case of the trainer that comparison/training.py names aString."

	^ false
]

{ #category : 'instance creation' }
TokTrainingCase class >> json: aDictionary runs: anArray [
	"A case of the subclass for its trainer."

	^ (self allSubclasses detect: [ :each | each isForTrainer: (aDictionary at: 'trainer') ]) new setJSON: aDictionary runs: anArray
]

{ #category : 'instance creation' }
TokTrainingCase class >> pipelines [
	"The steps of each pipeline of comparison/training.py."

	^ Dictionary newFrom: {
			  ('none' -> [ :tokenizer | tokenizer ]).
			  ('whitespace' -> [ :tokenizer | tokenizer preTokenizer: TokPreTokenizer whitespaceSplit ]).
			  ('bert' -> [ :tokenizer |
				   tokenizer
					   normalizer: (TokBertNormalizer
							    cleanText: true
							    spaceIdeographs: true
							    stripAccents: nil
							    lowercase: true);
					   preTokenizer: TokPreTokenizer bert ]).
			  ('bytes' -> [ :tokenizer |
				   tokenizer
					   preTokenizer: TokPreTokenizer gpt2;
					   decoder: TokByteLevelDecoder new ]).
			  ('metaspace' -> [ :tokenizer | tokenizer metaspace: (Character value: 16r2581) prepend: 'always' ]).
			  ('nfkc-digits' -> [ :tokenizer |
				   tokenizer
					   normalizer: TokNormalizationForm nfkc;
					   preTokenizer: (TokSequencePreTokenizer withAll: {
									    TokPreTokenizer whitespaceSplit.
									    (TokPreTokenizer digitsOneByOne: true) }) ]) }
]

{ #category : 'comparing' }
TokTrainingCase >> compare: mine with: theirs named: aString [
	"Add a problem when the two sequences differ."

	| place |
	mine = theirs ifTrue: [ ^ self ].
	place := (1 to: (mine size min: theirs size))
		         detect: [ :i | (mine at: i) ~= (theirs at: i) ]
		         ifNone: [ (mine size min: theirs size) + 1 ].
	problems add: ('other {1}: {2} and {3} in all, the first difference at {4}: {5} in Pharo and {6} in the reference' format: {
				 aString.
				 mine size.
				 theirs size.
				 place.
				 (mine at: place ifAbsent: [ nil ]) printString.
				 (theirs at: place ifAbsent: [ nil ]) printString })
]

{ #category : 'comparing' }
TokTrainingCase >> compareWhereRunsAgree: mine key: aString named: aName [
	"Compare only the places where all the runs of the reference give the same element, and note how many."

	| all agreeing |
	all := runs collect: [ :each | each at: aString ].
	agreeing := (1 to: (all inject: mine size into: [ :size :each | size min: each size ])) select: [ :i |
		            all allSatisfy: [ :each | (each at: i) = (all first at: i) ] ].
	notes add: ('the {1} runs of the reference give other {2}: compared at the {3} places of {4} where they agree' format: {
				 runs size.
				 aName.
				 agreeing size.
				 all first size }).
	self compare: (agreeing collect: [ :i | mine at: i ]) with: (agreeing collect: [ :i | all first at: i ]) named: aName
]

{ #category : 'comparing' }
TokTrainingCase >> compareWith: words [

	^ self subclassResponsibility
]

{ #category : 'private' }
TokTrainingCase >> configure: aTrainer [
	"Give aTrainer the options that all trainers have."

	self options at: 'vocab_size' ifPresent: [ :size | aTrainer vocabularySize: size ].
	self options at: 'min_frequency' ifPresent: [ :frequency | aTrainer minimumFrequency: frequency ].
	self options at: 'special_tokens' ifPresent: [ :tokens | aTrainer specialTokens: tokens ]
]

{ #category : 'accessing' }
TokTrainingCase >> corpus [
	"The name of the corpus, whose texts are in training/corpora."

	^ json at: 'corpus'
]

{ #category : 'accessing' }
TokTrainingCase >> counts [
	"The words that the Pharo library counts, with their counts."

	^ counts
]

{ #category : 'comparing' }
TokTrainingCase >> differenceOfWords: words [
	"Where the words of the Pharo library and of tokenizers 0.23.2 differ."

	| mine theirs place |
	mine := self pairsOf: words.
	theirs := json at: 'words'.
	place := (1 to: (mine size min: theirs size))
		         detect: [ :i | (mine at: i) ~= (theirs at: i) ]
		         ifNone: [ (mine size min: theirs size) + 1 ].
	^ 'other words than tokenizers 0.23.2: {1} and {2} words, the first difference at {3}: {4} and {5}' format: {
			  mine size.
			  theirs size.
			  place.
			  (mine at: place ifAbsent: [ nil ]) printString.
			  (theirs at: place ifAbsent: [ nil ]) printString }
]

{ #category : 'testing' }
TokTrainingCase >> isRight [

	^ problems isEmpty
]

{ #category : 'testing' }
TokTrainingCase >> isStable [
	"Whether all the runs of the reference give the same answer."

	^ runs allSatisfy: [ :each | each = runs first ]
]

{ #category : 'private' }
TokTrainingCase >> model [
	"The model of the result, or nil."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
TokTrainingCase >> name [

	^ json at: 'name'
]

{ #category : 'private' }
TokTrainingCase >> newTrainer [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
TokTrainingCase >> notes [
	"What differs and is explained."

	^ notes
]

{ #category : 'accessing' }
TokTrainingCase >> options [

	^ json at: 'options'
]

{ #category : 'comparing' }
TokTrainingCase >> pairsOf: words [

	^ words associations collect: [ :each | Array with: each key with: each value ] as: Array
]

{ #category : 'accessing' }
TokTrainingCase >> problems [

	^ problems
]

{ #category : 'comparing' }
TokTrainingCase >> runOn: texts [
	"Count the words of the texts, check them, train and compare."

	| words |
	counts := (TokWordCounter on: self tokenizer)
		          addTexts: texts;
		          counts.
	words := self trainer wordsOf: counts.
	(self pairsOf: words) = (json at: 'words') ifFalse: [
			problems add: (self differenceOfWords: words).
			^ self ].
	self compareWith: words
]

{ #category : 'accessing' }
TokTrainingCase >> runs [
	"What the reference answers in each run."

	^ runs
]

{ #category : 'initialization' }
TokTrainingCase >> setJSON: aDictionary runs: anArray [

	json := aDictionary.
	runs := anArray.
	problems := OrderedCollection new.
	notes := OrderedCollection new
]

{ #category : 'accessing' }
TokTrainingCase >> shuffled [
	"The runs of the reference whose words came in a random order, as in the Python library. Only BPE and WordPiece with a prefix or a suffix have them."

	^ shuffled ifNil: [ #(  ) ]
]

{ #category : 'initialization' }
TokTrainingCase >> shuffled: anArray [

	shuffled := anArray
]

{ #category : 'accessing' }
TokTrainingCase >> tokenizer [
	"A new tokenizer with the steps of the pipeline, and no model."

	| tokenizer |
	tokenizer := TokTokenizer new.
	(self class pipelines at: (json at: 'pipeline')) value: tokenizer.
	^ tokenizer
]

{ #category : 'accessing' }
TokTrainingCase >> trainedTokenizer [
	"A tokenizer with the steps of the pipeline, the trained model and the special tokens, or nil when there is no model."

	^ self model ifNotNil: [ :model |
			  self tokenizer
				  model: model;
				  addTokens: self trainer specialTokens;
				  yourself ]
]

{ #category : 'accessing' }
TokTrainingCase >> trainer [

	^ trainer ifNil: [
			  trainer := self newTrainer.
			  self configure: trainer.
			  trainer ]
]
