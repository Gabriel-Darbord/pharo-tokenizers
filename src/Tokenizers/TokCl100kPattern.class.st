"
I cut a text as GPT-4 does, with the expression that OpenAI calls cl100k_base. Llama 3, Qwen and many others use it too, some with another number of digits together.

	((TokPattern regex: (TokCl100kPattern expressionForNumbers: '\p{N}{1,3}')) matchesInString: 'I''LL pay 12345') size ""6""

OpenAI has changed the expression since. It now takes all the white space at the end of a text as one piece, where the first one cut it after the last end of line. The tokens at the end of a text can so be others.
"
Class {
	#name : 'TokCl100kPattern',
	#superclass : 'TokScannerPattern',
	#instVars : [
		'digits',
		'joinsLastSpaces'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokCl100kPattern class >> digits: anInteger [
	"The most digits in one piece."

	^ self new setDigits: anInteger
]

{ #category : 'accessing' }
TokCl100kPattern class >> expression [
	"What tiktoken 0.14.0 has."

	^ '''(?i:[sdmt]|ll|ve|re)|[^\r\n\p{L}\p{N}]?+\p{L}++|\p{N}{1,3}+| ?[^\s\p{L}\p{N}]++[\r\n]*+|\s++$|\s*[\r\n]|\s+(?!\S)|\s'
]

{ #category : 'accessing' }
TokCl100kPattern class >> expressionForNumbers: aString [

	^ '(?i:''s|''t|''re|''ve|''m|''ll|''d)|[^\r\n\p{L}\p{N}]?\p{L}+|' , aString
	  , '| ?[^\s\p{L}\p{N}]+[\r\n]*|\s*[\r\n]+|\s+(?!\S)|\s+'
]

{ #category : 'accessing' }
TokCl100kPattern class >> expressionOfBothSyntaxes [
	"The expression of tiktoken without the possessive repetition of digits, which changes nothing there. Oniguruma does not read {1,3}+ as possessive but as a repeated {1,3}: only this form means the same in both syntaxes."

	^ self expression copyReplaceAll: '\p{N}{1,3}+' with: '\p{N}{1,3}'
]

{ #category : 'accessing' }
TokCl100kPattern class >> expressions [

	^ Dictionary new
		  at: self expression put: [ (self digits: 3) joinLastSpaces ];
		  at: self expressionOfBothSyntaxes put: [ (self digits: 3) joinLastSpaces ];
		  at: (self expressionForNumbers: '\p{N}{1,3}') put: [ self digits: 3 ];
		  at: (self expressionForNumbers: '\p{N}{1,2}') put: [ self digits: 2 ];
		  at: (self expressionForNumbers: '\p{N}') put: [ self digits: 1 ];
		  at: (self expressionForNumbers: '\p{N}+') put: [ self digits: SmallInteger maxVal ];
		  yourself
]

{ #category : 'accessing' }
TokCl100kPattern class >> expressionsOf: aSymbol [
	"Oniguruma reads the expression of tiktoken in another way."

	| expressions |
	expressions := self expressions.
	aSymbol = #oniguruma ifTrue: [ expressions removeKey: self expression ].
	^ expressions
]

{ #category : 'accessing' }
TokCl100kPattern class >> onigurumaFormOf: aString [

	^ aString = self expression
		  ifTrue: [ self expressionOfBothSyntaxes ]
		  ifFalse: [ nil ]
]

{ #category : 'private' }
TokCl100kPattern >> endFrom: index in: codes to: stop kinds: kinds [

	| code |
	code := codes at: index.
	code = 39 ifTrue: [
			| end |
			end := self
				       endOfContractionFrom: index
				       in: codes
				       to: stop
				       ignoringCase: true.
			end = 0 ifFalse: [ ^ end ] ].
	^ self
		  endOfWordFrom: index
		  in: codes
		  to: stop
		  kinds: kinds
		  ifNone: [
				  self
					  endOfRestFrom: index
					  in: codes
					  to: stop
					  kinds: kinds ]
]

{ #category : 'private' }
TokCl100kPattern >> endOfRestFrom: index in: codes to: stop kinds: kinds [
	"\p{N}{1,n}| ?[^\s\p{L}\p{N}]+[\r\n]*|\s*[\r\n]+|\s+(?!\S)|\s+"

	| kind first end last |
	kind := kinds at: (codes at: index).
	(kind bitAnd: 2) = 0 ifFalse: [
			^ self
				  endOfKind: 2
				  from: index + 1
				  in: codes
				  to: (stop min: index + digits - 1)
				  kinds: kinds ].
	first := ((codes at: index) = 32 and: [ index < stop ])
		         ifTrue: [ index + 1 ]
		         ifFalse: [ index ].
	((kinds at: (codes at: first)) bitAnd: 7) = 0 ifTrue: [
			end := self
				       endOfOtherFrom: first + 1
				       in: codes
				       to: stop
				       kinds: kinds.
			[ end < stop and: [ self isTail: (codes at: end + 1) ] ] whileTrue: [ end := end + 1 ].
			^ end ].
	end := self
		       endOfKind: 4
		       from: index
		       in: codes
		       to: stop
		       kinds: kinds.
	(joinsLastSpaces and: [ end = stop ]) ifTrue: [ ^ end ].
	last := end.
	[ last >= index and: [ ((kinds at: (codes at: last)) bitAnd: 64) = 0 ] ] whileTrue: [ last := last - 1 ].
	last < index ifFalse: [ ^ last ].
	^ (end = stop or: [ end = index ])
		  ifTrue: [ end ]
		  ifFalse: [ end - 1 ]
]

{ #category : 'private' }
TokCl100kPattern >> endOfWordFrom: index in: codes to: stop kinds: kinds ifNone: aBlock [
	"[^\r\n\p{L}\p{N}]?\p{L}+"

	| kind |
	kind := kinds at: (codes at: index).
	(kind bitAnd: 1) = 0 ifFalse: [
			^ self
				  endOfKind: 1
				  from: index + 1
				  in: codes
				  to: stop
				  kinds: kinds ].
	((kind bitAnd: 66) = 0 and: [ index < stop and: [ ((kinds at: (codes at: index + 1)) bitAnd: 1) ~= 0 ] ]) ifTrue: [
			^ self
				  endOfKind: 1
				  from: index + 2
				  in: codes
				  to: stop
				  kinds: kinds ].
	^ aBlock value
]

{ #category : 'initialization' }
TokCl100kPattern >> initialize [

	super initialize.
	joinsLastSpaces := false
]

{ #category : 'private' }
TokCl100kPattern >> isTail: aCodePoint [
	"[\r\n]"

	^ aCodePoint = 10 or: [ aCodePoint = 13 ]
]

{ #category : 'private' }
TokCl100kPattern >> joinLastSpaces [
	"\s++$"

	joinsLastSpaces := true
]

{ #category : 'private' }
TokCl100kPattern >> setDigits: anInteger [

	digits := anInteger
]
