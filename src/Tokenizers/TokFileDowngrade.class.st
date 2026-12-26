"
I turn the content of a tokenizer.json of version 2.0 into the content of version 1.0, which the Python library wrote up to its version 0.23. I do the reverse of TokFileUpgrade:

- A Metaspace piece normalizer, and the split before ▁ that follows it, become one Metaspace pre-tokenizer.
- The option byte_level of the BPE model, and the split with the pattern of GPT-2, become one ByteLevel pre-tokenizer.
- The template names its special tokens in a table.
- The offset trimmer becomes the option trim_offsets of a ByteLevel post-processor.
- A regular expression is written without the name of its engine. Version 1.0 has Oniguruma only.

Version 1.0 has no place for the roles of tokens, and I leave them out: they change no number. I signal a TokFileError for what version 1.0 cannot say, such as a control token, or a regular expression that only another engine reads.

	TokTokenizer example fileStringOfVersion: '1.0'
"
Class {
	#name : 'TokFileDowngrade',
	#superclass : 'Object',
	#instVars : [
		'root',
		'tokenizer'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'downgrading' }
TokFileDowngrade class >> downgrade: aDictionary of: aTokenizer [
	"Answer the content of version 1.0 for the content of version 2.0 that aTokenizer answers to fileNode. The tokenizer names the special tokens of the template."

	^ self new
		  setRoot: aDictionary tokenizer: aTokenizer;
		  downgrade
]

{ #category : 'added tokens' }
TokFileDowngrade >> addedToken: aDictionary [

	(aDictionary at: 'control') ifTrue: [
		self signal: ('the added token {1} is a control token' format: { (aDictionary at: 'content') printString }) ].
	^ aDictionary copy
		  removeKey: 'control';
		  yourself
]

{ #category : 'steps' }
TokFileDowngrade >> byteLevelAddingSpace: addsSpace usingRegex: usesRegex [

	^ self step: 'ByteLevel' with: {
			  ('add_prefix_space' -> addsSpace).
			  ('trim_offsets' -> true).
			  ('use_regex' -> usesRegex) }
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> byteLevelIn: members [
	"In version 2.0, the model turns the text into bytes after all the pre-tokenizers. In version 1.0, ByteLevel does it, together with the split of GPT-2 when it uses its regular expression. TokFileUpgrade accepts only splits of digits after a ByteLevel, and writes a Digits there as a split for the engine fancy_regex."

	| last addsSpace usesRegex before after |
	last := members size.
	[ last > 0 and: [ self isSplitOfDigits: (members at: last) ] ] whileTrue: [ last := last - 1 ].
	usesRegex := last > 0 and: [ self isSplitOfGPT2: (members at: last) ].
	before := members first: (usesRegex
			           ifTrue: [ last - 1 ]
			           ifFalse: [ last ]).
	after := (members allButFirst: last) collect: [ :each | self digitsOf: each ].
	addsSpace := (root at: 'piece_normalizer') isNotNil and: [ ((root at: 'piece_normalizer') at: 'type') = 'PrefixSpace' ].
	(addsSpace and: [ before isNotEmpty or: [ after isNotEmpty ] ]) ifTrue: [
		self signal: 'a space in front of the text together with other pre-tokenizers than the split of GPT-2' ].
	^ before , { (self byteLevelAddingSpace: addsSpace usingRegex: usesRegex) } , after
]

{ #category : 'steps' }
TokFileDowngrade >> decoder: aDictionary [
	"Version 1.0 has more options for ByteLevel and Metaspace. They change nothing in a decoder."

	| type |
	aDictionary ifNil: [ ^ nil ].
	type := aDictionary at: 'type'.
	type = 'Sequence' ifTrue: [
		^ self step: 'Sequence' with: { ('decoders' -> ((aDictionary at: 'decoders') collect: [ :each | self decoder: each ])) } ].
	type = 'ByteLevel' ifTrue: [ ^ self byteLevelAddingSpace: true usingRegex: true ].
	type = 'Metaspace' ifTrue: [
			^ (self step: aDictionary)
				  at: 'split' put: true;
				  yourself ].
	^ self step: aDictionary
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> digitsOf: aSplit [
	"TokFileUpgrade writes a Digits after a ByteLevel as one of these splits."

	| isolates |
	(((aSplit at: 'pattern') at: 'Regex') = (OrderedDictionary newFrom: {
			  ('pattern' -> '[0-9]').
			  ('syntax' -> 'fancy_regex') }) and: [
		 (#( 'Isolated' 'Contiguous' ) includes: (aSplit at: 'behavior')) and: [ (aSplit at: 'invert' ifAbsent: [ false ]) not ] ])
		ifFalse: [ ^ aSplit ].
	isolates := (aSplit at: 'behavior') = 'Isolated'.
	^ self step: 'Digits' with: { ('individual_digits' -> isolates) }
]

{ #category : 'downgrading' }
TokFileDowngrade >> downgrade [

	| node |
	node := OrderedDictionary new.
	node
		at: 'version' put: '1.0';
		at: 'truncation' put: (root at: 'truncation');
		at: 'padding' put: (root at: 'padding');
		at: 'added_tokens' put: ((root at: 'added_tokens') collect: [ :each | self addedToken: each ]);
		at: 'normalizer' put: (self step: (root at: 'normalizer'));
		at: 'pre_tokenizer' put: self preTokenizer;
		at: 'post_processor' put: self postProcessor;
		at: 'decoder' put: (self decoder: (root at: 'decoder'));
		at: 'model' put: self model.
	^ node
]

{ #category : 'steps' }
TokFileDowngrade >> isPatternOfDigits: aString [
	"TokFileUpgrade writes such a pattern for the engine fancy_regex."

	^ aString isNotEmpty and: [ (aString copyReplaceAll: '[0-9]' with: '') isEmpty ]
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> isSplitBefore: aString in: aStep [

	^ (aStep at: 'type') = 'Split' and: [
			  (aStep at: 'pattern') = (OrderedDictionary newFrom: { ('String' -> aString) }) and: [
				  (aStep at: 'behavior') = 'MergedWithNext' and: [ (aStep at: 'invert' ifAbsent: [ false ]) not ] ] ]
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> isSplitOfDigits: aStep [

	| pattern |
	(aStep at: 'type') = 'Split' ifFalse: [ ^ false ].
	pattern := (aStep at: 'pattern') at: 'Regex' ifAbsent: [ ^ false ].
	^ self isPatternOfDigits: (pattern at: 'pattern')
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> isSplitOfGPT2: aStep [

	(aStep at: 'type') = 'Split' ifFalse: [ ^ false ].
	(aStep at: 'pattern') at: 'Regex' ifPresent: [ :regex |
			^ (regex at: 'pattern') = TokGPT2Pattern expression and: [
				  (aStep at: 'behavior') = 'Isolated' and: [ (aStep at: 'invert' ifAbsent: [ false ]) not ] ] ].
	^ false
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> metaspace: aPiece before: members [
	"The split before each replacement character that follows the piece normalizer is a part of the Metaspace of version 1.0."

	| splits metaspace |
	splits := members isNotEmpty and: [ self isSplitBefore: (aPiece at: 'replacement') in: members first ].
	metaspace := self step: 'Metaspace' with: {
			             ('replacement' -> (aPiece at: 'replacement')).
			             ('prepend_scheme' -> (aPiece at: 'prepend')).
			             ('split' -> splits) }.
	(aPiece at: 'whitespace_match') = 'any_unicode' ifFalse: [
			^ { metaspace } , (splits
				   ifTrue: [ members allButFirst ]
				   ifFalse: [ members ]) ].
	(splits and: [ (aPiece at: 'prepend') = 'always' ]) ifFalse: [
		self signal: 'a Metaspace that cuts at any space, but does not split or not always prepend' ].
	^ {
		  (self step: 'WhitespaceSplit' with: #(  )).
		  metaspace } , members allButFirst
]

{ #category : 'models' }
TokFileDowngrade >> model [
	"The model of version 1.0 has no option byte_level, and BPE has an option dropout."

	| model type node |
	model := root at: 'model'.
	type := model at: 'type'.
	type = 'BPE' ifTrue: [
			node := self step: 'BPE' with: { ('dropout' -> nil) }.
			model keysAndValuesDo: [ :key :value | (#( 'type' 'byte_level' ) includes: key) ifFalse: [ node at: key put: value ] ].
			^ node ].
	type = 'WordLevel' ifTrue: [
			^ self step: 'WordLevel' with: {
					  ('vocab' -> (model at: 'vocab')).
					  ('unk_token' -> (model at: 'unk_token')) } ].
	type = 'WordPiece' ifTrue: [
			node := model copy.
			(node at: 'max_input_chars_per_word') ifNil: [ node at: 'max_input_chars_per_word' put: (2 raisedTo: 64) - 1 ].
			^ node ].
	^ model
]

{ #category : 'post-processors' }
TokFileDowngrade >> nameOf: anId in: aDictionary [
	"The text of the token is its name in the table."

	| name entry |
	name := (tokenizer tokenOf: anId) ifNil: [ self signal: ('the template has the number {1}, which is no token' format: { anId }) ].
	entry := aDictionary at: name ifAbsentPut: [
			         OrderedDictionary newFrom: {
					         ('id' -> name).
					         ('ids' -> { anId }).
					         ('tokens' -> { name }) } ].
	(entry at: 'ids') = { anId } ifFalse: [
		self signal: ('two numbers of the template have the same token {1}' format: { name printString }) ].
	^ name
]

{ #category : 'post-processors' }
TokFileDowngrade >> piece: aKind id: aString typeId: anInteger [

	^ OrderedDictionary newFrom: { (aKind -> (OrderedDictionary newFrom: {
				    ('id' -> aString).
				    ('type_id' -> anInteger) })) }
]

{ #category : 'post-processors' }
TokFileDowngrade >> pieces: anArray table: aDictionary [

	^ Array streamContents: [ :stream |
			  anArray do: [ :piece |
					  | typeId |
					  typeId := piece at: 'type_id' ifAbsent: [ 0 ].
					  (piece includesKey: 'seq')
						  ifTrue: [ stream nextPut: (self piece: 'Sequence' id: (piece at: 'seq') typeId: typeId) ]
						  ifFalse: [
							  (piece at: 'ids') do: [ :id |
								  stream nextPut: (self piece: 'SpecialToken' id: (self nameOf: id in: aDictionary) typeId: typeId) ] ] ] ]
]

{ #category : 'post-processors' }
TokFileDowngrade >> postProcessor [
	"The offset trimmer is the option trim_offsets of a ByteLevel post-processor."

	| processors |
	processors := OrderedCollection new.
	root
		at: 'offset_trimmer'
		ifPresent: [ :trimmer | processors add: (self byteLevelAddingSpace: (trimmer at: 'add_prefix_space') usingRegex: true) ].
	(root at: 'post_processor') ifNotNil: [ :template | processors add: (self template: template) ].
	processors ifEmpty: [ ^ nil ].
	processors size = 1 ifTrue: [ ^ processors first ].
	^ self step: 'Sequence' with: { ('processors' -> processors asArray) }
]

{ #category : 'pre-tokenizers' }
TokFileDowngrade >> preTokenizer [
	"The piece normalizer and the option byte_level of the model become pre-tokenizers."

	| node isSequence members piece isByteLevel |
	node := root at: 'pre_tokenizer'.
	isSequence := node isNotNil and: [ (node at: 'type') = 'Sequence' ].
	members := isSequence
		           ifTrue: [ node at: 'pretokenizers' ]
		           ifFalse: [ node ifNil: [ #(  ) ] ifNotNil: [ { node } ] ].
	piece := root at: 'piece_normalizer'.
	isByteLevel := (root at: 'model') at: 'byte_level' ifAbsent: [ false ].
	(piece isNotNil and: [ (piece at: 'type') = 'Metaspace' ]) ifTrue: [ members := self metaspace: piece before: members ].
	(piece isNotNil and: [ (piece at: 'type') = 'PrefixSpace' and: [ isByteLevel not ] ]) ifTrue: [
		self signal: 'the piece normalizer PrefixSpace without the option byte_level of the model' ].
	isByteLevel ifTrue: [ members := self byteLevelIn: members ].
	members := members collect: [ :each | self step: each ].
	members ifEmpty: [ ^ nil ].
	(members size = 1 and: [ isSequence not ]) ifTrue: [ ^ members first ].
	^ self step: 'Sequence' with: { ('pretokenizers' -> members asArray) }
]

{ #category : 'steps' }
TokFileDowngrade >> regex: aDictionary [
	"Version 1.0 has only the syntax of Oniguruma. I write an expression of fancy_regex when Oniguruma reads it in the same way, or a form of it that Oniguruma reads in the same way."

	| pattern |
	pattern := aDictionary at: 'pattern'.
	(aDictionary at: 'syntax') = 'oniguruma' ifFalse: [
			pattern := (TokScannerPattern onigurumaSpellingOf: pattern) ifNil: [
					           (TokRegexParser readsAlike: pattern) ifFalse: [
							           self signal: ('the regular expression {1} is written for {2}, and Oniguruma reads it in another way' format: {
										            pattern printString.
										            (aDictionary at: 'syntax') }) ].
					           pattern ] ].
	^ OrderedDictionary newFrom: { ('Regex' -> pattern) }
]

{ #category : 'initialization' }
TokFileDowngrade >> setRoot: aDictionary tokenizer: aTokenizer [

	root := aDictionary.
	tokenizer := aTokenizer
]

{ #category : 'private' }
TokFileDowngrade >> signal: aString [

	^ TokFileError signal: ('A tokenizer.json of version 1.0 cannot say this: {1}.' format: { aString })
]

{ #category : 'steps' }
TokFileDowngrade >> step: anObject [
	"Write the regular expressions of a step, and of its members, as version 1.0 does."

	anObject isDictionary ifTrue: [
			| node |
			(anObject at: 'Regex' ifAbsent: [ nil ]) isDictionary ifTrue: [ ^ self regex: (anObject at: 'Regex') ].
			node := OrderedDictionary new.
			anObject keysAndValuesDo: [ :key :value | node at: key put: (self step: value) ].
			^ node ].
	(anObject isArray and: [ anObject isString not ]) ifTrue: [ ^ anObject collect: [ :each | self step: each ] ].
	^ anObject
]

{ #category : 'private' }
TokFileDowngrade >> step: aType with: associations [

	^ OrderedDictionary newFrom: { ('type' -> aType) } , associations
]

{ #category : 'post-processors' }
TokFileDowngrade >> template: aDictionary [
	"Version 1.0 names each special token, and gives the numbers of each name in a table."

	| table |
	table := Dictionary new.
	^ self step: 'TemplateProcessing' with: {
			  ('single' -> (self pieces: (aDictionary at: 'single') table: table)).
			  ('pair' -> (self pieces: (aDictionary at: 'pair') table: table)).
			  ('special_tokens' -> (OrderedDictionary newFrom: (table associations sorted: [ :a :b | a key <= b key ]))) }
]
