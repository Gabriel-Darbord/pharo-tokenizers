"
I hold the added tokens of a tokenizer, and cut a text at them.

A token that the model knows has the number that the model gives it. The others get the next free numbers, in the order in which they are added.
"
Class {
	#name : 'TokAddedVocabulary',
	#superclass : 'Object',
	#instVars : [
		'tokensById',
		'matchedTexts',
		'idsByContent',
		'rawFinder',
		'normalizedFinder',
		'nextId'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'private' }
TokAddedVocabulary >> add: aToken text: aString id: anId [

	tokensById at: anId ifPresent: [ :known |
			(known hasOptionsOf: aToken) ifTrue: [ ^ self ].
			idsByContent removeKey: known content ifAbsent: [ nil ] ].
	aToken id: anId.
	tokensById at: anId put: aToken.
	matchedTexts at: anId put: aString.
	idsByContent at: aToken content put: anId
]

{ #category : 'adding' }
TokAddedVocabulary >> addAll: aCollection model: aModel normalizer: aNormalizer [
	"The model is asked for the numbers of the tokens that it has, and the normalizer, or nil, changes the text of the normalized ones."

	| seen |
	seen := Dictionary new.
	nextId := nextId max: aModel size.
	aCollection do: [ :each |
			each content ifNotEmpty: [ :content |
					| text id |
					text := (each isNormalized and: [ aNormalizer isNotNil ])
						        ifTrue: [ aNormalizer normalizeString: content ]
						        ifFalse: [ content ].
					id := seen at: content ifAbsent: [ (aModel idOfWritten: content) ifNil: [ idsByContent at: content ifAbsent: [ nil ] ] ].
					id ifNil: [
							id := nextId.
							nextId := nextId + 1 ].
					seen at: content put: id.
					self add: each text: text id: id ] ].
	self prepareFinders
]

{ #category : 'adding' }
TokAddedVocabulary >> addSpecialTokens: aCollection [
	"Associations from the text of each token to its number, or a dictionary of them."

	(Dictionary newFrom: aCollection) keysAndValuesDo: [ :text :id |
		self add: (TokAddedToken content: text) beSpecial text: text id: id ].
	self prepareFinders
]

{ #category : 'accessing' }
TokAddedVocabulary >> at: anId [
	"The added token with this number, or nil."

	^ tokensById at: anId ifAbsent: [ nil ]
]

{ #category : 'enumerating' }
TokAddedVocabulary >> cut: aText normalized: aBoolean keepingSpecial: keepsSpecial do: aBlock [
	"Give the parts of a text in order: the first and the last index, and the added token that this part is, or nil. With keepsSpecial, a special token in the text is text like any other."

	| codes start |
	codes := aText codes.
	start := 1.
	(aBoolean
		 ifTrue: [ normalizedFinder ]
		 ifFalse: [ rawFinder ]) in: codes do: [ :first :last :token |
			((keepsSpecial and: [ token isSpecial ]) or: [ token isSingleWord and: [ (self isWordIn: codes from: first to: last) not ] ])
				ifTrue: [ "Look on after the special token, but from the next character on for a word."
						(keepsSpecial and: [ token isSpecial ])
							ifTrue: [ last + 1 ]
							ifFalse: [ first + 1 ] ]
				ifFalse: [
						| from to |
						from := token takesLeft
							        ifTrue: [ self skipSpacesIn: codes before: first notBefore: start ]
							        ifFalse: [ first ].
						to := token takesRight
							      ifTrue: [ self skipSpacesIn: codes after: last ]
							      ifFalse: [ last ].
						start < from ifTrue: [ aBlock value: start value: from - 1 value: nil ].
						aBlock value: from value: to value: token.
						start := to + 1 ] ].
	start <= codes size ifTrue: [ aBlock value: start value: codes size value: nil ]
]

{ #category : 'accessing' }
TokAddedVocabulary >> highestId [

	^ tokensById keys inject: -1 into: [ :highest :each | highest max: each ]
]

{ #category : 'accessing' }
TokAddedVocabulary >> idOf: aString [

	^ idsByContent at: aString ifAbsent: [ nil ]
]

{ #category : 'accessing' }
TokAddedVocabulary >> idOfText: aString [
	"The number of the token that this text stands for in a text, after the normalizers. Nil when there is none."

	^ matchedTexts keyAtValue: aString ifAbsent: [ nil ]
]

{ #category : 'initialization' }
TokAddedVocabulary >> initialize [

	super initialize.
	tokensById := Dictionary new.
	matchedTexts := Dictionary new.
	idsByContent := Dictionary new.
	rawFinder := TokTokenFinder new.
	normalizedFinder := TokTokenFinder new.
	nextId := 0
]

{ #category : 'private' }
TokAddedVocabulary >> isWordIn: codes from: first to: last [
	"True when no word goes on before or after these characters."

	^ (first > 1 and: [ TokUnicode isWord: (codes at: first - 1) ]) not and: [
		  (last < codes size and: [ TokUnicode isWord: (codes at: last + 1) ]) not ]
]

{ #category : 'private' }
TokAddedVocabulary >> prepareFinders [
	"When two normalized tokens have the same form, the one with the lower number is found."

	| sorted |
	rawFinder := TokTokenFinder new.
	normalizedFinder := TokTokenFinder new.
	sorted := self tokens.
	sorted reverseDo: [ :each |
			| codes |
			codes := (TokText on: (matchedTexts at: each id)) codes.
			codes ifNotEmpty: [
					(each isNormalized
						 ifTrue: [ normalizedFinder ]
						 ifFalse: [ rawFinder ]) add: each as: codes ] ]
]

{ #category : 'accessing' }
TokAddedVocabulary >> size [

	^ tokensById size
]

{ #category : 'private' }
TokAddedVocabulary >> skipSpacesIn: codes after: anIndex [

	| index |
	index := anIndex.
	[ index < codes size and: [ TokUnicode isWhitespace: (codes at: index + 1) ] ] whileTrue: [ index := index + 1 ].
	^ index
]

{ #category : 'private' }
TokAddedVocabulary >> skipSpacesIn: codes before: anIndex notBefore: limit [

	| index |
	index := anIndex.
	[ index > limit and: [ TokUnicode isWhitespace: (codes at: index - 1) ] ] whileTrue: [ index := index - 1 ].
	^ index
]

{ #category : 'accessing' }
TokAddedVocabulary >> textOf: anId [
	"What is looked for in a text: the content of a token, after the normalizers when the token is a normalized one. Nil when there is no such token."

	^ matchedTexts at: anId ifAbsent: [ nil ]
]

{ #category : 'accessing' }
TokAddedVocabulary >> tokens [
	"In the order of their numbers."

	^ tokensById values sorted: [ :a :b | a id < b id ]
]
