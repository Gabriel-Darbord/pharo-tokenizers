"
I cut a text as GPT-4o does, with the expression that OpenAI calls o200k_base. A word also ends where a small letter meets a capital, marks belong to words, and a contraction stays with its word. Mistral's Tekken expression is the same without contractions, and with one digit in a piece.

	((TokPattern regex: TokO200kPattern expression) matchesInString: 'helloWorld don''t') size ""3""
"
Class {
	#name : 'TokO200kPattern',
	#superclass : 'TokCl100kPattern',
	#instVars : [
		'contractions'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokO200kPattern class >> digits: anInteger contractions: aBoolean [

	^ (self digits: anInteger) setContractions: aBoolean
]

{ #category : 'accessing' }
TokO200kPattern class >> expression [

	^ self expressionForContractions: '(?i:''s|''t|''re|''ve|''m|''ll|''d)?' numbers: '\p{N}{1,3}'
]

{ #category : 'accessing' }
TokO200kPattern class >> expressionForContractions: contractions numbers: numbers [

	^ '[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]*[\p{Ll}\p{Lm}\p{Lo}\p{M}]+' , contractions
	  , '|[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]+[\p{Ll}\p{Lm}\p{Lo}\p{M}]*' , contractions , '|' , numbers
	  , '| ?[^\s\p{L}\p{N}]+[\r\n/]*|\s*[\r\n]+|\s+(?!\S)|\s+'
]

{ #category : 'accessing' }
TokO200kPattern class >> expressions [

	^ Dictionary new
		  at: self expression put: [ self digits: 3 contractions: true ];
		  at: (self expressionForContractions: '' numbers: '\p{N}') put: [ self digits: 1 contractions: false ];
		  yourself
]

{ #category : 'private' }
TokO200kPattern >> endFrom: index in: codes to: stop kinds: kinds [

	| end |
	end := self
		       endOfWordFrom: index
		       in: codes
		       to: stop
		       kinds: kinds.
	end = 0 ifTrue: [
			^ self
				  endOfRestFrom: index
				  in: codes
				  to: stop
				  kinds: kinds ].
	(contractions and: [ end < stop and: [ (codes at: end + 1) = 39 ] ]) ifTrue: [
			| contraction |
			contraction := self
				               endOfContractionFrom: end + 1
				               in: codes
				               to: stop
				               ignoringCase: true.
			contraction = 0 ifFalse: [ ^ contraction ] ].
	^ end
]

{ #category : 'private' }
TokO200kPattern >> endOfCapitalsFrom: index in: codes to: stop kinds: kinds [
	"[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]+[\p{Ll}\p{Lm}\p{Lo}\p{M}]* or 0"

	| last |
	last := self
		        endOfKind: 16
		        from: index
		        in: codes
		        to: stop
		        kinds: kinds.
	^ last < index
		  ifTrue: [ 0 ]
		  ifFalse: [
				  self
					  endOfKind: 32
					  from: last + 1
					  in: codes
					  to: stop
					  kinds: kinds ]
]

{ #category : 'private' }
TokO200kPattern >> endOfSmallFrom: index in: codes to: stop kinds: kinds [
	"[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]*[\p{Ll}\p{Lm}\p{Lo}\p{M}]+ or 0. The first run gives characters back until the second one has one."

	| last |
	last := self
		        endOfKind: 16
		        from: index
		        in: codes
		        to: stop
		        kinds: kinds.
	(last < stop and: [ ((kinds at: (codes at: last + 1)) bitAnd: 32) ~= 0 ]) ifTrue: [
			^ self
				  endOfKind: 32
				  from: last + 1
				  in: codes
				  to: stop
				  kinds: kinds ].
	[ last >= index ] whileTrue: [
			((kinds at: (codes at: last)) bitAnd: 32) = 0 ifFalse: [ ^ last ].
			last := last - 1 ].
	^ 0
]

{ #category : 'private' }
TokO200kPattern >> endOfWordFrom: index in: codes to: stop kinds: kinds [
	"The two first alternatives, without the contraction. Each is tried with a character in front, then without. Answer 0 when none matches."

	| prefixed end |
	prefixed := index < stop and: [ ((kinds at: (codes at: index)) bitAnd: 67) = 0 ].
	prefixed ifTrue: [
			end := self
				       endOfSmallFrom: index + 1
				       in: codes
				       to: stop
				       kinds: kinds.
			end = 0 ifFalse: [ ^ end ] ].
	end := self
		       endOfSmallFrom: index
		       in: codes
		       to: stop
		       kinds: kinds.
	end = 0 ifFalse: [ ^ end ].
	prefixed ifTrue: [
			end := self
				       endOfCapitalsFrom: index + 1
				       in: codes
				       to: stop
				       kinds: kinds.
			end = 0 ifFalse: [ ^ end ] ].
	^ self
		  endOfCapitalsFrom: index
		  in: codes
		  to: stop
		  kinds: kinds
]

{ #category : 'private' }
TokO200kPattern >> isTail: aCodePoint [
	"[\r\n/]"

	^ aCodePoint = 10 or: [ aCodePoint = 13 or: [ aCodePoint = 47 ] ]
]

{ #category : 'private' }
TokO200kPattern >> setContractions: aBoolean [

	contractions := aBoolean
]
