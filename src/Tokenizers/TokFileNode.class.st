"
I am an object of a tokenizer.json, with the name of the place where it stands. I give the values of its keys, and check that they are what the reader expects.

	| node |
	node := TokFileNode name: 'padding' members: (Dictionary with: 'pad_id' -> 3).
	node integerAt: 'pad_id'. ""3""
	node stringAt: 'pad_token'
"
Class {
	#name : 'TokFileNode',
	#superclass : 'Object',
	#instVars : [
		'name',
		'members'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokFileNode class >> name: aString members: aDictionary [

	^ self new setName: aString members: aDictionary
]

{ #category : 'instance creation' }
TokFileNode class >> name: aString value: anObject [

	anObject isDictionary ifFalse: [ TokFileError signal: ('{1}: expected an object.' format: { aString }) ].
	^ self name: aString members: anObject
]

{ #category : 'reading' }
TokFileNode >> arrayAt: aKey [

	^ self
		  check: (self valueAt: aKey)
		  at: aKey
		  is: [ :value | value isArray ]
		  named: 'an array'
]

{ #category : 'accessing' }
TokFileNode >> at: aKey [
	"Answer nil when the key is missing or null."

	^ members at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
TokFileNode >> at: aKey put: anObject [

	members at: aKey put: anObject
]

{ #category : 'reading' }
TokFileNode >> booleanAt: aKey [

	^ self
		  check: (self valueAt: aKey)
		  at: aKey
		  is: [ :value | value = true or: [ value = false ] ]
		  named: 'true or false'
]

{ #category : 'reading' }
TokFileNode >> booleanAt: aKey default: aBoolean [

	^ (self has: aKey)
		  ifTrue: [ self booleanAt: aKey ]
		  ifFalse: [ aBoolean ]
]

{ #category : 'reading' }
TokFileNode >> characterAt: aKey [

	^ (self
		   check: (self valueAt: aKey)
		   at: aKey
		   is: [ :value | value isString and: [ value size = 1 ] ]
		   named: 'exactly one character') first
]

{ #category : 'private' }
TokFileNode >> check: anObject at: aKey is: aBlock named: aString [

	(aBlock value: anObject) ifFalse: [
			self signal: ('the key "{1}" must be {2}' format: {
						 aKey.
						 aString }) ].
	^ anObject
]

{ #category : 'testing' }
TokFileNode >> has: aKey [
	"Whether there is a value that is not null."

	^ (self at: aKey) isNotNil
]

{ #category : 'testing' }
TokFileNode >> includesKey: aKey [

	^ members includesKey: aKey
]

{ #category : 'reading' }
TokFileNode >> integerAt: aKey [
	"No number of a tokenizer.json that I am asked for can be negative."

	^ self
		  check: (self valueAt: aKey)
		  at: aKey
		  is: [ :value | value isInteger and: [ value >= 0 ] ]
		  named: 'a positive integer'
]

{ #category : 'reading' }
TokFileNode >> integerAt: aKey default: anInteger [

	^ (self has: aKey)
		  ifTrue: [ self integerAt: aKey ]
		  ifFalse: [ anInteger ]
]

{ #category : 'reading' }
TokFileNode >> integerOrNilAt: aKey [
	"The key can be null, but it must be there."

	(self includesKey: aKey) ifFalse: [ ^ self valueAt: aKey ].
	^ self integerAt: aKey default: nil
]

{ #category : 'accessing' }
TokFileNode >> keys [

	^ members keys
]

{ #category : 'enumerating' }
TokFileNode >> keysDo: aBlock [

	members keysDo: aBlock
]

{ #category : 'accessing' }
TokFileNode >> members [

	^ members
]

{ #category : 'accessing' }
TokFileNode >> name [

	^ name
]

{ #category : 'private' }
TokFileNode >> nameOf: aKey [

	^ name ifEmpty: [ aKey ] ifNotEmpty: [
			  '{1}.{2}' format: {
					  name.
					  aKey } ]
]

{ #category : 'reading' }
TokFileNode >> nodeAt: aKey [

	^ self class name: (self nameOf: aKey) value: (self valueAt: aKey)
]

{ #category : 'reading' }
TokFileNode >> nodeOrNilAt: aKey [

	^ (self has: aKey) ifTrue: [ self nodeAt: aKey ]
]

{ #category : 'reading' }
TokFileNode >> nodesAt: aKey [

	^ (self arrayAt: aKey) withIndexCollect: [ :each :index |
			  self class
				  name: ('{1}[{2}]' format: {
							   (self nameOf: aKey).
							   (index - 1) })
				  value: each ]
]

{ #category : 'printing' }
TokFileNode >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << name << ' ' << self type << ')'
]

{ #category : 'accessing' }
TokFileNode >> removeKey: aKey [

	members removeKey: aKey ifAbsent: [ ]
]

{ #category : 'private' }
TokFileNode >> setName: aString members: aDictionary [

	name := aString.
	members := aDictionary
]

{ #category : 'error handling' }
TokFileNode >> signal: aString [

	^ TokFileError signal: ('{1}: {2}.' format: {
				   name.
				   aString })
]

{ #category : 'error handling' }
TokFileNode >> signalUnknownType [

	^ self signal: (self type
			   ifEmpty: [ 'the step has no type' ]
			   ifNotEmpty: [ :type | 'the type "{1}" is not one that I know here' format: { type } ])
]

{ #category : 'reading' }
TokFileNode >> stringAt: aKey [

	^ self
		  check: (self valueAt: aKey)
		  at: aKey
		  is: [ :value | value isString ]
		  named: 'a string'
]

{ #category : 'reading' }
TokFileNode >> stringOrNilAt: aKey [

	^ (self has: aKey) ifTrue: [ self stringAt: aKey ]
]

{ #category : 'accessing' }
TokFileNode >> type [
	"The string that says what kind of step I am, or an empty string."

	| type |
	type := members at: 'type' ifAbsent: [ nil ].
	^ type isString
		  ifTrue: [ type ]
		  ifFalse: [ '' ]
]

{ #category : 'reading' }
TokFileNode >> valueAt: aKey [

	^ (self at: aKey) ifNil: [ self signal: ('the key "{1}" is missing' format: { aKey }) ]
]
