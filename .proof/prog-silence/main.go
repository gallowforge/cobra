package main

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

// The same program, but it silences Cobra's error output and prints the
// error that Execute returns itself.
func main() {
	root := &cobra.Command{Use: "prog", Short: "A ten-line program", Version: "1.0.0", SilenceErrors: true, SilenceUsage: true, Run: func(*cobra.Command, []string) {}}
	root.AddCommand(&cobra.Command{Use: "sub", Short: "A subcommand", Run: func(*cobra.Command, []string) {}})
	if err := root.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, "prog:", err)
		os.Exit(1)
	}
}
