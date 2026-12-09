program laravel_fortran_app
    use app_routes, only: register_routes
    use laravel_fortran, only: serve
    implicit none

    character(len=32) :: arg
    integer :: port, ios

    port = 8080
    if (command_argument_count() >= 1) then
        call get_command_argument(1, arg)
        read(arg, *, iostat=ios) port
        if (ios /= 0) port = 8080
    end if

    call register_routes()
    call serve(port)
end program laravel_fortran_app
