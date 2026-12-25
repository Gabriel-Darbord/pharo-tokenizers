"
I am one training of a TokUnigramTrainer. I hold the words with their counts, and the pieces of the model while it learns. Pharo gives the same answers as the Python library when the library runs with one thread, but in one case: the characters that the vocabulary must have and that the model lost get the lowest score plus a small penalty, and I give these penalties in the order of the code points, where the library uses the order of a hash set.

	(TokUnigramTraining trainer: TokUnigramTrainer new counts: (OrderedDictionary new at: 'ab' put: 2; yourself)) run

This is a translation of tk-train/src/trainers/unigram.rs of tokenizers 1.0.1 (45b5067c34858d4e1f1fdf89cd2ee67dd6cea48a), Copyright 2018-2026 Hugging Face, under the Apache License 2.0.
"
Class {
	#name : 'TokUnigramTraining',
	#superclass : 'Object',
	#instVars : [
		'trainer',
		'progress',
		'words',
		'codes',
		'counts',
		'pieces',
		'model',
		'penalized'
	],
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'instance creation' }
TokUnigramTraining class >> digamma: aFloat [
	"The derivative of the logarithm of the gamma function, as the Python library computes it. At 0, Rust divides by zero and answers minus infinity."

	| x result xx xx2 xx4 |
	aFloat = 0.0 ifTrue: [ ^ Float negativeInfinity ].
	x := aFloat.
	result := 0.0.
	[ x < 7.0 ] whileTrue: [
			result := result - (1.0 / x).
			x := x + 1.0 ].
	x := x - (1.0 / 2.0).
	xx := 1.0 / x.
	xx2 := xx * xx.
	xx4 := xx2 * xx2.
	^ result + (x ln + (1.0 / 24.0 * xx2) - (7.0 / 960.0 * xx4) + (31.0 / 8064.0 * xx4 * xx2) - (127.0 / 30720.0 * xx4 * xx4))
]

{ #category : 'instance creation' }
TokUnigramTraining class >> logProbabilitiesOf: aCollection [
	"Each score becomes the logarithm of its share of the sum."

	| logSum |
	logSum := (aCollection inject: 0.0 into: [ :sum :each | sum + each last ]) ln.
	aCollection do: [ :each | each at: 2 put: each last ln - logSum ].
	^ aCollection
]

{ #category : 'instance creation' }
TokUnigramTraining class >> trainer: aUnigramTrainer counts: aDictionary [
	"aDictionary maps each word to how many times it is seen, in the order the training reads them."

	^ self new setTrainer: aUnigramTrainer counts: aDictionary
]

{ #category : 'training' }
TokUnigramTraining >> alternativesDo: aBlock [
	"aBlock gets the number of each piece, whether it must be kept when no word uses it, and the pieces of its second best segmentation."

	2 to: pieces size do: [ :i |
			| best |
			best := (model latticeOf: (pieces at: i) first) nbest: 2.
			best size = 1
				ifTrue: [ aBlock value: i value: true value: #(  ) ]
				ifFalse: [
						best first size >= 2
							ifTrue: [ aBlock value: i value: false value: #(  ) ]
							ifFalse: [ aBlock value: i value: true value: (best second collect: [ :node | node id + 1 ]) ] ] ]
]

{ #category : 'training' }
TokUnigramTraining >> expectations [
	"The E step: how often each piece is expected in the words."

	| expected |
	expected := Array new: model size withAll: 0.0.
	codes with: counts do: [ :each :count |
			((model latticeOfCodes: each) populateMarginal: count asFloat into: expected) isNaN ifTrue: [
				TokError signal: 'The likelihood is not a number. A word may be too long.' ] ].
	progress check.
	^ expected
]

{ #category : 'training' }
TokUnigramTraining >> finalize: required [
	"Answer the tokens and their scores: the special tokens, then the required characters and the best pieces, by score."

	| inserted final existing penalty unknown unknownId addsUnknown size specials |
	inserted := Set with: '<UNK>'.
	final := OrderedCollection new.
	existing := Dictionary new.
	pieces do: [ :each | existing at: each first put: each last ].
	penalty := 0.0.
	required do: [ :code |
			| character |
			character := String with: (Character value: code).
			inserted add: character.
			final add: (existing at: character ifPresent: [ :score | Array with: character with: score ] ifAbsent: [
						 | score |
						 score := model minScore + penalty.
						 penalty := penalty + 0.0001.
						 penalized add: character.
						 Array with: character with: score ]) ].
	unknown := trainer unknown.
	specials := trainer specialTokens collect: [ :each | each content ].
	addsUnknown := false.
	unknown ifNotNil: [
			unknownId := (specials indexOf: unknown) - 1.
			unknownId < 0 ifTrue: [
					unknownId := 0.
					addsUnknown := true ] ].
	size := trainer vocabularySize - specials size - (addsUnknown
		         ifTrue: [ 1 ]
		         ifFalse: [ 0 ]).
	pieces do: [ :each |
			(inserted includes: each first) ifFalse: [
					inserted add: each first.
					final add: (Array with: each first with: (each last isNaN
								  ifTrue: [ 0.0 ]
								  ifFalse: [ each last ])).
					final size = size ifTrue: [
							^ self
								  tokensOf: specials
								  unknown: (addsUnknown ifTrue: [ unknown ])
								  pieces: final
								  id: unknownId ] ] ].
	^ self
		  tokensOf: specials
		  unknown: (addsUnknown ifTrue: [ unknown ])
		  pieces: final
		  id: unknownId
]

{ #category : 'training' }
TokUnigramTraining >> lossOf: i among: frequencies sum: sum logSum: logSum alternatives: others inverted: places total: total [
	"How much less likely the words become without the piece i, when its alternatives take its place, or nil when no word uses it."

	| frequency logAlternatives probability alternativesProbability loss |
	frequency := places inject: 0.0 into: [ :result :n | result + (counts at: n) asFloat ].
	(frequency = 0.0 or: [ frequency isNaN ]) ifTrue: [ ^ nil ].
	frequency := frequency / total.
	probability := (frequencies at: i) ln - logSum.
	"As the Python library does, the sum counts once more the frequency for each piece but one, and not for each alternative."
	logAlternatives := (sum + ((frequencies at: i) * (pieces size - 1) asFloat)) ln.
	alternativesProbability := others
		                           inject: 0.0
		                           into: [ :result :n | result + (((frequencies at: n) + (frequencies at: i)) ln - logAlternatives) ].
	loss := frequency * (probability - alternativesProbability).
	loss isNaN ifTrue: [ TokError signal: 'The loss of a piece is not a number.' ].
	^ loss
]

{ #category : 'training' }
TokUnigramTraining >> maximize: expected [
	"The M step: the new score of each piece that is expected half a time or more. The unknown piece stays first."

	| kept sum logSum |
	kept := OrderedCollection with: {
			        pieces first first.
			        Float nan }.
	sum := 0.0.
	2 to: pieces size do: [ :i |
			| frequency |
			frequency := expected at: i.
			frequency < 0.5 ifFalse: [
					kept add: {
							(pieces at: i) first.
							frequency }.
					sum := sum + frequency ] ].
	logSum := self class digamma: sum.
	kept do: [ :each | each at: 2 put: (self class digamma: each last) - logSum ].
	^ kept
]

{ #category : 'accessing' }
TokUnigramTraining >> penalized [
	"The required characters that the model lost, and that got the lowest score plus a penalty."

	^ penalized
]

{ #category : 'training' }
TokUnigramTraining >> prune [
	"Keep the pieces whose loss would cost the most, and drop the others."

	| keep alternatives frequencies inverted total sum logSum candidates kept prunedSize |
	keep := Array new: pieces size withAll: true.
	keep at: 1 put: false.
	alternatives := Array new: pieces size withAll: #(  ).
	self alternativesDo: [ :i :isKept :others |
			keep at: i put: isKept.
			alternatives at: i put: others ].
	frequencies := Array new: pieces size withAll: 0.0.
	inverted := (1 to: pieces size) collect: [ :i | OrderedCollection new ].
	total := 0.0.
	codes withIndexDo: [ :each :n |
			| count |
			count := (counts at: n) asFloat.
			total := total + count.
			(model latticeOfCodes: each) viterbi do: [ :node |
					frequencies at: node id + 1 put: (frequencies at: node id + 1) + count.
					(inverted at: node id + 1) add: n ] ].
	progress check.
	sum := frequencies inject: 0.0 into: [ :result :each | result + each ].
	logSum := sum ln.
	candidates := OrderedCollection new.
	kept := OrderedCollection with: pieces first.
	2 to: pieces size do: [ :i |
			((frequencies at: i) = 0.0 and: [ (keep at: i) not ]) ifFalse: [
					(alternatives at: i) ifEmpty: [ kept add: (pieces at: i) ] ifNotEmpty: [ :others |
							(self
								 lossOf: i
								 among: frequencies
								 sum: sum
								 logSum: logSum
								 alternatives: others
								 inverted: (inverted at: i)
								 total: total) ifNotNil: [ :loss | candidates add: i -> loss ] ] ] ].
	prunedSize := trainer vocabularySize * 11 // 10 max: (pieces size * trainer shrinkingFactor) truncated.
	candidates sort: [ :a :b | a value > b value or: [ a value = b value and: [ a key < b key ] ] ].
	candidates do: [ :each |
			kept size = prunedSize ifTrue: [ ^ kept ].
			kept add: (pieces at: each key) ].
	^ kept
]

{ #category : 'seeds' }
TokUnigramTraining >> requiredCharacters [
	"The characters of the words and of the initial alphabet, in the order of their code points."

	| required |
	required := Set new.
	codes do: [ :each | required addAll: each ].
	required addAll: (trainer initialAlphabet collect: [ :each | each asInteger ]).
	^ required asArray sort
]

{ #category : 'running' }
TokUnigramTraining >> run [
	"Answer the pieces of the model with their scores, and the number of the unknown token or nil."

	| required desiredSize |
	pieces := OrderedCollection with: {
			          '<UNK>'.
			          Float nan }.
	progress stage: 'Suffix array seeds' total: words size do: [ pieces addAll: self seeds ].
	required := self requiredCharacters.
	required size > trainer vocabularySize ifTrue: [ TokError signal: 'The vocabulary is too small for all the characters.' ].
	desiredSize := trainer vocabularySize * 11 // 10.
	self updateModel.
	progress stage: 'EM training' total: 0 do: [
			[
				trainer subIterations timesRepeat: [
						pieces := self maximize: self expectations.
						self updateModel.
						progress step: 0 ].
				pieces size <= desiredSize ] whileFalse: [
					pieces := self prune.
					self updateModel ] ].
	^ self finalize: required
]

{ #category : 'seeds' }
TokUnigramTraining >> seeds [
	"The characters by count, then the substrings that are seen most, as pieces with the logarithm of their share."

	| flat characters substrings seeds |
	flat := WriteStream on: (WordArray new: 1024).
	characters := Dictionary new.
	codes with: counts do: [ :each :count |
			each ifNotEmpty: [
					flat
						nextPutAll: each;
						nextPut: 0.
					each do: [ :code | code = 0 ifFalse: [ characters at: code put: (characters at: code ifAbsent: [ 0 ]) + count ] ] ].
			progress step: 0 ].
	flat := flat contents.
	seeds := (characters associations sort: [ :a :b | a value > b value or: [ a value = b value and: [ a key > b key ] ] ]) collect: [
		         :each | Array with: (String with: (Character value: each key)) with: each value asFloat ].
	substrings := OrderedCollection new.
	TokSuffixArray nodesOf: flat do: [ :start :length :count |
			(length > 1 and: [
				 length <= trainer maxPieceLength and: [ ((start + 1 to: start + length) anySatisfy: [ :i | (flat at: i) = 0 ]) not ] ])
				ifTrue: [
						substrings add: (Array
								 with: (String withAll: ((start + 1 to: start + length) collect: [ :i | Character value: (flat at: i) ]))
								 with: count * length) ] ].
	substrings sort: [ :a :b | a last > b last or: [ a last = b last and: [ TokTrainer is: b first before: a first ] ] ].
	seeds := seeds asOrderedCollection.
	substrings do: [ :each |
			seeds add: (Array with: each first with: each last asFloat).
			seeds size >= trainer seedSize ifTrue: [ ^ self class logProbabilitiesOf: seeds ] ].
	^ self class logProbabilitiesOf: seeds
]

{ #category : 'initialization' }
TokUnigramTraining >> setTrainer: aUnigramTrainer counts: aDictionary [

	trainer := aUnigramTrainer.
	progress := trainer progress.
	penalized := OrderedCollection new.
	words := Array new: aDictionary size.
	codes := Array new: aDictionary size.
	counts := Array new: aDictionary size.
	aDictionary keys withIndexDo: [ :word :i |
			words at: i put: word.
			codes at: i put: (TokText on: word) codes.
			counts at: i put: (aDictionary at: word) ]
]

{ #category : 'training' }
TokUnigramTraining >> tokensOf: specials unknown: aStringOrNil pieces: aCollection id: unknownId [
	"The pieces sorted by score, the first first when two are equal, after the special tokens."

	| sorted tokens |
	sorted := (aCollection withIndexCollect: [ :each :i | i -> each ]) sort: [ :a :b |
		          a value last > b value last or: [ a value last = b value last and: [ a key < b key ] ] ].
	tokens := OrderedCollection new.
	aStringOrNil ifNotNil: [ tokens add: (Array with: aStringOrNil with: 0.0) ].
	tokens
		addAll: (specials collect: [ :each | Array with: each with: 0.0 ]);
		addAll: (sorted collect: [ :each | each value ]).
	^ Array with: tokens asArray with: unknownId
]

{ #category : 'running' }
TokUnigramTraining >> updateModel [

	model := TokUnigramPieces pieces: pieces unknownId: 0
]
