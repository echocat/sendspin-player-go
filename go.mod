module github.com/echocat/sendspin-player-go

go 1.27.4

require (
	filippo.io/edwards25519 v1.2.0
	github.com/coder/websocket v1.8.16
	github.com/ebitengine/purego v0.11.3
	github.com/echocat/slf4g v1.9.1
	github.com/flynn/noise v1.1.0
	github.com/mewkiz/flac v1.0.14
	github.com/miekg/dns v1.1.74
	github.com/thesyncim/gopus v0.2.11
	golang.org/x/crypto v0.60.0
	golang.org/x/mod v0.43.0
	golang.org/x/net v0.63.0
	golang.org/x/sys v0.50.0
)

require (
	github.com/icza/bitio v1.1.0 // indirect
	github.com/mewkiz/pkg v0.0.0-20260703220044-4fb89b18cc87 // indirect
	github.com/mewpkg/term v0.0.0-20241026122259-37a80af23985 // indirect
	golang.org/x/sync v0.25.0 // indirect
)

ignore (
	.github
	LICENSES
	_examples
	docs
	var
)
