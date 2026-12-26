"
I test TokWordCounter: the words of collections, of streams and of files, through the steps of a tokenizer.
"
Class {
	#name : 'TokWordCounterTest',
	#superclass : 'TokTrainingTestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'tests' }
TokWordCounterTest >> testAddWordCount [

	| counter |
	counter := TokWordCounter new.
	counter
		addWord: 'a' count: 3;
		addWord: 'a' count: 2.
	self assert: (counter countOf: 'a') equals: 5
]

{ #category : 'tests' }
TokWordCounterTest >> testAddedTokensAreNotCut [
	"As in the Python library, training does not look for the added tokens."

	| tokenizer counter |
	tokenizer := self whitespaceTokenizer.
	tokenizer model: (TokWordLevel vocabulary: (TokVocabulary fromStrings: #( '[UNK]' )) unknown: '[UNK]').
	tokenizer addSpecialToken: '[X]'.
	counter := TokWordCounter on: tokenizer.
	counter addText: 'a[X]b'.
	self assert: counter counts keys asArray equals: #( 'a[X]b' )
]

{ #category : 'tests' }
TokWordCounterTest >> testEmptyText [

	| counter |
	counter := TokWordCounter on: self whitespaceTokenizer.
	counter addTexts: #( '' '   ' ).
	self assertEmpty: counter counts.
	self assert: counter texts equals: 2
]

{ #category : 'tests' }
TokWordCounterTest >> testFileInUTF8 [
	"The bytes are decoded by the library: U+FEFF stays, as in the Python library."

	| file line counter |
	file := FileSystem memory root / 'corpus.txt'.
	line := (self stringOf: #( 16r6E 16r61 16rEF 16rFEFF 16r1F642 )) copyWith: Character lf.
	file binaryWriteStreamDo: [ :out | out nextPutAll: (TokUTF8 bytesOfString: line , 'b') ].
	counter := TokWordCounter new.
	counter addFile: file.
	self assert: counter counts keys asArray equals: {
			line.
			'b' }
]

{ #category : 'tests' }
TokWordCounterTest >> testFiles [

	| root counter |
	root := FileSystem memory root.
	root / 'one.txt' writeStreamDo: [ :out | out nextPutAll: 'the cat' ].
	root / 'two.txt' writeStreamDo: [ :out | out nextPutAll: 'the hat' ].
	counter := TokWordCounter on: self whitespaceTokenizer.
	counter addFiles: {
			(root / 'one.txt').
			(root / 'two.txt') }.
	self assert: counter counts associations asArray equals: {
			('the' -> 2).
			('cat' -> 1).
			('hat' -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testFirstSeenOrder [

	| counter |
	counter := TokWordCounter on: self whitespaceTokenizer.
	counter addTexts: #( 'the cat' 'a hat' 'the hat' ).
	self assert: counter counts keys asArray equals: #( 'the' 'cat' 'a' 'hat' ).
	self assert: (counter countOf: 'the') equals: 2.
	self assert: (counter countOf: 'dog') equals: 0.
	self assert: counter size equals: 4
]

{ #category : 'tests' }
TokWordCounterTest >> testLinesOfAStream [
	"Each line keeps its end, as the Python library reads a file."

	| counter |
	counter := TokWordCounter new.
	counter addLinesOf: (ReadStream on: (String streamContents: [ :out |
					  out
						  nextPutAll: 'a';
						  lf;
						  nextPutAll: 'b';
						  cr;
						  lf;
						  nextPutAll: 'a';
						  lf;
						  nextPutAll: 'c' ])).
	self assert: counter counts associations asArray equals: {
			((String with: $a with: Character lf) -> 2).
			((String with: $b with: Character cr with: Character lf) -> 1).
			('c' -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testLongLinesOfAFile [
	"A line can cross several parts of the file, and a character can cross the end of a part."

	| long split file counter |
	long := (String new: 200000 withAll: $x) copyWith: Character lf.
	split := String streamContents: [ :out |
			         out
				         next: 65535 put: $y;
				         nextPut: (Character value: 16r1F642);
				         nextPut: $z ].
	file := FileSystem memory root / 'corpus.txt'.
	file binaryWriteStreamDo: [ :out |
			out nextPutAll: (TokUTF8 bytesOfString: (String streamContents: [ :text |
							  text
								  nextPutAll: split;
								  lf;
								  nextPutAll: long;
								  nextPut: $a;
								  nextPutAll: long;
								  nextPutAll: split ])) ].
	counter := TokWordCounter new.
	counter addFile: file.
	self assert: counter counts associations asArray equals: {
			((split copyWith: Character lf) -> 1).
			(long -> 1).
			('a' , long -> 1).
			(split -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testLongLinesOfAStream [
	"The stream is read in parts: a line can cross the end of a part."

	| line counter |
	line := (String new: 70000 withAll: $x) copyWith: Character lf.
	counter := TokWordCounter new.
	counter addLinesOf: (ReadStream on: (String streamContents: [ :out |
					  out
						  nextPutAll: line;
						  nextPutAll: line;
						  nextPutAll: 'end' ])).
	self assert: counter counts associations asArray equals: {
			(line -> 2).
			('end' -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testLongWideLinesOfAStream [
	"A line of characters beyond Latin-1 can cross several parts of the stream."

	| line counter |
	line := String streamContents: [ :out |
			        out
				        next: 150000 put: $x;
				        nextPut: (Character value: 16r1F642);
				        lf ].
	counter := TokWordCounter new.
	counter addLinesOf: (ReadStream on: (String streamContents: [ :out |
					  out
						  nextPutAll: line;
						  nextPut: $b;
						  nextPutAll: line ])).
	self assert: counter counts associations asArray equals: {
			(line -> 1).
			('b' , line -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testNormalizerAndPreTokenizer [
	"The words are those that the model would get, as in the Python library."

	| tokenizer counter |
	tokenizer := TokTokenizer new.
	tokenizer
		normalizer: (TokBertNormalizer
				 cleanText: true
				 spaceIdeographs: true
				 stripAccents: nil
				 lowercase: true);
		preTokenizer: TokPreTokenizer bert.
	counter := TokWordCounter on: tokenizer.
	counter addText: 'Hello, World! hello'.
	self assert: counter counts associations asArray equals: {
			('hello' -> 2).
			(',' -> 1).
			('world' -> 1).
			('!' -> 1) }
]

{ #category : 'tests' }
TokWordCounterTest >> testWithoutTokenizer [
	"Each text is one word."

	| counter |
	counter := TokWordCounter new.
	counter addTexts: #( 'a b' 'a b' 'c' ).
	self assert: counter counts associations asArray equals: {
			('a b' -> 2).
			('c' -> 1) }.
	self assert: counter texts equals: 3
]
