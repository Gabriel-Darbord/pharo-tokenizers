"
I match the empty string at some places: the ends of the text or of a line, or a border of a word.
"
Class {
	#name : 'TokRegexAnchor',
	#superclass : 'TokRegexNode',
	#instVars : [
		'condition'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexAnchor class >> condition: aBlock [
	"aBlock gets a TokRegexSubject and an index."

	^ self new setCondition: aBlock
]

{ #category : 'instance creation' }
TokRegexAnchor class >> lineEnd [

	^ self condition: [ :subject :index | index > subject last or: [ (subject at: index) = 10 ] ]
]

{ #category : 'instance creation' }
TokRegexAnchor class >> lineStart [

	^ self condition: [ :subject :index | index = subject first or: [ (subject at: index - 1) = 10 ] ]
]

{ #category : 'instance creation' }
TokRegexAnchor class >> lineStartBeforeEnd [
	"In the syntax of Oniguruma no line starts at the end of the text."

	^ self new beLineStartBeforeEnd
]

{ #category : 'instance creation' }
TokRegexAnchor class >> textEnd [

	^ self condition: [ :subject :index | index > subject last ]
]

{ #category : 'instance creation' }
TokRegexAnchor class >> textEndOrLastLines [
	"In the Python library, before all the line ends that the text ends with. Oniguruma itself takes only the last one."

	^ self condition: [ :subject :index | subject isInLastLineEnds: index ]
]

{ #category : 'instance creation' }
TokRegexAnchor class >> textStart [

	^ self condition: [ :subject :index | index = subject first ]
]

{ #category : 'instance creation' }
TokRegexAnchor class >> wordBorder: aBoolean in: aCharacterSet [
	"With false, everywhere but at a border."

	^ self condition: [ :subject :index |
			  (index > subject first and: [ aCharacterSet includes: (subject at: index - 1) ])
			  = (index <= subject last and: [ aCharacterSet includes: (subject at: index) ]) ~= aBoolean ]
]

{ #category : 'initialization' }
TokRegexAnchor >> beLineStartBeforeEnd [

	condition := [ :subject :index | index = subject first or: [ index <= subject last and: [ (subject at: index - 1) = 10 ] ] ]
]

{ #category : 'testing' }
TokRegexAnchor >> isPlace [

	^ true
]

{ #category : 'matching' }
TokRegexAnchor >> matchAt: anIndex in: aSubject then: aBlock [

	^ (condition value: aSubject value: anIndex) ifTrue: [ aBlock value: anIndex ]
]

{ #category : 'private' }
TokRegexAnchor >> setCondition: aBlock [

	condition := aBlock
]
