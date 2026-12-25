"
I test TokBPETrainer and TokWordPieceTrainer. The tests named after a test of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a) port it, with its inputs and expected answers, from tk-train/src/trainers/bpe, Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokBPETrainerTest',
	#superclass : 'TokTrainingTestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'tests' }
TokBPETrainerTest >> testByteLevel [
	"Bytes, written with the alphabet of ByteLevel, and all 256 of them."

	| tokenizer |
	tokenizer := TokTokenizer new.
	tokenizer
		preTokenizer: TokPreTokenizer gpt2;
		decoder: TokByteLevelDecoder new.
	(TokBPETrainer new
		 beByteLevel;
		 vocabularySize: 300;
		 yourself) train: tokenizer on: {
			('hello h' , (self stringOf: #( 16rE9 ))).
			'hello' }.
	self assert: tokenizer vocabularySize > 256.
	self
		assert: (tokenizer decode: (tokenizer encode: 'hello ' , (self stringOf: #( 16rE9 ))) ids)
		equals: 'hello ' , (self stringOf: #( 16rE9 )).
	self assert: (tokenizer encode: 'hello') tokens asArray equals: #( 'hello' )
]

{ #category : 'tests' }
TokBPETrainerTest >> testInitialAlphabet [

	| trainer result |
	trainer := TokBPETrainer new
		           initialAlphabet: #( $z 'y' );
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'ab' 1 ) )).
	self assert: result first asArray equals: #( 'a' 'b' 'y' 'z' 'ab' )
]

{ #category : 'tests' }
TokBPETrainerTest >> testLimitAlphabet [
	"The least frequent characters are left out, and the words lose them."

	| trainer result |
	trainer := TokBPETrainer new
		           limitAlphabet: 2;
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'aab' 5 ) #( 'c' 1 ) )).
	self assert: result first asArray equals: #( 'a' 'b' 'aa' 'aab' )
]

{ #category : 'tests' }
TokBPETrainerTest >> testMaxTokenLength16 [
	"bpe_test_max_token_length_16 of bpe/mod.rs."

	| trainer result |
	trainer := TokBPETrainer new
		           maxTokenLength: 16;
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: {
				           { 'singlelongtokenwithoutcasechange'. 2 }.
				           { 'singleLongTokenWithCamelCaseChange'. 2 }.
				           { 'Longsingletokenwithpunctu@t!onwithin'. 2 }.
				           { 'Anotherlongsingletokenwithnumberw1th1n'. 2 }.
				           {
					           (self stringOf: #( 16rC9E7 16rC740 16rD55C 16rAE00 16rBB38 16rC790 16rC5F4 16rC9E7 16rC740 16rD55C )).
					           2 }.
				           {
					           (self stringOf:
						            #( 16rAE34 16rD55C 16rAE00 16rBB38 16rC790 16rC5F4 16rAE34 16rD55C 16rAE00 16rBB38 16rC790 16rC5F4 16rAE34
						               16rD55C 16rAE00 16rBB38 )).
					           2 }.
				           {
					           (self stringOf: #( 16r77ED 16r5B57 16r7B26 16r4E32 16r77ED 16r5B57 16r7B26 16r4E32 16r77ED 16r5B57 )).
					           2 }.
				           {
					           (self stringOf:
						            #( 16r957F 16r5B57 16r7B26 16r4E32 16r957F 16r5B57 16r7B26 16r4E32 16r957F 16r5B57 16r7B26 16r4E32 16r957F
						               16r5B57 16r7B26 16r4E32 )).
					           2 }.
				           {
					           (self stringOf: #( 16r77ED 16r3044 16r6587 16r5B57 16r5217 16r77ED 16r3044 16r6587 16r5B57 16r5217 )).
					           2 }.
				           {
					           (self stringOf:
						            #( 16r9577 16r3044 16r6587 16r5B57 16r5217 16r9577 16r3044 16r6587 16r5B57 16r5217 16r9577 16r3044 16r6587
						               16r5B57 16r5217 16r9577 )).
					           2 }.
				           { 'so'. 2 }.
				           { 'GPT-2'. 2 } }).
	result first do: [ :each | self assert: each size <= 16 ]
]

{ #category : 'tests' }
TokBPETrainerTest >> testMaxTokenLengthDirectAssert [
	"bpe_test_max_token_length_direct_assert of bpe/mod.rs."

	| trainer result |
	trainer := TokBPETrainer new
		           maxTokenLength: 2;
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: {
				           { 'sin'. 2 }.
				           { 'Sin'. 2 }.
				           { 'Lon'. 2 }.
				           { 'Ano'. 2 }.
				           {
					           (self stringOf: #( 16rC9E7 16rC740 16rD55C )).
					           2 }.
				           {
					           (self stringOf: #( 16rAE34 16rD55C 16rAE00 )).
					           2 }.
				           {
					           (self stringOf: #( 16r77ED 16r5B57 16r7B26 )).
					           2 }.
				           {
					           (self stringOf: #( 16r957F 16r5B57 16r7B26 )).
					           2 }.
				           {
					           (self stringOf: #( 16r77ED 16r3044 16r6587 )).
					           2 }.
				           {
					           (self stringOf: #( 16r9577 16r3044 16r6587 )).
					           2 }.
				           { 'so'. 2 }.
				           { 'GP'. 2 } }).
	self assert: result first asArray equals: {
			'A'.
			'G'.
			'L'.
			'P'.
			'S'.
			'i'.
			'n'.
			'o'.
			's'.
			(self stringOf: #( 16r3044 )).
			(self stringOf: #( 16r5B57 )).
			(self stringOf: #( 16r6587 )).
			(self stringOf: #( 16r77ED )).
			(self stringOf: #( 16r7B26 )).
			(self stringOf: #( 16r9577 )).
			(self stringOf: #( 16r957F )).
			(self stringOf: #( 16rAE00 )).
			(self stringOf: #( 16rAE34 )).
			(self stringOf: #( 16rC740 )).
			(self stringOf: #( 16rC9E7 )).
			(self stringOf: #( 16rD55C )).
			'in'.
			(self stringOf: #( 16r3044 16r6587 )).
			(self stringOf: #( 16r5B57 16r7B26 )).
			'An'.
			'GP'.
			'Lo'.
			'so'.
			(self stringOf: #( 16rAE34 16rD55C )).
			(self stringOf: #( 16rC740 16rD55C )) }
]

{ #category : 'tests' }
TokBPETrainerTest >> testPrefixAndSuffix [

	| trainer result |
	trainer := TokBPETrainer new
		           prefix: '##';
		           suffix: '</w>';
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'ab' 3 ) )).
	self assert: result first asArray equals: #( 'a' 'b' '##b</w>' 'ab</w>' ).
	self assert: result last asArray equals: #( #( 'a' '##b</w>' ) )
]

{ #category : 'tests' }
TokBPETrainerTest >> testSpecialTokensFirst [

	| trainer result |
	trainer := TokBPETrainer new
		           specialTokens: #( '<s>' 'a' '<s>' );
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'ab' 3 ) )).
	self assert: result first asArray equals: #( '<s>' 'a' 'b' 'ab' )
]

{ #category : 'tests' }
TokBPETrainerTest >> testTrain [
	"test_train of bpe/mod.rs."

	| trainer result |
	trainer := TokBPETrainer new
		           minimumFrequency: 2;
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf:
			           #( #( 'roses' 1 ) #( 'are' 2 ) #( 'red' 1 ) #( 'voilets' 1 ) #( 'blue' 1 ) #( 'BERT' 1 ) #( 'is' 2 ) #( 'big' 1 )
			              #( 'and' 1 ) #( 'so' 1 ) #( 'GPT-2' 1 ) )).
	self
		assert: result first asArray
		equals: #( '-' '2' 'B' 'E' 'G' 'P' 'R' 'T' 'a' 'b' 'd' 'e' 'g' 'i' 'l' 'n' 'o' 'r' 's' 't' 'u' 'v' 're' 'are' 'is' ).
	self assert: result last asArray equals: #( #( 'r' 'e' ) #( 'a' 're' ) #( 'i' 's' ) )
]

{ #category : 'tests' }
TokBPETrainerTest >> testVocabularySize [
	"The alphabet is always there; the merges stop at the size."

	| trainer result |
	trainer := TokBPETrainer new
		           vocabularySize: 3;
		           yourself.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'abc' 2 ) )).
	self assert: result first asArray equals: #( 'a' 'b' 'c' ).
	trainer vocabularySize: 4.
	result := trainer tokensAndMergesOf: (self countsOf: #( #( 'abc' 2 ) )).
	self assert: result first asArray equals: #( 'a' 'b' 'c' 'ab' )
]

{ #category : 'tests' }
TokBPETrainerTest >> testWordMerge [
	"test_merge of bpe/word.rs: the word hello with h 0, e 1, l 2 and o 3, and ll 4."

	| word changes |
	word := TokBPEWord ids: #( 0 1 2 2 3 ).
	changes := OrderedCollection new.
	word
		merge: 2
		with: 2
		into: 4
		maxLength: SmallInteger maxVal
		do: [ :pair :change |
				changes add: {
						(TokBPEWord firstOf: pair).
						(TokBPEWord secondOf: pair).
						change } ].
	self assert: word ids asArray equals: #( 0 1 4 3 ).
	self assert: changes asArray equals: #( #( 1 2 -1 ) #( 1 4 1 ) #( 2 3 -1 ) #( 4 3 1 ) )
]

{ #category : 'tests' }
TokBPETrainerTest >> testWordMergeMaxLength [
	"test_merge_max_length of bpe/word.rs: the new pairs would be longer than 2."

	| word changes |
	word := TokBPEWord ids: #( 0 1 2 2 3 ).
	changes := OrderedCollection new.
	word
		merge: 2
		with: 2
		into: 4
		maxLength: 2
		do: [ :pair :change |
				changes add: {
						(TokBPEWord firstOf: pair).
						(TokBPEWord secondOf: pair).
						change } ].
	self assert: word ids asArray equals: #( 0 1 4 3 ).
	self assert: changes asArray equals: #( #( 1 2 -1 ) #( 2 3 -1 ) )
]

{ #category : 'tests' }
TokBPETrainerTest >> testWordPiece [

	| tokenizer |
	tokenizer := self whitespaceTokenizer.
	(TokWordPieceTrainer new
		 specialTokens: #( '[UNK]' );
		 yourself) train: tokenizer on: #( 'slow lowest' 'lowest' ).
	self assert: (tokenizer encode: 'lowest lows sow x') tokens asArray equals: #( 'lowest' 'low' '##s' 's' '##ow' '[UNK]' )
]
