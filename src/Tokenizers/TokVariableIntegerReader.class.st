"
I read integers written with seven bits in each byte, the lowest first. The high bit says that another byte follows.

	(TokVariableIntegerReader on: #[ 16rAC 2 ]) next ""300""
"
Class {
	#name : 'TokVariableIntegerReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position'
	],
	#category : 'Tokenizers-Unicode',
	#package : 'Tokenizers',
	#tag : 'Unicode'
}

{ #category : 'instance creation' }
TokVariableIntegerReader class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'reading' }
TokVariableIntegerReader >> atEnd [

	^ position >= bytes size
]

{ #category : 'reading' }
TokVariableIntegerReader >> next [

	| result shift byte |
	result := shift := 0.
	[
		byte := self nextByte.
		result := result + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte > 127 ] whileTrue.
	^ result
]

{ #category : 'reading' }
TokVariableIntegerReader >> nextByte [

	position := position + 1.
	^ bytes at: position
]

{ #category : 'private' }
TokVariableIntegerReader >> setBytes: aByteArray [

	bytes := aByteArray.
	position := 0
]
