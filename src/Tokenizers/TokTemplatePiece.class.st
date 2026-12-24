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

{ #category : 'accessing' }
TokTemplatePiece >> ids [

	^ ids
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
