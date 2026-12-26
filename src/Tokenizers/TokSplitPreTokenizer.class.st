"
I cut a text where a pattern matches. My behavior says what becomes of a match:

- #Removed: it goes away;
- #Isolated: it is a piece;
- #MergedWithPrevious and #MergedWithNext: it joins the text before it, or after it;
- #Contiguous: matches that touch each other are one piece.

When I am inverted, the text between the matches is what I cut at.

	((TokSplitPreTokenizer pattern: (TokPattern string: '-') behavior: #MergedWithPrevious) piecesOf: 'a-b--c') ""#('a-' 'b-' '-' 'c')""
"
Class {
	#name : 'TokSplitPreTokenizer',
	#superclass : 'TokPreTokenizer',
	#instVars : [
		'pattern',
		'behavior',
		'isInverted'
	],
	#category : 'Tokenizers-PreTokenizers',
	#package : 'Tokenizers',
	#tag : 'PreTokenizers'
}

{ #category : 'accessing' }
TokSplitPreTokenizer class >> behaviors [

	^ #( Removed Isolated MergedWithPrevious MergedWithNext Contiguous )
]

{ #category : 'instance creation' }
TokSplitPreTokenizer class >> pattern: aPattern behavior: aSymbol [

	^ self pattern: aPattern behavior: aSymbol inverted: false
]

{ #category : 'instance creation' }
TokSplitPreTokenizer class >> pattern: aPattern behavior: aSymbol inverted: aBoolean [

	(self behaviors includes: aSymbol) ifFalse: [ TokFileError signal: 'Unknown behavior of a split: ' , aSymbol asString ].
	^ self new setPattern: aPattern behavior: aSymbol asSymbol inverted: aBoolean
]

{ #category : 'accessing' }
TokSplitPreTokenizer >> behavior [

	^ behavior
]

{ #category : 'writing' }
TokSplitPreTokenizer >> fileNode [

	^ spelling ifNil: [
			  self nodeOfType: 'Split' with: {
					  ('pattern' -> pattern fileNode).
					  ('behavior' -> behavior asString).
					  ('invert' -> isInverted) } ]
]

{ #category : 'private' }
TokSplitPreTokenizer >> joinBlock [
	"Answer a block that says whether a part joins the one before it. Its arguments say whether each of the two is a match."

	behavior == #Contiguous ifTrue: [ ^ [ :before :now | before = now ] ].
	behavior == #MergedWithPrevious ifTrue: [ ^ [ :before :now | now and: [ before not ] ] ].
	^ [ :before :now | before and: [ now not ] ]
]

{ #category : 'private' }
TokSplitPreTokenizer >> partsOf: aText from: start to: stop do: aBlock [
	"Give the matches and what is between them, with whether each is something to cut at."

	| next |
	next := start.
	pattern
		matchesIn: aText codes
		from: start
		to: stop
		do: [ :first :last |
				next < first ifTrue: [ aBlock value: next value: first - 1 value: isInverted ].
				aBlock value: first value: last value: isInverted not.
				next := last + 1 ].
	next <= stop ifTrue: [ aBlock value: next value: stop value: isInverted ]
]

{ #category : 'accessing' }
TokSplitPreTokenizer >> pattern [

	^ pattern
]

{ #category : 'private' }
TokSplitPreTokenizer >> setPattern: aPattern behavior: aSymbol inverted: aBoolean [

	pattern := aPattern.
	behavior := aSymbol.
	isInverted := aBoolean
]

{ #category : 'splitting' }
TokSplitPreTokenizer >> split: aText from: start to: stop do: aBlock [

	behavior == #Isolated ifTrue: [
			^ self
				  partsOf: aText
				  from: start
				  to: stop
				  do: [ :first :last :isMatch | first <= last ifTrue: [ aBlock value: first value: last ] ] ].
	behavior == #Removed ifTrue: [
			^ self
				  partsOf: aText
				  from: start
				  to: stop
				  do: [ :first :last :isMatch | (isMatch or: [ first > last ]) ifFalse: [ aBlock value: first value: last ] ] ].
	self
		split: aText
		from: start
		to: stop
		joining: self joinBlock
		do: aBlock
]

{ #category : 'private' }
TokSplitPreTokenizer >> split: aText from: start to: stop joining: joinBlock do: aBlock [

	| first last before |
	first := nil.
	self
		partsOf: aText
		from: start
		to: stop
		do: [ :from :to :isMatch |
				(first isNotNil and: [ joinBlock value: before value: isMatch ]) ifFalse: [
						(first isNotNil and: [ first <= last ]) ifTrue: [ aBlock value: first value: last ].
						first := from ].
				last := to.
				before := isMatch ].
	(first isNotNil and: [ first <= last ]) ifTrue: [ aBlock value: first value: last ]
]
