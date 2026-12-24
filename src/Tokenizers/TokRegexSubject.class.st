"
I am the text that a regular expression looks at: a part of an array of code points. What stands before and after this part does not exist for the expression.

I also count the attempts of the search for one match. A few expressions, such as (a*)*b, try the same characters again and again on some texts, and would never end.
"
Class {
	#name : 'TokRegexSubject',
	#superclass : 'Object',
	#instVars : [
		'codes',
		'first',
		'last',
		'attempts'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexSubject class >> codes: aWordArray from: start to: stop [

	^ self new setCodes: aWordArray first: start last: stop
]

{ #category : 'accessing' }
TokRegexSubject class >> mostAttempts [

	^ 5000000
]

{ #category : 'accessing' }
TokRegexSubject >> at: anIndex [

	^ codes at: anIndex
]

{ #category : 'accessing' }
TokRegexSubject >> codes [

	^ codes
]

{ #category : 'counting' }
TokRegexSubject >> countAttempt [

	attempts := attempts + 1.
	attempts > self class mostAttempts ifTrue: [
		TokError signal: 'A regular expression takes too long on this text: it tries too many ways to match.' ]
]

{ #category : 'accessing' }
TokRegexSubject >> first [

	^ first
]

{ #category : 'accessing' }
TokRegexSubject >> last [

	^ last
]

{ #category : 'private' }
TokRegexSubject >> setCodes: aWordArray first: start last: stop [

	codes := aWordArray.
	first := start.
	last := stop
]

{ #category : 'counting' }
TokRegexSubject >> startMatch [

	attempts := 0
]
