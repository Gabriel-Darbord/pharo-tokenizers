"
I prepare a text as BERT does: I clean it, put spaces around Chinese characters, take the accents off and put it in lower case. The file says which of the four to do. When it says nothing about accents, they go with the capitals.

	(TokBertNormalizer cleanText: true spaceIdeographs: true stripAccents: nil lowercase: true)
		normalizeString: 'Été 日' ""'ete  日 '""
"
Class {
	#name : 'TokBertNormalizer',
	#superclass : 'TokSequenceNormalizer',
	#instVars : [
		'cleansText',
		'spacesIdeographs',
		'stripsAccents',
		'lowercases'
	],
	#category : 'Tokenizers-Normalizers',
	#package : 'Tokenizers',
	#tag : 'Normalizers'
}

{ #category : 'instance creation' }
TokBertNormalizer class >> cleanText: clean spaceIdeographs: spaceIdeographs stripAccents: stripOrNil lowercase: lowercase [

	^ (self withAll: (Array streamContents: [ :out |
						    clean ifTrue: [ out nextPut: TokBertCleaner new ].
						    spaceIdeographs ifTrue: [ out nextPut: TokIdeographSpacer new ].
						    (stripOrNil ifNil: [ lowercase ]) ifTrue: [
									    out nextPut: TokNormalizationForm nfd.
									    out nextPut: TokBertAccentStripper new ].
						    lowercase ifTrue: [ out nextPut: TokLowercaseNormalizer new ] ]))
		  setCleanText: clean
		  spaceIdeographs: spaceIdeographs
		  stripAccents: stripOrNil
		  lowercase: lowercase;
		  yourself
]

{ #category : 'writing' }
TokBertNormalizer >> fileNode [

	^ self nodeOfType: 'BertNormalizer' with: {
			  ('clean_text' -> cleansText).
			  ('handle_chinese_chars' -> spacesIdeographs).
			  ('strip_accents' -> stripsAccents).
			  ('lowercase' -> lowercases) }
]

{ #category : 'testing' }
TokBertNormalizer >> isSequence [
	"A sequence that holds me keeps me whole, so that I am written as one step."

	^ false
]

{ #category : 'initialization' }
TokBertNormalizer >> setCleanText: clean spaceIdeographs: spaceIdeographs stripAccents: stripOrNil lowercase: lowercase [

	cleansText := clean.
	spacesIdeographs := spaceIdeographs.
	stripsAccents := stripOrNil.
	lowercases := lowercase
]
