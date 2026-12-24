"
I match several characters of one TokCharacterSet, with a loop and no block for each of them.
"
Class {
	#name : 'TokRegexSetRepeat',
	#superclass : 'TokRegexRepeat',
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'matching' }
TokRegexSetRepeat >> matchAt: anIndex in: aSubject then: aBlock [

	| set limit index minimum |
	set := node set.
	limit := aSubject last.
	most <= (limit - anIndex) ifTrue: [ limit := anIndex + most - 1 ].
	index := anIndex.
	minimum := anIndex + least.
	isLazy ifTrue: [
			[
				index >= minimum ifTrue: [ (aBlock value: index) ifNotNil: [ :end | ^ end ] ].
				index <= limit and: [ set includes: (aSubject at: index) ] ] whileTrue: [ index := index + 1 ].
			^ nil ].
	[ index <= limit and: [ set includes: (aSubject at: index) ] ] whileTrue: [ index := index + 1 ].
	[ index >= minimum ] whileTrue: [
			(aBlock value: index) ifNotNil: [ :end | ^ end ].
			index := index - 1 ].
	^ nil
]
