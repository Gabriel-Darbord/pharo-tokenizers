"
I check the files that the library writes. For each model of the comparison, and for each encoding of tiktoken, I write its tokenizer.json in the versions 1.0 and 2.0, read each one again, and check that:

- writing it again gives the same file;
- the numbers of 5,000 texts do not change.

I write the files and the numbers into the folder written. Then comparison/written.py of the repository checks that the Python libraries read these files, and give the same numbers.

	(TokWrittenComparison folder: '/tmp/comparison' name: 'gpt2') run; report

A version that cannot say a step of the tokenizer is no problem: I note why, and write no file of this version.
"
Class {
	#name : 'TokWrittenComparison',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'name',
		'problems',
		'notes',
		'texts',
		'tokenizer',
		'target'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'instance creation' }
TokWrittenComparison class >> folder: aFileReferenceOrString name: aString [

	^ self folder: aFileReferenceOrString name: aString texts: (self textsIn: aFileReferenceOrString)
]

{ #category : 'instance creation' }
TokWrittenComparison class >> folder: aFileReferenceOrString name: aString texts: anArray [

	^ self new setFolder: aFileReferenceOrString asFileReference name: aString texts: anArray
]

{ #category : 'running' }
TokWrittenComparison class >> namesIn: aFileReferenceOrString [
	"The models of the comparison, and the encodings of tiktoken."

	^ (TokComparison namesIn: aFileReferenceOrString) , (TokTiktokenComparison namesIn: aFileReferenceOrString)
]

{ #category : 'running' }
TokWrittenComparison class >> runFolder: aFileReferenceOrString names: names [
	"Check each model, write a report for each, and answer whether there is no problem."

	| texts |
	texts := self textsIn: aFileReferenceOrString.
	^ (names collect: [ :each |
			   | comparison |
			   comparison := self folder: aFileReferenceOrString name: each texts: texts.
			   comparison run.
			   Stdio stdout
				   nextPutAll: comparison report;
				   lf;
				   flush.
			   comparison isRight ]) allSatisfy: [ :isRight | isRight ]
]

{ #category : 'running' }
TokWrittenComparison class >> textsIn: aFileReferenceOrString [
	"The texts of the comparison whose place is an even number, counted from 0: 5,000 of them, or all when there are fewer. comparison/written.py takes the same ones."

	| texts |
	texts := aFileReferenceOrString asFileReference / 'texts' / 'texts.json' binaryReadStreamDo: [ :in |
		         (TokJSONReader on: in upToEnd) read ].
	^ (1 to: (texts size min: 10000) by: 2) collect: [ :i | texts at: i ]
]

{ #category : 'running' }
TokWrittenComparison >> check: aTokenizer contents: contents version: aString numbers: ids in: aFolder [
	"Write the contents as the file of the version, read it again, write it again, and encode the texts with it."

	| file again different |
	file := aFolder / (aString , '.json').
	file
		ensureDelete;
		writeStreamDo: [ :out | out nextPutAll: contents ].
	again := [ TokTokenizer fromFile: file ]
		         on: TokFileError
		         do: [ :error |
				         problems add: ('the library does not read its file of version {1}: {2}' format: {
							          aString.
							          error messageText }).
				         ^ self ].
	(again fileStringOfVersion: aString pretty: true) = contents ifFalse: [
		problems add: ('the file of version {1} changes when it is written again' format: { aString }) ].
	different := (1 to: texts size) count: [ :i | (again encode: (texts at: i)) ids asArray ~= (ids at: i) ].
	different > 0 ifTrue: [
			problems add: ('the file of version {1} gives other numbers for {2} texts' format: {
						 aString.
						 different }) ]
]

{ #category : 'running' }
TokWrittenComparison >> check: aTokenizer version: aString numbers: ids in: aFolder [

	| contents |
	contents := [ aTokenizer fileStringOfVersion: aString pretty: true ]
		            on: TokFileError
		            do: [ :error |
				            notes add: ('no file of version {1}: {2}' format: {
							             aString.
							             error messageText }).
				            ^ self ].
	self
		check: aTokenizer
		contents: contents
		version: aString
		numbers: ids
		in: aFolder
]

{ #category : 'testing' }
TokWrittenComparison >> isRight [

	^ problems isEmpty
]

{ #category : 'accessing' }
TokWrittenComparison >> notes [
	"Why a file was not written."

	^ notes
]

{ #category : 'accessing' }
TokWrittenComparison >> problems [

	^ problems
]

{ #category : 'running' }
TokWrittenComparison >> readTokenizer [
	"The tokenizer that was given, or that of the model, or that of the encoding of tiktoken when no model has this name."

	| file |
	tokenizer ifNotNil: [ ^ tokenizer ].
	file := folder / 'models' / name / 'tokenizer.json'.
	^ file exists
		  ifTrue: [ TokTokenizer fromFile: file ]
		  ifFalse: [ (TokTiktokenComparison folder: folder name: name) readTokenizer ]
]

{ #category : 'reporting' }
TokWrittenComparison >> report [

	^ String streamContents: [ :out |
			  out << name << ': written and read again, ' << texts size printString << ' texts'.
			  problems do: [ :each | out lf << '  problem: ' << each ].
			  notes do: [ :each | out lf << '  note: ' << each ] ]
]

{ #category : 'running' }
TokWrittenComparison >> run [

	| checked folderOfFiles ids |
	checked := [ self readTokenizer ]
		           on: TokFileError
		           do: [ :error |
				           notes add: 'the library does not read the file: ' , error messageText.
				           ^ self ].
	ids := [ texts collect: [ :each | (checked encode: each) ids asArray ] ]
		       on: TokError
		       do: [ :error |
				       notes add: 'the library does not encode all the texts: ' , error messageText.
				       ^ self ].
	folderOfFiles := self target.
	folderOfFiles ensureCreateDirectory.
	(folderOfFiles / 'ids.jsonl')
		ensureDelete;
		writeStreamDo: [ :out | ids do: [ :each | out nextPutAll: (TokJSONWriter stringOf: each) ] separatedBy: [ out lf ] ].
	#( '2.0' '1.0' ) do: [ :version |
			self
				check: checked
				version: version
				numbers: ids
				in: folderOfFiles ]
]

{ #category : 'initialization' }
TokWrittenComparison >> setFolder: aFileReference name: aString texts: anArray [

	folder := aFileReference.
	name := aString.
	texts := anArray.
	problems := OrderedCollection new.
	notes := OrderedCollection new
]

{ #category : 'accessing' }
TokWrittenComparison >> target [
	"The folder of the written files and of the numbers."

	^ target ifNil: [ folder / 'written' / name ]
]

{ #category : 'accessing' }
TokWrittenComparison >> target: aFileReference [

	target := aFileReference
]

{ #category : 'accessing' }
TokWrittenComparison >> tokenizer: aTokenizer [
	"Check aTokenizer, and not the file of a model."

	tokenizer := aTokenizer
]
