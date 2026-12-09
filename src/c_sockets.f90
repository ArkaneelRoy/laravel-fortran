module c_sockets
    use, intrinsic :: iso_c_binding, only: c_int, c_long, c_char
    implicit none
    private

    public :: lf_listen, lf_accept, lf_recv, lf_send, lf_close

    interface
        function lf_listen(port) bind(C, name="lf_listen") result(sock)
            import :: c_int
            implicit none
            integer(c_int), value, intent(in) :: port
            integer(c_int) :: sock
        end function lf_listen

        function lf_accept(sock) bind(C, name="lf_accept") result(client)
            import :: c_int
            implicit none
            integer(c_int), value, intent(in) :: sock
            integer(c_int) :: client
        end function lf_accept

        function lf_recv(sock, buffer, maxlen) bind(C, name="lf_recv") result(n)
            import :: c_int, c_long, c_char
            implicit none
            integer(c_int), value, intent(in) :: sock
            character(kind=c_char) :: buffer(*)
            integer(c_long), value, intent(in) :: maxlen
            integer(c_long) :: n
        end function lf_recv

        function lf_send(sock, buffer, length) bind(C, name="lf_send") result(n)
            import :: c_int, c_long, c_char
            implicit none
            integer(c_int), value, intent(in) :: sock
            character(kind=c_char), intent(in) :: buffer(*)
            integer(c_long), value, intent(in) :: length
            integer(c_long) :: n
        end function lf_send

        subroutine lf_close(sock) bind(C, name="lf_close")
            import :: c_int
            implicit none
            integer(c_int), value, intent(in) :: sock
        end subroutine lf_close
    end interface
end module c_sockets
