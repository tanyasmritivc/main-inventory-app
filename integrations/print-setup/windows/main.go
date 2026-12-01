// Build on any Go host with GOOS=windows GOARCH=amd64 go build -ldflags="-s -w -H=windowsgui" main.go.
package main

import (
	_ "embed"
	"encoding/base64"
	"encoding/binary"
	"os"
	"os/exec"
	"path/filepath"
	"unicode/utf16"
)

//go:embed printer.ps1
var setup string

func main() {
	units := utf16.Encode([]rune(setup))
	content := make([]byte, len(units)*2)
	for i, unit := range units {
		binary.LittleEndian.PutUint16(content[i*2:], unit)
	}
	shell := filepath.Join(os.Getenv("SystemRoot"), "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
	cmd := exec.Command(shell, "-NoProfile", "-NonInteractive", "-STA", "-WindowStyle", "Hidden", "-EncodedCommand", base64.StdEncoding.EncodeToString(content))
	if err := cmd.Run(); err != nil {
		os.Exit(1)
	}
}
