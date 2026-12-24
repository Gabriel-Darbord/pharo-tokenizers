"
I turn the content of an older tokenizer.json, of version 1.0, into the content of version 2.0. Almost all the files that models are published with are of version 1.0. The Python library does the same before it reads a file.

What changes:

- Metaspace was one pre-tokenizer. It becomes a piece normalizer, which writes ▁ for spaces, and a split before each ▁.
- ByteLevel was one pre-tokenizer. It becomes a split with the pattern of GPT-2, and an option of the BPE model.
- BertProcessing, RobertaProcessing and the table of special tokens in a TemplateProcessing become one simple form of template.
- A regular expression says for which engine it is written.

The upgrade of a file that has version 2.0 already changes nothing.
"
Class {
	#name : 'TokFileUpgrade',
	#superclass : 'Object',
	#instVars : [
		'root'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'upgrading' }
TokFileUpgrade class >> upgrade: aNode [
	"Change the node of a whole file."

	(self new setRoot: aNode) upgrade
]

{ #category : 'byte level' }
TokFileUpgrade >> beforeByteLevel: aStep model: aModel [
	"Answer a step that cuts the text where aStep cuts the bytes, written with TokByteAlphabet."

	(aStep type = 'Split' and: [ self isPatternOfDigits: (aStep nodeAt: 'pattern') ]) ifTrue: [ ^ aStep members ].
	aStep type = 'Digits' ifTrue: [
			| oneByOne |
			oneByOne := aStep booleanAt: 'individual_digits' default: false.
			(self model: aModel joinsAcrossDigits: oneByOne) ifFalse: [
					^ self splitWith: '[0-9]' behavior: (oneByOne
							   ifTrue: [ 'Isolated' ]
							   ifFalse: [ 'Contiguous' ]) ] ].
	^ aStep signal: ('a step of type {1} after a ByteLevel is not supported' format: { aStep type printString })
]

{ #category : 'private' }
TokFileUpgrade >> checkKeys: isOld [

	| known |
	known := self components , #( 'version' 'truncation' 'padding' 'added_tokens' 'model' ).
	isOld ifFalse: [ known := known , #( 'role_to_token' 'piece_normalizer' ) ].
	root keysDo: [ :key |
		(known includes: key) ifFalse: [ TokFileError signal: ('Unknown key "{1}" in a tokenizer.json.' format: { key }) ] ]
]

{ #category : 'metaspace' }
TokFileUpgrade >> checkMetaspace: aNode [
	"Older files have the key add_prefix_space. It may not say something else than the scheme."

	| scheme |
	scheme := (aNode at: 'prepend_scheme') ifNil: [ 'always' ].
	(#( 'always' 'first' 'never' ) includes: scheme) ifFalse: [
		aNode signal: ('the prepend_scheme {1} is unknown' format: { scheme printString }) ].
	((aNode at: 'add_prefix_space') = false and: [ scheme ~= 'never' ]) ifTrue: [
		aNode signal: 'add_prefix_space does not match the prepend_scheme' ].
	aNode characterAt: 'replacement'.
	aNode at: 'prepend_scheme' put: scheme
]

{ #category : 'metaspace' }
TokFileUpgrade >> checkMetaspacesIn: aDecoder [

	aDecoder type = 'Metaspace' ifTrue: [ ^ self checkMetaspace: aDecoder ].
	aDecoder type = 'Sequence' ifTrue: [ (aDecoder nodesAt: 'decoders') do: [ :each | self checkMetaspacesIn: each ] ]
]

{ #category : 'private' }
TokFileUpgrade >> components [

	^ #( 'normalizer' 'pre_tokenizer' 'post_processor' 'decoder' )
]

{ #category : 'post-processors' }
TokFileUpgrade >> idAt: aKey of: aProcessor [
	"The value is a pair of a token and its number."

	| pair |
	pair := aProcessor arrayAt: aKey.
	^ (pair size = 2 and: [ pair second isInteger ])
		  ifTrue: [ pair second ]
		  ifFalse: [ aProcessor signal: ('the key "{1}" must be a pair of a token and a number' format: { aKey }) ]
]

{ #category : 'byte level' }
TokFileUpgrade >> isPatternOfDigits: aPattern [

	| pattern |
	(aPattern at: 'Regex') isDictionary ifFalse: [ ^ false ].
	pattern := (aPattern nodeAt: 'Regex') stringAt: 'pattern'.
	^ pattern isNotEmpty and: [ (pattern copyReplaceAll: '[0-9]' with: '') isEmpty ]
]

{ #category : 'post-processors' }
TokFileUpgrade >> isPlain: aTemplate [
	"Whether this template adds no token and gives the usual types."

	aTemplate ifNil: [ ^ true ].
	^ (self pieces: (aTemplate at: 'single' ifAbsent: [ nil ]) are: { ('A' -> 0) }) and: [
			  self pieces: (aTemplate at: 'pair' ifAbsent: [ nil ]) are: {
					  ('A' -> 0).
					  ('B' -> 1) } ]
]

{ #category : 'pre-tokenizers' }
TokFileUpgrade >> membersOfPreTokenizer [
	"The pre-tokenizers of the file, one or more."

	| node |
	node := (root nodeOrNilAt: 'pre_tokenizer') ifNil: [ ^ #(  ) ].
	^ node type = 'Sequence'
		  ifTrue: [ node nodesAt: 'pretokenizers' ]
		  ifFalse: [ { node } ]
]

{ #category : 'byte level' }
TokFileUpgrade >> model: aModel joinsAcrossDigits: oneByOne [
	"The alphabet of ByteLevel writes six bytes as signs that Unicode counts as numbers, such as ². They are inside of characters. A Digits step cuts there, and a split of the text cannot. It makes no difference when no token joins what such a cut separates."

	| signs |
	((aModel has: 'continuing_subword_prefix') or: [ aModel has: 'end_of_word_suffix' ]) ifTrue: [ ^ true ].
	signs := #( 16rB2 16rB3 16rB9 16rBC 16rBD 16rBE ).
	(aModel valueAt: 'vocab') strings do: [ :token |
			token overlappingPairsDo: [ :left :right |
					| before after |
					before := signs includes: left asInteger.
					after := signs includes: right asInteger.
					(oneByOne
						 ifTrue: [ before or: [ after ] ]
						 ifFalse: [ before ~= after ]) ifTrue: [ ^ true ] ] ].
	^ false
]

{ #category : 'models' }
TokFileUpgrade >> nameModel: aModel [
	"The oldest files do not say which model they have."

	aModel type ifNotEmpty: [ ^ self ].
	aModel at: 'type' put: ((aModel includesKey: 'merges')
			 ifTrue: [ 'BPE' ]
			 ifFalse: [
					 (aModel includesKey: 'continuing_subword_prefix')
						 ifTrue: [ 'WordPiece' ]
						 ifFalse: [
								 ((aModel at: 'vocab') isNotNil and: [ (aModel at: 'vocab') isList ])
									 ifTrue: [ 'Unigram' ]
									 ifFalse: [ 'WordLevel' ] ] ])
]

{ #category : 'private' }
TokFileUpgrade >> nameSyntaxIn: aValue [
	"Older files are written for Oniguruma."

	aValue isDictionary ifTrue: [
			aValue
				at: 'Regex'
				ifPresent: [ :pattern | pattern isString ifTrue: [ aValue at: 'Regex' put: (self regex: pattern syntax: 'oniguruma') ] ].
			^ aValue valuesDo: [ :each | self nameSyntaxIn: each ] ].
	aValue isArray ifTrue: [ aValue do: [ :each | self nameSyntaxIn: each ] ]
]

{ #category : 'post-processors' }
TokFileUpgrade >> noteTrimmingOf: aProcessor [
	"Version 2.0 has no place for this. It changes the places of tokens and nothing else."

	(#( 'ByteLevel' 'RobertaProcessing' ) includes: aProcessor type) ifFalse: [ ^ self ].
	(aProcessor booleanAt: 'trim_offsets' default: true) ifTrue: [
			root
				at: 'offset_trimmer'
				put: (self step: 'Trimmer' with: { ('add_prefix_space' -> (aProcessor booleanAt: 'add_prefix_space' default: true)) }) ]
]

{ #category : 'post-processors' }
TokFileUpgrade >> pieceAt: aKey put: anObject typeId: anInteger [

	^ OrderedDictionary newFrom: {
			  (aKey -> anObject).
			  ('type_id' -> anInteger) }
]

{ #category : 'post-processors' }
TokFileUpgrade >> pieces: anArray are: associations [

	^ anArray isArray and: [
			  anArray size = associations size and: [
					  (1 to: anArray size) allSatisfy: [ :i |
							  | piece |
							  piece := anArray at: i.
							  piece isDictionary and: [
									  (piece at: 'seq' ifAbsent: [ nil ]) = (associations at: i) key and: [
										  (piece at: 'type_id' ifAbsent: [ 0 ]) = (associations at: i) value ] ] ] ] ]
]

{ #category : 'post-processors' }
TokFileUpgrade >> processorsOf: aNode [

	| processors |
	aNode type = 'Sequence' ifFalse: [ ^ { aNode } ].
	processors := aNode nodesAt: 'processors'.
	processors ifEmpty: [ aNode signal: 'a Sequence without members is not supported' ].
	^ processors flatCollect: [ :each | self processorsOf: each ]
]

{ #category : 'private' }
TokFileUpgrade >> regex: aString syntax: anotherString [

	^ OrderedDictionary newFrom: {
			  ('pattern' -> aString).
			  ('syntax' -> anotherString) }
]

{ #category : 'pre-tokenizers' }
TokFileUpgrade >> sequenceOf: aCollection [

	^ self step: 'Sequence' with: { ('pretokenizers' -> aCollection asArray) }
]

{ #category : 'initialization' }
TokFileUpgrade >> setRoot: aNode [

	root := aNode
]

{ #category : 'metaspace' }
TokFileUpgrade >> splitBefore: aString [

	^ self step: 'Split' with: {
			  ('pattern' -> (OrderedDictionary newFrom: { ('String' -> aString) })).
			  ('behavior' -> 'MergedWithNext').
			  ('invert' -> false) }
]

{ #category : 'byte level' }
TokFileUpgrade >> splitWith: anExpression behavior: aString [

	^ self step: 'Split' with: {
			  ('pattern' -> (OrderedDictionary newFrom: { ('Regex' -> (self regex: anExpression syntax: 'fancy_regex')) })).
			  ('behavior' -> aString) }
]

{ #category : 'private' }
TokFileUpgrade >> step: aType with: associations [
	"The members of a new step."

	^ OrderedDictionary newFrom: { ('type' -> aType) } , associations
]

{ #category : 'post-processors' }
TokFileUpgrade >> templateOf: aProcessor [
	"Answer the members of a TemplateProcessing of version 2.0, or nil."

	| type |
	type := aProcessor type.
	type = 'ByteLevel' ifTrue: [ ^ nil ].
	type = 'BertProcessing' ifTrue: [ ^ self templateOf: aProcessor separators: 1 typeOfSecond: 1 ].
	type = 'RobertaProcessing' ifTrue: [ ^ self templateOf: aProcessor separators: 2 typeOfSecond: 0 ].
	type = 'TemplateProcessing' ifFalse: [ aProcessor signalUnknownType ].
	(aProcessor has: 'special_tokens') ifTrue: [
			| table |
			table := aProcessor nodeAt: 'special_tokens'.
			#( 'single' 'pair' ) do: [ :key |
				aProcessor at: key put: ((aProcessor nodesAt: key) collect: [ :piece | self upgradePiece: piece with: table ]) ].
			aProcessor removeKey: 'special_tokens' ].
	^ aProcessor members
]

{ #category : 'post-processors' }
TokFileUpgrade >> templateOf: aProcessor separators: aNumber typeOfSecond: aTypeId [

	| first separator |
	first := self idAt: 'cls' of: aProcessor.
	separator := self idAt: 'sep' of: aProcessor.
	^ self step: 'TemplateProcessing' with: {
			  ('single' -> {
				   (self pieceAt: 'ids' put: { first } typeId: 0).
				   (self pieceAt: 'seq' put: 'A' typeId: 0).
				   (self pieceAt: 'ids' put: { separator } typeId: 0) }).
			  ('pair' -> {
				   (self pieceAt: 'ids' put: { first } typeId: 0).
				   (self pieceAt: 'seq' put: 'A' typeId: 0).
				   (self pieceAt: 'ids' put: (Array new: aNumber withAll: separator) typeId: 0).
				   (self pieceAt: 'seq' put: 'B' typeId: aTypeId).
				   (self pieceAt: 'ids' put: { separator } typeId: aTypeId) }) }
]

{ #category : 'upgrading' }
TokFileUpgrade >> upgrade [

	| isOld |
	isOld := self version = '1.0'.
	self checkKeys: isOld.
	self components do: [ :key |
			root nodeOrNilAt: key.
			isOld ifTrue: [ self nameSyntaxIn: (root at: key) ] ].
	root at: 'version' put: '2.0'.
	self nameModel: (root nodeAt: 'model').
	self upgradeMetaspace.
	self upgradeByteLevel.
	self upgradePostProcessor.
	(root nodeOrNilAt: 'decoder') ifNotNil: [ :decoder | self checkMetaspacesIn: decoder ]
]

{ #category : 'byte level' }
TokFileUpgrade >> upgradeByteLevel [
	"The model turns text into bytes in version 2.0, after all the pre-tokenizers. So what came after ByteLevel now works on the text itself, and I accept it only when this makes no difference."

	| members place model byteLevel steps addsSpace |
	members := self membersOfPreTokenizer.
	place := members findFirst: [ :each | each type = 'ByteLevel' ].
	place = 0 ifTrue: [ ^ self ].
	model := root nodeAt: 'model'.
	model type = 'BPE' ifFalse: [ model signal: ('a ByteLevel pre-tokenizer needs a BPE model, and not {1}' format: { model type }) ].
	byteLevel := members at: place.
	addsSpace := (byteLevel at: 'add_prefix_space') = true.
	(addsSpace and: [ members size > 1 ]) ifTrue: [
		byteLevel signal: 'a ByteLevel with add_prefix_space is not supported together with other pre-tokenizers' ].
	steps := OrderedCollection new.
	1 to: place - 1 do: [ :i | steps add: (members at: i) members ].
	(byteLevel booleanAt: 'use_regex' default: true) ifTrue: [
		steps add: (self splitWith: TokGPT2Pattern expression behavior: 'Isolated') ].
	place + 1 to: members size do: [ :i | steps add: (self beforeByteLevel: (members at: i) model: model) ].
	root at: 'pre_tokenizer' put: ((root nodeAt: 'pre_tokenizer') type = 'Sequence'
			 ifTrue: [ self sequenceOf: steps ]
			 ifFalse: [ steps ifNotEmpty: [ steps first ] ifEmpty: [ nil ] ]).
	model at: 'byte_level' put: true.
	addsSpace ifTrue: [ root at: 'piece_normalizer' put: (self step: 'PrefixSpace' with: #(  )) ]
]

{ #category : 'metaspace' }
TokFileUpgrade >> upgradeMetaspace [
	"Only a Metaspace that comes first, or after a WhitespaceSplit, has a form in version 2.0. The reader refuses what is left."

	| members afterSplit metaspace rest splits |
	members := self membersOfPreTokenizer.
	afterSplit := members size > 1 and: [ members first type = 'WhitespaceSplit' and: [ members second type = 'Metaspace' ] ].
	afterSplit ifTrue: [ members := members allButFirst ].
	(members isNotEmpty and: [ members first type = 'Metaspace' ]) ifFalse: [ ^ self ].
	metaspace := members first.
	rest := members allButFirst collect: [ :each | each members ].
	self checkMetaspace: metaspace.
	splits := metaspace booleanAt: 'split' default: true.
	(afterSplit and: [ splits not or: [ (metaspace at: 'prepend_scheme') ~= 'always' ] ]) ifTrue: [
		metaspace signal: 'after a WhitespaceSplit, only a Metaspace that splits and has the scheme "always" is supported' ].
	root at: 'piece_normalizer' put: (self step: 'Metaspace' with: {
				 ('replacement' -> (metaspace at: 'replacement')).
				 ('prepend' -> (metaspace at: 'prepend_scheme')).
				 ('whitespace_match' -> (afterSplit
					   ifTrue: [ 'any_unicode' ]
					   ifFalse: [ 'only_space' ])) }).
	splits ifTrue: [ rest := { (self splitBefore: (metaspace at: 'replacement')) } , rest ].
	root at: 'pre_tokenizer' put: (members size = 1
			 ifTrue: [ rest ifNotEmpty: [ rest first ] ifEmpty: [ nil ] ]
			 ifFalse: [ self sequenceOf: rest ])
]

{ #category : 'post-processors' }
TokFileUpgrade >> upgradePiece: aPiece with: aTable [

	| old |
	((aPiece has: 'seq') or: [ aPiece has: 'ids' ]) ifTrue: [ ^ aPiece members ].
	(aPiece has: 'Sequence') ifTrue: [
			old := aPiece nodeAt: 'Sequence'.
			^ self pieceAt: 'seq' put: (old stringAt: 'id') typeId: (old integerAt: 'type_id' default: 0) ].
	(aPiece has: 'SpecialToken') ifFalse: [ aPiece signal: 'a piece is a "Sequence" or a "SpecialToken"' ].
	old := aPiece nodeAt: 'SpecialToken'.
	^ self pieceAt: 'ids' put: ((aTable nodeAt: (old stringAt: 'id')) arrayAt: 'ids') typeId: (old integerAt: 'type_id' default: 0)
]

{ #category : 'post-processors' }
TokFileUpgrade >> upgradePostProcessor [

	| processors adding |
	processors := (root nodeOrNilAt: 'post_processor') ifNil: [ ^ self ] ifNotNil: [ :node | self processorsOf: node ].
	processors do: [ :each | self noteTrimmingOf: each ].
	adding := (processors collect: [ :each | self templateOf: each ]) reject: [ :each | self isPlain: each ].
	adding size > 1 ifTrue: [ TokFileError signal: 'post_processor: only one member of a Sequence can add tokens' ].
	root at: 'post_processor' put: (adding ifNotEmpty: [ adding first ] ifEmpty: [ nil ])
]

{ #category : 'private' }
TokFileUpgrade >> version [

	| version |
	(root includesKey: 'version') ifFalse: [ ^ '1.0' ].
	version := root at: 'version'.
	^ (#( '1.0' '2.0' ) includes: version)
		  ifTrue: [ version ]
		  ifFalse: [
		  TokFileError signal: ('A tokenizer.json of version {1}. I read the versions 1.0 and 2.0.' format: { version printString }) ]
]
