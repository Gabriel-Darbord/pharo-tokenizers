"
I compare the library with the Python library tokenizers. The scripts in the folder comparison of the repository fetch the files of the models and write what Python answers. I read that, do the same work, and count what is not equal.

	(TokComparison folder: '/tmp/comparison' name: 'gpt2') run; report

Two versions of the Python library are my reference. 1.0.0 says which numbers, types, masks and decoded texts are right. It does not give places, words and windows any more, so these come from 0.23.2. When 0.23.2 gives other numbers than 1.0.0 for a text, its places say nothing about mine: I count the text under ""other numbers in 0.23.2"".

A difference that has a known reason is counted under this reason, and docs/comparison.md shows an example of each. Any other difference is a fault of this library until somebody shows that it is not.

For a whole folder, from a command line:

	TokComparison runFolder: '/tmp/comparison'
"
Class {
	#name : 'TokComparison',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'name',
		'tokenizer',
		'checked',
		'differences',
		'examples',
		'cutsInside',
		'explained'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'instance creation' }
TokComparison class >> folder: aFileReferenceOrString name: aString [

	^ self new setFolder: aFileReferenceOrString asFileReference name: aString
]

{ #category : 'running' }
TokComparison class >> namesIn: aFileReferenceOrString [

	| files |
	files := aFileReferenceOrString asFileReference / 'reference' / self newVersion.
	files exists ifFalse: [ ^ #(  ) ].
	^ (files children collect: [ :each | each basenameWithoutExtension ]) sorted
]

{ #category : 'accessing' }
TokComparison class >> newVersion [

	^ '1.0.0'
]

{ #category : 'accessing' }
TokComparison class >> oldVersion [

	^ '0.23.2'
]

{ #category : 'running' }
TokComparison class >> runFolder: aFileReferenceOrString [
	"Compare each model and each encoding of the folder, write a report for each, and answer whether there is no difference."

	^ (self withAllSubclasses collect: [ :each |
		   each runFolder: aFileReferenceOrString names: (each namesIn: aFileReferenceOrString) ]) allSatisfy: [ :each | each ]
]

{ #category : 'running' }
TokComparison class >> runFolder: aFileReferenceOrString names: names [

	^ (names collect: [ :each |
			   | comparison |
			   comparison := self folder: aFileReferenceOrString name: each.
			   comparison run.
			   Stdio stdout
				   nextPutAll: comparison report;
				   lf;
				   flush.
			   comparison isRight ]) allSatisfy: [ :isRight | isRight ]
]

{ #category : 'explaining' }
TokComparison >> anyCharacterOf: aCase satisfies: aBlock [

	^ #( 'text' 'pair' ) anySatisfy: [ :key | (aCase at: key ifAbsent: [ '' ]) anySatisfy: [ :each | aBlock value: each asInteger ] ]
]

{ #category : 'private' }
TokComparison >> check: aKey case: aCase expected: expected actual: actual [

	checked add: aKey.
	expected = actual ifTrue: [ ^ self ].
	(self reasonOf: aKey in: aCase expected: expected)
		ifNil: [
				differences add: aKey.
				self
					keepExample: {
							aCase.
							expected.
							actual }
					of: aKey ]
		ifNotNil: [ :reason |
				explained add: reason.
				self
					keepExample: {
							aCase.
							expected.
							actual }
					of: reason ]
]

{ #category : 'private' }
TokComparison >> compare: anAnswer with: anEncoding of: aCase [

	| places |
	(anAnswer at: 'ids') = anEncoding ids ifFalse: [
			^ self
				  check: self otherNumbers
				  case: aCase
				  expected: (anAnswer at: 'ids')
				  actual: anEncoding ids ].
	places := anEncoding places.
	self
		check: 'places'
		case: aCase
		expected: (anAnswer at: 'starts')
		actual: (places collect: [ :each | each first - 1 ]).
	self
		check: 'places'
		case: aCase
		expected: (anAnswer at: 'stops')
		actual: (places collect: [ :each | each last ]).
	self
		check: 'words'
		case: aCase
		expected: (anAnswer at: 'words')
		actual: anEncoding wordIds.
	(anAnswer includesKey: 'sequences') ifTrue: [ "0.23.2 forgets the text of a token when it cuts."
			self
				check: 'texts'
				case: aCase
				expected: (anAnswer at: 'sequences')
				actual: anEncoding sequenceIds ].
	self
		check: 'special mask'
		case: aCase
		expected: (anAnswer at: 'special')
		actual: anEncoding specialTokensMask
]

{ #category : 'running' }
TokComparison >> compareAll [

	tokenizer := [ TokTokenizer fromFile: folder / 'models' / name / 'tokenizer.json' ]
		             on: TokFileError
		             do: [ :error | error return: error messageText ].
	self linesOf: self class newVersion do: [ :case | self compareNew: case ].
	self linesOf: self class oldVersion do: [ :case | self compareOld: case ]
]

{ #category : 'comparing' }
TokComparison >> compareError: aCase [
	"Python refuses to load the file, or to encode a text."

	(aCase includesKey: 'text') ifFalse: [
			^ self
				  check: 'error'
				  case: aCase
				  expected: true
				  actual: tokenizer isString ].
	self with: aCase do: [
			self
				check: 'error'
				case: aCase
				expected: #error
				actual: ([ (self encodingOf: aCase) ids ]
						 on: TokError
						 do: [ #error ]) ]
]

{ #category : 'comparing' }
TokComparison >> compareNew: aCase [

	(aCase includesKey: 'vocabulary') ifTrue: [ ^ self compareVocabulary: (aCase at: 'vocabulary') ].
	(aCase includesKey: 'error') ifTrue: [ ^ self compareError: aCase ].
	tokenizer isString ifTrue: [
			^ self
				  check: 'error'
				  case: aCase
				  expected: false
				  actual: tokenizer ].
	self with: aCase do: [
			| encoding |
			encoding := self encodingOf: aCase.
			self
				check: 'numbers'
				case: aCase
				expected: (aCase at: 'ids')
				actual: encoding ids.
			self
				check: 'types'
				case: aCase
				expected: (aCase at: 'types')
				actual: encoding typeIds.
			self
				check: 'mask'
				case: aCase
				expected: (aCase at: 'mask')
				actual: encoding attentionMask ].
	(aCase includesKey: 'decoded') ifTrue: [ ^ self compareText: aCase ].
	aCase at: 'crash' ifPresent: [ :message |
			self
				check: 'decoded'
				case: aCase
				expected: message
				actual: (tokenizer decode: (aCase at: 'ids')) ]
]

{ #category : 'comparing' }
TokComparison >> compareOld: aCase [

	tokenizer isString ifTrue: [ ^ self ].
	(aCase includesKey: 'ids') ifTrue: [ self with: aCase do: [ self compare: aCase with: (self encodingOf: aCase) of: aCase ] ].
	(aCase includesKey: 'windows') ifTrue: [ self with: aCase do: [ self compareWindows: aCase ] ].
	((aCase includesKey: 'error') and: [ aCase includesKey: 'stride' ]) ifTrue: [
			self with: aCase do: [
					self
						check: 'windows'
						case: aCase
						expected: #error
						actual: ([ (self encodingOf: aCase) ids ]
								 on: TokError
								 do: [ #error ]) ] ]
]

{ #category : 'comparing' }
TokComparison >> compareSteps: steps with: anArray of: aCase [
	"Python gives a message in place of the step that failed."

	self
		check: 'stream'
		case: aCase
		expected: (steps collect: [ :each |
					 each isDictionary
						 ifTrue: [ #error ]
						 ifFalse: [ each ] ])
		actual: anArray
]

{ #category : 'comparing' }
TokComparison >> compareText: aCase [

	| ids |
	ids := aCase at: 'ids'.
	self
		check: 'decoded'
		case: aCase
		expected: (aCase at: 'decoded')
		actual: (tokenizer decode: ids).
	self
		check: 'decoded'
		case: aCase
		expected: (aCase at: 'all')
		actual: (tokenizer decode: ids skipSpecialTokens: false).
	self compareSteps: (aCase at: 'steps') with: (self stepsOf: ids skippingSpecialTokens: true) of: aCase.
	self compareSteps: (aCase at: 'all steps') with: (self stepsOf: ids skippingSpecialTokens: false) of: aCase.
	(tokenizer truncation isNil and: [ tokenizer padding isNil ]) ifTrue: [
			self
				check: 'count'
				case: aCase
				expected: ids size
				actual: (tokenizer countTokensIn: (aCase at: 'text')) ]
]

{ #category : 'comparing' }
TokComparison >> compareVocabulary: aFileVocabulary [
	"An added token that the byte alphabet cannot write is there twice in Python: with its text, and with the bytes of its text in this alphabet. I leave the second one out."

	| strings numbers index isPlain |
	tokenizer isString ifTrue: [
			^ self
				  check: 'error'
				  case: nil
				  expected: false
				  actual: tokenizer ].
	strings := aFileVocabulary strings.
	numbers := aFileVocabulary numbers.
	index := 0.
	isPlain := true.
	strings do: [ :token |
			| id |
			id := numbers at: (index := index + 1).
			(self isSecondSpelling: token of: id)
				ifTrue: [ isPlain := false ]
				ifFalse: [
						self
							check: 'vocabulary'
							case: token
							expected: id
							actual: (tokenizer idOf: token).
						self
							check: 'vocabulary'
							case: id
							expected: token
							actual: (tokenizer tokenOf: id) ] ].
	isPlain ifTrue: [
			self
				check: 'vocabulary'
				case: 'size'
				expected: strings size
				actual: tokenizer vocabularySize ]
]

{ #category : 'comparing' }
TokComparison >> compareWindows: aCase [

	| encoding windows expected |
	(self wholeOf: aCase) = (aCase at: 'whole') ifFalse: [
			^ self
				  check: self otherNumbers
				  case: aCase
				  expected: (aCase at: 'whole')
				  actual: (self wholeOf: aCase) ].
	expected := aCase at: 'windows'.
	tokenizer padding: nil.
	encoding := [ self encodingOf: aCase ]
		            on: TokError
		            do: [ :error |
				            ^ self
					              check: 'windows'
					              case: aCase
					              expected: expected size
					              actual: error messageText ].
	windows := { encoding } , encoding overflowing.
	self
		check: 'windows'
		case: aCase
		expected: (expected collect: [ :each | each at: 'ids' ])
		actual: (windows collect: [ :each | each ids ]).
	windows size = expected size ifTrue: [ windows with: expected do: [ :window :each | self compare: each with: window of: aCase ] ]
]

{ #category : 'explaining' }
TokComparison >> cutsInsideCharacters [
	"Whether the file has another pre-tokenizer after ByteLevel. 0.23.2 gives it the bytes, and 1.0.0 the text."

	| reader |
	^ cutsInside ifNil: [
			  reader := TokJSONReader on: (folder / 'models' / name / 'tokenizer.json' binaryReadStreamDo: [ :in | in upToEnd ]).
			  cutsInside := (reader read at: 'pre_tokenizer' ifAbsent: [ nil ]) ifNil: [ false ] ifNotNil: [ :step |
					                | types |
					                types := (step at: 'pretokenizers' ifAbsent: [ #(  ) ]) collect: [ :each | each at: 'type' ].
					                (types indexOf: 'ByteLevel') between: 1 and: types size - 1 ] ]
]

{ #category : 'accessing' }
TokComparison >> differences [
	"The number of cases that differ without a known reason, for each thing that was compared."

	^ differences
]

{ #category : 'comparing' }
TokComparison >> encodingOf: aCase [
	"The options are the ones of reference.py."

	| texts |
	texts := (aCase includesKey: 'pair')
		         ifTrue: [
				         {
					         (aCase at: 'text').
					         (aCase at: 'pair') } ]
		         ifFalse: [ { (aCase at: 'text') } ].
	(aCase includesKey: 'length') ifTrue: [
			tokenizer truncation: ((TokTruncation length: (aCase at: 'length'))
					 direction: (aCase at: 'cut');
					 stride: (aCase at: 'stride' ifAbsent: [ 0 ]);
					 strategy: (aCase at: 'strategy' ifAbsent: [ 'LongestFirst' ]);
					 yourself) ].
	(aCase includesKey: 'pad') ifTrue: [
			tokenizer padding: ((TokPadding id: 3 token: 'x')
					 typeId: 1;
					 direction: (aCase at: 'pad');
					 length: (aCase at: 'to' ifAbsent: [ nil ]);
					 multiple: (aCase at: 'multiple' ifAbsent: [ nil ]);
					 yourself) ].
	tokenizer encodesSpecialTokens: (aCase includesKey: 'raw').
	^ tokenizer encodeTexts: texts specialTokens: (aCase includesKey: 'plain') not
]

{ #category : 'accessing' }
TokComparison >> examples [
	"The first differences: for each thing, arrays of the case, of what Python says and of what I say."

	^ examples
]

{ #category : 'accessing' }
TokComparison >> explained [
	"The number of cases that differ for a reason that is known, for each reason."

	^ explained
]

{ #category : 'explaining' }
TokComparison >> hasPosixClasses [
	"Whether the file cuts with an expression such as [[:alpha:]]+."

	| step |
	step := tokenizer preTokenizer.
	^ (step isKindOf: TokSplitPreTokenizer) and: [
		  (step pattern isKindOf: TokRegexPattern) and: [ step pattern expression includesSubstring: '[:' ] ]
]

{ #category : 'private' }
TokComparison >> isNewDigit: aCodePoint [
	"The numbers that Unicode 18 added."

	^ aCodePoint = 16r1246F or: [ (aCodePoint between: 16r12475 and: 16r1247F) or: [ aCodePoint between: 16r12550 and: 16r12686 ] ]
]

{ #category : 'explaining' }
TokComparison >> isNewMark: aCodePoint [

	^ (TokUnicode combiningClasses at: aCodePoint) ~= 0 and: [ (TokUnicode isBertAccent: aCodePoint) not ]
]

{ #category : 'explaining' }
TokComparison >> isRemovedByTable: aCodePoint [

	^ self normalizers anySatisfy: [ :each |
		  (each isKindOf: TokPrecompiledNormalizer) and: [ (each normalizeString: (Character value: aCodePoint) asString) isEmpty ] ]
]

{ #category : 'accessing' }
TokComparison >> isRight [

	^ differences isEmpty
]

{ #category : 'private' }
TokComparison >> isSecondSpelling: aToken of: anId [
	"get_vocab() lists some added tokens twice, or only with a text that token_to_id() does not know: a token outside the alphabet of the bytes, and a token whose text the normalizers change."

	| text |
	text := (tokenizer addedTokens textOf: anId) ifNil: [ ^ false ].
	text = aToken ifTrue: [ ^ false ].
	^ (tokenizer model isByteLevel and: [ (tokenizer model tokenOf: anId) = aToken ]) or: [
		  (tokenizer addedTokens idOf: aToken) = anId and: [ (tokenizer addedTokens idOfText: text) = anId ] ]
]

{ #category : 'private' }
TokComparison >> isWithoutToken: aCodePoint [
	"Whether a model without an unknown token drops this character."

	| character |
	character := (Character value: aCodePoint) asString.
	^ tokenizer model isByteLevel
		  ifTrue: [
				  (TokUTF8 bytesOfString: character) anySatisfy: [ :byte |
					  (tokenizer model idOf: (TokByteAlphabet stringOf: (ByteArray with: byte))) isNil ] ]
		  ifFalse: [ (tokenizer model isKindOf: TokBPE) and: [ (tokenizer encodeWithoutSpecialTokens: character) ids isEmpty ] ]
]

{ #category : 'private' }
TokComparison >> keepExample: anArray of: aString [

	(examples at: aString ifAbsentPut: [ OrderedCollection new ]) in: [ :kept | kept size < 200 ifTrue: [ kept add: anArray ] ]
]

{ #category : 'running' }
TokComparison >> linesOf: aVersion do: aBlock [

	| file |
	file := folder / 'reference' / aVersion / (name , '.jsonl').
	file exists ifFalse: [ ^ self ].
	file binaryReadStreamDo: [ :in |
			| lines |
			lines := ZnBufferedReadStream on: in.
			[ lines atEnd ] whileFalse: [
					| line reader |
					line := lines upTo: 10.
					reader := TokJSONReader on: line.
					reader at: 'vocabulary' do: [ :source | TokFileVocabulary readFrom: source ].
					aBlock value: reader read ] ]
]

{ #category : 'explaining' }
TokComparison >> normalizers [

	| normalizer |
	normalizer := tokenizer normalizer ifNil: [ ^ #(  ) ].
	^ (normalizer isKindOf: TokSequenceNormalizer)
		  ifTrue: [ normalizer steps ]
		  ifFalse: [ { normalizer } ]
]

{ #category : 'accessing' }
TokComparison >> otherNumbers [

	^ 'other numbers in 0.23.2'
]

{ #category : 'private' }
TokComparison >> reasonOf: aKey in: aCase expected: anAnswer [
	"Why Python is wrong about this case, or nil. docs/comparison.md has an example of each reason."

	(aCase isDictionary not or: [ tokenizer isString ]) ifTrue: [ ^ nil ].
	aKey = self otherNumbers ifTrue: [ ^ aKey ].
	aKey = 'words' ifTrue: [ ^ self reasonOfWordsIn: aCase ].
	aKey = 'places' ifTrue: [ ^ self reasonOfPlacesIn: aCase ].
	(aCase includesKey: 'crash') ifTrue: [ ^ 'crash of the decoder Strip in 1.0.0' ].
	^ nil
]

{ #category : 'private' }
TokComparison >> reasonOfNewCharactersIn: aCase [
	"0.23.2 has older tables for some steps, and so other words."

	(self anyCharacterOf: aCase satisfies: [ :code | (TokUnicode isPunctuation: code) ~= (TokUnicode isOldPunctuation: code) ])
		ifTrue: [ ^ 'words not cut by 0.23.2 at punctuation that is too new for it' ].
	(self anyCharacterOf: aCase satisfies: [ :code | self isNewDigit: code ]) ifTrue: [
		^ 'words not cut by 0.23.2 at numbers that are too new for it' ].
	^ nil
]

{ #category : 'private' }
TokComparison >> reasonOfPlacesIn: aCase [

	(self anyCharacterOf: aCase satisfies: [ :code | self isWithoutToken: code ]) ifTrue: [
		^ 'places moved by 0.23.2 after a character without a token' ].
	(self anyCharacterOf: aCase satisfies: [ :code | self isRemovedByTable: code ]) ifTrue: [
		^ 'places moved by 0.23.2 after a character that Precompiled removes' ].
	(self anyCharacterOf: aCase satisfies: [ :code | self isNewMark: code ]) ifTrue: [
		^ 'places among marks that are too new for 0.23.2' ].
	^ self reasonOfNewCharactersIn: aCase
]

{ #category : 'private' }
TokComparison >> reasonOfWordsIn: aCase [

	self cutsInsideCharacters ifTrue: [ ^ 'words cut inside of a character by 0.23.2' ].
	(self hasPosixClasses and: [ self anyCharacterOf: aCase satisfies: [ :code | code > 127 ] ]) ifTrue: [
		^ 'words of 0.23.2, where a class as [:alpha:] has all characters of Unicode' ].
	^ self reasonOfNewCharactersIn: aCase
]

{ #category : 'accessing' }
TokComparison >> report [

	^ String streamContents: [ :out |
			  out << name << ': '.
			  checked asSet sorted
				  do: [ :each | out << each << ' ' << (checked occurrencesOf: each) printString ]
				  separatedBy: [ out << ', ' ].
			  differences ifEmpty: [ out << '. No difference without a known reason.' ].
			  self write: differences before: 'DIFFERENT ' on: out.
			  self write: explained before: '' on: out ]
]

{ #category : 'running' }
TokComparison >> run [

	checked := Bag new.
	differences := Bag new.
	explained := Bag new.
	examples := OrderedDictionary new.
	self compareAll
]

{ #category : 'initialization' }
TokComparison >> setFolder: aFileReference name: aString [

	folder := aFileReference.
	name := aString
]

{ #category : 'comparing' }
TokComparison >> stepsOf: ids skippingSpecialTokens: aBoolean [

	| stream |
	stream := tokenizer decodeStreamSkippingSpecialTokens: aBoolean.
	^ Array streamContents: [ :out |
			  ids do: [ :id |
					  out nextPut: ([ stream next: id ]
							   on: TokError
							   do: [ :error |
									   out nextPut: #error.
									   ^ out contents ]) ] ]
]

{ #category : 'comparing' }
TokComparison >> wholeOf: aCase [
	"The numbers of each text before it is cut."

	| truncation padding |
	truncation := tokenizer truncation.
	padding := tokenizer padding.
	tokenizer
		truncation: nil;
		padding: nil.
	^ [
		  #( 'text' 'pair' )
			  select: [ :key | aCase includesKey: key ]
			  thenCollect: [ :key | (tokenizer encodeWithoutSpecialTokens: (aCase at: key)) ids ] ] ensure: [
			  tokenizer
				  truncation: truncation;
				  padding: padding ]
]

{ #category : 'comparing' }
TokComparison >> with: aCase do: aBlock [
	"Put the options of the tokenizer back afterwards."

	| truncation padding |
	truncation := tokenizer truncation.
	padding := tokenizer padding.
	[ aBlock value ] ensure: [
			tokenizer
				truncation: truncation;
				padding: padding;
				encodesSpecialTokens: false ]
]

{ #category : 'private' }
TokComparison >> write: aBag before: aString on: aStream [

	aBag asSet sorted do: [ :each |
			aStream
				lf;
				tab.
			aStream << aString << each << ': ' << (aBag occurrencesOf: each) printString ]
]
