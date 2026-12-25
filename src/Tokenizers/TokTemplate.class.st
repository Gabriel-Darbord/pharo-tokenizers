"
I am the step after the model: I say which tokens are put around one text, and around two.

	| template |
	template := TokTemplate
		            single: { TokTemplatePiece ids: #( 101 ) typeId: 0. TokTemplatePiece sequence: 0 typeId: 0. TokTemplatePiece ids: #( 102 ) typeId: 0 }
		            pair: { TokTemplatePiece sequence: 0 typeId: 0. TokTemplatePiece sequence: 1 typeId: 1 }.
	template countAddedTo: 1 ""2""

In a file I am a TemplateProcessing. The other types, BertProcessing and RobertaProcessing, say the same in fewer words, and the reader makes one of me.
"
Class {
	#name : 'TokTemplate',
	#superclass : 'TokStep',
	#instVars : [
		'single',
		'pair'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokTemplate class >> plain [
	"No token is added. The second text has the type 1."

	^ self single: { (TokTemplatePiece sequence: 0 typeId: 0) } pair: {
			  (TokTemplatePiece sequence: 0 typeId: 0).
			  (TokTemplatePiece sequence: 1 typeId: 1) }
]

{ #category : 'instance creation' }
TokTemplate class >> single: anArray pair: anotherArray [

	^ self new setSingle: anArray pair: anotherArray
]

{ #category : 'accessing' }
TokTemplate >> countAddedTo: aNumberOfTexts [
	"How many tokens I put around one or two texts."

	^ (self piecesFor: aNumberOfTexts) sumNumbers: [ :each | each ids size ]
]

{ #category : 'writing' }
TokTemplate >> fileNode [
	"A TemplateProcessing, or nil when I am plain. Tokens next to each other that have the same type are one piece."

	self isPlain ifTrue: [ ^ nil ].
	^ self nodeOfType: 'TemplateProcessing' with: {
			  ('single' -> (self nodesOf: single)).
			  ('pair' -> (self nodesOf: pair)) }
]

{ #category : 'testing' }
TokTemplate >> isPlain [
	"Whether I add no token, and give the second text the type 1."

	^ single size = 1 and: [
			  (single first isSequence: 0 typeId: 0) and: [
				  pair size = 2 and: [ (pair first isSequence: 0 typeId: 0) and: [ pair second isSequence: 1 typeId: 1 ] ] ] ]
]

{ #category : 'writing' }
TokTemplate >> nodesOf: pieces [
	"Consecutive special tokens of the same type form one piece, as the Python library writes them."

	| groups |
	groups := OrderedCollection new.
	pieces do: [ :each |
			(each sequence isNil and: [ groups isNotEmpty and: [ groups last sequence isNil and: [ groups last typeId = each typeId ] ] ])
				ifTrue: [ groups addLast: (TokTemplatePiece ids: groups removeLast ids asArray , each ids asArray typeId: each typeId) ]
				ifFalse: [ groups add: each ] ].
	^ groups collect: [ :each | each fileNode ] as: Array
]

{ #category : 'accessing' }
TokTemplate >> pair [
	"The pieces for two texts."

	^ pair
]

{ #category : 'accessing' }
TokTemplate >> piecesFor: aNumberOfTexts [

	^ aNumberOfTexts = 1
		  ifTrue: [ single ]
		  ifFalse: [ pair ]
]

{ #category : 'private' }
TokTemplate >> setSingle: anArray pair: anotherArray [

	single := anArray.
	pair := anotherArray
]

{ #category : 'accessing' }
TokTemplate >> single [
	"The pieces for one text."

	^ single
]
