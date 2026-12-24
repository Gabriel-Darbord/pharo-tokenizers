"
I write small files of tokenizers, as the Python library does. The numbers that the tests expect of them come from tokenizers 1.0.0; the places come from tokenizers 0.23.2.
"
Class {
	#name : 'TokTestFiles',
	#superclass : 'Object',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokTestFiles class >> addedToken: aString id: anInteger with: associations [

	| token |
	token := OrderedDictionary new.
	token at: 'id' put: anInteger.
	token at: 'content' put: aString.
	#( 'single_word' 'lstrip' 'rstrip' 'normalized' 'special' ) do: [ :key | token at: key put: false ].
	associations do: [ :each | token at: each key put: each value ].
	^ token
]

{ #category : 'files' }
TokTestFiles class >> bert [
	"Like the file of BERT, but small."

	| strings added |
	strings := #( '[PAD]' '[UNK]' '[CLS]' '[SEP]' '[MASK]' 'the' 'cat' 'sat' '##s' '##ting' 'on' 'mat' '.' ',' 'ete' '日' 'token'
	              '##izer' ).
	added := (1 to: 5) collect: [ :i | self addedToken: (strings at: i) id: i - 1 with: { ('special' -> true) } ].
	^ self
		  file: (self step: 'WordPiece' with: {
					   ('unk_token' -> '[UNK]').
					   ('continuing_subword_prefix' -> '##').
					   ('max_input_chars_per_word' -> 100).
					   ('vocab' -> (self vocabularyOf: strings)) })
		  with: {
				  ('added_tokens' -> added).
				  ('normalizer' -> (self step: 'BertNormalizer' with: {
						    ('clean_text' -> true).
						    ('handle_chinese_chars' -> true).
						    ('strip_accents' -> nil).
						    ('lowercase' -> true) })).
				  ('pre_tokenizer' -> (self step: 'BertPreTokenizer')).
				  ('post_processor' -> (self step: 'BertProcessing' with: {
						    ('sep' -> #( '[SEP]' 3 )).
						    ('cls' -> #( '[CLS]' 2 )) })).
				  ('decoder' -> (self step: 'WordPiece' with: {
						    ('prefix' -> '##').
						    ('cleanup' -> true) })) }
]

{ #category : 'files' }
TokTestFiles class >> byteLevel [
	"Like the file of GPT-2, but small."

	| byteLevel |
	byteLevel := self step: 'ByteLevel' with: {
			             ('add_prefix_space' -> false).
			             ('trim_offsets' -> true).
			             ('use_regex' -> true) }.
	^ self file: self byteLevelModel with: {
			  ('pre_tokenizer' -> byteLevel).
			  ('decoder' -> byteLevel).
			  ('added_tokens' -> { (self addedToken: '<|end|>' id: 112 with: { ('special' -> true) }) }) }
]

{ #category : 'models' }
TokTestFiles class >> byteLevelModel [
	"The bytes of the letters, the space, and some words."

	| strings |
	strings := OrderedCollection withAll: ((33 to: 126) collect: [ :code | (Character value: code) asString ]).
	strings addAll: #( 'Ġ' 'Ċ' 'Ã' '©' 'ð' 'Ł' 'Ļ' 'Ĥ' 'he' 'll' 'hell' 'hello' 'Ġw' 'or' 'Ġwor' 'ld' 'Ġworld' 'Ã©' '<|end|>' ).
	^ self step: 'BPE' with: {
			  ('dropout' -> nil).
			  ('unk_token' -> nil).
			  ('continuing_subword_prefix' -> nil).
			  ('end_of_word_suffix' -> nil).
			  ('fuse_unk' -> false).
			  ('byte_fallback' -> false).
			  ('ignore_merges' -> false).
			  ('vocab' -> (self vocabularyOf: strings)).
			  ('merges' -> #( 'h e' 'l l' 'he ll' 'hell o' 'Ġ w' 'o r' 'Ġw or' 'l d' 'Ġwor ld' 'Ã ©' )) }
]

{ #category : 'files' }
TokTestFiles class >> file: aModel with: associations [
	"The text of a tokenizer.json, with a model and some other steps."

	| root |
	root := OrderedDictionary new.
	root at: 'version' put: '1.0'.
	#( 'truncation' 'padding' 'normalizer' 'pre_tokenizer' 'post_processor' 'decoder' ) do: [ :key | root at: key put: nil ].
	root at: 'added_tokens' put: #(  ).
	root at: 'model' put: aModel.
	associations do: [ :each | root at: each key put: each value ].
	^ STONJSON toString: root
]

{ #category : 'private' }
TokTestFiles class >> step: aType [

	^ self step: aType with: #(  )
]

{ #category : 'private' }
TokTestFiles class >> step: aType with: associations [

	| step |
	step := OrderedDictionary new.
	step at: 'type' put: aType.
	associations do: [ :each | step at: each key put: each value ].
	^ step
]

{ #category : 'files' }
TokTestFiles class >> unigram [
	"Like the file of T5, but small. A byte without a token of its own is unknown."

	| metaspace pieces |
	metaspace := self step: 'Metaspace' with: {
			             ('replacement' -> '▁').
			             ('prepend_scheme' -> 'always').
			             ('split' -> true) }.
	pieces := #( #( '<unk>' 0.0 ) #( '▁' -2.0 ) #( '▁the' -3.0 ) #( 'h' -5.0 ) #( 'e' -5.0 ) #( 't' -5.0 ) #( '▁he' -4.0 )
	             #( 'the' -6.0 ) #( '</s>' 0.0 ) ).
	^ self
		  file: (self step: 'Unigram' with: {
					   ('unk_id' -> 0).
					   ('vocab' -> pieces).
					   ('byte_fallback' -> false) })
		  with: {
				  ('pre_tokenizer' -> metaspace).
				  ('decoder' -> metaspace).
				  ('added_tokens' -> { (self addedToken: '</s>' id: 8 with: { ('special' -> true) }) }) }
]

{ #category : 'private' }
TokTestFiles class >> vocabularyOf: strings [

	| vocabulary |
	vocabulary := OrderedDictionary new.
	strings withIndexDo: [ :each :i | vocabulary at: each put: i - 1 ].
	^ vocabulary
]

{ #category : 'models' }
TokTestFiles class >> wordLevelOf: strings [

	^ self step: 'WordLevel' with: {
			  ('vocab' -> (self vocabularyOf: strings)).
			  ('unk_token' -> strings first) }
]
