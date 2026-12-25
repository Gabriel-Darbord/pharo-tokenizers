"
I put a string in place of each match of a pattern.

	(TokReplaceNormalizer pattern: (TokPattern string: ' ') content: '_') normalizeString: 'a b c' ""'a_b_c'""
"
Class {
	#name : 'TokReplaceNormalizer',
	#superclass : 'TokNormalizer',
	#instVars : [
		'pattern',
		'content'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokReplaceNormalizer class >> pattern: aPattern content: aString [

	^ self new setPattern: aPattern content: (TokText on: aString) codes
]

{ #category : 'writing' }
TokReplaceNormalizer >> fileNode [

	^ self nodeOfType: 'Replace' with: { 'pattern' -> pattern fileNode. 'content' -> (TokText codes: content) asString }
]

{ #category : 'normalizing' }
TokReplaceNormalizer >> normalize: aText [

	| builder next |
	builder := nil.
	next := 1.
	pattern
		matchesIn: aText codes
		from: 1
		to: aText size
		do: [ :start :stop |
				builder ifNil: [ builder := TokTextBuilder on: aText ].
				builder keepTo: start - 1.
				builder skip: stop - start + 1.
				content do: [ :each | builder add: each change: 1 ].
				next := stop + 1 ].
	builder ifNil: [ ^ aText ].
	builder keepTo: aText size.
	^ builder text
]

{ #category : 'private' }
TokReplaceNormalizer >> setPattern: aPattern content: aWordArray [

	pattern := aPattern.
	content := aWordArray
]
