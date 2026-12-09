program laravel_fortran_app
    use laravel_fortran, only: request, response, route_handler, Route, serve, &
                               res_text, res_json, res_html
    implicit none

    character(len=32) :: arg
    integer :: port, ios

    port = 8080
    if (command_argument_count() >= 1) then
        call get_command_argument(1, arg)
        read(arg, *, iostat=ios) port
        if (ios /= 0) port = 8080
    end if

    call Route%get('/', home_handler)
    call Route%get('/api/health', health_handler)
    call Route%get('/api/eigen', eigen_handler)
    call serve(port)

contains

    subroutine home_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        res = res_html( &
            '<!DOCTYPE html><html><head><title>Laravel Fortran</title></head>' // &
            '<body><h1>Laravel Fortran — 1957-ready.</h1>' // &
            '<p>The Fortran framework for ambitious web artisans.</p>' // &
            '<p>Try <a href="/api/health">/api/health</a> or ' // &
            '<a href="/api/eigen">/api/eigen</a>.</p></body></html>')
    end subroutine home_handler

    subroutine health_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        res = res_json('{"status":"ok","compiler":"fortran"}')
    end subroutine health_handler

    subroutine eigen_handler(req, res)
        use, intrinsic :: iso_fortran_env, only: real64
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        real(real64) :: matrix(3, 3), vector(3), y_vec(3)
        character(len=512) :: json
        character(len=16) :: number
        integer :: i, j

        matrix = reshape([1.0_real64, 4.0_real64, 7.0_real64, &
                          2.0_real64, 5.0_real64, 8.0_real64, &
                          3.0_real64, 6.0_real64, 10.0_real64], [3, 3])
        vector = [0.5_real64, 1.5_real64, 2.5_real64]
        y_vec = 0.0_real64
        do j = 1, 3
            do i = 1, 3
                y_vec(i) = y_vec(i) + matrix(i, j) * vector(j)
            end do
        end do

        json = '{"matrix":[[1.0,2.0,3.0],[4.0,5.0,6.0],[7.0,8.0,10.0]],' // &
               '"vector":[0.5,1.5,2.5],"result":['
        do i = 1, 3
            if (i > 1) json = trim(json) // ','
            write(number, '(F0.1)') y_vec(i)
            json = trim(json) // trim(adjustl(number))
        end do
        json = trim(json) // ']}'

        res = res_json(trim(json))
    end subroutine eigen_handler
end program laravel_fortran_app
