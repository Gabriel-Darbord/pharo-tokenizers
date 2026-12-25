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
TokComparisonTest >> testWrittenFiles [
	"Afterwards, comparison/written.py checks the written files with the Python libraries."

	| folder |
	folder := self folder.
	self denyEmpty: (TokWrittenComparison namesIn: folder).
	self assert: (TokWrittenComparison runFolder: folder names: (TokWrittenComparison namesIn: folder))
]
