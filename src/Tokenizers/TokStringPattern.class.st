"
I match a string as it is written. An empty string matches nothing.
"
Class {
	#name : 'TokStringPattern',
	#superclass : 'TokPattern',
	#instVars : [
		'codes'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokStringPattern class >> string: aString [

	^ self new setCodes: (TokText on: aString) codes
]

{ #category : 'writing' }
TokStringPattern >> fileNode [

	^ OrderedDictionary newFrom: { ('String' -> self string) }
]

{ #category : 'private' }
TokStringPattern >> matches: text at: anIndex [

	2 to: codes size do: [ :i | (text at: anIndex + i - 1) = (codes at: i) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'matching' }
TokStringPattern >> matchesIn: text from: start to: stop do: aBlock [

	| index last size first |
	size := codes size.
	size = 0 ifTrue: [ ^ self ].
	first := codes at: 1.
	last := stop - size + 1.
	index := start.
	[ index <= last ] whileTrue: [
			((text at: index) = first and: [ self matches: text at: index ])
				ifTrue: [
						aBlock value: index value: index + size - 1.
						index := index + size ]
				ifFalse: [ index := index + 1 ] ]
]

{ #category : 'private' }
TokStringPattern >> setCodes: aWordArray [

	codes := aWordArray
]

{ #category : 'accessing' }
TokStringPattern >> string [

	^ (TokText codes: codes) asString
]
