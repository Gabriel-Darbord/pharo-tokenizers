"
I match each character of a TokCharacterSet, one at a time.
"
Class {
	#name : 'TokSetPattern',
	#superclass : 'TokPattern',
	#instVars : [
		'set'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokSetPattern class >> set: aCharacterSet [

	^ self new setSet: aCharacterSet
]

{ #category : 'matching' }
TokSetPattern >> matchesIn: codes from: start to: stop do: aBlock [

	start to: stop do: [ :i | (set includes: (codes at: i)) ifTrue: [ aBlock value: i value: i ] ]
]

{ #category : 'private' }
TokSetPattern >> setSet: aCharacterSet [

	set := aCharacterSet
]
