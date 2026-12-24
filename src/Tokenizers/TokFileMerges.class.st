"
I read the merges of a BPE model into one TokStringTable: the two sides of a merge one after the other. A file writes a merge as a list of two tokens, or as one string with a space between them.
"
Class {
	#name : 'TokFileMerges',
	#superclass : 'Object',
	#instVars : [
		'strings'
	],
	#category : 'Tokenizers-Files',
	#package : 'Tokenizers',
	#tag : 'Files'
}

{ #category : 'instance creation' }
TokFileMerges class >> readFrom: aJSONReader [
	"Answer the table."

	^ self new readFrom: aJSONReader
]

{ #category : 'private' }
TokFileMerges >> addMerge: source from: start to: stop [

	| space |
	(self
		 is: source
		 from: start
		 to: stop
		 startingWith: '#version') ifTrue: [ ^ self ].
	space := 0.
	start to: stop do: [ :i |
			(source at: i) = 32 ifTrue: [
					space = 0 ifFalse: [ ^ self signalMerge: source from: start to: stop ].
					space := i ] ].
	space = 0 ifTrue: [ ^ self signalMerge: source from: start to: stop ].
	strings addBytes: source from: start to: space - 1.
	strings addBytes: source from: space + 1 to: stop
]

{ #category : 'private' }
TokFileMerges >> addPairFrom: aJSONReader [

	| count |
	count := 0.
	aJSONReader elementsDo: [
			count := count + 1.
			aJSONReader readStringDo: [ :source :start :stop | strings addBytes: source from: start to: stop ] ].
	count = 2 ifFalse: [ TokFileError signal: 'BPE: a merge is not a pair of two tokens.' ]
]

{ #category : 'private' }
TokFileMerges >> is: source from: start to: stop startingWith: aString [

	^ stop - start + 1 >= aString size and: [
		  (1 to: aString size) allSatisfy: [ :i | (source at: start + i - 1) = (aString at: i) asInteger ] ]
]

{ #category : 'private' }
TokFileMerges >> readFrom: aJSONReader [

	strings := TokStringTable new.
	aJSONReader elementsDo: [
			aJSONReader isAtString
				ifTrue: [ aJSONReader readStringDo: [ :source :start :stop | self addMerge: source from: start to: stop ] ]
				ifFalse: [ self addPairFrom: aJSONReader ] ].
	^ strings
]

{ #category : 'private' }
TokFileMerges >> signalMerge: source from: start to: stop [

	TokFileError signal: ('BPE: the merge {1} is not two tokens with a space between them.' format:
			 { (TokUTF8 stringFrom: source from: start to: stop) printString })
]
