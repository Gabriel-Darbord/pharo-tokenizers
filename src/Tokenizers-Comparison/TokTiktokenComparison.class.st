"
I compare the library with OpenAI's library tiktoken 0.14.0, on the .tiktoken files. reference_tiktoken.py writes what tiktoken answers, with the pattern and the special tokens that are in its code.

	(TokTiktokenComparison folder: '/tmp/comparison' name: 'cl100k_base') run; report

I give the library the name of a pattern. For each text I also check that the expression written in tiktoken, which is a variant with possessive quantifiers, cuts the text at the same places.
"
Class {
	#name : 'TokTiktokenComparison',
	#superclass : 'TokComparison',
	#instVars : [
		'pattern'
	],
	#category : 'Tokenizers-Comparison',
	#package : 'Tokenizers-Comparison'
}

{ #category : 'accessing' }
TokTiktokenComparison class >> newVersion [

	^ 'tiktoken'
]

{ #category : 'running' }
TokTiktokenComparison >> compareAll [

	self linesOf: self class newVersion do: [ :case |
			(case includesKey: 'pattern')
				ifTrue: [ self readEncoding: case ]
				ifFalse: [ self compareNew: case ] ]
]

{ #category : 'comparing' }
TokTiktokenComparison >> compareNew: aCase [

	| text ids encoding |
	text := aCase at: 'text'.
	ids := aCase at: 'ids'.
	encoding := tokenizer encode: text.
	self
		check: 'numbers'
		case: aCase
		expected: ids
		actual: encoding ids.
	self
		check: 'places'
		case: aCase
		expected: (aCase at: 'starts')
		actual: (encoding places collect: [ :each | each first - 1 ]).
	self
		check: 'count'
		case: aCase
		expected: ids size
		actual: (tokenizer countTokensIn: text).
	self
		check: 'decoded'
		case: aCase
		expected: text
		actual: (tokenizer decode: ids skipSpecialTokens: false).
	self
		check: 'decoded'
		case: aCase
		expected: (aCase at: 'half')
		actual: (tokenizer decode: ((2 to: ids size by: 2) collect: [ :i | ids at: i ]) skipSpecialTokens: false).
	tokenizer encodesSpecialTokens: true.
	self
		check: 'numbers'
		case: aCase
		expected: (aCase at: 'ordinary')
		actual: (tokenizer encode: text) ids.
	tokenizer encodesSpecialTokens: false.
	self
		check: 'pattern'
		case: aCase
		expected: (pattern matchesInString: text)
		actual: (tokenizer preTokenizer pattern matchesInString: text)
]

{ #category : 'private' }
TokTiktokenComparison >> readEncoding: aCase [

	pattern := TokRegexPattern regex: (aCase at: 'pattern') syntax: #fancy_regex.
	tokenizer := TokTokenizer
		             fromTiktokenFile: folder / 'encodings' / (name , '.tiktoken')
		             pattern: (name copyUpTo: $_) asSymbol
		             specialTokens: (aCase at: 'special')
]

{ #category : 'running' }
TokTiktokenComparison >> readTokenizer [
	"Read the encoding as the first answer of tiktoken says, and answer its tokenizer."

	self linesOf: self class newVersion do: [ :case |
			self readEncoding: case.
			^ tokenizer ].
	^ TokFileError signal: 'tiktoken gives no answer for ' , name
]

{ #category : 'private' }
TokTiktokenComparison >> reasonOf: aKey in: aCase expected: anAnswer [
	"There is one version of tiktoken, and it is right."

	^ nil
]
