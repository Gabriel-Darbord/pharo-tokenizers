"
I train a tokenizer on the source code of this image, and compare it with the tokenizer of GPT-2 on code that was not in the training, for docs/training.md.

The packages are sorted by name, without those of this library. One package in ten is left out of the training; the methods of the others are the texts. The tokenizer is built as the one of GPT-2: its pre-tokenizer, bytes, and 50,257 tokens with <|endoftext|>. Then each method of the packages left out is encoded by both tokenizers.

	| packages |
	packages := TokCodeTraining new packages.
	(packages count: [ :each | TokCodeTraining new isHeldOut: each ]) > 0 ""true""

To run it, with the file of GPT-2 that the comparison fetches:

	TokCodeTraining new reportWith: (TokTokenizer fromFile: '/tmp/comparison/models/gpt2/tokenizer.json')
"
Class {
	#name : 'TokCodeTraining',
	#superclass : 'Object',
	#instVars : [
		'packages',
		'tokenizer',
		'trainingTime'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'running' }
TokCodeTraining >> countsWith: aTokenizer [
	"The number of tokens of each method left out."

	^ self heldOutSources collect: [ :each | aTokenizer countTokensIn: each ]
]

{ #category : 'accessing' }
TokCodeTraining >> heldOutSources [

	^ self sourcesOf: (self packages select: [ :each | self isHeldOut: each ])
]

{ #category : 'accessing' }
TokCodeTraining >> isHeldOut: aPackage [
	"One package in ten is left out of the training."

	^ (self packages indexOf: aPackage) \\ 10 = 0
]

{ #category : 'accessing' }
TokCodeTraining >> packages [
	"The packages of the image, sorted by name, without those of this library."

	^ packages ifNil: [
			  packages := (PackageOrganizer default packages reject: [ :each | each name includesSubstring: 'Tokenizers' ]) sorted: [ :a :b |
				              a name <= b name ] ]
]

{ #category : 'running' }
TokCodeTraining >> reportWith: aGPT2Tokenizer [
	"Train, then compare the tokens of each method left out with those of GPT-2."

	| mine theirs sources fewer |
	sources := self heldOutSources.
	mine := self countsWith: self tokenizer.
	theirs := self countsWith: aGPT2Tokenizer.
	fewer := (1 to: mine size) count: [ :i | (mine at: i) < (theirs at: i) ].
	^ String streamContents: [ :out |
			  out
				  nextPutAll: ('Trained on {1} methods of {2} packages in {3} s.' format: {
								   self trainingSources size.
								   (self packages count: [ :each | (self isHeldOut: each) not ]).
								   (trainingTime asMilliSeconds / 1000.0 printShowingDecimalPlaces: 1) });
				  lf;
				  nextPutAll: ('{1} methods of {2} other packages, tokens per method:' format: {
								   sources size.
								   (self packages count: [ :each | self isHeldOut: each ]) });
				  cr.
			  {
				  ('trained on Pharo' -> mine).
				  ('GPT-2' -> theirs) } do: [ :each |
					  out
						  nextPutAll: ('- {1}: {2} in all, {3} on average, {4} in the middle' format: {
										   each key.
										   (each value inject: 0 into: [ :sum :n | sum + n ]).
										   (each value average printShowingDecimalPlaces: 1).
										   each value median });
						  lf ].
			  out nextPutAll: ('Fewer tokens than GPT-2 for {1} of the {2} methods.' format: {
						   fewer.
						   mine size }) ]
]

{ #category : 'accessing' }
TokCodeTraining >> sourcesOf: aCollectionOfPackages [

	^ Array streamContents: [ :out |
		  aCollectionOfPackages do: [ :each | each methods do: [ :method | out nextPut: method sourceCode ] ] ]
]

{ #category : 'accessing' }
TokCodeTraining >> tokenizer [
	"The tokenizer trained on the code, as the one of GPT-2."

	^ tokenizer ifNil: [
			  tokenizer := TokTokenizer new
				               preTokenizer: TokPreTokenizer gpt2;
				               decoder: TokByteLevelDecoder new;
				               yourself.
			  trainingTime := [
				                  (TokBPETrainer new
					                   beByteLevel;
					                   vocabularySize: 50257;
					                   specialTokens: #( '<|endoftext|>' );
					                   yourself) train: tokenizer on: self trainingSources ] timeToRun.
			  tokenizer ]
]

{ #category : 'accessing' }
TokCodeTraining >> trainingSources [

	^ self sourcesOf: (self packages reject: [ :each | self isHeldOut: each ])
]
