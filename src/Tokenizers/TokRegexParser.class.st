"
I read a regular expression and answer its nodes. TokRegexPattern says which syntaxes I know.

What I do not know is a TokFileError that names it and shows the expression.
"
Class {
	#name : 'TokRegexParser',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'syntax',
		'ignoresCase',
		'dotMatchesAll',
		'expression',
		'linesHaveBorders',
		'lookDepth',
		'lineStartsInLook'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'private' }
TokRegexParser class >> is: anObject sameAs: anotherObject [
	"Compare two trees that I made, slot by slot. Sets of characters are compared by their characters, compiled code by itself, and blocks by their code and the values they hold: the context where a block was made differs from one tree to the other."

	anObject == anotherObject ifTrue: [ ^ true ].
	anObject class == anotherObject class ifFalse: [ ^ false ].
	(anObject isKindOf: TokCharacterSet) ifTrue: [ ^ anObject hasSameCodesAs: anotherObject ].
	(anObject isKindOf: CompiledCode) ifTrue: [ ^ anObject = anotherObject ].
	(anObject isKindOf: BlockClosure) ifTrue: [
			^ anObject compiledBlock = anotherObject compiledBlock and: [
					  (self is: anObject receiver sameAs: anotherObject receiver) and: [
						  (1 to: anObject numCopiedValues) allSatisfy: [ :i | self is: (anObject basicAt: i) sameAs: (anotherObject basicAt: i) ] ] ] ].
	(anObject isNumber or: [ anObject isString or: [ anObject isCharacter or: [ #( true false ) includes: anObject ] ] ]) ifTrue: [
		^ anObject = anotherObject ].
	anObject basicSize = anotherObject basicSize ifFalse: [ ^ false ].
	^ ((1 to: anObject basicSize) allSatisfy: [ :i | self is: (anObject basicAt: i) sameAs: (anotherObject basicAt: i) ]) and: [
		  (1 to: anObject class instSize) allSatisfy: [ :i | self is: (anObject instVarAt: i) sameAs: (anotherObject instVarAt: i) ] ]
]

{ #category : 'parsing' }
TokRegexParser class >> parse: aString syntax: aSymbol [

	^ self new
		  setExpression: aString syntax: aSymbol;
		  parse
]

{ #category : 'accessing' }
TokRegexParser class >> posixClasses [
	"Each class with a block that says whether a character of ASCII is in it."

	^ Dictionary new
		  at: 'alpha' put: [ :each | each isLetter ];
		  at: 'digit' put: [ :each | each isDigit ];
		  at: 'alnum' put: [ :each | each isAlphaNumeric ];
		  at: 'lower' put: [ :each | each isLowercase ];
		  at: 'upper' put: [ :each | each isUppercase ];
		  at: 'word' put: [ :each | each isAlphaNumeric or: [ each = $_ ] ];
		  at: 'xdigit' put: [ :each | '0123456789abcdefABCDEF' includes: each ];
		  at: 'space' put: [ :each | each asInteger = 32 or: [ each asInteger between: 9 and: 13 ] ];
		  at: 'blank' put: [ :each | #( 9 32 ) includes: each asInteger ];
		  at: 'cntrl' put: [ :each | each asInteger < 32 or: [ each asInteger = 127 ] ];
		  at: 'graph' put: [ :each | each asInteger between: 33 and: 126 ];
		  at: 'print' put: [ :each | each asInteger between: 32 and: 126 ];
		  at: 'punct' put: [ :each | (each asInteger between: 33 and: 126) and: [ each isAlphaNumeric not ] ];
		  at: 'ascii' put: [ :each | true ];
		  yourself
]

{ #category : 'testing' }
TokRegexParser class >> readsAlike: aString [
	"Whether the syntaxes of Oniguruma and of fancy_regex give the same expression for aString. An expression that I cannot read is not alike."

	^ [ self is: (self parse: aString syntax: #oniguruma) sameAs: (self parse: aString syntax: #fancy_regex) ]
		  on: TokError
		  do: [ :error | false ]
]

{ #category : 'private' }
TokRegexParser >> alphabeticSet [

	^ TokCharacterSet condition: [ :code | TokUnicode isAlphabetic: code ]
]

{ #category : 'private' }
TokRegexParser >> codeOfEscape: aCharacter [
	"What an escaped character that names no class stands for. \b comes here from a class only, where it is a backspace."

	(aCharacter = $x or: [ aCharacter = $u ]) ifTrue: [
			^ self parseCodeOf: (aCharacter = $x
					   ifTrue: [ 2 ]
					   ifFalse: [ 4 ]) ].
	#( $n 10 $r 13 $t 9 $f 12 $v 11 $a 7 $b 8 $e 27 ) pairsDo: [ :letter :code | aCharacter = letter ifTrue: [ ^ code ] ].
	(aCharacter asInteger < 128 and: [ aCharacter isAlphaNumeric ]) ifTrue: [ self fail: 'the escape \' , aCharacter asString ].
	^ aCharacter asInteger
]

{ #category : 'private' }
TokRegexParser >> fail: aString [

	TokFileError signal: ('The regular expression {1} has {2}, which I do not know how to read.' format: {
				 expression printString.
				 aString })
]

{ #category : 'private' }
TokRegexParser >> flags [

	^ {
		  ignoresCase.
		  dotMatchesAll.
		  linesHaveBorders }
]

{ #category : 'private' }
TokRegexParser >> flags: anArray [

	ignoresCase := anArray at: 1.
	dotMatchesAll := anArray at: 2.
	linesHaveBorders := anArray at: 3
]

{ #category : 'private' }
TokRegexParser >> hexadecimalSet [

	^ TokCharacterSet withAll: '0123456789abcdefABCDEF' asByteArray
]

{ #category : 'parsing' }
TokRegexParser >> inGroup: aNode [

	^ (aNode isPlace or: [ aNode isEmpty or: [ aNode endsWithLookAhead ] ])
		  ifTrue: [ TokRegexGroup node: aNode ]
		  ifFalse: [ aNode ]
]

{ #category : 'private' }
TokRegexParser >> intersect: setOrNil with: anotherSetOrNil [

	setOrNil ifNil: [ ^ anotherSetOrNil ifNil: [ TokCharacterSet withAll: #(  ) ] ].
	^ anotherSetOrNil ifNil: [ setOrNil ] ifNotNil: [ setOrNil & anotherSetOrNil ]
]

{ #category : 'private' }
TokRegexParser >> isOniguruma [

	^ syntax = #oniguruma
]

{ #category : 'private' }
TokRegexParser >> longCategoryNames [

	^ Dictionary newFromPairs:
		  #( 'letter' 'L' 'uppercaseletter' 'Lu' 'lowercaseletter' 'Ll' 'titlecaseletter' 'Lt' 'modifierletter' 'Lm' 'otherletter'
		     'Lo' 'mark' 'M' 'nonspacingmark' 'Mn' 'spacingmark' 'Mc' 'enclosingmark' 'Me' 'number' 'N' 'decimalnumber' 'Nd' 'letternumber'
		     'Nl' 'othernumber' 'No' 'punctuation' 'P' 'symbol' 'S' 'mathsymbol' 'Sm' 'currencysymbol' 'Sc' 'modifiersymbol'
		     'Sk' 'othersymbol' 'So' 'separator' 'Z' 'spaceseparator' 'Zs' 'other' 'C' 'control' 'Cc' 'format' 'Cf' )
]

{ #category : 'private' }
TokRegexParser >> nodeOf: aCharacterSet [

	^ TokRegexSetNode set: aCharacterSet
]

{ #category : 'parsing' }
TokRegexParser >> parse [
	"The Python library takes a look ahead at the end of the whole expression out of its parentheses: a(?=^) is a^ whose match ends after the a. So ^ means there what it means outside of a look."

	| node |
	node := self parseChoice.
	stream atEnd ifFalse: [ self fail: 'an unmatched )' ].
	(self isOniguruma and: [ node endsWithLookAhead ]) ifTrue: [ lineStartsInLook do: [ :each | each beLineStartBeforeEnd ] ].
	^ node
]

{ #category : 'parsing' }
TokRegexParser >> parseCapture [
	"Nobody asks for the text of a group. But a place in a group can be repeated, and a place alone cannot."

	^ self inGroup: self parseGroupEnd
]

{ #category : 'parsing' }
TokRegexParser >> parseChoice [
	"The flags set inside a group end with it."

	| choices items flags |
	flags := self flags.
	choices := OrderedCollection new.
	items := OrderedCollection new.
	[ stream atEnd or: [ stream peek = $) ] ] whileFalse: [
			(stream peekFor: $|)
				ifTrue: [
						choices add: (TokRegexSequence withAll: items).
						items := OrderedCollection new ]
				ifFalse: [ self parseItem ifNotNil: [ :node | items add: (self parseRepetitionsOf: node) ] ] ].
	choices add: (TokRegexSequence withAll: items).
	self flags: flags.
	^ TokRegexChoice withAll: choices
]

{ #category : 'parsing' }
TokRegexParser >> parseClass [
	"After the opening bracket. && has the lowest priority, then comes the union of what stands side by side."

	| negated result union isFirst |
	negated := stream peekFor: $^.
	result := nil.
	union := nil.
	isFirst := true.
	[
		stream atEnd ifTrue: [ self fail: 'a missing ]' ].
		stream peek = $] and: [ isFirst not ] ] whileFalse: [
			isFirst := false.
			(self peekFor: '&&')
				ifTrue: [
						result := self intersect: result with: union.
						union := nil ]
				ifFalse: [
						| item |
						item := self parseClassItem.
						union := union ifNil: [ item ] ifNotNil: [ union | item ] ] ].
	stream next.
	result := self intersect: result with: union.
	ignoresCase ifTrue: [ result := result ignoringCase ].
	^ negated
		  ifTrue: [ result negated ]
		  ifFalse: [ result ]
]

{ #category : 'parsing' }
TokRegexParser >> parseClassItem [

	| character first last |
	character := stream next.
	character = $[ ifTrue: [
			(self peekFor: ':') ifTrue: [ ^ self parsePosixClass ].
			^ self parseClass ].
	(character = $\ and: [ stream atEnd not and: [ 'sSdDwWhHpP' includes: stream peek ] ]) ifTrue: [ ^ self parseEscapedSet ].
	first := character = $\
		         ifTrue: [ self codeOfEscape: stream next ]
		         ifFalse: [ character asInteger ].
	(stream peek = $- and: [ (self peekAfterNext: ']') not and: [ (self peekAfterNext: '[') not ] ]) ifFalse: [
		^ TokCharacterSet withAll: { first } ].
	stream next.
	last := stream next.
	last := last = $\
		        ifTrue: [
				        ('sSdDwWhHpP' includes: stream peek) ifTrue: [ self fail: 'a range that ends with a class' ].
				        self codeOfEscape: stream next ]
		        ifFalse: [ last asInteger ].
	last < first ifTrue: [ self fail: 'a range whose limits are not in order' ].
	^ TokCharacterSet from: first to: last
]

{ #category : 'private' }
TokRegexParser >> parseCodeOf: count [
	"The digits of a code point: any number of them between braces, or count of them."

	| digits isLong code |
	isLong := stream peekFor: ${.
	digits := isLong
		          ifTrue: [ stream upTo: $} ]
		          ifFalse: [ stream next: (count min: stream size - stream position) ].
	(digits isEmpty or: [
		 (isLong not and: [ digits size < count ]) or: [ digits anySatisfy: [ :each | ('0123456789abcdefABCDEF' includes: each) not ] ] ])
		ifTrue: [ self fail: 'an escaped number' ].
	code := Integer readFrom: digits asUppercase base: 16.
	code > 16r10FFFF ifTrue: [ self fail: 'an escaped number' ].
	^ code
]

{ #category : 'parsing' }
TokRegexParser >> parseDigits [

	| digits |
	digits := String streamContents: [ :out |
		          [ stream atEnd not and: [ stream peek between: $0 and: $9 ] ] whileTrue: [ out nextPut: stream next ] ].
	^ digits ifEmpty: [ nil ] ifNotEmpty: [ digits asInteger ]
]

{ #category : 'parsing' }
TokRegexParser >> parseEscape [
	"After a backslash, outside a class. The Python library reads \b as a group of two looks, which can be repeated."

	stream atEnd ifTrue: [ self fail: 'a \ at the end' ].
	(stream peekFor: $A) ifTrue: [ ^ TokRegexAnchor textStart ].
	(stream peekFor: $z) ifTrue: [ ^ TokRegexAnchor textEnd ].
	(stream peekFor: $Z) ifTrue: [ ^ TokRegexAnchor textEndOrLastLines ].
	(stream peekFor: $b) ifTrue: [ ^ self inGroup: (TokRegexAnchor wordBorder: true in: self wordSet) ].
	(stream peekFor: $B) ifTrue: [ ^ self inGroup: (TokRegexAnchor wordBorder: false in: self wordSet) ].
	(stream peekFor: $w) ifTrue: [ ^ self nodeOf: self wordSet ].
	(stream peekFor: $W) ifTrue: [ ^ self nodeOf: self wordSet negated ].
	(stream peekFor: $N) ifTrue: [ ^ self nodeOf: (self setOf: 10) negated ].
	(stream peekFor: $O) ifTrue: [ ^ self nodeOf: (TokCharacterSet condition: [ :code | true ]) ].
	^ self nodeOf: self parseEscapedSet
]

{ #category : 'parsing' }
TokRegexParser >> parseEscapedSet [
	"After a backslash. What \w means here is what it means inside a class."

	| character |
	stream atEnd ifTrue: [ self fail: 'a \ at the end' ].
	character := stream next.
	character = $s ifTrue: [ ^ TokCharacterSet whitespace ].
	character = $S ifTrue: [ ^ TokCharacterSet whitespace negated ].
	character = $d ifTrue: [ ^ TokCharacterSet category: 'Nd' ].
	character = $D ifTrue: [ ^ (TokCharacterSet category: 'Nd') negated ].
	character = $w ifTrue: [ ^ self wordSetInClass ].
	character = $W ifTrue: [ ^ self wordSetInClass negated ].
	character = $h ifTrue: [ ^ self hexadecimalSet ].
	character = $H ifTrue: [ ^ self hexadecimalSet negated ].
	character = $p ifTrue: [ ^ self parsePropertyNegated: false ].
	character = $P ifTrue: [ ^ self parsePropertyNegated: true ].
	^ self setOf: (self codeOfEscape: character)
]

{ #category : 'parsing' }
TokRegexParser >> parseFlags [
	"(?i:...) sets the flag for the group, (?i) for what is left of the group around it. The letters mean the same in both syntaxes, also where Oniguruma itself gives m another meaning: the Python library reads them so."

	| flags value node |
	flags := self flags.
	value := true.
	[ stream atEnd or: [ stream peek = $) or: [ stream peek = $: ] ] ] whileFalse: [
			(stream peekFor: $-)
				ifTrue: [ value := false ]
				ifFalse: [ self setFlag: stream next to: value ] ].
	stream next = $) ifTrue: [ ^ nil ].
	node := self parseGroupEnd.
	self flags: flags.
	^ node
]

{ #category : 'parsing' }
TokRegexParser >> parseGroup [

	| ahead |
	(stream peekFor: $?) ifFalse: [ ^ self parseCapture ].
	(stream peekFor: $:) ifTrue: [ ^ self parseGroupEnd ].
	(stream peekFor: $>) ifTrue: [ ^ TokRegexAtomic node: self parseGroupEnd ].
	ahead := (stream peekFor: $<) not.
	('=!' includes: stream peek) ifTrue: [ ^ self parseLookAhead: ahead ].
	ahead ifTrue: [ ^ self parseFlags ].
	stream upTo: $>. "the name of a group"
	^ self parseCapture
]

{ #category : 'parsing' }
TokRegexParser >> parseGroupEnd [

	| node |
	node := self parseChoice.
	(stream peekFor: $)) ifFalse: [ self fail: 'a missing )' ].
	^ node
]

{ #category : 'parsing' }
TokRegexParser >> parseItem [
	"Answer nil for what only sets a flag."

	| character |
	character := stream next.
	character = $( ifTrue: [ ^ self parseGroup ].
	character = $[ ifTrue: [ ^ self nodeOf: self parseClass ].
	character = $\ ifTrue: [ ^ self parseEscape ].
	character = $. ifTrue: [
			| all |
			all := dotMatchesAll.
			^ self nodeOf: (TokCharacterSet condition: [ :code | all or: [ code ~= 10 ] ]) ].
	character = $^ ifTrue: [ ^ self startAnchor ].
	character = $$ ifTrue: [
			^ linesHaveBorders
				  ifTrue: [ TokRegexAnchor lineEnd ]
				  ifFalse: [ TokRegexAnchor textEnd ] ].
	('*+?' includes: character) ifTrue: [ self fail: ('nothing to repeat before {1}' format: { character }) ].
	^ self nodeOf: (self setOf: character asInteger)
]

{ #category : 'parsing' }
TokRegexParser >> parseLimits [
	"Answer the least and the most times, or nil without reading when a brace is not a repetition. In the syntax of Oniguruma {3,1} is a possessive {1,3}."

	| start character least most |
	start := stream position.
	character := stream next.
	character = $* ifTrue: [
			^ {
				  0.
				  SmallInteger maxVal } ].
	character = $+ ifTrue: [
			^ {
				  1.
				  SmallInteger maxVal } ].
	character = $? ifTrue: [ ^ #( 0 1 ) ].
	least := self parseDigits.
	most := (stream peekFor: $,)
		        ifTrue: [ self parseDigits ifNil: [ SmallInteger maxVal ] ]
		        ifFalse: [ least ].
	(most isNil or: [ (stream peekFor: $}) not ]) ifTrue: [
			stream position: start.
			^ nil ].
	least := least ifNil: [ 0 ].
	(most < least and: [ self isOniguruma not ]) ifTrue: [ self fail: 'a repetition whose limits are not in order' ].
	^ {
		  least.
		  most }
]

{ #category : 'parsing' }
TokRegexParser >> parseLookAhead: aBoolean [

	| isNegative node |
	isNegative := stream next = $!.
	lookDepth = 0 ifTrue: [ lineStartsInLook := OrderedCollection new ].
	lookDepth := lookDepth + 1.
	node := self parseGroupEnd.
	lookDepth := lookDepth - 1.
	^ TokRegexLook node: node ahead: aBoolean negative: isNegative
]

{ #category : 'parsing' }
TokRegexParser >> parsePosixClass [
	"After [: . These classes hold characters of ASCII only. Oniguruma itself takes them from all Unicode, and the Python library has not done so since version 1."

	| negated name |
	negated := stream peekFor: $^.
	name := stream upTo: $:.
	(stream peekFor: $]) ifFalse: [ self fail: ('the class [:{1}' format: { name }) ].
	^ self setFrom: (self posixSetNamed: name) negated: negated
]

{ #category : 'parsing' }
TokRegexParser >> parsePropertyNegated: aBoolean [

	| name negated |
	negated := aBoolean.
	(stream peekFor: ${)
		ifTrue: [
				(stream peekFor: $^) ifTrue: [ negated := negated not ].
				name := stream upTo: $} ]
		ifFalse: [ name := stream next asString ].
	^ self setFrom: ((TokCharacterSet category: name) ifNil: [ self setNamed: name ]) negated: negated
]

{ #category : 'parsing' }
TokRegexParser >> parseRepetitionOf: aNode [
	"Answer the node itself when no repetition follows."

	| limits isInterval isLazy isPossessive node |
	(stream atEnd or: [ ('*+?{' includes: stream peek) not ]) ifTrue: [ ^ aNode ].
	isInterval := stream peek = ${.
	limits := self parseLimits ifNil: [ ^ aNode ].
	(aNode isLook or: [ aNode isPlace and: [ self isOniguruma ] ]) ifTrue: [
		self fail: 'a repetition of a place, which has no character' ].
	isLazy := stream peekFor: $?.
	isPossessive := limits first > limits second or: [ (isInterval and: [ self isOniguruma ]) not and: [ stream peekFor: $+ ] ].
	node := TokRegexRepeat
		        node: aNode
		        least: (limits first min: limits second)
		        most: (limits first max: limits second)
		        lazy: isLazy.
	^ isPossessive
		  ifTrue: [ TokRegexAtomic node: node ]
		  ifFalse: [ node ]
]

{ #category : 'parsing' }
TokRegexParser >> parseRepetitionsOf: aNode [
	"In the syntax of Oniguruma a repetition can be repeated: a{1,2}+ is (?:a{1,2})+."

	| node repeated |
	node := self parseRepetitionOf: aNode.
	self isOniguruma ifTrue: [ [ (repeated := self parseRepetitionOf: node) == node ] whileFalse: [ node := repeated ] ].
	^ node
]

{ #category : 'private' }
TokRegexParser >> peekAfterNext: aString [

	| start found |
	start := stream position.
	stream next.
	found := stream atEnd or: [ stream peek = aString first ].
	stream position: start.
	^ found
]

{ #category : 'private' }
TokRegexParser >> peekFor: aString [
	"Read aString when it comes next."

	| start |
	start := stream position.
	(stream next: (aString size min: stream size - start)) = aString ifTrue: [ ^ true ].
	stream position: start.
	^ false
]

{ #category : 'private' }
TokRegexParser >> posixSetNamed: aString [

	| characters |
	characters := self class posixClasses at: aString ifAbsent: [ self fail: ('the class [:{1}:]' format: { aString }) ].
	^ TokCharacterSet condition: [ :code | code < 128 and: [ characters value: (Character value: code) ] ]
]

{ #category : 'instance creation' }
TokRegexParser >> setExpression: aString syntax: aSymbol [

	(#( oniguruma fancy_regex ) includes: aSymbol) ifFalse: [
		TokFileError signal: ('Unknown syntax of regular expressions: {1}' format: { aSymbol }) ].
	expression := aString.
	stream := aString readStream.
	syntax := aSymbol asSymbol.
	ignoresCase := dotMatchesAll := false.
	lookDepth := 0.
	linesHaveBorders := self isOniguruma
]

{ #category : 'private' }
TokRegexParser >> setFlag: aCharacter to: aBoolean [

	aCharacter = $i ifTrue: [ ^ ignoresCase := aBoolean ].
	aCharacter = $s ifTrue: [ ^ dotMatchesAll := aBoolean ].
	aCharacter = $m ifTrue: [ ^ linesHaveBorders := aBoolean ].
	self fail: ('the group (?{1}' format: { aCharacter })
]

{ #category : 'parsing' }
TokRegexParser >> setFrom: aCharacterSet negated: aBoolean [
	"Without case, \p{Lu} holds the small letters too, and \P{Lu} holds none of them."

	| set |
	set := ignoresCase
		       ifTrue: [ aCharacterSet ignoringCase ]
		       ifFalse: [ aCharacterSet ].
	^ aBoolean
		  ifTrue: [ set negated ]
		  ifFalse: [ set ]
]

{ #category : 'private' }
TokRegexParser >> setNamed: aString [
	"A property, between braces. A name can have spaces, dashes and underscores anywhere, and any case."

	| key |
	key := aString asLowercase copyWithoutAll: '_ -'.
	key = 'alpha' | (key = 'alphabetic') ifTrue: [ ^ self alphabeticSet ].
	key = 'digit' ifTrue: [ ^ TokCharacterSet category: 'Nd' ].
	key = 'alnum' ifTrue: [ ^ self alphabeticSet | (TokCharacterSet category: 'Nd') ].
	key = 'upper' | (key = 'uppercase') ifTrue: [ ^ TokCharacterSet uppercase ].
	key = 'lower' | (key = 'lowercase') ifTrue: [ ^ TokCharacterSet lowercase ].
	key = 'space' | (key = 'whitespace') ifTrue: [ ^ TokCharacterSet whitespace ].
	key = 'word' ifTrue: [ ^ TokCharacterSet word ].
	key = 'punct' ifTrue: [ ^ TokCharacterSet category: 'P' ].
	key = 'cntrl' ifTrue: [ ^ TokCharacterSet category: 'Cc' ].
	key = 'any' ifTrue: [ ^ TokCharacterSet condition: [ :code | true ] ].
	key = 'ascii' ifTrue: [ ^ TokCharacterSet from: 0 to: 127 ].
	self longCategoryNames at: key ifPresent: [ :category | ^ TokCharacterSet category: category ].
	^ (TokCharacterSet script: ((aString includes: $=)
			    ifTrue: [
					    (#( 'Script' 'sc' ) includes: (aString copyUpTo: $=))
						    ifTrue: [ aString copyAfter: $= ]
						    ifFalse: [ aString ] ]
			    ifFalse: [ aString ])) ifNil: [ self fail: ('the property {1}' format: { aString }) ]
]

{ #category : 'private' }
TokRegexParser >> setOf: aCodePoint [

	| set |
	set := TokCharacterSet withAll: { aCodePoint }.
	^ ignoresCase
		  ifTrue: [ set ignoringCase ]
		  ifFalse: [ set ]
]

{ #category : 'parsing' }
TokRegexParser >> startAnchor [
	"In the syntax of Oniguruma, a line can start at the end of the text only for a look. I keep the ones that are in one look, because parse can still change them."

	linesHaveBorders ifFalse: [ ^ TokRegexAnchor textStart ].
	(self isOniguruma and: [ lookDepth = 0 ]) ifTrue: [ ^ TokRegexAnchor lineStartBeforeEnd ].
	^ lookDepth = 1
		  ifTrue: [ lineStartsInLook add: TokRegexAnchor lineStart ]
		  ifFalse: [ TokRegexAnchor lineStart ]
]

{ #category : 'private' }
TokRegexParser >> wordSet [
	"In Oniguruma's syntax the library adds the superscripts and fractions of Latin-1, and takes the two joiners out."

	self isOniguruma ifFalse: [ ^ TokCharacterSet word ].
	^ self wordSetInClass | (TokCharacterSet withAll: #( 16rB2 16rB3 16rB9 16rBC 16rBD 16rBE ))
]

{ #category : 'private' }
TokRegexParser >> wordSetInClass [

	^ self isOniguruma
		  ifTrue: [ TokCharacterSet condition: [ :code | (TokUnicode isWord: code) and: [ code ~= 16r200C and: [ code ~= 16r200D ] ] ] ]
		  ifFalse: [ TokCharacterSet word ]
]
