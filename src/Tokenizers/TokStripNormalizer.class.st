"
I leave out the white space at the start of a text, at its end, or both.
"
Class {
	#name : 'TokStripNormalizer',
	#superclass : 'TokNormalizer',
	#instVars : [
		'left',
		'right'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokStripNormalizer class >> left: aBoolean right: anotherBoolean [

	^ self new setLeft: aBoolean right: anotherBoolean
]

{ #category : 'writing' }
TokStripNormalizer >> fileNode [

	^ self nodeOfType: 'Strip' with: { 'strip_left' -> left. 'strip_right' -> right }
]

{ #category : 'normalizing' }
TokStripNormalizer >> normalize: aText [

	| codes first last |
	codes := aText codes.
	first := 1.
	last := codes size.
	left ifTrue: [ [ first <= last and: [ TokUnicode isWhitespace: (codes at: first) ] ] whileTrue: [ first := first + 1 ] ].
	right ifTrue: [ [ last >= first and: [ TokUnicode isWhitespace: (codes at: last) ] ] whileTrue: [ last := last - 1 ] ].
	^ aText copyFrom: first to: last
]

{ #category : 'private' }
TokStripNormalizer >> setLeft: aBoolean right: anotherBoolean [

	left := aBoolean.
	right := anotherBoolean
]
