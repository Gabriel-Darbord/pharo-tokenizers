"
I cut a text into the characters that a reader sees, the extended grapheme clusters of Unicode 17.

	| text |
	text := TokText on: 'e', (Character value: 16r301) asString, 'a'.
	Array streamContents: [ :out | TokGraphemes in: text codes do: [ :start :stop | out nextPut: start -> stop ] ] ""{ 1->2. 3->3 }""
"
Class {
	#name : 'TokGraphemes',
	#superclass : 'Object',
	#category : 'Tokenizers-Text',
	#package : 'Tokenizers',
	#tag : 'Text'
}

{ #category : 'private' }
TokGraphemes class >> conjunct: state before: class [
	"The state is 1 after an Indic consonant, 2 when a linker was seen since, else 0. The classes are 1 Linker, 2 Consonant, 3 Extend."

	class = 0 ifTrue: [ ^ 0 ].
	class = 2 ifTrue: [ ^ 1 ].
	^ (class = 1 and: [ state = 1 ])
		  ifTrue: [ 2 ]
		  ifFalse: [ state ]
]

{ #category : 'private' }
TokGraphemes class >> endFrom: start in: codes [
	"The rules GB3 to GB13 of UAX #29. The numbers of the classes are the places in the list GRAPHEME of unicode/generate.py: 1 CR, 2 LF, 3 Control, 4 Extend, 5 ZWJ, 6 Regional_Indicator, 7 Prepend, 8 SpacingMark, 9 L, 10 V, 11 T, 12 LV, 13 LVT, 14 Extended_Pictographic."

	| table index previous next pictograph joined conjunct regions |
	table := TokUnicode graphemes.
	index := start.
	previous := table at: (codes at: start).
	pictograph := (previous bitAnd: 15) = 14.
	joined := false.
	regions := 1.
	conjunct := self conjunct: 0 before: (previous bitShift: -4).
	[ index < codes size ] whileTrue: [
			| before after class |
			next := table at: (codes at: index + 1).
			before := previous bitAnd: 15.
			after := next bitAnd: 15.
			class := next bitShift: -4.
			(before = 0 and: [ next = 0 ]) ifTrue: [ ^ index ].
			before = 1 ifTrue: [
					^ after = 2
						  ifTrue: [ index + 1 ]
						  ifFalse: [ index ] ].
			(before = 2 or: [ before = 3 or: [ after between: 1 and: 3 ] ]) ifTrue: [ ^ index ].
			((self hangul: before joins: after) or: [
					 after = 4 or: [
							 after = 5 or: [
									 after = 8 or: [
											 before = 7 or: [
												 (conjunct = 2 and: [ class = 2 ]) or: [
													 (joined and: [ after = 14 ]) or: [ before = 6 and: [ after = 6 and: [ regions odd ] ] ] ] ] ] ] ] ]) ifFalse: [
				^ index ].
			joined := after = 5 and: [ pictograph ].
			pictograph := after = 14 or: [ after = 4 and: [ pictograph ] ].
			after = 6 ifTrue: [ regions := regions + 1 ].
			conjunct := self conjunct: conjunct before: class.
			previous := next.
			index := index + 1 ].
	^ index
]

{ #category : 'private' }
TokGraphemes class >> hangul: before joins: after [

	before = 9 ifTrue: [ ^ after = 9 or: [ after = 10 or: [ after = 12 or: [ after = 13 ] ] ] ].
	(before = 12 or: [ before = 10 ]) ifTrue: [ ^ after = 10 or: [ after = 11 ] ].
	^ (before = 13 or: [ before = 11 ]) and: [ after = 11 ]
]

{ #category : 'enumerating' }
TokGraphemes class >> in: codes do: aBlock [
	"Give the first and the last index of each cluster."

	| start stop |
	start := 1.
	[ start <= codes size ] whileTrue: [
			stop := self endFrom: start in: codes.
			aBlock value: start value: stop.
			start := stop + 1 ]
]
