"
I answer the questions that the steps of a tokenizer ask about a character, given as its code point.

I do not use the tables of the image. A tokenizer cuts a text at the characters that were letters, digits or marks in the version of Unicode its library was built with, and another version gives other tokens. The versions here are those that the Python library tokenizers 1.0.0 follows, found by asking it about every character. Each of my methods names its version.

	TokUnicode isWhitespace: 16r3000. ""true""
	TokUnicode categoryOf: $a asInteger ""#Ll""

My tables are unpacked when they are first used, and stay in memory.
"
Class {
	#name : 'TokUnicode',
	#superclass : 'Object',
	#classInstVars : [
		'flags',
		'categories',
		'lowercase',
		'combiningClasses',
		'canonicalDecompositions',
		'compatibilityDecompositions',
		'compositions',
		'graphemes',
		'scripts',
		'patternScripts',
		'foldings',
		'oldPunctuation'
	],
	#category : 'Tokenizers-Unicode',
	#package : 'Tokenizers',
	#tag : 'Unicode'
}

{ #category : 'accessing' }
TokUnicode class >> canonicalDecompositions [
	"The full canonical decomposition of each character that has one, but for Hangul syllables. Unicode 17."

	^ canonicalDecompositions ifNil: [ canonicalDecompositions := self unpackMappings: TokUnicodeData canonicalDecompositions ]
]

{ #category : 'accessing' }
TokUnicode class >> categories [
	"The index in categoryNames of the general category in Unicode 16, for each character."

	^ categories ifNil: [ categories := TokCodeTable fromRuns: (self unpack: TokUnicodeData categories) ]
]

{ #category : 'accessing' }
TokUnicode class >> categoryNames [
	"The letter of the major class comes first, and the classes are together: a pattern can test a range."

	^ #( Cn Cc Cf Co Cs Ll Lm Lo Lt Lu Mc Me Mn Nd Nl No Pc Pd Pe Pf Pi Po Ps Sc Sk Sm So Zl Zp Zs )
]

{ #category : 'accessing' }
TokUnicode class >> categoryOf: aCodePoint [
	"Unicode 16"

	^ self categoryNames at: (self categories at: aCodePoint) + 1
]

{ #category : 'accessing' }
TokUnicode class >> combiningClasses [
	"Unicode 17"

	^ combiningClasses ifNil: [ combiningClasses := TokCodeTable fromRuns: (self unpack: TokUnicodeData combiningClasses) ]
]

{ #category : 'accessing' }
TokUnicode class >> compatibilityDecompositions [
	"The full compatibility decomposition of each character for which it is not the canonical one. Unicode 17."

	^ compatibilityDecompositions ifNil: [
		  compatibilityDecompositions := self unpackMappings: TokUnicodeData compatibilityDecompositions ]
]

{ #category : 'accessing' }
TokUnicode class >> compositions [
	"Pairs of characters to the character they compose, but for Hangul. The key is the first one shifted left by 21 bits plus the second one. Unicode 17."

	^ compositions ifNil: [
			  | read |
			  read := Dictionary new.
			  self mappingsIn: TokUnicodeData compositions do: [ :code :pair | read at: (pair first bitShift: 21) + pair second put: code ].
			  compositions := read ]
]

{ #category : 'accessing' }
TokUnicode class >> flags [
	"Bits for each character: 1 white space, 2 word, 4 number, 8 punctuation, 16 what BERT removes, 32 what BERT calls an accent, 64 mark, 128 alphabetic."

	^ flags ifNil: [ flags := TokCodeTable fromRuns: (self unpack: TokUnicodeData flags) ]
]

{ #category : 'accessing' }
TokUnicode class >> foldings [
	"The other characters that a pattern takes for the same one when it ignores the case, for each character that has some. Two characters are the same when they have one lower case. The few that Unicode folds in another way are added by hand."

	^ foldings ifNil: [
			  | groups members |
			  groups := Dictionary new.
			  self
				  mappingsIn: TokUnicodeData lowercase
				  do: [ :code :small | small size = 1 ifTrue: [ (groups at: small first ifAbsentPut: [ Set with: small first ]) add: code ] ].
			  #( #( 16r73 16r17F ) #( 16r3C3 16r3C2 ) #( 16r3BC 16rB5 ) #( 16r3B2 16r3D0 ) #( 16r3B8 16r3D1 ) #( 16r3C6 16r3D5 )
			     #( 16r3C0 16r3D6 ) #( 16r3BA 16r3F0 ) #( 16r3C1 16r3F1 ) #( 16r3B5 16r3F5 ) #( 16r1E61 16r1E9B ) #( 16r3B9 16r345 16r1FBE ) )
				  do: [ :each | (groups at: each first ifAbsentPut: [ Set new ]) addAll: each ].
			  members := Dictionary new.
			  groups valuesDo: [ :group | group do: [ :code | members at: code put: (group copyWithout: code) asArray ] ].
			  foldings := TokCodeTable fromDictionary: members ]
]

{ #category : 'accessing' }
TokUnicode class >> graphemes [
	"The low four bits are the class of the character in the rules for grapheme clusters, the two next ones its Indic conjunct class. Unicode 17."

	^ graphemes ifNil: [ graphemes := TokCodeTable fromRuns: (self unpack: TokUnicodeData graphemes) ]
]

{ #category : 'testing' }
TokUnicode class >> isAlphabetic: aCodePoint [
	"Unicode 16"

	^ ((self flags at: aCodePoint) bitAnd: 128) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isBertAccent: aCodePoint [
	"Unicode 8"

	^ ((self flags at: aCodePoint) bitAnd: 32) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isBertControl: aCodePoint [
	"What BERT's cleaning removes: controls, formats, private characters, and U+FFFD. Unicode 8."

	^ ((self flags at: aCodePoint) bitAnd: 16) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isIdeograph: aCodePoint [
	"The ranges that BERT's code calls Chinese characters. 16r2B920 is what that code says, though the block starts at 16r2B820."

	aCodePoint < 16r3400 ifTrue: [ ^ false ].
	aCodePoint <= 16r4DBF ifTrue: [ ^ true ].
	aCodePoint < 16r4E00 ifTrue: [ ^ false ].
	aCodePoint <= 16r9FFF ifTrue: [ ^ true ].
	aCodePoint < 16rF900 ifTrue: [ ^ false ].
	aCodePoint <= 16rFAFF ifTrue: [ ^ true ].
	^ (aCodePoint between: 16r20000 and: 16r2A6DF) or: [
			  (aCodePoint between: 16r2A700 and: 16r2B81F) or: [
				  (aCodePoint between: 16r2B920 and: 16r2CEAF) or: [ aCodePoint between: 16r2F800 and: 16r2FA1F ] ] ]
]

{ #category : 'testing' }
TokUnicode class >> isMark: aCodePoint [
	"Unicode 9"

	^ ((self flags at: aCodePoint) bitAnd: 64) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isNumber: aCodePoint [
	"Unicode 18"

	^ ((self flags at: aCodePoint) bitAnd: 4) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isOldPunctuation: aCodePoint [
	"The category P, and all the signs of ASCII. Unicode 8."

	^ (self oldPunctuation at: aCodePoint) = 1
]

{ #category : 'testing' }
TokUnicode class >> isPunctuation: aCodePoint [
	"The category P, and all the signs of ASCII. Unicode 16."

	^ ((self flags at: aCodePoint) bitAnd: 8) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isWhitespace: aCodePoint [
	"White_Space is the same in every version since Unicode 6.3."

	^ ((self flags at: aCodePoint) bitAnd: 1) ~= 0
]

{ #category : 'testing' }
TokUnicode class >> isWord: aCodePoint [
	"What \w matches: Alphabetic, marks, decimal digits, connectors and the two joiners. Unicode 16."

	^ ((self flags at: aCodePoint) bitAnd: 2) ~= 0
]

{ #category : 'accessing' }
TokUnicode class >> lowercase [
	"For each character that changes in lower case, an array of the characters it becomes; nil for the others. Unicode 18."

	^ lowercase ifNil: [ lowercase := self unpackMappings: TokUnicodeData lowercase ]
]

{ #category : 'private' }
TokUnicode class >> mappingsIn: aString do: aBlock [
	"Give each code point and the array of code points it maps to."

	| reader code |
	reader := TokVariableIntegerReader on: (self unpack: aString).
	code := 0.
	[ reader atEnd ] whileFalse: [
			code := code + reader next.
			aBlock value: code value: ((1 to: reader next) collect: [ :each | reader next ]) ]
]

{ #category : 'accessing' }
TokUnicode class >> oldPunctuation [

	^ oldPunctuation ifNil: [ oldPunctuation := TokCodeTable fromRuns: (self unpack: TokUnicodeData oldPunctuation) ]
]

{ #category : 'accessing' }
TokUnicode class >> patternScriptNames [

	^ (self unpack: TokUnicodeData patternScriptNames) utf8Decoded substrings
]

{ #category : 'accessing' }
TokUnicode class >> patternScripts [
	"The index in patternScriptNames of the script of each character. Unicode 16."

	^ patternScripts ifNil: [ patternScripts := TokCodeTable fromRuns: (self unpack: TokUnicodeData patternScripts) ]
]

{ #category : 'class initialization' }
TokUnicode class >> reset [
	"Forget the unpacked tables. They come back at the next use."

	<script>
	self class slots do: [ :each | each write: nil to: self ]
]

{ #category : 'accessing' }
TokUnicode class >> scripts [
	"A number for the script of each character. 0 joins its neighbours. Hiragana and Katakana count as Han. Unicode 9."

	^ scripts ifNil: [ scripts := TokCodeTable fromRuns: (self unpack: TokUnicodeData scripts) ]
]

{ #category : 'private' }
TokUnicode class >> unpack: aString [

	^ ZnBase64Encoder new decode: aString
]

{ #category : 'private' }
TokUnicode class >> unpackMappings: aString [

	| read |
	read := Dictionary new.
	self mappingsIn: aString do: [ :code :codes | read at: code put: codes ].
	^ TokCodeTable fromDictionary: read
]
