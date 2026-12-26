"
I read a tokenizer.json and answer the TokTokenizer that it describes.

	(TokFileReader on: aByteArray) tokenizer

I read each kind of step that the version 1.0.1 of the Python library knows. For anything else, I signal a TokFileError that names it: a step that is left out in silence would give wrong numbers.

TokFileUpgrade first gives an older file the form of version 2.0, so I know only this one. To read one more kind of step, add its name and the selector that reads it to a method of the protocol 'steps'.
"
Class {
	#name : 'TokFileReader',
	#superclass : 'Object',
	#instVars : [
		'root'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokFileReader class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'options' }
TokFileReader >> addedTokens [

	(root has: 'added_tokens') ifFalse: [ ^ #(  ) ].
	^ (root nodesAt: 'added_tokens') collect: [ :node |
			  node integerAt: 'id'.
			  (TokAddedToken content: (node stringAt: 'content'))
				  isSpecial: (node booleanAt: 'special');
				  isNormalized: (node booleanAt: 'normalized');
				  isSingleWord: (node booleanAt: 'single_word');
				  takesLeft: (node booleanAt: 'lstrip');
				  takesRight: (node booleanAt: 'rstrip');
				  isControl: (node booleanAt: 'control' default: false);
				  yourself ]
]

{ #category : 'pre-tokenizers' }
TokFileReader >> behaviorFrom: aNode [

	| behavior |
	behavior := (aNode stringOrNilAt: 'behavior') ifNil: [ ^ #Isolated ].
	(TokSplitPreTokenizer behaviors includes: behavior) ifFalse: [
		aNode signal: ('the behavior "{1}" is unknown' format: { behavior }) ].
	^ behavior asSymbol
]

{ #category : 'normalizers' }
TokFileReader >> bertNormalizerFrom: aNode [

	(aNode includesKey: 'strip_accents') ifFalse: [ aNode valueAt: 'strip_accents' ].
	^ TokBertNormalizer
		  cleanText: (aNode booleanAt: 'clean_text')
		  spaceIdeographs: (aNode booleanAt: 'handle_chinese_chars')
		  stripAccents: (aNode booleanAt: 'strip_accents' default: nil)
		  lowercase: (aNode booleanAt: 'lowercase')
]

{ #category : 'models' }
TokFileReader >> bpeFrom: aNode [

	| model isByteLevel |
	(aNode has: 'dropout') ifTrue: [
		(aNode at: 'dropout') = 0 ifFalse: [ aNode signal: 'a dropout, which cuts words at random to train a model, is not supported' ] ].
	isByteLevel := aNode booleanAt: 'byte_level' default: false.
	model := TokBPE vocabulary: (self vocabularyFrom: aNode) merges: (aNode valueAt: 'merges').
	isByteLevel ifTrue: [ model beByteLevel ].
	(aNode stringOrNilAt: 'unk_token') ifNotNil: [ :token | model unknown: token ].
	(aNode stringOrNilAt: 'continuing_subword_prefix') ifNotNil: [ :prefix | model prefix: prefix ].
	(aNode stringOrNilAt: 'end_of_word_suffix') ifNotNil: [ :suffix | model suffix: suffix ].
	^ model
		  fusesUnknown: (aNode booleanAt: 'fuse_unk' default: false);
		  byteFallback: (aNode booleanAt: 'byte_fallback' default: false);
		  ignoresMerges: (aNode booleanAt: 'ignore_merges' default: false);
		  prepare;
		  yourself
]

{ #category : 'decoders' }
TokFileReader >> decoderFrom: aNode [

	^ self read: aNode with: self decoderTypes
]

{ #category : 'steps' }
TokFileReader >> decoderTypes [

	^ {
		  ('Sequence'
		   -> [ :node | TokSequenceDecoder withAll: ((node nodesAt: 'decoders') collect: [ :each | self decoderFrom: each ]) ]).
		  ('ByteLevel' -> [ :node | TokByteLevelDecoder new ]).
		  ('ByteFallback' -> [ :node | TokByteFallbackDecoder new ]).
		  ('Fuse' -> [ :node | TokFuseDecoder new ]).
		  ('BPEDecoder' -> [ :node | TokBPEDecoder suffix: (node stringAt: 'suffix') ]).
		  ('WordPiece' -> [ :node | TokWordPieceDecoder prefix: (node stringAt: 'prefix') cleanup: (node booleanAt: 'cleanup') ]).
		  ('Metaspace'
		   -> [ :node | TokMetaspaceDecoder replacement: (node characterAt: 'replacement') scheme: (node stringAt: 'prepend_scheme') ]).
		  ('Replace' -> [ :node | TokReplaceDecoder pattern: (self patternFrom: node) content: (node stringAt: 'content') ]).
		  ('Strip' -> [ :node |
		   TokStripDecoder character: (node characterAt: 'content') start: (node integerAt: 'start') stop: (node integerAt: 'stop') ]).
		  ('CTC' -> [ :node |
			   TokCTCDecoder
				   padding: (node stringAt: 'pad_token')
				   delimiter: (node stringAt: 'word_delimiter_token')
				   cleanup: (node booleanAt: 'cleanup') ]) }
]

{ #category : 'pre-tokenizers' }
TokFileReader >> delimiterSplitFrom: aNode [

	| delimiter |
	delimiter := aNode stringAt: 'delimiter'.
	delimiter ifEmpty: [ aNode signal: 'the delimiter is empty' ].
	^ TokPreTokenizer delimiter: delimiter first
]

{ #category : 'pre-tokenizers' }
TokFileReader >> fixedLengthFrom: aNode [

	^ TokFixedLengthPreTokenizer length: (aNode integerAt: 'length')
]

{ #category : 'normalizers' }
TokFileReader >> metaspaceFrom: aNode [

	| match |
	match := aNode stringAt: 'whitespace_match'.
	(#( 'only_space' 'any_unicode' ) includes: match) ifFalse: [
		aNode signal: ('the whitespace_match "{1}" is unknown' format: { match }) ].
	^ TokMetaspace
		  replacement: (aNode characterAt: 'replacement')
		  scheme: (aNode stringAt: 'prepend')
		  matchingAnyWhitespace: match = 'any_unicode'
]

{ #category : 'models' }
TokFileReader >> model [

	^ self read: (root nodeAt: 'model') with: self modelTypes
]

{ #category : 'steps' }
TokFileReader >> modelTypes [

	^ {
		  ('BPE' -> #bpeFrom:).
		  ('WordPiece' -> #wordPieceFrom:).
		  ('Unigram' -> #unigramFrom:).
		  ('WordLevel' -> #wordLevelFrom:) }
]

{ #category : 'normalizers' }
TokFileReader >> normalizerFrom: aNode [

	^ self read: aNode with: self normalizerTypes
]

{ #category : 'steps' }
TokFileReader >> normalizerTypes [

	^ {
		  ('Sequence'
		   -> [ :node | TokSequenceNormalizer withAll: ((node nodesAt: 'normalizers') collect: [ :each | self normalizerFrom: each ]) ]).
		  ('BertNormalizer' -> #bertNormalizerFrom:).
		  ('Lowercase' -> [ :node | TokLowercaseNormalizer new ]).
		  ('StripAccents' -> [ :node | TokStripAccentsNormalizer new ]).
		  ('NFC' -> [ :node | TokNormalizationForm nfc ]).
		  ('NFD' -> [ :node | TokNormalizationForm nfd ]).
		  ('NFKC' -> [ :node | TokNormalizationForm nfkc ]).
		  ('NFKD' -> [ :node | TokNormalizationForm nfkd ]).
		  ('Nmt' -> [ :node | TokNmtNormalizer new ]).
		  ('ByteLevel' -> [ :node | TokByteLevelNormalizer new ]).
		  ('Strip' -> [ :node | TokStripNormalizer left: (node booleanAt: 'strip_left') right: (node booleanAt: 'strip_right') ]).
		  ('Prepend' -> [ :node | TokPrependNormalizer prefix: (node stringAt: 'prepend') ]).
		  ('Replace' -> [ :node | TokReplaceNormalizer pattern: (self patternFrom: node) content: (node stringAt: 'content') ]).
		  ('Precompiled' -> #precompiledFrom:) }
]

{ #category : 'options' }
TokFileReader >> paddingFrom: aNode [
	"The strategy is the string BatchLongest, or an object with a fixed length."

	| padding |
	padding := TokPadding id: (aNode integerAt: 'pad_id') token: (aNode stringAt: 'pad_token').
	padding
		direction: (aNode stringAt: 'direction');
		typeId: (aNode integerAt: 'pad_type_id');
		multiple: (aNode integerAt: 'pad_to_multiple_of' default: nil).
	(aNode valueAt: 'strategy') = 'BatchLongest' ifFalse: [ padding length: ((aNode nodeAt: 'strategy') integerAt: 'Fixed') ].
	^ padding
]

{ #category : 'patterns' }
TokFileReader >> patternFrom: aNode [
	"A pattern is a string to look for, or a regular expression with the name of its engine."

	| pattern regex syntax |
	pattern := aNode nodeAt: 'pattern'.
	(pattern has: 'String') ifTrue: [ ^ TokPattern string: (pattern stringAt: 'String') ].
	regex := pattern nodeAt: 'Regex'.
	syntax := regex stringAt: 'syntax'.
	(#( 'oniguruma' 'fancy_regex' ) includes: syntax) ifFalse: [ regex signal: ('the syntax "{1}" is unknown' format: { syntax }) ].
	^ TokPattern regex: (regex stringAt: 'pattern') syntax: syntax asSymbol
]

{ #category : 'normalizers' }
TokFileReader >> pieceNormalizerFrom: aNode [

	^ self read: aNode with: self pieceNormalizerTypes
]

{ #category : 'steps' }
TokFileReader >> pieceNormalizerTypes [

	^ {
		  ('Metaspace' -> #metaspaceFrom:).
		  ('PrefixSpace' -> [ :node | TokPrefixSpace new ]) }
]

{ #category : 'pre-tokenizers' }
TokFileReader >> preTokenizerFrom: aNode [
	"A sequence cannot be inside another one."

	aNode type = 'Sequence' ifFalse: [ ^ self read: aNode with: self preTokenizerTypes ].
	^ TokSequencePreTokenizer withAll:
		  ((aNode nodesAt: 'pretokenizers') collect: [ :each | self read: each with: self preTokenizerTypes ])
]

{ #category : 'steps' }
TokFileReader >> preTokenizerTypes [

	^ {
		  ('Whitespace' -> [ :node | TokWhitespacePreTokenizer new ]).
		  ('WhitespaceSplit' -> [ :node | TokPreTokenizer whitespaceSplit ]).
		  ('BertPreTokenizer' -> [ :node | TokPreTokenizer bert ]).
		  ('Punctuation' -> [ :node | TokPreTokenizer punctuationWith: (self behaviorFrom: node) ]).
		  ('Digits' -> [ :node | TokPreTokenizer digitsOneByOne: (node booleanAt: 'individual_digits' default: false) ]).
		  ('UnicodeScripts' -> [ :node | TokScriptsPreTokenizer new ]).
		  ('CharDelimiterSplit' -> #delimiterSplitFrom:).
		  ('FixedLength' -> #fixedLengthFrom:).
		  ('Split' -> [ :node |
			   TokSplitPreTokenizer
				   pattern: (self patternFrom: node)
				   behavior: (self behaviorFrom: node)
				   inverted: (node booleanAt: 'invert' default: false) ]) }
]

{ #category : 'normalizers' }
TokFileReader >> precompiledFrom: aNode [

	| table |
	table := [ (aNode stringAt: 'precompiled_charsmap') base64Decoded ]
		         on: Error , TokError
		         do: [ :error | aNode signal: 'the key "precompiled_charsmap" is not base64' ].
	^ TokPrecompiledNormalizer charsmap: table
]

{ #category : 'private' }
TokFileReader >> read: aNode with: associations [
	"Each association goes from a type to a selector of mine, or to a block."

	| how |
	how := (associations detect: [ :each | each key = aNode type ] ifNone: [ ^ aNode signalUnknownType ]) value.
	^ how isSymbol
		  ifTrue: [ self perform: how with: aNode ]
		  ifFalse: [ how value: aNode ]
]

{ #category : 'post-processors' }
TokFileReader >> sequencesOf: pieces [

	^ pieces collect: [ :each | each sequence ] thenSelect: [ :each | each isNotNil ]
]

{ #category : 'initialization' }
TokFileReader >> setBytes: aByteArray [

	| reader |
	reader := TokJSONReader on: aByteArray.
	reader
		at: 'model.vocab' do: [ :source | TokFileVocabulary readFrom: source ];
		at: 'model.merges' do: [ :source |
				source isAtArray
					ifTrue: [ TokFileMerges readFrom: source ]
					ifFalse: [ source readValue ] ].
	root := TokFileNode name: '' value: reader read.
	TokFileUpgrade upgrade: root
]

{ #category : 'post-processors' }
TokFileReader >> templateFrom: aNode [

	| single pair |
	aNode type = 'TemplateProcessing' ifFalse: [ aNode signalUnknownType ].
	single := (aNode nodesAt: 'single') collect: [ :each | self templatePieceFrom: each ].
	pair := (aNode nodesAt: 'pair') collect: [ :each | self templatePieceFrom: each ].
	(self sequencesOf: single) = #( 0 ) ifFalse: [
		aNode signal: 'the template of a single text must use the text A once, and nothing else' ].
	(self sequencesOf: pair) = #( 0 1 ) ifFalse: [
		aNode signal: 'the template of a pair must use the text A once, and then the text B once' ].
	^ TokTemplate single: single pair: pair
]

{ #category : 'post-processors' }
TokFileReader >> templatePieceFrom: aNode [

	| typeId place |
	typeId := aNode integerAt: 'type_id' default: 0.
	(aNode has: 'ids') ifTrue: [ ^ TokTemplatePiece ids: (aNode arrayAt: 'ids') typeId: typeId ].
	place := #( 'A' 'B' ) indexOf: (aNode stringAt: 'seq').
	place = 0 ifTrue: [ aNode signal: ('the text "{1}" is unknown' format: { (aNode at: 'seq') }) ].
	^ TokTemplatePiece sequence: place - 1 typeId: typeId
]

{ #category : 'accessing' }
TokFileReader >> tokenizer [

	| tokenizer model |
	model := self model.
	tokenizer := TokTokenizer model: model.
	tokenizer
		normalizer: ((root nodeOrNilAt: 'normalizer') ifNotNil: [ :node | self normalizerFrom: node ]);
		pieceNormalizer: ((root nodeOrNilAt: 'piece_normalizer') ifNotNil: [ :node | self pieceNormalizerFrom: node ]);
		preTokenizer: ((root nodeOrNilAt: 'pre_tokenizer') ifNotNil: [ :node | self preTokenizerFrom: node ]);
		decoder: ((root nodeOrNilAt: 'decoder') ifNotNil: [ :node | self decoderFrom: node ]);
		addTokens: self addedTokens;
		truncation: ((root nodeOrNilAt: 'truncation') ifNotNil: [ :node | self truncationFrom: node ]);
		padding: ((root nodeOrNilAt: 'padding') ifNotNil: [ :node | self paddingFrom: node ]);
		trimmer:
			((root nodeOrNilAt: 'offset_trimmer') ifNotNil: [ :node |
					 TokOffsetTrimmer addsPrefixSpace: (node booleanAt: 'add_prefix_space') ]).
	(root nodeOrNilAt: 'role_to_token') ifNotNil: [ :node |
		node keysDo: [ :role | tokenizer role: role token: (node stringAt: role) ] ].
	(root nodeOrNilAt: 'post_processor') ifNotNil: [ :node | tokenizer template: (self templateFrom: node) ].
	^ tokenizer
]

{ #category : 'options' }
TokFileReader >> truncationFrom: aNode [

	^ (TokTruncation length: (aNode integerAt: 'max_length'))
		  strategy: (aNode stringAt: 'strategy');
		  stride: (aNode integerAt: 'stride');
		  direction: ((aNode stringOrNilAt: 'direction') ifNil: [ 'Right' ]);
		  yourself
]

{ #category : 'models' }
TokFileReader >> unigramFrom: aNode [

	| vocabulary |
	vocabulary := aNode valueAt: 'vocab'.
	vocabulary isList ifFalse: [ aNode signal: 'the vocabulary must be a list of pairs of a token and a score' ].
	^ TokUnigram
		  table: vocabulary strings
		  scores: vocabulary numbers
		  unknownId: (aNode integerAt: 'unk_id' default: nil)
		  byteFallback: (aNode booleanAt: 'byte_fallback' default: false)
]

{ #category : 'models' }
TokFileReader >> vocabularyFrom: aNode [

	| vocabulary |
	vocabulary := aNode valueAt: 'vocab'.
	vocabulary isList ifTrue: [ aNode signal: 'the vocabulary must be an object' ].
	^ vocabulary asVocabulary
]

{ #category : 'models' }
TokFileReader >> wordLevelFrom: aNode [

	^ TokWordLevel vocabulary: (self vocabularyFrom: aNode) unknown: (aNode stringAt: 'unk_token')
]

{ #category : 'models' }
TokFileReader >> wordPieceFrom: aNode [

	^ TokWordPiece
		  vocabulary: (self vocabularyFrom: aNode)
		  unknown: (aNode stringAt: 'unk_token')
		  prefix: (aNode stringAt: 'continuing_subword_prefix')
		  longestWord: (aNode integerOrNilAt: 'max_input_chars_per_word')
]
