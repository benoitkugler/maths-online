package questions

import (
	"testing"

	ex "github.com/benoitkugler/maths-online/server/src/maths/expression"
)

func TestEditableFieldsDartSupport(t *testing.T) {
	params := ex.NewRandomParameters()
	tests := []struct {
		name    string
		setup   func() (validator, error)
		wantErr bool
	}{
		{
			name: "expression field rejects unsupported function",
			setup: func() (validator, error) {
				return ExpressionFieldBlock{Expression: "floor(x)"}.setupValidator(params)
			},
			wantErr: true,
		},
		{
			name: "expression field accepts factorial and Unicode",
			setup: func() (validator, error) {
				return ExpressionFieldBlock{Expression: "n! + É"}.setupValidator(params)
			},
		},
		{
			name: "expression field accepts supported compound",
			setup: func() (validator, error) {
				return ExpressionFieldBlock{Expression: "{x; n!}"}.setupValidator(params)
			},
		},
		{
			name: "expression field accepts empty set",
			setup: func() (validator, error) {
				return ExpressionFieldBlock{Expression: "{}"}.setupValidator(params)
			},
		},
		{
			name: "expression field accepts keyword-safe product",
			setup: func() (validator, error) {
				return ExpressionFieldBlock{Expression: "s*i*n"}.setupValidator(params)
			},
		},
		{
			name: "variation table rejects unsupported cell",
			setup: func() (validator, error) {
				return VariationTableFieldBlock{Answer: VariationTableBlock{
					Xs:  []string{"0", "floor(x)"},
					Fxs: []string{"1", "2"},
				}}.setupValidator(params)
			},
			wantErr: true,
		},
		{
			name: "sign table rejects unsupported cell",
			setup: func() (validator, error) {
				return SignTableFieldBlock{Answer: SignTableBlock{
					Xs: []string{"0", "floor(x)"},
				}}.setupValidator(params)
			},
			wantErr: true,
		},
		{
			name: "tree rejects unsupported probability",
			setup: func() (validator, error) {
				return TreeFieldBlock{Answer: TreeBlock{AnswerRoot: TreeNodeAnswer{
					Probabilities: []string{"floor(x)"},
				}}}.setupValidator(params)
			},
			wantErr: true,
		},
		{
			name: "tree accepts factorial probability",
			setup: func() (validator, error) {
				return TreeFieldBlock{Answer: TreeBlock{AnswerRoot: TreeNodeAnswer{
					Probabilities: []string{"n!"},
				}}}.setupValidator(params)
			},
		},
		{
			name: "leaf tree without probabilities skips compatibility wrapper",
			setup: func() (validator, error) {
				return TreeFieldBlock{Answer: TreeBlock{}}.setupValidator(params)
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			_, err := tt.setup()
			if (err != nil) != tt.wantErr {
				t.Fatalf("setupValidator() error = %v, wantErr %v", err, tt.wantErr)
			}
		})
	}
}

func TestDartSupportAfterParameterSubstitution(t *testing.T) {
	field := ExpressionFieldBlock{Expression: "a"}
	validator, err := field.setupValidator(ex.NewRandomParameters())
	if err != nil {
		t.Fatal(err)
	}

	err = validator.validate(ex.Vars{ex.NewVar('a'): ex.MustParse("floor(x)")})
	if err == nil {
		t.Fatal("expected substituted floor(x) to be rejected")
	}

	err = validator.validate(ex.Vars{ex.NewVar('a'): ex.MustParse("n!")})
	if err != nil {
		t.Fatalf("substituted factorial should be supported: %v", err)
	}
}

func TestWithDartSupportRejectsNilCompound(t *testing.T) {
	if _, err := withDartSupport(nil, noOpValidator{}); err == nil {
		t.Fatal("expected a nil compound to be rejected")
	}
}

func TestQuestionPageValidateRejectsDartUnsupportedExpression(t *testing.T) {
	page := QuestionPage{Enonce: Enonce{
		ExpressionFieldBlock{Expression: "floor(x)"},
	}}
	if err := page.Validate(); err == nil {
		t.Fatal("expected authoring validation to reject floor(x)")
	}
}
