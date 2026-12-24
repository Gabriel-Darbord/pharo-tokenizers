"
I match one character that belongs to a TokCharacterSet.
"
Class {
	#name : 'TokRegexSetNode',
	#superclass : 'TokRegexNode',
	#instVars : [
		'set'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexSetNode class >> set: aCharacterSet [

	^ self new setSet: aCharacterSet
]

{ #category : 'testing' }
TokRegexSetNode >> isSet [

	^ true
]

{ #category : 'matching' }
TokRegexSetNode >> matchAt: anIndex in: aSubject then: aBlock [

	^ (anIndex <= aSubject last and: [ set includes: (aSubject at: anIndex) ]) ifTrue: [ aBlock value: anIndex + 1 ]
]

{ #category : 'accessing' }
TokRegexSetNode >> set [

	^ set
]

{ #category : 'private' }
TokRegexSetNode >> setSet: aCharacterSet [

	set := aCharacterSet
]
