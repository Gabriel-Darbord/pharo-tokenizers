"
I am the model of BERT. I take the longest token that starts a word, then the longest one that goes on, and so to the end. A token that goes on starts with a prefix, most often ##. A word that cannot be cut so is one unknown token, and so is a word with too many characters.

	| model |
	model := TokWordPiece
		         vocabulary: (TokVocabulary fromStrings: #( '[UNK]' 'un' '##aff' '##able' ))
		         unknown: '[UNK]'
		         prefix: '##'
		         longestWord: 100.
	model tokensOf: 'unaffable' ""#('un' '##aff' '##able')""
"
Class {
	#name : 'TokWordPiece',
	#superclass : 'TokModel',
	#instVars : [
		'trie',
		'prefix',
		'prefixNode',
		'unknownId',
		'longestWord',
		'unknown'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokWordPiece class >> vocabulary: aVocabulary unknown: aString prefix: anotherString longestWord: anIntegerOrNil [
	"With nil, a word can have any length."

	^ self new
		  setVocabulary: aVocabulary
		  unknown: aString
		  prefix: anotherString
		  longestWord: anIntegerOrNil
]

{ #category : 'writing' }
TokWordPiece >> fileNode [

	^ self nodeOfType: 'WordPiece' with: {
			  ('unk_token' -> unknown).
			  ('continuing_subword_prefix' -> prefix).
			  ('max_input_chars_per_word' -> longestWord).
			  ('vocab' -> self fileVocabulary) }
]

{ #category : 'accessing' }
TokWordPiece >> longestWord [
	"A word of more characters is unknown. Nil for no limit."

	^ longestWord
]

{ #category : 'accessing' }
TokWordPiece >> prefix [

	^ prefix
]

{ #category : 'private' }
TokWordPiece >> setVocabulary: aVocabulary unknown: aString prefix: anotherString longestWord: anIntegerOrNil [

	| codes |
	vocabulary := aVocabulary.
	unknown := aString.
	unknownId := vocabulary idOf: aString.
	prefix := anotherString.
	longestWord := anIntegerOrNil.
	trie := TokTrie new.
	trie addVocabulary: vocabulary.
	codes := (TokText on: prefix) codes.
	prefixNode := trie nodeOf: codes from: 1 to: codes size
]

{ #category : 'tokenizing' }
TokWordPiece >> tokensOf: codes from: start to: stop [

	| list first |
	(longestWord isNotNil and: [ stop - start >= longestWord ]) ifTrue: [ ^ self unknownOfSize: stop - start + 1 ].
	list := TokTokenList new: 4.
	first := start.
	[ first <= stop ] whileTrue: [
			| node index last id |
			node := first = start
				        ifTrue: [ 0 ]
				        ifFalse: [ prefixNode ].
			index := first.
			last := 0.
			[ node isNotNil and: [ index <= stop and: [ (node := trie childOf: node with: (codes at: index)) isNotNil ] ] ] whileTrue: [
					(trie valueOf: node) ifNotNil: [ :value |
							id := value.
							last := index ].
					index := index + 1 ].
			last = 0 ifTrue: [ ^ self unknownOfSize: stop - start + 1 ].
			list add: id from: first - start + 1 to: last - start + 1.
			first := last + 1 ].
	^ list
]

{ #category : 'accessing' }
TokWordPiece >> unknown [
	"The token for a word that I cannot cut."

	^ unknown
]

{ #category : 'private' }
TokWordPiece >> unknownOfSize: anInteger [

	^ (TokTokenList new: 1)
		  add: (unknownId ifNil: [ self unknownWithoutId ]) from: 1 to: anInteger;
		  yourself
]
