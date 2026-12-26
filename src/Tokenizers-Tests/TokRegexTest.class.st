"
I test the regular expressions: which places they match, and what they refuse.
"
Class {
	#name : 'TokRegexTest',
	#superclass : 'TestCase',
	#category : 'Tokenizers-Tests-Steps',
	#package : 'Tokenizers-Tests',
	#tag : 'Steps'
}

{ #category : 'private' }
TokRegexTest >> assertRefused: anExpression naming: aString [

	[ TokRegexPattern regex: anExpression syntax: #oniguruma ]
		on: TokFileError
		do: [ :error |
				self assert: (error messageText includesSubstring: aString) description: [ error messageText ].
				^ self ].
	self fail: 'the expression was read'
]

{ #category : 'private' }
TokRegexTest >> matchesOf: anExpression in: aString [

	^ ((TokRegexPattern regex: anExpression syntax: #oniguruma) matchesInString: aString)
		  collect: [ :each | aString copyFrom: each first to: each last ]
		  as: Array
]

{ #category : 'tests' }
TokRegexTest >> testCaseOfProperties [

	self assert: (self matchesOf: '(?i:\p{Lu}+)' in: 'aB1') equals: #( 'aB' ).
	self assert: (self matchesOf: '(?i:\P{Lu}+)' in: 'aB1') equals: #( '1' )
]

{ #category : 'tests' }
TokRegexTest >> testClasses [

	self assert: (self matchesOf: '[a-z&&[^aeiou]]+' in: 'pharo') equals: #( 'ph' 'r' ).
	self assert: (self matchesOf: '[^\s\p{L}]+' in: 'a 12 b!') equals: #( '12' '!' ).
	self assert: (self matchesOf: '[[:alpha:]]+' in: 'é ab1') equals: #( 'ab' ).
	self assert: (self matchesOf: '\p{Lu}\P{Lu}' in: 'aBcD') equals: #( 'Bc' ).
	self assert: (self matchesOf: '\p{Greek}+' in: 'a αβγ') equals: #( 'αβγ' ).
	self assert: (self matchesOf: '\x41\u0042\x{43}' in: 'ABC') equals: #( 'ABC' )
]

{ #category : 'tests' }
TokRegexTest >> testEndlessSearch [

	| pattern |
	pattern := TokRegexPattern regex: '(a*)*b' syntax: #oniguruma.
	self should: [ pattern matchesInString: (String new: 40 withAll: $a) ] raise: TokError
]

{ #category : 'tests' }
TokRegexTest >> testExpressionOfTiktokenInOniguruma [
	"Oniguruma reads {1,3}+ as a repeated {1,3}, not as a possessive one."

	self assert: ((TokPattern regex: TokCl100kPattern expression) matchesInString: '1234567') size equals: 3.
	self assert: ((TokPattern regex: TokCl100kPattern expression syntax: #oniguruma) matchesInString: '1234567') size equals: 1.
	self
		assert: ((TokPattern regex: TokCl100kPattern expressionOfBothSyntaxes syntax: #oniguruma) matchesInString: '1234567') size
		equals: 3
]

{ #category : 'tests' }
TokRegexTest >> testFlagsAndGroups [

	self assert: (self matchesOf: '(?i:ab)c' in: 'ABc ABC') equals: #( 'ABc' ).
	self assert: (self matchesOf: '(?i)ab' in: 'AB') equals: #( 'AB' ).
	self assert: (self matchesOf: '(?:a|bc)+' in: 'abca d') equals: #( 'abca' ).
	self assert: (self matchesOf: '(?>a+)b' in: 'aab') equals: #( 'aab' ).
	self assert: (self matchesOf: '.+' in: 'a' , String lf , 'b') equals: #( 'a' 'b' ).
	self assert: (self matchesOf: '(?s).+' in: 'a' , String lf , 'b') equals: { ('a' , String lf , 'b') }
]

{ #category : 'tests' }
TokRegexTest >> testKnownExpressions [
	"The expressions of the usual files have classes of their own, and these find the same places as the engine."

	| texts |
	texts := {
		         'I''ll don''T we''VE 12345 a1b2 ... !!  x'.
		         ('tabs' , String tab , String tab , 'and' , String crlf , String crlf , '  lines  ').
		         'été ÉTÉ 日本語 ١٢٣ 🙂🙂 _under_ camelCaseWord HTTPServer'.
		         '   '.
		         '' }.
	{
		TokGPT2Pattern expression.
		(TokCl100kPattern expressionForNumbers: '\p{N}{1,3}').
		(TokCl100kPattern expressionForNumbers: '\p{N}').
		TokO200kPattern expression } do: [ :expression |
			| known |
			known := TokPattern regex: expression.
			self deny: known class equals: TokRegexPattern.
			texts do: [ :text |
					self
						assert: (known matchesInString: text) asArray
						equals: ((TokRegexPattern regex: expression syntax: #oniguruma) matchesInString: text) asArray ] ]
]

{ #category : 'tests' }
TokRegexTest >> testLastLineEnds [
	"In Python, \Z comes before all the line ends at the end of the text, and in Oniguruma itself only before the last one."

	self assert: (self matchesOf: '\Z\n' in: 'a' , String lf , String lf) equals: {
			String lf.
			String lf }.
	self assert: (self matchesOf: 'a\Z' in: 'ab' , String lf , 'a' , String lf , String lf) equals: #( 'a' ).
	self assert: (self matchesOf: 'a\Z' in: 'a' , String lf , 'b') equals: #(  ).
	self assert: (self matchesOf: '\Za|a\z' in: 'a') equals: #( 'a' )
]

{ #category : 'tests' }
TokRegexTest >> testLineStartInLook [
	"In Python, no line starts at the end of the text, but in a look one does. A look ahead that ends the whole expression does not count as a look."

	| text |
	text := 'a' , String lf.
	#( '\n^' '\n(?=^)' '\n(?=^|b)' '\n(?=\s*^)' '\n(?=)(?=^)' '(?:\n(?=^))' '\n(?:(?=^))' '\n(?=^)(?:)' '(\n)(?=^)' ) do: [ :each |
		self assertEmpty: (self matchesOf: each in: text) ].
	#( '\n(?<=^)' '\n(?=(?=^))' '\n(?=^)()' '(\n(?=^))' '\n((?=^))' '\n(?=^)|b' '\n(?=^)(?=)' '\n(?=^)(?!b)' '(?>\n(?=^))'
	   'b?(?:\n(?=^))' ) do: [ :each | self assert: (self matchesOf: each in: text) last equals: String lf ].
	#( '\n(?!^)' '\n(?<!^)' ) do: [ :each | self assertEmpty: (self matchesOf: each in: text) ].
	self assert: (self matchesOf: '\n(?=^)' in: text , 'b') equals: { String lf }.
	self assert: ((TokRegexPattern regex: '(?m)\n(?=^)' syntax: #fancy_regex) matchesInString: text) asArray equals: { (2 to: 2) }
]

{ #category : 'tests' }
TokRegexTest >> testLookaround [

	self assert: (self matchesOf: '\s+(?!\S)' in: 'a   b  ') equals: #( '  ' '  ' ).
	self assert: (self matchesOf: '\w+(?=!)' in: 'yes! no') equals: #( 'yes' ).
	self assert: (self matchesOf: '(?<=\d)[a-z]' in: 'a1b') equals: #( 'b' ).
	self assert: (self matchesOf: '(?<!\d)[a-z]' in: 'a1b') equals: #( 'a' )
]

{ #category : 'tests' }
TokRegexTest >> testRepetitionOfRepetition [
	"In the syntax of Oniguruma {1,2}+ repeats {1,2}, and in the other one it keeps what it took."

	| other |
	self assert: (self matchesOf: 'a{1,2}+' in: 'aaaaa') equals: #( 'aaaaa' ).
	self assert: (self matchesOf: 'a{2,1}' in: 'aaa') equals: #( 'aa' 'a' ).
	other := TokRegexPattern regex: 'a{1,2}+a' syntax: #fancy_regex.
	self assert: (other matchesInString: 'aaa') asArray equals: { (1 to: 3) }.
	self assertEmpty: (other matchesInString: 'aa').
	self assertRefused: '(?=a)*' naming: 'a repetition of a place'
]

{ #category : 'tests' }
TokRegexTest >> testRepetitions [

	self assert: (self matchesOf: 'a+' in: 'aa b aaa') equals: #( 'aa' 'aaa' ).
	self assert: (self matchesOf: 'a{2}' in: 'aaaaa') equals: #( 'aa' 'aa' ).
	self assert: (self matchesOf: 'a{,2}b' in: 'aaab') equals: #( 'aab' ).
	self assert: (self matchesOf: 'a+?b?' in: 'aab') equals: #( 'a' 'ab' ).
	self assertEmpty: (self matchesOf: 'a++a' in: 'aaaa')
]

{ #category : 'tests' }
TokRegexTest >> testUnknown [
	"What I do not know is an error that names it, and never another meaning."

	self assertRefused: '\p{Klingon}' naming: 'Klingon'.
	self assertRefused: '(?P<name>a)\k<name>' naming: '('.
	self assertRefused: '[[:surprise:]]' naming: 'surprise'.
	self assertRefused: 'a\y' naming: '\y'.
	self assertRefused: '(a' naming: '(a'.
	self assertRefused: '[a' naming: ']'
]

{ #category : 'tests' }
TokRegexTest >> testWordOfOniguruma [
	"\w holds small numbers such as ² outside of a class, and does not inside of one."

	self assert: (self matchesOf: '\w+' in: 'x² ½') equals: #( 'x²' '½' ).
	self assert: (self matchesOf: '[\w]+' in: 'x² ½') equals: #( 'x' )
]
