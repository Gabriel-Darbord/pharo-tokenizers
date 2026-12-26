"
I cut where the script changes, as SentencePiece does when it is trained. Hiragana, Katakana and Han count as one script. Spaces and unassigned characters cut nothing.
"
Class {
	#name : 'TokScriptsPreTokenizer',
	#superclass : 'TokPreTokenizer',
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'writing' }
TokScriptsPreTokenizer >> fileNode [

	^ self nodeOfType: 'UnicodeScripts'
]

{ #category : 'splitting' }
TokScriptsPreTokenizer >> split: aText from: start to: stop do: aBlock [
	"The Python library loses what stands before the first character that has a script. When no character has one, it loses the whole text, and so do I."

	| codes scripts first last |
	codes := aText codes.
	scripts := TokUnicode scripts.
	last := 0.
	start to: stop do: [ :i |
			| script |
			script := scripts at: (codes at: i).
			(script ~= 0 and: [ script ~= last ]) ifTrue: [
					last = 0 ifFalse: [ aBlock value: first value: i - 1 ].
					first := i.
					last := script ] ].
	first ifNotNil: [ aBlock value: first value: stop ]
]
