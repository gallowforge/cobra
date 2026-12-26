package main

import (
	"os"
	"os/signal"
	"syscall"

	"github.com/spf13/cobra"
)

// The same program, but it ignores SIGPIPE, so a write to a closed pipe
// returns EPIPE instead of ending the process.
func main() {
	signal.Ignore(syscall.SIGPIPE)
	root := &cobra.Command{Use: "prog", Short: "A ten-line program", Version: "1.0.0", Run: func(*cobra.Command, []string) {}}
	root.AddCommand(&cobra.Command{Use: "sub", Short: "A subcommand", Run: func(*cobra.Command, []string) {}})
	if err := root.Execute(); err != nil {
		os.Exit(1)
	}
}
