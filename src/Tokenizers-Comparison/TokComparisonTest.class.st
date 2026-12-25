"
I run the comparison with the Python libraries as tests, for the continuous integration. The environment variable TOKENIZERS_COMPARISON names the folder that comparison/references.sh of the repository has filled. Without it, my tests are skipped.
"
Class {
	#name : 'TokComparisonTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'private' }
TokComparisonTest >> folder [

	^ (OSEnvironment current at: 'TOKENIZERS_COMPARISON' ifAbsent: [ self skip: 'TOKENIZERS_COMPARISON names no folder' ])
		  asFileReference
]

{ #category : 'private' }
TokComparisonTest >> plantedCaseOf: aComparison trainingClass: aClass [
	"A case of BPE on words of equal counts, which the reference trains the same in all its runs, run with aClass."

	| case |
	case := aComparison caseSuchThat: [ :json |
			        (json at: 'corpus') = 'equal' and: [
				        (json at: 'trainer') = 'bpe' and: [
					        (json at: 'options') isEmpty or: [ ((json at: 'options') includesKey: 'limit_alphabet') not ] ] ] ].
	case trainingClass: aClass.
	case runOn: (aComparison corpus: case corpus).
	^ case
]

{ #category : 'running' }
TokComparisonTest >> runCaseManaged [
	"There is much to compare: no limit of time."

	^ self runCase
]

{ #category : 'tests' }
TokComparisonTest >> testEncodings [

	| folder |
	folder := self folder.
	self denyEmpty: (TokTiktokenComparison namesIn: folder).
	self assert: (TokTiktokenComparison runFolder: folder names: (TokTiktokenComparison namesIn: folder))
]

{ #category : 'tests' }
TokComparisonTest >> testModels [

	| folder |
	folder := self folder.
	self denyEmpty: (TokComparison namesIn: folder).
	self assert: (TokComparison runFolder: folder names: (TokComparison namesIn: folder))
]

{ #category : 'tests' }
TokComparisonTest >> testOtherDesignOfBPE [
	"TokBPELoggedTraining, the design that docs/speed.md compares, gives the same tokens and merges."

	| counter trainer |
	counter := TokWordCounter on: (TokTokenizer new
			            preTokenizer: TokPreTokenizer gpt2;
			            yourself).
	counter addTexts: ((1 to: 300) collect: [ :i |
				 '{1} low{2}r newest wider {3}' format: {
						 i.
						 (String new: i \\ 7 withAll: $e).
						 (i * 7919) } ]).
	trainer := TokBPETrainer new
		           beByteLevel;
		           vocabularySize: 400;
		           yourself.
	self
		assert: (TokBPELoggedTraining trainer: trainer counts: (trainer wordsOf: counter counts)) run
		equals: (TokBPETraining trainer: trainer counts: (trainer wordsOf: counter counts)) run
]

{ #category : 'tests' }
TokComparisonTest >> testPlantedFaultInACount [

	| comparison |
	comparison := self trainingComparison.
	self assert: (self plantedCaseOf: comparison trainingClass: TokBPETraining) isRight.
	self deny: (self plantedCaseOf: comparison trainingClass: TokPlantedCountBPETraining) isRight
]

{ #category : 'tests' }
TokComparisonTest >> testPlantedFaultInAnEscapeOfTheFile [
	"A writer that spells the character U+0001 as U+0010 gives a file that the check finds: the texts get other numbers."

	| control tokenizer texts check contents |
	control := String with: (Character value: 1).
	tokenizer := TokTokenizer model: (TokWordLevel
			              vocabulary: (TokVocabulary fromStrings: {
						               '[UNK]'.
						               control.
						               (String with: (Character value: 16r10)) })
			              unknown: '[UNK]').
	texts := {
		         control.
		         'a' }.
	check := TokWrittenComparison folder: FileSystem memory root name: 'planted' texts: texts.
	contents := tokenizer fileStringOfVersion: '2.0' pretty: true.
	self assert: (contents includesSubstring: '\u0001').
	check
		check: tokenizer
		contents: contents
		version: '2.0'
		numbers: (texts collect: [ :each | (tokenizer encode: each) ids asArray ])
		in: FileSystem memory root.
	self assert: check isRight.
	check
		check: tokenizer
		contents: (contents copyReplaceAll: '\u0001' with: '\u0010')
		version: '2.0'
		numbers: (texts collect: [ :each | (tokenizer encode: each) ids asArray ])
		in: FileSystem memory root.
	self deny: check isRight
]

{ #category : 'tests' }
TokComparisonTest >> testPlantedFaultInTheOrderOfEqualPairs [

	| comparison |
	comparison := self trainingComparison.
	self assert: (self plantedCaseOf: comparison trainingClass: TokBPETraining) isRight.
	self deny: (self plantedCaseOf: comparison trainingClass: TokPlantedTieBPETraining) isRight
]

{ #category : 'tests' }
TokComparisonTest >> testTraining [
	"Afterwards, comparison/written.py FOLDER training/written checks the trained files with the Python libraries."

	self assert: (TokTrainingComparison runFolder: self trainingComparison folder)
]

{ #category : 'tests' }
TokComparisonTest >> testWrittenFiles [
	"Afterwards, comparison/written.py checks the written files with the Python libraries."

	| folder |
	folder := self folder.
	self denyEmpty: (TokWrittenComparison namesIn: folder).
	self assert: (TokWrittenComparison runFolder: folder names: (TokWrittenComparison namesIn: folder))
]

{ #category : 'private' }
TokComparisonTest >> trainingComparison [

	| folder |
	folder := self folder.
	self
		assert: (TokTrainingComparison hasCasesIn: folder)
		description: 'comparison/training.py and comparison/train/ wrote no answers'.
	^ TokTrainingComparison folder: folder
]
