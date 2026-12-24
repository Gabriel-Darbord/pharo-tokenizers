"
I cut a text as GPT-2 does: English contractions, words, numbers and signs, each with the space before it, and the white space that is left.

	((TokPattern regex: TokGPT2Pattern expression) matchesInString: 'It''s 2026 !') size ""4""
"
Class {
	#name : 'TokGPT2Pattern',
	#superclass : 'TokScannerPattern',
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'accessing' }
TokGPT2Pattern class >> expression [

	^ '''s|''t|''re|''ve|''m|''ll|''d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+'
]

{ #category : 'accessing' }
TokGPT2Pattern class >> expressions [

	^ Dictionary with: self expression -> [ self new ]
]

{ #category : 'private' }
TokGPT2Pattern >> endFrom: index in: codes to: stop kinds: kinds [

	| code kind first |
	code := codes at: index.
	first := index.
	code = 39 ifTrue: [
			| end |
			end := self
				       endOfContractionFrom: index
				       in: codes
				       to: stop
				       ignoringCase: false.
			end = 0 ifFalse: [ ^ end ] ].
	(code = 32 and: [ index < stop ]) ifTrue: [ first := index + 1 ].
	kind := kinds at: (codes at: first).
	(kind bitAnd: 1) = 0 ifFalse: [
			^ self
				  endOfKind: 1
				  from: first + 1
				  in: codes
				  to: stop
				  kinds: kinds ].
	(kind bitAnd: 2) = 0 ifFalse: [
			^ self
				  endOfKind: 2
				  from: first + 1
				  in: codes
				  to: stop
				  kinds: kinds ].
	(kind bitAnd: 4) = 0 ifTrue: [
			^ self
				  endOfOtherFrom: first + 1
				  in: codes
				  to: stop
				  kinds: kinds ].
	^ self
		  endOfSpaceFrom: index
		  in: codes
		  to: stop
		  kinds: kinds
]
