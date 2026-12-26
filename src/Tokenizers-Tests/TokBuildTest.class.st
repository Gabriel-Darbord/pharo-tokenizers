"
I build tokenizers in Pharo, step by step, and add tokens to tokenizers that exist. A tokenizer built so writes the same file as the one that TokTestFiles writes.

	(TokBuildTest selector: #testBert) run
"
Class {
	#name : 'TokBuildTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokBuildTest >> assertSameAsFile: aSelector [
	"The tokenizer built in Pharo writes the file of TokTestFiles, and gives its numbers."

	| built read |
	built := self perform: aSelector.
	read := TokTokenizer fromString: (TokTestFiles perform: aSelector).
	self assert: built fileString equals: read fileString.
	self texts do: [ :each | self assert: (built encode: each) ids asArray equals: (read encode: each) ids asArray ]
]

{ #category : 'private' }
TokBuildTest >> bert [

	| strings tokenizer |
	strings := #( '[PAD]' '[UNK]' '[CLS]' '[SEP]' '[MASK]' 'the' 'cat' 'sat' '##s' '##ting' 'on' 'mat' '.' ',' 'ete' )
		           asOrderedCollection.
	strings addAll: {
			(self charactersOf: #( 16r65E5 )).
			'token'.
			'##izer' }.
	tokenizer := TokTokenizer model: (TokWordPiece
			              vocabulary: (TokVocabulary fromStrings: strings)
			              unknown: '[UNK]'
			              prefix: '##'
			              longestWord: 100).
	tokenizer
		normalizer: (TokBertNormalizer
				 cleanText: true
				 spaceIdeographs: true
				 stripAccents: nil
				 lowercase: true);
		preTokenizer: TokPreTokenizer bert;
		decoder: (TokWordPieceDecoder prefix: '##' cleanup: true).
	(strings first: 5) do: [ :each | tokenizer addSpecialToken: each ].
	tokenizer templateSingle: '[CLS] $A [SEP]' pair: '[CLS] $A [SEP] $B:1 [SEP]:1'.
	^ tokenizer
]

{ #category : 'private' }
TokBuildTest >> byteLevel [

	| strings model tokenizer space |
	space := self charactersOf: #( 16r120 ).
	strings := (33 to: 126) collect: [ :code | (Character value: code) asString ] as: OrderedCollection.
	strings addAll: (#( 16r120 16r10A 16rC3 16rA9 16rF0 16r141 16r13B 16r124 ) collect: [ :each | self charactersOf: { each } ]).
	strings addAll: {
			'he'.
			'll'.
			'hell'.
			'hello'.
			(space , 'w').
			'or'.
			(space , 'wor').
			'ld'.
			(space , 'world').
			(self charactersOf: #( 16rC3 16rA9 )).
			'<|end|>' }.
	model := TokBPE tokens: strings merges: {
			         #( 'h' 'e' ).
			         #( 'l' 'l' ).
			         #( 'he' 'll' ).
			         #( 'hell' 'o' ).
			         {
				         space.
				         'w' }.
			         #( 'o' 'r' ).
			         {
				         (space , 'w').
				         'or' }.
			         #( 'l' 'd' ).
			         {
				         (space , 'wor').
				         'ld' }.
			         {
				         (self charactersOf: #( 16rC3 )).
				         (self charactersOf: #( 16rA9 )) } }.
	model
		beByteLevel;
		prepare.
	tokenizer := TokTokenizer model: model.
	tokenizer
		preTokenizer: TokPreTokenizer gpt2;
		decoder: TokByteLevelDecoder new;
		addSpecialToken: '<|end|>'.
	^ tokenizer
]

{ #category : 'private' }
TokBuildTest >> charactersOf: codes [

	^ String withAll: (codes collect: [ :each | Character value: each ])
]

{ #category : 'tests' }
TokBuildTest >> testAddTokensToATokenizerThatExists [

	| tokenizer again |
	tokenizer := TokTokenizer fromString: TokTestFiles bert.
	self assert: (tokenizer encode: 'the tokenizer') ids asArray equals: #( 2 5 16 17 3 ).
	tokenizer
		addToken: 'Tokenizer';
		addSpecialToken: '<extra>';
		addToken: 'cat'.
	self assert: (tokenizer idOf: 'tokenizer') equals: 18.
	self assert: (tokenizer idOf: '<extra>') equals: 19.
	self assert: (tokenizer idOf: 'cat') equals: 6.
	self assert: (tokenizer encode: 'the tokenizer<extra>') ids asArray equals: #( 2 5 18 19 3 ).
	self assert: (tokenizer decode: #( 5 18 19 )) equals: 'the tokenizer'.
	again := TokTokenizer fromString: tokenizer fileString.
	self assert: again fileString equals: tokenizer fileString.
	self assert: (again encode: 'the tokenizer<extra>') ids asArray equals: #( 2 5 18 19 3 )
]

{ #category : 'tests' }
TokBuildTest >> testBert [

	self assertSameAsFile: #bert.
	self assert: (self bert encode: 'The cat' with: 'sat') typeIds asArray equals: #( 0 0 0 0 1 1 )
]

{ #category : 'tests' }
TokBuildTest >> testByteLevel [

	self assertSameAsFile: #byteLevel.
	self assert: (self byteLevel encode: 'hello world<|end|>') ids asArray equals: #( 105 110 112 )
]

{ #category : 'tests' }
TokBuildTest >> testTemplate [

	| tokenizer |
	tokenizer := self bert.
	tokenizer templateSingle: '$ [SEP]:2' pair: '$A:1 $B [SEP]'.
	self assert: (tokenizer encode: 'cat') ids asArray equals: #( 6 3 ).
	self assert: (tokenizer encode: 'cat') typeIds asArray equals: #( 0 2 ).
	self assert: (tokenizer encode: 'cat' with: 'mat') typeIds asArray equals: #( 1 0 0 ).
	tokenizer templateSingle: '$1' pair: '$A $B'.
	self assert: (tokenizer encode: 'cat') typeIds asArray equals: #( 1 ).
	self
		should: [ tokenizer templateSingle: '[CLS] $A [NOTHING]' pair: '$A $B' ]
		raise: TokError
		whoseDescriptionIncludes: '''[NOTHING]'''
		description: 'A token that the tokenizer does not have'.
	self should: [ tokenizer templateSingle: '$B' pair: '$A $B' ] raise: TokError.
	self should: [ tokenizer templateSingle: '$A' pair: '$B $A' ] raise: TokError
]

{ #category : 'tests' }
TokBuildTest >> testUnigram [

	self assertSameAsFile: #unigram
]

{ #category : 'private' }
TokBuildTest >> texts [

	^ {
		  ''.
		  'the cat sat on the mat.'.
		  'Hello world, hello.'.
		  'the hat </s> he'.
		  'tokenizer <|end|>'.
		  ('caf' , (self charactersOf: #( 16rE9 ))) }
]

{ #category : 'private' }
TokBuildTest >> unigram [

	| mark tokenizer |
	mark := self charactersOf: #( 16r2581 ).
	tokenizer := TokTokenizer model: (TokUnigram
			              tokens: {
					              '<unk>'.
					              mark.
					              (mark , 'the').
					              'h'.
					              'e'.
					              't'.
					              (mark , 'he').
					              'the'.
					              '</s>' }
			              scores: #( 0.0 -2.0 -3.0 -5.0 -5.0 -5.0 -4.0 -6.0 0.0 )
			              unknownId: 0).
	tokenizer
		metaspace: mark first prepend: 'always';
		addSpecialToken: '</s>'.
	^ tokenizer
]
