"
I do the work of one regular expression that many tokenizers share, without a regex engine. Each of my subclasses is written by hand for one expression, or for a few that differ only in a detail.

for: answers the scanner of an expression, or nil. The expression must be written exactly as I know it.

The tests compare each scanner with TokRegexPattern on the same expression.
"
Class {
	#name : 'TokScannerPattern',
	#superclass : 'TokPattern',
	#classInstVars : [
		'kinds'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'accessing' }
TokScannerPattern class >> expressions [
	"The expressions I know, each with a block that answers its scanner."

	self subclassResponsibility
]

{ #category : 'instance creation' }
TokScannerPattern class >> for: aString [

	self allSubclassesDo: [ :each | each expressions at: aString ifPresent: [ :block | ^ block value ] ].
	^ nil
]

{ #category : 'testing' }
TokScannerPattern class >> isAbstract [

	^ self == TokScannerPattern
]

{ #category : 'accessing' }
TokScannerPattern class >> kinds [
	"Bits for each character: 1 letter, 2 number, 4 white space, 8 mark, 16 letter that is not a small one or mark, 32 letter that is not a capital or mark, 64 end of line. Unicode 16."

	^ kinds ifNil: [
			  | bits categories flags values |
			  bits := TokUnicode categoryNames collect: [ :each |
					          (each first = $L) asBit + ((each first = $N) asBit * 2) + ((each first = $M) asBit * 8)
					          + ((#( Lu Lt Lm Lo Mn Mc Me ) includes: each) asBit * 16) + ((#( Ll Lm Lo Mn Mc Me ) includes: each) asBit * 32) ].
			  categories := TokUnicode categories.
			  flags := TokUnicode flags.
			  values := ByteArray new: 16r110000.
			  0 to: 16r10FFFF do: [ :code |
			  values at: code + 1 put: (bits at: (categories at: code) + 1) + (((flags at: code) bitAnd: 1) * 4) ].
			  #( 10 13 ) do: [ :code | values at: code + 1 put: 68 ].
			  kinds := TokCodeTable new setBlocksOf: values ]
]

{ #category : 'class initialization' }
TokScannerPattern class >> reset [
	"Forget the table. It comes back at the next use."

	<script>
	kinds := nil
]

{ #category : 'private' }
TokScannerPattern >> endFrom: index in: codes to: stop kinds: kinds [
	"Answer the last index of the match that starts at index. There always is one: the expressions I know leave no character out."

	self subclassResponsibility
]

{ #category : 'private' }
TokScannerPattern >> endOfContractionFrom: index in: codes to: stop ignoringCase: ignoresCase [
	"What 's|'t|'re|'ve|'m|'ll|'d matches at index, where there is an apostrophe. Answer 0 when it does not match."

	| first second |
	index < stop ifFalse: [ ^ 0 ].
	first := codes at: index + 1.
	(ignoresCase and: [ first between: 65 and: 90 ]) ifTrue: [ first := first + 32 ].
	(first = 115 or: [ first = 116 or: [ first = 109 or: [ first = 100 or: [ ignoresCase and: [ first = 16r17F ] ] ] ] ]) ifTrue: [
		^ index + 1 ].
	(index + 1 < stop and: [ first = 114 or: [ first = 118 or: [ first = 108 ] ] ]) ifFalse: [ ^ 0 ].
	second := codes at: index + 2.
	(ignoresCase and: [ second between: 65 and: 90 ]) ifTrue: [ second := second + 32 ].
	^ second = (first = 108
		   ifTrue: [ 108 ]
		   ifFalse: [ 101 ])
		  ifTrue: [ index + 2 ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
TokScannerPattern >> endOfKind: mask from: index in: codes to: stop kinds: kinds [
	"Answer the last index of the run of characters that have one of the bits of mask. The answer is index - 1 when there is none."

	| end |
	end := index.
	[ end <= stop and: [ ((kinds at: (codes at: end)) bitAnd: mask) ~= 0 ] ] whileTrue: [ end := end + 1 ].
	^ end - 1
]

{ #category : 'private' }
TokScannerPattern >> endOfOtherFrom: index in: codes to: stop kinds: kinds [
	"The run of what is no letter, no number and no white space."

	| end |
	end := index.
	[ end <= stop and: [ ((kinds at: (codes at: end)) bitAnd: 7) = 0 ] ] whileTrue: [ end := end + 1 ].
	^ end - 1
]

{ #category : 'private' }
TokScannerPattern >> endOfSpaceFrom: index in: codes to: stop kinds: kinds [
	"What \s+(?!\S)|\s+ matches: the last space before a word is left for the word, unless it is the only one."

	| end |
	end := self
		       endOfKind: 4
		       from: index
		       in: codes
		       to: stop
		       kinds: kinds.
	^ (end = stop or: [ end = index ])
		  ifTrue: [ end ]
		  ifFalse: [ end - 1 ]
]

{ #category : 'matching' }
TokScannerPattern >> matchesIn: codes from: start to: stop do: aBlock [

	| index kinds |
	kinds := TokScannerPattern kinds.
	index := start.
	[ index <= stop ] whileTrue: [
			| end |
			end := self
				       endFrom: index
				       in: codes
				       to: stop
				       kinds: kinds.
			aBlock value: index value: end.
			index := end + 1 ]
]
