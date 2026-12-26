"
My pieces are the runs of word characters, and the runs of what is neither a word character nor white space: \w+|[^\w\s]+ .

	TokWhitespacePreTokenizer new piecesOf: 'it''s: a' ""#('it' '''' 's' ':' 'a')""
"
Class {
	#name : 'TokWhitespacePreTokenizer',
	#superclass : 'TokPreTokenizer',
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'writing' }
TokWhitespacePreTokenizer >> fileNode [

	^ self nodeOfType: 'Whitespace'
]

{ #category : 'splitting' }
TokWhitespacePreTokenizer >> split: aText from: start to: stop do: aBlock [

	| codes flags index |
	codes := aText codes.
	flags := TokUnicode flags.
	index := start.
	[ index <= stop ] whileTrue: [
			| kind first |
			first := index.
			kind := (flags at: (codes at: index)) bitAnd: 3.
			[
				index := index + 1.
				index <= stop and: [ ((flags at: (codes at: index)) bitAnd: 3) = kind ] ] whileTrue.
			(kind bitAnd: 1) = 0 ifTrue: [ aBlock value: first value: index - 1 ] ]
]
