program artisan
    use app_routes, only: register_routes
    use laravel_fortran, only: serve
    use router, only: router_count, router_info
    use eloquent, only: User_seed
    use http_parser, only: to_upper
    use c_sockets, only: lf_mkdir_p
    use, intrinsic :: iso_c_binding, only: c_null_char
    implicit none

    character(len=64) :: command, arg
    integer :: port, ios

    if (command_argument_count() < 1) then
        call print_usage()
        stop 0
    end if
    call get_command_argument(1, command)

    select case (trim(command))
    case ('serve')
        port = 8080
        if (command_argument_count() >= 2) then
            call get_command_argument(2, arg)
            read(arg, *, iostat=ios) port
            if (ios /= 0) port = 8080
        end if
        call register_routes()
        call serve(port)
    case ('route:list')
        call register_routes()
        call print_route_table()
    case ('make:controller')
        if (command_argument_count() < 2) then
            print '(a)', '  usage: ./artisan make:controller <Name>'
            stop 1
        end if
        call get_command_argument(2, arg)
        call make_controller(arg)
    case ('db:seed')
        call seed_database()
    case default
        print '(a,a)', '  unknown command: ', trim(command)
        call print_usage()
        stop 1
    end select

contains

    subroutine print_usage()
        implicit none
        print '(a)', 'Laravel Fortran Artisan'
        print '(a)', ''
        print '(a)', '  usage: ./artisan <command> [arguments]'
        print '(a)', ''
        print '(a)', '  serve [port]          start the HTTP server (default 8080)'
        print '(a)', '  route:list            show all registered routes'
        print '(a)', '  make:controller Name  scaffold a controller module'
        print '(a)', '  db:seed               seed storage/database.dat'
    end subroutine print_usage

    subroutine print_route_table()
        implicit none
        character(len=8) :: method
        character(len=512) :: path
        character(len=64) :: handler_name
        character(len=90) :: border
        integer :: i, n

        border = '+' // repeat('-', 10) // '+' // repeat('-', 42) // '+' // &
                 repeat('-', 30) // '+'
        n = router_count()
        print '(a)', border
        print '(a)', '| METHOD   | PATH                                     |' // &
                     ' HANDLER                      |'
        print '(a)', border
        do i = 1, n
            call router_info(i, method, path, handler_name)
            print '(a)', '| ' // pad(method, 8) // ' | ' // pad(path, 40) // &
                ' | ' // pad(handler_name, 28) // ' |'
        end do
        print '(a)', border
        print '(a,i0,a)', '  ', n, ' routes registered'
    end subroutine print_route_table

    function pad(text, width) result(out)
        character(len=*), intent(in) :: text
        integer, intent(in) :: width
        character(len=width) :: out

        if (len_trim(text) > width) then
            out = text(1:width)
        else
            out = trim(text)
        end if
    end function pad

    subroutine make_controller(raw_name)
        implicit none
        character(len=*), intent(in) :: raw_name

        character(len=64) :: uname, lname
        character(len=128) :: filename
        integer :: unit, ios, i, code
        character(len=1) :: ch

        uname = ''
        lname = ''
        do i = 1, len_trim(raw_name)
            if (i > 64) exit
            ch = raw_name(i:i)
            code = iachar(ch)
            if ((code >= iachar('a') .and. code <= iachar('z')) .or. &
                (code >= iachar('A') .and. code <= iachar('Z')) .or. &
                (code >= iachar('0') .and. code <= iachar('9')) .or. &
                ch == '_') then
                uname = trim(uname) // to_upper(ch)
                lname = trim(lname) // to_lower(ch)
            end if
        end do
        if (len_trim(lname) == 0) then
            print '(a)', '  make:controller: a name is required'
            stop 1
        end if

        if (lf_mkdir_p('app/controllers' // c_null_char) /= 0) then
            print '(a)', '  make:controller: cannot create app/controllers'
            stop 1
        end if
        filename = 'app/controllers/' // trim(lname) // '_controller.f90'
        open(newunit=unit, file=filename, status='replace', action='write', &
             iostat=ios)
        if (ios /= 0) then
            print '(a)', '  make:controller: cannot write ' // trim(filename)
            stop 1
        end if

        write(unit, '(a)') '!> Scaffolded by ./artisan make:controller ' // &
            trim(raw_name)
        write(unit, '(a)') 'module ' // trim(uname) // '_CONTROLLER'
        write(unit, '(a)') '    use laravel_fortran, only: request, response, &'
        write(unit, '(a)') '                               res_text, res_json'
        write(unit, '(a)') '    implicit none'
        write(unit, '(a)') '    private'
        write(unit, '(a)') ''
        write(unit, '(a)') '    public :: index_handler, store_handler'
        write(unit, '(a)') ''
        write(unit, '(a)') 'contains'
        write(unit, '(a)') ''
        write(unit, '(a)') '    subroutine index_handler(req, res)'
        write(unit, '(a)') '        type(request), intent(in) :: req'
        write(unit, '(a)') '        type(response), intent(out) :: res'
        write(unit, '(a)') ''
        write(unit, '(a)') "        res = res_text('index of " // trim(uname) // "')"
        write(unit, '(a)') '    end subroutine index_handler'
        write(unit, '(a)') ''
        write(unit, '(a)') '    subroutine store_handler(req, res)'
        write(unit, '(a)') '        type(request), intent(in) :: req'
        write(unit, '(a)') '        type(response), intent(out) :: res'
        write(unit, '(a)') ''
        write(unit, '(a)') "        res = res_json('{""created"":true}', 201)"
        write(unit, '(a)') '    end subroutine store_handler'
        write(unit, '(a)') ''
        write(unit, '(a)') 'end module ' // trim(uname) // '_CONTROLLER'
        close(unit)
        print '(a,a)', '  controller created: ', trim(filename)
        print '(a)', '  register it in app/routes.f90 with Route%get(...)'
    end subroutine make_controller

    function to_lower(text) result(lower)
        character(len=*), intent(in) :: text
        character(len=len(text)) :: lower

        integer :: i, code

        do i = 1, len(text)
            code = iachar(text(i:i))
            if (code >= iachar('A') .and. code <= iachar('Z')) then
                lower(i:i) = achar(code + 32)
            else
                lower(i:i) = text(i:i)
            end if
        end do
    end function to_lower

    subroutine seed_database()
        implicit none
        integer :: seeded

        seeded = User_seed()
        if (seeded < 1) then
            print '(a)', '  db:seed: could not write storage/database.dat'
            stop 1
        end if
        print '(a)', '  seeding storage/database.dat ...'
        print '(a)', '    + John Backus    <john.backus@ibm.com>'
        print '(a)', '    + Grace Hopper   <grace.hopper@navy.mil>'
        print '(a)', '    + Ada Lovelace   <ada.lovelace@maths.ox.ac.uk>'
        print '(a,i0,a)', '  ', seeded, ' users seeded (fresh database)'
    end subroutine seed_database
end program artisan
