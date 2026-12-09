module http_response
    use http_types, only: response, LF_CRLF, LF_MAX_BODY
    implicit none
    private

    public :: res_text, res_json, res_html, res_not_found, to_http

contains

    function res_text(body) result(res)
        character(len=*), intent(in) :: body
        type(response) :: res

        res%status = 200
        res%content_type = 'text/plain; charset=utf-8'
        res%body = body
        res%body_len = min(len_trim(body), LF_MAX_BODY)
    end function res_text

    function res_json(body, status) result(res)
        character(len=*), intent(in) :: body
        integer, intent(in), optional :: status
        type(response) :: res

        res%status = 200
        if (present(status)) res%status = status
        res%content_type = 'application/json'
        res%body = body
        res%body_len = min(len_trim(body), LF_MAX_BODY)
    end function res_json

    function res_html(body) result(res)
        character(len=*), intent(in) :: body
        type(response) :: res

        res%status = 200
        res%content_type = 'text/html; charset=utf-8'
        res%body = body
        res%body_len = min(len_trim(body), LF_MAX_BODY)
    end function res_html

    function res_not_found() result(res)
        type(response) :: res

        res%status = 404
        res%content_type = 'application/json'
        res%body = '{"error":"not found"}'
        res%body_len = min(len_trim(res%body), LF_MAX_BODY)
    end function res_not_found

    function status_reason(status) result(reason)
        integer, intent(in) :: status
        character(len=32) :: reason

        select case (status)
        case (200)
            reason = 'OK'
        case (201)
            reason = 'Created'
        case (204)
            reason = 'No Content'
        case (301)
            reason = 'Moved Permanently'
        case (400)
            reason = 'Bad Request'
        case (403)
            reason = 'Forbidden'
        case (404)
            reason = 'Not Found'
        case (405)
            reason = 'Method Not Allowed'
        case (429)
            reason = 'Too Many Requests'
        case (500)
            reason = 'Internal Server Error'
        case default
            reason = 'OK'
        end select
    end function status_reason

    subroutine to_http(res, buffer, length)
        type(response), intent(in) :: res
        character(len=*), intent(out) :: buffer
        integer, intent(out) :: length

        character(len=16) :: status_text, body_len_text
        character(len=256) :: header
        integer :: nbody

        if (res%body_len > 0) then
            nbody = res%body_len
        else
            nbody = len_trim(res%body)
        end if

        write(status_text, '(I0)') res%status
        write(body_len_text, '(I0)') nbody

        header = 'HTTP/1.1 ' // trim(status_text) // ' ' // status_reason(res%status) // LF_CRLF // &
                 'Content-Type: ' // trim(res%content_type) // LF_CRLF // &
                 'Content-Length: ' // trim(body_len_text) // LF_CRLF // &
                 'Connection: close' // LF_CRLF // LF_CRLF
        length = len_trim(header) + nbody
        buffer = header(1:len_trim(header)) // res%body(1:nbody)
    end subroutine to_http
end module http_response
