package main

import (
	"database/sql"
	"flag"
	"fmt"
	"log"
	"os"
	"sort"

	"github.com/benoitkugler/maths-online/server/src/maths/expression"
	"github.com/benoitkugler/maths-online/server/src/maths/questions"
	ed "github.com/benoitkugler/maths-online/server/src/sql/editor"
	"github.com/benoitkugler/maths-online/server/src/utils"
	_ "github.com/lib/pq"
)

// This script inspects question content and extracts expressions used by answer
// fields that render as an ExpressionField (math expression input) in the
// student app, then instantiates parameters to produce sampled expressions.
//
// Output: one sampled expression per line on stdout, with duplicates removed.
// It is intentionally read-only and not wired into tests/CI.
func main() {
	dev := flag.Bool("dev", false, "use local dev DB (host=localhost user=benoit password=dummy dbname=isyro_prod)")
	dsn := flag.String("dsn", "", "postgres DSN (overrides -dev)")
	n := flag.Int("n", 3, "number of random instantiations per expression")
	flag.Parse()

	db, err := openDB(*dev, *dsn)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	if err = db.Ping(); err != nil {
		log.Fatal(err)
	}

	qus, err := ed.SelectAllQuestions(db)
	if err != nil {
		log.Fatal(utils.SQLError(err))
	}

	// Load exercices so we can merge shared parameters for exercice questions.
	exIDs := utils.Set[ed.IdExercice]{}
	for _, q := range qus {
		if q.NeedExercice.Valid {
			exIDs.Add(q.NeedExercice.ID)
		}
	}
	exercices, err := ed.SelectExercices(db, exIDs.Keys()...)
	if err != nil {
		log.Fatal(utils.SQLError(err))
	}

	ids := make([]ed.IdQuestion, 0, len(qus))
	for id := range qus {
		ids = append(ids, id)
	}
	sort.Slice(ids, func(i, j int) bool { return ids[i] < ids[j] })

	seen := utils.Set[string]{}
	for _, id := range ids {
		q := qus[id]
		params := append(questions.Parameters(nil), q.Parameters...)
		if q.NeedExercice.Valid {
			ex := exercices[q.NeedExercice.ID]
			// Match validation/instantiation precedence: exercice params, then question params.
			params = append(append(questions.Parameters(nil), ex.Parameters...), q.Parameters...)
		}

		for _, occ := range collect(q.Enonce) {
			emitSamples(id, params, occ, *n, seen)
		}
		for _, occ := range collect(q.Correction) {
			emitSamples(id, params, occ, *n, seen)
		}
	}
}

func openDB(dev bool, dsn string) (*sql.DB, error) {
	switch {
	case dsn != "":
		return sql.Open("postgres", dsn)
	case dev:
		return sql.Open("postgres", "host=localhost user=benoit password=dummy dbname=isyro_prod sslmode=disable")
	default:
		return nil, fmt.Errorf("provide -dev or -dsn")
	}
}

type occurrence struct {
	expr     string
	compound bool // ExpressionFieldBlock.Expression is a compound
}

func collect(enonce questions.Enonce) []occurrence {
	var out []occurrence
	for _, block := range enonce {
		switch b := block.(type) {
		case questions.ExpressionFieldBlock:
			// Renders as client.ExpressionFieldBlock (ExpressionFieldW in the student app).
			out = append(out, occurrence{expr: b.Expression, compound: true})

		case questions.VariationTableFieldBlock:
			// X and F(x) cells are edited with ExpressionCell/ExpressionFieldW.
			for _, x := range b.Answer.Xs {
				out = append(out, occurrence{expr: x})
			}
			for _, fx := range b.Answer.Fxs {
				out = append(out, occurrence{expr: fx})
			}

		case questions.SignTableFieldBlock:
			// Only X cells are edited with ExpressionCell/ExpressionFieldW.
			for _, x := range b.Answer.Xs {
				out = append(out, occurrence{expr: x})
			}

		case questions.TreeFieldBlock:
			// Edge probabilities are edited with ExpressionFieldW.
			var walk func(node questions.TreeNodeAnswer)
			walk = func(node questions.TreeNodeAnswer) {
				for _, p := range node.Probabilities {
					out = append(out, occurrence{expr: p})
				}
				for _, child := range node.Children {
					walk(child)
				}
			}
			walk(b.Answer.AnswerRoot)

		default:
			// Other answer fields do not use ExpressionFieldW in the student app.
		}
	}
	return out
}

func emitSamples(questionID ed.IdQuestion, params questions.Parameters, occ occurrence, n int, seen utils.Set[string]) {
	if n <= 0 {
		n = 1
	}
	for i := 0; i < n; i++ {
		vars, err := params.ToMap().Instantiate()
		if err != nil {
			fmt.Fprintf(os.Stderr, "question %d: parameters: %v\n", questionID, err)
			return
		}
		s, err := substitute(occ, vars)
		if err != nil {
			fmt.Fprintf(os.Stderr, "question %d: expression %q: %v\n", questionID, occ.expr, err)
			return
		}
		if s == "" || seen.Has(s) {
			continue
		}
		seen.Add(s)
		fmt.Println(s)
	}
}

func substitute(occ occurrence, vars expression.Vars) (string, error) {
	if occ.compound {
		c, err := expression.ParseCompound(occ.expr)
		if err != nil {
			return "", err
		}
		c.Substitute(vars)
		return c.String(), nil
	}

	e, err := expression.Parse(occ.expr)
	if err != nil {
		return "", err
	}
	e.Substitute(vars)
	// Keep symbolic form; simplify for stable/readable samples.
	e.DefaultSimplify()
	return e.String(), nil
}
