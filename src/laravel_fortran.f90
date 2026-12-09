module laravel_fortran
    use, intrinsic :: iso_c_binding, only: c_int, c_long
    use c_sockets, only: lf_listen, lf_accept, lf_recv, lf_send, lf_close
    use http_types, only: request, response, LF_CRLF, LF_RECV_BUF, LF_MAX_HTTP, &
                          LF_MAX_HEADER
    use http_parser, only: parse_request, header_lookup
    use http_response, only: res_text, res_json, res_html, res_not_found, to_http
    use middleware, only: MW_BEFORE, MW_AFTER, middleware_fn, mw_node, &
                          use_middleware, run_global_middleware, &
                          logger_middleware, rate_limit_middleware
    use router, only: route_handler, route_table, Route, find_route, &
                      run_route_middleware, invoke_route_handler
    implicit none
    private

    public :: request, response, route_handler, route_table, Route
    public :: res_text, res_json, res_html, res_not_found
    public :: MW_BEFORE, MW_AFTER, middleware_fn, use_middleware
    public :: logger_middleware, rate_limit_middleware
    public :: serve

contains

    subroutine serve(port)
        integer, intent(in) :: port

        integer(c_int) :: sock, client

        if (port < 1 .or. port > 65535) then
            print '(a)', 'laravel-fortran: port must be between 1 and 65535'
            stop 1
        end if

        sock = lf_listen(int(port, c_int))
        if (sock < 0) then
            print '(a,i0)', 'laravel-fortran: cannot listen on port ', port
            stop 1
        end if

        print '(a,i0,a)', 'Laravel Fortran serving on http://localhost:', port
        do
            client = lf_accept(sock)
            if (client < 0) cycle
            call handle_client(client)
            call lf_close(client)
        end do
    end subroutine serve

    subroutine handle_client(client_fd)
        integer(c_int), intent(in) :: client_fd

        character(len=LF_RECV_BUF) :: raw
        character(len=LF_MAX_HTTP) :: wire
        type(request) :: req
        type(response) :: res
        integer :: received, wire_len, route_idx
        logical :: parsed, short_circuit, ignored

        call read_request(client_fd, raw, received)
        if (received <= 0) return

        call parse_request(raw(1:received), req, parsed)
        if (.not. parsed) then
            res = res_not_found()
        else
            short_circuit = run_global_middleware(MW_BEFORE, req, res)
            if (.not. short_circuit) then
                route_idx = find_route(req)
                if (route_idx > 0) then
                    short_circuit = run_route_middleware(route_idx, MW_BEFORE, &
                                                         req, res)
                    if (.not. short_circuit) then
                        call invoke_route_handler(route_idx, req, res)
                        ignored = run_route_middleware(route_idx, MW_AFTER, &
                                                       req, res)
                    end if
                else
                    res = res_not_found()
                end if
                ignored = run_global_middleware(MW_AFTER, req, res)
            end if
        end if

        call to_http(res, wire, wire_len)
        if (lf_send(client_fd, wire, int(wire_len, c_long)) < 0_c_long) return
    end subroutine handle_client

    subroutine read_request(client_fd, raw, received)
        integer(c_int), intent(in) :: client_fd
        character(len=LF_RECV_BUF), intent(out) :: raw
        integer, intent(out) :: received

        integer(c_long) :: got
        integer :: head_end, expected, clen

        raw = ''
        received = 0
        expected = -1
        do
            if (received >= LF_RECV_BUF) exit
            got = lf_recv(client_fd, raw(received + 1:), &
                          int(LF_RECV_BUF - received, c_long))
            if (got <= 0_c_long) exit
            received = received + int(got)
            head_end = index(raw(1:received), LF_CRLF // LF_CRLF)
            if (head_end > 0) then
                if (expected < 0) then
                    clen = request_content_length(raw(1:received))
                    expected = head_end + 3 + clen
                end if
                if (received >= expected) exit
            end if
        end do
    end subroutine read_request

    function request_content_length(raw) result(clen)
        character(len=*), intent(in) :: raw
        integer :: clen

        character(len=LF_MAX_HEADER) :: value
        integer :: ios

        clen = 0
        value = header_lookup(raw, 'content-length')
        if (len_trim(value) > 0) then
            read(value, *, iostat=ios) clen
            if (ios /= 0 .or. clen < 0) clen = 0
        end if
    end function request_content_length
end module laravel_fortran
