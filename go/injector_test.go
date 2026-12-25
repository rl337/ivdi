package ivdi_test

import (
	"fmt"

	ivdi "github.com/rl337/ivdi/go"
)

func ExampleInjector_Inject() {
	inj := ivdi.New(map[string]any{
		"Database": "postgres",
	})

	v, err := inj.Inject("Database")
	if err != nil {
		panic(err)
	}
	fmt.Println(v)
	// Output: postgres
}
