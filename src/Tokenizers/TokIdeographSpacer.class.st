"
I am a part of TokBertNormalizer: I put a space on each side of a Chinese character, so that it becomes a word.
"
Class {
	#name : 'TokIdeographSpacer',
	#superclass : 'TokNormalizer',
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'normalizing' }
TokIdeographSpacer >> normalize: aText [

	| builder codes |
	codes := aText codes.
	(codes anySatisfy: [ :each | TokUnicode isIdeograph: each ]) ifFalse: [ ^ aText ].
	builder := TokTextBuilder on: aText.
	1 to: codes size do: [ :i |
			(TokUnicode isIdeograph: (codes at: i))
				ifFalse: [ builder keep ]
				ifTrue: [
						builder add: 32 change: 0.
						builder add: (codes at: i) change: 1.
						builder add: 32 change: 1 ] ].
	^ builder text
]
