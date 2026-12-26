"
I am one part of a TokTemplate: the place of a text, or tokens that are added.
"
Class {
	#name : 'TokTemplatePiece',
	#superclass : 'Object',
	#instVars : [
		'sequence',
		'ids',
		'typeId'
	],
	#category : 'Tokenizers-Core',
	#package : 'Tokenizers',
	#tag : 'Core'
}

{ #category : 'instance creation' }
TokTemplatePiece class >> ids: anArray typeId: anInteger [

	^ self new setSequence: nil ids: anArray typeId: anInteger
]

{ #category : 'instance creation' }
TokTemplatePiece class >> sequence: aNumber typeId: anInteger [
	"The number is 0 for the first text, and 1 for the second one."

	^ self new setSequence: aNumber ids: #(  ) typeId: anInteger
]

{ #category : 'writing' }
TokTemplatePiece >> fileNode [
	"The type is left out when it is 0, as tokenizers 1.0 writes it."

	| node |
	node := OrderedDictionary new.
	sequence ifNil: [ node at: 'ids' put: ids asArray ] ifNotNil: [ node at: 'seq' put: (#( 'A' 'B' ) at: sequence + 1) ].
	typeId = 0 ifFalse: [ node at: 'type_id' put: typeId ].
	^ node
]

{ #category : 'accessing' }
TokTemplatePiece >> ids [

	^ ids
]

{ #category : 'testing' }
TokTemplatePiece >> isSequence: aNumber typeId: anInteger [

	^ sequence = aNumber and: [ typeId = anInteger ]
]

{ #category : 'accessing' }
TokTemplatePiece >> sequence [
	"0, 1, or nil for added tokens."

	^ sequence
]

{ #category : 'private' }
TokTemplatePiece >> setSequence: aNumber ids: anArray typeId: anInteger [

	sequence := aNumber.
	ids := anArray.
	typeId := anInteger
]

{ #category : 'accessing' }
TokTemplatePiece >> typeId [

	^ typeId
]
