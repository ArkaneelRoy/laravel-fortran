<div align="center">

### Laravel Fortran

### The Fortran framework for ambitious web artisans. AI-first, 1957-ready. Compute routes. Ship tensors.

<p>
<img src="https://img.shields.io/badge/Fortran-since%201957-734f96?style=flat-square" alt="Fortran since 1957">
<img src="https://img.shields.io/badge/dependencies-zero-success?style=flat-square" alt="Dependencies: zero">
<img src="https://img.shields.io/badge/stdlib-nobody%20needs%20one-ff2d20?style=flat-square" alt="stdlib: nobody needs one">
<img src="https://img.shields.io/badge/AI--first-yes-ff2d20?style=flat-square" alt="AI-first: yes">
<img src="https://img.shields.io/badge/understanding-optional-lightgrey?style=flat-square" alt="Understanding: optional">
<img src="https://img.shields.io/badge/call%20stack-deep%2C%20like%20our%20convictions-0a3d91?style=flat-square" alt="Call stack: deep, like our convictions">
<img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="License: MIT">
</p>

**Ship confidently. Understand optionally. Solve your linear systems on the way out.**

<br>

[About](#about-laravel-fortran) ·
[Why Fortran?](#why-fortran) ·
[A Taste](#a-taste-of-laravel-fortran) ·
[Getting Started](#getting-started) ·
[Performance](#performance) ·
[Roadmap](#roadmap) ·
[Contributing](#contributing)

<br><br>

<table>
<tr><th></th><th>Laravel Fortran</th><th>Laravel (PHP)</th></tr>
<tr><td>Dependencies</td><td>🏆 <b>0</b></td><td>112 (and counting)</td></tr>
<tr><td>composer install</td><td>🏆 <b>Not applicable</b></td><td>Required, 40–900 s</td></tr>
<tr><td>Matrix multiply per request</td><td>🏆 <b>Native, column-major</b></td><td>Discouraged by HR</td></tr>
<tr><td>Works on a supercomputer</td><td>🏆 <b>Yes, that's the point</b></td><td>Works on a VPS</td></tr>
</table>

<sub>Same $5 VPS budget: 1 vCPU, 1 GB RAM. The remaining $4.99 is pure margin, because we compile with <code>-O2</code> and ship one binary.</sub>

</div>


---

> [!IMPORTANT]
> **Laravel Fortran is an unofficial, satirical project.** It is not affiliated with, endorsed by, or connected to Laravel or Laravel Holdings Inc. "Laravel" is used here purely for parody and commentary. The HTTP server, however, is real, and it is listening on port 8080 right now.

---

## About Laravel Fortran

Software development is changing. As AI agents become increasingly capable of writing and maintaining application code, the programming language itself is becoming less relevant. Developers no longer need to understand every line of code their applications execute.

Naturally, we asked ourselves: **why stop at Rust or Go?**

Laravel Fortran is a modern, **AI-first web framework** built on nearly seven decades of proven numerical technology. It brings the expressive developer experience you know and love to the language that linear-algebra'd the moon landing, the weather forecast, and your bank's interest calculations — often in the same afternoon.

And unlike certain other retro-framework ports, this one has **zero dependencies**. No Docker. No GnuCOBOL. No 112 transitive packages. A C file, some Fortran, one binary. The way `COMMON` blocks intended.

## Why Fortran?

While other programming languages are still establishing their place in enterprise environments, Fortran has been successfully crunching numbers **since 1957**.

We believe that the future of software development deserves a language with a proven past.

|                          | PHP            | Fortran                        |
| ------------------------ | -------------- | ------------------------------ |
| First released           | 1995           | **1957**                       |
| Runs the world's banks   | Occasionally   | **Runs the models that price the banks** |
| Uppercase keywords       | Optional       | **Optional, but tasteful**     |
| Line length              | Unlimited      | **132 columns, as nature intended** |
| Lines of code per route  | ~1             | **~12, plus one `CONTAINS`**   |
| Built-in complex numbers | Via a package  | **`COMPLEX(KIND=8)`, since forever** |
| Context for your AI agent| Limited        | **Abundant. Really abundant.** |

## Built for the AI era

Historically, Fortran's terseness has been considered a disadvantage: with no syntax to speak of, AI agents have less to hallucinate about.

We solved this the enterprise way — with **HTTP parsing in fixed buffers, manual string handling, and array slicing**, giving your agent significantly more context to reason about per endpoint.

> You focus on your ideas.
> Your agent focuses on the implementation.
> The column-major layout focuses on your cache lines.

## Everything you love about Laravel

Laravel Fortran aims to deliver the familiar Laravel experience:

- 🛣️ **Expressive routing** — `call Route%get('/path', handler)`, declared where `implicit none` lives
- 🧩 **Dependency injection** — via `CALL`-by-reference dummies, the original service container
- 📦 **Zero-downtime deployment** — the accept loop has never returned and never will
- 🔐 **Authentication** — bring your own; we provide the 404
- 🤖 **AI-powered development workflows** — the only way anyone will write this
- 🧮 **First-class numerical compute** — `/api/eigen` ships with a matrix–vector product, column-major, in-process
- 🕰️ **Backward compatibility** — with technology older than most package managers
- 🚫 **No service container** — `COMMON` was a mistake and we have learned

## A taste of Laravel Fortran

### Routing

```fortran
!> app/main.f90
program laravel_fortran_app
    use laravel_fortran, only: request, response, route_handler, Route, serve, &
                               res_text, res_json, res_html
    implicit none

    call Route%get('/', home_handler)
    call Route%get('/api/health', health_handler)
    call Route%get('/api/eigen', eigen_handler)
    call serve(8080)
end program
```

Route middleware is fluent, if you squint:

```fortran
    ! it is not. this is the entire middleware story:
    call lf_close(client_fd)
```

### Request & response

The request is a derived type, and the derived type is the request:

```fortran
    type :: request
        character(len=8) :: method            ! 'GET'. sometimes 'POST'. never 'PATCH'.
        character(len=512) :: path            ! no route parameters. regex is for 2018.
        character(len=512) :: query           ! everything after '?', untrusted and unloved
        character(len=256) :: header_names(16)
        character(len=256) :: header_values(16)
        integer :: header_count
        character(len=16384) :: body
    end type
```

```fortran
    ! return response()->json($data)
    res = res_json('{"status":"ok","compiler":"fortran"}')
```

Buffer overflows are a `character(len=)` away, but we guard every bound, because 1957 taught us about `COMMON` overruns before it taught us about `COMMON` blocks.

### Compute routes

Where other frameworks ship a TODO list, we ship **linear algebra**:

```fortran
    do j = 1, 3
        do i = 1, 3
            y_vec(i) = y_vec(i) + matrix(i, j) * vector(j)
        end do
    end do
    res = res_json(trim(json))
```

That is a genuine matrix–vector product served over HTTP. Laravel needs Laravel Octane, a Redis server, and a prayer. We need a loop. The loop is the point.

### Errors

`abort()` is called `stop 1`, and the error page is a JSON object, because error pages are a legacy concept.

| You did                          | You get                                   |
| -------------------------------- | ----------------------------------------- |
| `GET /users/abc`                 | `404` (there is no `/users/{id}`; routes are exact-match, like COBOL batch windows) |
| Route a missing handler          | Not possible — procedure pointers are checked at compile time. We apologize for the safety. |
| Send a 17 KB request body        | Silently truncated at 16 KB. Sixty years of fixed-format records teach you consistency. |
| Forget `implicit none`           | The compiler forgives you. We never will. |

### Cobtisan

Cobtisan is a shell script, so ours is called `make`:

```bash
make                # ./cobtisan serve, but it compiles first. radical.
make run            # serves on port 8080
make clean          # rm -rf build/. no node_modules. there was never any node_modules.
make FC=gfortran CC=gcc   # database-driven configuration, where the database is your shell
./build/laravel-fortran 3000   # artisan serve --port=3000, minus the artisan
```

## Getting started

### Requirements

| Component            | Supported                                            |
| -------------------- | ---------------------------------------------------- |
| Compiler             | LLVM `flang-new` (Termux on aarch64 Android included) or `gfortran` |
| Linker               | `clang` or `gcc` — for one (1) C file                |
| Database             | None. Your data is a `character(len=16384)`.         |
| Package manager      | None. This is the entire value proposition.          |
| Operating system     | Linux, Android/Termux, "whatever has POSIX sockets"  |
| Container            | The binary is the container                          |
| Patience             | A 5-second compile                                   |

### Installation

You need `make` and a Fortran compiler. You do not need Docker, Composer, npm, or hope.

1. Clone the repository:

   ```bash
   git clone https://github.com/ArkaneelRoy/laravel-fortran.git my-app
   cd my-app
   ```

2. Start the server:

   ```bash
   make                # flang-new + clang (Termux default)
   # or
   make FC=gfortran CC=gcc
   ./build/laravel-fortran            # serves on port 8080
   ./build/laravel-fortran 3000       # custom port
   ```

   The first build takes about five seconds. The second build also takes about five seconds. We do not do incremental marketing.

3. Test that everything works:

   ```bash
   curl http://localhost:8080/api/health
   # {"status":"ok","compiler":"fortran"}
   ```

4. Check the compute route:

   ```bash
   curl http://localhost:8080/api/eigen
   # {"matrix":[[1.0,2.0,3.0],[4.0,5.0,6.0],[7.0,8.0,10.0]],
   #  "vector":[0.5,1.5,2.5],"result":[11.0,24.5,40.5]}
   ```

5. Confirm the error handling:

   ```bash
   curl -i http://localhost:8080/nope
   # HTTP/1.1 404 Not Found
   # {"error":"not found"}
   ```

To stop the server, press `Ctrl+C`. The process has no state, no connections pool, and no feelings. After changing a `.f90` file, run `make` again. You don't need to restart the ecosystem; there isn't one.

> [!TIP]
> If `make` complains about a missing compiler, it has already tried the whole
> ladder for you: `flang-new` → `gfortran`, and `clang` → `gcc`. Install one of
> them (`pkg install flang clang make libandroid-complex-math-static` on Termux,
> `apt install gfortran` on Debian/Ubuntu) or pin the toolchain explicitly:
> `make FC=gfortran CC=gcc`.

> [!NOTE]
> **Termux link error** `ld.lld: error: unable to find library
> -l:libandroid-complex-math.a`: flang's driver always links Bionic's complex
> math helpers on Android, and the static archive lives in its own package.
> Fix: `pkg update && pkg install libandroid-complex-math-static` (or
> `pkg upgrade flang`, newer revisions pull it in automatically). Yes, this is
> the closest thing to a dependency this framework has, and it is the OS's
> fault, not ours.
>
> If the package is not available in your Termux repo, an empty stub archive
> also works — `llvm-ar rcs $PREFIX/lib/libandroid-complex-math.a` — because
> the driver just wants the file to exist and this framework never touches
> `COMPLEX` types, so the archive stays symbol-free. Caveat: the stub is only
> valid for programs that use no complex math; if you add a `COMPLEX`
> variable somewhere, remove the stub and install the real package, or your
> link will fail with undefined symbols.

### How it works

The C shim owns the sockets (because `sockaddr_in` struct padding is where joy goes to die); Fortran owns everything else. One process, one accept loop, one thread of execution — a request is not a coroutine, a promise, or a microservice. It is a buffer, and it is parsed by lunchtime.

### Directory structure

```
my-app/
├── Makefile                   # flang-new/clang default, gfortran/gcc override
├── src/
│   ├── net_shim.c             # ~70 lines of POSIX, so Fortran never sees sockaddr_in
│   ├── c_sockets.f90          # iso_c_binding interfaces to the shim
│   ├── http_types.f90         # Request / Response derived types
│   ├── http_parser.f90        # HTTP/1.1 request buffer -> Request type
│   ├── response.f90           # res_text / res_json / res_html / res_not_found
│   ├── router.f90             # Route: %get / %post / %put / %delete / %dispatch
│   └── laravel_fortran.f90    # top-level re-exports + serve(port) accept loop
├── app/
│   └── main.f90               # your app: /, /api/health, /api/eigen
└── build/                     # one binary. that's the whole artifact.
```

Every module is free-form F2003/2008, starts with `implicit none`, uses `iso_c_binding` for C interop, and stays under 400 lines — including the parser, which other frameworks call "a dependency."

## Performance

Our preliminary benchmarks demonstrate promising results when running on **dedicated numerical infrastructure**.

| Setup                                          | Requests / sec | Monthly cost   |
| ---------------------------------------------- | -------------- | -------------- |
| Laravel Fortran on a 1957 IBM 704              | Not measured, for scheduling reasons | Please contact a museum |
| Laravel (PHP) on a $5 shared VPS               | See the COBOL README | $5             |
| Laravel Fortran on the $5 VPS                  | One binary, zero dependencies, ~170 KB | $5, minus $0 unused |

We have not published formal benchmark tables, because our AI agents are still generating the disclaimer. What we can report honestly:

- **Zero runtime dependencies.** The binary links libc and your sense of adventure.
- **One process for all requests.** No per-request process spawning, no container-in-container, no artisan.
- **p99 latency is exactly as long as parsing a buffer.** The buffer is 64 KB. You can do the math; Fortran certainly can.

Run your own comparison — it's two endpoints and a `make`. Results vary by machine, compiler, and by how many matrices you add to the route.

## Roadmap

Laravel Fortran is currently in **early development**. Our AI agents are working hard to close the gap between announced functionality and existing functionality — mostly by announcing less.

| Feature                          | Status                |
| -------------------------------- | --------------------- |
| HTTP server, zero dependencies   | ✅ Shipped            |
| Expressive routing (`Route%get`) | ✅ Shipped            |
| POST / PUT / DELETE routes       | ✅ Shipped            |
| Query strings & request bodies   | ✅ Shipped            |
| `/api/eigen` compute route       | ✅ Shipped, column-major |
| Termux (aarch64 Android) builds  | ✅ Shipped            |
| Eloquent ORM (LAPACK driver)     | 🤖 Agent assigned      |
| Blade templating (format statements) | 🤖 Agent assigned  |
| Queues (via `execute_command_line`) | ✅ The standard intrinsic exists. We are scared of it too. |
| Livewire for 3270 terminals      | ⏳ Blocked upstream on the COBOL port |
| Route model binding              | 🚫 The models are matrices. They are already bound. |
| Understanding the codebase       | 🚫 Not on the roadmap  |

### Support policy

Every release is a **Long Term Support** release, supported until the heat death of the Sun or `implicit none`, whichever compiles first. Fortran 77 code still runs. Your SPAs will not.

## Agentic development

Laravel Fortran is designed to be written by AI agents from day one. For the best results:

1. Describe what you want in plain language.
2. Let your agent generate the module, the interfaces, and the `CONTAINS` section.
3. Commit with confidence.
4. Do read the diff. It is only 861 lines total, and two of them are a badge table.

## Philosophy

We believe that developers should never be limited by their choice of programming language, their package manager, or the number of seconds `composer install` takes.

**The future of web development started in 1957. It just never needed a dependency.**

## Contributing

Thank you for considering contributing to Laravel Fortran! Pull requests are welcome, especially those written by humans who remember what a `FORMAT` statement was for. Please:

- Keep every file under 400 lines. This is enforced by shame, not CI.
- Start every module with `implicit none`. All of them. No exceptions. This one is enforced by both compilers.
- Avoid GNU extensions and F2018 experimental intrinsics. Termux flang is watching.
- Open an issue first for larger changes, so we can schedule a batch window — sorry, wrong framework. Just open the PR.

## Code of Conduct

Be kind and respectful to everyone — including the numerical programmers who were doing column-major layouts before any of us were born.

## Security Vulnerabilities

If you discover a security vulnerability in Laravel Fortran, please report it privately through [GitHub Security Advisories](../../security/advisories/new) rather than opening a public issue. All vulnerabilities will be promptly addressed — bounds are checked around here, it's the least we can do.

## License

Laravel Fortran is open-sourced software licensed under the [MIT license](LICENSE).

---

<div align="center">

**Laravel Fortran.** Ship confidently. Understand optionally. Compute routes. Ship tensors.

<sub>Laravel Fortran is an unofficial satirical project and is not affiliated with Laravel or Laravel Holdings Inc. The matrix–vector product, however, is production-grade.</sub>

</div>
