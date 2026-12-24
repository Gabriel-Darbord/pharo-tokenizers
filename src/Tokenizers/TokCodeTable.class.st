"
I hold one value for each of the 1,114,112 code points of Unicode, in little memory.

I keep blocks of 256 values, and equal blocks are one object. My values are bytes, or any object when I am made from a dictionary, where nil means no value.

	(TokCodeTable fromRuns: #[ 97 0 26 1 5 0 ]) at: $b asInteger ""1""
"
Class {
	#name : 'TokCodeTable',
	#superclass : 'Object',
	#instVars : [
		'blocks'
	],
	#category : 'Tokenizers-Unicode',
	#package : 'Tokenizers',
	#tag : 'Unicode'
}

{ #category : 'instance creation' }
TokCodeTable class >> fromDictionary: aDictionary [
	"The keys are code points."

	^ self new setBlocksFrom: aDictionary
]

{ #category : 'instance creation' }
TokCodeTable class >> fromRuns: aByteArray [
	"Read pairs of a length, as a variable-length integer, and the value of that many code points. What is after the last run has the value 0."

	| values reader start |
	values := ByteArray new: 16r110000.
	start := 1.
	reader := TokVariableIntegerReader on: aByteArray.
	[ reader atEnd ] whileFalse: [
			| length value |
			length := reader next.
			value := reader nextByte.
			value = 0 ifFalse: [ values from: start to: start + length - 1 put: value ].
			start := start + length ].
	^ self new setBlocksOf: values
]

{ #category : 'accessing' }
TokCodeTable >> at: aCodePoint [

	^ (blocks at: (aCodePoint bitShift: -8) + 1) at: (aCodePoint bitAnd: 255) + 1
]

{ #category : 'private' }
TokCodeTable >> setBlocksFrom: aDictionary [

	blocks := Array new: 4352 withAll: (Array new: 256).
	aDictionary keysAndValuesDo: [ :code :value |
			| index block |
			index := (code bitShift: -8) + 1.
			block := blocks at: index.
			block == blocks last ifTrue: [ block := blocks at: index put: (Array new: 256) ].
			block at: (code bitAnd: 255) + 1 put: value ]
]

{ #category : 'private' }
TokCodeTable >> setBlocksOf: aByteArray [

	| shared |
	shared := Dictionary new.
	blocks := (1 to: aByteArray size by: 256) collect: [ :start |
			          | block |
			          block := aByteArray copyFrom: start to: start + 255.
			          shared at: block ifAbsentPut: [ block ] ]
]
