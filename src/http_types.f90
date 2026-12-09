module http_types
    use, intrinsic :: iso_c_binding, only: c_char
    implicit none
    private

    public :: request, response
    public :: LF_CRLF, LF_MAX_METHOD, LF_MAX_PATH, LF_MAX_QUERY
    public :: LF_MAX_HEADERS, LF_MAX_HEADER, LF_MAX_BODY
    public :: LF_RECV_BUF, LF_MAX_HTTP

    character(len=*), parameter :: LF_CRLF = achar(13) // achar(10)

    integer, parameter :: LF_MAX_METHOD  = 8
    integer, parameter :: LF_MAX_PATH    = 512
    integer, parameter :: LF_MAX_QUERY   = 512
    integer, parameter :: LF_MAX_HEADERS = 16
    integer, parameter :: LF_MAX_HEADER  = 256
    integer, parameter :: LF_MAX_BODY    = 16384
    integer, parameter :: LF_RECV_BUF    = 65536
    integer, parameter :: LF_MAX_HTTP    = LF_MAX_BODY + 1024

    type :: request
        character(len=LF_MAX_METHOD) :: method = ''
        character(len=LF_MAX_PATH) :: path = ''
        character(len=LF_MAX_QUERY) :: query = ''
        character(len=LF_MAX_HEADER) :: header_names(LF_MAX_HEADERS) = ''
        character(len=LF_MAX_HEADER) :: header_values(LF_MAX_HEADERS) = ''
        integer :: header_count = 0
        character(len=LF_MAX_BODY) :: body = ''
    end type request

    type :: response
        integer :: status = 200
        character(len=64) :: content_type = 'text/plain; charset=utf-8'
        character(len=LF_MAX_BODY) :: body = ''
    end type response
end module http_types
