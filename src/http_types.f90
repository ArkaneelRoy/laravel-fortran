module http_types
    implicit none
    private

    public :: request, response
    public :: LF_CRLF, LF_MAX_METHOD, LF_MAX_PATH, LF_MAX_QUERY
    public :: LF_MAX_HEADERS, LF_MAX_HEADER, LF_MAX_BODY
    public :: LF_RECV_BUF, LF_MAX_HTTP, LF_MAX_PARAMS

    character(len=*), parameter :: LF_CRLF = achar(13) // achar(10)

    integer, parameter :: LF_MAX_METHOD  = 8
    integer, parameter :: LF_MAX_PATH    = 512
    integer, parameter :: LF_MAX_QUERY   = 512
    integer, parameter :: LF_MAX_HEADERS = 16
    integer, parameter :: LF_MAX_HEADER  = 256
    integer, parameter :: LF_MAX_BODY    = 16384
    integer, parameter :: LF_RECV_BUF    = 65536
    integer, parameter :: LF_MAX_HTTP    = LF_MAX_BODY + 1024
    integer, parameter :: LF_MAX_PARAMS  = 8

    type :: request
        character(len=LF_MAX_METHOD) :: method = ''
        character(len=LF_MAX_PATH) :: path = ''
        character(len=LF_MAX_QUERY) :: query_string = ''
        character(len=LF_MAX_HEADER) :: header_names(LF_MAX_HEADERS) = ''
        character(len=LF_MAX_HEADER) :: header_values(LF_MAX_HEADERS) = ''
        integer :: header_count = 0
        character(len=LF_MAX_BODY) :: body = ''
        character(len=LF_MAX_PATH) :: param_names(LF_MAX_PARAMS) = ''
        character(len=LF_MAX_PATH) :: param_values(LF_MAX_PARAMS) = ''
        integer :: param_count = 0
    contains
        procedure :: param => request_param
        procedure :: query => request_query
    end type request

    type :: response
        integer :: status = 200
        character(len=64) :: content_type = 'text/plain; charset=utf-8'
        character(len=LF_MAX_BODY) :: body = ''
        integer :: body_len = 0
    end type response

contains

    function request_param(self, name) result(value)
        class(request), intent(in) :: self
        character(len=*), intent(in) :: name
        character(len=LF_MAX_PATH) :: value

        integer :: i

        value = ''
        do i = 1, self%param_count
            if (trim(self%param_names(i)) == trim(name)) then
                value = self%param_values(i)
                return
            end if
        end do
    end function request_param

    function request_query(self, name) result(value)
        class(request), intent(in) :: self
        character(len=*), intent(in) :: name
        character(len=LF_MAX_QUERY) :: value

        character(len=LF_MAX_QUERY) :: pair
        integer :: pos, amp, eq, plen

        value = ''
        pos = 1
        do
            if (pos > len_trim(self%query_string)) exit
            amp = index(self%query_string(pos:), '&')
            if (amp > 0) then
                plen = amp - 1
            else
                plen = len_trim(self%query_string) - pos + 1
            end if
            if (plen > 1 .and. plen <= len(pair)) then
                pair = self%query_string(pos:pos + plen - 1)
                eq = index(pair(1:plen), '=')
                if (eq > 1) then
                    if (trim(pair(1:eq - 1)) == trim(name)) then
                        value = pair(eq + 1:plen)
                        return
                    end if
                end if
            end if
            if (amp <= 0) exit
            pos = pos + amp
        end do
    end function request_query
end module http_types
