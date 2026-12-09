module middleware
    use http_types, only: request, response
    use, intrinsic :: iso_fortran_env, only: real64, int64
    implicit none
    private

    public :: MW_BEFORE, MW_AFTER, middleware_fn, mw_node
    public :: use_middleware, run_global_middleware
    public :: logger_middleware, rate_limit_middleware

    integer, parameter :: MW_BEFORE = 1
    integer, parameter :: MW_AFTER = 2

    abstract interface
        subroutine middleware_fn(req, res, phase, short_circuit)
            import :: request, response
            implicit none
            type(request), intent(inout) :: req
            type(response), intent(inout) :: res
            integer, intent(in) :: phase
            logical, intent(out) :: short_circuit
        end subroutine middleware_fn
    end interface

    type :: mw_node
        procedure(middleware_fn), nopass, pointer :: fn => null()
        character(len=64) :: name = ''
        type(mw_node), pointer :: next => null()
    end type mw_node

    type(mw_node), pointer :: global_stack => null()

    real(real64), parameter :: RATE_LIMIT = 100.0_real64
    real(real64), parameter :: RATE_DECAY_TAU = 0.5_real64
    real(real64) :: load_score = 0.0_real64
    integer(int64) :: last_clock = 0_int64
    logical :: clock_ready = .false.
    integer(int64) :: logger_start = 0_int64

contains

    subroutine use_middleware(fn, name)
        procedure(middleware_fn) :: fn
        character(len=*), intent(in), optional :: name

        type(mw_node), pointer :: node, tail

        allocate(node)
        node%fn => fn
        if (present(name)) node%name = name
        node%next => null()
        if (.not. associated(global_stack)) then
            global_stack => node
            return
        end if
        tail => global_stack
        do while (associated(tail%next))
            tail => tail%next
        end do
        tail%next => node
    end subroutine use_middleware

    function run_global_middleware(phase, req, res) result(short_circuit)
        integer, intent(in) :: phase
        type(request), intent(inout) :: req
        type(response), intent(inout) :: res
        logical :: short_circuit

        type(mw_node), pointer :: cur

        short_circuit = .false.
        cur => global_stack
        do while (associated(cur))
            call cur%fn(req, res, phase, short_circuit)
            if (short_circuit .and. phase == MW_BEFORE) return
            cur => cur%next
        end do
    end function run_global_middleware

    subroutine logger_middleware(req, res, phase, short_circuit)
        type(request), intent(inout) :: req
        type(response), intent(inout) :: res
        integer, intent(in) :: phase
        logical, intent(out) :: short_circuit

        integer(int64) :: now
        integer(int64) :: rate
        real(real64) :: elapsed_ms
        character(len=16) :: status_text, ms_text

        short_circuit = .false.
        if (phase == MW_BEFORE) then
            call system_clock(logger_start, rate)
            return
        end if
        call system_clock(now, rate)
        if (rate <= 0_int64) return
        elapsed_ms = real(now - logger_start, real64) * 1000.0_real64 / real(rate, real64)
        write(status_text, '(I0)') res%status
        write(ms_text, '(I0)') nint(elapsed_ms)
        print '(a)', '[' // trim(req%method) // '] ' // trim(req%path) // &
            ' -> ' // trim(status_text) // ' (' // trim(ms_text) // ' ms)'
        flush(6)
    end subroutine logger_middleware

    subroutine rate_limit_middleware(req, res, phase, short_circuit)
        type(request), intent(inout) :: req
        type(response), intent(inout) :: res
        integer, intent(in) :: phase
        logical, intent(out) :: short_circuit

        real(real64), parameter :: base(3) = [1.0_real64, 0.5_real64, 0.25_real64]
        real(real64) :: matrix(3, 3)
        real(real64) :: weight(3)
        real(real64) :: bump
        real(real64) :: dt
        integer(int64) :: now
        integer(int64) :: rate
        character(len=32) :: score_text

        short_circuit = .false.
        if (phase /= MW_BEFORE) return

        matrix = reshape([2.0_real64, 0.0_real64, 1.0_real64, &
                          0.0_real64, 3.0_real64, 0.0_real64, &
                          1.0_real64, 0.0_real64, 4.0_real64], [3, 3])
        weight = base * (1.0_real64 + &
                         real(len_trim(req%body), real64) / 1024.0_real64)
        call system_clock(now, rate)
        if (clock_ready .and. rate > 0_int64) then
            dt = real(now - last_clock, real64) / real(rate, real64)
        else
            dt = 0.0_real64
        end if
        last_clock = now
        clock_ready = .true.
        bump = norm2(matmul(matrix, weight))
        load_score = load_score * exp(-max(dt, 0.0_real64) / RATE_DECAY_TAU) + bump

        if (load_score <= RATE_LIMIT) return
        res%status = 429
        res%content_type = 'application/json'
        write(score_text, '(F8.1)') load_score
        res%body = '{"error":"too many requests","load_score":' // &
                   trim(adjustl(score_text)) // '}'
        short_circuit = .true.
    end subroutine rate_limit_middleware
end module middleware
