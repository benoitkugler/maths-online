# `expression`

Parsing, evaluation, simplification and comparison of mathematical expressions.

```go
e, err := expression.Parse("l*r^n")
if err != nil {
    // invalid syntax
}
e.Substitute(expression.Vars{expression.NewVar('r'): expression.NewNb(0)})
fmt.Println(e.String()) // "0"
```

The main entry points are `Parse` / `MustParse`, `ParseCompound`, `Expr.String()`,
`Expr.AsLaTeX()`, `Expr.Evaluate(vars)`, `Expr.Substitute(vars)` and
`RandomParameters.Instantiate()`. `String()` and `AsLaTeX()` apply a default
simplification before printing; `Evaluate` returns a numeric value.

## Numbers, constants and variables

### Numbers

| Input                       | Meaning                                                                    |
| --------------------------- | -------------------------------------------------------------------------- |
| `42`, `3.14`, `3,14`        | integers and decimals; `.` and `,` are both accepted as decimal separators |
| `3 / 5`                     | fractions are written with `/` and kept as exact rationals internally      |
| `inf`, `Inf`, `INF`, `-inf` | infinity; there is no `NaN` literal                                        |

Scientific notation is **not** supported: `1e3` is read as `1 * e * 3` (implicit
multiplication with the constant `e`).

### Constants

| Input     | Name                            |
| --------- | ------------------------------- |
| `pi`, `π` | π                               |
| `e`       | Euler's number (lowercase only) |

There is no imaginary-unit constant.

### Variables and indices

- A variable is a single Unicode letter (`x`, `A`, `λ`, …). Multi-letter names are
  not variables: `lr` is parsed as `l * r`.
- `x_1`, `x_AB` are short indices (ASCII letters and digits after `_`).
- `x_{expr}` is a braced index, where `expr` is a full expression. It is a
  distinct AST node from a short index and cannot be evaluated as a number.
- `"anything"` is a quoted custom symbol; it is used for LaTeX snippets such as
  `"\ge"` and for the sequence-expansion markers below.

Variables are looked up in `Vars` maps keyed by `Variable` values; use `NewVar`
and `NewVarI` to build keys.

### Implicit multiplication

`*` may be omitted when the left token is a number, a constant, a variable, a
factorial (`n!`) or `)`, and the right token is `(`, `[[`, a variable, a
constant, a regular function or a special function:

```
2x      2pi      2log(x)      2randPrime(1;10)
(x+3)(x-1)       n!n      2[[1]]
```

It is not inserted after `]` or `}`, before `round(...)`, or between a variable
and a following digit (`x4` is invalid).

## Operators

Precedence follows the order below (lowest first); all operators are
left-associative except `^`, which is right-associative (`a^b^c = a^(b^c)`).
Parentheses `(...)` override precedence.

| Input     | Name             | Arity           | Notes                                                |
| --------- | ---------------- | --------------- | ---------------------------------------------------- |
| `==`      | equality         | binary          | A single `=` is invalid. Yields `1` or `0`           |
| `>=`      | greater or equal | binary          | Yields `1` or `0`                                    |
| `>`       | greater          | binary          | Yields `1` or `0`                                    |
| `<=`      | lesser or equal  | binary          | Yields `1` or `0`                                    |
| `<`       | lesser           | binary          | Yields `1` or `0`                                    |
| `+`, `＋` | addition         | binary / prefix | Unary `+` is allowed                                 |
| `-`, `−`  | subtraction      | binary / prefix | Unary negation is allowed                            |
| `*`, `×`  | multiplication   | binary          | May be omitted, see above                            |
| `/`, `÷`  | division         | binary          | Exact rationals are preserved                        |
| `%`       | modulo           | binary          | Integer operands; non-integers yield `0`             |
| `//`      | integer quotient | binary          | Integer operands; non-integers yield `0`             |
| `^`       | power            | binary          | Right-associative; `x^-3` is accepted                |
| `!`       | factorial        | postfix         | Integer operand; non-integers yield `0`              |
| `∪`       | union            | binary          | Set operator                                         |
| `∩`       | intersection     | binary          | Set operator                                         |
| `¬`       | complement       | prefix          | Set complement; printed as an overlined set in LaTeX |

Superscript digits `²`, `³`, `⁴`… are accepted as powers: `x²` means `x^2`.

There are no logical operators (`&&`, `||`): comparisons evaluate to `1` or `0`
and can be combined arithmetically. In a set context, `-` denotes set difference
(`A - B` is treated as `A ∩ ¬B`).

## Functions

Regular functions are case-sensitive and take exactly one parenthesized
argument (`sqrt(2)`, not `sqrt 2`).

| Input                          | Meaning                                      |
| ------------------------------ | -------------------------------------------- |
| `log`, `ln`                    | natural logarithm                            |
| `exp`                          | exponential; `e^x` is normalized to `exp(x)` |
| `sin`, `cos`, `tan`            | trigonometric functions                      |
| `asin`, `arcsin`               | inverse sine                                 |
| `acos`, `arccos`               | inverse cosine                               |
| `atan`, `arctan`               | inverse tangent                              |
| `abs`                          | absolute value                               |
| `floor`                        | floor (integer part)                         |
| `sqrt`                         | square root                                  |
| `sgn`                          | sign: `-1`, `0` or `1`                       |
| `isPrime`, `isprime`           | primality test: `1` or `0`                   |
| `forceDecimal`, `forcedecimal` | force fractions to display as decimals       |
| `det`                          | determinant of a matrix                      |
| `trace`                        | trace of a matrix                            |
| `inv`, `inverse`               | inverse of a matrix                          |
| `trans`, `transpose`           | transpose of a matrix                        |

`round` has a different signature: `round(expr ; digits)`, where `digits` is a
non-negative integer. The `;` and the digit count are mandatory.

`det`, `trace`, `inv` and `trans` are resolved during parameter instantiation;
they are not reduced by plain numeric evaluation.

## Special functions

Special functions are case-insensitive (`RANDINT` works) and their arguments
are separated by **semicolons**, never commas.

| Input        | Arguments                                | Meaning                                                                 |
| ------------ | ---------------------------------------- | ----------------------------------------------------------------------- |
| `randInt`    | `randInt(a; b)`                          | uniform random integer in `[a; b]` with integer bounds (`a <= b`)       |
| `randPrime`  | `randPrime(a; b)`                        | random prime in `[a; b]`, with `a >= 0` and at least one prime in range |
| `randChoice` | `randChoice(e1; e2; ...)`                | random choice among expressions (at least one)                          |
| `randMatrix` | `randMatrix(rows; cols; min; max)`       | random integer matrix; sizes in `[1; 100]`; resolved at instantiation   |
| `choiceFrom` | `choiceFrom(e1; ...; selector)`          | selects the `selector`-th argument using a 1-based integer selector     |
| `randDecDen` | `randDecDen()` or `randDecDen(min; max)` | denominator of a terminating decimal; defaults to `[1; 100]`            |
| `min`, `max` | `min(e1; e2; ...)`                       | minimum / maximum of the evaluated arguments (at least one)             |
| `sum`        | `sum(k; start; end; expr)`               | sum of `expr` over integer `k` from `start` to `end`                    |
| `prod`       | `prod(k; start; end; expr)`              | product of `expr` over integer `k`                                      |
| `union`      | `union(k; start; end; expr)`             | big union over `k`                                                      |
| `inter`      | `inter(k; start; end; expr)`             | big intersection over `k`                                               |
| `coeff`      | `coeff(matrix; row; col)`                | matrix coefficient, with 1-based row and column                         |
| `set`        | `set(matrix; row; col; value)`           | update a matrix entry (1-based); applied at instantiation               |
| `binom`      | `binom(k; n)`                            | binomial coefficient C(n, k)                                            |

The sequence functions (`sum`, `prod`, `union`, `inter`) take 4 or 5 arguments.
The optional fifth argument is the quoted marker `"expand"` or `"expand-eval"`;
it expands the sequence in LaTeX/output, and `expand-eval` additionally evaluates
each term.

## Compound values

`ParseCompound` extends `Parse` with collections. Arguments inside a collection
are separated by `;`, and nested collections are not supported.

| Input                                  | Meaning                                                                           |
| -------------------------------------- | --------------------------------------------------------------------------------- |
| `(a ; b ; c)`                          | vector; `(2;)` is a one-element vector, while `(2)` is a parenthesized expression |
| `{a ; b ; c}`                          | set                                                                               |
| `[a; b]`, `]a; b]`, `[a; b[`, `]a; b[` | interval, with open or closed endpoints (`inf` allowed)                           |
| `[[a; b]; [c; d]]`                     | matrix; rows are separated by `;` and must all have the same length               |

Sets support the `∪`, `∩` and `¬` operators above. There is no conditional or
piecewise syntax in the expression grammar; comparisons plus `choiceFrom` /
`randChoice` serve that role in parameter definitions.

## Parameters and instantiation

Parameters are named expressions defined in a `RandomParameters` set, usually
with `NewRandomParameters()` and `ParseVariable(v, expr)`:

```go
params := expression.NewRandomParameters()
if err := params.ParseVariable(expression.NewVar('r'), "1+3"); err != nil {
    // invalid definition
}
if err := params.ParseVariable(expression.NewVar('e'), "r*n"); err != nil {
    // invalid definition
}
vars, err := params.Instantiate()
// vars[r] is 4, vars[e] is 4n
```

Definitions may refer to other parameters and to free variables. Dependencies
are resolved recursively, cycles are rejected with `ErrInvalidRandomParameters`,
and a definition such as `a = a` is a permitted zero-cycle that simply leaves
`a` free. `Validate()` runs many instantiations to check that a set of
definitions is always valid; `NewInstantiater` / `Reset` allow repeated draws
without rebuilding the parameter set.

**Defined parameters are eagerly reduced.** During `Instantiate()`, each
definition is instantiated bottom-up: subexpressions that can be evaluated are
folded to numbers, random generators are sampled, `DefaultSimplify()` is applied,
and the result is stored in the returned `Vars`. All later uses of that parameter
then see the same reduced value. For example:

```
r = 1+3       →    r is reduced to 4
e = r*n       →    e is 4n
```

This is different from writing `(1+3)n` as a plain expression: simply parsing it
and printing it with `String()` or `AsLaTeX()` keeps the addition visible as
`(1 + 3)n`, because `DefaultSimplify()` removes zeros and sign noise but does
not fold numeric arithmetic. Evaluating that expression (with `n` bound) does
fold it, and registering `(1+3)n` as a parameter definition would too — folding
belongs to evaluation/instantiation, not to display.

Sharing also matters for random values: with

```
r = randInt(1; 10)
a = r*n
b = r^2
```

the single draw for `r` is reused by both `a` and `b`. Writing `randInt(1; 10)`
inline in both places would draw independently.

Variables that remain free, such as `n` above, stay symbolic in `vars`;
`Evaluate()` requires bindings for them and returns `ErrMissingVariable`
otherwise. `Vars.CompleteFrom` can add missing bindings to a set of resolved
parameters.

## Interpolation (in the `questions` package)

`questions.Interpolated` renders text with `$...$` (static LaTeX), `$$...$$`
(formula block), `#...#` (number field) and `&...&` (expression) delimiters.
An `&...&` part is parsed, its parameters are substituted, and the result is
printed as LaTeX — but the arithmetic is not folded, so with `A = 3`:

```
&A+1&     → 3 + 1
```

Prefix the expression with `=` to force evaluation after substitution:

```
&=A+1&                 → 4               (A = 3)
$\frac{&=A+1&}{2}$     → \frac{4}{2}     (A = 3)
&=(A+1)*2^n&           → 3*2^n           (A = 2, n free)
```

Forced evaluation is partial: bound parameters are substituted and every
sub-expression that can be evaluated is folded, while free variables remain
symbolic. Exact fractions are kept (`A = 1/3` gives `4/3`). The `=` marker
lives at the interpolation layer, not in the expression grammar. See
`questions.Interpolated.Parse` and `TextPart.instantiate` for the
implementation, and `Expr.PartialEvaluate` for the evaluation logic.

## Intrinsic definitions

`RandomParameters.ParseIntrinsic` is another way of defining parameters. It
uses a separate mini-language with commas as separators and a single `=`:

```
a,b,c = pythagorians()        // optional bound, integer >= 2 (default 10)
H = projection(A, B, C)       // one output point, or two coordinates: x, y = projection(...)
a, b = number_pair_sum(2)     // difficulty 1 to 5
a, b = number_pair_prod(2)
a, b = randomDistinctPair(1, 10) // two distinct integers in [min, max], requires min < max
```

## Keeping this document in sync

This file is a syntax reference, not a duplicate of the implementation. The
canonical definitions are:

- operators, functions, constants: `ast.go` (`operator`, `function`, `constant` enums)
- special functions and accepted spellings: `tokenizer.go` (`specialFunctionKind`,
  `tryReadSpecialFunction`, `tryReadFunction`, `tryReadConstant`, `isOperator`)
- grammar and argument validation: `parser.go`, `compound.go`, `intrinsic_parse.go`
- evaluation semantics: `eval.go`, `sets.go`, `matrices.go`, `instantiation.go`

The test files (`parser_test.go`, `tokenizer_test.go`, `printer_test.go`,
`compound_test.go`, `intrinsic_parse_test.go`, `eval_test.go`) are the executable
specification for edge cases. The LaTeX/Unicode correspondence table in
`printer_latex_unicode.go` is generated by `printer.go`'s `go:generate` directive
and should not be maintained by hand here.
