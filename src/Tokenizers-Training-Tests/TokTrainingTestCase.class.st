"
I hold what the tests of training share.
"
Class {
	#name : 'TokTrainingTestCase',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Training-Tests',
	#package : 'Tokenizers-Training-Tests'
}

{ #category : 'testing' }
TokTrainingTestCase class >> isAbstract [

	^ self == TokTrainingTestCase
]

{ #category : 'helpers' }
TokTrainingTestCase >> countsOf: pairs [
	"An ordered dictionary of words and counts, from an array of pairs."

	| counts |
	counts := OrderedDictionary new.
	pairs do: [ :each | counts at: each first put: each last ].
	^ counts
]

{ #category : 'helpers' }
TokTrainingTestCase >> stringOf: codes [
	"A string of these code points: the sources stay in ASCII."

	^ String withAll: (codes collect: [ :each | Character value: each ])
]

{ #category : 'helpers' }
TokTrainingTestCase >> whitespaceTokenizer [

	^ TokTokenizer new
		  preTokenizer: TokPreTokenizer whitespaceSplit;
		  yourself
]
