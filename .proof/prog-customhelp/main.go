package main

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

// The same program with its own help function, set with SetHelpFunc.
func main() {
	root := &cobra.Command{Use: "prog", Short: "A ten-line program", Version: "1.0.0", Run: func(*cobra.Command, []string) {}}
	root.AddCommand(&cobra.Command{Use: "sub", Short: "A subcommand", Run: func(*cobra.Command, []string) {}})
	root.SetHelpFunc(func(cmd *cobra.Command, args []string) {
		fmt.Fprintln(cmd.OutOrStdout(), "my own help for", cmd.CommandPath())
	})
	if err := root.Execute(); err != nil {
		os.Exit(1)
	}
}
