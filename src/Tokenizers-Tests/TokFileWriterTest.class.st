"
I test that a tokenizer is written as the Python library writes it, in the versions 1.0 and 2.0, and that reading the file again gives the same tokenizer. The written files of version 1.0 are the ones that tokenizers 0.23.2 writes, byte for byte.
"
Class {
	#name : 'TokFileWriterTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Core',
	#package : 'Tokenizers-Tests',
	#tag : 'Core'
}

{ #category : 'private' }
TokFileWriterTest >> assert: aTokenizer encodesAs: anotherTokenizer [

	self texts do: [ :each |
			| expected actual |
			expected := anotherTokenizer encode: each.
			actual := aTokenizer encode: each.
			self assert: actual ids asArray equals: expected ids asArray.
			self assert: actual typeIds asArray equals: expected typeIds asArray.
			self assert: actual places asArray equals: expected places asArray ]
]

{ #category : 'private' }
TokFileWriterTest >> spell: aFloat style: aSymbol [

	^ String streamContents: [ :out |
			  (TokJSONWriter on: out)
				  floatStyle: aSymbol;
				  write: aFloat ]
]

{ #category : 'private' }
TokFileWriterTest >> split: aString syntax: anotherString [

	^ TokTestFiles step: 'Split' with: {
			  ('pattern' -> { ('Regex' -> (OrderedDictionary newFrom: {
					     ('pattern' -> aString).
					     ('syntax' -> anotherString) })) } asOrderedDictionary).
			  ('behavior' -> 'Isolated').
			  ('invert' -> false) }
]

{ #category : 'tests' }
TokFileWriterTest >> testControlTokenHasNoVersion1 [

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTokenizer example fileString copyReplaceAll: '"control":false' with: '"control":true').
	self assert: (tokenizer addedTokens at: 0) isControl.
	self should: [ tokenizer fileStringOfVersion: '1.0' ] raise: TokFileError
]

{ #category : 'tests' }
TokFileWriterTest >> testDigitsAfterAByteLevelStayThere [

	| file contents |
	file := TokTestFiles
		        file: TokTestFiles byteLevelModel
		        with: { ('pre_tokenizer' -> (TokTestFiles step: 'Sequence' with: { ('pretokenizers' -> {
					           (TokTestFiles step: 'ByteLevel' with: {
							            ('add_prefix_space' -> false).
							            ('trim_offsets' -> true).
							            ('use_regex' -> true) }).
					           (TokTestFiles step: 'Digits' with: { ('individual_digits' -> true) }) }) })) }.
	contents := (TokTokenizer fromString: file) fileStringOfVersion: '1.0'.
	self assert: (contents includesSubstring:
			 '"pre_tokenizer":{"type":"Sequence","pretokenizers":[{"type":"ByteLevel","add_prefix_space":false,"trim_offsets":true,"use_regex":true},{"type":"Digits","individual_digits":true}]}')
]

{ #category : 'tests' }
TokFileWriterTest >> testEscapes [

	| string |
	string := String withAll: {
			          $".
			          $\.
			          Character lf.
			          Character cr.
			          Character tab.
			          Character backspace.
			          Character newPage.
			          (Character value: 1).
			          (Character value: 16r1F).
			          (Character value: 16r7F).
			          (Character value: 233) }.
	self
		assert: (TokJSONWriter stringOf: string)
		equals:
		('"\"\\\n\r\t\b\f\u0001\u001fDE"'
			 copyReplaceAll: 'DE'
			 with: (String with: (Character value: 16r7F) with: (Character value: 233)))
]

{ #category : 'tests' }
TokFileWriterTest >> testFloatsBetweenTwoShortestSpellings [
	"This float is exactly between ...062 and ...063: Rust and ryu take the even digit."

	self assert: (self spell: -944529 / 65536.0 style: #rust) equals: '-14.412368774414062'.
	self assert: (self spell: -944529 / 65536.0 style: #ryu) equals: '-14.412368774414062'
]

{ #category : 'tests' }
TokFileWriterTest >> testFloatsInTheStyleOfRust [
	"Version 2.0 writes no exponent."

	self assert: (self spell: 1.0e22 style: #rust) equals: '10000000000000000000000.0'.
	self assert: (self spell: 1.0e-5 style: #rust) equals: '0.00001'.
	self assert: (self spell: 12.0e-7 style: #rust) equals: '0.0000012'.
	self assert: (self spell: -0.0 style: #rust) equals: '-0.0'.
	self assert: (self spell: 3.0 style: #rust) equals: '3.0'.
	self assert: (self spell: -2.5 style: #rust) equals: '-2.5'
]

{ #category : 'tests' }
TokFileWriterTest >> testFloatsInTheStyleOfRyu [
	"Version 1.0 writes as serde_json."

	self assert: (self spell: 1.0e22 style: #ryu) equals: '1e22'.
	self assert: (self spell: 1.0e16 style: #ryu) equals: '1e16'.
	self assert: (self spell: 1.0e15 style: #ryu) equals: '1000000000000000.0'.
	self assert: (self spell: 1.0e-5 style: #ryu) equals: '0.00001'.
	self assert: (self spell: 12.0e-7 style: #ryu) equals: '1.2e-6'.
	self assert: (self spell: -0.0 style: #ryu) equals: '-0.0'
]

{ #category : 'tests' }
TokFileWriterTest >> testFloatsReadBackAsTheyWere [
	"The reader does as the reference, and reads the shortest spelling of this float one step away. As tokenizers, the writer then tries more and more digits."

	| spelling |
	self deny: (TokJSONReader on: '-10.645340709015727' asByteArray) read equals: -10.645340709015727.
	spelling := self spell: -10.645340709015727 style: #rust.
	self assert: spelling equals: '-1.06453407090157270e1'.
	self assert: (TokJSONReader on: spelling asByteArray) read equals: -10.645340709015727
]

{ #category : 'tests' }
TokFileWriterTest >> testPrettyEmptyValues [
	"As serde_json writes them."

	self
		assert: (String streamContents: [ :out |
					 (TokJSONWriter on: out)
						 bePretty;
						 write: (OrderedDictionary newFrom: {
										  ('a' -> #(  )).
										  ('b' -> OrderedDictionary new).
										  ('c' -> #( 1 2 )) }) ])
		equals: ('{\  "a": [],\  "b": {},\  "c": [\    1,\    2\  ]\}' withCRs copyReplaceAll: String cr with: String lf)
]

{ #category : 'tests' }
TokFileWriterTest >> testPrettyFile [

	| file tokenizer |
	file := FileSystem memory / 'tokenizer.json'.
	tokenizer := TokTokenizer example.
	tokenizer writeFile: file.
	self assert: (file contents lines first: 3) equals: #( '{' '  "version": "2.0",' '  "truncation": null,' ).
	self assert: (TokTokenizer fromFile: file) fileString equals: tokenizer fileString.
	tokenizer writeFile: file version: '1.0'.
	self assert: (file contents lines first: 2) equals: #( '{' '  "version": "1.0",' ).
	self assert: (TokTokenizer fromFile: file) encodesAs: tokenizer
]

{ #category : 'tests' }
TokFileWriterTest >> testReadingAgainGivesTheSameTokenizer [

	self tokenizers do: [ :tokenizer |
			#( '1.0' '2.0' ) do: [ :version |
					| contents again |
					contents := tokenizer fileStringOfVersion: version.
					again := TokTokenizer fromString: contents.
					self assert: (again fileStringOfVersion: version) equals: contents.
					self assert: again encodesAs: tokenizer ] ]
]

{ #category : 'tests' }
TokFileWriterTest >> testRegularExpressionsForAnotherEngine [
	"Version 1.0 has Oniguruma only. In its syntax, \w also takes the superscripts of Latin-1."

	| contents |
	self
		should: [ (self words: { ('pre_tokenizer' -> (self split: '\w+' syntax: 'fancy_regex')) }) fileStringOfVersion: '1.0' ]
		raise: TokFileError.
	contents := (self words: { ('pre_tokenizer' -> (self split: '\s+' syntax: 'fancy_regex')) }) fileStringOfVersion: '1.0'.
	self assert: (contents includesSubstring: '"pattern":{"Regex":"\\s+"}')
]

{ #category : 'tests' }
TokFileWriterTest >> testRolesAreKeptInVersion2 [

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTokenizer example fileString
			              copyReplaceAll: '"role_to_token":null'
			              with: '"role_to_token":{"unk_token":"<unk>","bos_token":"<s>"}').
	self assert: (tokenizer roles at: 'bos_token') equals: '<s>'.
	self assert: (tokenizer fileString includesSubstring: '"role_to_token":{"bos_token":"<s>","unk_token":"<unk>"}').
	self deny: ((tokenizer fileStringOfVersion: '1.0') includesSubstring: 'role')
]

{ #category : 'tests' }
TokFileWriterTest >> testTrimmingOfPlacesIsInVersion1Only [
	"Version 2.0 has no place for it. It changes the places of the tokens, and nothing else."

	| tokenizer |
	tokenizer := TokTokenizer fromString: (TokTestFiles file: TokTestFiles byteLevelModel with: {
				              ('pre_tokenizer' -> (TokTestFiles step: 'ByteLevel' with: {
						                ('add_prefix_space' -> false).
						                ('use_regex' -> true) })).
				              ('post_processor' -> (TokTestFiles step: 'ByteLevel' with: {
						                ('add_prefix_space' -> false).
						                ('trim_offsets' -> true) })) }).
	self assert: ((tokenizer fileNodeOfVersion: '2.0') at: 'post_processor') isNil.
	self deny: ((tokenizer fileNodeOfVersion: '2.0') includesKey: 'offset_trimmer').
	self
		assert: (TokJSONWriter stringOf: ((tokenizer fileNodeOfVersion: '1.0') at: 'post_processor'))
		equals: '{"type":"ByteLevel","add_prefix_space":false,"trim_offsets":true,"use_regex":true}'.
	self assert: (TokTokenizer fromString: (tokenizer fileStringOfVersion: '1.0')) encodesAs: tokenizer
]

{ #category : 'tests' }
TokFileWriterTest >> testUnknownVersion [

	self should: [ TokTokenizer example fileStringOfVersion: '3.0' ] raise: TokFileError
]

{ #category : 'tests' }
TokFileWriterTest >> testVersion1HasAByteLevelPreTokenizer [

	| node |
	node := (TokTokenizer fromString: TokTestFiles byteLevel) fileNodeOfVersion: '1.0'.
	self
		assert: (TokJSONWriter stringOf: (node at: 'pre_tokenizer'))
		equals: '{"type":"ByteLevel","add_prefix_space":false,"trim_offsets":true,"use_regex":true}'.
	self assert: ((node at: 'model') keys first: 3) asArray equals: #( 'type' 'dropout' 'unk_token' ).
	self deny: ((node at: 'model') includesKey: 'byte_level')
]

{ #category : 'tests' }
TokFileWriterTest >> testVersion1HasAMetaspacePreTokenizer [

	| node |
	node := (TokTokenizer fromString: TokTestFiles unigram) fileNodeOfVersion: '1.0'.
	self
		assert: (TokJSONWriter stringOf: (node at: 'pre_tokenizer'))
		equals: ('{"type":"Metaspace","replacement":"R","prepend_scheme":"always","split":true}'
				 copyReplaceAll: 'R'
				 with: (Character value: 16r2581) asString).
	self deny: (node includesKey: 'piece_normalizer')
]

{ #category : 'tests' }
TokFileWriterTest >> testVersion1NamesTheSpecialTokensOfTheTemplate [

	| node |
	node := (TokTokenizer fromString: TokTestFiles bert) fileNodeOfVersion: '1.0'.
	self
		assert: (TokJSONWriter stringOf: (node at: 'post_processor'))
		equals:
		'{"type":"TemplateProcessing","single":[{"SpecialToken":{"id":"[CLS]","type_id":0}},{"Sequence":{"id":"A","type_id":0}},{"SpecialToken":{"id":"[SEP]","type_id":0}}],"pair":[{"SpecialToken":{"id":"[CLS]","type_id":0}},{"Sequence":{"id":"A","type_id":0}},{"SpecialToken":{"id":"[SEP]","type_id":0}},{"Sequence":{"id":"B","type_id":1}},{"SpecialToken":{"id":"[SEP]","type_id":1}}],"special_tokens":{"[CLS]":{"id":"[CLS]","ids":[2],"tokens":["[CLS]"]},"[SEP]":{"id":"[SEP]","ids":[3],"tokens":["[SEP]"]}}}'
]

{ #category : 'tests' }
TokFileWriterTest >> testVersion2HasTheKeysInTheOrderOfThePythonLibrary [

	self assert: (TokTokenizer example fileString beginsWith:
			 '{"version":"2.0","truncation":null,"padding":null,"role_to_token":null,"added_tokens":[{"id":0,"content":"<s>","single_word":false,"lstrip":false,"rstrip":false,"normalized":false,"special":true,"control":false},')
]

{ #category : 'private' }
TokFileWriterTest >> texts [

	^ {
		  'hello world'.
		  'the cat sat on the mat.'.
		  'low lower newest'.
		  'a  b '.
		  ''.
		  ('caf' copyWith: (Character value: 233)) }
]

{ #category : 'private' }
TokFileWriterTest >> tokenizers [
	"Small tokenizers with all the kinds of models but one, and steps of both versions."

	^ { TokTokenizer example }
	  , (#( #bert #byteLevel #unigram ) collect: [ :each | TokTokenizer fromString: (TokTestFiles perform: each) ])
]

{ #category : 'private' }
TokFileWriterTest >> words: associations [
	"A file of version 2.0 with a WordLevel model and these steps."

	^ TokTokenizer fromString:
		  (TokTestFiles file: (TokTestFiles wordLevelOf: #( '?' 'a' 'b' 'ab' )) with: { ('version' -> '2.0') } , associations)
]
