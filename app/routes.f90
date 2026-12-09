module app_routes
    use laravel_fortran, only: request, response, route_handler, Route, &
                               res_text, res_json, res_html, res_not_found, &
                               use_middleware, logger_middleware, &
                               rate_limit_middleware
    use eloquent, only: User_all, User_find, User_create, &
                        USER_JSON_REC_MAX
    use, intrinsic :: iso_fortran_env, only: real64
    implicit none
    private

    public :: register_routes

contains

    subroutine register_routes()
        call Route%get('/', welcome_handler, 'WELCOME-HANDLER')
        call Route%get('/api/users', users_index_handler, 'USER-CONTROLLER@INDEX')
        call Route%get('/api/users/{id}', users_show_handler, 'USER-CONTROLLER@SHOW')
        call Route%post('/api/users', users_store_handler, 'USER-CONTROLLER@STORE')
        call Route%get('/api/eigen', eigen_handler, 'EIGEN-HANDLER')
        call use_middleware(logger_middleware, 'LOGGER')
        call use_middleware(rate_limit_middleware, 'RATE-LIMIT')
    end subroutine register_routes

    subroutine welcome_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        res = res_html( &
            '<!DOCTYPE html><html><head><title>Laravel Fortran</title></head>' // &
            '<body><h1>Laravel Fortran — 1957-ready.</h1>' // &
            '<p>The Fortran framework for ambitious web artisans.</p>' // &
            '<p>Try <a href="/api/users">/api/users</a>, ' // &
            '<a href="/api/users/1">/api/users/1</a> or ' // &
            '<a href="/api/eigen">/api/eigen</a>.</p></body></html>')
    end subroutine welcome_handler

    subroutine users_index_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        res = res_json(User_all())
    end subroutine users_index_handler

    subroutine users_show_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        character(len=USER_JSON_REC_MAX) :: json
        character(len=512) :: id_text
        integer :: user_id, ios
        logical :: found

        id_text = req%param('id')
        read(id_text, *, iostat=ios) user_id
        if (ios /= 0 .or. user_id < 1) then
            res = res_json('{"error":"invalid user id"}', 400)
            return
        end if
        call User_find(user_id, json, found)
        if (found) then
            res = res_json(trim(json))
        else
            res = res_not_found()
        end if
    end subroutine users_show_handler

    subroutine users_store_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        character(len=256) :: name, email
        character(len=USER_JSON_REC_MAX) :: created_json
        logical :: got_name, got_email, created_ok
        integer :: new_id

        call json_field(req%body, 'name', name, got_name)
        call json_field(req%body, 'email', email, got_email)
        if (.not. got_name .or. .not. got_email .or. len_trim(name) == 0 &
            .or. len_trim(email) == 0) then
            res = res_json('{"error":"name and email are required"}', 400)
            return
        end if
        new_id = User_create(name(1:len_trim(name)), email(1:len_trim(email)))
        if (new_id < 1) then
            res = res_json('{"error":"could not create user"}', 500)
            return
        end if
        call User_find(new_id, created_json, created_ok)
        if (.not. created_ok) then
            res = res_json('{"error":"could not create user"}', 500)
            return
        end if
        res = res_json(trim(created_json), 201)
    end subroutine users_store_handler

    subroutine json_field(body, key, value, found)
        use http_parser, only: json_string_value
        character(len=*), intent(in) :: body
        character(len=*), intent(in) :: key
        character(len=*), intent(out) :: value
        logical, intent(out) :: found

        character(len=256) :: raw_value

        value = ''
        call json_string_value(body, key, raw_value, found)
        if (.not. found) return
        if (len_trim(raw_value) > len(value)) then
            value = raw_value(1:len(value))
        else
            value = raw_value(1:len_trim(raw_value))
        end if
    end subroutine json_field

    subroutine eigen_handler(req, res)
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        real(real64) :: matrix(3, 3), vector(3), y_vec(3)
        character(len=512) :: json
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
            json = trim(json) // trim(format_json_real(y_vec(i)))
        end do
        json = trim(json) // ']}'

        res = res_json(trim(json))
    end subroutine eigen_handler

    function format_json_real(val) result(text)
        use, intrinsic :: iso_fortran_env, only: real64
        real(real64), intent(in) :: val
        character(len=32) :: text

        write(text, '(F0.1)') val
        text = adjustl(text)
        if (text(1:1) == '.') text = '0' // text(1:len_trim(text))
        if (text(1:2) == '-.') text = '-0' // text(2:len_trim(text))
    end function format_json_real
end module app_routes
