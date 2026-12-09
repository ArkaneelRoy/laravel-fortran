# Laravel Fortran

*The Fortran framework for ambitious web artisans. AI-first, 1957-ready. Compute routes. Ship tensors.*

Laravel Fortran is a working, zero-dependency HTTP web framework written in modern
Fortran (Fortran 2003/2008 free-form `.f90`) with a minimal C POSIX socket shim.
It compiles cleanly with **LLVM `flang-new`** (including Termux on `aarch64`
Android with Bionic libc + `clang`) and **`gfortran`** on Linux — no external
libraries, no package manager, no runtime beyond libc.

## Features

- Laravel-inspired router: `call Route%get('/path', handler)` using abstract
  procedure pointers (`procedure(route_handler), pointer`).
- HTTP/1.1 request parser and response builder with accurate `Content-Length`.
- `res_text`, `res_json`, `res_html`, `res_not_found` response helpers.
- `serve(port)` accept loop backed by a thin C POSIX socket shim
  (no `sockaddr_in` alignment or `htons` endianness headaches in Fortran).
- Native Fortran math in your routes — matrices, eigen-style compute, all in-process.

## Project structure

```
Makefile                    flang-new/clang default, gfortran/gcc override
src/net_shim.c              ~70-line POSIX C shim: bind/listen/accept/recv/send/close
src/c_sockets.f90           iso_c_binding interfaces to the shim
src/http_types.f90          Request / Response derived types
src/http_parser.f90         HTTP/1.1 request buffer -> Request type
src/response.f90            res_text / res_json / res_html / res_not_found + wire builder
src/router.f90              Route type: %get / %post / %put / %delete / %dispatch
src/laravel_fortran.f90     top-level re-exports + serve(port) accept loop
app/main.f90                example app: /, /api/health, /api/eigen
```

Every module is free-form F2003/2008, starts with `implicit none`, uses
`iso_c_binding` for C interop, and stays under 400 lines. Only standard
intrinsics are used (`get_command_argument`, `execute_command_line`-free) —
no GNU extensions, no F2018/F2023 experimental intrinsics, so LLVM Flang
edge cases are avoided.

## Build & run

### Termux (Android, aarch64)

```bash
pkg install flang clang make
git clone https://github.com/ArkaneelRoy/laravel-fortran
cd laravel-fortran
make            # flang-new + clang by default
./build/laravel-fortran            # serves on port 8080
./build/laravel-fortran 3000       # custom port
```

### Linux (gfortran)

```bash
make FC=gfortran CC=gcc
./build/laravel-fortran
```

Or with LLVM flang on Linux:

```bash
make            # FC=flang-new CC=clang
```

Other useful targets:

```bash
make run        # build then run the example app on port 8080
make clean      # remove build/
```

## Test with curl

```bash
curl http://localhost:8080/
# <!DOCTYPE html><html>... Laravel Fortran — 1957-ready. ...

curl http://localhost:8080/api/health
# {"status":"ok","compiler":"fortran"}

curl http://localhost:8080/api/eigen
# {"matrix":[[1.0,2.0,3.0],[4.0,5.0,6.0],[7.0,8.0,10.0]],
#  "vector":[0.5,1.5,2.5],"result":[11.0,24.5,40.5]}

curl -i http://localhost:8080/nope
# HTTP/1.1 404 Not Found
# {"error":"not found"}
```

## Writing your own app

```fortran
program my_app
    use laravel_fortran, only: request, response, route_handler, Route, serve, &
                               res_text, res_json
    implicit none

    call Route%get('/', hello)
    call Route%post('/echo', echo)
    call serve(8080)

contains

    subroutine hello(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res
        res = res_text('Hello from Fortran 1957!')
    end subroutine hello

    subroutine echo(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res
        res = res_json('{"echo":true}')
    end subroutine echo

end program my_app
```

Handlers receive a parsed `request` (method, path, query, headers, body) and
fill in a `response` (status, content type, body). Register them on the
framework-provided `Route` singleton with `%get`, `%post`, `%put` or
`%delete`, then call `serve(port)`.

## License

MIT
