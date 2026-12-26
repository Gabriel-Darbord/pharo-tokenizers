"
I compare the trainers of the Pharo library with those of tokenizers 1.0.1. comparison/training.py writes the cases and the texts of each corpus into the folder training, with the words that tokenizers 0.23.2 counts; comparison/train/ writes what the reference trainers answer. For each case, a TokTrainingCase counts the words again, trains, and compares.

I then write the file of each trained tokenizer in the versions 1.0 and 2.0, with the numbers of 5,000 texts, into training/written, as TokWrittenComparison does: comparison/written.py checks that Python reads them and gives the same numbers.

	(TokTrainingComparison folder: '/tmp/comparison') run; report.
	TokTrainingComparison runFolder: '/tmp/comparison'
"
Class {
	#name : 'TokTrainingComparison',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'cases',
		'corpora',
		'answers',
		'texts',
		'written'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'running' }
TokTrainingComparison class >> folder: aFileReferenceOrString [

	^ self new setFolder: aFileReferenceOrString asFileReference
]

{ #category : 'running' }
TokTrainingComparison class >> hasCasesIn: aFileReferenceOrString [

	^ (aFileReferenceOrString asFileReference / 'training' / 'answers.jsonl') exists
]

{ #category : 'running' }
TokTrainingComparison class >> runFolder: aFileReferenceOrString [
	"Compare each case, write the report on the standard output, and answer whether there is no problem."

	| comparison |
	comparison := (self folder: aFileReferenceOrString) run.
	Stdio stdout
		nextPutAll: comparison report;
		lf;
		flush.
	^ comparison isRight
]

{ #category : 'accessing' }
TokTrainingComparison >> answers [
	"What the reference answers for each case: its runs, and its shuffled runs when it has them."

	^ answers ifNil: [
			  answers := Dictionary new.
			  self linesOf: folder / 'training' / 'answers.jsonl' do: [ :each | answers at: (each at: 'name') put: each ].
			  answers ]
]

{ #category : 'accessing' }
TokTrainingComparison >> caseFor: aDictionary [
	"The case of a line of cases.jsonl, with what the reference answers."

	| answer |
	answer := self answers at: (aDictionary at: 'name').
	^ (TokTrainingCase json: aDictionary runs: (answer at: 'runs'))
		  shuffled: (answer at: 'shuffled' ifAbsent: [ #(  ) ]);
		  yourself
]

{ #category : 'accessing' }
TokTrainingComparison >> caseSuchThat: aBlock [
	"The first case whose JSON aBlock accepts, not run yet."

	self linesOf: folder / 'training' / 'cases.jsonl' do: [ :json | (aBlock value: json) ifTrue: [ ^ self caseFor: json ] ].
	^ nil
]

{ #category : 'accessing' }
TokTrainingComparison >> cases [

	^ cases
]

{ #category : 'accessing' }
TokTrainingComparison >> corpus: aString [
	"The texts of a corpus."

	^ corpora
		  at: aString
		  ifAbsentPut: [
		  folder / 'training' / 'corpora' / (aString , '.json') binaryReadStreamDo: [ :in | (TokJSONReader on: in upToEnd) read ] ]
]

{ #category : 'accessing' }
TokTrainingComparison >> folder [

	^ folder
]

{ #category : 'reporting' }
TokTrainingComparison >> isRight [

	^ (cases allSatisfy: [ :each | each isRight ]) and: [ written allSatisfy: [ :each | each isRight ] ]
]

{ #category : 'running' }
TokTrainingComparison >> linesOf: aFileReference do: aBlock [
	"The JSON value of each line. I read bytes: the decoder of the image leaves out the character U+FEFF."

	aFileReference binaryReadStreamDo: [ :in |
			[ in atEnd ] whileFalse: [
					| line |
					line := in upTo: 10.
					line ifNotEmpty: [ aBlock value: (TokJSONReader on: line) read ] ] ]
]

{ #category : 'reporting' }
TokTrainingComparison >> report [

	^ String streamContents: [ :out |
			  cases do: [ :case |
					  out << case name << ': ' << (case isRight
						   ifTrue: [ 'same' ]
						   ifFalse: [ 'problem' ]).
					  case problems do: [ :each | out lf << '  problem: ' << each ].
					  case notes do: [ :each | out lf << '  note: ' << each ].
					  out lf ].
			  written do: [ :each | out << each report << String lf ].
			  out << self summary ]
]

{ #category : 'running' }
TokTrainingComparison >> run [

	^ self runSuchThat: [ :json | true ]
]

{ #category : 'running' }
TokTrainingComparison >> runCase: aDictionary [

	| case |
	case := self caseFor: aDictionary.
	cases add: case.
	[ case runOn: (self corpus: case corpus) ]
		on: Error
		do: [ :error |
				case problems add: ('{1}: {2}' format: {
							 error class name.
							 error messageText }).
				^ self ].
	case trainedTokenizer ifNotNil: [ :tokenizer |
			written add: ((TokWrittenComparison folder: folder name: case name texts: texts)
					 tokenizer: tokenizer;
					 target: folder / 'training' / 'written' / case name;
					 run;
					 yourself) ]
]

{ #category : 'running' }
TokTrainingComparison >> runSuchThat: aBlock [
	"Run the cases whose JSON aBlock accepts."

	texts := TokWrittenComparison textsIn: folder.
	self linesOf: folder / 'training' / 'cases.jsonl' do: [ :json | (aBlock value: json) ifTrue: [ self runCase: json ] ]
]

{ #category : 'initialization' }
TokTrainingComparison >> setFolder: aFileReference [

	folder := aFileReference.
	cases := OrderedCollection new.
	corpora := Dictionary new.
	written := OrderedCollection new
]

{ #category : 'reporting' }
TokTrainingComparison >> summary [

	| files |
	files := written select: [ :each | each notes isEmpty ].
	^ '{1} cases of training: {2} the same as the reference, {3} the same with a note, {4} with a problem. {5} trained tokenizers written in the versions 1.0 and 2.0 and read again, {6} with a problem; {7} not written, as they cannot encode all the texts.'
		  format: {
				  cases size.
				  (cases count: [ :each | each isRight and: [ each notes isEmpty ] ]).
				  (cases count: [ :each | each isRight and: [ each notes isNotEmpty ] ]).
				  (cases count: [ :each | each isRight not ]).
				  files size.
				  (files count: [ :each | each isRight not ]).
				  (written size - files size) }
]

{ #category : 'accessing' }
TokTrainingComparison >> written [
	"The checks of the written files."

	^ written
]
