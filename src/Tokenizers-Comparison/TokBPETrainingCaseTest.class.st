"
I check a case of the training comparison with a prefix, without the folder of the comparison. With a prefix, which WordPiece always has, tokenizers 1.0.1 numbers the tokens that carry it in the order of its words, which is the order of a hash map with random seeds: its answer changes from one run to the next. answerLine holds what comparison/train/ answered for caseLine.
"
Class {
	#name : 'TokBPETrainingCaseTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'accessing' }
TokBPETrainingCaseTest >> answer [

	^ (TokJSONReader on: self answerLine utf8Encoded) read
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> answerLine [
	"What comparison/train/ answered for caseLine: three runs with fixed seeds, and six shuffled runs with random seeds, which give four answers."

	^ '{"name":"small-wordpiece","runs":[{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##s","##t"],["##d","##e"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["lowest","new","newest","wide","widest","lower","newer","low","wider"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##o",11],["##w",12],["##e",13],["##s",14],["##t",15],["##i",16],["##d",17],["##r",18],["##we",19],["lo",20],["ne",21],["wi",22],["##st",23],["##de",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##s","##t"],["##d","##e"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["lowest","new","newest","wide","widest","lower","newer","low","wider"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##o",11],["##w",12],["##e",13],["##s",14],["##t",15],["##i",16],["##d",17],["##r",18],["##we",19],["lo",20],["ne",21],["wi",22],["##st",23],["##de",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##s","##t"],["##d","##e"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["lowest","new","newest","wide","widest","lower","newer","low","wider"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##o",11],["##w",12],["##e",13],["##s",14],["##t",15],["##i",16],["##d",17],["##r",18],["##we",19],["lo",20],["ne",21],["wi",22],["##st",23],["##de",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]}],"shuffled":[{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##d","##e"],["##s","##t"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["wider","lower","new","low","newest","lowest","wide","widest","newer"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##i",11],["##d",12],["##e",13],["##r",14],["##o",15],["##w",16],["##s",17],["##t",18],["##we",19],["lo",20],["ne",21],["wi",22],["##de",23],["##st",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##d","##e"],["##s","##t"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["wider","wide","lowest","low","newer","widest","newest","lower","new"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##i",11],["##d",12],["##e",13],["##r",14],["##o",15],["##w",16],["##s",17],["##t",18],["##we",19],["lo",20],["ne",21],["wi",22],["##de",23],["##st",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##d","##e"],["##s","##t"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["wider","low","newer","lower","new","lowest","wide","widest","newest"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##i",11],["##d",12],["##e",13],["##r",14],["##o",15],["##w",16],["##s",17],["##t",18],["##we",19],["lo",20],["ne",21],["wi",22],["##de",23],["##st",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##s","##t"],["##d","##e"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["lowest","widest","newer","wider","new","newest","lower","wide","low"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##o",11],["##w",12],["##e",13],["##s",14],["##t",15],["##i",16],["##d",17],["##r",18],["##we",19],["lo",20],["ne",21],["wi",22],["##st",23],["##de",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##s","##t"],["##d","##e"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["newest","wide","lower","widest","newer","wider","lowest","new","low"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##e",11],["##w",12],["##s",13],["##t",14],["##i",15],["##d",16],["##o",17],["##r",18],["##we",19],["lo",20],["ne",21],["wi",22],["##st",23],["##de",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]},{"merges":[["##w","##e"],["l","##o"],["n","##e"],["w","##i"],["##d","##e"],["##s","##t"],["wi","##de"],["##we","##r"],["##we","##st"],["lo","##w"],["lo","##wer"]],"order":["lower","wider","new","widest","lowest","newer","newest","low","wide"],"vocab":[["[UNK]",0],["d",1],["e",2],["i",3],["l",4],["n",5],["o",6],["r",7],["s",8],["t",9],["w",10],["##o",11],["##w",12],["##e",13],["##r",14],["##i",15],["##d",16],["##s",17],["##t",18],["##we",19],["lo",20],["ne",21],["wi",22],["##de",23],["##st",24],["wide",25],["##wer",26],["##west",27],["low",28],["lower",29]]}]}'
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> caseLine [
	"A line of cases.jsonl: WordPiece on three short texts."

	^ '{"name":"small-wordpiece","trainer":"wordpiece","pipeline":"whitespace","corpus":"small","options":{"vocab_size":30,"special_tokens":["[UNK]"]},"words":[["low",1],["lower",1],["lowest",1],["new",1],["newer",1],["newest",1],["wider",1],["wide",1],["widest",1]]}'
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> caseOf: aCaseLine answer: anAnswerLine [
	"A case of a line of cases.jsonl, with what comparison/train/ answered."

	| answer |
	answer := (TokJSONReader on: anAnswerLine utf8Encoded) read.
	^ (TokTrainingCase json: (TokJSONReader on: aCaseLine utf8Encoded) read runs: (answer at: 'runs'))
		  shuffled: (answer at: 'shuffled');
		  yourself
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> limitAnswerLine [
	"What comparison/train/ answered for limitCaseLine: five runs keep y, and four keep x."

	^ '{"name":"limit-wordpiece","runs":[{"merges":[["a","##b"],["c","##d"],["c","##y"],["cy","##d"]],"order":["cyd","axb","ab","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["y",5],["##y",6],["##d",7],["##b",8],["ab",9],["cd",10],["cy",11],["cyd",12]]},{"merges":[["c","##d"],["a","##b"],["a","##x"],["ax","##b"]],"order":["cyd","axb","ab","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["x",5],["##d",6],["##x",7],["##b",8],["cd",9],["ab",10],["ax",11],["axb",12]]},{"merges":[["a","##b"],["c","##d"],["c","##y"],["cy","##d"]],"order":["cyd","axb","ab","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["y",5],["##y",6],["##d",7],["##b",8],["ab",9],["cd",10],["cy",11],["cyd",12]]}],"shuffled":[{"merges":[["a","##b"],["c","##d"],["c","##y"],["cy","##d"]],"order":["axb","cd","ab","cyd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["y",5],["##b",6],["##d",7],["##y",8],["ab",9],["cd",10],["cy",11],["cyd",12]]},{"merges":[["c","##d"],["a","##b"],["a","##x"],["ax","##b"]],"order":["ab","axb","cyd","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["x",5],["##b",6],["##x",7],["##d",8],["cd",9],["ab",10],["ax",11],["axb",12]]},{"merges":[["a","##b"],["c","##d"],["c","##y"],["cy","##d"]],"order":["ab","cyd","axb","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["y",5],["##b",6],["##y",7],["##d",8],["ab",9],["cd",10],["cy",11],["cyd",12]]},{"merges":[["a","##b"],["c","##d"],["c","##y"],["cy","##d"]],"order":["cyd","axb","ab","cd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["y",5],["##y",6],["##d",7],["##b",8],["ab",9],["cd",10],["cy",11],["cyd",12]]},{"merges":[["c","##d"],["a","##b"],["a","##x"],["ax","##b"]],"order":["ab","axb","cd","cyd"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["x",5],["##b",6],["##x",7],["##d",8],["cd",9],["ab",10],["ax",11],["axb",12]]},{"merges":[["c","##d"],["a","##b"],["a","##x"],["ax","##b"]],"order":["cd","cyd","ab","axb"],"vocab":[["[UNK]",0],["a",1],["b",2],["c",3],["d",4],["x",5],["##d",6],["##b",7],["##x",8],["cd",9],["ab",10],["ax",11],["axb",12]]}]}'
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> limitCaseLine [
	"WordPiece that keeps 5 characters of 6: x and y are both seen once, and the reference keeps either."

	^ '{"name":"limit-wordpiece","trainer":"wordpiece","pipeline":"whitespace","corpus":"limit","options":{"vocab_size":20,"limit_alphabet":5,"special_tokens":["[UNK]"]},"words":[["ab",3],["cd",3],["axb",1],["cyd",1]]}'
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> newCase [

	^ self caseOf: self caseLine answer: self answerLine
]

{ #category : 'tests' }
TokBPETrainingCaseTest >> testFirstTie [
	"ab is the only pair seen 5 times. Then cd and ef are both seen 3 times: the order of the words decides which comes first."

	| training |
	training := TokTieWatchingBPETraining
		            trainer: (TokBPETrainer new
				             vocabularySize: 100;
				             yourself)
		            counts: (OrderedDictionary newFrom: {
					             ('ab' -> 5).
					             ('ef' -> 3).
					             ('cd' -> 3) }).
	self assert: training run last asArray equals: #( #( 'a' 'b' ) #( 'c' 'd' ) #( 'e' 'f' ) ).
	self assert: training untied equals: 1
]

{ #category : 'tests' }
TokBPETrainingCaseTest >> testOwnOrderWithTheRunsOfTheSameAlphabet [
	"Runs that keep x merge c ##d first, as cyd becomes c ##d; runs that keep y, as the Pharo library, merge a ##b first. The order of the Pharo library is compared with the runs that keep y only."

	| case |
	case := self caseOf: self limitCaseLine answer: self limitAnswerLine.
	case runOn: #( 'ab ab ab' 'cd cd cd' 'axb cyd' ).
	self assertEmpty: case problems.
	self
		assertCollection: case notes asArray
		hasSameElements: #( 'the 3 runs of the reference give other answers: compared with the first one'
			   'the reference keeps other characters of equal counts: trained with its alphabet'
			   'with random seeds, as in the Python library, the 6 shuffled runs of the reference give 5 answers: the Pharo library gives each in the order of its run'
			   'in its own order, the Pharo library gives the first 2 merges of 4, before two pairs have the same count, as the 5 runs of the reference of 9 that keep the same characters' )
]

{ #category : 'tests' }
TokBPETrainingCaseTest >> testPlantedFaultInTheOrderOfEqualPairs [
	"A training that merges the larger of two equal pairs first differs from every run."

	| case |
	case := self newCase.
	case trainingClass: TokPlantedTieBPETraining.
	case runOn: self texts.
	self deny: case isRight.
	self assert: (case problems anySatisfy: [ :each | each includesSubstring: 'of shuffled run 6' ])
]

{ #category : 'tests' }
TokBPETrainingCaseTest >> testSameAsEachRun [
	"The Pharo library gives the answer of each run in the order of its words, and in its own order the merges before the first tie."

	| case |
	case := self newCase.
	case runOn: self texts.
	self assertEmpty: case problems.
	self
		assertCollection: case notes asArray
		hasSameElements:
			#( 'with random seeds, as in the Python library, the 6 shuffled runs of the reference give 4 answers: the Pharo library gives each in the order of its run'
			   'in its own order, the Pharo library gives the first 1 merges of 11, before two pairs have the same count, as the 9 runs of the reference of 9 that keep the same characters' )
]

{ #category : 'tests' }
TokBPETrainingCaseTest >> testShuffledRunsOfTheReferenceDiffer [
	"The reference itself gives other numbers, and merges in another order, from one run to the next."

	| shuffled |
	shuffled := self answer at: 'shuffled'.
	self assert: (shuffled collect: [ :each | each at: 'vocab' ] as: Set) size equals: 4.
	self assert: (shuffled collect: [ :each | each at: 'merges' ] as: Set) size equals: 2
]

{ #category : 'accessing' }
TokBPETrainingCaseTest >> texts [

	^ #( 'low lower lowest' 'new newer newest' 'wider wide widest' )
]
