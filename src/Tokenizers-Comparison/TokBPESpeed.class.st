"
I measure a BPE training on a large text, for docs/speed.md, with comparison/speed.st. The words are counted once and written to a file. The reference program (comparison/train, binary speed) trains on them, and writes them back in the order of its map. Each design of the Pharo library then trains on them in that order, and must give the same tokens and merges.

	| text words counts |
	text := FileSystem memory / 'text.txt'.
	text writeStreamDo: [ :out | out nextPutAll: 'low lower' ].
	words := FileSystem memory / 'words.jsonl'.
	TokBPESpeed writeWordsOf: text to: words.
	counts := TokBPESpeed countsIn: words. ""an OrderedDictionary('low'->1 'Ġlower'->1)""
	(TokBPESpeed train: TokBPETraining on: counts size: 300) last first size ""261""
"
Class {
	#name : 'TokBPESpeed',
	#superclass : 'Object',
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'running' }
TokBPESpeed class >> countsIn: aFileReference [
	"The words and their counts, in the order of the lines."

	| counts |
	counts := OrderedDictionary new.
	aFileReference binaryReadStreamDo: [ :in |
			[ in atEnd ] whileFalse: [
					| pair |
					pair := (TokJSONReader on: (in upTo: 10)) read.
					counts at: pair first put: pair last ] ].
	^ counts
]

{ #category : 'running' }
TokBPESpeed class >> is: aResult sameAs: aFileReference [
	"Whether the tokens and the merges of aResult are those that the reference program wrote."

	| answer |
	answer := aFileReference binaryReadStreamDo: [ :in | (TokJSONReader on: in upToEnd) read ].
	^ ((answer at: 'vocab') collect: [ :each | each first ] as: Array) = aResult first asArray and: [
		  (answer at: 'merges') asArray = (aResult last collect: [ :each | each asArray ] as: Array) ]
]

{ #category : 'running' }
TokBPESpeed class >> report: aClassName in: aFolder size: anInteger [
	"Train the design aClassName on the words of aFolder, in the order of the reference, and say how long it took and whether its answer is the reference's. comparison/speed.sh calls me."

	| folder counts result |
	folder := aFolder asFileReference.
	counts := self countsIn: folder / 'order.jsonl'.
	Smalltalk garbageCollect.
	result := self train: (self environment at: aClassName asSymbol) on: counts size: anInteger.
	^ '{1}: {2} s, {3}' format: {
			  aClassName.
			  (result first asMilliSeconds / 1000.0 printShowingDecimalPlaces: 1).
			  ((self is: result last sameAs: folder / 'answer.json')
				   ifTrue: [ 'the same tokens and merges as the reference' ]
				   ifFalse: [ 'OTHER TOKENS OR MERGES THAN THE REFERENCE' ]) }
]

{ #category : 'accessing' }
TokBPESpeed class >> tokenizer [
	"The tokenizer of GPT-2, without its model."

	^ TokTokenizer new
		  preTokenizer: TokPreTokenizer gpt2;
		  yourself
]

{ #category : 'running' }
TokBPESpeed class >> train: aTrainingClass on: counts size: anInteger [
	"Answer the time of the training, and its tokens and merges."

	| training result time |
	training := aTrainingClass trainer: (self trainerOfSize: anInteger) counts: counts.
	time := [ result := training run ] timeToRun.
	^ {
		  time.
		  result }
]

{ #category : 'accessing' }
TokBPESpeed class >> trainerOfSize: anInteger [

	^ TokBPETrainer new
		  beByteLevel;
		  vocabularySize: anInteger;
		  yourself
]

{ #category : 'running' }
TokBPESpeed class >> writeWordsIn: aFolder [
	"Count the words of the file text in aFolder into words.jsonl. comparison/speed.sh calls me."

	| folder |
	folder := aFolder asFileReference.
	^ 'Words counted in {1} s' format:
		  { ((self writeWordsOf: folder / 'text' to: folder / 'words.jsonl') asMilliSeconds / 1000.0 printShowingDecimalPlaces: 1) }
]

{ #category : 'running' }
TokBPESpeed class >> writeWordsOf: aFile to: aFileReference [
	"Count the words of a file, written in bytes as GPT-2 does, and write each one with its count as a line [word, count]. Answer the time of the count."

	| counter time |
	counter := TokWordCounter on: self tokenizer.
	time := [ counter addFile: aFile ] timeToRun.
	aFileReference ensureDelete.
	aFileReference binaryWriteStreamDo: [ :bytes |
			| out |
			out := ZnCharacterWriteStream on: bytes encoding: 'utf8'.
			((self trainerOfSize: 0) wordsOf: counter counts) keysAndValuesDo: [ :word :count |
					out
						nextPut: $[;
						nextPutAll: (TokJSONWriter stringOf: word);
						nextPut: $,;
						print: count;
						nextPut: $];
						lf ].
			out flush ].
	^ time
]
