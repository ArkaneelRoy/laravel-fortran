# Laravel Fortran for Dummies (and Other Smart People)

*Or: how to use a Fortran web framework when your entire Fortran experience is "I think my grandfather used it."*

> [!IMPORTANT]
> You do not need to know Fortran to read this document. You need to know
> Fortran to *pretend* you knew it all along at the next standup. This guide
> gets you from zero to shipping routes, then shows you two ways to extend the
> framework: **by hand** (for people) and **with AI agents** (for people who
> have read the satirical literature about AI agents and believed it).

---

## Table of contents

1. [What you are getting into](#1-what-you-are-getting-into)
2. [Install it (5 minutes)](#2-install-it-5-minutes)
3. [Hello, Mainframe (your first server run)](#3-hello-mainframe-your-first-server-run)
4. [Fortran crash course: the 14 things you actually need](#4-fortran-crash-course-the-14-things-you-actually-need)
5. [Your first route (copy, paste, ship)](#5-your-first-route-copy-paste-ship)
6. [Dynamic parameters, query strings, and POST bodies](#6-dynamic-parameters-query-strings-and-post-bodies)
7. [Middleware for beginners](#7-middleware-for-beginners)
8. [The Eloquent ORM (database without a database)](#8-the-eloquent-orm-database-without-a-database)
9. [Artisan cheat sheet](#9-artisan-cheat-sheet)
10. [Extending the framework BY HAND](#10-extending-the-framework-by-hand)
11. [Extending the framework WITH AI AGENTS](#11-extending-the-framework-with-ai-agents)
12. [Troubleshooting: the greatest hits](#12-troubleshooting-the-greatest-hits)
13. [FAQ](#13-faq)

---

## 1. What you are getting into

Laravel Fortran is a real, working HTTP web framework written in Fortran 2003/2008
plus one small C file for sockets. It has:

- **Zero dependencies.** No Composer, no npm, no Docker. A C file, some Fortran, two binaries.
- **A router** with dynamic `{param}` routes, like `/api/users/{id}`.
- **A middleware pipeline** with a logger and a rate limiter that uses linear algebra, because it can.
- **An ORM** that stores rows as binary records in a flat file. There is no SQL. There was never any SQL.
- **An artisan CLI** to serve, list routes, scaffold controllers, and seed data.

What it does not have: a package manager, a template engine, TypeScript, a
Discord, or any concept of your feelings. This is a feature.

```
Browser ──HTTP──▶ [C socket shim] ──▶ [Fortran parser] ──▶ [router + middleware]
                                                          ──▶ [your handler]
                                                          ──▶ [response] ──▶ Browser
```

---

## 2. Install it (5 minutes)

### Linux (Debian/Ubuntu)

```bash
sudo apt install gfortran make
```

### Android (Termux)

```bash
pkg update
pkg install flang clang make libandroid-complex-math-static
```

### Get the code and build

```bash
git clone https://github.com/ArkaneelRoy/laravel-fortran.git my-app
cd my-app

make                     # auto-detects flang-new or gfortran
# or explicitly:
make FC=gfortran CC=gcc
```

You now have two binaries:

```
build/laravel-fortran    # the HTTP server
build/artisan            # the CLI (serve, route:list, make:controller, db:seed)
```

> [!NOTE]
> If `make` picks `f77` and dies, your `make` has strong opinions. Fix it with
> `make FC=gfortran CC=gcc` (or `make FC=flang-new CC=clang`). The Makefile
> also auto-falls-back through a ladder, so this is rarely needed.

---

## 3. Hello, Mainframe (your first server run)

```bash
./build/artisan db:seed      # creates storage/database.dat with 3 users
./build/artisan serve        # listens on http://localhost:8080
```

In a second terminal:

```bash
curl http://localhost:8080/
# HTML welcome page

curl http://localhost:8080/api/users
# [{"id":1,"name":"John Backus",...},{"id":2,"name":"Grace Hopper",...},...]

curl http://localhost:8080/api/users/1
# {"id":1,"name":"John Backus","email":"john.backus@ibm.com","created_at":"..."}

curl -X POST http://localhost:8080/api/users \
     -H 'Content-Type: application/json' \
     -d '{"name":"Alan Turing","email":"alan@bletchley.uk"}'
# HTTP/1.1 201 Created  {"id":4,...}

curl -i http://localhost:8080/api/users/999
# HTTP/1.1 404 Not Found
```

Meanwhile the first terminal politely narrates your life:

```
[GET] /api/users -> 200 (1 ms)
[POST] /api/users -> 201 (2 ms)
[GET] /api/users/999 -> 404 (0 ms)
```

Stop the server with `Ctrl+C`. It holds no grudges and no connections.

---

## 4. Fortran crash course: the 14 things you actually need

You know PHP, Python, or JavaScript. Good news: Fortran is just those, but
older, faster, and it says what it means. Here is the entire language surface
you need to use this framework.

### 4.1 Every file starts with `implicit none`

```fortran
module my_stuff
    implicit none      ! "make me declare everything" — the grown-up switch
end module
```

`implicit none` means undeclared variables are compile errors instead of
silent bugs. Both compilers in this project require it. So does management.

### 4.2 Variables have fixed-length strings

This is the #1 thing that surprises newcomers:

```fortran
character(len=10) :: name
name = 'Grace'          ! stored as 'Grace     ' — padded with spaces to 10
print *, len_trim(name) ! 5  <- length WITHOUT trailing spaces
print *, trim(name)     ! 'Grace'  <- copy without padding
```

Every string is a fixed-size box. Extra room is padded with spaces. Therefore:
**always use `trim()` when concatenating or comparing**, or you will ship
spaces. We ship spaces occasionally too. It builds character.

### 4.3 Concatenation is `//`

```fortran
greeting = 'Hello, ' // trim(name) // '!'
```

Not `+`. Not `.`. Two slashes, like a URL. Poetic.

### 4.4 Declarations declare the intent of your soul

```fortran
integer :: i                       ! a whole number
real :: x                          ! a floating-point number
character(len=64) :: text          ! a 64-char box
logical :: found                   ! .true. or .false. (with the dots!)
type(request) :: req               ! a derived type (a struct)
```

Booleans are `.true.` and `.false.` — with dots, because they are important
and Fortran wants you to notice.

### 4.5 `intent` documents (and enforces) direction

```fortran
subroutine drink(cup)
    character(len=*), intent(in)    :: cup   ! read-only
    integer,          intent(out)   :: glass ! write-only
    integer,          intent(inout) :: mug   ! read-write
end subroutine
```

`intent(in)` = parameter, `intent(out)` = return slot, `intent(inout)` =
by-reference. The compiler checks you. This is the closest thing to adult
supervision in 1957, and it still works.

### 4.6 Arrays are `(1:N)`, not `[0:N)`

```fortran
integer :: counts(10)      ! indices 1..10. there is no counts(0) trauma here.
counts(1) = 7
```

One-based indexing. MATLAB users feel at home. Everyone else recalibrates
once and moves on.

### 4.7 Subroutines and functions

```fortran
! subroutine: does a thing, returns via intent(out) arguments
call User_find(user_id, json, found)

! function: returns a value you can use in expressions
new_id = User_create('Alan Turing', 'alan@bletchley.uk')
```

`call` for subroutines, plain assignment for functions. That's the whole rule.

### 4.8 Modules are PHP namespaces with better manners

```fortran
module my_helpers
    implicit none
    private                       ! hide everything by default
    public :: greet               ! export exactly this

contains                         ! everything below belongs to the module

    function greet(name) result(text)
        character(len=*), intent(in) :: name
        character(len=64) :: text
        text = 'Hello, ' // trim(name)
    end function greet
end module
```

Then elsewhere:

```fortran
use my_helpers, only: greet      ! explicit imports, like `use` in PHP
```

`only:` keeps imports explicit. Reviewers (human or AI) will thank you.

### 4.9 `%` is the arrow operator

```fortran
type(request) :: req
req%method = 'GET'               ! like $req->method in PHP
id_text = req%param('id')        ! method call, same symbol
```

Where PHP uses `->` and Python uses `.`, Fortran uses `%`. The percent sign is
the most honest operator: it reminds you what portion of your career you
expected to spend writing Fortran.

### 4.10 Derived types are structs

```fortran
type :: pet
    character(len=32) :: name
    integer :: legs = 4             ! default value, yes we have those
end type

type(pet) :: cat
cat%name = 'Semolina'
print *, cat%legs                   ! 4
```

### 4.11 `if`, `do`, and `select case`

```fortran
if (status == 404) then
    print *, 'nothing here'
else if (status >= 500) then
    print *, 'it was always going to end this way'
end if

do i = 1, 10                 ! inclusive on both ends
    total = total + i
end do                       ! Fortran 2008: plain `end do`, no label needed

do while (found)
    ...
end do

select case (method)
    case ('GET');  ...
    case ('POST'); ...
    case default;  ...
end select
```

Note `==` for equality and `/=` for "not equal" (`!=` is for other languages;
`=` assigns; there is no `===` because there is no `==` that lies).

### 4.12 Formatted output with `write`

```fortran
write(id_text, '(I0)') 42          ! '42' — I0 = integer, minimal width
write(buf, '(I0)') nint(ms)        ! real -> integer -> text
print '(a)', 'plain line of text'  ! (a) = one string
```

`'(I0)'` means "print this integer without padding" — the single most useful
format in this codebase. `(a)` means "print a string". You now know 100% of
the format statements used by this framework.

### 4.13 Reading a number out of a string

```fortran
read(id_text, *, iostat=ios) user_id     ! parse text -> integer
if (ios /= 0) then                       ! ios /= 0 means "that was not a number"
    res = res_json('{"error":"invalid id"}', 400)
end if
```

This is how the framework validates `/api/users/{id}`. `iostat` is Fortran's
way of saying "no exceptions, just check this integer".

### 4.14 The comment character is `!`

```fortran
! this is a comment. everything after ! is ignored.
res = res_text('hi')    ! inline comments work too
```

---

## 5. Your first route (copy, paste, ship)

All demo routes live in **`app/routes.f90`**. Open it and add three things.

### Step 1 — write a handler (a subroutine with the standard signature)

```fortran
subroutine hello_handler(req, res)
    use laravel_fortran, only: request, response, res_text
    type(request), intent(in) :: req
    type(response), intent(out) :: res

    res = res_text('Hello from Fortran, ' // trim(req%param('name')) // '!')
end subroutine hello_handler
```

The handler contract is always the same:
- **in:** `req` — method, path, query string, headers, body, route params.
- **out:** `res` — you fill it with one of the response helpers.

### Step 2 — register the route

Inside `subroutine register_routes()` in the same file:

```fortran
call Route%get('/hello/{name}', hello_handler, 'HELLO-HANDLER')
```

The third argument is the handler's display name for `route:list`. It is
optional; without it you get `'CLOSURE'`, which sounds cooler but helps no one.

### Step 3 — rebuild and test

```bash
make
./build/artisan serve
curl http://localhost:8080/hello/Ada
# Hello from Fortran, Ada!
```

That's it. That is the whole framework loop: **handler → register → make**.

### The response helpers

| Helper                          | Produces                                        |
| ------------------------------- | ----------------------------------------------- |
| `res_text('ok')`                | `200`, `text/plain`                             |
| `res_html('<h1>hi</h1>')`       | `200`, `text/html`                              |
| `res_json('{"a":1}')`           | `200`, `application/json`                       |
| `res_json('{"a":1}', 201)`      | `201`, `application/json` (second arg = status) |
| `res_not_found()`               | `404`, `application/json`                       |

`Content-Length` is computed for you, accurately, every time. It is computed
with a `len_trim` and some arithmetic, which is how it was done in 1991, and
it has never once been wrong since we fixed it in 2026.

---

## 6. Dynamic parameters, query strings, and POST bodies

### 6.1 Route parameters: `{placeholder}`

```fortran
call Route%get('/posts/{slug}/comments/{cid}', comments_handler, 'COMMENTS@INDEX')
```

Inside the handler:

```fortran
slug = req%param('slug')     ! '' if the param doesn't exist
cid  = req%param('cid')
```

Up to 8 parameters per route (`LF_MAX_PARAMS`). Params are plain text; parse
numbers yourself with `read(..., *, iostat=ios)` and return `400` on garbage —
exactly like `users_show_handler` in `app/routes.f90` does.

### 6.2 Query strings: `?filter=grace&page=2`

```fortran
filter_text = req%query('filter')   ! 'grace', or '' if absent
```

### 6.3 POST bodies: JSON in, JSON out

The body arrives in `req%body` (already read via `Content-Length`). To pull a
field out of a JSON body, use the framework's JSON string extractor:

```fortran
subroutine sum_handler(req, res)
    use laravel_fortran, only: request, response, res_json
    use http_parser, only: json_string_value
    type(request), intent(in) :: req
    type(response), intent(out) :: res

    character(len=256) :: a_text, b_text
    character(len=16) :: total_text
    logical :: got_a, got_b
    integer :: a, b, total, ios

    call json_string_value(req%body, 'a', a_text, got_a)
    call json_string_value(req%body, 'b', b_text, got_b)
    if (.not. got_a .or. .not. got_b) then
        res = res_json('{"error":"a and b are required"}', 400)
        return
    end if
    read(a_text, *, iostat=ios) a
    if (ios /= 0) ios = 1
    if (ios == 0) read(b_text, *, iostat=ios) b
    if (ios /= 0) then
        res = res_json('{"error":"a and b must be numbers"}', 400)
        return
    end if
    total = a + b
    write(total_text, '(I0)') total
    res = res_json('{"sum":' // trim(total_text) // '}')
end subroutine sum_handler
```

Register it:

```fortran
call Route%post('/api/sum', sum_handler, 'SUM-HANDLER')
```

Test:

```bash
curl -X POST http://localhost:8080/api/sum \
     -H 'Content-Type: application/json' -d '{"a":40,"b":2}'
# {"sum":42}
```

You just built a REST endpoint that adds two numbers using the same language
that computed the Apollo guidance coefficients. You're welcome.

---

## 7. Middleware for beginners

Middleware = a subroutine that runs **before** your handler and **after** it.
Before: inspect, mutate, or reject the request. After: observe or decorate the
response. The framework ships two.

### Using built-in middleware

In `register_routes()`:

```fortran
call use_middleware(logger_middleware, 'LOGGER')          ! global: every route
call use_middleware(rate_limit_middleware, 'RATE-LIMIT')  ! global: every route

call Route%middleware(logger_middleware, 'LOGGER')        ! or just one route
```

Global middleware runs in registration order; per-route middleware runs after
globals, before the handler.

### What they do

- **`logger_middleware`** — prints `[GET] /api/users -> 200 (1 ms)` on the way out.
- **`rate_limit_middleware`** — keeps a load score that decays like a capacitor
  (`exp(-dt/tau)`) and is bumped by `norm2(matmul(A, w))` per request. Above a
  score of 100 you get `429 Too Many Requests` with the live score in the body:

  ```json
  {"error":"too many requests","load_score":103.8}
  ```

  Laravel uses Redis for this. We use a 3×3 matrix and an exponential. Redis
  is not available on a 1957 mainframe. Neither is our patience for Redis.

### Writing your own middleware

```fortran
subroutine block_teapot_middleware(req, res, phase, short_circuit)
    use laravel_fortran, only: request, response, MW_BEFORE, MW_AFTER, res_json
    type(request), intent(inout) :: req
    type(response), intent(inout) :: res
    integer, intent(in) :: phase
    logical, intent(out) :: short_circuit

    short_circuit = .false.
    if (phase == MW_BEFORE .and. req%query('brew') == 'tea') then
        res = res_json('{"error":"i am a teapot"}', 418)
        short_circuit = .true.     ! stops the pipeline; handler never runs
    end if
end subroutine block_teapot_middleware
```

Rules of the pipeline:
- `MW_BEFORE` may set `short_circuit = .true.` to reject the request early.
- `MW_AFTER` always runs, even after a short-circuit, so your logger logs 429s.
- Register with `use_middleware(block_teapot_middleware, 'BLOCK-TEAPOT')`.

---

## 8. The Eloquent ORM (database without a database)

The "database" is `storage/database.dat`: fixed-length binary records written
with `open(..., access='direct', form='unformatted', recl=214)`. Each record:

| Field        | Type           | Bytes |
| ------------ | -------------- | ----- |
| `id`         | integer        | 4     |
| `active`     | integer (0/1)  | 4     |
| `name`       | `character(60)`  | 60  |
| `email`      | `character(120)` | 120 |
| `created_at` | `character(26)`  | 26  |

### The API

```fortran
use eloquent, only: User_all, User_find, User_create, User_delete

! all active users as a JSON array
body_json = User_all()

! one user: JSON + a .true./.false. flag (the flag IS your 404)
call User_find(1, json, found)

! create: returns the new auto-increment id, or -1 on failure
new_id = User_create('Alan Turing', 'alan@bletchley.uk')

! soft-delete: flips active to 0 in place. nothing is ever really deleted
ok = User_delete(2)
```

Seeding ( wipes the file and inserts 3 pioneers):

```bash
./build/artisan db:seed
```

There is no migration system. There is no query builder. There is a `do`
loop over records and an `if`. It cannot deadlock because it has nothing to
deadlock with. Backup strategy: `cp storage/database.dat storage/database.dat.bak`.
Restore strategy: the reverse. This ORM has 100% uptime across all
deployments, because deployments cannot affect a file you have not touched.

---

## 9. Artisan cheat sheet

```bash
./build/artisan serve            # serve on 8080
./build/artisan serve 3000       # serve on 3000
./build/artisan route:list       # ASCII box table of method / path / handler
./build/artisan make:controller Invoice   # app/controllers/invoice_controller.f90
./build/artisan db:seed          # fresh database with 3 sample users
```

`make` targets:

```bash
make               # build both binaries
make run           # build + ./build/artisan serve 8080
make clean         # remove build/
make FC=gfortran CC=gcc    # pick the toolchain explicitly
```

---

## 10. Extending the framework BY HAND

The codebase is 13 files, none over 400 lines. Read all of it in one sitting;
we believe in you, and more importantly it is physically possible.

### 10.1 The map

```
src/
  lf_core.c           C: 7 POSIX primitives (sockets + mkdir_p/unlink, no shell)
  c_sockets.f90       iso_c_binding interfaces to all lf_* primitives
  http_types.f90      request/response types + req%param / req%query
  http_parser.f90     raw HTTP buffer -> request type, JSON field extractor
  middleware.f90      pipeline machinery + logger + rate limiter
  router.f90          Route registry, {param} matching, dispatch
  response.f90        res_text / res_json / res_html / res_not_found / to_http
  eloquent.f90        User_* flat-file ORM
  laravel_fortran.f90 facade: re-exports everything + serve(port) accept loop

Everything compiles into build/liblaravelfortran.a; both binaries link against it.
app/
  routes.f90          YOUR route table and handlers
  main.f90            thin entry point (17 lines)
  artisan.f90         CLI: serve / route:list / make:controller / db:seed
```

### 10.2 House rules (enforced by both compilers and the maintainer's mood)

1. **Every module starts with `implicit none`.**
2. **Fortran 2003/2008 only.** No GNU extensions (`iargc`, `getarg`) — use
   `get_command_argument` / `execute_command_line`. No F2018/2023 intrinsics.
   Termux flang is the strictest reviewer you will ever have.
3. **Under 400 lines per file.** If a file grows, split it. This is the entire
   architecture document.
4. **Don't name a variable the same as its type** (`type(pet) :: pet` is
   illegal). Hence `Route` is a `route_table`. You will hit this once and
   never forget it.
5. **Update the Makefile** when you add a module: add the `.o` to `F_OBJS` and
   a dependency line so `.mod` files build in order (a module's `.o` must
   compile after the `.o` of every module it `use`s).

### 10.3 Recipe: add a whole new feature module by hand

Say you want a `Pet` model with the same flat-file pattern as `User`.

1. **Copy the pattern.** `cp src/eloquent.f90 src/eloquent_pet.f90` (then
   rename the module and symbols: `Pet_all`, `Pet_find`, `Pet_create`,
   `Pet_delete`, `PET_DB_FILE='storage/pets.dat'`, and a `recl` matching your
   record layout).
2. **Wire the Makefile.**

   ```make
   F_OBJS := ... $(BUILD)/eloquent.o $(BUILD)/eloquent_pet.o
   ```

   No dependency line is needed unless it `use`s another project module.
3. **Re-export it** from `src/laravel_fortran.f90` if handlers should reach it
   through the facade:

   ```fortran
   use eloquent_pet, only: Pet_all, Pet_create, ...
   public :: Pet_all, Pet_create, ...
   ```

4. **Build both toolchains.** This is non-negotiable:

   ```bash
   make clean && make FC=gfortran CC=gcc
   make clean && make FC=flang-new CC=clang
   ```

5. **Test it live.** Start `./build/artisan serve`, hit the endpoint with
   `curl` (or any HTTP client), check the status code AND the `Content-Length`,
   then check the logger line on stdout.
6. **Commit.** Small commits, imperative message, no secrets, no binaries.

### 10.4 Recipe: add an artisan command

Open `app/artisan.f90`, find the `select case (command)` block, add a case:

```fortran
case ('inspire')
    call print_inspiration()
```

...and a contained subroutine that prints a quote. Rebuild. You now have
`./build/artisan inspire`. Laravel has 90 commands; you have 5 and they all
fit in one file under 400 lines. Quality over quantity, and the quantity is
also fine.

---

## 11. Extending the framework WITH AI AGENTS

This framework was largely written by AI agents, so it is already formatted
for optimal agent digestion: small files, strict rules, loud compiler. Here is
how to direct the herd.

### 11.1 The context block (paste this into your agent's prompt)

```text
You are extending Laravel Fortran (Fortran 2003/2008 + one C shim).

HARD RULES:
- Every .f90 file starts with: implicit none
- Free-form .f90 only. No GNU extensions (iargc/getarg/system). Use
  get_command_argument and execute_command_line.
- No F2018/2023 intrinsics (no c_f_str_pointer, no assumed-rank cinterop).
- Every file strictly under 400 lines. Split instead of growing.
- Keep module procedures in module procedures; do not add new type-bound
  procedure call chains on polymorphic (class()) variables.
- Do not name a variable the same as its type in the same scope.
- real64/int64 come from iso_fortran_env (NOT iso_c_binding).
- If you add a module, update the Makefile: add the .o to F_OBJS and order
  dependency lines so .mod files build before their consumers.
- Strings are fixed-length: always trim() before concatenating or comparing.
- Both compilers must pass: gfortran AND flang-new. Test both.
- Verify with: make clean && make, ./build/artisan route:list,
  ./build/artisan db:seed, ./build/artisan serve + curl each new endpoint.
```

### 11.2 Task prompts that work

**Add a route:**

```text
Add a GET /api/pets route to app/routes.f90 returning
[{"id":1,"name":"Rex"}] as JSON from a new pet_all() helper in
src/eloquent_pet.f90 (copy the User_* direct-access record pattern,
file storage/pets.dat). Wire the Makefile. Show me the curl output.
```

**Add middleware:**

```text
Add an api_key_middleware to src/middleware.f90: in MW_BEFORE, if the
X-Api-Key header is not "fortran-1957", set a 401 JSON response and
short_circuit=.true. Register it per-route on /api/users in
app/routes.f90. Keep middleware.f90 under 400 lines.
```

**Add an artisan command:**

```text
Add a "db:show" command to app/artisan.f90 that prints the contents of
storage/database.dat as an ASCII table using User_all(). Follow the
existing select case structure. No new files needed.
```

### 11.3 The acceptance checklist (run this on every agent diff)

```bash
make clean && make FC=gfortran CC=gcc    # zero errors, zero warnings
make clean && make FC=flang-new CC=clang # ditto
./build/artisan route:list               # new routes appear
./build/artisan db:seed                  # still works
./build/artisan serve &                  # then curl every new endpoint:
curl -i http://localhost:8080/api/your-new-route
wc -l src/*.f90 app/*.f90 | sort -rn | head -3   # nothing over 400
git diff --stat                          # no unrelated files touched
```

If the agent touched the Makefile dependency order and something fails with a
"module not found" at compile time, that's a `.mod` ordering bug — the module
being `use`d must compile first. Tell the agent exactly that sentence; it
fixes itself every time.

### 11.4 When to use agents vs hands

| Task                                   | Best done by |
| -------------------------------------- | ------------ |
| A new route/handler                     | Either — it's 20 lines |
| A new ORM model (copy the record pattern) | Agent, with the checklist |
| A new middleware                        | Agent, then human review of the short-circuit logic |
| Parser or socket changes (`src/http_parser.f90`, `src/lf_core.c`) | **Human.** This is the heart-lung machine. |
| Makefile dependency surgery             | Human, or an agent that has read 10.2 rule 5 |

---

## 12. Troubleshooting: the greatest hits

| Symptom | Cause | Fix |
| --- | --- | --- |
| `make: f77: No such file or directory` | make predefines `FC=f77`, defeating `?=` | `make FC=gfortran CC=gcc` (the Makefile's origin-check ladder usually handles this) |
| `ld.lld: error: unable to find library -l:libandroid-complex-math.a` (Termux) | Bionic complex-math archive is a separate package | `pkg install libandroid-complex-math-static` |
| Same error, package unavailable | The linker just wants the file to exist | `llvm-ar rcs $PREFIX/lib/libandroid-complex-math.a` — safe ONLY while no `COMPLEX` type is used |
| `Address already in use` | Previous server still running | `pkill -f artisan` (or wait; it holds no connections, only memories) |
| Route returns 404 but exists | Route registered after `serve()` started, or path typo | Rebuild and restart; run `./build/artisan route:list` to compare paths |
| JSON contains trailing spaces | You forgot `trim()` on a fixed-length string | `trim()` it. Always `trim()` it |
| `create id = -1` from `User_create` | `storage/` missing or not writable | `mkdir -p storage`; check permissions |
| Compile error: derived type info descriptor | Flang version mismatch | Use flang 19.x or newer; conda's flang 23-dev builds are known-broken |

---

## 13. FAQ

**Do I need to know Fortran?**
No. You need to know 14 things (section 4), and a compiler that yells at you
until you know the 15th.

**Is this actually production-ready?**
It serves correct HTTP with accurate Content-Length headers on two compilers
and two libc implementations. Whether that is "production" depends on your
production. Ask your mainframe.

**Why is there no SQL?**
Because `SELECT * FROM users` is just a `do` loop with worse typography.

**Can I use this for real work?**
People run banks on older Fortran. The gap between this and those banks is
not the language.

**My AI agent refuses to write Fortran.**
Tell it the framework's README exists, the files are small, and the compiler
errors are unusually polite. Agents respond to structure, and this repo is
nothing but structure.

---

<div align="center">

**Laravel Fortran.** Ship confidently. Understand optionally. Now you understand
optionally *less vaguely*.

</div>
