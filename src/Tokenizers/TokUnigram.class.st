"
I am the model of SentencePiece that T5 and XLM-RoBERTa use. Each token has a score, the logarithm of how likely it is. Of all the ways to cut a piece, I take the one with the highest sum, which the algorithm of Viterbi finds in one walk.

A character that no token covers is unknown, and costs 10 more than the worst token. Unknown characters that follow each other are one token, or the tokens of their bytes when the vocabulary has them.

	| model |
	model := TokUnigram tokens: #( '<unk>' 'a' 'b' 'ab' ) scores: #( 0.0 -2.0 -2.0 -3.0 ) unknownId: 0.
	model tokensOf: 'aab' ""#('a' 'ab')""
"
Class {
	#name : 'TokUnigram',
	#superclass : 'TokModel',
	#instVars : [
		'scores',
		'trie',
		'unknownId',
		'unknownScore',
		'byteIds'
	],
	#category : 'Tokenizers-Models',
	#package : 'Tokenizers',
	#tag : 'Models'
}

{ #category : 'instance creation' }
TokUnigram class >> table: aStringTable scores: anArray unknownId: anIntegerOrNil byteFallback: aBoolean [

	anIntegerOrNil ifNotNil: [ :id |
			id < aStringTable size ifFalse: [
				TokFileError signal: ('Unigram: the unknown token has the number {1}, which is not in the vocabulary.' format: { id }) ] ].
	^ self new
		  setTable: aStringTable
		  scores: anArray
		  unknownId: anIntegerOrNil
		  byteFallback: aBoolean
]

{ #category : 'instance creation' }
TokUnigram class >> tokens: aCollection scores: anArray unknownId: anIntegerOrNil [

	| table |
	table := TokStringTable new.
	aCollection do: [ :each | table addString: each ].
	^ self
		  table: table
		  scores: anArray
		  unknownId: anIntegerOrNil
		  byteFallback: false
]

{ #category : 'private' }
TokUnigram >> extend: position in: codes offset: offset limit: length best: best from: from ids: ids [
	"best at: i + 1 is the best sum for the first i characters. Of equal sums the first one stays."

	| score node index isCovered |
	score := best at: position.
	node := 0.
	index := position.
	isCovered := false.
	[ index <= length and: [ (node := trie childOf: node with: (codes at: offset + index)) isNotNil ] ] whileTrue: [
			(trie valueOf: node) ifNotNil: [ :id |
					self
						reach: index + 1
						with: (scores at: id + 1) + score
						id: id
						start: position
						best: best
						from: from
						ids: ids.
					index = position ifTrue: [ isCovered := true ] ].
			index := index + 1 ].
	isCovered ifFalse: [
			self
				reach: position + 1
				with: unknownScore + score
				id: (unknownId ifNil: [ self unknownWithoutId ])
				start: position
				best: best
				from: from
				ids: ids ]
]

{ #category : 'writing' }
TokUnigram >> fileNode [

	^ self nodeOfType: 'Unigram' with: {
			  ('unk_id' -> unknownId).
			  ('vocab' -> (TokFileVocabulary strings: vocabulary table scores: scores)).
			  ('byte_fallback' -> byteIds isNotNil) }
]

{ #category : 'private' }
TokUnigram >> namedTokensOf: codes offset: offset list: aTokenList [
	"Put the tokens in the order of the text. A run of unknown characters can be a token of the vocabulary as a whole, or be written with the tokens of its bytes."

	| result |
	result := TokTokenList new: aTokenList size.
	aTokenList size to: 1 by: -1 do: [ :i |
			| id first last |
			id := aTokenList ids at: i.
			first := aTokenList firsts at: i.
			last := aTokenList lasts at: i.
			id = unknownId
				ifFalse: [ result add: id from: first to: last ]
				ifTrue: [
						| bytes |
						bytes := TokUTF8 bytesOf: codes from: offset + first to: offset + last.
						id := vocabulary idOfBytes: bytes.
						(id isNil and: [ byteIds isNotNil and: [ bytes allSatisfy: [ :byte | (byteIds at: byte + 1) isNotNil ] ] ])
							ifTrue: [ bytes do: [ :byte | result add: (byteIds at: byte + 1) from: first to: last ] ]
							ifFalse: [ result add: (id ifNil: [ unknownId ]) from: first to: last ] ] ].
	^ result
]

{ #category : 'private' }
TokUnigram >> reach: index with: aScore id: anId start: position best: best from: from ids: ids [

	| known |
	known := best at: index.
	(known isNil or: [ aScore > known ]) ifFalse: [ ^ self ].
	best at: index put: aScore.
	from at: index put: position.
	ids at: index put: anId
]

{ #category : 'accessing' }
TokUnigram >> scoreOf: anId [

	^ scores at: anId + 1
]

{ #category : 'private' }
TokUnigram >> setTable: aStringTable scores: anArray unknownId: anIntegerOrNil byteFallback: aBoolean [

	vocabulary := TokVocabulary list: aStringTable.
	scores := anArray.
	unknownId := anIntegerOrNil.
	unknownScore := scores inject: Float infinity into: [ :least :each | least min: each ].
	unknownScore := unknownScore - 10.0.
	trie := TokTrie new.
	trie addVocabulary: vocabulary.
	aBoolean ifTrue: [ byteIds := vocabulary byteTokenIds ]
]

{ #category : 'tokenizing' }
TokUnigram >> tokensOf: codes from: start to: stop [

	| length best from ids list last |
	length := stop - start + 1.
	best := Array new: length + 1.
	from := Array new: length + 1.
	ids := Array new: length + 1.
	best at: 1 put: 0.0.
	1 to: length do: [ :position |
			self
				extend: position
				in: codes
				offset: start - 1
				limit: length
				best: best
				from: from
				ids: ids ].
	list := TokTokenList new: length.
	last := length.
	[ last > 0 ] whileTrue: [
			| first id |
			first := from at: last + 1.
			id := ids at: last + 1.
			"The tokens are found from the end."
			(id = unknownId and: [ list size > 0 and: [ (list ids at: list size) = unknownId ] ])
				ifTrue: [ list firsts at: list size put: first ]
				ifFalse: [ list add: id from: first to: last ].
			last := first - 1 ].
	^ self namedTokensOf: codes offset: start - 1 list: list
]
