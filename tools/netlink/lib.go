//go:build xroadslib

// (0.98.2) Crossroads Link inside the game, for iOS and Android: built as a library
// (-buildmode=c-archive / c-shared, -tags xroadslib) that the game's native bridge calls.
// The same ports, token and control page as the program on computers.
package main

/*
#include <stdlib.h>
*/
import "C"

import (
	"flag"
	"strings"
)

// CrossroadsLinkStart starts the link with the same arguments the program takes, joined by
// the unit separator (0x1f). Returns 0, or 2 when the arguments are wrong.
//
//export CrossroadsLinkStart
func CrossroadsLinkStart(args *C.char) C.int {
	if srv != nil || started.Load() {
		stopAll()      // (a link from before that never stopped: this one takes its place)
	}
	libMode = true
	a := strings.Split(C.GoString(args), "\x1f")
	if err := flag.CommandLine.Parse(a); err != nil {
		startErr.Store(err.Error())
		return 2
	}
	run()
	return 0
}

// CrossroadsLinkStop closes everything the link opened (the group forgets this copy soon after).
//
//export CrossroadsLinkStop
func CrossroadsLinkStop() {
	stopAll()
}
