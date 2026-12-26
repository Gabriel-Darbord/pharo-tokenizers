"
I load the library.

- default: the library, and the pane that shows an encoding in the inspector.
- Core: the library alone. It needs nothing but Pharo.
- Tests: the default group and its tests.
- Comparison: what compares the library with the Python ones, on files that a script fetches.
"
Class {
	#name : 'BaselineOfTokenizers',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTokenizers',
	#package : 'BaselineOfTokenizers'
}

{ #category : 'baselines' }
BaselineOfTokenizers >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Tokenizers';
				package: 'Tokenizers-Inspector' with: [ spec requires: #( 'Tokenizers' ) ];
				package: 'Tokenizers-Training' with: [ spec requires: #( 'Tokenizers' ) ];
				package: 'Tokenizers-Tests' with: [ spec requires: #( 'Tokenizers-Inspector' ) ];
				package: 'Tokenizers-Training-Tests' with: [ spec requires: #( 'Tokenizers-Training' ) ];
				package: 'Tokenizers-Comparison' with: [ spec requires: #( 'Tokenizers-Training' ) ].
			spec
				group: 'default' with: #( 'Core' 'Tokenizers-Inspector' 'Tokenizers-Training' );
				group: 'Core' with: #( 'Tokenizers' );
				group: 'Training' with: #( 'Core' 'Tokenizers-Training' );
				group: 'Tests' with: #( 'default' 'Tokenizers-Tests' 'Tokenizers-Training-Tests' );
				group: 'Comparison' with: #( 'Core' 'Tokenizers-Comparison' ) ]
]
