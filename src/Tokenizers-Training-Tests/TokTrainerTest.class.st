"
I test what all trainers share: training a tokenizer on texts, streams and files, the progress, and a clean stop.
"
Class {
	#name : 'TokTrainerTest',
	#superclass : 'TokTrainingTestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'tests' }
TokTrainerTest >> testProgress [

	| trainer stages |
	trainer := TokBPETrainer new.
	stages := Set new.
	trainer progress whenStepDo: [ :stage :current :total | stages add: stage ].
	trainer train: self whitespaceTokenizer on: #( 'low lower lowest' ).
	self assertCollection: stages includesAll: #( 'Count words' 'Tokenize words' 'Count pairs' 'Compute merges' )
]

{ #category : 'tests' }
TokTrainerTest >> testSpecialTokensBecomeAddedTokens [

	| tokenizer |
	tokenizer := self whitespaceTokenizer.
	(TokBPETrainer new
		 specialTokens: #( '<s>' );
		 yourself) train: tokenizer on: #( 'ab ab' ).
	self assert: (tokenizer encode: 'ab<s>ab') tokens asArray equals: #( 'ab' '<s>' 'ab' )
]

{ #category : 'tests' }
TokTrainerTest >> testStop [
	"A stop asked during the training signals TokTrainingStopped, and the tokenizer keeps its model. The next training starts again."

	| trainer tokenizer model |
	tokenizer := self whitespaceTokenizer.
	model := TokWordLevel vocabulary: (TokVocabulary fromStrings: #( '[UNK]' )) unknown: '[UNK]'.
	tokenizer model: model.
	trainer := TokBPETrainer new.
	trainer progress whenStepDo: [ :stage :current :total | stage = 'Compute merges' ifTrue: [ trainer progress stop ] ].
	self should: [ trainer train: tokenizer on: #( 'low lower lowest' 'new newer newest' ) ] raise: TokTrainingStopped.
	self assert: tokenizer model identicalTo: model.
	trainer progress whenStepDo: nil.
	trainer train: tokenizer on: #( 'low' ).
	self deny: tokenizer model identicalTo: model
]

{ #category : 'tests' }
TokTrainerTest >> testStopFromAnotherProcess [
	"The training runs in its own process; this one asks it to stop while it computes the merges."

	| trainer reached resume outcome done |
	trainer := TokBPETrainer new.
	reached := Semaphore new.
	resume := Semaphore new.
	done := Semaphore new.
	trainer progress whenStepDo: [ :stage :current :total |
			stage = 'Compute merges' ifTrue: [
					trainer progress whenStepDo: nil.
					reached signal.
					resume wait ] ].
	[
		outcome := [
			           trainer train: self whitespaceTokenizer on: #( 'low lower lowest' 'new newer newest' ).
			           #finished ]
			           on: TokTrainingStopped
			           do: [ #stopped ].
		done signal ] fork.
	self deny: (reached waitTimeoutMSecs: 10000).
	trainer progress stop.
	resume signal.
	self deny: (done waitTimeoutMSecs: 10000).
	self assert: outcome equals: #stopped
]

{ #category : 'tests' }
TokTrainerTest >> testTrainOnFiles [

	| root tokenizer |
	root := FileSystem memory root.
	root / 'one.txt' writeStreamDo: [ :out | out nextPutAll: 'the cat' ].
	root / 'two.txt' writeStreamDo: [ :out | out nextPutAll: 'the hat' ].
	tokenizer := self whitespaceTokenizer.
	(TokWordLevelTrainer new
		 specialTokens: #( '<unk>' );
		 yourself) train: tokenizer onFiles: {
			(root / 'one.txt').
			(root / 'two.txt') }.
	self assert: (tokenizer encode: 'the hat') tokens asArray equals: #( 'the' 'hat' )
]

{ #category : 'tests' }
TokTrainerTest >> testTrainOnLinesOfAStream [

	| tokenizer |
	tokenizer := self whitespaceTokenizer.
	(TokWordLevelTrainer new
		 specialTokens: #( '<unk>' );
		 yourself) train: tokenizer onLinesOf: (ReadStream on: ('b a' copyWith: Character lf) , 'a').
	self assert: (tokenizer encode: 'a b c') ids asArray equals: #( 1 2 0 )
]

{ #category : 'tests' }
TokTrainerTest >> testTrainWithACounter [

	| counter model |
	counter := TokWordCounter on: self whitespaceTokenizer.
	counter addTexts: #( 'b a a' ).
	model := (TokWordLevelTrainer new
		          specialTokens: #( '<unk>' );
		          yourself) train: counter.
	self assert: (model idOf: 'a') equals: 1
]

{ #category : 'tests' }
TokTrainerTest >> testWrittenAndReadAgain [
	"A trained tokenizer writes its file, and the file gives the same tokenizer."

	| tokenizer again |
	tokenizer := self whitespaceTokenizer.
	(TokBPETrainer new
		 specialTokens: #( '<s>' );
		 yourself) train: tokenizer on: #( 'low lower lowest' 'new newer newest' ).
	#( '1.0' '2.0' ) do: [ :version |
			again := TokTokenizer fromString: (tokenizer fileStringOfVersion: version pretty: false).
			self assert: (again fileStringOfVersion: version pretty: false) equals: (tokenizer fileStringOfVersion: version pretty: false).
			self assert: (again encode: 'lowest newer<s>') ids equals: (tokenizer encode: 'lowest newer<s>') ids ]
]
