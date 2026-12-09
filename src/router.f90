module router
    use http_types, only: request, response, LF_MAX_PATH, LF_MAX_PARAMS
    use middleware, only: middleware_fn, mw_node, MW_BEFORE, MW_AFTER
    implicit none
    private

    public :: route_handler, route_entry, route_table, Route, LF_MAX_ROUTES
    public :: find_route, run_route_middleware, invoke_route_handler
    public :: router_count, router_info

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
        character(len=64) :: handler_name = ''
        procedure(route_handler), nopass, pointer :: handler => null()
        type(mw_node), pointer :: middlewares => null()
    end type route_entry

    type :: route_table
        integer :: count = 0
        type(route_entry) :: entries(LF_MAX_ROUTES)
    contains
        procedure :: get => route_get
        procedure :: post => route_post
        procedure :: put => route_put
        procedure :: delete => route_delete
        procedure :: middleware => route_middleware
        procedure :: dispatch => route_dispatch
    end type route_table

    type(route_table) :: Route
    integer :: last_registered = 0

contains

    subroutine route_get(self, path, handler, name)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler
        character(len=*), intent(in), optional :: name

        call add_route(self, 'GET', path, handler, name)
    end subroutine route_get

    subroutine route_post(self, path, handler, name)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler
        character(len=*), intent(in), optional :: name

        call add_route(self, 'POST', path, handler, name)
    end subroutine route_post

    subroutine route_put(self, path, handler, name)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler
        character(len=*), intent(in), optional :: name

        call add_route(self, 'PUT', path, handler, name)
    end subroutine route_put

    subroutine route_delete(self, path, handler, name)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler
        character(len=*), intent(in), optional :: name

        call add_route(self, 'DELETE', path, handler, name)
    end subroutine route_delete

    subroutine route_middleware(self, fn, name)
        class(route_table), intent(inout) :: self
        procedure(middleware_fn) :: fn
        character(len=*), intent(in), optional :: name

        type(mw_node), pointer :: node, cur

        if (last_registered < 1 .or. last_registered > self%count) return
        allocate(node)
        node%fn => fn
        if (present(name)) node%name = name
        node%next => null()
        if (associated(self%entries(last_registered)%middlewares)) then
            cur => self%entries(last_registered)%middlewares
            do while (associated(cur%next))
                cur => cur%next
            end do
            cur%next => node
        else
            self%entries(last_registered)%middlewares => node
        end if
    end subroutine route_middleware

    subroutine add_route(self, method, path, handler, name)
        class(route_table), intent(inout) :: self
        character(len=*), intent(in) :: method
        character(len=*), intent(in) :: path
        procedure(route_handler) :: handler
        character(len=*), intent(in), optional :: name

        if (self%count >= LF_MAX_ROUTES) return
        self%count = self%count + 1
        self%entries(self%count)%method = method
        self%entries(self%count)%path = path
        self%entries(self%count)%handler => handler
        if (present(name)) then
            self%entries(self%count)%handler_name = name
        else
            self%entries(self%count)%handler_name = 'CLOSURE'
        end if
        last_registered = self%count
    end subroutine add_route

    function route_dispatch(self, req, res) result(found)
        class(route_table), intent(in) :: self
        type(request), intent(inout) :: req
        type(response), intent(out) :: res
        logical :: found

        integer :: idx
        logical :: short_circuit

        idx = find_route(req)
        found = idx > 0
        if (.not. found) return
        short_circuit = run_route_middleware(idx, MW_BEFORE, req, res)
        if (short_circuit) return
        call invoke_route_handler(idx, req, res)
        short_circuit = run_route_middleware(idx, MW_AFTER, req, res)
    end function route_dispatch

    function find_route(req) result(idx)
        type(request), intent(inout) :: req
        integer :: idx

        integer :: i

        idx = 0
        do i = 1, Route%count
            if (trim(Route%entries(i)%method) /= trim(req%method)) cycle
            if (pattern_matches(Route%entries(i)%path, req%path, req)) then
                idx = i
                return
            end if
        end do
    end function find_route

    function pattern_matches(pattern, path, req) result(matched)
        character(len=*), intent(in) :: pattern
        character(len=*), intent(in) :: path
        type(request), intent(inout) :: req
        logical :: matched

        character(len=LF_MAX_PATH) :: pseg, aseg
        character(len=LF_MAX_PATH) :: names(LF_MAX_PARAMS), values(LF_MAX_PARAMS)
        integer :: ppos, apos, plen, alen, param_count

        matched = .false.
        param_count = 0
        ppos = 1
        apos = 1
        do
            plen = next_segment(pattern, ppos, pseg)
            alen = next_segment(path, apos, aseg)
            if (plen == 0 .and. alen == 0) then
                req%param_names(1:param_count) = names(1:param_count)
                req%param_values(1:param_count) = values(1:param_count)
                req%param_count = param_count
                matched = .true.
                return
            end if
            if (plen == 0 .or. alen == 0) return
            if (plen >= 2 .and. pseg(1:1) == '{' .and. pseg(plen:plen) == '}') then
                if (param_count < LF_MAX_PARAMS) then
                    param_count = param_count + 1
                    names(param_count) = pseg(2:plen - 1)
                    values(param_count) = aseg(1:alen)
                end if
            else if (pseg(1:plen) /= aseg(1:alen)) then
                return
            end if
        end do
    end function pattern_matches

    function next_segment(text, pos, segment) result(seg_len)
        character(len=*), intent(in) :: text
        integer, intent(inout) :: pos
        character(len=LF_MAX_PATH), intent(out) :: segment
        integer :: seg_len

        integer :: start, finish

        segment = ''
        do while (pos <= len_trim(text) .and. text(pos:pos) == '/')
            pos = pos + 1
        end do
        if (pos > len_trim(text)) then
            seg_len = 0
            return
        end if
        start = pos
        finish = index(text(pos:len_trim(text)), '/')
        if (finish <= 0) then
            seg_len = len_trim(text) - start + 1
        else
            seg_len = finish - 1
        end if
        if (seg_len > len(segment)) seg_len = len(segment)
        segment = text(start:start + seg_len - 1)
        pos = start + seg_len
    end function next_segment

    function run_route_middleware(idx, phase, req, res) result(short_circuit)
        integer, intent(in) :: idx
        integer, intent(in) :: phase
        type(request), intent(inout) :: req
        type(response), intent(inout) :: res
        logical :: short_circuit

        type(mw_node), pointer :: cur

        short_circuit = .false.
        if (idx < 1 .or. idx > Route%count) return
        cur => Route%entries(idx)%middlewares
        do while (associated(cur))
            call cur%fn(req, res, phase, short_circuit)
            if (short_circuit .and. phase == MW_BEFORE) return
            cur => cur%next
        end do
    end function run_route_middleware

    subroutine invoke_route_handler(idx, req, res)
        integer, intent(in) :: idx
        type(request), intent(in) :: req
        type(response), intent(out) :: res

        call Route%entries(idx)%handler(req, res)
    end subroutine invoke_route_handler

    function router_count() result(count)
        integer :: count

        count = Route%count
    end function router_count

    subroutine router_info(idx, method, path, handler_name)
        integer, intent(in) :: idx
        character(len=*), intent(out) :: method
        character(len=*), intent(out) :: path
        character(len=*), intent(out) :: handler_name

        method = ''
        path = ''
        handler_name = ''
        if (idx < 1 .or. idx > Route%count) return
        method = Route%entries(idx)%method
        path = Route%entries(idx)%path
        handler_name = Route%entries(idx)%handler_name
    end subroutine router_info
end module router
