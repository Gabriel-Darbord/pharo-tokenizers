"
I put characters in front of a text that is not empty.
"
Class {
	#name : 'TokPrependNormalizer',
	#superclass : 'TokNormalizer',
	#instVars : [
		'codes'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokPrependNormalizer class >> prefix: aString [

	^ self new setPrefix: aString
]

{ #category : 'writing' }
TokPrependNormalizer >> fileNode [

	^ self nodeOfType: 'Prepend' with: { 'prepend' -> (TokText codes: codes) asString }
]

{ #category : 'normalizing' }
TokPrependNormalizer >> normalize: aText [

	| builder |
	(aText isEmpty or: [ codes isEmpty ]) ifTrue: [ ^ aText ].
	builder := TokTextBuilder on: aText.
	builder add: codes first change: 0.
	2 to: codes size do: [ :i | builder add: (codes at: i) change: 1 ].
	builder add: (aText at: 1) change: 1.
	builder keepTo: aText size.
	^ builder text
]

{ #category : 'private' }
TokPrependNormalizer >> setPrefix: aString [

	codes := (TokText on: aString) codes
]
