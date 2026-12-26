"
I match a regular expression, as the library tokenizers reads it.

I am small on purpose. I know what the expressions of tokenizers use: classes of characters with one inside another and with &&, the categories and scripts of Unicode 16, groups, alternatives, greedy, lazy and possessive repetitions, looking ahead and behind, and the anchors. Anything else, a back reference for example, is an error that names it.

There are two syntaxes. A file of version 1.0 holds expressions for Oniguruma, whose \w, ^ and $ are not those of the other engines. The ones that a file of version 2.0 marks fancy_regex are read as Rust reads them, and so is the pattern of a .tiktoken file.

	(TokRegexPattern regex: '[a-z&&[^aeiou]]+' syntax: #oniguruma) matchesInString: 'pharo' ""{ 1 to: 2. 4 to: 4 }""

I match by trying: each node of the expression tells what comes after it where it can end, and takes another way when that fails.
"
Class {
	#name : 'TokRegexPattern',
	#superclass : 'TokPattern',
	#instVars : [
		'expression',
		'root',
		'syntax'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexPattern class >> regex: aString syntax: aSymbol [

	^ self new setExpression: aString syntax: aSymbol root: (TokRegexParser parse: aString syntax: aSymbol)
]

{ #category : 'accessing' }
TokRegexPattern >> expression [

	^ expression
]

{ #category : 'writing' }
TokRegexPattern >> fileNode [

	^ self regexNodeOf: expression syntax: syntax
]

{ #category : 'matching' }
TokRegexPattern >> matchesIn: codes from: start to: stop do: aBlock [
	"An empty match just after another match does not count."

	| index last subject |
	subject := TokRegexSubject codes: codes from: start to: stop.
	index := start.
	last := start - 2.
	[ index <= (stop + 1) ] whileTrue: [
			| end |
			subject startMatch.
			end := root matchAt: index in: subject then: [ :next | next ].
			end = index ifTrue: [
					end := last = (index - 1)
						       ifTrue: [ nil ]
						       ifFalse: [
								       aBlock value: index value: index - 1.
								       nil ] ].
			end ifNil: [ index := index + 1 ] ifNotNil: [
					aBlock value: index value: end - 1.
					last := end - 1.
					index := end ] ]
]

{ #category : 'printing' }
TokRegexPattern >> printOn: aStream [

	super printOn: aStream.
	aStream
		<< '(';
		print: expression;
		<< ')'
]

{ #category : 'private' }
TokRegexPattern >> setExpression: aString syntax: aSymbol root: aNode [

	expression := aString.
	syntax := aSymbol asSymbol.
	root := aNode
]

{ #category : 'accessing' }
TokRegexPattern >> syntax [
	"#oniguruma or #fancy_regex."

	^ syntax
]
