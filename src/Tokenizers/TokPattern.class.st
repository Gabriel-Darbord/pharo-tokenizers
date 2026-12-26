"
I find the places in a text where something matches: a fixed string, or a regular expression.

The regular expressions in the files of tokenizers are written for Oniguruma, or for the Rust library fancy-regex. I know a few of them by heart, those of GPT-2 and of OpenAI's later models, which most files repeat: a class written for each is many times faster than any regex engine. TokRegexPattern runs the others.

	| pattern |
	pattern := TokPattern regex: '\p{N}{1,3}' syntax: #oniguruma.
	pattern matchesInString: 'in 2026' ""{ 4 to: 6. 7 to: 7 }""
"
Class {
	#name : 'TokPattern',
	#superclass : 'Object',
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'testing' }
TokPattern class >> isAbstract [

	^ self == TokPattern
]

{ #category : 'instance creation' }
TokPattern class >> regex: aString [
	"What fancy-regex and most other engines read in aString."

	^ self regex: aString syntax: #fancy_regex
]

{ #category : 'instance creation' }
TokPattern class >> regex: aString syntax: aSymbol [
	"aSymbol is #oniguruma or #fancy_regex."

	^ (TokScannerPattern for: aString syntax: aSymbol)
		  ifNil: [ TokRegexPattern regex: aString syntax: aSymbol ]
		  ifNotNil: [ :scanner | scanner setExpression: aString syntax: aSymbol ]
]

{ #category : 'instance creation' }
TokPattern class >> string: aString [

	^ TokStringPattern string: aString
]

{ #category : 'writing' }
TokPattern >> fileNode [
	"The value of the key pattern in a tokenizer.json."

	^ TokFileError signal: ('{1} has no form in a tokenizer.json.' format: { self class name })
]

{ #category : 'matching' }
TokPattern >> matchesIn: codes from: start to: stop do: aBlock [
	"Give the first and the last index of each match, in order and without overlap. The last index of an empty match is before the first one. What is outside start and stop does not exist for the pattern."

	self subclassResponsibility
]

{ #category : 'matching' }
TokPattern >> matchesInString: aString [

	| codes |
	codes := (TokText on: aString) codes.
	^ Array streamContents: [ :out |
			  self
				  matchesIn: codes
				  from: 1
				  to: codes size
				  do: [ :start :stop | out nextPut: (start to: stop) ] ]
]

{ #category : 'writing' }
TokPattern >> regexNodeOf: aString syntax: aSymbol [

	^ OrderedDictionary newFrom: { ('Regex' -> (OrderedDictionary newFrom: {
				    ('pattern' -> aString).
				    ('syntax' -> aSymbol asString) })) }
]
