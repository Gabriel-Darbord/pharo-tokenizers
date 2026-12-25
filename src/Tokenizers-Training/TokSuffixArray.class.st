"
I find the substrings of a text that a suffix tree has as inner nodes: those that are seen at least twice, and that are followed by at least two different characters, or by the end. The Unigram trainer starts from them.

	| found |
	found := OrderedCollection new.
	TokSuffixArray nodesOf: (TokText on: 'abracadabra') codes do: [ :start :length :count | found add: ('abracadabra' copyFrom: start + 1 to: start + length) -> count ].
	found asArray ""{'abra'->2. 'a'->5. 'bra'->2. 'ra'->2. ''->11}""

This is a translation of src/esa.rs of esaxx-rs 0.1.10, Copyright 2020 Hugging Face, under the Apache License 2.0. It comes from esaxx of Daisuke Okanohara, under the MIT licence. Its suffix array is made in another way, which gives the same array.
"
Class {
	#name : 'TokSuffixArray',
	#superclass : 'Object',
	#category : 'Tokenizers-Training-Unigram',
	#package : 'Tokenizers-Training',
	#tag : 'Unigram'
}

{ #category : 'private' }
TokSuffixArray class >> commonPrefixesOf: codes into: plcp after: previous [
	"For each suffix, the length of the prefix that it shares with the suffix before it in the order. Karkkainen's way compares at most 2n characters."

	| n h |
	n := codes size.
	h := 0.
	0 to: n - 1 do: [ :i |
			| j |
			j := previous at: i + 1.
			[ i + h < n and: [ j + h < n and: [ (codes at: i + h + 1) = (codes at: j + h + 1) ] ] ] whileTrue: [ h := h + 1 ].
			plcp at: i + 1 put: h.
			h := h - 1 max: 0 ]
]

{ #category : 'private' }
TokSuffixArray class >> nodesOf: codes do: aBlock [
	"aBlock gets the place of a substring from 0, its length and how many times it is seen, for each inner node."

	| n sa left right depth stack nodes i |
	n := codes size.
	n = 0 ifTrue: [ ^ self ].
	sa := self suffixArrayOf: codes.
	left := Array new: n.
	right := Array new: n.
	depth := Array new: n.
	left at: sa first + 1 put: sa last.
	2 to: n do: [ :k | left at: (sa at: k) + 1 put: (sa at: k - 1) ].
	self commonPrefixesOf: codes into: right after: left.
	1 to: n do: [ :k | left at: k put: (right at: (sa at: k) + 1) ].
	stack := OrderedCollection with: #( -1 -1 ).
	nodes := 0.
	i := 0.
	[
		| current candidate |
		current := Array with: i with: (i = n
				            ifTrue: [ -1 ]
				            ifFalse: [ left at: i + 1 ]).
		candidate := stack last.
		[ candidate last > current last and: [ nodes < n ] ] whileTrue: [
				i - candidate first > 1 ifTrue: [
						left at: nodes + 1 put: candidate first.
						right at: nodes + 1 put: i.
						depth at: nodes + 1 put: candidate last.
						nodes := nodes + 1 ].
				current at: 1 put: candidate first.
				stack removeLast.
				candidate := stack last ].
		candidate last < current last ifTrue: [ stack addLast: current ].
		i = n ] whileFalse: [
			stack addLast: (Array with: i with: n - (sa at: i + 1) + 1).
			i := i + 1 ].
	1 to: nodes do: [ :k | aBlock value: (sa at: (left at: k) + 1) value: (depth at: k) value: (right at: k) - (left at: k) ]
]

{ #category : 'private' }
TokSuffixArray class >> suffixArrayOf: codes [
	"The places of the suffixes from 0, in their order. A suffix that starts another one comes before it. I double the length of the compared prefixes each time."

	| n sa rank next length |
	n := codes size.
	sa := (0 to: n - 1) asArray.
	rank := codes asArray.
	length := 1.
	next := Array new: n.
	[
		| key |
		key := [ :i |
			       i + length < n
				       ifTrue: [ rank at: i + length + 1 ]
				       ifFalse: [ -1 ] ].
		sa sort: [ :a :b |
				(rank at: a + 1) = (rank at: b + 1)
					ifTrue: [ (key value: a) <= (key value: b) ]
					ifFalse: [ (rank at: a + 1) < (rank at: b + 1) ] ].
		n > 0 ifTrue: [ next at: sa first + 1 put: 0 ].
		2 to: n do: [ :i |
				| a b |
				a := sa at: i - 1.
				b := sa at: i.
				next at: b + 1 put: (next at: a + 1) + (((rank at: a + 1) = (rank at: b + 1) and: [ (key value: a) = (key value: b) ])
						 ifTrue: [ 0 ]
						 ifFalse: [ 1 ]) ].
		rank := next copy.
		length := length * 2.
		n = 0 or: [ (rank at: (sa at: n) + 1) = (n - 1) or: [ length >= n ] ] ] whileFalse.
	^ sa
]
