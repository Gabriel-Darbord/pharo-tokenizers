"
I am a set of characters, given by a condition on their code points. I ask the condition once for each character, 256 of them together when one of these is needed, and remember the answers.

	((TokCharacterSet from: $a asInteger to: $z asInteger) | (TokCharacterSet category: 'N')) includes: $5 asInteger ""true""
"
Class {
	#name : 'TokCharacterSet',
	#superclass : 'Object',
	#instVars : [
		'condition',
		'blocks'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokCharacterSet class >> category: aString [
	"A general category such as Lu, or a class of them such as L. Answer nil when there is none of this name."

	| found |
	found := (1 to: TokUnicode categoryNames size) select: [ :i |
			         | category |
			         category := TokUnicode categoryNames at: i.
			         category = aString or: [ aString size = 1 and: [ category first = aString first ] ] ].
	found isEmpty ifTrue: [ ^ aString = 'LC' ifTrue: [ (self category: 'Lu') | (self category: 'Ll') | (self category: 'Lt') ] ].
	^ self condition: [ :code | found includes: (TokUnicode categories at: code) + 1 ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> condition: aBlock [

	^ self new setCondition: aBlock
]

{ #category : 'instance creation' }
TokCharacterSet class >> from: aCodePoint to: anotherCodePoint [

	^ self condition: [ :code | code between: aCodePoint and: anotherCodePoint ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> lowercase [
	"The small letters, and what Unicode calls Other_Lowercase: signs that look like small letters."

	^ (self category: 'Ll') | (self withinAll:
		   #( 16rAA 16rAA 16rBA 16rBA 16r2B0 16r2B8 16r2C0 16r2C1 16r2E0 16r2E4 16r345 16r345 16r37A 16r37A 16r10FC 16r10FC 16r1D2C
		      16r1D6A 16r1D78 16r1D78 16r1D9B 16r1DBF 16r2071 16r2071 16r207F 16r207F 16r2090 16r209C 16r2170 16r217F 16r24D0 16r24E9
		      16r2C7C 16r2C7D 16rA69C 16rA69D 16rA770 16rA770 16rA7F2 16rA7F4 16rA7F8 16rA7F9 16rAB5C 16rAB5F 16rAB69 16rAB69 16r10780
		      16r10780 16r10783 16r10785 16r10787 16r107B0 16r107B2 16r107BA 16r1E030 16r1E06D ))
]

{ #category : 'instance creation' }
TokCharacterSet class >> script: aString [
	"Answer nil when there is no script of this name."

	| index |
	index := TokUnicode patternScriptNames findFirst: [ :each | each sameAs: aString ].
	^ index = 0 ifFalse: [ self condition: [ :code | (TokUnicode patternScripts at: code) = (index - 1) ] ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> uppercase [
	"The capital letters, and what Unicode calls Other_Uppercase: Roman numbers and letters in a circle or a square."

	^ (self category: 'Lu')
	  | (self withinAll: #( 16r2160 16r216F 16r24B6 16r24CF 16r1F130 16r1F149 16r1F150 16r1F169 16r1F170 16r1F189 ))
]

{ #category : 'instance creation' }
TokCharacterSet class >> whitespace [

	^ self condition: [ :code | TokUnicode isWhitespace: code ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> withAll: codePoints [

	^ self condition: [ :code | codePoints includes: code ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> withinAll: limits [
	"The first and the last code point of each range, one after the other."

	^ self condition: [ :code | (1 to: limits size by: 2) anySatisfy: [ :i | code between: (limits at: i) and: (limits at: i + 1) ] ]
]

{ #category : 'instance creation' }
TokCharacterSet class >> word [

	^ self condition: [ :code | TokUnicode isWord: code ]
]

{ #category : 'combining' }
TokCharacterSet >> & aCharacterSet [

	^ self class condition: [ :code | (self includes: code) and: [ aCharacterSet includes: code ] ]
]

{ #category : 'private' }
TokCharacterSet >> computeBlock: aCodePoint [

	| first |
	first := aCodePoint bitAnd: 255 bitInvert.
	^ blocks at: (aCodePoint bitShift: -8) + 1 put: ((first to: first + 255) asArray collect: condition)
]

{ #category : 'comparing' }
TokCharacterSet >> hasSameCodesAs: aCharacterSet [
	"Whether both sets hold the same characters. I try every code point of Unicode."

	^ (0 to: 16r10FFFF) allSatisfy: [ :code | (self includes: code) = (aCharacterSet includes: code) ]
]

{ #category : 'combining' }
TokCharacterSet >> ignoringCase [
	"The set of the characters that are in me, in any case."

	^ self class condition: [ :code |
			  (self includes: code) or: [
				  (TokUnicode foldings at: code) ifNil: [ false ] ifNotNil: [ :others | others anySatisfy: [ :each | self includes: each ] ] ] ]
]

{ #category : 'testing' }
TokCharacterSet >> includes: aCodePoint [

	^ ((blocks at: (aCodePoint bitShift: -8) + 1) ifNil: [ self computeBlock: aCodePoint ]) at: (aCodePoint bitAnd: 255) + 1
]

{ #category : 'combining' }
TokCharacterSet >> negated [

	^ self class condition: [ :code | (self includes: code) not ]
]

{ #category : 'private' }
TokCharacterSet >> setCondition: aBlock [

	condition := aBlock.
	blocks := Array new: 4352
]

{ #category : 'combining' }
TokCharacterSet >> | aCharacterSet [

	^ self class condition: [ :code | (self includes: code) or: [ aCharacterSet includes: code ] ]
]
