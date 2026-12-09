module router
    use http_types, only: request, response, LF_MAX_PATH
    implicit none
    private

    public :: route_handler, route_entry, route_table, Route, LF_MAX_ROUTES

    integer, parameter :: LF_MAX_ROUTES = 64

    abstract interface
        subroutine route_handler(req, res)
            import :: request, response
            implicit none
            type(request), intent(in) :: req
            type(response), intent(out) :: res
        end subroutine route_handler
    end interface

    type :: route_entry
        character(len=8) :: method = ''
        character(len=LF_MAX_PATH) :: path = ''
        procedure(route_handler), nopass, pointer :: handler => null()
    end type route_entry

    type :: route_table
        integer :: count = 0
        type(route_entry) :: entries(LF_MAX_ROUTES)
    contains
        procedure :: get => route_get
        procedure :: post => route_post
        procedure :: put => route_put
        procedure :: delete => route_delete
        procedure :: dispatch => route_dispatch
    end type route_table

    type(route_table) :: Route

contains

    subroutine route_get(self, path, handler)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler

        call add_route(self, 'GET', path, handler)
    end subroutine route_get

    subroutine route_post(self, path, handler)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler

        call add_route(self, 'POST', path, handler)
    end subroutine route_post

    subroutine route_put(self, path, handler)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler

        call add_route(self, 'PUT', path, handler)
    end subroutine route_put

    subroutine route_delete(self, path, handler)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler

        call add_route(self, 'DELETE', path, handler)
    end subroutine route_delete

    subroutine add_route(self, method, path, handler)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: method
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler

        if (self%count >= LF_MAX_ROUTES) return
        self%count = self%count + 1
        self%entries(self%count)%method = method
        self%entries(self%count)%path = path
        self%entries(self%count)%handler => handler
    end subroutine add_route

    function route_dispatch(self, req, res) result(found)
        class(route_table), intent(in) :: self
        type(request), intent(in) :: req
        type(response), intent(out) :: res
        logical :: found

        integer :: i

        found = .false.
        do i = 1, self%count
            if (trim(self%entries(i)%method) == trim(req%method) .and. &
                trim(self%entries(i)%path) == trim(req%path)) then
                call self%entries(i)%handler(req, res)
                found = .true.
                return
            end if
        end do
    end function route_dispatch
end module router
