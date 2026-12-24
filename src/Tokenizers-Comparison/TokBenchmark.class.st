"
I measure how long the models of a folder take, on this machine. The script comparison/references.sh fetches the files.

	(TokBenchmark folder: '/tmp/comparison') report

Each line of the report is about a model:

- how long its file takes to read, and how much memory the tokenizer keeps;
- how many tokens in a second encode: and countTokensIn: give for a million characters of the Universal Declaration of Human Rights in all of its languages, and of source code;
- how long encode: takes for a text of 100,000 letters without a space.

A tokenizer is new for each text, so it remembers no word of an earlier one.
"
Class {
	#name : 'TokBenchmark',
	#superclass : 'Object',
	#instVars : [
		'folder'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'instance creation' }
TokBenchmark class >> folder: aFileReferenceOrString [

	^ self new setFolder: aFileReferenceOrString asFileReference
]

{ #category : 'texts' }
TokBenchmark >> code [

	| texts |
	texts := self textsNamed: 'code'.
	^ self cut: (String streamContents: [ :out | texts keys sorted do: [ :key | out << (texts at: key) ] ])
]

{ #category : 'texts' }
TokBenchmark >> cut: aString [

	^ aString first: (aString size min: 1000000)
]

{ #category : 'texts' }
TokBenchmark >> languages [
	"The start of the declaration in each language."

	| texts |
	texts := self textsNamed: 'udhr'.
	^ self cut: (String streamContents: [ :out |
				   texts keys sorted do: [ :key |
						   | text |
						   text := String streamContents: [ :lines | (texts at: key) do: [ :line | lines << line ] separatedBy: [ lines lf ] ].
						   out
							   << (text first: (text size min: 3000));
							   lf ] ])
]

{ #category : 'texts' }
TokBenchmark >> lettersWithoutSpace [

	| random |
	random := Random seed: 37.
	^ (String new: 100000) collect: [ :each | 'etaoinshrdlu' at: (random nextInteger: 12) ]
]

{ #category : 'private' }
TokBenchmark >> memoryInUse [

	Smalltalk garbageCollect.
	^ Smalltalk vm memorySize - Smalltalk vm freeSize
]

{ #category : 'accessing' }
TokBenchmark >> names [
	"The public models. The small files made for one type of step say nothing about speed."

	^ ((folder / 'models') children collect: [ :each | each basename ]) reject: [ :each |
		  #( 'step-' 'broken-' ) anySatisfy: [ :prefix | each beginsWith: prefix ] ]
]

{ #category : 'accessing' }
TokBenchmark >> report [

	^ String streamContents: [ :out |
			  self names sorted do: [ :each |
					  self report: each on: out.
					  out lf ] ]
]

{ #category : 'reporting' }
TokBenchmark >> report: aName on: aStream [

	| tokenizer memory time |
	memory := self memoryInUse.
	time := [ tokenizer := self tokenizerNamed: aName ] timeToRun.
	memory := self memoryInUse - memory.
	aStream << aName << ': ' << tokenizer vocabularySize asStringWithCommas << ' tokens, read in ' << time asMilliSeconds printString
	<< ' ms, ' << (memory / 1048576) rounded printString << ' MB'.
	{
		('languages' -> self languages).
		('code' -> self code) } do: [ :each |
			aStream << '; ' << each key << ' '.
			self reportSpeedOf: aName with: each value on: aStream ].
	tokenizer := self tokenizerNamed: aName.
	time := [ tokenizer encode: self lettersWithoutSpace ] timeToRun.
	aStream << '; without a space ' << time asMilliSeconds printString << ' ms'
]

{ #category : 'reporting' }
TokBenchmark >> reportSpeedOf: aName with: aString on: aStream [

	#( encode: countTokensIn: )
		do: [ :selector |
				| tokenizer count time |
				tokenizer := self tokenizerNamed: aName.
				count := tokenizer countTokensIn: aString.
				tokenizer := self tokenizerNamed: aName.
				time := [ tokenizer perform: selector with: aString ] timeToRun.
				aStream << (count / (time asMilliSeconds max: 1) * 1000) rounded asStringWithCommas << ' tokens/s' ]
		separatedBy: [ aStream << ', count ' ]
]

{ #category : 'private' }
TokBenchmark >> setFolder: aFileReference [

	folder := aFileReference
]

{ #category : 'texts' }
TokBenchmark >> textsNamed: aString [

	^ folder / 'texts' / (aString , '.json') binaryReadStreamDo: [ :in | (TokJSONReader on: in upToEnd) read ]
]

{ #category : 'private' }
TokBenchmark >> tokenizerNamed: aName [

	^ TokTokenizer fromFile: folder / 'models' / aName / 'tokenizer.json'
]
