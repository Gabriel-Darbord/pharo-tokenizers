"
I match a node several times: as often as possible first, or as seldom as possible when I am lazy.
"
Class {
	#name : 'TokRegexRepeat',
	#superclass : 'TokRegexNode',
	#instVars : [
		'node',
		'least',
		'most',
		'isLazy'
	],
	#category : 'Tokenizers-Patterns',
	#package : 'Tokenizers',
	#tag : 'Patterns'
}

{ #category : 'instance creation' }
TokRegexRepeat class >> node: aNode least: anInteger most: anotherInteger lazy: aBoolean [

	^ (aNode isSet
		   ifTrue: [ TokRegexSetRepeat ]
		   ifFalse: [ self ]) new
		  setNode: aNode
		  least: anInteger
		  most: anotherInteger
		  lazy: aBoolean
]

{ #category : 'matching' }
TokRegexRepeat >> match: count at: anIndex in: aSubject then: aBlock [
	"count is how many times the node matched already. In a repetition without a limit, a turn that takes no character is the last one."

	| more |
	aSubject countAttempt.
	more := [
		        count < most ifTrue: [
				        node matchAt: anIndex in: aSubject then: [ :next |
						        (next = anIndex and: [ count >= least and: [ most = SmallInteger maxVal ] ])
							        ifTrue: [ aBlock value: next ]
							        ifFalse: [
									        self
										        match: count + 1
										        at: next
										        in: aSubject
										        then: aBlock ] ] ] ].
	count < least ifTrue: [ ^ more value ].
	^ isLazy
		  ifTrue: [ (aBlock value: anIndex) ifNil: more ]
		  ifFalse: [ more value ifNil: [ aBlock value: anIndex ] ]
]

{ #category : 'matching' }
TokRegexRepeat >> matchAt: anIndex in: aSubject then: aBlock [

	^ self
		  match: 0
		  at: anIndex
		  in: aSubject
		  then: aBlock
]

{ #category : 'private' }
TokRegexRepeat >> setNode: aNode least: anInteger most: anotherInteger lazy: aBoolean [

	node := aNode.
	least := anInteger.
	most := anotherInteger.
	isLazy := aBoolean
]
