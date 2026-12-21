# Tuna native compiler

This repository distributes Linux x86-64 previews of Tuna and TCVM. The SDK includes `tcvm-native`, the self-hosted compiler, the `tuna` command, and its standard library bundles. The native SDK compiles Tuna sources and builds standalone x86-64 executables without an OCaml toolchain.

## Try the preview

Download the SDK archive and its checksum from [Releases](https://github.com/sroerick/tuna-native/releases). Verify the checksum with `sha256sum -c`, extract the archive, and run these commands from its root:

```sh
./bin/tuna build -o ./hello share/tuna/examples/hello.tuna
./hello Tuna
```

The preview was tested by compiling and running a two-package project on Linux x86-64. It is based on a development snapshot.

## License

The [Tuna / TCVM Source-Available License](LICENSE) reserves AI and ML training rights. Training, fine-tuning, distillation, model benchmarking, or constructing training datasets from the software requires a separate license.
